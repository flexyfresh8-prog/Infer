-- ONE FRAME | World builder (server). Turns World/Layout data into Terrain + Parts.
-- Unverified in Studio (no Roblox runtime was available when this was written): see docs/KNOWN_LIMITATIONS.md.
-- Design rules: every placement comes from Layout (no random scatter here); structures are anchored,
-- non-colliding where decorative; only a limited number of PointLights exist; nothing glows except
-- small deliberate accents (lantern fire boxes, arena sigil, anomaly shards).
local Tags=game:GetService("CollectionService")
local Lighting=game:GetService("Lighting")
local RS=game:GetService("ReplicatedStorage")
local SS=game:GetService("ServerStorage")
local L=require(RS.OneFrame.World.Layout)
local B={}
local V,CF,A=Vector3.new,CFrame.new,CFrame.Angles
local RGB=Color3.fromRGB
local M=Enum.Material
local C={
	stone=RGB(58,56,68), stoneDark=RGB(36,34,46), moss=RGB(44,58,52), wood=RGB(40,26,30), woodLight=RGB(74,50,44),
	verm=RGB(122,30,42), roof=RGB(30,32,50), gold=RGB(170,138,80), paper=RGB(190,180,170), bamboo=RGB(52,76,60),
	bambooLeaf=RGB(58,92,70), trunk=RGB(40,28,34), sakura=RGB(168,100,134), sakuraPale=RGB(206,150,170),
	crimson=RGB(138,22,44), violet=RGB(104,52,176), fire=RGB(214,140,70),
	pine=RGB(46,78,52), leaf=RGB(64,96,58), maple=RGB(178,60,48),
}

local CFG
pcall(function() CFG=require(RS.OneFrame.Config) end)
local PARTICLE_BUDGET=math.clamp((CFG and CFG.ParticleRate) or 120,40,220)
local LIGHT_MAX=26
local emitters=0
local lit=0
local vegN=0
local function addLight(parent,range,brightness,color)
	if lit>=LIGHT_MAX then return nil end
	local l=Instance.new("PointLight") l.Range=range l.Brightness=brightness l.Color=color l.Shadows=false l.Parent=parent
	lit+=1
	return l
end
local function petals(parent,color,rate)
	if emitters>=PARTICLE_BUDGET then return end
	emitters+=1
	local a=Instance.new("Attachment") a.Parent=parent
	local e=Instance.new("ParticleEmitter") e.Texture="rbxasset://textures/particles/sparkles_main.dds"
	e.Rate=rate e.Lifetime=NumberRange.new(4,7) e.Speed=NumberRange.new(.5,1.5) e.SpreadAngle=Vector2.new(180,180)
	e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.35),NumberSequenceKeypoint.new(1,.2)})
	e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.2),NumberSequenceKeypoint.new(.8,.4),NumberSequenceKeypoint.new(1,1)})
	e.Color=ColorSequence.new(color) e.LightEmission=.15 e.Drag=1.5 e.Acceleration=Vector3.new(0,-1.2,0)
	e.RotSpeed=NumberRange.new(-60,60) e.Rotation=NumberRange.new(0,360) e.LockedToPart=false e.Parent=a
	return e
end

local root -- Folder in workspace
local function folder(name,parent)
	local f=Instance.new("Folder") f.Name=name f.Parent=parent or root return f
end
local function part(parent,name,size,cf,color,mat,o)
	local p=Instance.new("Part")
	p.Name=name p.Size=size p.CFrame=cf p.Color=color p.Material=mat or M.Slate
	p.Anchored=true p.CanCollide=not (o and o.decor) p.CanQuery=false p.TopSurface=Enum.SurfaceType.Smooth p.BottomSurface=Enum.SurfaceType.Smooth
	if o then
		if o.shape then p.Shape=o.shape end
		if o.transparency then p.Transparency=o.transparency end
		if o.noShadow then p.CastShadow=false end
		if o.collide~=nil then p.CanCollide=o.collide end
		if o.tag then Tags:AddTag(p,o.tag) end
	end
	p.CanQuery=p.CanCollide
	p.Parent=parent
	return p
end
local function cyl(parent,name,h,d,cf,color,mat,o)
	o=o or {} o.shape=Enum.PartType.Cylinder
	-- Roblox cylinders run along X; rotate so the axis is vertical
	return part(parent,name,V(h,d,d),cf*A(0,0,math.pi/2),color,mat,o)
end
local function ground(x,z) return L.height(x,z) end
local function yield(n,every,counter) counter.n+=1 if counter.n%every==0 then task.wait() end end

-- ===== Lighting / sky =====
function B.lighting()
	Lighting.ClockTime=21.4 Lighting.Brightness=1.1 Lighting.GeographicLatitude=35
	Lighting.Ambient=RGB(38,30,62) Lighting.OutdoorAmbient=RGB(46,38,76)
	Lighting.ColorShift_Top=RGB(70,50,120) Lighting.EnvironmentDiffuseScale=.5 Lighting.EnvironmentSpecularScale=.4
	Lighting.GlobalShadows=true Lighting.ShadowSoftness=.25
	for _,c in Lighting:GetChildren() do if c:IsA("Atmosphere") then c:Destroy() end end
	local a=Instance.new("Atmosphere")
	a.Name="OF_Atmosphere" a.Density=.34 a.Offset=.25 a.Color=RGB(52,38,84) a.Decay=RGB(22,16,40) a.Glare=0 a.Haze=2.2
	a.Parent=Lighting
	-- Grade/Bloom/DOF/SunRays are owned client-side by World/Atmosphere (quality-scaled). Server sets only
	-- base light + atmosphere + sky here, so we never double-apply post effects.
	for _,n in {"OF_CC","OF_Bloom","OF_DOF"} do local o=Lighting:FindFirstChild(n) if o then o:Destroy() end end
	local sky=Lighting:FindFirstChild("OF_Sky") or Instance.new("Sky") sky.Name="OF_Sky"
	sky.SkyboxBk="rbxasset://textures/sky/sky51_bk.tex" sky.SkyboxDn="rbxasset://textures/sky/sky51_dn.tex"
	sky.SkyboxFt="rbxasset://textures/sky/sky51_ft.tex" sky.SkyboxLf="rbxasset://textures/sky/sky51_lf.tex"
	sky.SkyboxRt="rbxasset://textures/sky/sky51_rt.tex" sky.SkyboxUp="rbxasset://textures/sky/sky51_up.tex"
	sky.StarCount=3000 sky.SunAngularSize=11 sky.MoonAngularSize=14 sky.Parent=Lighting
