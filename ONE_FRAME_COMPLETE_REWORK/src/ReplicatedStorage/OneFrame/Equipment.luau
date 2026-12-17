local Config=require(script.Parent.Config)
local D=require(script.Parent.Dynamics)
local E={}
E.__index=E
local CF,A,V=CFrame.new,CFrame.Angles,Vector3.new
local rad=math.rad
function E.part(name,size,color,parent)
	local p=Instance.new("Part")
	p.Name=name p.Size=size p.Color=color
	p.Material=Enum.Material.SmoothPlastic
	p.CanCollide=false p.CanQuery=false p.CanTouch=false p.CastShadow=false
	p.Anchored=true p.Massless=true p.Parent=parent
	return p
end
function E.template(name)
	local folder=script.Parent:FindFirstChild("Assets")
	local src=folder and folder:FindFirstChild(name)
	if src and (src:IsA("Model") or src:IsA("BasePart")) then
		local model=src:Clone()
		local function prepare(p)
			if p:IsA("BasePart") then
				p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.Massless=true
			end
		end
		prepare(model)
		for _,d in model:GetDescendants() do
			if d:IsA("LuaSourceContainer") then d:Destroy() else prepare(d) end
		end
		return model
	end
end
local function attach(part,name)
	local att=Instance.new("Attachment") att.Name=name att.Parent=part return att
end
local function proxy(w)
	local m=Instance.new("Model")
	m.Name="DEV_Blade"
	local blade=E.part("Blade",V(.077,.19,w.Length),Color3.fromRGB(191,218,225),m)
	blade.CFrame=CF(0,0,-w.Base-w.Length*.5)
	blade.Material=Enum.Material.Metal
	local guard=E.part("Stop",V(.38,.63,.105),Color3.fromRGB(217,153,74),m)
	guard.CFrame=CF(0,0,-w.Base)
	local grip=E.part("Grip",V(.17,.17,.98),Color3.fromRGB(23,29,40),m)
	grip.CFrame=CF(0,0,.09)
	m.PrimaryPart=grip
	grip.PivotOffset=CF(0,0,-.09)
	return m
end
function E.new(a,w)
	local self=setmetatable({actor=a,w=w,samples={},trails={},points={}},E)
	local m=E.template(w.Name)
	if not m and Config.StudioGear and game:GetService("RunService"):IsStudio() then m=proxy(w) end
	if not m then return self end
	m.Parent=a.folder
	self.model=m
	local mount=m:IsA("BasePart") and m or m:FindFirstChildWhichIsA("BasePart",true)
	assert(mount,"Weapon template requires a BasePart")
	self.mount=mount
	self.base=m:FindFirstChild(w.BaseName,true)
	self.tip=m:FindFirstChild(w.TipName,true)
	for i=1,2 do
		local t=Instance.new("Trail")
		t.Name=i==1 and "Silk" or "Edge"
		t.Attachment0=attach(mount,"RibbonA"..i)
		t.Attachment1=attach(mount,"RibbonB"..i)
		t.Enabled=false t.FaceCamera=false t.MinLength=.035
		t.LightEmission=i==1 and .25 or .72
		t.Color=ColorSequence.new(Color3.fromRGB(122,62,206),Color3.fromRGB(12,7,18))
		t.WidthScale=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.54,.81),NumberSequenceKeypoint.new(1,0)})
		t.Transparency=NumberSequence.new(i==1 and .39 or .045,1)
		t.Parent=mount
		self.trails[i]=t
	end
	return self
end
-- One canonical pivot calculation is shared by the model, hand placement and
-- trail sampling so an imported weapon cannot drift away from its two grips.
function E.pose(gripCF,torsoCF,w,stow)
	local held=gripCF*w.Grip
	local cf=held:Lerp(torsoCF*w.Sheath,math.clamp(stow or 0,0,1))
	return cf*w.Orientation
end
-- Motor6D C0 updates settle on the following physics evaluation. Anchor the
-- visible prop to the rendered R6 palm so the mesh never outruns its hand while
-- the deterministic simulation continues to own the combat trajectory.
function E.visualGrip(r,orientation)
	local arm=r.j.R.Part1
	if not arm then return r.gripCF end
	local palm=arm.CFrame:PointToWorldSpace(Vector3.new(0,-arm.Size.Y*.5,0))
	return CFrame.new(palm)*orientation.Rotation
end
function E.offhand(pose,w)
	return pose*(w.OffhandGrip or CFrame.identity)
