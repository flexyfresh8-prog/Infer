-- ONE FRAME | Realistic prop library + intelligent population engine (server).
-- Pure construction: every prop is assembled from multiple proportioned parts with material
-- variation + weathering. Placement plan comes from Layout.planProps (headless-validated).
-- Props.populate(plan, ctx) raycasts terrain for ground, validates, and builds. No per-frame scripts.
local Props={}
local Lib={}
-- upvalues bound by populate() from the Builder context before any builder runs
local part,cyl,C,M,V,CF,A,RGB
local function woodTone(rng)
	local t=rng.range(-.12,.12)
	return Color3.new(math.clamp(.42+t,0,1),math.clamp(.30+t*.8,0,1),math.clamp(.20+t*.5,0,1))
end
local function moss(m,cf,size)
	part(m,"Moss",size,cf*CF(0,size.Y*.5+.02,0),C.moss,M.Grass,{decor=true,noShadow=true})
end
local function plankBox(m,cf,w,h,d,col,rng)
	-- crate body + individual planks + corner reinforcement
	part(m,"Body",V(w,h,d),cf*CF(0,h*.5,0),col,M.WoodPlanks)
	local n=math.max(2,math.floor(w/1.1))
	for i=1,n do
		local x=-w*.5+(i-.5)*w/n
		part(m,"Plank",V(w/n*.82,h*.92,.12),cf*CF(x,h*.5,d*.5+.06),col,M.Wood,{decor=true})
	end
	for _,sx in {-1,1} do for _,sz in {-1,1} do
		part(m,"Reinf",V(.22,h+.1,.22),cf*CF(sx*w*.5,h*.5,sz*d*.5),C.wood,M.Wood,{decor=true})
	end end
	part(m,"Lid",V(w+.2,.18,d+.2),cf*CF(0,h+.09,0),col,M.WoodPlanks,{decor=true})
end
local function wheel(m,cf,r,rng)
	cyl(m,"Rim",.3,r*2,cf*A(0,0,math.pi/2),C.wood,M.Wood)
	cyl(m,"Hub",.4,r*.5,cf*A(0,0,math.pi/2),C.woodDark or C.wood,M.Wood,{decor=true})
	for i=1,6 do
		local a=i/6*math.pi*2
		part(m,"Spoke",V(.12,r*1.7,.12),cf*A(a,0,math.pi/2),C.wood,M.Wood,{decor=true})
	end
end

-- ===== VILLAGE =====
function Lib.barrel(m,o,rng)
	local s=o.scale
	local col=woodTone(rng)
	local h=2.6*s
	cyl(m,"Body",h,1.7*s,CF(o.x,o.y+h*.5,o.z),col,M.WoodPlanks)
	for _,yy in {.25,.75} do cyl(m,"Hoop",.18,1.78*s,CF(o.x,o.y+h*yy,o.z),C.metal or RGB(70,66,60),M.Metal,{decor=true}) end
	cyl(m,"Lid",.15,1.6*s,CF(o.x,o.y+h+.05,o.z),col,M.WoodPlanks,{decor=true})
	if o.variant==3 then moss(m,CF(o.x,o.y,o.z),V(1.2*s,.1,1.2*s)) end
end
function Lib.crate(m,o,rng)
	local s=o.scale
	plankBox(m,CF(o.x,o.y,o.z)*A(0,o.yaw,0),2.2*s,2.2*s,2.2*s,woodTone(rng),rng)
end
function Lib.basket(m,o,rng)
	local s=o.scale
	cyl(m,"Body",1.3*s,1.5*s,CF(o.x,o.y+.65*s,o.z),RGB(150,120,70),M.Fabric)
	cyl(m,"Rim",.15,1.6*s,CF(o.x,o.y+1.3*s,o.z),RGB(120,92,50),M.Fabric,{decor=true})
	part(m,"Handle",V(.12,.7*s,.12),CF(o.x,o.y+1.6*s,o.z),RGB(120,92,50),M.Wood,{decor=true})
end
function Lib.pot(m,o,rng)
	local s=o.scale
	local col=if o.variant==1 then RGB(120,80,60) elseif o.variant==2 then RGB(90,96,110) else RGB(150,140,120)
	cyl(m,"Belly",1.6*s,1.8*s,CF(o.x,o.y+.8*s,o.z),col,M.Slate)
	cyl(m,"Neck",.5*s,1.1*s,CF(o.x,o.y+1.7*s,o.z),col,M.Slate,{decor=true})
	cyl(m,"Rim",.18,1.25*s,CF(o.x,o.y+2*s,o.z),col,M.Slate,{decor=true})