end

-- ===== Terrain =====
local function moisture(x,z) return math.noise(x/110+3.7,z/110,L.Seed*.001+5) end
local function columnMaterial(x,z,h,top)
	if top.road then return M.Cobblestone end
	if top.river then return M.Mud end
	if h>115 then return M.Snow end
	if h>45 or top.slope>.75 then return M.Rock end
	if top.near and h<L.BaseY+3 then return M.Sand end          -- gravel banks beside water
	if top.slope>.5 and h>14 then return M.Slate end            -- scree at cliff feet
	if h>22 then return M.Slate end
	local zn=top.zone
	if zn=="Sanctuary" then return M.Slate elseif zn=="Arena" or zn=="Ruins" then return M.Basalt
	elseif zn=="Village" or zn=="Paddies" then return M.Ground end
	if moisture(x,z)>.12 then return M.LeafyGrass end           -- lush forest floor
	return M.Grass                                              -- drier grassland
end
function B.terrain(progress)
	local T=workspace.Terrain
	T:Clear()
	T.WaterColor=RGB(38,52,74) T.WaterTransparency=.55 T.WaterReflectance=.6 T.WaterWaveSize=.12 T.WaterWaveSpeed=6
	local half=L.Half
	local bottom=-24
	local c={n=0}
	local fine=L.StepFine or 2
	local fr=L.FineRadius or 0
	local ok,cfg=pcall(function() return require(game:GetService("ReplicatedStorage").OneFrame.Config).World end)
	cfg=ok and cfg or {}
	if cfg.TerrainFine==false then fr=0 end
	local function column(x,z,step)
		local h=L.height(x,z)
		local rd=L.riverDist(x,z)
		local top={road=L.roadDist(x,z)<0 and rd>2 and h<30,river=rd<2,near=rd<9,slope=L.slope(x,z)}
		for _,zn in L.Zones do if math.abs(x-zn.x)<=zn.rx and math.abs(z-zn.z)<=zn.rz then top.zone=zn.name end end
		local mat=columnMaterial(x,z,h,top)
		local height=h-bottom
		local cap=math.min(4,height)
		local sub=mat
		if mat==M.Grass then sub=M.Ground elseif mat==M.Snow then sub=M.Rock elseif mat==M.Slate then sub=M.Rock elseif mat==M.Ground then sub=M.Rock end
		if height>cap+.5 then T:FillBlock(CF(x,bottom+(height-cap)*.5,z),V(step,height-cap,step),sub) end
		T:FillBlock(CF(x,h-cap*.5,z),V(step,cap,step),mat)
		if rd<0 and h<L.BaseY-1 then
			T:FillBlock(CF(x,(-.2+h)*.5,z),V(step,math.max(1,-.2-h),step),M.Water)
		end
		if L.lakeDist(x,z)<0 and h<L.BaseY-1 then
			T:FillBlock(CF(x,(L.BaseY-.5+h)*.5,z),V(step,math.max(1,L.BaseY-.5-h),step),M.Water)
		end
		yield(1,260,c)
	end
	local coarse=L.Step
	for x=-half+coarse*.5,half,coarse do
		for z=-half+coarse*.5,half,coarse do
			if fr<=0 or math.abs(x)>fr or math.abs(z)>fr then column(x,z,coarse) end
		end
		if progress then progress(x) end
	end
	if fr>0 then
		for x=-fr+fine*.5,fr,fine do
			for z=-fr+fine*.5,fr,fine do column(x,z,fine) end
			if progress then progress(x) end
		end
	end
end

-- ===== Structures =====
local function torii(f,o)
	local s=o.scale or 1
	local y=ground(o.x,o.z)
	local m=Instance.new("Model") m.Name="Torii" m.Parent=f
	local w,h=7.5*s,11*s
	for _,sd in {-1,1} do
		cyl(m,"Pillar",h,1.35*s,CF(o.x+sd*w*.5,y+h*.5,o.z),C.verm,M.WoodPlanks)
		cyl(m,"Base",.9*s,1.8*s,CF(o.x+sd*w*.5,y+.45*s,o.z),C.stoneDark,M.Slate)
	end
	part(m,"Nuki",V(w+1.6*s,.9*s,.9*s),CF(o.x,y+h*.78,o.z),C.verm,M.WoodPlanks)
	part(m,"Kasagi",V(w+5*s,1.2*s,1.5*s),CF(o.x,y+h+.5*s,o.z),C.wood,M.Wood)
	for _,sd in {-1,1} do -- upturned tips
		part(m,"Tip",V(2.2*s,1.1*s,1.4*s),CF(o.x+sd*(w*.5+2.6*s),y+h+.95*s,o.z)*A(0,0,-sd*.22),C.wood,M.Wood,{decor=true})
	end
	part(m,"Shimaki",V(w+5.4*s,.5*s,1.8*s),CF(o.x,y+h+1.3*s,o.z),C.roof,M.Slate,{decor=true})
	-- gold fittings: restrained
	for _,sd in {-1,1} do part(m,"Fitting",V(.5*s,.5*s,1.45*s),CF(o.x+sd*w*.5,y+h*.78,o.z),C.gold,M.Metal,{decor=true}) end
