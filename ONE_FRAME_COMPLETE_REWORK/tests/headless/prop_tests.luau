-- Headless tests for the intelligent prop population plan (pure data).
local Loader=require("./loader")
local L=Loader.require(Loader.root("ReplicatedStorage/OneFrame/World/Layout"))
local passed,failed=0,0
local function test(n,f) local ok,e=pcall(f) if ok then passed+=1 print("PASS  "..n) else failed+=1 print("FAIL  "..n.."\n      "..tostring(e)) end end
local W=L.generate()
local P=W.propPlan
local LIB={awning=1,bambooCluster=1,bankStone=1,barrel=1,basket=1,belongings=1,bench=1,branch=1,brokenCart=1,bucket=1,bush=1,campfire=1,cart=1,crate=1,dock=1,fallenTree=1,fence=1,fern=1,flower=1,grass=1,hangLantern=1,leaves=1,mushroom=1,offeringBox=1,pot=1,prayerRack=1,reeds=1,restArea=1,root=1,rope=1,ruinedDecor=1,sign=1,signpost=1,stall=1,statue=1,stoneLantern=1,stones=1,stump=1,supplies=1,table=1,tools=1,stoneMarker=1,roadsideShrine=1,brokenFence=1,firewood=1}
test("plan is deterministic",function()
	local W2=L.generate()
	assert(#W2.propPlan==#P)
	for i,o in P do local q=W2.propPlan[i] assert(o.kind==q.kind and math.abs(o.x-q.x)<1e-9 and math.abs(o.z-q.z)<1e-9) end
end)
test("plan validates with layout",function() assert(#L.validate(W)==0,table.concat(L.validate(W),"; ")) end)
test("enough props and variety",function()
	assert(#P>=150,"count "..#P)
	local k={} for _,o in P do k[o.kind]=true end
	local n=0 for _ in k do n+=1 end
	assert(n>=25,"variety "..n)
end)
test("every prop kind has a library builder",function()
	for _,o in P do assert(LIB[o.kind],"no builder for "..o.kind) end
end)
test("props excluded from lab / river water / road centre",function()
	for i,o in P do
		assert(not L.inLab(o.x,o.z,0),"prop "..i.." in lab")
		assert(L.riverDist(o.x,o.z)>-0.6,"prop "..i.." submerged "..o.kind)
		assert(L.roadDist(o.x,o.z)>0.5,"prop "..i.." on road centre "..o.kind)
	end
end)
test("minimum spacing respected (no overlaps)",function()
	for i=1,#P do for j=i+1,#P do
		local a,b=P[i],P[j]
		local d=math.sqrt((a.x-b.x)^2+(a.z-b.z)^2)
		assert(d>=1.8,"overlap "..i.."/"..j.." d="..d)
	end end
end)
test("region coverage",function()
	local regs={} for _,o in P do regs[o.region]=true end
	for _,r in {"Village","Forest","ShrineMountain","Road","RiverFalls","Story"} do assert(regs[r],"missing region "..r) end
end)
test("scale + variant variation present",function()
	local scales,variants={},{}
	for _,o in P do scales[math.floor(o.scale*10)]=true variants[o.variant]=true end
	local ns,nv=0,0 for _ in scales do ns+=1 end for _ in variants do nv+=1 end
	assert(ns>=3 and nv>=3,"insufficient variation")
end)
print(("\n%d passed, %d failed"):format(passed,failed))
if failed>0 then error("prop tests failed") end