end
function Lib.bucket(m,o,rng)
	local s=o.scale
	cyl(m,"Body",1.3*s,1.3*s,CF(o.x,o.y+.65*s,o.z),woodTone(rng),M.WoodPlanks)
	cyl(m,"Water",.1,1.15*s,CF(o.x,o.y+1.2*s,o.z),RGB(50,70,90),M.SmoothPlastic,{decor=true,transparency=.3})
	part(m,"Handle",V(.1,.8*s,.1),CF(o.x,o.y+1.6*s,o.z),C.metal or RGB(70,66,60),M.Metal,{decor=true})
end
function Lib.bench(m,o,rng)
	local s=o.scale
	local cf=CF(o.x,o.y,o.z)*A(0,o.yaw,0)
	part(m,"Seat",V(3.4*s,.3,1.1*s),cf*CF(0,1.1*s,0),woodTone(rng),M.WoodPlanks)
	for _,sx in {-1,1} do part(m,"Leg",V(.3,1.1*s,.9*s),cf*CF(sx*1.4*s,.55*s,0),C.wood,M.Wood) end
	part(m,"Back",V(3.4*s,.9*s,.2),cf*CF(0,1.7*s,-.5*s),woodTone(rng),M.WoodPlanks,{decor=true})
end
function Lib.table(m,o,rng)
	local s=o.scale
	local cf=CF(o.x,o.y,o.z)*A(0,o.yaw,0)
	part(m,"Top",V(2.6*s,.25,1.8*s),cf*CF(0,1.5*s,0),woodTone(rng),M.WoodPlanks)
	for _,sx in {-1,1} do for _,sz in {-1,1} do part(m,"Leg",V(.25,1.5*s,.25),cf*CF(sx*1.1*s,.75*s,sz*.7*s),C.wood,M.Wood) end end
end
function Lib.cart(m,o,rng)
	local s=o.scale
	local cf=CF(o.x,o.y,o.z)*A(0,o.yaw,0)
	local col=woodTone(rng)
	part(m,"Frame",V(4.2*s,.4,2*s),cf*CF(0,1.3*s,0),col,M.WoodPlanks)
	part(m,"Cargo",V(3.6*s,1.1*s,1.8*s),cf*CF(-.2*s,2*s,0),col,M.Wood)
	for _,sz in {-1,1} do part(m,"Side",V(3.6*s,.9*s,.15),cf*CF(-.2*s,2.4*s,sz*.9*s),col,M.Wood,{decor=true}) end
	for _,sz in {-1,1} do wheel(m,cf*CF(1.2*s,.9*s,sz*1.05*s),.9*s,rng) end
	cyl(m,"Axle",.2,2.3*s,cf*CF(1.2*s,.9*s,0)*A(math.pi/2,0,0),C.wood,M.Wood,{decor=true})
	for _,sz in {-1,1} do part(m,"Handle",V(2.2*s,.18,.18),cf*CF(-2.8*s,1.5*s,sz*.7*s)*A(0,0,.2),col,M.Wood,{decor=true}) end
	if o.variant==3 then part(m,"Tarp",V(3.4*s,.1,1.7*s),cf*CF(-.2*s,2.7*s,0),C.fabric or RGB(120,110,90),M.Fabric,{decor=true}) end
end
function Lib.stall(m,o,rng)
	local s=o.scale
	local cf=CF(o.x,o.y,o.z)*A(0,o.yaw,0)
	part(m,"Counter",V(4*s,1.6*s,2*s),cf*CF(0,.8*s,0),woodTone(rng),M.WoodPlanks)
	for _,sx in {-1,1} do part(m,"Post",V(.3,4*s,.3),cf*CF(sx*1.9*s,2*s,-.9*s),C.wood,M.Wood) end
	part(m,"Canopy",V(4.6*s,.2,3*s),cf*CF(0,4*s,-.3*s)*A(.18,0,0),C.verm or RGB(150,40,40),M.Fabric)
	part(m,"Goods",V(3*s,.5,1.2*s),cf*CF(0,1.85*s,0),RGB(180,150,90),M.Fabric,{decor=true})