end
local function lantern(f,o)
	local y=ground(o.x,o.z)
	local m=Instance.new("Model") m.Name="Lantern" m.Parent=f
	part(m,"Base",V(1.6,.6,1.6),CF(o.x,y+.3,o.z),C.stoneDark,M.Slate)
	part(m,"Post",V(.8,3,.8),CF(o.x,y+2.1,o.z),C.stone,M.Slate)
	part(m,"Box",V(1.5,1.4,1.5),CF(o.x,y+4.3,o.z),C.stoneDark,M.Slate)
	local fire=part(m,"Flame",V(.9,.9,.9),CF(o.x,y+4.3,o.z),C.fire,o.lit and M.Neon or M.Slate,{decor=true,noShadow=true})
	if o.lit then
		fire.Transparency=.15
		addLight(fire,16,.9,RGB(230,150,90))
	else fire.Color=C.stoneDark end
	part(m,"Cap",V(2.3,.5,2.3),CF(o.x,y+5.25,o.z),C.roof,M.Slate)
	part(m,"Finial",V(.7,.7,.7),CF(o.x,y+5.75,o.z),C.stone,M.Slate,{decor=true})
end
local function gableRoof(m,cf,w,d,baseY,rh,col)
	-- curved East-Asian profile: steep upper slope easing to a shallow, upturned eave (2 segments/side)
	local over=2.8
	local span=d+over*2
	local half=span*.5
	local W=w+over*2
	local split=.55
	local upY=rh*.72
	local loY=rh*.28
	local upZ=half*split
	local loZ=half*(1-split)
	for _,sd in {-1,1} do
		local upPitch=math.atan2(upY,upZ)
		local upLen=math.sqrt(upY*upY+upZ*upZ)+.4
		part(m,"RoofUp",V(W,.8,upLen),cf*CF(0,baseY+rh-upY*.5,sd*upZ*.5)*A(sd*upPitch,0,0),col or C.roof,M.Slate)
		local loPitch=math.atan2(loY,loZ)*.6
		local loLen=math.sqrt(loY*loY+loZ*loZ)+.5
		part(m,"RoofLo",V(W,.8,loLen),cf*CF(0,baseY+loY*.5,sd*(upZ+loZ*.5))*A(sd*loPitch,0,0),col or C.roof,M.Slate)
		part(m,"Eave",V(W,.5,1.9),cf*CF(0,baseY+.1,sd*(half+.6))*A(-sd*.34,0,0),C.roof,M.Slate,{decor=true})
		part(m,"Bracket",V(W,.4,.5),cf*CF(0,baseY-.35,sd*(half-.2)),C.wood,M.Wood,{decor=true})
	end
	part(m,"Ridge",V(W+.8,.8,1.3),cf*CF(0,baseY+rh+.3,0),C.stoneDark,M.Slate,{decor=true})
	for _,sd in {-1,1} do part(m,"RidgeCap",V(1.4,1.6,1.4),cf*CF(sd*(w*.5+over),baseY+rh+.5,0),C.gold,M.Metal,{decor=true}) end
end
local function hipRoof(m,cf,w,rh,col)
	-- four pitched faces + upturned corners for square pagoda tiers
	local over=2.2
	local half=w*.5+over
	local pitch=math.atan2(rh,half)
	local len=math.sqrt(rh*rh+half*half)+.4
	for _,sd in {-1,1} do
		part(m,"HipZ",V(w+over*2,.7,len),cf*CF(0,rh*.5,sd*half*.5)*A(sd*pitch,0,0),col or C.roof,M.Slate)
		part(m,"HipX",V(len,.7,w+over*2),cf*CF(sd*half*.5,rh*.5,0)*A(0,0,-sd*pitch),col or C.roof,M.Slate)
	end
	for _,sx in {-1,1} do for _,sz in {-1,1} do
		part(m,"Horn",V(1.3,.6,1.3),cf*CF(sx*half,rh*.15,sz*half)*A(0,0,-sx*.3),C.roof,M.Slate,{decor=true})
	end end
end
local function shrine(f,o,sanct)
	local x,z=o.x,o.z
	local y=ground(x,z)
	local m=Instance.new("Model") m.Name="ShrineHall" m.Parent=f
	for i=1,4 do part(m,"Step",V(o.w-2+ (4-i)*1.5,.6,2),CF(x,y+.3*i,z-o.d*.5-6+i*1.6),C.stone,M.Slate) end
	part(m,"Platform",V(o.w+3,2.4,o.d+3),CF(x,y+1.2,z),C.stoneDark,M.Slate)
	local top=y+2.4
	for i=-2,2 do for _,sd in {-1,1} do
		cyl(m,"Pillar",8,1.1,CF(x+i*(o.w*.5-1)*.5,top+4,z+sd*(o.d*.5-1)),C.verm,M.WoodPlanks)
	end end
	part(m,"BackWall",V(o.w-2,8,.8),CF(x,top+4,z+o.d*.5-1),C.wood,M.Wood)
	part(m,"SideWallL",V(.8,8,o.d-2),CF(x-o.w*.5+1,top+4,z),C.wood,M.Wood)
	part(m,"SideWallR",V(.8,8,o.d-2),CF(x+o.w*.5-1,top+4,z),C.wood,M.Wood)
	part(m,"Beam",V(o.w+1,1,o.d+1),CF(x,top+8.5,z),C.wood,M.Wood)
	gableRoof(m,CF(x,top,z),o.w,o.d,9,3.6)
	-- offering box and a single warm accent
	part(m,"Offering",V(5,1.4,2.2),CF(x,top+.7,z-o.d*.5+2.5),C.woodLight,M.Wood)
	local lamp=part(m,"HallLamp",V(1,1,1),CF(x,top+5,z-o.d*.5+2),C.fire,M.Neon,{decor=true,noShadow=true})
	addLight(lamp,26,1.1,RGB(220,140,90))
	-- sanctuary courtyard paving
	for i=-3,3 do for j=-3,3 do
		if (i+j)%2==0 then part(f,"Flag",V(9,.12,9),CF(sanct.x+i*10,ground(sanct.x+i*10,sanct.z+j*9)+.06,sanct.z-8+j*9),C.stone,M.Slate,{decor=true,noShadow=true}) end
	end end
