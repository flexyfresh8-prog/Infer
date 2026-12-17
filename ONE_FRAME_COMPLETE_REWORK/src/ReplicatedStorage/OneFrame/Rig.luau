-- Six original R6 Motor6Ds. No substitute geometry, no secondary skeleton.
local D=require(script.Parent.Dynamics)
local T=require(script.Parent.Tuning)
local R={}
R.__index=R
local V,CF,A=Vector3.new,CFrame.new,CFrame.Angles
local Y=Vector3.yAxis
local keys={Body="Torso",Head="Head",RF="Right Leg",LF="Left Leg",R="Right Arm",L="Left Arm"}
local order={"Body","Head","RF","LF","R","L"}
function R.new(model)
	if not model or not model:IsA("Model") then return nil,"Character model missing" end
	local h=model:FindFirstChildOfClass("Humanoid")
	if not h then return nil,"Humanoid missing" end
	if h.RigType~=Enum.HumanoidRigType.R6 then return nil,"Expected R6; got "..h.RigType.Name end
	local root=model:FindFirstChild("HumanoidRootPart")
	if not root then return nil,"HumanoidRootPart missing" end
	local joints,bind={},{}
	for _,j in model:GetDescendants() do
		if not j:IsA("Motor6D") or not j.Part1 then continue end
		for k,name in keys do
			if j.Part1==model:FindFirstChild(name) and j.Part0 then joints[k]=j bind[k]=j.C0 end
		end
	end
	for k in keys do if not joints[k] then return nil,"Motor missing: "..keys[k] end end
	return setmetatable({model=model,h=h,root=root,j=joints,bind=bind,mask={},goals={},owners={},origins={},
		targets={},applied={},underlying={},scale=model.Torso.Size.Y*.5,high=root.Size.Y*.5+model["Right Leg"].Size.Y+h.HipHeight,
		peakRate=0,shown=true,soles={},clearance={},armRight={}},R)
end
-- Save Animator output for masks, then remove it for exactly one physics evaluation.
function R:readAnimator()
	if not self.shown then return end
	for k,j in self.j do
		if j.Parent then self.underlying[k]=j.Transform j.Transform=CFrame.identity end
	end
end
function R:releaseAnimator()
	for k,base in self.underlying do
		local j=self.j[k]
		if j.Parent then j.Transform=base end
	end
	table.clear(self.underlying)
end
function R:show(on)
	if not on and self.shown then
		self:releaseAnimator()
		for k,j in self.j do
			if j.Parent then j.C0=self.bind[k] end
		end
		table.clear(self.applied)
	end
	self.shown=on
end
function R:destroy() self:show(false) end
local function basis(right,up)
	local x=D.unit(right-up*up:Dot(right),D.unit(up:Cross(Vector3.zAxis),Vector3.xAxis))
	return CFrame.fromMatrix(Vector3.zero,x,up,x:Cross(up))
end
-- With no separate ankle the bottom face rolls from heel to toe. Lock its
-- ground projection, then lift by the oriented half extents to avoid clipping.
local function leg(self,k,side,body,sole)
	local p=self.j[k].Part1
	local hip=body.hips*V(.5*side*self.scale,0,-(body.legFwd and body.legFwd[k] or T.LegFwd)*self.scale)
	local n=sole.UpVector
	local axis=D.unit(hip-sole.Position,n)
	local planted=body.stance[k].stance
	if planted then axis=D.unit(axis:Lerp(n,.11),n) end
	local rotation=basis(sole.RightVector,axis)
	local clearance=if planted then (.5*p.Size.X*math.abs(n:Dot(rotation.RightVector))+
		.5*p.Size.Z*math.abs(n:Dot(rotation.LookVector))) else .08*self.scale
	local actual=sole.Position+n*clearance
	local top=actual+axis*p.Size.Y
	-- During flight the top of the leg stays attached. There is no knee to fold.
	if not planted then
		local off=D.limit(top-hip,.23*self.scale)
		top=hip+off
		actual=top-axis*p.Size.Y
		if body.floor then
			local extent=.5*p.Size.X*math.abs(n:Dot(rotation.RightVector))+.5*p.Size.Z*math.abs(n:Dot(rotation.LookVector))
			local gap=extent-(actual-sole.Position):Dot(n)
			actual+=n*math.clamp(gap,0,.24*self.scale)
		end
	end
	self.clearance[k]=clearance
	self.soles[k]=actual-n*clearance
	self.goals[k]=CF(actual+axis*(.5*p.Size.Y))*rotation
	self.targets[k]=sole.Position self.origins[k]=hip
	self.owners[k]=planted and "R6 plant" or "R6 stride"