end
function Lib.hangLantern(m,o,rng)
	local s=o.scale
	part(m,"Post",V(.25,4.5*s,.25),CF(o.x,o.y+2.25*s,o.z),C.wood,M.Wood)
	part(m,"Arm",V(1.4*s,.18,.18),CF(o.x+.6*s,o.y+4.4*s,o.z),C.wood,M.Wood,{decor=true})
	local lp=part(m,"Lantern",V(.9*s,1.2*s,.9*s),CF(o.x+1.2*s,o.y+3.7*s,o.z),RGB(230,180,120),M.SmoothPlastic,{decor=true,noShadow=true})
	lp.Material=Enum.Material.Neon lp.Transparency=.15
end
function Lib.awning(m,o,rng)
	local s=o.scale
	local cf=CF(o.x,o.y,o.z)*A(0,o.yaw,0)
	for _,sx in {-1,1} do part(m,"Post",V(.25,3.4*s,.25),cf*CF(sx*2*s,1.7*s,0),C.wood,M.Wood) end
	part(m,"Cloth",V(4.4*s,.12,2.6*s),cf*CF(0,3.4*s,.6*s)*A(.22,0,0),C.fabric or RGB(140,120,90),M.Fabric)
	part(m,"Valance",V(4.4*s,.5,.1),cf*CF(0,3.1*s,1.85*s),C.verm or RGB(150,40,40),M.Fabric,{decor=true})
end
function Lib.fence(m,o,rng)
	local s=o.scale
	local cf=CF(o.x,o.y,o.z)*A(0,o.yaw,0)
	local col=woodTone(rng)
	for _,sx in {-1,1} do part(m,"Post",V(.3,2.2*s,.3),cf*CF(sx*2*s,1.1*s,0),col,M.Wood) end
	for _,yy in {.8,1.6} do part(m,"Rail",V(4.2*s,.22,.18),cf*CF(0,yy*s,0),col,M.Wood,{decor=true}) end
	if o.variant==3 then part(m,"Broken",V(1.6*s,.2,.18),cf*CF(1.2*s,1.1*s,0)*A(0,0,.5),col,M.Wood,{decor=true}) end
end
function Lib.firewood(m,o,rng)
	local s=o.scale
	local cf=CF(o.x,o.y,o.z)*A(0,o.yaw,0)
	for row=1,3 do for i=1,4-row do
		cyl(m,"Log",.5*s,2.2*s,cf*CF((i-(4-row)*.5)*.55*s,(row-.5)*.5*s,0)*A(0,0,math.pi/2),woodTone(rng),M.Wood,{decor=true})
	end end
end
function Lib.rope(m,o,rng)
	local s=o.scale
	cyl(m,"Coil",.5*s,1.4*s,CF(o.x,o.y+.25*s,o.z),RGB(160,140,90),M.Fabric)
	cyl(m,"Coil2",.4*s,1*s,CF(o.x,o.y+.6*s,o.z),RGB(150,130,80),M.Fabric,{decor=true})
end

-- ===== SHRINE / ARCHITECTURE =====
function Lib.stoneLantern(m,o,rng)
	local s=o.scale
	local col=if o.variant==1 then C.stone else RGB(110,110,116)
	part(m,"Base",V(1.8*s,.5*s,1.8*s),CF(o.x,o.y+.25*s,o.z),col,M.Slate)
	cyl(m,"Pedestal",.7*s,1.1*s,CF(o.x,o.y+.85*s,o.z),col,M.Slate,{decor=true})
	cyl(m,"Post",1.4*s,.5*s,CF(o.x,o.y+1.9*s,o.z),col,M.Slate)
	part(m,"Housing",V(1.2*s,1*s,1.2*s),CF(o.x,o.y+3.1*s,o.z),col,M.Slate)
	local fire=part(m,"Light",V(.8*s,.6*s,.8*s),CF(o.x,o.y+3.1*s,o.z),RGB(235,170,90),M.Neon,{decor=true,noShadow=true})
	fire.Transparency=.2
	part(m,"Roof",V(1.8*s,.4*s,1.8*s),CF(o.x,o.y+3.8*s,o.z),col,M.Slate,{decor=true})
	part(m,"Cap",V(.6*s,.5*s,.6*s),CF(o.x,o.y+4.2*s,o.z),col,M.Slate,{decor=true})
	if o.variant==3 then moss(m,CF(o.x,o.y+.5*s,o.z),V(1.4*s,.08,1.4*s)) end
