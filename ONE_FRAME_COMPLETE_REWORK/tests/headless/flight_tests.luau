-- Headless tests for the authored flight state machine (pure Simulation + Flight).
local Loader=require("./loader")
local root=Loader.root("ReplicatedStorage/OneFrame")
local req=Loader.require
local S=req(root.Simulation)
local T=req(root.Tuning)
local P=req(root.Protocol)
local F=req(root.Flight)
local V=Loader.shim.Vector3.new
local passed,failed=0,0
local function test(name,f)
	local ok,err=pcall(f)
	if ok then passed+=1 print("PASS  "..name) else failed+=1 print("FAIL  "..name.."\n      "..tostring(err)) end
end
local function near(a,b,e) assert(math.abs(a-b)<=(e or 1e-3),("expected %s ~ %s"):format(a,b)) end
local function fresh() return S.new(V(0,3,0),0) end
local function step(s,o)
	local i={attack=0,move=V(0,0,0),yaw=s.yaw,sprint=false,jump=false,step=false,fly=false,up=0}
	if o then for k,v in o do i[k]=v end end
	S.step(s,i,nil)
end
local function fly(s,n,o) for _=1,n do step(s,o or {fly=true}) end end

test("takeoff enters phase 1 from ground then leaves it",function()
	local s=fresh()
	step(s,{fly=true})
	assert(s.flightPhase==1,"expected takeoff, got "..s.flightPhase)
	assert(s.flight==true)
	fly(s,40,{fly=true})
	assert(s.flightPhase~=1,"still in takeoff after .66s")
	assert(s.pos.Y>3.5,"did not rise")
end)
test("sustained climb gains altitude without spending burst",function()
	local s=fresh() s.burst=0
	fly(s,180,{fly=true,up=1})
	assert(s.flight==true,"flight dropped")
	assert(s.pos.Y>40,"altitude "..s.pos.Y)
	assert(s.burst>=0,"burst spent")
end)
test("cruise reaches forward flight speed",function()
	local s=fresh()
	fly(s,30,{fly=true,up=1})
	fly(s,120,{fly=true,move=V(0,0,-1)})
	local sp=math.sqrt(s.vel.X^2+s.vel.Z^2)
	assert(sp>T.FlySpeed*.8,"cruise speed "..sp)
	assert(s.flightPhase==2,"expected cruise")
end)
test("boost exceeds base flight speed",function()
	local s=fresh()
	fly(s,30,{fly=true,up=1})
	fly(s,160,{fly=true,move=V(0,0,-1),sprint=true})
	local sp=math.sqrt(s.vel.X^2+s.vel.Z^2)
	assert(sp>T.FlySpeed*1.2,"boost speed "..sp)
	assert(s.flightBoost>.5,"boost not engaged")
end)
test("hover settles velocity and holds altitude",function()
	local s=fresh()
	fly(s,40,{fly=true,up=1})
	fly(s,90,{fly=true}) -- no move, no up -> hover
	assert(s.flightPhase==3,"expected hover, got "..s.flightPhase)
	local y0=s.pos.Y
	fly(s,60,{fly=true})
	assert(math.abs(s.pos.Y-y0)<1.5,"altitude drifted "..(s.pos.Y-y0))
	assert(math.sqrt(s.vel.X^2+s.vel.Z^2)<1,"hover not still")
end)
test("bank leans into the turn and is bounded",function()
	local s=fresh()
	fly(s,30,{fly=true,up=1})
	fly(s,80,{fly=true,move=V(0,0,-1)})
	for _=1,40 do step(s,{fly=true,move=V(0,0,-1),yaw=s.yaw+.6}) end
	assert(math.abs(s.flightBank)<=T.FlyBankMax+1e-6,"bank unbounded "..s.flightBank)
	assert(s.flightBank*s.turn>=-1e-6,"bank opposes turn")
	assert(math.abs(s.flightBank)>.02,"no bank produced")
end)
test("landing descends and touches down to phase 0",function()
	local s=fresh()
	fly(s,60,{fly=true,up=1})
	assert(s.pos.Y>10)
	fly(s,240,{fly=false})
	assert(s.flightPhase==0,"did not land, phase "..s.flightPhase)
	assert(s.ground==true,"not grounded after landing")
end)
test("ceiling clamps vertical velocity",function()
	local s=fresh()
	fly(s,30,{fly=true,up=1})
	s.pos=V(s.pos.X,T.FlyCeiling+5,s.pos.Z)
	step(s,{fly=true,up=1})
	assert(s.vel.Y<=0.001,"climbed through ceiling "..s.vel.Y)
end)
test("flight drains exertion over time",function()
	local s=fresh()
	fly(s,30,{fly=true,up=1})
	local e0=s.exertion
	fly(s,180,{fly=true,move=V(0,0,-1)})
	assert(s.exertion<e0-2,"exertion did not drain "..s.exertion)
end)
test("empty exertion forces landing and locks re-takeoff",function()
	local s=fresh()
	fly(s,30,{fly=true,up=1})
	s.exertion=0
	step(s,{fly=true,up=1})
	assert(s.flightPhase==4,"not forced to land")
	assert(s.flightLock==1,"not locked")
end)
test("takeoff refused below minimum exertion",function()
	local s=fresh() s.exertion=5
	step(s,{fly=true})
	assert(s.flightPhase==0,"took off without energy")
	assert(s.flight==false)
end)
test("reaction aborts flight",function()
	local s=fresh()
	fly(s,40,{fly=true,up=1})
	assert(s.flightPhase>0)
	S.react(s,"Knockback",0,1,1,1)
	step(s,{fly=true})
	assert(s.flightPhase==0,"flight survived a hit")
end)
test("protocol round-trips flight state",function()
	local s=fresh()
	fly(s,80,{fly=true,move=V(0,0,-1),up=1})
	local u=P.unpack(P.pack(s))
	for _,k in {"flightPhase","flightBank","flightPitch","flightAlt","flightBoost","flightLock"} do
		near(u[k],s[k],1e-2)
	end
end)
test("flight is deterministic (server/prediction parity)",function()
	local a,b=fresh(),fresh()
	for n=1,400 do
		local o={fly=(n>20 and n<360),up=(n%120<60) and 1 or 0,move=V(0,0,(n%200<100) and -1 or 0),yaw=(n%300<150) and 0 or .5,sprint=(n%90<45)}
		step(a,o) step(b,o)
	end
	near(a.pos.X,b.pos.X,1e-6) near(a.pos.Y,b.pos.Y,1e-6) near(a.pos.Z,b.pos.Z,1e-6)
	near(a.flightPhase,b.flightPhase,0) near(a.flightBank,b.flightBank,1e-6)
end)
test("prediction resync mid-flight matches uninterrupted sim",function()
	local a,b=fresh(),fresh()
	for n=1,150 do local o={fly=true,up=1,move=V(0,0,-1)} step(a,o) step(b,o) end
	b=P.unpack(P.pack(a)) -- client snaps to server snapshot
	for n=1,150 do local o={fly=true,move=V(0,0,-1),yaw=.3} step(a,o) step(b,o) end
	near(a.pos.Y,b.pos.Y,1e-4) near(a.flightPhase,b.flightPhase,0)
end)
test("flight never produces NaN",function()
	local s=fresh()
	for n=1,600 do
		step(s,{fly=(n%7~=0),up=(n%50<25) and 1 or -1,move=V(math.sin(n),0,math.cos(n)),yaw=n*.01,sprint=(n%3==0)})
		assert(s.pos.Y==s.pos.Y and s.vel.Y==s.vel.Y,"NaN in flight")
		assert(s.flightPhase>=0 and s.flightPhase<=4,"bad phase "..s.flightPhase)
	end
end)
print(("\n%d passed, %d failed"):format(passed,failed))
if failed>0 then os.exit(1) end
