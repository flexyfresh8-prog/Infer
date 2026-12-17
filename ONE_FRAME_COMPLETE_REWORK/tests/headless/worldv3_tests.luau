-- Headless tests for rework v3 world additions: lakes, second bridge/road loop, towers, waterfall, fine grid.
local Loader=require("./loader")
local root=Loader.root("ReplicatedStorage/OneFrame")
local L=Loader.require(root.World.Layout)
local passed,failed=0,0
local function test(name,f)
	local ok,err=pcall(f)
	if ok then passed+=1 print("PASS  "..name) else failed+=1 print("FAIL  "..name.."\n      "..tostring(err)) end
end
local W=L.generate()
test("v3 layout still validates clean",function()
	local errs=L.validate(W)
	assert(#errs==0,table.concat(errs,"; "))
end)
test("lake bed is carved below the water line",function()
	local lk=L.Lakes[1]
	assert(L.height(lk.x,lk.z)<L.BaseY-1,"lake bed "..L.height(lk.x,lk.z))
	assert(L.lakeDist(lk.x,lk.z)<0,"centre not inside lake")
	assert(L.lakeDist(lk.x+lk.r+20,lk.z)>5,"far point not outside lake")
end)
test("lake is outside the lab and in bounds",function()
	local lk=L.Lakes[1]
	assert(not L.inLab(lk.x,lk.z,0))
	assert(math.abs(lk.x)<L.Half and math.abs(lk.z)<L.Half)
end)
test("second bridge spans water with ends on land",function()
	local b=L.Bridges[2]
	assert(L.riverDist(b.x,b.z)<-1,"centre not over water")
	assert(L.riverDist(b.x,b.z-b.length*.5-2)>1,"south end in water")
	assert(L.riverDist(b.x,b.z+b.length*.5+2)>1,"north end in water")
end)
test("village->temple road loop connects zones at both ends",function()
	local rd=L.Roads[#L.Roads]
	local s,e=rd.pts[1],rd.pts[#rd.pts]
	local function nearZone(p)
		for _,zn in L.Zones do if math.abs(p[1]-zn.x)<=zn.rx+2 and math.abs(p[2]-zn.z)<=zn.rz+2 then return true end end
		return false
	end
	assert(nearZone(s),"road start dead-ends")
	assert(nearZone(e),"road end dead-ends")
end)
test("watchtowers sit on buildable ground",function()
	assert(#W.towers>=2)
	for _,t in W.towers do
		assert(not L.inLab(t.x,t.z,0))
		assert(L.riverDist(t.x,t.z)>2)
		assert(L.slope(t.x,t.z)<.5,"tower slope "..L.slope(t.x,t.z))
	end
end)
test("waterfall landmark present and in bounds",function()
	assert(W.waterfall and W.waterfall.tiers>=3)
	assert(math.abs(W.waterfall.x)<L.Half and math.abs(W.waterfall.z)<L.Half)
end)
test("fine-grid params are sane",function()
	assert(L.StepFine<L.Step and L.StepFine>=2)
	assert(L.FineRadius>60 and L.FineRadius<L.Half)
end)
test("props avoid the new lake and road loop",function()
	for _,o in W.propPlan do
		assert(L.lakeDist(o.x,o.z)>-0.6,"prop in lake")
		assert(L.roadDist(o.x,o.z)>0.5,"prop on road centre")
	end
	assert(#W.propPlan>=150,"too few props "..#W.propPlan)
end)
test("generation remains deterministic with v3 content",function()
	local W2=L.generate()
	assert(#W.propPlan==#W2.propPlan and #W.towers==#W2.towers)
	assert(W.propPlan[1].x==W2.propPlan[1].x)
end)
print(("\n%d passed, %d failed"):format(passed,failed))
if failed>0 then os.exit(1) end