end
function Lib.sign(m,o,rng)
	local s=o.scale
	local cf=CF(o.x,o.y,o.z)*A(0,o.yaw,0)
	part(m,"Post",V(.3,3*s,.3),cf*CF(0,1.5*s,0),C.wood,M.Wood)
	part(m,"Board",V(2.2*s,1.2*s,.2),cf*CF(0,2.6*s,0),woodTone(rng),M.WoodPlanks)
	part(m,"Frame",V(2.4*s,.18,.24),cf*CF(0,3.2*s,0),C.wood,M.Wood,{decor=true})
end
function Lib.offeringBox(m,o,rng)
	local s=o.scale
	local cf=CF(o.x,o.y,o.z)*A(0,o.yaw,0)
	part(m,"Box",V(3*s,1.6*s,2*s),cf*CF(0,.8*s,0),C.wood,M.WoodPlanks)
	for i=1,5 do part(m,"Slat",V(.18,.3*s,2*s),cf*CF(-1.2*s+i*.6*s,1.7*s,0),C.woodDark or C.wood,M.Wood,{decor=true}) end
	part(m,"Trim",V(3.2*s,.3,2.2*s),cf*CF(0,1.65*s,0),C.verm or RGB(150,40,40),M.Wood,{decor=true})
end
function Lib.statue(m,o,rng)
	local s=o.scale
	local col=C.stoneDark or RGB(90,90,96)
	part(m,"Plinth",V(1.8*s,.8*s,1.8*s),CF(o.x,o.y+.4*s,o.z),col,M.Slate)
	part(m,"Body",V(1.2*s,2.2*s,1*s),CF(o.x,o.y+1.9*s,o.z),col,M.Slate)
	part(m,"Head",V(.9*s,.9*s,.9*s),CF(o.x,o.y+3.3*s,o.z),col,M.Slate,{shape=Enum.PartType.Ball})
	if o.variant==2 then part(m,"Ears",V(1.3*s,.4*s,.5*s),CF(o.x,o.y+3.8*s,o.z),col,M.Slate,{decor=true}) end
	moss(m,CF(o.x,o.y+.8*s,o.z),V(1.4*s,.08,1.4*s))
end
function Lib.prayerRack(m,o,rng)
	local s=o.scale
	local cf=CF(o.x,o.y,o.z)*A(0,o.yaw,0)
	for _,sx in {-1,1} do part(m,"Post",V(.25,3*s,.25),cf*CF(sx*1.6*s,1.5*s,0),C.wood,M.Wood) end
	part(m,"Beam",V(3.6*s,.2,.2),cf*CF(0,2.9*s,0),C.wood,M.Wood)
	for i=1,5 do
		part(m,"Plaque",V(.5*s,.7*s,.08),cf*CF(-1.2*s+i*.6*s,2.3*s,0),woodTone(rng),M.WoodPlanks,{decor=true,tag="OF_Sway"})
	end
end

-- ===== FOREST =====
function Lib.fallenTree(m,o,rng)
	local s=o.scale
	local cf=CF(o.x,o.y+.6*s,o.z)*A(0,o.yaw,math.pi/2)
	cyl(m,"Trunk",9*s,1.3*s,cf,woodTone(rng),M.Wood)
	part(m,"Moss",V(4*s,.25,1.2*s),CF(o.x,o.y+1.2*s,o.z)*A(0,o.yaw,0),C.moss,M.Grass,{decor=true,noShadow=true})
	for _,e in {-1,1} do cyl(m,"Root",.4,1.5*s,CF(o.x+math.cos(o.yaw)*e*4.5*s,o.y+.5*s,o.z-math.sin(o.yaw)*e*4.5*s)*A(0,o.yaw,math.pi/2),C.wood,M.Wood,{decor=true}) end
end
function Lib.branch(m,o,rng)
	local s=o.scale
	cyl(m,"Branch",.22,3*s,CF(o.x,o.y+.15,o.z)*A(0,o.yaw,math.pi/2),woodTone(rng),M.Wood,{decor=true})
	part(m,"Twig",V(.1,.1,1.2*s),CF(o.x+.6*s,o.y+.2,o.z)*A(0,o.yaw+.6,0),C.wood,M.Wood,{decor=true})
