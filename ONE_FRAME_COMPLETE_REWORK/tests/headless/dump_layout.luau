-- prints layout + sampled heightmap as JSON for tools/plot_layout.py
local Loader=require("./loader")
local root=Loader.root("ReplicatedStorage/OneFrame")
local L=Loader.require(root.World.Layout)
local W=L.generate()
local out={}
local function pts(list,f) local t={} for _,o in list do t[#t+1]=f(o) end return table.concat(t,",") end
local h={}
for z=-256,256,8 do local row={} for x=-256,256,8 do row[#row+1]=("%.1f"):format(L.height(x,z)) end h[#h+1]="["..table.concat(row,",").."]" end
local function xz(o) return ("[%.1f,%.1f]"):format(o.x,o.z) end
print(("{\"height\":[%s],\"bamboo\":[%s],\"sakura\":[%s],\"houses\":[%s],\"pillars\":[%s],\"torii\":[%s],\"lanterns\":[%s],\"dummies\":[%s],\"rocks\":[%s],\"anom\":[%s],\"river\":%s,\"roads\":[%s]}")
 :format(table.concat(h,","),pts(W.bamboo,xz),pts(W.sakura,xz),pts(W.houses,xz),pts(W.pillars,xz),pts(W.torii,xz),pts(W.lanterns,xz),pts(W.dummies,xz),pts(W.rocks,xz),pts(W.anomalies,xz),
 "["..pts(L.River.pts,function(p) return ("[%d,%d]"):format(p[1],p[2]) end).."]",
 pts(L.Roads,function(r) return "["..pts(r.pts,function(p) return ("[%d,%d]"):format(p[1],p[2]) end).."]" end)))