end
local function pagoda(f,o)
	local y=ground(o.x,o.z)
	local m=Instance.new("Model") m.Name="TemplePagoda" m.Parent=f
	part(m,"Plinth",V(40,2.5,34),CF(o.x,y+1.25,o.z),C.stoneDark,M.Slate)
	for i=1,5 do part(m,"Stair",V(14,.8,2.2),CF(o.x,y+.4*i,o.z-17-(5-i)*2.2+4.4),C.stone,M.Slate) end
	local base=y+2.5
	local w=18
	for t=1,4 do
		local h=7
		part(m,"Tier"..t,V(w,h,w),CF(o.x,base+h*.5,o.z),t%2==0 and C.wood or C.verm,M.WoodPlanks)
		hipRoof(m,CF(o.x,base+h,o.z),w+2,2.6)
		base+=h+1.6 w-=3
	end
	cyl(m,"Spire",9,.7,CF(o.x,base+4.5,o.z),C.gold,M.Metal,{decor=true})
	for i=1,3 do cyl(m,"Ring",.35,2.4-i*.5,CF(o.x,base+1.5+i*1.9,o.z),C.gold,M.Metal,{decor=true}) end
	local lamp=part(m,"Beacon",V(1.2,1.2,1.2),CF(o.x,base+10,o.z),C.crimson,M.Neon,{decor=true,noShadow=true})
	addLight(lamp,40,1.2,RGB(200,50,70))
end
local function house(f,h)
	local y=ground(h.x,h.z)
	local m=Instance.new("Model") m.Name="House" m.Parent=f
	local cf=CF(h.x,y,h.z)*A(0,h.yaw,0)
	local function p(name,size,off,color,mat,o) return part(m,name,size,cf*CF(off),color,mat,o) end
	p("Foundation",V(h.w+1.4,1.4,h.d+1.4),V(0,.7,0),C.stoneDark,M.Slate)
	p("Veranda",V(h.w+2.4,.5,2.4),V(0,1.5,-h.d*.5-1.2),C.woodLight,M.WoodPlanks)
	for _,sx in {-1,1} do p("VerandaPost",V(.4,3,.4),V(sx*(h.w*.5+1),3,-h.d*.5-2.2),C.wood,M.Wood,{decor=true}) end
	p("Walls",V(h.w,6,h.d),V(0,4.4,0),C.paper,M.Fabric)
	for _,sx in {-1,1} do for _,sz in {-1,1} do p("Post",V(.7,6.4,.7),V(sx*h.w*.5,4.4,sz*h.d*.5),C.wood,M.Wood) end end
	p("BandLo",V(h.w+.2,.5,h.d+.2),V(0,2.2,0),C.wood,M.Wood,{decor=true})
	p("BandHi",V(h.w+.2,.5,h.d+.2),V(0,6.8,0),C.wood,M.Wood,{decor=true})
	for _,sx in {-1,1} do
		p("Shoji",V(.25,3,h.d*.55),V(sx*(h.w*.5+.12),4.6,0),C.paper,M.SmoothPlastic,{decor=true,noShadow=true})
		for k=-1,1 do p("Mullion",V(.3,3,.12),V(sx*(h.w*.5+.14),4.6,k*h.d*.18),C.wood,M.Wood,{decor=true}) end
		p("MullionH",V(.3,.12,h.d*.55),V(sx*(h.w*.5+.14),4.6,0),C.wood,M.Wood,{decor=true})
	end
	p("Step1",V(3.4,.5,1.4),V(0,.25,-h.d*.5-2.6),C.stone,M.Slate)
	p("Step2",V(3,.5,1.2),V(0,.75,-h.d*.5-1.9),C.stone,M.Slate)
	p("DoorFrame",V(3.2,4.8,.4),V(0,3.8,-h.d*.5-.05),C.wood,M.Wood,{decor=true})
	p("Door",V(2.4,4.2,.25),V(0,3.5,-h.d*.5-.2),C.woodLight,M.Wood,{decor=true})
	p("Noren",V(2.8,1.2,.1),V(0,5.6,-h.d*.5-.3),C.verm,M.Fabric,{decor=true,noShadow=true})
	gableRoof(m,cf,h.w,h.d,7.8,3)
end
local function pillar(f,o)
	local y=ground(o.x,o.z)
	local m=Instance.new("Model") m.Name="RuinPillar" m.Parent=f
	cyl(m,"Shaft",o.h,2.4,CF(o.x,y+o.h*.5,o.z)*A(o.lean,0,o.lean*.6),C.stone,M.Slate)
	part(m,"Base",V(3.4,.9,3.4),CF(o.x,y+.45,o.z),C.stoneDark,M.Slate)
	if o.broken then
		part(m,"Fallen",V(o.h*.45,2.2,2.2),CF(o.x+3,y+1.1,o.z+2)*A(0,.9,.15),C.stone,M.Slate,{decor=true})
	else
		part(m,"Capital",V(3.6,.9,3.6),CF(o.x,y+o.h+.2,o.z)*A(o.lean,0,o.lean*.6),C.stoneDark,M.Slate)
	end
end
local function bamboo(f,o,counter)
	local y=ground(o.x,o.z)
	local s=cyl(f,"Bamboo",o.h,.55,CF(o.x,y+o.h*.5,o.z)*A(o.lean,0,-o.lean*.7),C.bamboo,M.Wood,{decor=true,noShadow=true,tag="OF_Sway"})
	s.CanCollide=false
	counter.n+=1
	if counter.n%3==0 then
		local lf=part(f,"Leaves",V(5,2.2,5),CF(o.x,y+o.h-1,o.z)*A(o.lean,0,-o.lean*.7),C.bambooLeaf,M.Grass,{decor=true,noShadow=true,shape=Enum.PartType.Ball,tag="OF_Sway"})
		lf.Size=V(5,2.2,5)
	end
