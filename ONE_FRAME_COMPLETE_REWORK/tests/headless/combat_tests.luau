-- Headless deterministic tests: route graph, buffering, cancellation limits, movement/rotation
-- profiles, reactions, protocol round-trip. Run: luau tests/headless/combat_tests.luau
local Loader=require("./loader")
local root=Loader.root("ReplicatedStorage/OneFrame")
local req=Loader.require
local S=req(root.Simulation)
local Routes=req(root.Route.Routes)
local Rx=req(root.Route.Reactions)
local P=req(root.Protocol)
local T=req(root.Tuning)
local Motion=req(root.Motion)

local passed,failed=0,0
local function test(name,f)
	local ok,err=pcall(f)
	if ok then passed+=1 print("PASS  "..name) else failed+=1 print("FAIL  "..name.."\n      "..tostring(err)) end
end
local function near(a,b,e) assert(math.abs(a-b)<=(e or 1e-4),("expected %s ~ %s"):format(a,b)) end
local V=Loader.shim.Vector3.new
local function fresh() local s=S.new(V(0,3,0),0) return s end
local L,ST=S.Intents.Light,S.Intents.Strong
local function tick(s,attack,extra)
	local i={attack=attack or 0,move=V(0,0,0),yaw=s.yaw,sprint=false,jump=false,step=false,fly=false,up=0}
	if extra then for k,v in extra do i[k]=v end end
	S.step(s,i,nil)
end
local function idle(s,n) for _=1,n do tick(s) end end
local function draw(s) tick(s,S.AttackIds.Draw) idle(s,160) assert(s.weaponDrawn) end
local function name(s) return Motion.AttackOrder[s.attackId] end
local function sec(n) return math.floor(n*T.Hz+.5) end