end
local function arm(self,k,side,body,dt)
	local s=self.scale
	local p=self.j[k].Part1
	local shoulder=body.chest*V(1.43*side*s,.61*s,-(body.armFwd and body.armFwd[k] or 0)*s)
	local target=body[k]
	-- While reaching across for the hilt, lean the arm out in front of the chest.
	local anchor=shoulder
	if k=="R" then anchor+=body.chest.LookVector*(.75*(body.reach or 0)*s) end
	local up=D.unit(anchor-target,body.chest.UpVector)
	-- Parallel transport limits twist when a hand crosses the shoulder plane.
	local lateral=body.chest.RightVector
	local former=self.armRight[k]
	local x=lateral-up*lateral:Dot(up)
	if former then
		local v=former-up*former:Dot(up)
		if v.Magnitude>.08 then
			v=v.Unit
			if x:Dot(v)<0 then x=-x end
			x=v:Lerp(x,math.min(1,dt*13))
		end
	end
	local rot=basis(x,up)
	self.armRight[k]=rot.RightVector
	-- The world-space target represents the bottom of the R6 arm (the grip).
	-- Centering by half-length makes that contact point exact instead of leaving
	-- the sword and support hand visibly below their requested targets.
	local gripOffset=.5*p.Size.Y
	local grip=target
	if k~="R" or body.preview then
		local length=math.clamp((anchor-target).Magnitude,1.21*s,1.86*s)
		grip=(anchor-up*length):Lerp(target,body.slack or 0)
	end
	self.goals[k]=CF(grip+up*gripOffset)*rot
	self.targets[k]=target self.origins[k]=shoulder
	self.owners[k]=body.preview and "R6 preview" or "R6 support"
	if k=="R" then self.gripCF=CF(grip)*body.blade.Rotation end
end
function R:pose(root,body,feet,dt)
	self.goals.Body=body.chest self.goals.Head=body.head
	self.targets.Body=body.chest.Position self.targets.Head=body.head.Position
	self.origins.Body=body.hips.Position self.origins.Head=body.chest*V(0,self.scale,0)
	self.owners.Body="R6 stance" self.owners.Head="R6 head"
	leg(self,"RF",1,body,feet.RF)
	leg(self,"LF",-1,body,feet.LF)
	arm(self,"R",1,body,dt)
	arm(self,"L",-1,body,dt)
	self.peakRate=0
	for _,k in order do
		local j=self.j[k]
		local parent=if k=="Body" then self.root.CFrame else self.goals.Body
		local desired=self.goals[k]
		local weight=math.clamp(self.mask[k] or 1,0,1)
		if weight<1 then
			local underlying=parent*self.bind[k]*(self.underlying[k] or j.Transform)*j.C1:Inverse()
			desired=underlying:Lerp(desired,weight)
			self.goals[k]=desired self.owners[k]=weight==0 and "Animator" or "R6 blend"
		end
		local previous=self.applied[k]
		if previous then
			local _,angle=previous:ToObjectSpace(desired):ToAxisAngle()
			self.peakRate=math.max(self.peakRate,math.deg(angle)/dt)
		end
		self.applied[k]=desired
		-- Solve the local motor equation after Animator evaluation. Never accumulate
		-- from last frame's C0. Preserve bind C1 and root physics.
		j.C0=parent:ToObjectSpace(desired)*j.C1*j.Transform:Inverse()
	end
	self.torsoCF=self.goals.Body
end
return R