end
local function sakura(f,o)
	local y=ground(o.x,o.z)
	local s=o.s
	local m=Instance.new("Model") m.Name="Sakura" m.Parent=f
	cyl(m,"Trunk",9*s,1.5*s,CF(o.x,y+4.5*s,o.z)*A(.05,0,.08),C.trunk,M.Wood)
	for i,off in {V(0,0,0),V(3,-1,1.5),V(-3,-.5,-1.5),V(.5,1.5,-3),V(-1,.8,3)} do
		part(m,"Canopy",V(7*s,4.2*s,7*s),CF(o.x+off.X*s,y+(10+off.Y)*s,o.z+off.Z*s),i%2==0 and C.sakura or C.sakuraPale,M.Grass,{decor=true,noShadow=true,shape=Enum.PartType.Ball,tag="OF_Sway"}).Transparency=.05
	end
	return m
end
local function bridge(f)
	for _,b in L.Bridges do
	local m=Instance.new("Model") m.Name="ArchBridge" m.Parent=f
	local n=10
	local seg=b.length/n
	for i=1,n do
		local t0=(i-.5)/n
		local y=2.8+3.4*(1-(2*t0-1)^2)
		local t1=(i)/n local t2=(i-1)/n
		local y1=2.8+3.4*(1-(2*t1-1)^2) local y2=2.8+3.4*(1-(2*t2-1)^2)
		local z=b.z-b.length*.5+(i-.5)*seg
		local ang=math.atan2(y1-y2,seg)
		local cf=CF(b.x,y,z)*A(-ang,0,0)
		part(m,"Deck",V(b.width,.7,seg+.3),cf,C.woodLight,M.WoodPlanks)
		for _,sd in {-1,1} do
			part(m,"Rail",V(.35,.35,seg+.3),cf*CF(sd*(b.width*.5-.2),1.9,0),C.verm,M.WoodPlanks,{decor=true})
			if i%2==1 then part(m,"Post",V(.6,2.4,.6),cf*CF(sd*(b.width*.5-.2),1.2,0),C.verm,M.WoodPlanks,{decor=true}) end
		end
		if i==3 or i==8 then for _,sd in {-1,1} do part(m,"Pier",V(1.8,9,1.8),CF(b.x+sd*(b.width*.5-.6),y-4.5,z),C.stoneDark,M.Slate) end end
	end
	end
end
local function waterfall(f)
	local wf=L.World and L.World.waterfall
	local x,z=-236,176
	local top=math.min(L.height(x,z),70)
	local m=Instance.new("Model") m.Name="Waterfall" m.Parent=f
	local tiers=3
	local drop=(top+2)/tiers
	for i=1,tiers do
		local ty=top+2-drop*i
		local w=10-i*1.5
		local sheet=part(m,"Sheet"..i,V(w,drop+1.5,1.4),CF(x+1.5+i*.6,ty+drop*.5,z)*A(0,math.pi*.5,0),RGB(176,194,224),M.SmoothPlastic,{decor=true,noShadow=true,transparency=.5})
		local ledge=part(m,"Ledge"..i,V(w+1.5,1.2,3),CF(x+1.5+i*.6,ty,z),C.stoneDark,M.Rock,{decor=true})
		local at=Instance.new("Attachment") at.Parent=sheet at.Position=V(0,-(drop+1.5)*.5,0)
		local e=Instance.new("ParticleEmitter") e.Texture="rbxasset://textures/particles/smoke_main.dds" e.Rate=10 e.Lifetime=NumberRange.new(1.6,3)
		e.Speed=NumberRange.new(2,5) e.SpreadAngle=Vector2.new(55,55) e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,3),NumberSequenceKeypoint.new(1,9)})
		e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.72),NumberSequenceKeypoint.new(1,1)}) e.Color=ColorSequence.new(RGB(180,190,220)) e.LightEmission=.1 e.Parent=at
	end
	local pool=cyl(m,"PlungePool",.6,18,CF(x+2.5,ground(x+2.5,z)+.2,z),RGB(70,96,120),M.SmoothPlastic,{decor=true,transparency=.4,noShadow=true})
	pool.CanQuery=false pool.CanTouch=false
end
local function anomaly(f,o)
	local m=Instance.new("Model") m.Name="Anomaly_"..o.kind m.Parent=f
	local y0=ground(o.x,o.z)+o.y
	for i=1,o.n do
		local a=i/o.n*math.pi*2
		local s=part(m,"Shard",V(.9,3.8+(i%3),.9),CF(o.x+math.cos(a)*o.r,y0+(i%3)*1.2,o.z+math.sin(a)*o.r)*A(.3*i,a,.2),(i%2==0) and C.violet or C.crimson,M.Glass,{decor=true,noShadow=true,transparency=.2,tag="OF_Float"})
		s:SetAttribute("cx",o.x) s:SetAttribute("cy",y0) s:SetAttribute("cz",o.z) s:SetAttribute("r",o.r) s:SetAttribute("a",a) s:SetAttribute("k",(i%3)+1)
	end
end
local function arena(f)
	local zn=L.Zones[4]
	local m=Instance.new("Model") m.Name="RuinedArena" m.Parent=f
	local y=ground(zn.x,zn.z)
	cyl(m,"Floor",1.6,60,CF(zn.x,y+.8,zn.z),C.stoneDark,M.Basalt)
	for i,r in {26,18,10} do
		cyl(m,"Ring",.12,r*2,CF(zn.x,y+1.66+i*.01,zn.z),i==2 and C.crimson or C.stone,i==2 and M.Neon or M.Slate,{decor=true,noShadow=true})
	end
	cyl(m,"Sigil",.14,5,CF(zn.x,y+1.7,zn.z),C.crimson,M.Neon,{decor=true,noShadow=true}).Transparency=.35
	for i=1,4 do part(m,"Step",V(10,.5,2),CF(zn.x,y+.3,zn.z-30-i*1.2+1.2)*A(0,0,0),C.stone,M.Slate) end
end
local function prop(f,o)
	local y=ground(o.x,o.z)
	local p
	if o.kind=="Urn" then
		p=cyl(f,"Urn",2.6,1.9,CF(o.x,y+1.3,o.z),C.stoneDark,M.Slate,{tag="OF_Destructible"})
		p:SetAttribute("Hp",1)
	else
		p=part(f,"Crate",V(2.6,2.6,2.6),CF(o.x,y+1.3,o.z)*A(0,o.yaw,0),C.woodLight,M.WoodPlanks,{tag="OF_Destructible"})
		p:SetAttribute("Hp",2)
	end