end
function Lib.stump(m,o,rng)
	local s=o.scale
	cyl(m,"Stump",1.2*s,1.6*s,CF(o.x,o.y+.6*s,o.z),woodTone(rng),M.Wood)
	cyl(m,"Rings",.1,1.5*s,CF(o.x,o.y+1.2*s,o.z),RGB(120,92,60),M.Wood,{decor=true})
	if o.variant==2 then part(m,"Mushroom",V(.4,.3,.4),CF(o.x+.7*s,o.y+.9*s,o.z),RGB(200,180,150),M.SmoothPlastic,{decor=true,shape=Enum.PartType.Ball}) end
end
function Lib.mushroom(m,o,rng)
	local s=o.scale
	for i=1,3 do
		local dx,dz=(i-2)*.4*s,(i%2)*.3*s
		cyl(m,"Stem",.5*s,.22*s,CF(o.x+dx,o.y+.25*s,o.z+dz),RGB(225,220,205),M.SmoothPlastic,{decor=true})
		part(m,"Cap",V(.6*s,.3*s,.6*s),CF(o.x+dx,o.y+.55*s,o.z+dz),if o.variant==1 then RGB(190,60,50) else RGB(200,170,120),M.SmoothPlastic,{decor=true,shape=Enum.PartType.Ball})
	end
end
function Lib.flower(m,o,rng)
	local s=o.scale
	local col=if o.variant==1 then RGB(230,120,170) elseif o.variant==2 then RGB(240,210,90) else RGB(180,140,230)
	for i=1,4 do
		local a=i/4*6.283
		part(m,"Stem",V(.08,.8*s,.08),CF(o.x+math.cos(a)*.3*s,o.y+.4*s,o.z+math.sin(a)*.3*s),C.leaf,M.Grass,{decor=true,noShadow=true})
		part(m,"Bloom",V(.3*s,.2*s,.3*s),CF(o.x+math.cos(a)*.3*s,o.y+.85*s,o.z+math.sin(a)*.3*s),col,M.SmoothPlastic,{decor=true,shape=Enum.PartType.Ball,noShadow=true})
	end
end
function Lib.fern(m,o,rng)
	local s=o.scale
	for i=1,5 do
		local a=i/5*6.283
		part(m,"Frond",V(1.6*s,.12,.4*s),CF(o.x+math.cos(a)*.5*s,o.y+.4*s,o.z+math.sin(a)*.5*s)*A(0,a,.4),C.bambooLeaf,M.Grass,{decor=true,noShadow=true,tag="OF_Sway"})
	end
end
function Lib.grass(m,o,rng)
	local s=o.scale
	for i=1,5 do
		local a=i/5*6.283
		part(m,"Blade",V(.1,1.3*s,.3*s),CF(o.x+math.cos(a)*.25*s,o.y+.6*s,o.z+math.sin(a)*.25*s)*A(.15,a,0),C.leaf,M.Grass,{decor=true,noShadow=true,tag="OF_Sway"})
	end
end
function Lib.bush(m,o,rng)
	local s=o.scale
	part(m,"Bush",V(2.2*s,1.5*s,2.2*s),CF(o.x,o.y+.7*s,o.z),C.leaf,M.Grass,{decor=true,noShadow=true,shape=Enum.PartType.Ball,tag="OF_Sway"})
	if o.variant==2 then part(m,"Berries",V(.3,.3,.3),CF(o.x+.6*s,o.y+1.2*s,o.z+.4*s),RGB(190,50,60),M.SmoothPlastic,{decor=true,shape=Enum.PartType.Ball}) end
end
function Lib.root(m,o,rng)
	local s=o.scale
	for i=1,3 do
		local a=o.yaw+i*.7
		part(m,"Root",V(2*s,.3,.4),CF(o.x+math.cos(a)*.8*s,o.y+.15,o.z+math.sin(a)*.8*s)*A(0,a,.1),woodTone(rng),M.Wood,{decor=true})
	end
