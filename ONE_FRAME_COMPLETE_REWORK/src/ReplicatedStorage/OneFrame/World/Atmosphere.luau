-- ONE FRAME | Client atmosphere: post-processing, camera-following petals/motes, wind sway of tagged
-- vegetation (nearest N only), floating anomaly shards. All per-frame work is bounded and quality scaled.
local RS=game:GetService("RunService")
local Lighting=game:GetService("Lighting")
local Tags=game:GetService("CollectionService")
local Pal=require(script.Parent.Parent.VFX.Palette)
local Layout=require(script.Parent.Layout)
local A={}
local V,CF=Vector3.new,CFrame.new
local NS,NK=Pal.NS,Pal.NK
local SWAY_RANGE,SWAY_MAX=150,110

local conn,folder
local sway,float={},{}
local function fx(class,name,props)
	local o=Lighting:FindFirstChild(name) or Instance.new(class)
	o.Name=name
	for k,v in props do o[k]=v end
	o.Parent=Lighting
	return o
end
local function emitter(parent,name,props)
	local e=Instance.new("ParticleEmitter") e.Name=name
	for k,v in props do e[k]=v end
	e.Parent=parent return e
end

function A.start(level) -- level: 0 low, 1 medium, 2 high
	level=level or 2
	if conn then return end
	fx("ColorCorrectionEffect","OF_Grade",{Saturation=-.14,Contrast=.14,Brightness=-.02,TintColor=Color3.fromRGB(232,218,255)})
	fx("BloomEffect","OF_Bloom",{Intensity=.32,Size=18,Threshold=1.7,Enabled=level>=1})
	fx("DepthOfFieldEffect","OF_DoF",{FarIntensity=.16,NearIntensity=0,FocusDistance=60,InFocusRadius=90,Enabled=level>=2})
	fx("SunRaysEffect","OF_Rays",{Intensity=.04,Spread=.6,Enabled=level>=1})
	folder=Instance.new("Folder") folder.Name="OF_Atmosphere" folder.Parent=workspace
	local anchor=Instance.new("Part") anchor.Name="Drift" anchor.Anchored=true anchor.CanCollide=false anchor.CanQuery=false anchor.CanTouch=false
	anchor.Transparency=1 anchor.Size=V(90,1,90) anchor.Parent=folder
	local rate=({6,14,22})[level+1]
	emitter(anchor,"Petals",{Texture=Pal.Texture.Sparkle,Rate=rate,Lifetime=NumberRange.new(6,10),Speed=NumberRange.new(.5,2),
		EmissionDirection=Enum.NormalId.Bottom,SpreadAngle=Vector2.new(30,30),Acceleration=V(2.2,-1.2,.6),Drag=.6,
		Color=Pal.ramp(Pal.Leaf,Pal.LeafDark),LightEmission=.05,LightInfluence=.9,Size=NS({NK(0,.22),NK(1,.2)}),
		Transparency=NS({NK(0,1),NK(.1,.1),NK(.9,.2),NK(1,1)}),RotSpeed=NumberRange.new(-80,80),Rotation=NumberRange.new(0,360),LockedToPart=false})
	emitter(anchor,"Wisps",{Texture=Pal.Texture.Sparkle,Rate=rate*.5,Lifetime=NumberRange.new(5,9),Speed=NumberRange.new(.2,1),
		EmissionDirection=Enum.NormalId.Bottom,SpreadAngle=Vector2.new(60,60),Acceleration=V(0,.35,0),Drag=.8,
		Color=Pal.ramp(Pal.VioletBright,Pal.Violet),LightEmission=.8,LightInfluence=0,Size=NS({NK(0,.0),NK(.5,.35),NK(1,0)}),
		Transparency=NS({NK(0,1),NK(.3,.35),NK(1,1)}),LockedToPart=false})
	local qscale=({.5,1,1.4})[level+1]
	local atmo=fx("Atmosphere","OF_Atmo",{Density=.0006,Haze=1.1,Color=Color3.fromRGB(190,180,205),Decay=Color3.fromRGB(120,110,140)})
	local rain=emitter(anchor,"Rain",{Texture=Pal.Texture.Sparkle,Rate=0,Lifetime=NumberRange.new(.4,.7),Speed=NumberRange.new(70,90),
		EmissionDirection=Enum.NormalId.Bottom,SpreadAngle=Vector2.new(8,8),Acceleration=V(6,-120,2),Drag=.2,
		Color=ColorSequence.new(Color3.fromRGB(180,195,225)),LightEmission=.1,LightInfluence=.8,Size=NS({NK(0,.1),NK(1,.08)}),
		Transparency=NS({NK(0,.55),NK(1,.8)}),LockedToPart=false,Enabled=false})
	local fireflies=emitter(anchor,"Fireflies",{Texture=Pal.Texture.Sparkle,Rate=0,Lifetime=NumberRange.new(3,5),Speed=NumberRange.new(.2,.8),
		EmissionDirection=Enum.NormalId.Bottom,SpreadAngle=Vector2.new(180,180),Acceleration=V(0,.15,0),Drag=1.2,
		Color=Pal.ramp(Color3.fromRGB(200,255,150),Color3.fromRGB(120,200,90)),LightEmission=.9,LightInfluence=0,
		Size=NS({NK(0,0),NK(.5,.18),NK(1,0)}),Transparency=NS({NK(0,1),NK(.3,.2),NK(1,1)}),LockedToPart=false,Enabled=false})
	local weatherFrame=0
	local function reg(p) if p:IsA("BasePart") then
		-- pivot at the visual base: vertical extent differs for rotated cylinders (long axis X) vs balls
		local vertical=if p.Shape==Enum.PartType.Cylinder then p.Size.X else p.Size.Y
		sway[p]={origin=p.CFrame,base=p.Position-Vector3.yAxis*(vertical*.5),phase=(p.Position.X*.13+p.Position.Z*.07)%6.28,amp=if p.Shape==Enum.PartType.Ball then .02 else .035}
	end end
	for _,p in Tags:GetTagged("OF_Sway") do reg(p) end
	local c1=Tags:GetInstanceAddedSignal("OF_Sway"):Connect(reg)
	local c2=Tags:GetInstanceRemovedSignal("OF_Sway"):Connect(function(p) sway[p]=nil end)
	local function regF(p) float[p]=p:GetAttribute("a") and {cx=p:GetAttribute("cx"),cy=p:GetAttribute("cy"),cz=p:GetAttribute("cz"),r=p:GetAttribute("r"),a=p:GetAttribute("a"),k=p:GetAttribute("k"),spin=p.CFrame.Rotation} end
	for _,p in Tags:GetTagged("OF_Float") do regF(p) end
	local c3=Tags:GetInstanceAddedSignal("OF_Float"):Connect(regF)
	local c4=Tags:GetInstanceRemovedSignal("OF_Float"):Connect(function(p) float[p]=nil end)
	local frame,list=0,{}
	local c5=RS.RenderStepped:Connect(function(dt)
		local cam=workspace.CurrentCamera
		if not cam then return end
		local cp=cam.CFrame.Position
		anchor.CFrame=CF(cp+V(0,28,0)+cam.CFrame.LookVector*V(30,0,30))
		frame+=1
		local t=os.clock()
		for p,f in float do
			if p.Parent then
				local a=f.a+t*.18*f.k
				p.CFrame=CF(f.cx+math.cos(a)*f.r,f.cy+math.sin(t*.7+f.a*3)*1.1,f.cz+math.sin(a)*f.r)*f.spin*CFrame.Angles(0,t*.4*f.k,0)
			end
		end
		if frame%2==0 then
			table.clear(list)
			for p,s in sway do
				if p.Parent and (s.origin.Position-cp).Magnitude<SWAY_RANGE then
					list[#list+1]=p
					if #list>=SWAY_MAX then break end
				end
			end
			local gust=.6+.4*math.sin(t*.37)
			for _,p in list do
				local s=sway[p]
				local ang=math.sin(t*1.1+s.phase)*s.amp*gust
				local rot=CFrame.Angles(ang,0,ang*.6)
				p.CFrame=CF(s.base)*rot*CF(-s.base)*s.origin
			end
		end
		weatherFrame+=1
		if weatherFrame%15==0 then
			local weather=math.clamp((math.sin(t/47)+math.sin(t/19.3)*.5)*.5+.3,0,1)
			local raining=weather>.72
			rain.Enabled=raining and level>=1
			rain.Rate=if raining then 70*qscale else 0
			local reg=Layout.region(cp.X,cp.Z)
			local clock=Lighting.ClockTime
			local night=clock<6 or clock>19
			local ff=(reg=="Forest" or reg=="SakuraValley") and night
			fireflies.Enabled=ff and level>=1
			fireflies.Rate=if ff then 5*qscale else 0
			local density=.0006
			local haze=1.1
			if reg=="RockyPass" then density=.0011 haze=2.2 elseif reg=="RiverFalls" then haze=1.8 elseif reg=="SakuraValley" then haze=1.4 end
			if raining then density+=.0006 haze+=1.2 end
			atmo.Density+=(density-atmo.Density)*.25
			atmo.Haze+=(haze-atmo.Haze)*.25
		end
	end)
	conn={c1,c2,c3,c4,c5}
end
function A.stop()
	if not conn then return end
	for _,c in conn do c:Disconnect() end
	conn=nil
	for p,s in sway do if p.Parent then p.CFrame=s.origin end end
	table.clear(sway) table.clear(float)
	if folder then folder:Destroy() folder=nil end
	for _,n in {"OF_Grade","OF_Bloom","OF_DoF","OF_Rays","OF_Atmo"} do local o=Lighting:FindFirstChild(n) if o then o:Destroy() end end
end
return A
