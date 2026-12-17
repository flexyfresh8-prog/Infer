-- Headless VFX data checks: every route's slash profile exists, events are ordered inside the
-- route, effect events never precede the strike, heavy profiles are heavier than light ones.
local Loader=require("./loader")
local root=Loader.root("ReplicatedStorage/OneFrame")
local req=Loader.require
local Routes=req(root.Route.Routes)
local SP=req(root.VFX.SlashProfiles)
local passed,failed=0,0
local function test(name,f)
	local ok,err=pcall(f)
	if ok then passed+=1 print("PASS  "..name) else failed+=1 print("FAIL  "..name.."\n      "..tostring(err)) end
end
test("every route slash profile exists",function()
	for name,r in Routes.Routes do
		if r.slash then assert(SP.Profiles[r.slash],name.." -> missing profile "..tostring(r.slash)) end
	end
end)
test("events ordered, inside route, trail never before strike",function()
	for name,r in Routes.Routes do
		if not r.slash then continue end
		local ev=Routes.events(name)
		local last=-1
		local on
		for _,e in ev do
			assert(e.at>=last-1e-6,name.." events not ordered") last=e.at
			assert(e.at<=r.total+.1,name.." event beyond route end ("..e.kind..")")
			if e.kind=="trailOn" then on=e.at assert(e.at>=r.strikeAt-1e-6,name.." trail before strike") end
			if e.kind=="slash" or e.kind=="ground" then assert(on and e.at>=on,name.." effect before trail") end
		end
		assert(on,name.." has no trailOn")
	end
end)
test("heavy/finisher profiles outweigh light",function()
	local function w(p) return p.core.width+p.aura.width+p.smoke.width end
	assert(w(SP.Profiles.HeavyVertical)>w(SP.Profiles.FastHorizontal)*1.5)
	assert(w(SP.Profiles.Finisher)>w(SP.Profiles.FastHorizontal)*1.5)
	assert(SP.Profiles.HeavyVertical.sparks>SP.Profiles.FastHorizontal.sparks)
end)
test("profiles are mutually distinct",function()
	local seen={}
	for n,p in SP.Profiles do
		local key=table.concat({p.core.life,p.core.width,p.aura.width,p.core.from,p.core.to,p.sparks},"|")
		assert(not seen[key],n.." duplicates "..tostring(seen[key])) seen[key]=n
	end
end)
test("layers valid ranges",function()
	for n,p in SP.Profiles do
		for _,l in {"core","aura","smoke","echo"} do
			local x=p[l]
			assert(x.life>0 and x.width>0 and x.from>=-.5 and x.to<=1.8 and x.t0>=0 and x.t0<=1,n.."."..l)
		end
	end
end)
test("every slash profile's sound exists in the sound bank",function()
	local Snd=req(root.VFX.Sound)
	for n,p in SP.Profiles do assert(Snd.Bank[p.sound],n.." -> missing sound "..tostring(p.sound)) end
	for _,k in {"Hit","HitHeavy","Block","Parry","GuardBreak","Death","Jump","Land","Dash","Break"} do assert(Snd.Bank[k],k) end
end)
print(("\n%d passed, %d failed"):format(passed,failed))
if failed>0 then error("tests failed") end