end
function Lib.stones(m,o,rng)
	local s=o.scale
	for i=1,4 do
		local a=i/4*6.283+o.yaw
		part(m,"Stone",V(1*s,.7*s,.9*s),CF(o.x+math.cos(a)*.7*s,o.y+.3*s,o.z+math.sin(a)*.7*s)*A(.1,a,.1),C.stone,M.Rock,{decor=true})
	end
end
function Lib.leaves(m,o,rng)
	local s=o.scale
	part(m,"LeafLitter",V(2.4*s,.1,2.4*s),CF(o.x,o.y+.05,o.z),if o.variant==1 then C.maple else C.leaf,M.Grass,{decor=true,noShadow=true,transparency=.15})
end
function Lib.bambooCluster(m,o,rng)
	local s=o.scale
	for i=1,4 do
		local dx,dz=(i%2)*.6*s-.3*s,math.floor(i/2)*.6*s-.3*s
		cyl(m,"Stalk",7*s,.35*s,CF(o.x+dx,o.y+3.5*s,o.z+dz)*A(.03,0,.04),C.bamboo or RGB(96,128,66),M.Grass,{decor=true,tag="OF_Sway"})
		part(m,"Leaves",V(1.4*s,.8*s,1.4*s),CF(o.x+dx,o.y+7*s,o.z+dz),C.bambooLeaf,M.Grass,{decor=true,noShadow=true,shape=Enum.PartType.Ball,tag="OF_Sway"})
	end
end

-- ===== ROAD =====
function Lib.stoneMarker(m,o,rng)
	local s=o.scale
	part(m,"Marker",V(.8*s,2*s,.6*s),CF(o.x,o.y+1*s,o.z)*A(0,o.yaw,.03),C.stone,M.Slate)
	part(m,"Cap",V(1*s,.3,.8*s),CF(o.x,o.y+2.1*s,o.z),C.stoneDark or C.stone,M.Slate,{decor=true})
	moss(m,CF(o.x,o.y,o.z),V(.7*s,.06,.6*s))
end
function Lib.signpost(m,o,rng)
	local s=o.scale
	local cf=CF(o.x,o.y,o.z)*A(0,o.yaw,0)
	part(m,"Post",V(.3,3.4*s,.3),cf*CF(0,1.7*s,0),C.wood,M.Wood)
	part(m,"Arm1",V(2*s,.5,.18),cf*CF(.7*s,3*s,0),woodTone(rng),M.WoodPlanks)
	part(m,"Arm2",V(1.6*s,.45,.18),cf*CF(-.5*s,2.4*s,0)*A(0,.4,0),woodTone(rng),M.WoodPlanks,{decor=true})
end
function Lib.roadsideShrine(m,o,rng)
	local s=o.scale
	local cf=CF(o.x,o.y,o.z)*A(0,o.yaw,0)
	part(m,"Base",V(2*s,.6*s,1.6*s),cf*CF(0,.3*s,0),C.stone,M.Slate)
	part(m,"Box",V(1.4*s,1.6*s,1.2*s),cf*CF(0,1.4*s,0),C.wood,M.WoodPlanks)
	part(m,"Roof",V(2.2*s,.3,1.8*s),cf*CF(0,2.4*s,0),C.roof,M.Slate,{decor=true})
	part(m,"RoofUp",V(1.6*s,.25,1.3*s),cf*CF(0,2.65*s,0),C.stoneDark or C.stone,M.Slate,{decor=true})
end
function Lib.brokenCart(m,o,rng)
	local s=o.scale
	local cf=CF(o.x,o.y,o.z)*A(0,o.yaw,.12)
	part(m,"Frame",V(3.6*s,.35,1.8*s),cf*CF(0,.8*s,0),woodTone(rng),M.WoodPlanks)
	part(m,"Side",V(3*s,.7*s,.15),cf*CF(0,1.2*s,.8*s),woodTone(rng),M.Wood,{decor=true})
	wheel(m,cf*CF(1*s,.7*s,1*s),.8*s,rng)
	part(m,"BrokenWheel",V(.2,1.4*s,.2),cf*CF(-1.2*s,.5*s,-1*s)*A(0,0,.8),C.wood,M.Wood,{decor=true})
	part(m,"Spill",V(1.6*s,.4,1.2*s),cf*CF(-2.4*s,.2*s,0),RGB(150,130,90),M.Ground,{decor=true})