end
local function dummy(f,d)
	local rig=SS:FindFirstChild("OF_LabRig")
	if not rig then return end
	local model=rig:Clone()
	model.Name=d.name
	model.HumanoidRootPart.Anchored=true
	model.Humanoid.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
	for _,p in model:GetChildren() do if p:IsA("BasePart") then p.CanCollide=false end end
	local y=ground(d.x,d.z)+1.6
	model:PivotTo(CF(V(d.x,y+3,d.z),V(d.faceX,y+3,d.faceZ)))
	model.Parent=f
	model:AddTag("OF_Dummy") model:AddTag("OF_Target")
end

local function ricePaddy(f,o)
	local y=ground(o.x,o.z)
	local m=Instance.new("Model") m.Name="RicePaddy" m.Parent=f
	local cf=CF(o.x,y,o.z)*A(0,o.yaw,0)
	part(m,"Berm",V(o.w+1.2,.8,o.d+1.2),cf*CF(0,.4,0),C.moss,M.Ground)
	local w=part(m,"Water",V(o.w,.3,o.d),cf*CF(0,.78,0),RGB(70,96,110),M.SmoothPlastic,{decor=true,transparency=.35,noShadow=true})
	w.CanQuery=false w.CanTouch=false
	local rows=math.floor(o.d/2.2)
	for i=1,rows do
		part(m,"Shoots",V(o.w-1,.9,.5),cf*CF(0,1.2,-o.d*.5+i*2.2-1.1),C.bambooLeaf,M.Grass,{decor=true,noShadow=true})
	end
end
local function pond(f,o)
	local y=ground(o.x,o.z)
	local m=Instance.new("Model") m.Name="Pond" m.Parent=f
	cyl(m,"Bed",1.2,o.r*2,CF(o.x,y-.4,o.z),C.stoneDark,M.Mud)
	local water=cyl(m,"Water",.4,o.r*2-1,CF(o.x,y+.1,o.z),RGB(64,90,108),M.SmoothPlastic,{decor=true,transparency=.3,noShadow=true})
	water.CanQuery=false water.CanTouch=false
	for i=1,12 do local a=i/12*6.283 part(m,"Rim",V(2,1,1.6),CF(o.x+math.cos(a)*o.r,y+.3,o.z+math.sin(a)*o.r)*A(0,a,0),C.stone,M.Rock,{decor=true}) end
	if emitters<PARTICLE_BUDGET then
		emitters+=1
		local a=Instance.new("Attachment") a.Parent=water
		local e=Instance.new("ParticleEmitter") e.Texture="rbxasset://textures/particles/smoke_main.dds" e.Rate=5 e.Lifetime=NumberRange.new(3,5)
		e.Speed=NumberRange.new(.2,.6) e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,3),NumberSequenceKeypoint.new(1,7)})
		e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.8),NumberSequenceKeypoint.new(1,1)}) e.Color=ColorSequence.new(RGB(150,160,190)) e.LightEmission=.05 e.Parent=a
	end
end
local function stoneStairs(f,o)
	local m=Instance.new("Model") m.Name="StoneStairs" m.Parent=f
	for i=1,o.steps do
		local t=(i-.5)/o.steps
		local y=o.y0+(o.y1-o.y0)*t
		part(m,"Step",V(10,.7,2.2),CF(o.x,y+.35,o.z+(i-o.steps*.5)*2.0*o.dir),C.stone,M.Slate)
	end
end
local function mapleTree(f,o)
	local y=ground(o.x,o.z)
	local s=o.s
	local m=Instance.new("Model") m.Name="Maple" m.Parent=f
	cyl(m,"Trunk",8*s,1.3*s,CF(o.x,y+4*s,o.z)*A(.04,0,.06),C.trunk,M.Wood)
	for i,off in {V(0,0,0),V(2.6,-.6,1.2),V(-2.6,-.3,-1.2),V(.4,1.2,-2.4)} do
		part(m,"Canopy",V(6.5*s,3.8*s,6.5*s),CF(o.x+off.X*s,y+(9+off.Y)*s,o.z+off.Z*s),i%2==0 and C.maple or C.crimson,M.Grass,{decor=true,noShadow=true,shape=Enum.PartType.Ball,tag="OF_Sway"}).Transparency=.05
	end
	return m
end
local function forestTree(f,o)
	local y=ground(o.x,o.z)
	local s=o.s
	local m=Instance.new("Model") m.Name="Forest_"..o.kind m.Parent=f
	if o.kind=="pine" then
		cyl(m,"Trunk",12*s,1.1*s,CF(o.x,y+6*s,o.z),C.trunk,M.Wood)
		for i=1,3 do
			local r=(4.5-i*1.1)*s
			part(m,"Tier",V(r*2,3*s,r*2),CF(o.x,y+(7+i*2.6)*s,o.z),C.pine,M.Grass,{decor=true,noShadow=true,shape=Enum.PartType.Ball,tag="OF_Sway"})
		end
	else
		local col=if o.kind=="maple" then C.maple else C.leaf
		cyl(m,"Trunk",9*s,1.3*s,CF(o.x,y+4.5*s,o.z)*A(.05,0,.07),C.trunk,M.Wood)
		for i,off in {V(0,0,0),V(2.8,-.5,1.4),V(-2.8,-.4,-1.4),V(.5,1.3,-2.6)} do
			part(m,"Canopy",V(7*s,4.2*s,7*s),CF(o.x+off.X*s,y+(9.5+off.Y)*s,o.z+off.Z*s),col,M.Grass,{decor=true,noShadow=true,shape=Enum.PartType.Ball,tag="OF_Sway"}).Transparency=.05
		end
	end
	return m
