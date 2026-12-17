-- ONE FRAME | World layout. PURE DATA + MATH (no Instances) so it can be validated headlessly.
-- +Z is "north". The existing training lab occupies x[-50,50] z[-140,22] and is preserved untouched;
-- the world grows around it. Composition: spawn in the shrine sanctuary, a stone road leading
-- south to the training yard, a river + bridge to the temple on the far hill, village east,
-- ruined arena west, bamboo + sakura groves, a mountain ring that frames everything.
local L={}
L.Seed=20260101
L.Half=256            -- terrain covers [-Half,Half]^2
L.Step=4              -- terrain column width (voxel size)
L.StepFine=2          -- finer columns inside the play radius (smoother slopes, same voxel grid)
L.FineRadius=122      -- half-extent of the fine-grid box
L.BaseY=1             -- matches the lab floor top
L.Lab={x0=-50,x1=50,z0=-140,z1=22}

local function smooth(a,b,x) local t=math.clamp((x-a)/(b-a),0,1) return t*t*(3-2*t) end
L.smooth=smooth

-- deterministic PRNG (no dependence on Roblox Random so headless == in-game)
function L.rng(seed)
	local s=seed%2147483647
	if s<=0 then s+=2147483646 end
	local r={}
	function r.next() s=(s*48271)%2147483647 return s/2147483647 end
	function r.range(a,b) return a+(b-a)*r.next() end
	function r.int(a,b) return math.floor(r.range(a,b+1)) end
	return r
end

-- Flat building zones: terrain is pulled to y inside (rx,rz) and blends over `blend` studs.
L.Zones={
	{name="Sanctuary",x=0,z=76,rx=46,rz=44,y=1,blend=26},
	{name="Lab",x=0,z=-59,rx=62,rz=96,y=1,blend=30},
	{name="Village",x=150,z=56,rx=44,rz=40,y=2,blend=24},
	{name="Arena",x=-140,z=40,rx=40,rz=40,y=1,blend=24},
	{name="Temple",x=0,z=226,rx=34,rz=26,y=12,blend=22},
	{name="Ruins",x=120,z=-150,rx=26,rz=26,y=1,blend=18},
	{name="Paddies",x=150,z=132,rx=48,rz=30,y=1.5,blend=18},
}
L.Roads={ -- polylines of the stone road (width in studs)
	{width=7,pts={{0,48},{0,30},{0,22}}},                                       -- sanctuary -> lab
	{width=6,pts={{46,76},{90,70},{120,62},{150,56}}},                          -- sanctuary -> village
	{width=6,pts={{-46,76},{-90,60},{-120,48},{-140,40}}},                      -- sanctuary -> arena
	{width=6,pts={{22,112},{22,140},{22,170},{10,196},{0,210},{0,226}}},        -- sanctuary -> bridge -> temple
	{width=5,pts={{150,56},{146,96},{140,132},{140,168},{134,196},{104,214},{34,226}}}, -- village -> second bridge -> temple loop
}
L.River={width=15,depth=4,pts={{-256,178},{-170,163},{-90,156},{-20,152},{50,152},{140,168},{256,160}}}
L.Bridge={x=22,z=152,length=32,width=8} -- crosses river along z
L.Bridges={L.Bridge,{x=140,z=168,length=34,width=7}} -- second crossing: village -> temple loop
L.Lakes={{x=-176,z=-34,r=24,depth=2.6}} -- still lake in the western grassland/forest edge
L.Params={Forest=150,GroundCover=180,Logs=14}
L.PropParams={Village=1,Forest=1,Shrine=1,Road=1,River=1,Story=1,MaxProps=650}

local function distSeg(px,pz,ax,az,bx,bz)
	local dx,dz=bx-ax,bz-az
	local t=math.clamp(((px-ax)*dx+(pz-az)*dz)/math.max(1e-6,dx*dx+dz*dz),0,1)
	local qx,qz=ax+dx*t,az+dz*t
	return math.sqrt((px-qx)^2+(pz-qz)^2),t
end
function L.distPoly(px,pz,pts)
	local best=1e9
	for i=1,#pts-1 do
		local d=distSeg(px,pz,pts[i][1],pts[i][2],pts[i+1][1],pts[i+1][2])
		if d<best then best=d end
	end
	return best
end
function L.riverDist(x,z) return L.distPoly(x,z,L.River.pts)-L.River.width*.5 end -- <0 inside water
function L.lakeDist(x,z)
	local best=1e9
	for _,lk in L.Lakes do best=math.min(best,math.sqrt((x-lk.x)^2+(z-lk.z)^2)-lk.r) end
	return best
end
function L.roadDist(x,z)
	local best=1e9
	for _,r in L.Roads do best=math.min(best,L.distPoly(x,z,r.pts)-r.width*.5) end
	return best