end
function Lib.brokenFence(m,o,rng)
	local s=o.scale
	local cf=CF(o.x,o.y,o.z)*A(0,o.yaw,0)
	part(m,"Post",V(.3,1.8*s,.3),cf*CF(-1.5*s,.9*s,0),woodTone(rng),M.Wood)
	part(m,"PostLean",V(.3,1.6*s,.3),cf*CF(1.5*s,.7*s,0)*A(0,0,.4),woodTone(rng),M.Wood,{decor=true})
	part(m,"Rail",V(2.4*s,.2,.16),cf*CF(0,1.2*s,0)*A(0,0,.25),woodTone(rng),M.Wood,{decor=true})
	part(m,"Fallen",V(2*s,.2,.16),cf*CF(.4*s,.15,.6*s)*A(0,.5,0),woodTone(rng),M.Wood,{decor=true})
end
function Lib.restArea(m,o,rng)
	local s=o.scale
	local cf=CF(o.x,o.y,o.z)*A(0,o.yaw,0)
	part(m,"Bench",V(3*s,.3,1*s),cf*CF(0,1*s,0),woodTone(rng),M.WoodPlanks)
	for _,sx in {-1,1} do part(m,"Leg",V(.3,1*s,.8*s),cf*CF(sx*1.2*s,.5*s,0),C.wood,M.Wood) end
	part(m,"Roof",V(3.6*s,.2,2.4*s),cf*CF(0,3.2*s,0),C.roof,M.Slate,{decor=true})
	for _,sx in {-1,1} do part(m,"Post",V(.25,3.2*s,.25),cf*CF(sx*1.6*s,1.6*s,-.9*s),C.wood,M.Wood) end
end

-- ===== RIVER =====
function Lib.bankStone(m,o,rng)
	local s=o.scale
	part(m,"Stone",V(2*s,1.2*s,1.6*s),CF(o.x,o.y+.5*s,o.z)*A(.1,o.yaw,.12),C.stone,M.Rock)
	if o.variant==2 then moss(m,CF(o.x,o.y+1.1*s,o.z),V(1.4*s,.08,1.2*s)) end
end
function Lib.reeds(m,o,rng)
	local s=o.scale
	for i=1,6 do
		local a=i/6*6.283
		part(m,"Reed",V(.08,2*s,.15),CF(o.x+math.cos(a)*.4*s,o.y+1*s,o.z+math.sin(a)*.4*s)*A(.1,a,0),C.bambooLeaf,M.Grass,{decor=true,noShadow=true,tag="OF_Sway"})
	end
end
function Lib.dock(m,o,rng)
	local s=o.scale
	local cf=CF(o.x,o.y,o.z)*A(0,o.yaw,0)
	part(m,"Deck",V(5*s,.3,2.4*s),cf*CF(0,.6*s,0),woodTone(rng),M.WoodPlanks)
	for _,sx in {-1,1} do for _,sz in {-1,1} do
		cyl(m,"Pile",1.6*s,.4,cf*CF(sx*2.2*s,-.2*s,sz*1*s),C.wood,M.Wood,{decor=true})
	end end
	part(m,"Post",V(.3,1.6*s,.3),cf*CF(2.3*s,1.4*s,1*s),C.wood,M.Wood,{decor=true})
end

-- ===== STORYTELLING =====
function Lib.campfire(m,o,rng)
	local s=o.scale
	for i=1,6 do
		local a=i/6*6.283
		part(m,"RingStone",V(.6,.5,.5),CF(o.x+math.cos(a)*1.1*s,o.y+.25,o.z+math.sin(a)*1.1*s)*A(0,a,0),C.stone,M.Rock,{decor=true})
	end
	for i=1,3 do
		local a=i/3*6.283
		cyl(m,"Log",.3,1.8*s,CF(o.x,o.y+.3,o.z)*A(0,a,math.pi/2-.3),woodTone(rng),M.Wood,{decor=true})
	end
	local ember=part(m,"Ember",V(.8,.3,.8),CF(o.x,o.y+.35,o.z),RGB(220,110,50),M.Neon,{decor=true,noShadow=true})
	ember.Transparency=.3