end
local function well(f,o)
	local y=ground(o.x,o.z)
	local m=Instance.new("Model") m.Name="Well" m.Parent=f
	cyl(m,"Ring",2,4,CF(o.x,y+1,o.z),C.stone,M.Slate)
	cyl(m,"Water",.2,3,CF(o.x,y+1.6,o.z),RGB(50,70,90),M.SmoothPlastic,{decor=true,transparency=.3})
	for _,sd in {-1,1} do part(m,"Post",V(.5,4,.5),CF(o.x+sd*1.8,y+3,o.z),C.wood,M.Wood) end
	part(m,"Beam",V(4.4,.5,.6),CF(o.x,y+5,o.z),C.wood,M.Wood)
	gableRoof(m,CF(o.x,y+5,o.z),4.4,3,0,1.4)
end
local function groundcover(f,o)
	local y=ground(o.x,o.z)
	local s=o.s
	if o.kind=="fern" then
		for i=1,3 do local a=i/3*6.283 part(f,"Fern",V(1.6*s,.5*s,.5*s),CF(o.x+math.cos(a)*.6*s,y+.3*s,o.z+math.sin(a)*.6*s)*A(0,a,.3),C.bambooLeaf,M.Grass,{decor=true,noShadow=true}) end
	elseif o.kind=="tuft" then
		part(f,"Tuft",V(1.4*s,.9*s,1.4*s),CF(o.x,y+.4*s,o.z),C.leaf,M.Grass,{decor=true,noShadow=true,shape=Enum.PartType.Ball})
	elseif o.kind=="scree" then
		for i=1,3 do part(f,"Scree",V(.9*s,.6*s,.8*s),CF(o.x+(i-2)*.7*s,y+.3*s,o.z+(i%2)*.5*s)*A(.2,i,.1),C.stone,M.Rock,{decor=true}) end
	else
		part(f,"Bush",V(2.2*s,1.4*s,2.2*s),CF(o.x,y+.7*s,o.z),C.leaf,M.Grass,{decor=true,noShadow=true,shape=Enum.PartType.Ball,tag="OF_Sway"})
	end
end
local function fallenLog(f,o)
	local y=ground(o.x,o.z)
	local m=Instance.new("Model") m.Name="FallenLog" m.Parent=f
	local p=Instance.new("Part") p.Name="Log" p.Shape=Enum.PartType.Cylinder p.Size=V(o.len,1.1,1.1)
	p.Anchored=true p.Color=C.trunk p.Material=M.Wood p.CanCollide=true p.CanQuery=false p.CanTouch=false
	p.TopSurface=Enum.SurfaceType.Smooth p.BottomSurface=Enum.SurfaceType.Smooth
	p.CFrame=CF(o.x,y+.55,o.z)*A(0,o.yaw,0)
	p.Parent=m
	part(m,"Moss",V(o.len*.5,.3,1.2),CF(o.x,y+1.05,o.z)*A(0,o.yaw,0),C.moss,M.Grass,{decor=true,noShadow=true})
end
local function stoneCluster(f,o)
	local y=ground(o.x,o.z)
	local m=Instance.new("Model") m.Name="StoneArrangement" m.Parent=f
	cyl(m,"Gravel",.2,7,CF(o.x,y+.1,o.z),C.stone,M.Sand,{decor=true,noShadow=true})
	for i=1,o.n do
		local a=i/o.n*6.283
		local r=1.5+(i%2)*1.2
		part(m,"Stone",V(1.4,1.8+(i%3)*.5,1.2),CF(o.x+math.cos(a)*r,y+.9,o.z+math.sin(a)*r)*A(.1,a,.15),C.stoneDark,M.Slate,{decor=true})
	end
end
function B.sanctuaryZone(f,W)
	local s=W.sanctuary
	local p=part(f,"SanctuaryZone",V(s.w,24,s.d),CF(s.x,ground(s.x,s.z)+8,s.z),C.violet,M.SmoothPlastic,{decor=true,transparency=1,noShadow=true})
	p.CanQuery=false p.CanTouch=false
	Tags:AddTag(p,"OF_Sanctuary")
	local sp=Instance.new("SpawnLocation")
	sp.Name="ShrineSpawn" sp.Anchored=true sp.Neutral=true sp.Duration=0 sp.Size=V(8,.4,8)
	sp.CFrame=CF(W.spawn.x,ground(W.spawn.x,W.spawn.z)+.2,W.spawn.z) sp.Material=M.Slate sp.Color=C.stoneDark sp.Transparency=0
	sp.Parent=f
end

-- Public: build everything. Idempotent via attribute. Returns stats table.
local function lake(f,lk)
	local m=Instance.new("Model") m.Name="Lake" m.Parent=f
	local y=L.BaseY-.5
	local rng=L.rng(L.Seed+31)
	for i=1,16 do
		local a=i/16*6.2832
		local rr=lk.r+rng.range(-1.5,2.5)
		local x,z=lk.x+math.cos(a)*rr,lk.z+math.sin(a)*rr
		local gy=ground(x,z)
		if rng.next()<.5 then
			part(m,"ShoreRock",V(rng.range(1.4,3),rng.range(1,2),rng.range(1.4,3)),CF(x,gy+.4,z)*A(.1,rng.range(0,6.28),.1),C.stone,M.Rock,{decor=true})
		else
			for _=1,3 do
				part(m,"Reed",V(.12,rng.range(2.4,4),.12),CF(x+rng.range(-.6,.6),gy+1.4,z+rng.range(-.6,.6))*A(rng.range(-.1,.1),0,rng.range(-.1,.1)),C.verm,M.Grass,{decor=true,tag="OF_Sway"})
			end
		end
	end
	local dx,dz=lk.x+lk.r-3,lk.z
	local dy=ground(dx,dz)
	part(m,"Dock",V(3,.4,7),CF(dx,math.max(dy,y+.6),dz-2),C.woodLight,M.WoodPlanks)
	for _,sd in {-1,1} do part(m,"DockPost",V(.5,3,.5),CF(dx+sd*1.2,y-1,dz-4.5),C.wood,M.Wood) end
