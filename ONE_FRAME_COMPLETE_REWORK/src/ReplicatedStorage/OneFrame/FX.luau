-- Client pool. One scheduler for every actor. No delayed tasks per effect.
local E=require(script.Parent.Equipment)
local C=require(script.Parent.Config)
local D=require(script.Parent.Dynamics)
local FX={}
FX.__index=FX
local V,CF,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local frost,gold,ivory=RGB(122,62,206),RGB(176,132,64),RGB(218,210,236) -- dark palette: abyssal violet / tarnished gold / bone-silver
local rand=Random.new()
local function rnd() return rand:NextNumber() end
local function basis(n)
	return CFrame.fromRotationBetweenVectors(Vector3.yAxis,n)
end
local function new(kind,folder)
	local p=E.part(kind,V(.08,.08,.08),ivory,folder)
	p.Transparency=1
	local o={p=p,kind=kind}
	if kind=="dust" then
		local e=Instance.new("ParticleEmitter")
		e.Texture="rbxasset://textures/particles/smoke_main.dds"
		e.Rate=0 e.Enabled=false e.Drag=5
		e.Lifetime=NumberRange.new(.22,.42)
		e.Rotation=NumberRange.new(0,359) e.RotSpeed=NumberRange.new(-60,60)
		e.SpreadAngle=Vector2.new(52,52)
		e.Transparency=NumberSequence.new(.55,1)
		e.Parent=p o.emitter=e
	elseif kind=="beam" or kind=="ring" then
		local n=kind=="ring" and 4 or 1
		o.nodes={}
		o.lines={}
		for i=1,math.max(2,n) do
			o.nodes[i]=Instance.new("Attachment",p)
		end
		for i=1,n do
			local b=Instance.new("Beam")
			b.Attachment0=o.nodes[i] b.Attachment1=o.nodes[i%#o.nodes+1]
			b.Enabled=false b.FaceCamera=true b.Segments=kind=="ring" and 9 or 4
			b.LightEmission=.68 b.Parent=p
			o.lines[i]=b
		end
	elseif kind=="flash" then
		o.light=Instance.new("PointLight",p)
		o.light.Range=7 o.light.Enabled=false
		o.hi=Instance.new("Highlight",p)
		o.hi.DepthMode=Enum.HighlightDepthMode.Occluded
		o.hi.Enabled=false
		p.Shape=Enum.PartType.Ball
	elseif kind=="scar" then
		p.Material=Enum.Material.Slate
	elseif kind=="ghost" then
		local mesh=Instance.new("BlockMesh",p) mesh.Scale=V(.97,.98,.97)
	end
	return o
end
function FX.new(folder,settings)
	local self=setmetatable({folder=folder,c=settings,live={},pool={},tokens=C.ParticleRate,quality=1,frame=.016,used=0,total=0,peak=0,dropped=0},FX)
	for k,count in {beam=12,dust=5,ring=3,flash=3,spark=25,ghost=12,debris=6,scar=6} do
		self.pool[k]={}
		for i=1,count do table.insert(self.pool[k],new(k,folder)) self.total+=1 end
	end
	return self
end
function FX:allow(pos)
	local cam=workspace.CurrentCamera
	return self.c.Effects and cam and (cam.CFrame.Position-pos).Magnitude<C.FXRange and self.c.Quality>0
end
function FX:take(kind,pos,life,color)
	if not self:allow(pos) or #self.live>=math.max(16,C.MaxEffects*self.quality) then self.dropped+=1 return end
	local bin=self.pool[kind]
	local o=table.remove(bin)
	if not o and self.total<C.MaxEffects then o=new(kind,self.folder) self.total+=1 end
	if not o then self.dropped+=1 return end
	o.life=life o.age=0 o.at=pos o.p.Color=color o.p.CFrame=CF(pos)
	if kind~="beam" and kind~="ring" and kind~="dust" and kind~="scar" then o.p.Material=Enum.Material.Neon end
	o.p.Transparency=1 o.v=Vector3.zero
	table.insert(self.live,o)
	self.peak=math.max(self.peak,#self.live)
	return o
end
function FX:release(i,o)
	o.p.Transparency=1
	if o.lines then for _,b in o.lines do b.Enabled=false end end
	if o.emitter then o.emitter:Clear() end
	if o.light then o.light.Enabled=false o.hi.Enabled=false o.hi.Adornee=nil end
	table.insert(self.pool[o.kind],o)
	local n=#self.live
	self.live[i]=self.live[n] self.live[n]=nil
end
function FX:line(a,b,color,width,life,curve)
	if (a-b).Magnitude<.012 then return end
	local o=self:take("beam",a,life,color)
	if not o then return end
	local dir=(b-a).Unit
	local tangent=curve or Vector3.zero
	for i,point in {a,b} do
		o.nodes[i].WorldCFrame=CF(point)*CFrame.fromRotationBetweenVectors(Vector3.xAxis,D.unit(dir+tangent*(i==1 and 1 or -1),dir))
	end
	local beam=o.lines[1]
	beam.Color=ColorSequence.new(color)
	beam.Width0=width beam.Width1=width*.23
	beam.CurveSize0=(a-b).Magnitude*.33 beam.CurveSize1=beam.CurveSize0
	beam.Transparency=NumberSequence.new(.12) beam.Enabled=true
end
function FX:ribbon(b0,t0,b1,t1,heavy,width,speed)
	local color=heavy and gold or frost
	local normal=D.unit((t0-b0)+(t1-b1),Vector3.yAxis)
	self:line(t0,t1,heavy and ivory or frost,(heavy and .14 or .068)*width*speed,self.c.Lifetime*.81,normal*.25)
	if heavy then self:line(b0:Lerp(t0,.69),b1:Lerp(t1,.69),color,.071*width,self.c.Lifetime*.68,normal*.18) end
end
function FX:ring(at,n,radius,color,life)
	local o=self:take("ring",at,life,color)
	if not o then return end
	o.p.CFrame=CF(at)*basis(n)
	o.radius=radius
	for _,beam in o.lines do
		beam.Color=ColorSequence.new(color)
		beam.Enabled=true
	end
end
function FX:scar(at,n,radius,color)
	local o=self:take("scar",at,6,color)
	if not o then return end
	o.p.CFrame=CF(at+n*.04)*basis(n)
	o.p.Size=V(radius*2,.08,radius*2)
	o.p.Color=color
	o.p.Transparency=.4
	o.radius=radius
end
function FX:foot(hit,velocity,power)
	if not hit or power<.11 or self.tokens<1 then return end
	local count=math.min(math.floor(self.tokens),math.floor((2+6*power)*self.c.Particles*self.quality+.5))
	if count<1 then return end
	local color=if hit.Instance==workspace.Terrain then workspace.Terrain:GetMaterialColor(hit.Material) else hit.Instance.Color
	local o=self:take("dust",hit.Position,.47,color)
	if not o then return end
	o.p.CFrame=CF(hit.Position)*basis(D.unit(hit.Normal-velocity*.041,hit.Normal))
	local e=o.emitter
	e.Speed=NumberRange.new(2,5+6*power)
	e.Size=NumberSequence.new(.27,1+power*.76)
	e.Color=ColorSequence.new(color:Lerp(ivory,.37))
	e:Emit(count) self.tokens-=count self.used+=count
end
function FX:land(hit,power,velocity)
	self:foot(hit,velocity,power*1.8)
	if power<.41 or not hit then return end
	self:ring(hit.Position+hit.Normal*.09,hit.Normal,2+power*2.35,ivory,.29)
	if self.c.EffectsReduced then return end
	for j=1,math.floor(7*power*self.quality*self.c.Particles) do
		local n=A(0,rnd()*6.28,0).LookVector
		local o=self:take("debris",hit.Position+n*.48,.22+rnd()*.19,hit.Instance==workspace.Terrain and workspace.Terrain:GetMaterialColor(hit.Material) or hit.Instance.Color)
		if not o then break end
		o.p.Material=hit.Material
		o.v=n*(4+rnd()*6)+hit.Normal*(5+rnd()*5)
		o.p.Size=V(.09,.11,.18)*(.6+rnd()*1.4)
	end
end
function FX:contact(at,n,perfect,model)
	local color=if perfect then RGB(146,246,255) else gold
	if not self:allow(at) then return end
	local o=self:take("flash",at,.115,color)
	if o then
		o.p.Size=Vector3.one*(perfect and .46 or .33)
		o.light.Color=color o.light.Brightness=2.4 o.light.Enabled=not self.c.FlashReduced
		if model then
			o.hi.Adornee=model o.hi.FillColor=color o.hi.OutlineColor=ivory
			o.hi.Enabled=not self.c.FlashReduced
		end
	end
	self:ring(at,n,perfect and 2.14 or 1.42,color,perfect and .213 or .157)
	if perfect then
		self:line(at-Vector3.yAxis*1.67,at+Vector3.yAxis*1.67,ivory,.095,.123)
		self:line(at-Vector3.xAxis*2.38,at+Vector3.xAxis*2.38,color,.083,.106)
	end
	local count=math.floor((perfect and 19 or 12)*self.c.Particles*self.quality)
	if perfect and not self.c.EffectsReduced and not self.c.FlashReduced then
		-- Six quick needles give a timed deflect a different silhouette from a clash.
		for j=1,6 do
			local ray=basis(n)*A(0,math.pi*j/3+.17,0).LookVector
			self:line(at+ray*.28,at+ray*(j%2==0 and 1.66 or 1.08),ivory,.047,.105)
		end
	end
	for i=1,count do
		local theta=i*2.4+rnd()*.27
		local v=basis(n)*V(math.cos(theta),rnd()-.48,math.sin(theta))
		local s=self:take("spark",at,.12+rnd()*.22,if i%3==0 then ivory else color)
		if not s then break end
		s.v=(v+n*.24)*(7+19*rnd())
		s.size=.24+rnd()*.68
	end
end
function FX:ghost(a)
	if self.c.EffectsReduced or not self.c.Afterimages then return end
	for _,j in a.rig.j do
		local part=j.Part1
		local o=self:take("ghost",part.Position,.21,RGB(24,10,38))
		if not o then break end
		o.p.CFrame=part.CFrame o.p.Size=part.Size o.p.Material=Enum.Material.Glass
		o.p.Transparency=.58
	end
end
function FX:motion(a,now)
	local root=a.rig.root
	local speed=a.vel.Magnitude
	local dash=a.dash>.35
	if dash and now>(a.ghostAt or 0) then self:ghost(a) a.ghostAt=now+.078 end
	if not a.v and speed>23 and now>(a.windAt or 0) then
		a.windAt=now+(dash and .024 or .081)/self.quality
		local p=root.Position+root.CFrame.RightVector*(rnd()<.5 and -1.33 or 1.33)+Vector3.yAxis*(rnd()*3-1.6)
		self:line(p,p-a.vel*.117,frost,dash and .083 or .032,.128,Vector3.yAxis*.12)
		if dash and a.floor then self:foot(a.hitGround,a.vel,.51) end
	end
	if not a.v and a.state.phase=="Load" and a.state.move and a.state.move.heavy and now>(a.chargeAt or 0) and a.equip.t then
		a.chargeAt=now+.03/self.quality
		local p=a.equip.t
		local v=rand:NextUnitVector()
		self:line(p+v*2.2,p+v*.1,gold,.053,.11,Vector3.yAxis*.44)
	end
end
function FX:update(dt)
	self.frame+=(math.min(.09,dt)-self.frame)*D.alpha(2,dt)
	local q=math.clamp(.021/math.max(.01,self.frame),.36,1)
	self.quality=math.clamp(q*self.c.Quality*(self.c.EffectsReduced and .46 or 1),.2,1)
	self.tokens=math.min(C.ParticleRate,self.tokens+dt*C.ParticleRate*self.quality)
	for i=#self.live,1,-1 do
		local o=self.live[i]
		o.age+=dt
		local x=math.min(o.age/o.life,1)
		if x>=1 then self:release(i,o) continue end
		local p=o.p
		local kind=o.kind
		if kind=="ring" then
			local r=o.radius*(1-(1-x)^3)
			for j,b in o.lines do
				local a=(j-1)*math.pi*.5
				o.nodes[j].CFrame=A(0,a,0)*CF(0,0,r)
				b.CurveSize0=r*.552285 b.CurveSize1=b.CurveSize0
				b.Width0=.095*(1-x) b.Width1=b.Width0
				b.Transparency=NumberSequence.new(x^.72)
			end
		elseif kind=="beam" then o.lines[1].Transparency=NumberSequence.new(x)
		elseif kind=="spark" or kind=="debris" then
			local g=kind=="debris" and 43 or 26
			local y=o.at+o.v*o.age-Vector3.yAxis*(.5*g*o.age^2)
			if kind=="spark" then
				p.CFrame=CFrame.lookAlong(y,o.v-Vector3.yAxis*(g*o.age))
				p.Size=V(.045,.045,o.size*(1-x))
			else p.CFrame=CF(y)*A(6*x,x,3*x) end
			p.Transparency=x*x
		elseif kind=="flash" then
			p.Transparency=if self.c.FlashReduced then .8 else x
			o.light.Brightness=2.4*(1-x)
			o.hi.FillTransparency=.56+.44*x o.hi.OutlineTransparency=x
		elseif kind=="ghost" then p.Transparency=.58+x*.42
		elseif kind=="scar" then
			p.Transparency=.4+x*.6
			local r=o.radius*(1+x*.12)
			p.Size=V(r*2,.08,r*2)
		end
	end
end
return FX