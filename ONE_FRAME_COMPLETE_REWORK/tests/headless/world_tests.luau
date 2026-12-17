local Loader=require("./loader")
local root=Loader.root("ReplicatedStorage/OneFrame")
local L=Loader.require(root.World.Layout)
local passed,failed=0,0
local function test(name,f)
	local ok,err=pcall(f)
	if ok then passed+=1 print("PASS  "..name) else failed+=1 print("FAIL  "..name.."\n      "..tostring(err)) end
end
local W
test("layout generates deterministically",function()
	W=L.generate()
	local W2=L.generate()
	assert(#W.bamboo==#W2.bamboo and #W.sakura==#W2.sakura and W.bamboo[1].x==W2.bamboo[1].x)
	assert(#W.bamboo>150,"bamboo "..#W.bamboo)
end)
test("layout validates",function()
	local errs=L.validate(W)
	assert(#errs==0,table.concat(errs,"; "))
end)
test("lab floor stays flat at y=1 (existing lab preserved)",function()
	for x=-48,48,8 do for z=-136,18,8 do
		assert(math.abs(L.height(x,z)-1)<.05,("lab terrain %d,%d = %f"):format(x,z,L.height(x,z)))
	end end
end)
test("heights finite and bounded",function()
	for x=-256,256,16 do for z=-256,256,16 do
		local h=L.height(x,z) assert(h==h and h>-20 and h<260,("h(%d,%d)=%s"):format(x,z,tostring(h)))
	end end
end)
test("river centre is below water level",function()
	for _,p in L.River.pts do assert(L.height(p[1],p[2])<L.BaseY-2,"river bed high at "..p[1]) end
end)
print(("\n%d passed, %d failed"):format(passed,failed))
if failed>0 then error("tests failed") end