end
local function tower(f,t)
	local m=Instance.new("Model") m.Name="Watchtower" m.Parent=f
	local y=ground(t.x,t.z)
	local cf=CF(t.x,y,t.z)*A(0,t.yaw or 0,0)
	local h=14
	for _,sx in {-1,1} do for _,sz in {-1,1} do
		part(m,"Post",V(.9,h,.9),cf*CF(sx*2.6,h*.5,sz*2.6),C.wood,M.Wood)
	end end
	for _,sy in {4,9} do
		part(m,"BraceX",V(6.2,.5,.5),cf*CF(0,sy,2.6),C.wood,M.Wood,{decor=true})
		part(m,"BraceX",V(6.2,.5,.5),cf*CF(0,sy,-2.6),C.wood,M.Wood,{decor=true})
		part(m,"BraceZ",V(.5,.5,6.2),cf*CF(2.6,sy,0),C.wood,M.Wood,{decor=true})
		part(m,"BraceZ",V(.5,.5,6.2),cf*CF(-2.6,sy,0),C.wood,M.Wood,{decor=true})
	end
	part(m,"Platform",V(7,.6,7),cf*CF(0,h,0),C.woodLight,M.WoodPlanks)
	for _,sd in {-1,1} do
		part(m,"Rail",V(7,.4,.4),cf*CF(0,h+1.2,sd*3.3),C.wood,M.Wood,{decor=true})
		part(m,"Rail",V(.4,.4,7),cf*CF(sd*3.3,h+1.2,0),C.wood,M.Wood,{decor=true})
	end
	hipRoof(m,cf*CF(0,h+2.2,0),8.4,3,C.stoneDark)
	for i=1,6 do part(m,"Rung",V(1.6,.3,.3),cf*CF(0,i*2,-2.9),C.woodLight,M.Wood,{decor=true}) end
	part(m,"Banner",V(.2,4,1.6),cf*CF(3.4,h-1,0),C.verm,M.Fabric,{decor=true,tag="OF_Sway"})
	addLight(m,12,.8,RGB(255,196,120))
end
function B.build(log)
	log=log or function() end
	if workspace:GetAttribute("OF_WorldBuilt") then return {skipped=true} end
	workspace:SetAttribute("OF_WorldBuilt",true)
	local t0=os.clock()
	root=workspace:FindFirstChild("OF_World") or Instance.new("Folder") root.Name="OF_World" root.Parent=workspace
	B.lighting()
	local W=L.generate()
	local errs=L.validate(W)
	if #errs>0 then log("layout validation: "..table.concat(errs,"; ")) end
	B.terrain()
	log("terrain done "..("%.1fs"):format(os.clock()-t0))
	local c={n=0}
	local fStruct=folder("Structures") local fVeg=folder("Vegetation") local fLight=folder("Lanterns")
	for _,o in W.torii do torii(fStruct,o) yield(1,4,c) end
	shrine(fStruct,W.shrine,W.sanctuary) pagoda(fStruct,W.pagoda) arena(fStruct) bridge(fStruct) waterfall(fStruct)
	for _,t in W.towers or {} do tower(fStruct,t) end
	for _,h in W.houses do house(fStruct,h) end
	for _,p in W.pillars do pillar(fStruct,p) end
	task.wait()
	for _,o in W.lanterns do lantern(fLight,o) end
	local n={n=0}
	for _,o in W.bamboo do bamboo(fVeg,o,n) yield(1,60,c) end
	for _,o in W.sakura do local sm=sakura(fVeg,o) if vegN%2==0 and sm then petals(sm:FindFirstChild("Canopy"),C.sakuraPale,3) end vegN+=1 yield(1,10,c) end
	for _,r in W.rocks do
		local y=ground(r.x,r.z)
		part(fVeg,"Rock",V(r.s*1.6,r.s,r.s*1.3),CF(r.x,y+r.s*.35,r.z)*A(.1,r.yaw,.12),C.stone,M.Rock)
	end
	for _,o in W.paddies or {} do ricePaddy(fStruct,o) end
	if W.pond then pond(fVeg,W.pond) end
	for _,lk in L.Lakes do lake(fVeg,lk) end
	for _,o in W.stairs or {} do stoneStairs(fStruct,o) end
	if W.well then well(fStruct,W.well) end
	for _,o in W.maples or {} do local mm=mapleTree(fVeg,o) if vegN%2==0 and mm then petals(mm:FindFirstChild("Canopy"),C.maple,3) end vegN+=1 yield(1,10,c) end
	for _,o in W.forest or {} do forestTree(fVeg,o) yield(1,40,c) end
	for _,o in W.groundcover or {} do groundcover(fVeg,o) yield(1,60,c) end
	for _,o in W.logs or {} do fallenLog(fVeg,o) end
	for _,o in W.stoneClusters or {} do stoneCluster(fStruct,o) end
	for _,o in W.props do prop(fStruct,o) end
	-- realistic prop population (raycast-grounded, region-aware) after terrain + structures exist
	local Props=require(script.Parent:WaitForChild("Props"))
	local pctx={part=part,cyl=cyl,C=C,M=M,V=V,CF=CF,A=A,RGB=RGB,ground=ground,folder=folder,rng=L.rng(L.Seed+7)}
	local propCount=Props.populate(W.propPlan or {},pctx)
	for _,o in W.anomalies do anomaly(fStruct,o) end
	B.sanctuaryZone(fStruct,W)
	local fDummy=folder("Targets")
	for _,d in W.dummies do dummy(fDummy,d) end
	local stats={seconds=os.clock()-t0,lights=lit,bamboo=#W.bamboo,sakura=#W.sakura,houses=#W.houses,props=propCount,layoutErrors=#errs}
	log(("world built: %s"):format(game:GetService("HttpService"):JSONEncode(stats)))
	return stats
end
-- Cleanup + regeneration support: tear down the generated world so B.build can run again.
function B.reset()
	local f=workspace:FindFirstChild("OF_World")
	if f then f:Destroy() end
	workspace.Terrain:Clear()
	workspace:SetAttribute("OF_WorldBuilt",nil)
	root=nil lit=0 emitters=0 vegN=0
end
return B
