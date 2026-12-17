-- ONE FRAME | Running wind. The character appears to gather and shear the air around the body.
--
-- Model (all driven by REAL velocity/acceleration from the locomotion actor):
--   speed ratio  s   0..1  smoothed toward |v|/SprintSpeed (spring: rises quickly, falls slowly)
--   gather       g   0..1  rises with positive acceleration, decays at steady speed ("wind gathering")
--   helix        3 airflow ribbons orbit the velocity axis; because Trails persist, they leave
--                directional, fluid spiral streams behind instead of a static glowing shell.
--   legs         violet wisps from each foot (Trail) + sparkle emitter
--   ground       dust + sakura-leaf emitter at the ground contact point, rate ~ speed
-- On stop, s decays (rate 2.6/s) -> trails stop spawning -> existing ribbon fades by Lifetime.
local Pal=require(script.Parent.Palette)
local Wind={}
Wind.__index=Wind
local NS,NK=Pal.NS,Pal.NK
local V=Vector3.new
local HELIX=3

local function att(parent,name) local a=Instance.new("Attachment") a.Name="OF_"..name a.Parent=parent return a end
local function ribbon(parent,name,color0,color1,t0,emission)
	local a0,a1=att(parent,name.."0"),att(parent,name.."1")
	local t=Instance.new("Trail")
	t.Name="OF_"..name t.Attachment0=a0 t.Attachment1=a1 t.Enabled=false t.FaceCamera=true
	t.MinLength=.05 t.MaxLength=30 t.LightEmission=emission t.LightInfluence=.2
	t.Color=ColorSequence.new(color0,color1)
	t.Transparency=NS({NK(0,t0),NK(.5,math.min(1,t0+.2)),NK(1,1)})
	t.WidthScale=NS({NK(0,1),NK(.6,.6),NK(1,0)})
	t.Lifetime=.4
	t.Parent=parent
	return {t=t,a0=a0,a1=a1}
end

function Wind.new(a)
	local r=a.rig
	local model=r.model
	local root=r.root
	local self=setmetatable({a=a,root=root,s=0,g=0,spin=math.random()*6.28,leaves=0,wasMoving=false},Wind)
	self.helix={}
	for i=1,HELIX do
		self.helix[i]=ribbon(root,"WindHelix"..i,Pal.VioletBright,Pal.Ink,.48,.32)
		self.helix[i].t.Lifetime=.5
	end
	self.shoulder={ribbon(root,"WindShoulderL",Pal.BlueBright,Pal.Black,.55,.22),ribbon(root,"WindShoulderR",Pal.BlueBright,Pal.Black,.55,.22)}
	self.legs={}
	for _,name in {"Left Leg","Right Leg"} do
		local leg=model:FindFirstChild(name)
		if leg then
			local rb=ribbon(leg,"LegWisp",Pal.Violet,Pal.Black,.38,.45)
			rb.t.Lifetime=.3
			rb.a0.Position=V(0,-leg.Size.Y*.5+.1,0) rb.a1.Position=V(0,leg.Size.Y*.1,0)
			local e=Instance.new("ParticleEmitter")
			e.Name="OF_LegMotes" e.Texture=Pal.Texture.Sparkle e.Rate=0 e.Enabled=false e.LockedToPart=false
			e.Color=Pal.ramp(Pal.Pale,Pal.VioletBright,Pal.Void) e.LightEmission=.9
			e.Lifetime=NumberRange.new(.3,.6) e.Speed=NumberRange.new(.3,2) e.SpreadAngle=Vector2.new(180,180)
			e.Size=NS({NK(0,.22),NK(1,0)}) e.Transparency=NS({NK(0,.1),NK(1,1)}) e.Drag=2 e.Acceleration=V(0,1.5,0)
			e.Parent=leg
			table.insert(self.legs,{part=leg,r=rb,e=e})
		end
	end
	-- Ground contact emitters live on a dedicated anchored part so they never inherit body motion.
	local gp=Instance.new("Part")
	gp.Name="OF_WindGround" gp.Anchored=true gp.CanCollide=false gp.CanQuery=false gp.CanTouch=false
	gp.Transparency=1 gp.Size=V(1.4,.2,1.4) gp.Parent=a.folder
	self.ground=gp
	local dust=Instance.new("ParticleEmitter")
	dust.Name="Dust" dust.Texture=Pal.Texture.Smoke dust.Rate=0 dust.Enabled=false dust.LockedToPart=false
	dust.Color=ColorSequence.new(Color3.fromRGB(120,104,126)) dust.LightEmission=0 dust.LightInfluence=.7
	dust.Lifetime=NumberRange.new(.35,.7) dust.Speed=NumberRange.new(1,4) dust.SpreadAngle=Vector2.new(35,35)
	dust.Size=NS({NK(0,.5),NK(1,1.6)}) dust.Transparency=NS({NK(0,.7),NK(1,1)}) dust.Drag=3 dust.Acceleration=V(0,.8,0)
	dust.EmissionDirection=Enum.NormalId.Top dust.Parent=gp
	local leaf=Instance.new("ParticleEmitter")
	leaf.Name="Leaves" leaf.Texture=Pal.Texture.Sparkle leaf.Rate=0 leaf.Enabled=false leaf.LockedToPart=false
	leaf.Color=Pal.ramp(Pal.Leaf,Pal.LeafDark) leaf.LightEmission=.1 leaf.LightInfluence=1
	leaf.Lifetime=NumberRange.new(.7,1.4) leaf.Speed=NumberRange.new(3,8) leaf.SpreadAngle=Vector2.new(50,50)
	leaf.Size=NS({NK(0,.22),NK(1,.12)}) leaf.Transparency=NS({NK(0,0),NK(.8,.1),NK(1,1)}) leaf.Drag=1.2
	leaf.Acceleration=V(0,-5,0) leaf.RotSpeed=NumberRange.new(-260,260) leaf.Rotation=NumberRange.new(0,360)
	leaf.EmissionDirection=Enum.NormalId.Top leaf.Parent=gp
	self.dust,self.leaf=dust,leaf
	return self