end

local function natural(x,z)
	local r=math.sqrt(x*x+z*z)
	-- domain warp bends ridgelines so hills never read as a uniform ring
	local wx=math.noise(x/92+11.3,z/92,L.Seed*.001)*20
	local wz=math.noise(x/92,z/92+5.7,L.Seed*.001)*20
	local X,Z=x+wx,z+wz
	-- multi-octave rolling countryside
	local rolling=math.noise(X/64,Z/64,L.Seed*.001)*4.6
		+math.noise(X/27,Z/27,7.3)*1.7
		+math.noise(X/13,Z/13,3.1)*.55
	-- mountain ring framing the play space, varied by a ridged mask
	local ring=smooth(170,300,r)
	local ridge=math.noise(X/78,Z/78,3.1)+.55
	local mountain=ring*(62+95*math.clamp(ridge,0,1.7))
	-- a dominant north-east range behind the temple for a strong silhouette
	local ne=smooth(0,1,(x+z)/360)*smooth(120,260,r)
	local rangeNE=ne*42*(0.6+0.4*math.noise(X/50,Z/50,9.2))
	-- a soft dry valley to the south-west breaks the bowl symmetry
	local valley=math.exp(-((x+150)^2+(z+40)^2)/9000)*-6
	local h=L.BaseY+rolling+mountain+rangeNE+valley
	-- rocky plateaus in the north-east pass: discrete flat tops with irregular edges
	local passMask=smooth(0,1,(x+z)/300)*smooth(150,240,r)
	if passMask>0 then
		local mesa=math.clamp(math.noise(X/46,Z/46,17.7)+.5,0,1)
		h+=passMask*(math.floor(mesa*3)/3)*18
	end
	-- irregular cliff bands: partially quantize tall mountain slopes into stepped ledges
	local steep=math.clamp((mountain-30)/60,0,1)
	if steep>0 then
		h+=(math.floor(h/7)*7-h)*steep*.3
	end
	return h
end
function L.height(x,z)
	local h=natural(x,z)
	for _,zn in L.Zones do
		local dx=math.max(0,math.abs(x-zn.x)-zn.rx)
		local dz=math.max(0,math.abs(z-zn.z)-zn.rz)
		local d=math.sqrt(dx*dx+dz*dz)
		local w=1-smooth(0,zn.blend,d)
		if w>0 then h=h+(zn.y-h)*w end
	end
	-- still-pond pad: flatten a small disc so the water surface sits level
	local pd=math.sqrt((x+64)^2+(z-112)^2)
	if pd<20 then h=h+(1-h)*(1-smooth(12,20,pd)) end
	for _,lk in L.Lakes do
		local d=math.sqrt((x-lk.x)^2+(z-lk.z)^2)
		if d<lk.r+10 then h=h+((L.BaseY-lk.depth)-h)*(1-smooth(lk.r-6,lk.r+8,d)) end
	end
	local rd=L.riverDist(x,z)
	if rd<14 then
		-- carve a bank down to river bed, steeper near the water
		local bank=1-smooth(0,14,rd)
		local bed=L.BaseY-L.River.depth
		h=h+(math.min(h,bed+ (math.max(rd,0)*.28)) -h)*bank
	end
	return h
end
function L.slope(x,z)
	local s=2
	local hx=(L.height(x+s,z)-L.height(x-s,z))/(2*s)
	local hz=(L.height(x,z+s)-L.height(x,z-s))/(2*s)
	return math.sqrt(hx*hx+hz*hz)
end
function L.inLab(x,z,pad) pad=pad or 0 local b=L.Lab return x>=b.x0-pad and x<=b.x1+pad and z>=b.z0-pad and z<=b.z1+pad end
function L.inZone(name,x,z)
	for _,zn in L.Zones do if zn.name==name then return math.abs(x-zn.x)<=zn.rx and math.abs(z-zn.z)<=zn.rz end end
	return false
end
-- distinct environmental regions drive vegetation kind/density + ground cover
function L.region(x,z)
	local r=math.sqrt(x*x+z*z)
	if L.inLab(x,z,0) then return "Lab" end
	if L.inZone("Village",x,z) or L.inZone("Paddies",x,z) then return "Village" end
	if L.inZone("Temple",x,z) or L.inZone("Sanctuary",x,z) then return "ShrineMountain" end
	if L.riverDist(x,z)<10 then return "RiverFalls" end
	if L.lakeDist(x,z)<6 then return "RiverFalls" end
	if L.height(x,z)>40 then return "RockyPass" end
	if math.sqrt((x+64)^2+(z-112)^2)<46 then return "SakuraValley" end
	for _,g in {{-120,-110,50},{-190,110,40},{170,-70,36}} do
		if math.sqrt((x-g[1])^2+(z-g[2])^2)<g[3] then return "Bamboo" end
	end
	if z<-60 then return "Grassland" end
	return "Forest"
