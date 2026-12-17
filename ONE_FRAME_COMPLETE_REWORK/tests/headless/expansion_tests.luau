-- Headless tests for rework v2: lifecycle variants, aerial finisher, parry-counter chain, get-up.
local Loader=require("./loader")
local root=Loader.root("ReplicatedStorage/OneFrame")
local req=Loader.require
local S=req(root.Simulation)
local Routes=req(root.Route.Routes)
local Rx=req(root.Route.Reactions)
local Motion=req(root.Motion)
local T=req(root.Tuning)
local SP=req(root.VFX.SlashProfiles)
local passed,failed=0,0
local function test(name,f)
	local ok,err=pcall(f)
	if ok then passed+=1 print("PASS  "..name) else failed+=1 print("FAIL  "..name.."\n      "..tostring(err)) end
end
local V=Loader.shim.Vector3.new
local function fresh() return S.new(V(0,3,0),0) end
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

test("AttackOrder append-only integrity + derived intent ids",function()
	local first16={"Cross","Reverse","Overhead","Rising","Diagonal","Thrust","Heavy","Lunge","Turn","Aerial","Block","Parry","Draw","Sheathe","Riposte","Swing"}
	for i,n in first16 do assert(Motion.AttackOrder[i]==n,"reordered id "..i) end
	assert(#Motion.AttackOrder==24)
	assert(Routes.IntentBase==24 and L==25 and ST==26)
	assert(S.AttackCount==26)
	for _,n in {"DrawQuick","DrawCombat","DrawSlow","SheatheSlow","SheathePostCombat","Chiburi","Plunge","Recover"} do
		assert(Motion.AttackIds[n],n.." missing id")
	end
end)
test("New routes are backed by moves with coherent phases",function()
	for _,n in {"Plunge","Recover","DrawQuick","DrawCombat","DrawSlow","SheatheSlow","SheathePostCombat","Chiburi"} do
		local r=Routes.Routes[n]
		assert(r and Motion.Moves[n],n)
		assert(math.abs(r.total-(r.t[1]+r.t[2]+r.t[3]+r.t[4]))<1e-6,n)
		if r.hit then assert(r.hit.start>=r.strikeAt-1e-6 and r.hit.finish<=r.strikeEnd+1e-6,n) end
	end
	assert(Routes.Routes.Plunge.air and Routes.Routes.Plunge.ground)
end)
test("Plunge slash profile exists and events stay inside the route",function()
	assert(SP.Profiles.Plunge)
	local r=Routes.Routes.Plunge
	local on
	for _,e in Routes.events("Plunge") do
		assert(e.at<=r.total+.1)
		if e.kind=="trailOn" then on=e.at assert(e.at>=r.strikeAt-1e-6) end
		if e.kind=="slash" or e.kind=="ground" then assert(on and e.at>=on) end
	end
	assert(on)
end)
test("Standing draw stays Draw; sprint draw becomes DrawQuick",function()
	local a=fresh() tick(a,L) assert(name(a)=="Draw","standing draw changed")
	local b=fresh() tick(b,L,{sprint=true}) assert(name(b)=="DrawQuick","sprint draw not quick")
end)
test("Draw variants gated: cannot draw while drawn; can while sheathed",function()
	local s=fresh() draw(s)
	tick(s,Motion.AttackIds.DrawQuick) assert(name(s)~="DrawQuick","drew while drawn")
	local q=fresh() tick(q,Motion.AttackIds.DrawCombat) assert(name(q)=="DrawCombat","direct combat draw blocked")
end)
test("Sheathe after recent combat uses SheathePostCombat; Chiburi needs drawn sword",function()
	local s=fresh() draw(s)
	tick(s,L) idle(s,sec(Routes.Routes.Cross.total)+2)
	tick(s,Motion.AttackIds.Sheathe)
	assert(name(s)=="SheathePostCombat","post-combat sheathe not selected, got "..tostring(name(s)))
	local q=fresh() tick(q,Motion.AttackIds.Chiburi) assert(q.attackId==0,"chiburi while sheathed")
	draw(q) tick(q,Motion.AttackIds.Chiburi) assert(name(q)=="Chiburi","chiburi while drawn failed")
end)
test("Aerial chains into Plunge finisher in the air",function()
	local s=fresh() draw(s)
	tick(s,0,{jump=true})
	tick(s,L) assert(name(s)=="Aerial","airborne Light not Aerial, got "..tostring(name(s)))
	idle(s,sec(.32))
	tick(s,ST) assert(name(s)=="Plunge","Aerial->Plunge failed, got "..tostring(name(s)))
end)
test("Strong while airborne opens Plunge directly",function()
	local s=fresh() draw(s)
	tick(s,0,{jump=true})
	tick(s,ST) assert(name(s)=="Plunge","airborne Strong not Plunge")
end)
test("Riposte now chains into Reverse (parry-counter is not a dead end)",function()
	local s=fresh() draw(s)
	tick(s,Motion.AttackIds.Riposte)
	idle(s,sec(.32))
	tick(s,L) assert(name(s)=="Reverse","Riposte->Reverse failed, got "..tostring(name(s)))
end)
test("Knockdown chains into authored Recovery get-up with brief invulnerability",function()
	local s=fresh() draw(s)
	S.react(s,"Knockdown",0,1,1,1)
	idle(s,sec(1.70)+4)
	assert(Rx.Order[s.reactId]=="Recovery","get-up not chained, got "..tostring(Rx.Order[s.reactId]))
	assert(S.invulnerable(s),"get-up should grant brief invulnerability")
	idle(s,sec(.55)+4)
	assert(S.reactionOf(s)==nil,"Recovery did not finish")
end)
test("Recovery locks attacks during get-up but releases after",function()
	local s=fresh() draw(s)
	S.react(s,"Knockdown",0,1,1,1)
	idle(s,sec(1.70)+4)
	tick(s,L) assert(s.attackId==0,"attacked during get-up")
	idle(s,sec(.55)+4)
	tick(s,L) assert(s.attackId>0,"cannot attack after get-up completes")
end)
print(("\n%d passed, %d failed"):format(passed,failed))
if failed>0 then error("expansion tests failed") end