end

local function setAll(self,on)
	for _,h in self.helix do h.t.Enabled=on end
	for _,h in self.shoulder do h.t.Enabled=on end
end

-- lod: 0 full, 1 reduced, 2 minimal. quality 0..1 (FX.quality * settings.Quality)
function Wind:update(dt,lod,quality,flight)
	flight=flight or 0
	local a=self.a
	local vel=a.vel or Vector3.zero
	local planar=V(vel.X,0,vel.Z)
	local speed=planar.Magnitude
	local target=math.clamp((speed-4)/(25-4),0,1)
	if not a.floor then target*=.6 end
	target=math.max(target,flight*.9)
	-- fast rise, slow fall: wind builds quickly, bleeds off naturally
	local rate=if target>self.s then 7 else 2.6
	self.s+=(target-self.s)*(1-math.exp(-rate*dt))
	local acc=a.acc or Vector3.zero
	local along=if speed>.5 then acc:Dot(planar/speed) else 0
	local gTarget=math.clamp(along/40,0,1)
	self.g+=(gTarget-self.g)*(1-math.exp(-(if gTarget>self.g then 10 else 3)*dt))
	local s,g=self.s,self.g
	local on=s>.06 and lod<3 and quality>.2
	if not on then
		if self.wasMoving then
			setAll(self,false)
			for _,l in self.legs do l.r.t.Enabled=false l.e.Enabled=false end
			self.dust.Enabled=false self.leaf.Enabled=false
			self.wasMoving=false
		end
		return
	end
	self.wasMoving=true
	local root=self.root
	local dir=if speed>.5 then planar/speed else root.CFrame.LookVector
	local up=Vector3.yAxis
	local right=dir:Cross(up)
	if right.Magnitude<.01 then right=Vector3.xAxis end
	right=right.Unit
	local upv=right:Cross(dir).Unit
	-- Radius: gathers tight on acceleration, relaxes outward at steady sprint.
	local radius=1.25+.9*s-.55*g-.4*flight
	self.spin+=dt*(3+7*s)
	local center=root.Position+up*.2
	local count=if lod==0 then HELIX elseif lod==1 then 2 else 1
	for i=1,HELIX do
		local h=self.helix[i]
		local show=i<=count and s>(.22+.12*(i-1)) and quality>(.25+.1*i)
		h.t.Enabled=show
		if show then
			local th=self.spin+(i-1)*(6.2832/HELIX)
			local dirOff=right*math.cos(th)+upv*math.sin(th)
			local p0=center+dirOff*radius-dir*.3*s
			local p1=center+dirOff*(radius+.35+.25*s)-dir*.3*s
			h.a0.WorldPosition=p0 h.a1.WorldPosition=p1
			h.t.Lifetime=.28+.34*s+.25*flight
			h.t.WidthScale=NS({NK(0,.6+.8*s),NK(1,0)})
		end
	end
	-- Shoulder streaks: long, straight airflow behind the character at speed.
	for k,sh in self.shoulder do
		local show=s>.45 and lod<2 and quality>.4
		sh.t.Enabled=show
		if show then
			local side=if k==1 then -1 else 1
			local base=root.Position+right*side*1.35+up*(.9+.3*g)
			sh.a0.WorldPosition=base sh.a1.WorldPosition=base+up*(.35+.35*s)
			sh.t.Lifetime=.25+.35*s
		end
	end
	for _,l in self.legs do
		local show=s>.3 and lod<2 and quality>.45
		l.r.t.Enabled=show
		l.e.Enabled=show
		l.e.Rate=(8+30*s)*quality
	end
	-- Ground: dust + leaves follow contact point.
	local hit=a.hitGround
	if a.floor and hit and s>.18 and lod<2 then
		self.ground.CFrame=CFrame.new(hit.Position+hit.Normal*.1)*CFrame.fromRotationBetweenVectors(Vector3.yAxis,hit.Normal)
		local back=-dir
		self.dust.Rate=(10+34*s)*quality
		self.dust.Acceleration=back*(2+6*s)+V(0,.8,0)
		self.dust.Enabled=true
		self.leaf.Rate=(3+16*s)*quality
		self.leaf.Acceleration=back*(4+10*s)+V(0,-4,0)
		self.leaf.Speed=NumberRange.new(2+3*s,6+6*s)
		self.leaf.Enabled=quality>.4
	else
		self.dust.Enabled=false self.leaf.Enabled=false
	end
end

function Wind:destroy()
	for _,h in self.helix do h.t:Destroy() h.a0:Destroy() h.a1:Destroy() end
	for _,h in self.shoulder do h.t:Destroy() h.a0:Destroy() h.a1:Destroy() end
	for _,l in self.legs do l.r.t:Destroy() l.r.a0:Destroy() l.r.a1:Destroy() l.e:Destroy() end
	if self.ground then self.ground:Destroy() end
end
return Wind