end
function E:attach(cf)
	local model,mount=self.model,self.mount
	if not model or not mount or self.socket then return end
	model:PivotTo(cf)
	self.mountFromPivot=model:GetPivot():ToObjectSpace(mount.CFrame)
	self.welds={}
	for _,part in model:GetDescendants() do
		if not part:IsA("BasePart") then continue end
		part.Anchored=false
		part.CanCollide=false part.CanTouch=false part.CanQuery=false
		part.Massless=true
		if part==mount or #part:GetJoints()>0 then continue end
		local weld=Instance.new("Weld")
		weld.Name="OF_WeaponPart"
		weld.Part0=mount weld.Part1=part
		weld.C0=mount.CFrame:ToObjectSpace(part.CFrame)
		weld.C1=CFrame.identity
		weld.Parent=mount
		table.insert(self.welds,weld)
	end
	local arm=self.actor.rig.j.R.Part1
	if not arm then return end
	local socket=Instance.new("Motor6D")
	socket.Name="OF_WeaponSocket"
	socket.Part0=arm socket.Part1=mount
	socket.C1=CFrame.identity socket.Transform=CFrame.identity
	socket.C0=arm.CFrame:ToObjectSpace(cf*self.mountFromPivot)
	socket.Parent=arm
	self.socket=socket
end
function E:driveSocket(cf)
	local socket=self.socket
	local arm=self.actor.rig.j.R.Part1
	if not socket or not arm or not self.mountFromPivot then return end
	if socket.Part0~=arm then socket.Part0=arm end
	socket.C0=arm.CFrame:ToObjectSpace(cf*self.mountFromPivot)
end
function E:clear()
	for _,t in self.trails do t.Enabled=false t:Clear() end
	table.clear(self.samples)
	self.last=nil self.prev=nil
end
function E:update(dt,allow)
	local a,w=self.actor,self.w
	local r,x,c=a.rig,a.state,a.settings
	local p=x.pose
	if not p or not self.model then return end
	local cf=E.pose(E.visualGrip(r,r.gripCF),r.torsoCF,w,x.stow)
	self.cf=cf
	if not self.socket then self:attach(cf) end
	self:driveSocket(cf)
	local base=self.base and self.base.WorldPosition or cf.Position+cf.LookVector*w.Base
	local tip=self.tip and self.tip.WorldPosition or base+cf.LookVector*w.Length
	local delta=self.last and (tip-self.last).Magnitude or 0
	local speed=delta/math.max(dt,.001)
	if delta>math.max(9,dt*180) then self:clear() end
	self.last=tip
	self.b,self.t=base,tip
	local attack=x.move
	local active=allow and a.sim and a.sim.omega.Magnitude>4.5 and not attack and speed>4
	local heavy=attack and attack.heavy
	local q=math.clamp(c.Width*(heavy and 1.32 or 1),.1,1.35)
	local endPos=base:Lerp(tip,w.TrailEnd)
	for i,t in self.trails do
		local length=if i==1 then (w.TrailEnd-w.TrailStart)*q else .054*q
		t.Attachment0.WorldPosition=base:Lerp(tip,w.TrailEnd-length)
		t.Attachment1.WorldPosition=endPos
		t.Lifetime=math.max(.035,c.Lifetime*(heavy and 1.4 or 1)*(i==1 and 1 or .74))
		t.Enabled=active and (i==2 or not c.EffectsReduced) or false
		if self.wasHeavy~=heavy then
			t.Color=if heavy then ColorSequence.new(Color3.fromRGB(218,210,236),Color3.fromRGB(98,10,24)) else ColorSequence.new(Color3.fromRGB(122,62,206),Color3.fromRGB(24,10,38))
		end
	end
	self.wasHeavy=heavy
	-- Short tapered strips join consecutive actual samples, including at low FPS.
	if active and self.prev and self.prev.seq==x.sequence and not c.EffectsReduced then
		a.fx:ribbon(self.prev.b,self.prev.t,base,tip,heavy,q,math.clamp(speed/85,.25,1))
	end
	self.prev=if active or x.phase=="Load" then {b=base,t=tip,seq=x.sequence} else nil
	if c.Blade and a.localPlayer then
		table.insert(self.samples,1,tip)
		if #self.samples>23 then table.remove(self.samples) end
	end
end
function E:destroy()
	if self.socket then self.socket:Destroy() self.socket=nil end
	for _,weld in self.welds or {} do weld:Destroy() end
	table.clear(self.welds or {})
	if self.model then self.model:Destroy() end
end
return E