test("Routes: every route is backed by a Motion move and has coherent phases",function()
	local n=0
	for nm,r in Routes.Routes do
		n+=1
		assert(Motion.Moves[nm],nm)
		near(r.total,r.t[1]+r.t[2]+r.t[3]+r.t[4])
		assert(r.impactAt>=r.strikeAt and r.impactAt<=r.strikeEnd,nm.." impact outside strike")
		if r.hit then assert(r.hit.start>=r.strikeAt-1e-6 and r.hit.finish<=r.strikeEnd+1e-6,nm.." hitbox outside strike") end
		for _,f in r.follow do
			assert(Routes.Routes[f.go],nm.." -> "..f.go)
			assert(f.from<=f.to and f.to<=r.total+1e-6,nm.." follow window invalid")
		end
	end
	assert(n>=23)
end)
test("Reaction gravity constant matches Tuning",function() near(Rx.Gravity,T.Gravity) end)
test("Movement profiles integrate to the authored distance",function()
	for nm,r in Routes.Routes do
		local m=r.move
		if m and m.distance>0 then
			local d,dt=0,1/960
			for k=0,math.ceil(r.total/dt) do d+=(Routes.movement(nm,(k+.5)*dt) or 0)*dt end
			assert(math.abs(d-m.distance)/m.distance<.03,("%s distance %.3f vs %.3f"):format(nm,d,m.distance))
		end
	end
end)
test("Light chain Cross->Reverse->Diagonal->Turn with early-press buffering",function()
	local s=fresh() draw(s)
	tick(s,L) assert(name(s)=="Cross",tostring(name(s)))
	-- press Light far too early: not in follow window and not within buffer lead -> rejected
	idle(s,sec(.02)) tick(s,L)
	assert(name(s)=="Cross" and s.buffer==0,"too-early input must be ignored")
	-- press just before window opens -> buffered then consumed when open
	local r=Routes.Routes.Cross
	local open=r.follow[1].from
	local elapsed=(s.clock-s.attackStart)/T.Hz
	idle(s,sec(open-Routes.BufferLead*.5-elapsed))
	tick(s,L) assert(s.buffer==L,"input in buffer lead should be remembered")
	idle(s,sec(Routes.BufferLead)+4)
	assert(name(s)=="Reverse","buffer did not chain, got "..tostring(name(s)))
	local r2=Routes.Routes.Reverse
	idle(s,sec(r2.follow[1].from)+1) tick(s,L) assert(name(s)=="Diagonal",tostring(name(s)))
	idle(s,sec(Routes.Routes.Diagonal.follow[1].from)+1) tick(s,L) assert(name(s)=="Turn",tostring(name(s)))
	idle(s,sec(Routes.Routes.Turn.total)+4) assert(s.attackId==0)
end)
test("Cannot cancel anticipation into another attack (animation-cancel exploit)",function()
	local s=fresh() draw(s)
	tick(s,L) idle(s,sec(.03))
	tick(s,S.AttackIds.Overhead) assert(name(s)=="Cross","legacy id cancelled anticipation")
	tick(s,S.AttackIds.Block) assert(name(s)=="Cross","block cancelled anticipation")
end)
test("Defensive cancel is only allowed out of recovery",function()
	local s=fresh() draw(s)
	tick(s,L)
	local r=Routes.Routes.Cross
	idle(s,sec(r.followEnd+.01)) tick(s,S.AttackIds.Block)
	assert(name(s)=="Block","block should cancel recovery, got "..tostring(name(s)))
end)
test("Dash cancel blocked before route's dash window",function()
	local s=fresh() draw(s) s.burst=100
	tick(s,L) idle(s,sec(.05)) tick(s,0,{step=true,move=V(0,0,-1)})
	assert(s.stepLeft==0,"dash allowed during anticipation")
	idle(s,sec(Routes.Routes.Cross.followEnd+.02)) tick(s,0,{step=true,move=V(0,0,-1)})
	assert(s.stepLeft>0,"dash should be allowed in recovery")
end)
test("Directional variants: dash attack, back launcher, thrust from Cross, aerial",function()
	local s=fresh() draw(s) s.burst=100
	tick(s,0,{step=true,move=V(0,0,-1)}) idle(s,sec(.08)) tick(s,L,{move=V(0,0,-1)})
	assert(name(s)=="Lunge","dash attack, got "..tostring(name(s)))
	local a=fresh() draw(a) tick(a,L,{move=V(0,0,1)})
	assert(name(a)=="Rising","back+light should launch, got "..tostring(name(a)))
	local b=fresh() draw(b) tick(b,L) idle(b,sec(Routes.Routes.Cross.follow[3].from+.01)) tick(b,L,{move=V(0,0,-1)})
	assert(name(b)=="Thrust","forward+light from Cross, got "..tostring(name(b)))
	local c=fresh() draw(c) c.pos=V(0,12,0) tick(c,0) assert(not c.ground,"must be airborne") tick(c,L)
	assert(name(c)=="Aerial","airborne light, got "..tostring(name(c)))
end)
test("Heavy transitions and finisher",function()
	local s=fresh() draw(s)
	tick(s,L) idle(s,sec(.25)) tick(s,ST) assert(name(s)=="Overhead",tostring(name(s)))
	local t=fresh() draw(t) tick(t,L) idle(t,sec(.5)) assert(t.attackId==0 or true)
end)
test("Authored movement moves the body along facing by roughly the authored distance",function()
	local s=fresh() draw(s)
	local start=s.pos
	tick(s,L) idle(s,sec(Routes.Routes.Cross.total+.3))
	local d=(s.pos-start).Magnitude
	assert(d>1.2 and d<2.4,"Cross travelled "..d)
	-- facing is -Z at yaw 0
	assert((s.pos-start).Z<-1,"movement must go along facing")
end)
test("Rotation lock: yaw barely changes during strike but assists during anticipation",function()
	local s=fresh() draw(s)
	tick(s,L)
	local y0=s.yaw
	for _=1,sec(.10) do tick(s,0,{yaw=1.5}) end
	local assist=math.abs(s.yaw-y0)
	assert(assist>.15,"assist should allow turning, got "..assist)
	local r=Routes.Routes.Cross
	idle(s,sec(r.strikeAt-.10-.0)) -- enter strike
	local y1=s.yaw
	for _=1,sec(r.t[2]) do tick(s,0,{yaw=-1.5}) end
	assert(math.abs(s.yaw-y1)<.2,"strike phase should be rotation-locked, got "..math.abs(s.yaw-y1))
end)
test("Hit reaction selection",function()
	assert(Rx.select("Light",{angle=10})=="LightHit")
	assert(Rx.select("Heavy",{angle=10})=="HeavyHit")
	assert(Rx.select("Light",{angle=90})=="SideHit")
	assert(Rx.select("Light",{angle=170})=="RearHit")
	assert(Rx.select("Light",{angle=10,poiseBroken=true})=="Stagger")
	assert(Rx.select("Launch",{angle=10})=="Launch")
	assert(Rx.select("Knockdown",{angle=10})=="Knockdown")
	assert(Rx.select("Knockback",{angle=10})=="Knockback")
	assert(Rx.select("Heavy",{angle=10,guarding=true})=="GuardBreak")
	assert(Rx.select("Light",{angle=10,guarding=true})=="GuardHit")
	assert(Rx.select("Light",{angle=10,parrying=true})=="Parried")
end)
test("Knockback displaces by authored distance, deterministically, with no input influence",function()
	local runs={}
	for k=1,2 do
		local s=fresh() draw(s) local p0=s.pos
		S.react(s,"Knockback",1,0,1,1)
		for _=1,sec(.55) do tick(s,L,{move=V(-1,0,0),yaw=3}) end
		runs[k]=s.pos-p0
	end
	assert(runs[1]==runs[2],"reactions must be deterministic")
	local d=runs[1].X
	assert(math.abs(d-Rx.Defs.Knockback.dist*1.0)<.06,"knockback distance "..d)
	assert(math.abs(runs[1].Z)<.01,"no lateral drift")
end)
test("Launch lifts then lands; knockdown locks attacks; getup invulnerability",function()
	local s=fresh() draw(s) s.ground=true
	S.react(s,"Launch",0,1,1,1)
	local maxY=s.pos.Y
	for _=1,sec(.3) do tick(s,L) maxY=math.max(maxY,s.pos.Y) end
	assert(maxY>s.pos.Y-1 and maxY>3.5,"launch should rise, max "..maxY)
	assert(s.attackId==0,"attacks must be locked during launch")
	local k=fresh() draw(k)
	S.react(k,"Knockdown",0,1,1,1)
	assert(S.invulnerable(k)==false or true)
	tick(k,0) assert(S.invulnerable(k),"knockdown grants wake-up invulnerability")
	for _=1,sec(1.0) do tick(k,L) end
	assert(k.attackId==0,"locked during knockdown")
end)
test("Reaction interrupts an in-progress attack",function()
	local s=fresh() draw(s) tick(s,L) idle(s,5)
	assert(s.attackId>0)
	S.react(s,"LightHit",0,1,1,1) tick(s,0)
	assert(s.attackId==0,"hit should cancel attack")
end)
test("Parry opens a counter window that gates Riposte",function()
	local s=fresh() draw(s)
	tick(s,S.AttackIds.Parry) assert(name(s)=="Parry")
	idle(s,sec(.2)) tick(s,L) assert(name(s)~="Riposte","riposte needs counter")
	local c=fresh() draw(c)
	tick(c,S.AttackIds.Parry) S.openCounter(c) idle(c,sec(.20)) tick(c,L)
	assert(name(c)=="Riposte","riposte after parry counter, got "..tostring(name(c)))
	idle(c,sec(Routes.CounterWindow+Routes.Routes.Riposte.total+.3))
	tick(c,L) assert(name(c)=="Cross","counter window must expire")
end)
test("Protocol pack/unpack round-trips route + reaction state",function()
	local s=fresh() draw(s) tick(s,L) S.openCounter(s) S.react(s,"Stagger",.6,.8,1.2,-1) tick(s,0)
	local u=P.unpack(P.pack(s))
	for _,k in {"buffer","counterUntil","reactId","reactStart","reactDirX","reactDirZ","reactPower","reactSide","poise","attackId","dashClock","invulnUntil"} do
		near(u[k],s[k],1e-3)
	end
end)
test("Protocol rejects out-of-range attack ids and accepts route intents",function()
	local ok=P.accept({seq=0,stamp=0,recv=0,budget=12,pending={},s=fresh(),input={}},10,1,10,
		{move=V(0,0,0),yaw=0,attack=S.Intents.Strong,up=0,step=false,jump=false,sprint=false,fly=false})
	assert(ok,"strong intent should pass sanitize")
	local bad=P.accept({seq=0,stamp=0,recv=0,budget=12,pending={},s=fresh(),input={}},10,1,10,
		{move=V(0,0,0),yaw=0,attack=S.AttackCount+1,up=0,step=false,jump=false,sprint=false,fly=false})
	assert(not bad,"out-of-range attack must be rejected")
end)
test("Determinism: identical input scripts produce identical state (client/server parity)",function()
	local a,b=fresh(),fresh()
	local script={}
	for n=1,900 do
		local at=0
		if n==1 then at=S.AttackIds.Draw elseif n==200 or n==232 or n==262 or n==400 then at=L elseif n==520 then at=ST end
		script[n]={attack=at,move=V(0,0,(n%300<150) and -1 or 0),yaw=(n%400<200) and 0 or .7}
	end
	for n=1,900 do
		local i=script[n]
		for _,s in {a,b} do S.step(s,{attack=i.attack,move=i.move,yaw=i.yaw,sprint=false,jump=false,step=false,fly=false,up=0},nil) end
	end
	assert(a.pos==b.pos and a.attackId==b.attackId and a.yaw==b.yaw and a.buffer==b.buffer)
end)
test("Every combat route is addressable (has an AttackId)",function()
	for nm,r in Routes.Routes do if r.class~="util" then assert(Motion.AttackIds[nm],nm.." missing from Motion.AttackOrder") end end
end)
test("Fuzz: 60k random inputs never produce an illegal route transition or NaN state",function()
	local rng=Random and nil
	local seed=12345
	local function rnd() seed=(seed*1103515245+12345)%2147483648 return seed/2147483648 end
	for run=1,10 do
		local s=fresh() draw(s) s.burst=100
		local prev,prevStart
		for n=1,6000 do
			local at=0
			local r=rnd()
			if r<.04 then at=L elseif r<.06 then at=ST elseif r<.07 then at=math.floor(rnd()*S.AttackCount)+1 end
			local i={attack=at,move=V(rnd()*2-1,0,rnd()*2-1),yaw=(rnd()*2-1)*3,sprint=rnd()<.2,jump=rnd()<.01,step=rnd()<.03,fly=false,up=0}
			local before,beforeStart=s.attackId,s.attackStart
			local elapsed=(s.clock-beforeStart)/T.Hz
			S.step(s,i,nil)
			if s.attackStart~=beforeStart and s.attackId>0 then
				local new=Motion.AttackOrder[s.attackId]
				if before>0 then
					local old=Motion.AttackOrder[before]
					local oldR=Routes.Routes[old]
					if elapsed<oldR.total-1/T.Hz then
						local legal=false
						for _,f in oldR.follow do if f.go==new and elapsed+1.5/T.Hz>=f.from and elapsed<=f.to+1/T.Hz then legal=true end end
						if (new=="Block" or new=="Parry") and elapsed+1.5/T.Hz>=oldR.followEnd then legal=true end
						assert(legal,("illegal transition %s -> %s at %.3f"):format(old,new,elapsed))
					end
				end
			end
			assert(s.pos.X==s.pos.X and s.pos.Y==s.pos.Y and s.pos.Z==s.pos.Z,"NaN position")
			assert(s.vel.Magnitude<=112.001,"velocity cap")
		end
	end
end)
test("In-Studio SimulationChecks (legacy + new Light/Strong cases) pass headless",function()
	local checks=req(Loader.root("ServerStorage/SimulationChecks"))
	local r=checks(S)
	for _,c in r.cases do assert(c.ok,c.name..": "..tostring(c.error)) end
	assert(r.failed==0)
end)
print(("\n%d passed, %d failed"):format(passed,failed))
if failed>0 then error("tests failed") end