end
function Lib.supplies(m,o,rng)
	local s=o.scale
	local cf=CF(o.x,o.y,o.z)*A(0,o.yaw,0)
	plankBox(m,cf*CF(0,0,0),1.8*s,1.8*s,1.8*s,woodTone(rng),rng)
	cyl(m,"Sack",1.2*s,1.2*s,cf*CF(1.6*s,.6*s,.4*s),RGB(150,135,95),M.Fabric,{decor=true})
	part(m,"Crate2",V(1.3*s,1.3*s,1.3*s),cf*CF(-1.4*s,.65*s,-.3*s)*A(0,.4,0),woodTone(rng),M.WoodPlanks,{decor=true})
end
function Lib.tools(m,o,rng)
	local s=o.scale
	local cf=CF(o.x,o.y,o.z)*A(0,o.yaw,0)
	part(m,"Handle",V(.15,2.4*s,.15),cf*CF(0,1.2*s,0)*A(0,0,.3),C.wood,M.Wood,{decor=true})
	part(m,"Head",V(.7*s,.4,.3),cf*CF(.6*s,2.2*s,0),C.metal or RGB(80,78,74),M.Metal,{decor=true})
	part(m,"Bucket",V(1*s,1*s,1*s),cf*CF(1.2*s,.5*s,.6*s),woodTone(rng),M.WoodPlanks,{decor=true})
end
function Lib.belongings(m,o,rng)
	local s=o.scale
	local cf=CF(o.x,o.y,o.z)*A(0,o.yaw,0)
	part(m,"Pack",V(1.2*s,.9*s,.8*s),cf*CF(0,.45*s,0),RGB(120,100,70),M.Fabric)
	part(m,"Bottle",V(.3,.7*s,.3),cf*CF(.9*s,.35*s,.3*s),RGB(90,110,90),M.SmoothPlastic,{decor=true})
	part(m,"Cloth",V(1.4*s,.08,1*s),cf*CF(-.8*s,.05,.4*s)*A(0,.5,0),C.fabric or RGB(130,110,90),M.Fabric,{decor=true})
end
function Lib.ruinedDecor(m,o,rng)
	local s=o.scale
	local cf=CF(o.x,o.y,o.z)*A(0,o.yaw,.2)
	part(m,"BrokenColumn",V(1*s,2.2*s,1*s),cf*CF(0,1.1*s,0),C.stoneDark or C.stone,M.Slate)
	part(m,"Rubble",V(1.4*s,.6,1.2*s),cf*CF(1.2*s,.3,.4*s)*A(0,.6,.1),C.stone,M.Rock,{decor=true})
	part(m,"FallenCap",V(1.2*s,.4,1.2*s),cf*CF(-1*s,.2,-.5*s)*A(0,.3,.3),C.stone,M.Slate,{decor=true})
	moss(m,CF(o.x,o.y+2.2*s,o.z),V(.8*s,.06,.8*s))
end

-- ===== population engine =====
local rayParams
function Props.populate(plan,ctx)
	part,cyl,C,M,V,CF,A,RGB=ctx.part,ctx.cyl,ctx.C,ctx.M,ctx.V,ctx.CF,ctx.A,ctx.RGB
	local rng=ctx.rng
	local folder=ctx.folder("Props")
	rayParams=RaycastParams.new()
	rayParams.FilterType=Enum.RaycastFilterType.Include
	rayParams.FilterDescendantsInstances={workspace.Terrain}
	rayParams.RespectCanCollide=false
	local built=0
	local c={n=0}
	for _,o in plan do
		local builder=Lib[o.kind]
		if not builder then continue end
		-- raycast straight down onto terrain only (props never stack on props/structures)
		local origin=V(o.x,ctx.ground(o.x,o.z)+60,o.z)
		local hit=workspace:Raycast(origin,V(0,-260,0),rayParams)
		o.y=if hit then hit.Position.Y else ctx.ground(o.x,o.z)
		o.normal=if hit then hit.Normal else V(0,1,0)
		local m=Instance.new("Model") m.Name="Prop_"..o.kind
		local ok,err=pcall(builder,m,o,rng)
		if ok then m.Parent=folder built+=1 else m:Destroy() warn("[Props] "..o.kind..": "..tostring(err)) end
		c.n+=1 if c.n%40==0 then task.wait() end
	end
	return built
end
function Props.clear()
	local f=workspace:FindFirstChild("OF_World")
	local p=f and f:FindFirstChild("Props")
	if p then p:Destroy() end
end
Props.Library=Lib
return Props