end

-- ===== intelligent prop population plan (pure data; headless-testable) =====
function L.planProps(W)
	local rng=L.rng(L.Seed+99)
	local plan={}
	local cell=6
	local grid={}
	local function spaced(x,z,minD)
		local gx,gz=math.floor(x/cell),math.floor(z/cell)
		for ix=gx-1,gx+1 do for iz=gz-1,gz+1 do
			local b=grid[ix..","..iz]
			if b then for _,q in b do if (q[1]-x)^2+(q[2]-z)^2<minD*minD then return false end end end
		end end
		return true
	end
	local function occupy(x,z) local k=math.floor(x/cell)..","..math.floor(z/cell) grid[k]=grid[k] or {} table.insert(grid[k],{x,z}) end
	local function houseBlocked(x,z)
		for _,h in W.houses do
			local dx,dz=x-h.x,z-h.z
			local c,s=math.cos(-h.yaw),math.sin(-h.yaw)
			local lx,lz=dx*c-dz*s,dx*s+dz*c
			if math.abs(lx)<h.w*.5+1.5 and math.abs(lz)<h.d*.5+1.5 then return true end
			if math.abs(lx)<2.5 and lz<-h.d*.5 and lz>-h.d*.5-5 then return true end
		end
		return false
	end
	local function try(kind,x,z,o)
		o=o or {}
		if #plan>=L.PropParams.MaxProps then return false end
		if math.abs(x)>L.Half-3 or math.abs(z)>L.Half-3 then return false end
		if L.inLab(x,z,1) then return false end
		local rd=L.riverDist(x,z)
		if o.bank then if rd<-0.5 or rd>7 then return false end
		elseif rd<(o.waterPad or 2) then return false end
		if L.lakeDist(x,z)<(o.waterPad or 2) then return false end
		local road=L.roadDist(x,z)
		if o.roadside then if road<2.5 or road>9 then return false end
		elseif road<(o.roadPad or 3) then return false end
		if L.slope(x,z)>(o.maxSlope or .6) then return false end
		if o.village and houseBlocked(x,z) then return false end
		if not spaced(x,z,o.minD or 3) then return false end
		occupy(x,z)
		plan[#plan+1]={kind=kind,x=x,z=z,yaw=o.yaw or rng.range(0,6.283),scale=o.scale or rng.range(.85,1.15),variant=rng.int(1,3),region=o.region or L.region(x,z)}
		return true
	end
	for _,h in W.houses do
		local c,s=math.cos(h.yaw),math.sin(h.yaw)
		local function l2w(lx,lz) return h.x+lx*c-lz*s,h.z+lx*s+lz*c end
		for _,side in {-1,1} do
			local x,z=l2w(side*(h.w*.5+1.8),-h.d*.5-1)
			try(rng.next()<.5 and "barrel" or "crate",x,z,{village=true,region="Village",minD=2.2,yaw=h.yaw})
		end
		local x,z=l2w(h.w*.5+2,h.d*.2)
		try(({"basket","pot","bucket"})[rng.int(1,3)],x,z,{village=true,region="Village",minD=2})
		local bx,bz=l2w(-h.w*.5-2.5,0)
		try("bench",bx,bz,{village=true,region="Village",minD=3,yaw=h.yaw+math.pi/2})
		local fx,fz=l2w(h.w*.5+2.4,h.d*.35)
		try("firewood",fx,fz,{village=true,region="Village",minD=2.5,yaw=h.yaw})
		local hx,hz=l2w(2.7,-h.d*.5-1.2)
		try("hangLantern",hx,hz,{village=true,region="Village",minD=2,yaw=h.yaw})
	end
	local vc=L.Zones[3]
	try("stall",vc.x+6,vc.z-6,{village=true,region="Village",minD=5})
	try("cart",vc.x-34,vc.z-30,{village=true,region="Village",minD=5})
	try("awning",vc.x+11,vc.z-6,{village=true,region="Village",minD=4})
	try("table",vc.x+34,vc.z+30,{village=true,region="Village",minD=4})
	try("rope",vc.x-4,vc.z-9,{village=true,region="Village",minD=3})
	for i=1,8 do local a=i/8*6.283 try("fence",vc.x+math.cos(a)*30,vc.z+math.sin(a)*26,{village=true,region="Village",minD=4,yaw=a+math.pi/2}) end
	for i=0,3 do
		local z=40+i*10
		try("stoneLantern",-7,z,{region="ShrineMountain",minD=4,yaw=0})
		try("stoneLantern",7,z,{region="ShrineMountain",minD=4,yaw=0})
	end
	try("offeringBox",0,90,{region="ShrineMountain",minD=4,yaw=0,roadPad=0})
	try("sign",-5,86,{region="ShrineMountain",minD=3})
	try("statue",-9,94,{region="ShrineMountain",minD=4,yaw=0})
	try("statue",9,94,{region="ShrineMountain",minD=4,yaw=0})
	try("prayerRack",12,88,{region="ShrineMountain",minD=4})
	local forestKinds={"fallenTree","branch","stump","mushroom","flower","fern","grass","bush","root","stones","leaves","bambooCluster"}
	local count=math.floor(160*L.PropParams.Forest)
	local placed,tries=0,0
	while placed<count and tries<count*14 do
		tries+=1
		local x,z=rng.range(-236,236),rng.range(-236,236)
		local reg=L.region(x,z)
		if reg=="Forest" or reg=="Bamboo" or reg=="SakuraValley" then
			local kind=if reg=="Bamboo" then (rng.next()<.5 and "bambooCluster" or "fern") else forestKinds[rng.int(1,#forestKinds)]
			local maxSlope=if kind=="stones" then .9 else .55
			if try(kind,x,z,{region=reg,minD=if kind=="fallenTree" then 8 else 3,maxSlope=maxSlope}) then placed+=1 end
		end
	end
	local roadKinds={"stoneMarker","signpost","roadsideShrine","brokenFence","restArea","stones"}
	for _,rd in L.Roads do
		local pts=rd.pts
		for i=1,#pts-1 do
			local ax,az,bx,bz=pts[i][1],pts[i][2],pts[i+1][1],pts[i+1][2]
			local len=math.sqrt((bx-ax)^2+(bz-az)^2)
			if len<1 then continue end
			local dx,dz=(bx-ax)/len,(bz-az)/len
			local t=12
			while t<len-6 do
				if rng.next()<.55 then
					local side=rng.next()<.5 and 1 or -1
					local off=rd.width*.5+rng.range(2.5,5)
					local x,z=ax+dx*t+(-dz)*side*off,az+dz*t+(dx)*side*off
					try(roadKinds[(i+math.floor(t/20))%6+1],x,z,{roadside=true,region="Road",minD=6,yaw=math.atan2(dx,dz)})
				end
				t+=rng.range(20,34)
			end
		end
	end
	try("brokenCart",90,66,{roadside=true,region="Road",minD=6})
	local rp=math.floor(40*L.PropParams.River)
	local rplaced,rtries=0,0
	while rplaced<rp and rtries<rp*20 do
		rtries+=1
		local x,z=rng.range(-236,236),rng.range(-236,236)
		local rd=L.riverDist(x,z)
		if rd>0 and rd<6 then
			local kind=rng.next()<.6 and "bankStone" or "reeds"
			if try(kind,x,z,{bank=true,region="RiverFalls",minD=3,maxSlope=.8}) then rplaced+=1 end
		end
	end
	try("dock",50,160,{bank=true,region="RiverFalls",minD=6,yaw=0,maxSlope=.9})
	try("campfire",-140,40,{region="Story",minD=5,roadPad=0})
	try("firewood",176,72,{region="Village",minD=3,roadPad=1})
	try("hangLantern",178,42,{region="Village",minD=2,roadPad=1})
	try("hangLantern",126,80,{region="Village",minD=2,roadPad=1})
	try("stoneMarker",-100,38,{region="Road",minD=5,roadPad=2})
	try("roadsideShrine",-108,34,{region="Road",minD=6,roadPad=2})
	try("brokenFence",-116,30,{region="Road",minD=5,roadPad=2})
	try("restArea",-124,26,{region="Road",minD=6,roadPad=2})
	local storyKinds={"campfire","supplies","tools","belongings","ruinedDecor","brokenCart","brokenFence"}
	for _,zn in {L.Zones[4],L.Zones[6]} do
		local cnt=math.floor(10*L.PropParams.Story)
		local sp,st=0,0
		while sp<cnt and st<cnt*20 do
			st+=1
			local a,rr=rng.range(0,6.283),rng.range(6,zn.rx-2)
			local x,z=zn.x+math.cos(a)*rr,zn.z+math.sin(a)*rr
			if try(storyKinds[rng.int(1,#storyKinds)],x,z,{region="Story",minD=4,roadPad=1}) then sp+=1 end
		end
	end
	W.propPlan=plan
	return plan
end
-- ===== authored placement lists =====
function L.generate()
	local rng=L.rng(L.Seed)
	local W={torii={},lanterns={},houses={},bamboo={},sakura={},pillars={},dummies={},anomalies={},rocks={},props={},
		shrine={x=0,z=100,w=22,d=14,facing=0},spawn={x=0,z=62},
		sanctuary={x=0,z=78,w=84,d=76},pagoda={x=0,z=228}}
	W.towers={{x=118,z=96,yaw=0},{x=-104,z=88,yaw=0}}
	W.waterfall={x=-236,z=176,tiers=3}
	-- torii: entrance gate to the sanctuary, a second processional gate, one at the temple stairs
	W.torii[#W.torii+1]={x=0,z=44,scale=1.15}
	W.torii[#W.torii+1]={x=0,z=64,scale=1}
	W.torii[#W.torii+1]={x=0,z=206,scale=1.2}
	W.torii[#W.torii+1]={x=102,z=66,scale=.9}
	-- lantern lines along the roads (every ~14 studs, alternating sides). Only a subset get lights.
	for ri,rd in L.Roads do
		local pts=rd.pts
		local acc=0
		for i=1,#pts-1 do
			local ax,az,bx,bz=pts[i][1],pts[i][2],pts[i+1][1],pts[i+1][2]
			local len=math.sqrt((bx-ax)^2+(bz-az)^2)
			local dx,dz=(bx-ax)/len,(bz-az)/len
			local t=0
			while t<len do
				if acc>=14 then
					acc=0
					local side=(#W.lanterns%2==0) and 1 or -1
					local px=ax+dx*t+(-dz)*side*(rd.width*.5+1.6)
					local pz=az+dz*t+(dx)*side*(rd.width*.5+1.6)
					if not L.inLab(px,pz,2) and L.riverDist(px,pz)>3 then
						W.lanterns[#W.lanterns+1]={x=px,z=pz,lit=(#W.lanterns%3==0)}
					end
				end
				t+=2 acc+=2
			end
		end
	end
	-- sanctuary courtyard lanterns (ring), lit
	for i=1,8 do
		local a=i/8*math.pi*2
		W.lanterns[#W.lanterns+1]={x=math.cos(a)*30,z=78+math.sin(a)*28,lit=true,courtyard=true}
	end
	-- village: houses on a loose ring around a well, facing centre
	local vc=L.Zones[3]
	for i=1,7 do
		local a=i/7*math.pi*2+rng.range(-.15,.15)
		local rr=rng.range(18,28)
		W.houses[#W.houses+1]={x=vc.x+math.cos(a)*rr,z=vc.z+math.sin(a)*rr*.85,yaw=a+math.pi,w=rng.range(9,13),d=rng.range(8,11)}
	end
	-- arena: ring of broken pillars + dummies
	local ac=L.Zones[4]
	for i=1,12 do
		local a=i/12*math.pi*2
		W.pillars[#W.pillars+1]={x=ac.x+math.cos(a)*27,z=ac.z+math.sin(a)*27,h=rng.range(5,17),broken=rng.next()<.55,lean=rng.range(-.12,.12)}
	end
	for i=1,3 do
		local a=i/3*math.pi*2+.5
		W.dummies[#W.dummies+1]={name="Arena"..i,x=ac.x+math.cos(a)*11,z=ac.z+math.sin(a)*11,faceX=ac.x,faceZ=ac.z}
	end
	-- ruins field (southeast): scattered but clustered fallen pillars
	local rc=L.Zones[6]
	for i=1,9 do
		W.pillars[#W.pillars+1]={x=rc.x+rng.range(-20,20),z=rc.z+rng.range(-20,20),h=rng.range(3,10),broken=true,lean=rng.range(-.3,.3)}
	end
	-- bamboo groves: dense stalks, rejection sampled inside discs, clear of roads/river/lab/zones
	local function clear(x,z,pad)
		if math.abs(x)>L.Half-8 or math.abs(z)>L.Half-8 then return false end
		if L.inLab(x,z,6) then return false end
		if L.riverDist(x,z)<(pad or 6) then return false end
		if L.lakeDist(x,z)<(pad or 6) then return false end
		if L.roadDist(x,z)<4 then return false end
		for _,zn in L.Zones do
			if math.abs(x-zn.x)<zn.rx+4 and math.abs(z-zn.z)<zn.rz+4 then return false end
		end
		return L.slope(x,z)<.7
	end
	L.clear=clear
	local groves={{-120,-110,50,110},{-190,110,40,60},{170,-70,36,70}}
	for _,g in groves do
		local placed,tries=0,0
		while placed<g[4] and tries<g[4]*12 do
			tries+=1
			local a,rr=rng.range(0,6.283),math.sqrt(rng.next())*g[3]
			local x,z=g[1]+math.cos(a)*rr,g[2]+math.sin(a)*rr
			if clear(x,z) then W.bamboo[#W.bamboo+1]={x=x,z=z,h=rng.range(22,34),lean=rng.range(-.07,.07)} placed+=1 end
		end
	end
	-- sakura: avenue lining the sanctuary->lab road plus groves by the river
	for i=0,5 do
		for _,side in {-1,1} do
			local x,z=side*13,24+i*5
			if i>=0 and not L.inLab(x,z,0) then W.sakura[#W.sakura+1]={x=x,z=z+10,s=rng.range(.9,1.2)} end
		end
	end
	for _,c in {{-70,128,30},{105,138,28},{-30,190,22}} do
		local placed,tries=0,0
		while placed<9 and tries<200 do
			tries+=1
			local a,rr=rng.range(0,6.283),math.sqrt(rng.next())*c[3]
			local x,z=c[1]+math.cos(a)*rr,c[2]+math.sin(a)*rr
			if clear(x,z,10) then W.sakura[#W.sakura+1]={x=x,z=z,s=rng.range(.8,1.5)} placed+=1 end
		end
	end
	-- rocks near river & arena for visual breakup
	for i=1,28 do
		local x,z=rng.range(-230,230),rng.range(-230,230)
		if clear(x,z,3) then W.rocks[#W.rocks+1]={x=x,z=z,s=rng.range(2,7),yaw=rng.range(0,6.28)} end
	end
	-- destructible props (urns/crates) near the village, ruins and arena. Breakable by routes.
	local function propsAround(zn,count,rmin,rmax,kind)
		local placed,tries=0,0
		while placed<count and tries<count*30 do
			tries+=1
			local a,rr=rng.range(0,6.283),rng.range(rmin,rmax)
			local x,z=zn.x+math.cos(a)*rr,zn.z+math.sin(a)*rr
			local ok=clear(x,z,4) or (math.abs(x-zn.x)<zn.rx and math.abs(z-zn.z)<zn.rz and L.riverDist(x,z)>4 and L.roadDist(x,z)>2.5)
			if ok then
				for _,h in W.houses do if (h.x-x)^2+(h.z-z)^2<(math.max(h.w,h.d)*.5+3)^2 then ok=false end end
				for _,pl in W.pillars do if (pl.x-x)^2+(pl.z-z)^2<16 then ok=false end end
			end
			if ok then W.props[#W.props+1]={x=x,z=z,kind=(placed%2==0) and "Urn" or "Crate",yaw=rng.range(0,6.28)} placed+=1 end
		end
	end
	propsAround(L.Zones[3],9,10,34)
	propsAround(L.Zones[6],6,8,24)
	propsAround(L.Zones[4],5,32,38)
	-- magical anomalies: floating shard rings (client animates)
	W.anomalies[#W.anomalies+1]={x=ac.x,z=ac.z,y=34,r=14,n=9,kind="Arena"}
	W.anomalies[#W.anomalies+1]={x=0,z=226,y=50,r=18,n=11,kind="Temple"}
	W.anomalies[#W.anomalies+1]={x=120,z=-150,y=22,r=10,n=7,kind="Ruins"}
	-- ===== v3: richer authored environment (paddies, pond, stairs, maples, mixed forest, well) =====
	W.paddies={}
	for _,pc in {{118,118},{152,130},{184,116},{138,152}} do
		if L.riverDist(pc[1],pc[2])>3 and not L.inLab(pc[1],pc[2],4) then
			W.paddies[#W.paddies+1]={x=pc[1],z=pc[2],w=rng.range(16,22),d=rng.range(12,16),yaw=rng.range(-.2,.2)}
		end
	end
	W.pond={x=-64,z=112,r=15}
	W.stairs={{x=0,z=200,steps=8,dir=1,y0=L.height(0,200),y1=L.height(0,224)}}
	local vc2=L.Zones[3]
	W.well={x=vc2.x,z=vc2.z}
	for i=1,3 do W.torii[#W.torii+1]={x=6,z=150+i*16,scale=.85} end
	W.maples={}
	for _,c in {{-180,90,26},{-110,70,20},{170,-110,22}} do
		local placed,tries=0,0
		while placed<8 and tries<220 do
			tries+=1
			local a,rr=rng.range(0,6.283),math.sqrt(rng.next())*c[3]
			local x,z=c[1]+math.cos(a)*rr,c[2]+math.sin(a)*rr
			if clear(x,z,9) then W.maples[#W.maples+1]={x=x,z=z,s=rng.range(.9,1.5)} placed+=1 end
		end
	end
	-- mixed forest: Poisson-disc spacing, density rises with elevation (no uniform scatter)
	W.forest={}
	local cell=18
	local grid={}
	local function farEnough(x,z,minD)
		local gx,gz=math.floor(x/cell),math.floor(z/cell)
		for ix=gx-1,gx+1 do for iz=gz-1,gz+1 do
			local b=grid[ix..","..iz]
			if b then for _,q in b do if (q[1]-x)^2+(q[2]-z)^2<minD*minD then return false end end end
		end end
		return true
	end
	local function occupy(x,z)
		local k=math.floor(x/cell)..","..math.floor(z/cell)
		grid[k]=grid[k] or {}
		table.insert(grid[k],{x,z})
	end
	local kinds={"pine","pine","maple","oak"}
	local placed,tries=0,0
	while placed<L.Params.Forest and tries<4200 do
		tries+=1
		local x,z=rng.range(-238,238),rng.range(-238,238)
		if clear(x,z,7) and farEnough(x,z,11) then
			local reg=L.region(x,z)
			local density=math.clamp((L.height(x,z)-2)/30,0.25,1)
			if reg=="Grassland" then density*=.3 elseif reg=="Forest" then density=math.min(1,density*1.3) end
			if rng.next()<density then
				local kind=if reg=="RockyPass" then "pine" elseif reg=="SakuraValley" then "maple" elseif reg=="Grassland" then "oak" else kinds[rng.int(1,4)]
				W.forest[#W.forest+1]={x=x,z=z,kind=kind,s=rng.range(.8,1.6)}
				occupy(x,z) placed+=1
			end
		end
	end
	-- ground cover (ferns/tufts/bushes/scree), Poisson-spaced, biome-typed
	W.groundcover={}
	local gc,gtries=0,0
	while gc<L.Params.GroundCover and gtries<5200 do
		gtries+=1
		local x,z=rng.range(-236,236),rng.range(-236,236)
		if clear(x,z,5) and farEnough(x,z,7) then
			local reg=L.region(x,z)
			local kind=if reg=="Bamboo" then "fern" elseif reg=="Grassland" then "tuft" elseif reg=="RockyPass" then "scree" else "bush"
			W.groundcover[#W.groundcover+1]={x=x,z=z,kind=kind,s=rng.range(.6,1.3)}
			occupy(x,z) gc+=1
		end
	end
	-- fallen logs in the forest
	W.logs={}
	local lg=0
	while lg<L.Params.Logs and gtries<9500 do
		gtries+=1
		local x,z=rng.range(-220,220),rng.range(-220,220)
		if clear(x,z,6) and farEnough(x,z,12) and L.region(x,z)=="Forest" then
			W.logs[#W.logs+1]={x=x,z=z,yaw=rng.range(0,6.28),len=rng.range(6,11)}
			occupy(x,z) lg+=1
		end
	end
	-- zen stone arrangements in the shrine courtyard
	W.stoneClusters={}
	for i=1,3 do
		local a=i/3*6.283
		W.stoneClusters[#W.stoneClusters+1]={x=math.cos(a)*20,z=78+math.sin(a)*16,n=rng.int(3,5)}
	end
	L.planProps(W)
	return W
end

-- ===== validation (headless) =====
function L.validate(W)
	local errs={}
	local function err(s) errs[#errs+1]=s end
	local function inBounds(x,z) return math.abs(x)<=L.Half-2 and math.abs(z)<=L.Half-2 end
	local function chk(kind,list,riverPad)
		for i,o in list do
			if not inBounds(o.x,o.z) then err(kind..i.." out of bounds") end
			if L.inLab(o.x,o.z,0) then err(kind..i.." inside lab") end
			if L.riverDist(o.x,o.z)<(riverPad or 2) and kind~="bridge" then err(kind..i.." in river") end
		end
	end
	chk("torii",W.torii) chk("house",W.houses,4) chk("pillar",W.pillars) chk("bamboo",W.bamboo,4)
	chk("sakura",W.sakura,4) chk("dummy",W.dummies) chk("prop",W.props,3)
	if #W.props<12 then err("too few destructible props: "..#W.props) end
	for i,o in W.lanterns do if not inBounds(o.x,o.z) then err("lantern"..i.." oob") end end
	-- houses: slope and spacing
	for i,h in W.houses do
		if L.slope(h.x,h.z)>.35 then err("house"..i.." on steep ground "..L.slope(h.x,h.z)) end
		for j=i+1,#W.houses do
			local o=W.houses[j]
			if math.sqrt((h.x-o.x)^2+(h.z-o.z)^2)<(h.w+o.w)*.5+2 then err("house overlap "..i.."/"..j) end
		end
	end
	-- sanctuary must contain spawn and shrine; must not intersect lab
	local s=W.sanctuary
	if math.abs(W.spawn.x-s.x)>s.w*.5 or math.abs(W.spawn.z-s.z)>s.d*.5 then err("spawn outside sanctuary") end
	if L.inLab(s.x,s.z-s.d*.5,0) then err("sanctuary overlaps lab") end
	-- bridge crosses the river and its ends are on land
	local b=L.Bridge
	if L.riverDist(b.x,b.z)>-1 then err("bridge centre not over water") end
	if L.riverDist(b.x,b.z-b.length*.5-2)<1 or L.riverDist(b.x,b.z+b.length*.5+2)<1 then err("bridge ends in water") end
	-- every road ends connect to something (distance to a zone)
	for i,rd in L.Roads do
		local e=rd.pts[#rd.pts]
		local ok=false
		for _,zn in L.Zones do if math.abs(e[1]-zn.x)<=zn.rx+2 and math.abs(e[2]-zn.z)<=zn.rz+2 then ok=true end end
		if not ok then err("road"..i.." dead-ends") end
	end
	-- flat zones really are flat at centre; mountains rise at the rim
	for _,zn in L.Zones do
		if math.abs(L.height(zn.x,zn.z)-zn.y)>.01 then err(zn.name.." not flat") end
	end
	if L.height(L.Half,L.Half)<40 then err("no mountain wall at rim") end
	-- v3 content checks (additive; existing invariants above are unchanged)
	for i,o in W.paddies or {} do
		if not inBounds(o.x,o.z) then err("paddy"..i.." oob") end
		if L.inLab(o.x,o.z,0) then err("paddy"..i.." in lab") end
		if L.riverDist(o.x,o.z)<2 then err("paddy"..i.." in river") end
	end
	for i,o in W.maples or {} do
		if not inBounds(o.x,o.z) then err("maple"..i.." oob") end
		if L.inLab(o.x,o.z,0) then err("maple"..i.." in lab") end
		if L.riverDist(o.x,o.z)<4 then err("maple"..i.." in river") end
	end
	for i,o in W.forest or {} do
		if not inBounds(o.x,o.z) then err("forest"..i.." oob") end
		if L.inLab(o.x,o.z,0) then err("forest"..i.." in lab") end
		if L.riverDist(o.x,o.z)<4 then err("forest"..i.." in river") end
	end
	if W.pond and (math.abs(W.pond.x)>L.Half-2 or math.abs(W.pond.z)>L.Half-2) then err("pond oob") end
	for i,o in W.groundcover or {} do
		if not inBounds(o.x,o.z) then err("groundcover"..i.." oob") end
		if L.inLab(o.x,o.z,0) then err("groundcover"..i.." in lab") end
	end
	for i,o in W.logs or {} do
		if not inBounds(o.x,o.z) then err("log"..i.." oob") end
		if L.inLab(o.x,o.z,0) then err("log"..i.." in lab") end
		if L.riverDist(o.x,o.z)<3 then err("log"..i.." in river") end
	end
	for i,o in W.stoneClusters or {} do
		if not inBounds(o.x,o.z) then err("stoneCluster"..i.." oob") end
	end
	if W.propPlan then
		local cats={}
		local kinds=0
		for i,o in W.propPlan do
			if not inBounds(o.x,o.z) then err("prop"..i.." oob") end
			if L.inLab(o.x,o.z,0) then err("prop"..i.." in lab") end
			if not cats[o.kind] then cats[o.kind]=true kinds+=1 end
		end
		if #W.propPlan<150 then err("too few props: "..#W.propPlan) end
		if kinds<18 then err("too little prop variety: "..kinds) end
	end
	-- v3 content: lakes, watchtowers, second bridge, cascade waterfall
	for i,lk in L.Lakes do
		if math.abs(lk.x)>L.Half-2 or math.abs(lk.z)>L.Half-2 then err("lake"..i.." oob") end
		if L.inLab(lk.x,lk.z,0) then err("lake"..i.." in lab") end
		if L.height(lk.x,lk.z)>L.BaseY-lk.depth+.5 then err("lake"..i.." bed not carved") end
	end
	for i,t in W.towers or {} do
		if math.abs(t.x)>L.Half-2 or math.abs(t.z)>L.Half-2 then err("tower"..i.." oob") end
		if L.inLab(t.x,t.z,0) then err("tower"..i.." in lab") end
		if L.riverDist(t.x,t.z)<2 then err("tower"..i.." in river") end
		if L.slope(t.x,t.z)>.5 then err("tower"..i.." steep") end
	end
	for i,b in L.Bridges do
		if L.riverDist(b.x,b.z)>-1 then err("bridge"..i.." centre not over water") end
		if L.riverDist(b.x,b.z-b.length*.5-2)<1 or L.riverDist(b.x,b.z+b.length*.5+2)<1 then err("bridge"..i.." ends in water") end
	end
	if W.waterfall and (math.abs(W.waterfall.x)>L.Half-2 or math.abs(W.waterfall.z)>L.Half-2) then err("waterfall oob") end
	return errs
end
return L
