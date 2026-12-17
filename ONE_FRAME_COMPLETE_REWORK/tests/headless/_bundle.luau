-- Minimal Roblox type shim so the pure simulation modules can run in the stock Luau CLI.
-- Not a Roblox emulator: only what Simulation/Motion/Routes/Reactions/Protocol touch with world=nil.
local V3={}
V3.__index=function(t,k)
	if k=="Magnitude" then return math.sqrt(t.X*t.X+t.Y*t.Y+t.Z*t.Z) end
	if k=="Unit" then local m=math.sqrt(t.X*t.X+t.Y*t.Y+t.Z*t.Z) return V3.new(t.X/m,t.Y/m,t.Z/m) end
	return V3[k]
end
function V3.new(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0},V3) end
function V3.Dot(a,b) return a.X*b.X+a.Y*b.Y+a.Z*b.Z end
function V3.Cross(a,b) return V3.new(a.Y*b.Z-a.Z*b.Y,a.Z*b.X-a.X*b.Z,a.X*b.Y-a.Y*b.X) end
function V3.Lerp(a,b,t) return a+(b-a)*t end
function V3.Max(a,b) return V3.new(math.max(a.X,b.X),math.max(a.Y,b.Y),math.max(a.Z,b.Z)) end
function V3.Min(a,b) return V3.new(math.min(a.X,b.X),math.min(a.Y,b.Y),math.min(a.Z,b.Z)) end
V3.__add=function(a,b) return V3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
V3.__sub=function(a,b) return V3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
V3.__unm=function(a) return V3.new(-a.X,-a.Y,-a.Z) end
V3.__mul=function(a,b)
	if type(a)=="number" then return V3.new(b.X*a,b.Y*a,b.Z*a) end
	if type(b)=="number" then return V3.new(a.X*b,a.Y*b,a.Z*b) end
	return V3.new(a.X*b.X,a.Y*b.Y,a.Z*b.Z)
end
V3.__div=function(a,b) return V3.new(a.X/b,a.Y/b,a.Z/b) end
V3.__eq=function(a,b) return a.X==b.X and a.Y==b.Y and a.Z==b.Z end
V3.zero=V3.new(0,0,0) V3.xAxis=V3.new(1,0,0) V3.yAxis=V3.new(0,1,0) V3.zAxis=V3.new(0,0,1) V3.one=V3.new(1,1,1)
local Vector3=V3
local rawtypeof=typeof
local function typeof(v) local m=getmetatable(v) if m==V3 then return "Vector3" end return rawtypeof(v) end

-- CFrame: position + row-major rotation r[1..9]
local CF={}
CF.__index=function(t,k)
	local r=t.r
	if k=="Position" then return V3.new(t.x,t.y,t.z) end
	if k=="RightVector" then return V3.new(r[1],r[4],r[7]) end
	if k=="UpVector" then return V3.new(r[2],r[5],r[8]) end
	if k=="LookVector" then return V3.new(-r[3],-r[6],-r[9]) end
	if k=="Rotation" then return setmetatable({x=0,y=0,z=0,r=r},CF) end
	return CF[k]
end
local function mk(x,y,z,r) return setmetatable({x=x,y=y,z=z,r=r},CF) end
local I={1,0,0,0,1,0,0,0,1}
function CF.new(x,y,z) if type(x)=="table" then return mk(x.X,x.Y,x.Z,I) end return mk(x or 0,y or 0,z or 0,I) end
local function rx(a) local c,s=math.cos(a),math.sin(a) return {1,0,0,0,c,-s,0,s,c} end
local function ry(a) local c,s=math.cos(a),math.sin(a) return {c,0,s,0,1,0,-s,0,c} end
local function rz(a) local c,s=math.cos(a),math.sin(a) return {c,-s,0,s,c,0,0,0,1} end
local function mm(a,b)
	local o={}
	for i=0,2 do for j=0,2 do
		o[i*3+j+1]=a[i*3+1]*b[j+1]+a[i*3+2]*b[j+4]+a[i*3+3]*b[j+7]
	end end
	return o
end
function CF.Angles(x,y,z) return mk(0,0,0,mm(mm(rx(x),ry(y)),rz(z))) end
CF.__mul=function(a,b)
	if getmetatable(b)==CF then
		local p=a.r
		return mk(a.x+p[1]*b.x+p[2]*b.y+p[3]*b.z,a.y+p[4]*b.x+p[5]*b.y+p[6]*b.z,a.z+p[7]*b.x+p[8]*b.y+p[9]*b.z,mm(a.r,b.r))
	end
	local p=a.r
	return V3.new(a.x+p[1]*b.X+p[2]*b.Y+p[3]*b.Z,a.y+p[4]*b.X+p[5]*b.Y+p[6]*b.Z,a.z+p[7]*b.X+p[8]*b.Y+p[9]*b.Z)
end
CF.identity=mk(0,0,0,I)
local CFrame=CF
local Enum={Material={Air="Air"}}
local RaycastParams={new=function() return {} end}


return {
__shim={Vector3=Vector3,CFrame=CFrame},
["ReplicatedStorage/OneFrame/Camera"]=function(script,require)
local D=require(script.Parent.Dynamics)
local Camera={}
Camera.__index=Camera
function Camera.new(c)
	local cc=Instance.new("ColorCorrectionEffect")
	cc.Name="OF_Contact"
	cc.Parent=workspace.CurrentCamera
	return setmetatable({c=c,shake=D.spring(Vector3.zero),fov=D.spring(0),cc=cc,flash=0,finish=0},Camera)
end
function Camera:kick(axis,parry,finish)
	local strength=self.c.Impulse*(self.c.ShakeReduced and .12 or 1)
	self.shake.v+=D.limit(axis,1.6)*.34*strength
	if parry and not self.c.FlashReduced then self.flash=.078 end
	if finish and self.c.Finishers then self.finish=.23 end
end
function Camera:restore()
	local cam=self.cam
	if cam and cam.Parent then
		if cam.CFrame==self.last then cam.CFrame=self.before end
		if math.abs(cam.FieldOfView-self.afterFov)<.002 then cam.FieldOfView=self.beforeFov end
	end
	self.cam=nil
end
function Camera:render(a,dt)
	local cam=workspace.CurrentCamera
	self.flash*=math.exp(-dt*28)
	self.finish*=math.exp(-dt*12)
	self.cc.Contrast=self.flash+self.finish*.25 self.cc.Brightness=self.flash*.52
	if not a or not cam then return end
	if self.cc.Parent~=cam then self.cc.Parent=cam end
	local offset=D.drive(self.shake,Vector3.zero,32,.68,dt)
	local speed=math.clamp((a.speed-15)/18,0,1)
	local flight=if a.sim and a.sim.flightPhase>0 then math.clamp(a.speed/40,0,1)*4.5 else 0
	local goal=(speed*3.15+a.dash*1.65+flight-self.finish*6)*(self.c.ShakeReduced and .15 or 1)
	local zoom=D.drive(self.fov,goal,13,1,dt)
	self.cam=cam
	self.before=cam.CFrame self.beforeFov=cam.FieldOfView
	-- Translation and a small roll keep the optical axis stable.
	cam.CFrame=cam.CFrame*CFrame.new(offset.Y*3,offset.X*4,offset.Z*3)*CFrame.Angles(0,0,math.clamp(offset.Z,-.007,.007))
	cam.FieldOfView=math.clamp(cam.FieldOfView+zoom,1,120)
	self.last=cam.CFrame self.afterFov=cam.FieldOfView
end
function Camera:destroy()
	self:restore() self.cc:Destroy()
end
return Camera
end,
["ReplicatedStorage/OneFrame/Cloth"]=function(script,require)
local Config = require(script.Parent.Config)
local E = require(script.Parent.Equipment)
local D = require(script.Parent.Dynamics)
local RunService = game:GetService("RunService")

local Cloth = {}
Cloth.__index = Cloth
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local clamp = math.clamp
local zero = Vector3.zero
local down = -Vector3.yAxis

local function point(rest, weight)
	return {rest = rest, position = rest, previous = rest, velocity = zero, weight = weight}
end

local function link(bone, rest, start, localDirection, depth)
	local node = point(rest, .58 + depth * .42)
	node.bone = bone
	node.start = start
	node.direction = localDirection
	node.depth = depth
	node.s = D.spring(V(.18, 0, 0))
	return node
end

local function wedge(model, color)
	local part = Instance.new("WedgePart")
	part.Name = "Fabric"
	part.Material = Enum.Material.Fabric
	part.Color = color
	part.Anchored = true
	part.Massless = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = model
	return part
end

-- Split along the altitude to the longest side. Each cell uses the same corner
-- positions as its neighbors, so the surface keeps its edges as it folds.
local function triangle(w1, w2, a, b, c)
	local ab, ac, bc = b - a, c - a, c - b
	local ab2, ac2, bc2 = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if ab2 > ac2 and ab2 > bc2 then
		a, c = c, a
	elseif ac2 > bc2 then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local normal = ac:Cross(ab)
	if normal.Magnitude < .0001 then
		w1.Transparency, w2.Transparency = 1, 1
		return
	end
	local right, back = normal.Unit, bc.Unit
	local up = back:Cross(right)
	local height = math.abs(ab:Dot(up))
	w1.Transparency, w2.Transparency = 0, 0
	w1.Size = V(.006, height, math.abs(ab:Dot(back)))
	w2.Size = V(.006, height, math.abs(ac:Dot(back)))
	w1.CFrame = CFrame.fromMatrix((a + b) * .5, right, up, back)
	w2.CFrame = CFrame.fromMatrix((a + c) * .5, -right, up, -back)
end

local function constraint(list, a, b, strength)
	local length = (b.rest - a.rest).Magnitude
	if length > .0001 then
		table.insert(list, {a = a, b = b, length = length, strength = strength / (a.weight + b.weight)})
	end
end

local function imported(self, model)
	local pivot = model:GetPivot()
	for i, names in self.c.Chains do
		local chain, bones, frames = {}, {}, {}
		for j, name in names do
			local bone = model:FindFirstChild(name, true)
			assert(bone and bone:IsA("Bone"), "No cape bone " .. name)
			bones[j] = bone
			frames[j] = pivot:ToObjectSpace(bone.WorldCFrame)
		end
		local start = point(frames[1] and frames[1].Position or zero, 0)
		self.pins[i] = start
		for j, bone in bones do
			local frame = frames[j]
			local tip = if frames[j + 1] then frames[j + 1].Position
				else frame.Position + frame:VectorToWorldSpace(down) * (self.c.Length / #bones)
			local direction = D.unit(frame:VectorToObjectSpace(tip - frame.Position), down)
			chain[j] = link(bone, tip, start, direction, j / #bones)
			start = chain[j]
		end
		self.chains[i] = chain
	end
end

local function proxy(self)
	local c = self.c
	local scale = self.a.rig.scale or 1
	local model = Instance.new("Model")
	model.Name = "DEV_Mantle"
	local yoke = E.part("Yoke", V(.08, .08, .08), Color3.new(), model)
	yoke.Transparency = 1
	self.yoke = yoke

	for i = 1, c.Columns do
		local chain, parent = {}, yoke
		local edge = if c.Columns > 1 then (i - 1) / (c.Columns - 1) * 2 - 1 else 0
		local function rest(depth)
			local x = edge * c.Width * (.40 + .10 * depth)
			local y = -c.Length * depth - .12 * edge * edge * (1 - depth)
			local z = .035 + .22 * depth + .075 * (1 - edge * edge) * math.sin(math.pi * depth)
			return V(x, y, z) * scale
		end
		local start = point(rest(0), 0)
		self.pins[i] = start
		for j = 1, c.Rows do
			local depth = j / c.Rows
			local tip = rest(depth)
			local bone = Instance.new("Bone")
			bone.Name = string.format("Strand%d_%d", i, j)
			bone.CFrame = CF(if j == 1 then start.rest else start.rest - chain[j - 1].start.rest)
			bone.Parent = parent
			chain[j] = link(bone, tip, start, (tip - start.rest).Unit, depth)
			start, parent = chain[j], bone
		end
		self.chains[i] = chain
	end

	for i = 1, c.Columns - 1 do
		for j = 1, c.Rows do
			local outer = math.abs((i - .5) / (c.Columns - 1) * 2 - 1)
			local color = Color3.fromRGB(116, 36, 44):Lerp(Color3.fromRGB(75, 23, 35), outer * .66)
			if j == 1 then
				color = color:Lerp(Color3.fromRGB(66, 26, 39), .58)
			elseif j == c.Rows then
				color = color:Lerp(Color3.fromRGB(153, 69, 54), .30)
			end
			local left, right = self.chains[i][j], self.chains[i + 1][j]
			table.insert(self.panels, {
				left.start, right.start, left, right,
				wedge(model, color), wedge(model, color), wedge(model, color), wedge(model, color),
			})
		end
	end
	return model
end

function Cloth.new(actor, c)
	local self = setmetatable({
		a = actor, c = c, chains = {}, pins = {}, panels = {}, points = {}, colliders = {},
		stretch = {}, shear = {}, bend = {}, elapsed = 0, clock = 0,
	}, Cloth)
	local model = E.template(c.Name)
	if model then
		imported(self, model)
	elseif RunService:IsStudio() and Config.StudioGear then
		model = proxy(self)
	else
		return self
	end

	for i, chain in self.chains do
		local across = self.chains[i - 1]
		for j, node in chain do
			constraint(self.stretch, node.start, node, .96)
			if j > 1 then
				constraint(self.bend, chain[j - 1].start, node, .33 - .20 * node.depth)
			end
			if across and across[j] then
				local neighbor = across[j]
				constraint(self.stretch, node, neighbor, .87)
				constraint(self.shear, node.start, neighbor, .54)
				constraint(self.shear, neighbor.start, node, .54)
			end
		end
	end

	model.Parent = actor.folder
	self.model = model
	return self
end

function Cloth:reset()
	for _, chain in self.chains do
		for _, node in chain do
			node.s.x, node.s.v = V(.18, 0, 0), zero
		end
	end
	self.lastMount = nil
	self.elapsed = 0
end

local function solveConstraints(list, factor)
	for _, c in list do
		local a, b = c.a, c.b
		local delta = b.position - a.position
		local length = delta.Magnitude
		if length > .0001 then
			local correction = delta * ((length - c.length) / length * c.strength * factor)
			a.position += correction * a.weight
			b.position -= correction * b.weight
		end
	end
end

function Cloth:readColliders()
	local rig = self.a.rig
	local body = rig.visual or rig.model
	if self.colliderSource ~= body then
		self.colliderSource = body
		table.clear(self.colliders)
		for _, part in body:GetChildren() do
			if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
				table.insert(self.colliders, {
					part = part,
					box = part.Name == "Torso" or string.find(part.Name, "Torso", 1, true) ~= nil
						or part.Name == "Pelvis" or part.Name == "Chest",
				})
			end
		end
	end
	for _, collider in self.colliders do
		local part = collider.part
		local cf = part.CFrame
		local half = part.Size * .5
		collider.frame = cf
		collider.half = half + V(.042, .042, .042)
		local radius = math.max(half.X, half.Z)
		local axis = cf.UpVector * math.max(0, half.Y - radius * .75)
		collider.base = cf.Position - axis
		collider.span = axis * 2
		collider.span2 = math.max(.0001, collider.span:Dot(collider.span))
		collider.radius = radius + .042
	end
end

local function collide(colliders, pos, back)
	for _, collider in colliders do
		if collider.box then
			local cf, half = collider.frame, collider.half
			local p = cf:PointToObjectSpace(pos)
			if math.abs(p.X) < half.X and math.abs(p.Y) < half.Y and p.Z > -half.Z and p.Z < half.Z then
				pos = cf:PointToWorldSpace(V(p.X, p.Y, half.Z))
			end
		else
			local span = collider.span
			local closest = collider.base + span * clamp((pos - collider.base):Dot(span) / collider.span2, 0, 1)
			local delta = pos - closest
			if delta:Dot(delta) < collider.radius * collider.radius then
				pos = closest + D.unit(delta, back) * collider.radius
			end
		end
	end
	return pos
end

local function angleBounds(c, node, mount)
	local delta = node.position - node.start.position
	local direction = mount:VectorToObjectSpace(delta)
	local pitch = math.atan2(direction.Z, -direction.Y)
	local roll = math.atan2(direction.X, math.sqrt(direction.Y * direction.Y + direction.Z * direction.Z))
	local lift = clamp(pitch, if node.depth < .35 then .04 else -.62, math.max(.04, c.MaxLift))
	local side = clamp(roll, -c.MaxSide, c.MaxSide)
	if lift ~= pitch or side ~= roll then
		local localDirection = V(math.sin(side), -math.cos(lift) * math.cos(side), math.sin(lift) * math.cos(side))
		node.position = node.start.position + mount:VectorToWorldSpace(localDirection * delta.Magnitude)
	end
end

function Cloth:simulate(h, mount, wind)
	local a, c = self.a, self.c
	local back = -mount.LookVector
	local inertia = a.settings.Inertia
	local gravity = V(0, -30 * math.max(.1, c.Gravity), 0)
	local drive = -D.limit(a.acc, 120) * (.12 * inertia) + back * ((a.land or 0) * 10 + (a.dash or 0) * 11)
	local spin = clamp((a.turn or 0) + (a.angular or 0), -20, 20)
	local drag = 1.9 + math.max(0, c.Damping) * (.55 + .65 * a.settings.Damping)
	local bend = clamp(c.Stiffness / 12, .22, 2.1)
	local mountVelocity = D.limit((mount.Position - self.stepMount.Position) / h, 70)
	self.stepMount = mount

	for i, chain in self.chains do
		local pin = self.pins[i]
		pin.position = mount:PointToWorldSpace(pin.rest)
		local across = (i - 1) / math.max(1, #self.chains - 1)
		for _, node in chain do
			local t = node.depth
			local ripple = math.noise(self.clock * 2.5 - t * 1.8, across * 1.1, .73)
			local flutter = back * (ripple * (1.8 + math.min(wind.Magnitude, 20) * .28) * (.35 + t))
			local twist = mount.RightVector * (-spin * inertia * t * .66)
			local air = D.limit(wind - node.velocity, 46) * drag
			local tether = (mount:PointToWorldSpace(node.rest) - node.position) * bend * (8 * (1 - t)^2 + 1.6)
			local acceleration = gravity + drive + air + flutter + twist + tether
			node.previous = node.position
			node.velocity = D.limit(node.velocity + acceleration * h - (node.velocity - mountVelocity) * (h * .68), 90)
			node.position += node.velocity * h
		end
	end

	-- Vertical and crosswise lengths keep the weave intact. Softer shear and
	-- two-row constraints carry folds across columns and let the hem turn freely.
	for _ = 1, (a.localPlayer and 4 or 2) do
		solveConstraints(self.bend, bend)
		solveConstraints(self.shear, 1)
		solveConstraints(self.stretch, 1)
		for _, chain in self.chains do
			for _, node in chain do
				angleBounds(c, node, mount)
				node.position = collide(self.colliders, node.position, back)
			end
		end
	end

	for _, chain in self.chains do
		for _, node in chain do
			node.velocity = D.limit((node.position - node.previous) / h, 90)
			local dir = D.unit(mount:VectorToObjectSpace(node.position - node.start.position), down)
			local pitch = clamp(math.atan2(dir.Z, -dir.Y), -.62, c.MaxLift)
			local angle = V(pitch, math.asin(clamp(dir.X, -1, 1)), 0)
			node.s.x, node.s.v = angle, D.limit((angle - node.s.x) / h, 12)
		end
	end
end

function Cloth:update(dt)
	if not self.model then
		return
	end
	local a, c = self.a, self.c
	local torso = a.rig.torsoCF or a.rig.model.Torso.CFrame
	local offset = c.Offset
	if self.yoke then
		offset = CF(c.Offset.Position * (a.rig.scale or 1)) * c.Offset.Rotation
	end
	local mount = torso * offset
	self:readColliders()
	if not self.lastMount or (self.lastMount.Position - mount.Position).Magnitude > 9 then
		for i, chain in self.chains do
			local pin = self.pins[i]
			pin.position = mount:PointToWorldSpace(pin.rest)
			for _, node in chain do
				node.position = mount:PointToWorldSpace(node.rest)
				node.previous, node.velocity = node.position, a.vel
			end
		end
		self.lastMount, self.stepMount = mount, mount
	end

	local quality = math.max(.22, Config.ClothQuality * a.quality * (a.localPlayer and 1 or .50))
	local divisor = if a.lod == 0 then 1 elseif a.lod == 1 then 2 else 4
	local h = 1 / clamp(Config.ClothHz * quality / divisor, 35, 120)
	self.elapsed = math.min(self.elapsed + dt, 6 * h)
	local steps = math.floor(self.elapsed / h)
	if steps > 0 then
		local direction = A(0, math.rad(a.settings.WindAngle), 0).LookVector
		for index = 1, steps do
			self.clock += h
			local wind = workspace.GlobalWind + direction * a.settings.Wind * (1 + .35 * math.noise(self.clock * .69, .34))
			self:simulate(h, self.lastMount:Lerp(mount, index / steps), wind)
		end
		self.elapsed -= h * steps
		self.lastMount = mount
	end

	if self.yoke then
		self.yoke.CFrame = mount
	else
		self.model:PivotTo(mount)
	end
	table.clear(self.points)
	local back = -mount.LookVector
	for i, chain in self.chains do
		local pin = self.pins[i]
		pin.render = mount:PointToWorldSpace(pin.rest)
		for _, node in chain do
			local previous = node.start.render
			node.render = collide(self.colliders, node.position + node.velocity * self.elapsed, back)
			local bone = node.bone
			local parent = bone.Parent
			local base = (if parent:IsA("Bone") then parent.TransformedWorldCFrame else parent.CFrame) * bone.CFrame
			local direction = D.unit(base:VectorToObjectSpace(node.render - previous), node.direction)
			bone.Transform = CFrame.fromRotationBetweenVectors(node.direction, direction)
			if a.settings.Bones then
				table.insert(self.points, if self.yoke then node.render else bone.TransformedWorldCFrame.Position)
			end
		end
	end

	for _, cell in self.panels do
		local a0, b0, a1, b1 = cell[1].render, cell[2].render, cell[3].render, cell[4].render
		triangle(cell[5], cell[6], a0, b0, a1)
		triangle(cell[7], cell[8], b0, b1, a1)
	end
end

function Cloth:destroy()
	if self.model then
		self.model:Destroy()
	end
end

return Cloth
end,
["ReplicatedStorage/OneFrame/Combat"]=function(script,require)
local Motion=require(script.Parent.Motion)
local D=require(script.Parent.Dynamics)
local Combat={}

local V,A=Vector3.new,CFrame.Angles
local rad=math.rad
local zero=Vector3.zero

-- Each row describes a load, contact or finish. Positions are in root space.
-- Hip and chest rotations use degrees here. The chest rotates relative to the hips.
local function key(px,py,pz,hp,hy,hr,sp,sy,sr,fx,fy,fz,lx,ly,lz)
	return {
		pelvis=V(px,py,pz), hips=V(rad(hp),rad(hy),rad(hr)),
		spine=V(rad(sp),rad(sy),rad(sr)), step=V(fx,fy,fz), offhand=V(lx,ly,lz),
	}
end

local keys={
	Cross={
		key(.18,-.20,.19,   -4,-30,7,    0,-16,4,     -.04,.12,-.08,   -.83,.12,-1.04),
		key(-.07,-.17,-.39, -9,21,-4,    -7,14,-3,    -.10,0,-.61,      -1.48,-.03,.22),
		key(-.20,-.22,-.35, -9,37,-6,    -4,18,-4,    -.10,0,-.61,      -1.28,-.17,.58),
	},
	Reverse={
		key(-.19,-.20,.13,  -5,37,-8,    -3,15,-3,    -.13,.07,-.16,   -1.53,-.02,.44),
		key(.08,-.17,-.38,  -10,-11,3,   -5,-13,4,    -.10,0,-.46,     -.84,.02,-1.02),
		key(.22,-.24,-.21,  -5,-32,7,    -1,-15,3,    -.10,0,-.46,     -.81,.22,-1.21),
	},
	Overhead={
		key(.04,-.19,.21,   6,-24,5,     9,-13,6,     -.05,.14,-.12,   -.55,.70,-.94),
		key(-.02,-.19,-.41, -13,6,-3,    -12,8,-3,    -.11,0,-.61,     -.93,.29,-.80),
		key(-.08,-.38,-.39, -19,19,-5,   -14,11,-3,   -.11,0,-.61,     -1.35,-.23,.19),
	},
	Rising={
		key(.22,-.37,.12,   -11,-27,10,  -12,-16,6,   -.07,.07,-.12,   -.70,-.11,-1.10),
		key(-.04,-.19,-.27, -8,12,-2,    -4,12,-4,    -.11,0,-.51,     -1.36,-.29,.03),
		key(-.15,.02,-.14,  6,30,-7,     8,15,-4,     -.11,0,-.51,     -1.48,-.21,.20),
	},
	Diagonal={
		key(.22,-.17,.18,   4,-28,8,     8,-18,6,     -.05,.10,-.10,   -.63,.24,-1.09),
		key(-.06,-.20,-.39, -12,17,-5,   -11,11,-5,   -.14,0,-.57,     -1.36,-.12,-.14),
		key(-.21,-.34,-.35, -17,35,-7,   -13,12,-6,   -.14,0,-.57,     -1.28,-.32,.38),
	},
	Thrust={
		key(.12,-.21,.20,   -2,-27,5,    -1,-16,2,    -.10,.09,-.12,   -.59,.03,-1.13),
		key(-.01,-.19,-.47, -12,13,-2,   -8,11,-4,    -.11,0,-.67,     -1.48,-.12,.01),
		key(-.04,-.23,-.41, -14,21,-4,   -9,12,-4,    -.11,0,-.67,     -1.52,-.26,.19),
	},
	Lunge={
		key(.15,-.36,.24,   -8,-31,8,    -3,-17,5,    -.15,.21,-.19,   -.59,.17,-1.01),
		key(-.04,-.30,-.68, -15,14,-4,   -14,13,-4,   -.16,0,-1.00,    -1.35,-.15,-.04),
		key(-.13,-.41,-.66, -22,24,-6,   -16,10,-5,   -.16,0,-1.00,    -1.62,-.33,.35),
	},
	Turn={
		key(.14,-.25,.10,   -9,-24,8,    -6,-21,7,    -.10,.13,-.16,   -.75,.00,-.94),
		key(.01,-.14,-.19,  -9,-4,2,     -8,-8,2,     -.08,.08,-.31,   -1.61,.11,-.01),
		key(-.09,-.26,-.29, -11,27,-5,   -8,16,-5,    -.08,0,-.53,     -1.26,-.13,.48),
	},
	Heavy={
		key(.23,-.34,.29,   7,-33,9,     15,-22,9,    -.13,.16,-.15,   -.54,.68,-.70),
		key(-.11,-.25,-.55, -17,22,-5,   -15,15,-5,   -.17,0,-.82,     -.65,.32,-1.26),
		key(-.24,-.43,-.48, -21,39,-7,   -18,17,-7,   -.17,0,-.82,     -.88,-.34,-.68),
	},
	Aerial={
		key(.13,-.05,.11,   10,-28,10,   10,-19,8,    -.10,.43,.25,   -.62,.37,-.76),
		key(-.05,-.10,-.21, -17,16,-3,   -15,11,-4,   -.04,.17,-.49,  -1.57,.22,-.15),
		key(-.19,-.27,-.23, -21,34,-7,   -19,15,-5,   -.10,0,-.53,    -1.44,-.54,.45),
	},
	Block={
		key(-.03,-.17,-.07, -5,8,-2,     -3,7,-2,     -.16,.035,-.26, -.79,.05,-1.12),
		key(-.05,-.27,-.13, -8,12,-4,    -6,8,-2,     -.18,0,-.42,    -.60,.20,-1.36),
		key(-.02,-.18,-.10, -5,8,-2,     -4,7,-2,     -.18,0,-.42,    -.74,.11,-1.19),
	},
	Parry={
		key(-.07,-.22,-.08, -7,10,-4,    -5,8,-4,     -.13,.05,-.19,  -.77,.15,-1.14),
		key(.00,-.13,-.32,  -9,-2,4,     -11,-8,3,    -.15,0,-.46,    -1.00,.34,-1.05),
		key(.12,-.11,-.01,  4,-19,7,     3,-16,6,     -.15,0,-.46,    -1.33,.19,-.29),
	},
	Riposte={
		key(.16,-.21,.05,   4,-20,6,     6,-17,4,     -.07,.09,-.15,  -.91,.21,-.94),
		key(-.01,-.16,-.42, -10,15,-3,   -13,13,-4,   -.12,0,-.63,    -1.24,.23,-.44),
		key(-.20,-.28,-.37, -16,32,-7,   -14,17,-5,   -.12,0,-.63,    -1.40,-.20,.36),
	},
	Feint={
		key(.12,-.15,.06,   1,-10,4,     3,-9,3,      -.07,.05,-.11,  -.83,.19,-.99),
		key(.02,-.19,-.19,  -8,7,-1,     -7,7,-3,     -.09,0,-.34,    -.73,.25,-1.17),
		key(.08,-.17,.08,   2,-12,3,     4,-8,3,      -.09,0,-.34,    -.92,.16,-.90),
	},
	Clash={
		key(-.04,-.19,-.24, -10,12,-3,   -8,8,-3,     -.15,.03,-.29,  -.69,.30,-1.31),
		key(.12,-.26,.10,   6,-13,6,     9,-10,6,     -.15,0,-.29,    -.86,.40,-1.06),
		key(.16,-.20,.20,   10,-18,7,    10,-15,7,    -.09,0,-.18,    -1.40,.30,-.23),
	},
	Draw={
		key(.06,-.18,.04,   -4,22,-2,    -6,18,-2,    -.06,.02,-.14,  -1.16,-.54,-.44),
		key(.06,-.14,-.08,  -4,-12,2,    -4,-10,2,    -.08,0,-.24,    -1.08,-.36,-.68),
		key(0,-.06,-.04,   0,0,0,       0,0,0,       0,0,-.20,      0,.02,-1.02),
	},
	Sheathe={
		key(.03,-.12,-.07,  -3,5,-2,     -3,8,-2,     -.06,.02,-.10,  -.94,-.58,-.09),
		key(-.10,-.13,-.08, -5,17,-5,    -6,20,-5,    -.09,0,-.16,    -.96,-.61,.00),
		key(-.11,-.11,-.03, -3,19,-6,    -3,21,-5,    -.09,0,-.16,    -1.02,-.67,.00),
	},
	Blocked={
		key(-.04,-.19,-.34, -10,15,-4,   -10,13,-4,   -.12,.02,-.42,  -1.15,.11,-.93),
		key(.13,-.26,.16,   6,-15,7,     10,-15,7,    -.12,0,-.42,    -1.06,.30,-1.06),
		key(.08,-.22,.04,   -4,4,3,      -5,8,2,      -.12,0,-.42,    -.88,.19,-1.10),
	},
	Miss={
		key(.04,-.16,-.07,  -5,8,1,      -4,13,2,     -.09,.05,-.13,  -.76,.19,-1.13),
		key(-.18,-.19,-.38, -12,29,-6,   -12,21,-6,   -.13,0,-.54,    -1.49,.05,.32),
		key(-.21,-.31,-.36, -17,35,-7,   -12,18,-7,   -.13,0,-.54,    -1.47,-.17,.38),
	},
	Hit={
		key(.02,-.15,.04,   -2,-7,2,     4,-9,3,      -.10,.04,-.08,  -1.02,.08,-.78),
		key(.13,-.21,.27,   7,-16,10,    20,-13,12,   -.17,0,.12,     -1.52,.33,-.38),
		key(.14,-.30,.16,   -8,-15,7,    -7,-12,8,    -.17,0,.12,     -1.36,-.24,-.42),
	},
	Break={
		key(.03,-.17,.01,   3,-9,4,      5,-12,5,     -.08,.07,-.07,  -.84,.13,-1.04),
		key(.18,-.22,.37,   13,-24,9,    24,-18,10,   -.25,0,.41,     -1.56,.42,-.26),
		key(-.11,-.69,.22,  -23,16,-11,  -28,13,-10,  -.21,0,.21,     -.81,-1.14,-.53),
	},
	Swing={
		key(.18,-.20,.26,   8,-30,7,     16,-22,6,    -.08,.14,-.14,  .48,1.00,.12),
		key(-.08,-.32,-.44, -16,12,-5,   -18,10,-5,   -.14,0,-.68,    -.28,.06,-1.28),
		key(-.20,-.44,-.38, -22,32,-8,   -20,18,-8,   -.14,0,-.68,    -.88,-.52,-.82),
	},
	Interrupt={
		key(-.04,-.16,-.06, -6,6,-3,     -5,7,-3,     -.08,.05,-.09,  -.72,.16,-1.14),
		key(.10,-.22,.14,   4,-14,6,     4,-10,5,     -.11,0,-.26,    -1.12,.23,-.74),
		key(.02,-.20,-.02,  -5,7,-2,     -4,6,-2,     -.11,0,-.26,    -.77,.17,-1.05),
	},

	-- ===== rework v2: body weight for lifecycle variants, aerial finisher, get-up =====
	DrawQuick={
		key(.10,-.26,.10, -6,30,-3, -8,24,-3, -.10,.02,-.20, -1.12,-.50,-.50),
		key(.02,-.16,-.16, -5,-16,2, -5,-12,2, -.12,0,-.34, -1.04,-.30,-.74),
		key(0,-.08,-.06, 0,-2,0, 0,-2,0, 0,0,-.22, 0,.02,-1.02),
	},
	DrawCombat={
		key(.08,-.24,.08, -5,26,-2, -7,20,-2, -.08,.02,-.16, -1.14,-.52,-.46),
		key(.04,-.18,-.12, -6,-8,3, -6,-6,3, -.10,0,-.30, -1.06,-.32,-.70),
		key(-.02,-.14,-.10, -4,10,-2, -5,9,-2, -.12,0,-.30, -.72,.14,-1.16),
	},
	DrawSlow={
		key(.03,-.14,.03, -2,14,-1, -3,12,-1, -.04,.01,-.10, -1.18,-.56,-.42),
		key(.03,-.10,-.06, -2,-8,1, -2,-7,1, -.05,0,-.18, -1.10,-.38,-.64),
		key(0,-.05,-.03, 0,0,0, 0,0,0, 0,0,-.18, 0,.02,-1.00),
	},
	SheatheSlow={
		key(.02,-.10,-.05, -2,4,-1, -2,6,-1, -.04,.01,-.08, -.92,-.56,-.10),
		key(-.08,-.11,-.07, -4,14,-4, -4,17,-4, -.07,0,-.14, -.95,-.60,.00),
		key(-.09,-.09,-.02, -2,17,-5, -2,19,-4, -.07,0,-.14, -1.00,-.65,.00),
	},
	SheathePostCombat={
		key(.14,-.16,.02, 4,-18,5, 6,-14,4, -.06,.04,-.10, -.90,-.40,-.30),
		key(-.06,-.13,-.08, -5,16,-4, -6,19,-4, -.09,0,-.16, -.96,-.60,.00),
		key(-.11,-.11,-.03, -3,19,-6, -3,21,-5, -.09,0,-.16, -1.02,-.67,.00),
	},
	Chiburi={
		key(.06,-.12,.04, 2,-12,3, 4,-10,2, -.05,.02,-.08, -.86,-.20,-.60),
		key(.12,-.16,-.06, 6,-22,6, 8,-16,5, -.08,0,-.18, -.92,-.44,-.24),
		key(.04,-.10,-.02, 1,-6,1, 2,-5,1, -.03,0,-.14, -.90,-.52,-.40),
	},
	Plunge={
		key(.06,-.02,.08, 8,-20,6, 10,-16,5, -.06,.30,.10, -.70,.30,-.80),
		key(-.04,-.34,-.30, -18,10,-4, -16,8,-4, -.14,0,-.52, -1.30,-.20,-.30),
		key(-.10,-.46,-.24, -24,16,-6, -20,12,-5, -.16,0,-.40, -1.10,-.60,-.20),
	},
	Recover={
		key(-.08,-.52,.18, -20,14,-8, -22,10,-7, -.18,0,.16, -.84,-.90,-.40),
		key(.02,-.24,-.06, -8,6,-2, -8,5,-2, -.08,0,-.18, -.96,-.40,-.70),
		key(0,-.08,-.04, 0,2,0, 0,2,0, 0,0,-.20, -.60,.06,-1.06),
	},
}

local idle={pelvis=zero, hips=zero, spine=zero, step=zero, offhand=V(-1.45,-.66,-.43)}
local function blend(from,to,t)
	return {
		pelvis=from.pelvis:Lerp(to.pelvis,t), hips=from.hips:Lerp(to.hips,t),
		spine=from.spine:Lerp(to.spine,t), step=from.step:Lerp(to.step,t),
		offhand=from.offhand:Lerp(to.offhand,t),
	}
end

local function through(first,contact,last,u,at)
	return V(
		Motion.through(first.X,contact.X,last.X,u,at),
		Motion.through(first.Y,contact.Y,last.Y,u,at),
		Motion.through(first.Z,contact.Z,last.Z,u,at)
	)
end

local function release(first,contact,last,u,at)
	-- Move off the back foot before the blade crosses center. Land the step at contact.
	local drive=1-(1-u)^1.24
	return {
		pelvis=through(first.pelvis,contact.pelvis,last.pelvis,drive,at),
		hips=through(first.hips,contact.hips,last.hips,drive,at),
		spine=through(first.spine,contact.spine,last.spine,u,at),
		step=through(first.step,contact.step,last.step,drive,at),
		offhand=through(first.offhand,contact.offhand,last.offhand,u,at),
	}
end

local function orient(pose,move,state,strength)
	local spin=state.spin or 0
	local angle=D.wrap(spin)
	local turn=A(0,angle,0)
	local direction=state.dir*strength
	local directional=if move.guard or move.reaction or move.contact then 1 else .35
	local recoil=if move.reaction then (state.power-1)*strength else 0
	return {
		pelvis=turn*pose.pelvis+V(direction*.12*directional,-.12*recoil,.16*recoil),
		hips=pose.hips+V(-recoil*.06,angle-direction*.15*directional,direction*.12*directional),
		spine=pose.spine+V(-recoil*.16,-direction*.16*directional,direction*.13*directional),
		step=if move.spin then pose.step else turn*pose.step,
		offhand=turn*pose.offhand+V(direction*.27*directional,0,0),
	}
end

-- A single timeline evaluation drives both the full body and the sword contact.
function Combat.sample(a,now,dt,base)
	local state=a.state
	local p=Motion.sample(state,now,base,a.settings.Curve)
	local move=state.move
	local profile=move and keys[move.name]
	local body=idle
	if profile then
		local first,contact,last=table.unpack(profile)
		local i,u=state.segment,state.progress
		if a.combatSequence~=state.sequence then
			a.combatSequence=state.sequence
			a.combatFrom=a.combatPose or idle
		end
		if i==1 then
			-- The root-space snapshot preserves the previous silhouette on interrupts.
			body=blend(a.combatFrom,orient(first,move,state,1),D.ease(u^.9))
		elseif i==2 then
			body=orient(release(first,contact,last,u,move.contactAt),move,state,1)
		elseif i==3 then
			body=orient(last,move,state,1)
		else
			body=blend(orient(last,move,state,1),idle,D.ease(u))
		end
	end

	local turn=A(0,state.spin or 0,0)
	local hand=turn*V(p[1],p[2],p[3])
	local blade=turn*A(0,-rad(p[4]),0)*A(rad(p[5]),0,rad(p[6]))
	a.combatPose=body
	return {
		pelvis=body.pelvis, hips=body.hips, spine=body.spine, step=body.step,
		hand=hand, offhand=body.offhand, blade=blade, weight=state.weight,
	}
end

return Combat

end,
["ReplicatedStorage/OneFrame/Config"]=function(script,require)
-- ONE FRAME  /  Kinematic    Shared defaults. Tune a private copy at runtime.
return {
	StudioGear = true, StudioLab = true, StudioControls = true,
	Sprint = 29, Dash = 52, DashTime = .205, DashCooldown = .65, DashForce = 3000,
	AnimationRange = 185, FXRange = 135, MaxEffects = 96, ParticleRate = 155,
	Near = 43, Mid = 92, ClothHz = 90, ClothQuality = 1,
	-- Templates live under OneFrame.Assets. No templates are required for the lab.
	Weapon = {
		Name = "", TwoHanded = true,
		-- The adapter's pivot is the sword model pivot. These offsets calibrate the
		-- temporary test sword; replace them per imported weapon, not in the engine.
		Grip = CFrame.new(0,0,-.35), OffhandGrip = CFrame.identity,
		Orientation = CFrame.identity,
		Length = 3.6, Base = .40, TipName = "Tip", BaseName = "Base",
		TrailStart = .12, TrailEnd = 1,
		Sheath = CFrame.new(-1.08,-.75,-.22)*CFrame.Angles(0,math.rad(171),0)*CFrame.Angles(math.rad(-18),0,0),
		-- Asymmetric chudan combat-ready guard instead of dead-center symmetric rest.
		Relaxed = {.24,.04,-1.08, 6,16,8, -8,-2,2,.04},
		Guard = {1.09,-.15,-1.55, -16,29,-24, -19,-4,4,.10},
		Run = {1.72,-.55,1.29, 156,-12,46, 9,-5,-3,.06},
		-- Named idle stance library (selectable by runtime state/posture).
		Stances = {
			Unarmed      = {1.35,-.72,-.25, 0,-8,0, 0,0,0,0},
			RelaxedSheathed = {1.25,-.68,-.32, 0,-6,0, -4,0,1,.02},
			CombatReady  = {.24,.04,-1.08, 6,16,8, -8,-2,2,.04},
			Focused      = {.38,.12,-1.24, 14,22,14, -14,-5,4,.10},
			PostCombat   = {.86,-.22,-.92, 42,-12,26, -12,-3,3,.06},
			LowEnergy    = {.62,-.44,-.86, 22,-24,18, -6,-10,3,.16},
		},
	},
	Cape = {
		Name = "", Offset = CFrame.new(0,.77,.52),
		-- Sequential unique bone names per imported chain. Axis +X lifts a downward chain toward -Z.
		Chains = {}, Rows = 6, Columns = 5, Length = 3.28, Width = 2.32,
		Gravity = 1, Stiffness = 12, Damping = .66, MaxLift = 1.59, MaxSide = .68,
	},
	World = {TerrainFine=true, FineRadius=122, PropScale=1, Weather=true, Fireflies=true, Scars=true},
	Settings = {
		Effects=true, Stiffness=19, Damping=.86, Lean=1, Speed=1, Curve=1, Inertia=1, Wind=5,
		WindAngle=125, Width=1, Lifetime=.155, Particles=1, Impulse=1, Blend=1, Quality=1,
		ShakeReduced=false, FlashReduced=false, EffectsReduced=false,
		Afterimages=true, Finishers=false, Hitstop=true,
		Joints=false, IK=false, Blade=false, Velocity=false, Bones=false, States=true,
	},
}

end,
["ReplicatedStorage/OneFrame/Console"]=function(script,require)
-- Developer console and input context. Loaded only in Studio.
local Input=game:GetService("UserInputService")
local Motion=require(script.Parent.Motion)
local E=require(script.Parent.Equipment)
local Console={}
Console.__index=Console
local RGB,V,UD,CF=Color3.fromRGB,Vector3.new,UDim2.fromOffset,CFrame.new
local dark,soft,white,muted,teal,amber=RGB(13,23,31),RGB(29,46,57),RGB(232,241,240),RGB(160,181,194),RGB(116,232,210),RGB(250,173,98)
local function make(kind,parent,props)
	local obj=Instance.new(kind)
	for k,v in props do obj[k]=v end
	obj.Parent=parent
	return obj
end
local function round(p,n) make("UICorner",p,{CornerRadius=UDim.new(0,n or 6)}) end
local function panel(parent,x,y,w,h,color)
	local p=make("Frame",parent,{Position=UD(x,y),Size=UD(w,h),BorderSizePixel=0,BackgroundColor3=color})
	round(p,8) return p
end
local function text(p,x,y,w,h,str,color,size)
	return make("TextLabel",p,{Text=str,Position=UD(x,y),Size=UD(w,h),TextSize=size or 13,TextColor3=color or white,
		TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,Font=Enum.Font.GothamMedium})
end
local function button(p,x,y,w,h,str,fn,col)
	local b=make("TextButton",p,{Position=UD(x,y),Size=UD(w,h),Text=str,Font=Enum.Font.GothamMedium,
		TextColor3=col or white,BackgroundColor3=soft,TextSize=13,BorderSizePixel=0})
	round(b,5)
	b.Activated:Connect(fn)
	return b
end
local params={
	{"Stiffness","Spring frequency",7,36,2},{"Damping","Damping ratio",.25,1,.05},{"Lean","Body lean",0,1.6,.1},
	{"Speed","Attack speed",.3,2,.1},{"Curve","Arc curvature",.5,1.5,.1},{"Blend","Joint response",.45,2,.1},
	{"Inertia","Cape inertia",0,2,.15},{"Wind","Wind strength",0,42,2},{"WindAngle","Wind bearing",0,360,15},
	{"Width","Ribbon width",.3,1.4,.1},{"Lifetime","Trail seconds",.055,.355,.025},{"Particles","Particle gain",0,2,.15},
	{"Impulse","Camera impulse",0,1.5,.1},{"Quality","Effects budget",0,1,.1}}
function Console.new(engine,link)
	local player=game.Players.LocalPlayer
	local gui=make("ScreenGui",player:WaitForChild("PlayerGui"),{Name="OF_MotionLab",ResetOnSpawn=false,DisplayOrder=15})
	local self=setmetatable({engine=engine,gui=gui,debug={},scrolls={},buttons={},clock=0},Console)
	local s=engine.settings
	local main=panel(gui,16,14,300,93,dark)
	local scale=make("UIScale",main,{Scale=1})
	self.scale=scale
	panel(main,14,14,4,20,teal)
	text(main,28,11,173,25,"ONE FRAME",white,17).Font=Enum.Font.GothamBold
	text(main,150,13,60,21,"R6   /   LAB",teal,11)
	local toggle=button(main,232,10,57,28,"F4   +",function() self:toggle() end,teal)
	self.toggleButton=toggle self.main=main
	self.status=text(main,15,42,272,21,"Binding rig…",white,14)
	self.info=text(main,15,65,272,19,"",muted,12)
	local body=panel(main,0,94,300,410,dark)
	body.Visible=false self.body=body
	local function tab(n,label)
		local page=make("ScrollingFrame",body,{Position=UD(12,47),Size=UD(278,354),CanvasSize=UD(0,0),
			BackgroundTransparency=1,ScrollBarThickness=3,ScrollBarImageColor3=teal,BorderSizePixel=0,Visible=n==1})
		self.scrolls[n]=page
		self.buttons[n]=button(body,12+(n-1)*93,7,88,31,label,function()
			for i,b in self.buttons do
				b.TextColor3=if n==i then teal else muted
				self.scrolls[i].Visible=i==n
			end
		end,n==1 and teal or muted)
		return page
	end
	local show,tune,view=tab(1,"Previews"),tab(2,"Tuning"),tab(3,"Inspect")
	show.CanvasSize=UD(0,387)
	for i,name in Motion.Order do
		button(show,((i-1)%3)*91,math.floor((i-1)/3)*35,86,30,name,function() engine.action(name,true) end,
			(name=="Heavy" or name=="Clash") and amber or white)
	end
	button(show,91,280,86,30,"Dash",function() engine.dash() end,teal)
	button(show,182,280,86,30,"Sprint",function() engine.sprint(not engine.sprinting) end,teal)
	text(show,2,323,270,20,"POSE PREVIEW   /   LOCAL ONLY",amber,11)
	for i,p in params do
		local y=(i-1)*36
		text(tune,3,y,141,31,p[2],white,13)
		local val=text(tune,172,y,63,31,"",teal,13)
		val.TextXAlignment=Enum.TextXAlignment.Center
		local function change(d)
			s[p[1]]=math.clamp(s[p[1]]+p[5]*d,p[3],p[4])
			val.Text=string.format(p[1]=="Lifetime" and "%.3f" or "%.2f",s[p[1]])
		end
		button(tune,142,y,31,30,"−",function() change(-1) end)
		button(tune,235,y,31,30,"+",function() change(1) end)
		change(0)
	end
	tune.CanvasSize=UD(0,#params*36)
	local switches={{"Effects","Preview effects"},{"Joints","Joint origins"},{"IK","Limb targets"},{"Blade","Tip path"},{"Velocity","Velocity and balance"},{"Bones","Cloth nodes"},{"States","Live state"},
		{"ShakeReduced","Reduce camera motion"},{"FlashReduced","Reduce flashes"},{"EffectsReduced","Reduce effects"},{"Afterimages","Afterimages"},{"Hitstop","Cosmetic hitstop"},{"Finishers","Finisher contrast"}}
	for i,p in switches do
		local y=(i-1)*35
		text(view,3,y,196,29,p[2],white,13)
		local b
		local function sync()
			b.Text=if s[p[1]] then "On" else "Off"
			b.TextColor3=if s[p[1]] then teal else muted
		end
		b=button(view,204,y,62,29,"",function() s[p[1]]=not s[p[1]] sync() end)
		sync()
	end
	view.CanvasSize=UD(0,#switches*35)
	local help=panel(gui,0,0,648,35,dark)
	help.AnchorPoint=Vector2.new(.5,1) help.Position=UDim2.new(.5,0,1,-16)
	self.help=help
	text(help,0,0,648,35,"LMB Light chain   R Strong   (dash+LMB) Dash attack   (parry+LMB) Riposte   1–4 Swings   E Thrust   Z Lunge   X Turn   C Air   B Sheathe",white,13).TextXAlignment=Enum.TextXAlignment.Center
	local input=make("InputContext",gui,{Name="MotionLab",Priority=50,Sink=false,Enabled=true})
	local function bind(name,keys,press,release)
		local act=make("InputAction",input,{Name=name,Type=Enum.InputActionType.Bool})
		for _,k in keys do make("InputBinding",act,{Name=k,KeyCode=Enum.KeyCode[k]}) end
		act.Pressed:Connect(function() if not Input:GetFocusedTextBox() then press() end end)
		if release then act.Released:Connect(release) end
	end
	bind("Inspect",{"F4"},function() self:toggle() end)
	self.instrument=require(script.Parent.Instrument).new(engine,gui,link)
	return self
end
function Console:toggle()
	self.body.Visible=not self.body.Visible
	self.engine.pilot:setSuspended(self.body.Visible)
	self.toggleButton.Text=if self.body.Visible then "F4   −" else "F4   +"
end
function Console:update(dt)
	self.instrument:update(dt)
	local r=self.engine
	local a=r.current
	local s=r.settings
	self.clock+=dt
	if self.clock>.1 then
		self.clock=0
		local vp=workspace.CurrentCamera.ViewportSize
		local scale=math.clamp(math.min((vp.Y-74)/510,(vp.X-34)/300),.88,1)
		self.scale.Scale=scale
		local height=math.clamp((self.gui.AbsoluteSize.Y-22)/scale-94,120,410)
		self.body.Size=UD(300,height)
		for _,page in self.scrolls do page.Size=UD(278,height-56) end
		self.toggleButton.Text=if Input.PreferredInput==Enum.PreferredInput.Touch then (self.body.Visible and "Close" or "Lab") else (self.body.Visible and "F4   −" or "F4   +")
		self.help.Visible=vp.X>675 and vp.Y>470 and (not self.body.Visible or vp.X>1300) and Input.PreferredInput==Enum.PreferredInput.KeyboardAndMouse
		self.status.Text=if not a then (r.bindingStatus and ("R6 bind failed: "..r.bindingStatus) or "Binding R6…") elseif s.States then string.format("%s    /    %s    ·    %s",a.mode or "Idle",a.state.move and a.state.move.name or (a.state.drawn and "Armed" or "Stowed"),a.state.phase) else "Studio preview"
		self.info.Text=if s.States and a and a.sim then string.format("S%02d   B%02d   E%02d   Δ%.3f    %d fps    %.1f ms",a.sim.active,a.sim.burst,a.sim.exertion,a.drift or 0,1/r.fx.frame,(r.stats.pose or 0)+(r.stats.render or 0)) else "F3    Metrics        F4    Controls"
	end
	local index=0
	local function dot(x,color,y)
		index+=1
		local p=self.debug[index]
		if not p then
			p=E.part("Marker",Vector3.one*.12,color,r.folder)
			p.Material=Enum.Material.Neon self.debug[index]=p
			local bead=Instance.new("SphereHandleAdornment")
			bead.Name="Target" bead.Adornee=p bead.AlwaysOnTop=true bead.ZIndex=2 bead.Radius=.067
			bead.Parent=p
		end
		p.Color=color p.Transparency=.09
		p.Target.Color3=color p.Target.Visible=y==nil
		if y and (x-y).Magnitude>.001 then
			p.Size=V(.044,.044,(x-y).Magnitude) p.CFrame=CFrame.lookAt((x+y)*.5,y)
		else p.Size=Vector3.one*.118 p.CFrame=CF(x) end
	end
	if a then
		local root=a.frame
		if s.Joints then for _,v in a.rig.origins do dot(v,amber) end end
		if s.IK then for k,v in a.rig.targets do dot(v,teal) end end
		if s.Velocity then
			dot(a.com,amber) dot(root.Position,white,root.Position+a.vel*.13)
			dot(a.pelvis,teal,a.pelvis+root.LookVector*1.5)
			for _,f in a.feet do if f.lock then dot(f.lock,amber,f.lock+f.n*.7) end end
			local sim=a.sim
			if sim then
				dot(sim.grip,amber,sim.grip+sim.angular*.075)
				dot(sim.center,white,sim.center+sim.linear*.08)
				dot(sim.pos,teal,sim.pos+sim.correction*5)
				if sim.contact then dot(sim.pos,amber,sim.pos+sim.normal) end
				if sim.lastEngagement>=0 and sim.clock-sim.lastEngagement<25 then
					dot(sim.lastPoint,amber)
					dot(sim.lastPoint,teal,sim.lastPoint+sim.lastNormal*1.5)
					dot(sim.lastPoint,white,sim.lastPoint+sim.lastImpulse*.17)
				end
			end
		end
		if s.Blade then for i,v in a.equip.samples do dot(v,teal,a.equip.samples[i+1]) end end
		if s.Bones then for _,v in a.cloth.points do dot(v,amber) end end
	end
	for i=index+1,#self.debug do self.debug[i].Transparency=1 self.debug[i].Target.Visible=false end
end
function Console:destroy() self.instrument:destroy() self.gui:Destroy() end
return Console

end,
["ReplicatedStorage/OneFrame/Contact"]=function(script,require)
-- Swept capsules with linearly interpolated endpoints over one fixed tick.
local C={}
local S=require(script.Parent.Simulation)
local D=require(script.Parent.Dynamics)
local T=require(script.Parent.Tuning)
local clamp=math.clamp
local function nearest(a,b,c,d)
	local u,v,w=b-a,d-c,a-c
	local x,y,z=u:Dot(u),u:Dot(v),v:Dot(v)
	local l,m=u:Dot(w),v:Dot(w)
	local det=x*z-y*y
	local k=if det>1e-7*x*z then clamp((y*m-z*l)/det,0,1) else 0
	local t=if z>1e-10 then clamp((m+y*k)/z,0,1) else 0
	k=if x>1e-10 then clamp((y*t-l)/x,0,1) else 0
	return a+u*k,c+v*t,k,t
end
function C.sweep(a,b,e,f,c,d,g,h,radius)
	local va,vb,vc,vd=e-a,f-b,g-c,h-d
	-- A convex combination of endpoint velocities cannot close faster than this.
	local bound=math.max((va-vc).Magnitude,(va-vd).Magnitude,(vb-vc).Magnitude,(vb-vd).Magnitude)
	local u=0
	for _=1,32 do
		local p,q,s,t=nearest(a+va*u,b+vb*u,c+vc*u,d+vd*u)
		local gap=(p-q).Magnitude-radius
		if gap<=.0002 then
			local relative=va:Lerp(vb,s)-vc:Lerp(vd,t)
			return {time=u,point=(p+q)*.5,normal=D.unit(p-q,D.unit(-relative,Vector3.yAxis)),
				u=s,v=t,relative=relative*T.Hz,depth=math.max(0,-gap)}
		end
		if bound<.00001 or gap>(1-u)*bound then return nil end
		u+=gap/bound
	end
	return nil
end
-- The same contact Jacobian is used for constrained inverse mass and response.
-- Sample in local space at impact to avoid subtracting large world coordinates.
local function columns(s,along,fraction)
	if s.fixed then return nil end
	local old=s.oldAim or s.aim
	local q=old:Lerp(s.aim,fraction)
	local carry=s.carry+((s.oldCarry or s.carry)-s.carry)*(1-fraction)
	local effort=s.engaged+((s.oldEngaged or s.engaged)-s.engaged)*(1-fraction)
	local frame=CFrame.Angles(0,s.yaw+D.wrap((s.oldYaw or s.yaw)-s.yaw)*(1-fraction),0)
	local dist=T.Pivot+T.Length*along
	local function point(aim)
		local grip,angle=S.localBlade(aim,carry,effort)
		return grip+angle.LookVector*dist
	end
	local function derivative(axis)
		local dq=axis*.002
		return frame:VectorToWorldSpace((point(q+dq)-point(q-dq))*250)
	end
	return {derivative(Vector3.xAxis),derivative(Vector3.yAxis),derivative(Vector3.zAxis)}
end
local function transpose(j,n)
	return Vector3.new(j[1]:Dot(n),j[2]:Dot(n),j[3]:Dot(n))
end
local function inverseMass(j,n)
	if not j then return 0 end
	local w=transpose(j,n)
	return 1/T.BodyMass+w:Dot(w)/T.Inertia
end
function C.check(a,b,old)
	if a.unembed or b.unembed then return nil end
	local radius=.19
	local c=C.sweep(a.oldBase,a.oldTip,a.base,a.tip,b.oldBase,b.oldTip,b.base,b.tip,radius)
	if not c and old then
		-- Hysteresis retains the episode at a tiny gap but cannot generate force.
		local p,q,u,v=nearest(a.base,a.tip,b.base,b.tip)
		if (p-q).Magnitude<=.223 then
			return {time=1,age=old.age+1,new=false,point=(p+q)*.5,normal=D.unit(p-q,old.normal),u=u,v=v,
				relative=Vector3.zero,depth=0,speed=0,slide=Vector3.zero,impulse=Vector3.zero,resting=true}
		end
	end
	if not c then return end
	c.age=old and old.age+1 or 1
	c.new=not old
	local p,q=nearest(a.base,a.tip,b.base,b.tip)
	if old and c.time==0 and (p-q).Magnitude>.223 and c.relative:Dot(c.normal)>=0 then return end
	if old and c.depth>radius-.001 then c.normal=old.normal end
	c.speed=math.max(0,-c.relative:Dot(c.normal))
	c.slide=c.relative-c.normal*c.relative:Dot(c.normal)
	c.impulse=Vector3.zero
	if c.speed<.001 then return c end
	c.jA=columns(a,c.u,c.time) c.jB=columns(b,c.v,c.time)
	local inv=inverseMass(c.jA,c.normal)+inverseMass(c.jB,c.normal)
	if inv<1e-6 then return c end
	local magnitude=math.min(18,c.speed*(c.new and 1.19 or 1)/inv)
	local tangent=Vector3.zero
	if c.slide.Magnitude>.001 then
		local u=c.slide.Unit
		local denom=inverseMass(c.jA,u)+inverseMass(c.jB,u)
		tangent=-u*math.min(magnitude*.24,c.slide.Magnitude/math.max(.001,denom))
	end
	c.impulse=c.normal*magnitude+tangent
	return c
end
function C.respond(a,point,impulse,normal,j,fraction)
	if a.fixed or impulse.Magnitude<.0001 then return end
	if not j then
		local u=clamp((point-a.base):Dot(a.rotation.LookVector)/T.Length,0,1)
		j=columns(a,u,1)
	end
	local previous=a.omega
	a.omega=D.limit(a.omega+D.limit(transpose(j,impulse)/T.Inertia,8),T.MaxOmega)
	-- Apply the velocity change for only the remaining part of this tick.
	-- World translation stays inside the next environment sweep.
	local residual=(1-(fraction or 1))/T.Hz
	if residual>0 then
		a.aim=(a.aim+(a.omega-previous)*residual):Max(T.MinAim):Min(T.MaxAim)
		S.geometry(a)
	end
	a.vel=D.limit(a.vel+impulse/T.BodyMass,112)
	a.angular=(Vector3.yAxis*(a.omega.X+a.turn)+a.rotation.RightVector*a.omega.Y)*T.Inertia
	a.impulse+=impulse
	a.contact=true
	a.stability=math.max(.16,a.stability-impulse.Magnitude*.009)
	a.lastEngagement=a.clock a.lastPoint=point a.lastNormal=normal or D.unit(impulse,Vector3.yAxis)
	a.lastImpulse=impulse
end
-- Stable traversal and a cell broad phase. Call only from the authoritative scheduler.
function C.tick(list,pairs)
	local cells={}
	local result={}
	for _,r in list do
		local a=r.s
		local key=(a.pos/16):Floor()
		for x=-1,1 do for y=-1,1 do for z=-1,1 do
			local group=cells[key+Vector3.new(x,y,z)]
			if not group then continue end
			for _,other in group do
				local b=other.s
				if (a.pos-b.pos).Magnitude>15 then continue end
				local id=math.min(r.player.UserId,other.player.UserId).."/"..math.max(r.player.UserId,other.player.UserId)
				local c=C.check(a,b,pairs[id])
				if not c then continue end
				result[id]=c
				if c.impulse.Magnitude>.0001 then
					C.respond(a,c.point,c.impulse,c.normal,c.jA,c.time)
					C.respond(b,c.point,-c.impulse,-c.normal,c.jB,c.time)
					a.normal=c.normal b.normal=-c.normal
				end
			end
		end end end
		if not cells[key] then cells[key]={} end
		table.insert(cells[key],r)
	end
	return result
end
return C
end,
["ReplicatedStorage/OneFrame/Dynamics"]=function(script,require)
-- Exact homogeneous spring solution for a held goal. Scalar and Vector3.
local D = {}
local exp, sin, cos, sqrt = math.exp, math.sin, math.cos, math.sqrt
function D.step(x,v,goal,w,z,dt)
	local d=x-goal
	local b=v+d*(z*w)
	local e=exp(-z*w*dt)
	local c,s
	if z>=.99999 then
		c,s=1,dt
		e=exp(-w*dt)
		b=v+d*w
		z=1
	else
		local h=w*sqrt(1-z*z)
		c,s=cos(h*dt),sin(h*dt)/h
	end
	return goal+(d*c+b*s)*e,(v*c-(v*(z*w)+d*(w*w))*s)*e
end
function D.spring(x)
	return {x=x,v=x*0}
end
function D.drive(s,target,w,z,dt)
	s.x,s.v=D.step(s.x,s.v,target,w,z,dt)
	return s.x
end
function D.ease(x)
	x=math.clamp(x,0,1)
	return x*x*(3-2*x)
end
-- Explosive sword acceleration: rapid launch into contact, crisp deceleration into zanshin.
function D.snapEase(x)
	x=math.clamp(x,0,1)
	return 1-(1-x)^3.2
end
-- Weighted deceleration for deliberate sheathing, heavy recoveries, and breathing settles.
function D.settle(x)
	x=math.clamp(x,0,1)
	return 1-(1-x)^2.2
end
function D.unit(v,default)
	return if v.Magnitude<.00001 then default else v.Unit
end
function D.limit(v,n)
	return if v.Magnitude>n then v.Unit*n else v
end
function D.alpha(rate,dt)
	return 1-exp(-rate*dt)
end
function D.wrap(r)
	return math.atan2(sin(r),cos(r))
end
-- Minimum-twist rotation from the anatomical down axis. Use shortest-arc
-- quaternion interpolation (CFrame:Lerp) only for local blends, never for spins.
function D.aim(dir,limit)
	local down=-Vector3.yAxis
	local n=D.unit(dir,down)
	local axis=down:Cross(n)
	local angle=math.acos(math.clamp(-n.Y,-1,1))
	return CFrame.fromAxisAngle(D.unit(axis,Vector3.xAxis),math.min(angle,limit))
end
function D.closest(a,b,c,d)
	local u,v,r=b-a,d-c,a-c
	local uu,vv,uv=u:Dot(u),v:Dot(v),u:Dot(v)
	local ur,vr=u:Dot(r),v:Dot(r)
	local denom=uu*vv-uv*uv
	local s=if denom>1e-6 then math.clamp((uv*vr-vv*ur)/denom,0,1) else 0
	local t=math.clamp((uv*s+vr)/math.max(vv,1e-6),0,1)
	s=math.clamp((uv*t-ur)/math.max(uu,1e-6),0,1)
	return (a+u*s+c+v*t)*.5,(a+u*s-c-v*t).Magnitude
end
return D

end,
["ReplicatedStorage/OneFrame/Equipment"]=function(script,require)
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


end,
["ReplicatedStorage/OneFrame/FX"]=function(script,require)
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
end,
["ReplicatedStorage/OneFrame/Flight"]=function(script,require)
-- ONE FRAME | Flight state machine (pure, deterministic, headless-testable).
-- Server-authoritative: identical code runs in Simulation.step (server) and client prediction.
-- No physics forces; velocity is authored. Bank/pitch are packed by Protocol for every client.
-- Phases: 0 none | 1 takeoff | 2 cruise | 3 hover | 4 landing.
local T=require(script.Parent.Tuning)
local D=require(script.Parent.Dynamics)
local F={}
F.Phase={None=0,Takeoff=1,Cruise=2,Hover=3,Landing=4}
local V=Vector3.new
local Z=Vector3.zero
local clamp=math.clamp
local function planar(v) return V(v.X,0,v.Z) end

function F.init(s)
	s.flightPhase=0 s.flightBank=0 s.flightPitch=0 s.flightAlt=s.pos.Y
	s.flightBoost=0 s.flightClock=0 s.flightLock=0
end
function F.airborne(s) return s.flightPhase>0 end
function F.beginLanding(s)
	if s.flightPhase>0 and s.flightPhase~=4 then s.flightPhase=4 s.flightClock=0 end
end
function F.abort(s)
	s.flightPhase=0 s.flight=false s.flightBoost=0 s.flightBank=0 s.flightPitch=0 s.flightClock=0
end
function F.touchdown(s)
	s.flightPhase=0 s.flight=false s.flightBoost=0 s.flightClock=0 s.flightBank=0 s.flightPitch=0
end
function F.edge(s,i)
	local want=i.fly==true
	if s.flightLock==1 and s.exertion>=T.FlyRecover then s.flightLock=0 end
	if want and s.flightPhase==0 then
		if s.flightLock==0 and s.exertion>=T.FlyMin then
			s.flightPhase=if s.ground then 1 else 2
			s.flightClock=0 s.flightAlt=s.pos.Y
			s.exertion=math.max(0,s.exertion-T.FlyTakeoffCost)
		end
	elseif not want and s.flightPhase>0 then
		F.beginLanding(s)
	end
	s.flight=s.flightPhase>0
end
function F.drain(s)
	local ph=s.flightPhase
	if ph==2 then return T.FlyDrain+s.flightBoost*T.FlyBoostDrain end
	if ph==3 then return T.FlyHoverDrain end
	return 0
end
function F.step(s,i,h,v,gd,drive)
	local ph=s.flightPhase
	s.flightClock+=1
	if s.exertion<=0 and ph>0 and ph~=4 then F.beginLanding(s) s.flightLock=1 ph=4 end
	local heading=planar(i.move or Z)
	if heading.Magnitude>1 then heading=heading.Unit end
	local up=clamp(i.up or 0,-1,1)
	local boostT=(i.sprint==true and ph==2) and 1 or 0
	s.flightBoost+=(boostT-s.flightBoost)*math.min(1,T.FlyBoostRate*h)
	local hxz=planar(v)
	local speed=hxz.Magnitude
	local vy=v.Y
	if ph==1 then
		local u=clamp(s.flightClock*h/T.FlyTakeoff,0,1)
		vy=T.FlyRise*(math.pi/2)*math.sin(math.pi*u)+up*T.FlyVert*u
		hxz+=D.limit(heading*T.FlySpeed*.5-hxz,T.FlyAccel*drive*h)
		if u>=1 then
			s.flightPhase=if heading.Magnitude<.1 and up==0 then 3 else 2
			s.flightClock=0 s.flightAlt=s.pos.Y
		end
	elseif ph==2 then
		local target=T.FlySpeed+(T.FlyBoostSpeed-T.FlySpeed)*s.flightBoost
		local rate=if heading.Magnitude<.1 then T.FlyBrake else T.FlyAccel
		hxz+=D.limit(heading*target-hxz,rate*drive*h)
		if up~=0 then vy=up*T.FlyVert s.flightAlt=s.pos.Y
		else vy=clamp((s.flightAlt-s.pos.Y)*2.4,-7,7) end
		if heading.Magnitude<.1 and up==0 and speed<2.5 then
			s.flightPhase=3 s.flightClock=0 s.flightAlt=s.pos.Y
		end
	elseif ph==3 then
		hxz+=D.limit(-hxz,T.FlyHoverRate*6*drive*h)
		vy=clamp((s.flightAlt-s.pos.Y)*2.6,-6,6)
		if heading.Magnitude>.1 or up~=0 then s.flightPhase=2 s.flightClock=0 end
	elseif ph==4 then
		hxz+=D.limit(heading*T.FlySpeed*.35-hxz,T.FlyBrake*drive*h)
		local dist=gd or 80
		vy=-math.min(T.FlyLandRate,3+dist*1.1)
		if dist<T.FlyFlare then vy=-math.max(2.5,dist*1.4) end
	end
	if s.pos.Y>=T.FlyCeiling and vy>0 then vy=0 end
	local bankT=clamp(s.turn*T.FlyBankGain*(speed/T.FlySpeed),-T.FlyBankMax,T.FlyBankMax)
	s.flightBank+=(bankT-s.flightBank)*math.min(1,T.FlyBankRate*h)
	local pitchT=clamp(vy*T.FlyPitchGain,-T.FlyPitchMax,T.FlyPitchMax)
	s.flightPitch+=(pitchT-s.flightPitch)*math.min(1,T.FlyBankRate*h)
	return hxz+V(0,vy,0)
end
return F

end,
["ReplicatedStorage/OneFrame/Instrument"]=function(script,require)
-- Studio diagnostics for the six native R6 motors.
local RunService = game:GetService("RunService")
local Input = game:GetService("UserInputService")

local Instrument = {}
Instrument.__index = Instrument

local RGB = Color3.fromRGB
local Dark, Card = RGB(13, 23, 31), RGB(25, 41, 51)
local Ink, Muted = RGB(232, 241, 240), RGB(160, 181, 194)
local Teal, Amber = RGB(116, 232, 210), RGB(250, 173, 98)
local Width, Height = 368, 384
local Interval = 0.1
local Dash = "—"
local Motion = require(script.Parent.Motion)
local OwnerRows = {
	{"Body", "Torso"}, {"RF", "R leg"}, {"R", "R arm"},
	{"Head", "Head"}, {"LF", "L leg"}, {"L", "L arm"},
}

local function make(kind, parent, properties)
	local instance = Instance.new(kind)
	for property, value in properties do
		instance[property] = value
	end
	instance.Parent = parent
	return instance
end

local function corners(parent, radius)
	make("UICorner", parent, {CornerRadius = UDim.new(0, radius)})
end

local function card(parent, y, height)
	local frame = make("Frame", parent, {
		Position = UDim2.fromOffset(9, y), Size = UDim2.fromOffset(Width - 18, height),
		BackgroundColor3 = Card, BorderSizePixel = 0,
	})
	corners(frame, 6)
	return frame
end

local function label(parent, x, y, width, value, color, size, mono)
	return make("TextLabel", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, 18),
		Text = value, TextColor3 = color or Ink, TextSize = size or 12,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		Font = if mono then Enum.Font.Code else Enum.Font.GothamMedium, BackgroundTransparency = 1,
	})
end

local function number(value, format)
	return if value == nil then Dash else string.format(format, value)
end

local function vector(value)
	return if value then string.format("%+.2f  %+.2f  %+.2f", value.X, value.Y, value.Z) else Dash
end

local function readLeg(rig, feet, key, forward, up)
	local joint = rig.j[key]
	local part = joint and joint.Part1
	local foot = feet[key]
	if not part then
		return nil, nil
	end
	local frame = part.CFrame
	local leg = -frame.UpVector
	local pitch = math.deg(math.atan2(leg:Dot(forward), -leg:Dot(up)))
	local drift
	if foot.stance and foot.lock and rig.clearance[key] then
		local normal = foot.n
		local sole = frame:PointToWorldSpace(Vector3.new(0, -part.Size.Y * 0.5, 0))
		local contact = sole - normal * rig.clearance[key]
		local offset = contact - foot.lock
		drift = (offset - normal * offset:Dot(normal)).Magnitude
	end
	return pitch, drift
end

function Instrument:_reset()
	self.splitPeak = nil
	self.driftPeak = nil
	self.ratePeak = nil
	self.netPeak = nil
	self.steadyTime = 0
	self.clock = Interval
end

function Instrument.new(engine, screenGui, link)
	local self = setmetatable({engine = engine, connections = {}}, Instrument)
	if not RunService:IsStudio() then
		return self
	end

	local panel = make("Frame", screenGui, {
		Name = "OF_Instrument", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 14),
		Size = UDim2.fromOffset(Width, Height), BackgroundColor3 = Dark, BorderSizePixel = 0, Visible = false,
	})
	corners(panel, 8)
	self.panel = panel
	self.scale = make("UIScale", panel, {Scale = 1})
	local accent = make("Frame", panel, {
		Position = UDim2.fromOffset(13, 13), Size = UDim2.fromOffset(4, 17),
		BackgroundColor3 = Teal, BorderSizePixel = 0,
	})
	corners(accent, 2)
	label(panel, 24, 12, 206, "Motion diagnostics", Ink, 16).Font = Enum.Font.GothamBold
	label(panel, 237, 12, 28, "F3", Teal, 12, true)
	local reset = make("TextButton", panel, {
		Name = "ResetPeaks", Position = UDim2.fromOffset(269, 9), Size = UDim2.fromOffset(87, 24),
		Text = "Reset peaks", TextColor3 = Teal, TextSize = 11, Font = Enum.Font.GothamMedium,
		BackgroundColor3 = Card, BorderSizePixel = 0,
	})
	corners(reset, 5)
	self.status = label(panel, 24, 33, 330, "Waiting for R6…", Muted, 11)

	local feet = card(panel, 54, 103)
	label(feet, 11, 5, 320, "Foot contact & sprint", Teal, 13)
	label(feet, 11, 25, 64, "Leg", Muted, 11)
	label(feet, 84, 25, 85, "Phase", Muted, 11)
	label(feet, 175, 25, 82, "Drift · st", Muted, 11)
	label(feet, 275, 25, 65, "Pitch · °", Muted, 11)
	self.legs = {}
	for index, name in {"Right leg", "Left leg"} do
		local y = 43 + (index - 1) * 17
		label(feet, 11, y, 64, name)
		self.legs[index] = {
			phase = label(feet, 84, y, 85, Dash),
			drift = label(feet, 175, y, 82, Dash, Ink, 12, true),
			pitch = label(feet, 275, y, 65, Dash, Ink, 12, true),
		}
	end
	self.split = label(feet, 11, 81, 218, Dash, Amber, 11)
	self.peakDrift = label(feet, 227, 81, 113, Dash, Amber, 11)

	local motors = card(panel, 164, 66)
	label(motors, 11, 5, 320, "Motor ownership", Teal, 13)
	self.owners = {}
	for index, joint in OwnerRows do
		local x = 11 + (index - 1) % 3 * 112
		local y = 23 + math.floor((index - 1) / 3) * 18
		self.owners[joint[1]] = label(motors, x, y, 108, joint[2] .. "  " .. Dash, Ink, 11)
	end

	local balance = card(panel, 237, 91)
	label(balance, 11, 5, 328, "Pelvis & support", Teal, 13)
	label(balance, 11, 23, 152, "Pelvis · world st", Muted, 11)
	label(balance, 176, 23, 162, "Center of mass · world st", Muted, 11)
	self.pelvis = label(balance, 11, 39, 156, Dash, Ink, 12, true)
	self.com = label(balance, 176, 39, 163, Dash, Ink, 12, true)
	self.support = label(balance, 11, 56, 328, Dash)
	self.rate = label(balance, 11, 72, 159, Dash, Amber, 11)
	self.net = label(balance, 176, 72, 163, Dash, Ink, 11)

	local contact = card(panel, 335, 42)
	label(contact, 11, 4, 78, "Swing preset", Muted, 11)
	label(contact, 135, 4, 204, "Last contact impulse", Muted, 11)
	self.active = label(contact, 11, 20, 120, Dash)
	self.impulse = label(contact, 135, 20, 205, Dash, Ink, 12, true)

	self:_reset()
	table.insert(self.connections, link(reset.Activated, function()
		self:_reset()
	end))
	table.insert(self.connections, link(Input.InputBegan, function(input, processed)
		if input.KeyCode ~= Enum.KeyCode.F3 or processed or Input:GetFocusedTextBox() then
			return
		end
		panel.Visible = not panel.Visible
		self.clock = Interval
		self.steadyTime = 0
	end))
	return self
end

function Instrument:update(dt)
	local panel = self.panel
	if not panel or not panel.Visible then
		return
	end

	local actor = self.engine.current
	local rig, sim, rf, lf, rd, ld
	local support = 0
	local rate, net
	if actor ~= self.actor then
		self.actor = actor
		self:_reset()
	end
	if actor then
		rig = actor.rig
		sim = actor.sim
		local up = actor.groundN or Vector3.yAxis
		local forward = actor.frame.LookVector
		local along = forward - up * forward:Dot(up)
		if along.Magnitude > 0.0001 then
			forward = along.Unit
		end
		rf, rd = readLeg(rig, actor.feet, "RF", forward, up)
		lf, ld = readLeg(rig, actor.feet, "LF", forward, up)
		support = (if rd then 1 else 0) + (if ld then 1 else 0)
		if support > 0 then
			self.driftPeak = math.max(self.driftPeak or 0, rd or 0, ld or 0)
		end
		local steady = actor.mode == "Sprint" and actor.floor and actor.sprint >= 0.86
			and actor.dash < 0.11 and actor.brake < 0.15 and math.abs(actor.turn) < 0.9
		self.steadyTime = if steady then self.steadyTime + dt else 0
		if self.steadyTime >= 0.16 and rf and lf then
			local split = math.abs((rf - lf + 180) % 360 - 180)
			self.splitPeak = math.max(self.splitPeak or 0, split)
		end
		rate, net = rig.peakRate, actor.error
		if rate then
			self.ratePeak = math.max(self.ratePeak or 0, rate)
		end
		if net then
			self.netPeak = math.max(self.netPeak or 0, net)
		end
	end

	self.clock += dt
	if self.clock < Interval then
		return
	end
	self.clock %= Interval
	local size = panel.Parent.AbsoluteSize
	self.scale.Scale = math.clamp(math.min((size.X - 32) / Width, (size.Y - 28) / Height), 0.55, 1)
	self.status.Text = if actor then string.format("R6   ·   %s   ·   %.1f st/s", actor.mode, actor.speed * rig.scale) elseif self.engine.bindingStatus then "R6 bind failed: " .. self.engine.bindingStatus else "Waiting for R6…"
	local right, left = self.legs[1], self.legs[2]
	right.phase.Text = if actor then actor.feet.RF.phase else Dash
	left.phase.Text = if actor then actor.feet.LF.phase else Dash
	right.drift.Text, left.drift.Text = number(rd, "%.3f"), number(ld, "%.3f")
	right.pitch.Text, left.pitch.Text = number(rf, "%+.1f"), number(lf, "%+.1f")
	self.split.Text = "Peak steady split  " .. number(self.splitPeak, "%.1f°")
	self.peakDrift.Text = "Peak drift  " .. number(self.driftPeak, "%.3f st")
	for _, entry in OwnerRows do
		self.owners[entry[1]].Text = entry[2] .. "  " .. (if rig then rig.owners[entry[1]] or Dash else Dash)
	end
	self.pelvis.Text = vector(actor and actor.pelvis)
	self.com.Text = vector(actor and actor.com)
	self.support.Text = if support > 0 then string.format("Support  %d planted  ·  %s outside", support, number(actor.balance, "%.3f st")) else "Support  ·  " .. (if actor then "no planted feet" else Dash)
	self.rate.Text = "Rate  " .. number(rate, "%.0f") .. " / " .. number(self.ratePeak, "%.0f°/s peak")
	self.net.Text = "Net  " .. number(net, "%.3f") .. " / " .. number(self.netPeak, "%.3f st peak")
	self.active.Text = if sim then (Motion.AttackOrder[sim.attackId] or Motion.AttackOrder[sim.lastAttackId] or "Ready") else Dash
	self.impulse.Text = if sim and sim.lastEngagement >= 0 then vector(sim.lastImpulse) else Dash
end

function Instrument:destroy()
	for _, connection in self.connections do
		connection:Disconnect()
	end
	table.clear(self.connections)
	if self.panel then
		self.panel:Destroy()
		self.panel = nil
	end
	self.actor = nil
end

return Instrument
end,
["ReplicatedStorage/OneFrame/Locomotion"]=function(script,require)
-- One world-space pose pass. Contacts are solved before the pelvis, then FK and analytic IK.
local D=require(script.Parent.Dynamics)
local B=require(script.Parent.Combat)
local T=require(script.Parent.Tuning)
local S=require(script.Parent.Simulation)
local E=require(script.Parent.Equipment)
local L={}
local V,CF,A=Vector3.new,CFrame.new,CFrame.Angles
local Y,Z=Vector3.yAxis,Vector3.zero
local clamp,pi,sin,cos,abs,sqrt=math.clamp,math.pi,math.sin,math.cos,math.abs,math.sqrt
local function flat(v) return V(v.X,0,v.Z) end
local function angles(v) return A(v.X,v.Y,v.Z) end
local function frameAt(p,look,n)
	local side=D.unit(look:Cross(n),Vector3.xAxis)
	return CFrame.fromMatrix(p,side,n)
end
local function foot(side)
	return {side=side,n=Y,age=0,phase="Contact",stance=false}
end
function L.init(a)
	local r=a.rig
	a.feet={RF=foot(1),LF=foot(-1)}
	a.params=S.world(r.model)
	a.vel=Z a.acc=Z a.phase=0 a.groundN=Y a.com=r.root.Position a.distance=100
	a.legFwd={RF=T.LegFwd,LF=T.LegFwd}
	a.armFwd={R=0,L=0}
	a.free=0 a.carry=1 a.bob=0 a.reach=0 a.slack=0 a.flightW=0
	a.speed=0 a.sprint=0 a.walk=0 a.dash=0 a.land=0 a.air=0 a.brake=0 a.angular=0 a.turn=0
	a.floor=true a.mode="Idle" a.stepCount=0 a.corrected=0 a.clock=0
	a.tilt=D.spring(0) a.sink=D.spring(0) a.brace=D.spring(0)
	a.solves={} a.past=r.root.CFrame a.frame=a.past
end
local function cast(a,position)
	local s=a.rig.scale
	return workspace:Raycast(position+Y*1.27*s,-Y*2.68*s,a.params)
end
local function groundAt(a,at,look)
	local hit=cast(a,at)
	if hit and hit.Normal.Y>.52 then return frameAt(hit.Position,look,hit.Normal),hit end
	return frameAt(at,look,Y)
end
local function lock(a,f,cf,hit)
	if not f.stance and f.cf and a.speed>1 and a.settings.Effects then a.fx:foot(hit,a.vel,.38+.37*a.sprint) end
	f.lock=cf.Position f.plant=cf f.cf=cf f.stance=true f.n=cf.UpVector f.phase="Contact" f.age=0
	f.pivot=nil f.swing=nil f.launch=nil
	a.stepCount+=1
end
local function lift(f)
	f.stance=false f.lock=nil f.plant=nil f.swing=f.cf f.age=0
end
-- The leg is a two-stud rigid lever. Define the swing by the direction of that
-- lever, not by independently scaling height and travel near the passing pose.
local function hermite(p,q,m,n,u)
	local v=1-u
	return p+(q-p)*u*u*(3-2*u)+u*v*(m*v-n*u)
end
-- Body height through one step, p=0 at footfall. Fast drop into the loaded leg,
-- a slower drive back up, then an accelerating fall into the next footfall.
local function weightCurve(p,down,up)
	if p<.2 then return -down*sin(p/.2*pi*.5) end
	if p<.7 then return -down+(down+up)*D.ease((p-.2)/.5) end
	local u=(p-.7)/.3
	return up*(1-u*u)
end
local function mix(x,y,t) return x+(y-x)*t end
local function sprintArc(w,lead,cycle,side,phase)
	local radius=2.02
	local edge=math.asin(lead/radius)
	local vary=1+.045*side*sin(2*pi*phase)+.03*sin(4*pi*phase)
	local recoil=-math.rad(T.RearSwing)*vary
	local reach=math.rad(T.FrontSwing)*(1-.04*side*sin(2*pi*phase)+.03*cos(4*pi*phase))
	local rate=-(cycle-2*lead)/(radius*math.cos(edge))
	local pitch
	-- Leave the planted arc with matched ground velocity. A longer rear kick
	-- carries into a quick pass and the lead leg opens before the foot descends.
	if w<.205 then
		pitch=hermite(-edge,recoil,rate*.205,0,w/.205)
	elseif w<.815 then
		pitch=hermite(recoil,reach,0,0,(w-.205)/.61)
	else
		pitch=hermite(reach,edge,0,rate*.185,(w-.815)/.185)
	end
	local lift=radius*(1-math.cos(pitch))
	local clear=D.ease(math.min(w,1-w)/.12)
	return radius*math.sin(pitch),clear*(lift+.11)
end
local function place(a,k,f,root,b,dt,loc,velocity,reset)
	local r,s=a.rig,a.rig.scale
	local side=f.side
	local u=(a.phase+(side==1 and 0 or .5))%1
	local stride=a.stride
	local duty=math.min(.49,mix(T.WalkLead,T.SprintLead,a.sprint)/stride)
	local walk,run=a.walk,a.sprint
	local air,dash=a.air,a.dash
	local walkFwd=mix(-T.WalkLegBack,T.WalkLegFwd,.5+.5*cos(2*pi*u))
	local runFwd=mix(-T.LegBack,T.LegFwd,.5+.5*cos(2*pi*u))
	local fwd=mix(walkFwd,runFwd,a.sprint)
	a.legFwd[side==1 and "RF" or "LF"]=fwd
	local pad=V(side*(.60-.115*walk+.115*b.weight),0,side*(.21-.21*walk)-fwd)
	if side==-1 then pad+=b.step*(1-walk) end
	local facing=(root.Rotation*A(0,-side*(.16-.12*walk),0)).LookVector
	local rest=root*(pad*s)-Y*r.high
	local target=rest
	local pitch=0
	local height=0
	local driven=a.sim and a.sim.arms[side==1 and 3 or 4] or Z
	local activeLeg=driven.Magnitude>.06
	local moving=a.floor and a.speed>1.15 and dash<.11 and not activeLeg and not (a.sim and a.sim.cool>.08)
	local touch=moving and u<duty
	if u<.075 or not moving or (f.u and u<f.u) then f.early=nil end
	f.u=u
	local lead=stride*duty
	f.age+=dt
	if reset or not f.cf then
		f.cf=nil
		local cf,hit=groundAt(a,rest,facing)
		lock(a,f,cf,hit)
	end
	if not a.floor or dash>.11 or activeLeg then
		if f.stance or f.pivot or (f.phase~="Flight" and f.phase~="Travel" and f.phase~="Reach") then lift(f) f.launch=root.Position end
		f.pivot=nil
		if activeLeg then
			target=rest+root:VectorToWorldSpace(driven)*s
			height=.72*math.min(1,driven.Magnitude)
			f.phase="Reach"
		elseif dash>.11 then
			local d=if a.sim then a.sim.dir else velocity
			local sign=if abs(loc.X)>.3 then (loc.X*side>0 and 1 or -1) else side
			local split=if sign>0 then .77 else -1.02
			target=rest+flat(d)*s*split*dash
			height=(.13+.24*(sign<0 and 1 or 0))*dash
			pitch=sign<0 and -.48*dash or .1*dash
			f.phase="Travel"
		elseif a.flightW>.5 and a.sim and a.sim.flightPhase>0 then
			local sr=math.clamp(a.speed/26,0,1)
			target=rest+root.LookVector*(-.55-.35*sr)*s+Y*(.3+.18*math.sin(a.clock*3+side))*s
			height=.3+.25*sr
			pitch=-.5-.3*sr
			f.phase="Flight"
		else
			local rise=clamp((a.vel.Y+25)/54,0,1)
			local leadFoot=side==-1
			height=if leadFoot then .43+.62*rise else .21+.13*rise
			pitch=if leadFoot then -.24 else -.78
			target=rest+root.LookVector*(leadFoot and 1.02 or -.89)*s
			local heightOverGround=if a.hitGround then root.Y-a.hitGround.Position.Y-r.high else 2
			local settle=if a.vel.Y<0 then D.ease(heightOverGround/1.18) else 1
			height*=settle pitch*=settle target=rest:Lerp(target,settle)
			f.phase="Flight"
		end
	elseif moving then
		f.pivot=nil
		local rel=flat((root*V(side*.45*s,0,-fwd*s))-f.cf:PointToWorldSpace(V(0,0,0)))
		if touch and f.stance and rel.Magnitude>1.19*s then f.early=u a.corrected+=1 end
		if f.early then touch=false end
		if f.stance and not touch then
			lift(f)
			f.residual=f.cf.Position-(rest-velocity*lead*s)
			f.residual=D.limit(f.residual,.12*s)
			if not a.firstStep then f.swing=nil else f.launch=root.Position end
		end
		if touch then
			if not f.stance then
				local cf,hit=groundAt(a,rest+velocity*((lead-2*stride*u)*s),facing)
				lock(a,f,cf,hit)
			end
			f.phase=if u<.035 then "Contact" elseif u<duty*.69 then "Load" else "Push"
		else
			local start=f.early or duty
			local w=clamp((u-start)/(1-start),0,1)
			-- Peaks late so the foot hangs, then comes down hard.
			local liftCurve=math.max(0,sin(pi*w^T.Hang))^1.2
			local rear=sin(2*pi*w)*liftCurve
			local travel=lead*(2*D.ease(w)-1)-rear*(.42+.40*run)
			local heightWalk=liftCurve*mix(T.WalkLift,T.SprintLift,run)*(1+.14*rear)
			local swing=D.ease(run)*D.ease((abs(loc.Z)-.18)/.64)
			if swing>.001 then
				local open,liftY=sprintArc(w,lead,2*stride,side,a.phase)
				travel+=(open-travel)*swing
				heightWalk+=(liftY-heightWalk)*swing
			end
			local bias=if f.residual then D.limit(f.residual,1.12*s)*(1-D.ease(w*2.4)) else Z
			target=rest+velocity*travel*s+bias
			height=heightWalk
			pitch=liftCurve*(-T.Knee-.55*run)*clamp(1.74-w*2,-.28,1)
			f.phase=w<.79 and "Swing" or "Land"
		end
	else
		local residual=(rest-f.cf.Position)
		local other=if side==1 then a.feet.LF else a.feet.RF
		if not f.stance and not f.pivot then
			if f.phase=="Flight" or reset then
				local cf,hit=groundAt(a,rest,facing)
				lock(a,f,cf,hit)
			else f.pivot=f.cf f.age=0 end
		end
		local far=flat(residual).Magnitude>.26*s or abs(residual.Y)>.38*s or f.cf.LookVector:Dot(facing)<.916
		if far and f.stance and (other.stance or flat(residual).Magnitude>1.09*s) then
			lift(f) f.pivot=f.cf
			a.corrected+=1
		end
		if f.pivot then
			local w=clamp(f.age/(b.weight>.18 and .106 or .155),0,1)
			local cf,hit=groundAt(a,rest,facing)
			f.cf=f.pivot:Lerp(cf,D.ease(w))+Y*(sin(pi*w)*.20*s)
			f.phase="Pivot"
			if w>=1 then lock(a,f,cf,hit) end
			return f.cf
		end
		f.phase="Brace"
	end
	if f.stance then return f.plant end
	local cf=if a.floor then groundAt(a,target,facing) else frameAt(target,facing,Y)
	local travel=cf*A(pitch,0,0)+Y*(height*s)
	if f.swing and f.age<.105 then
		local displacement=if f.phase=="Flight" or f.phase=="Travel" or f.phase=="Swing" then root.Position-(f.launch or root.Position) else Z
		travel=(f.swing+displacement):Lerp(travel,D.ease(f.age/.105))
	end
	f.cf=travel
	return travel
end
local function balance(a,hips,chest)
	local r=a.rig
	a.com=hips.Position*.36+chest.Position*.39+r.goals.Head.Position*.10+(r.goals.R.Position+r.goals.L.Position)*.075
	a.drift=0 a.planted=0 a.pelvis=hips.Position
	local p,q
	for k,f in a.feet do
		if f.stance and f.lock then
			local part=r.j[k].Part1
			local sole=r.goals[k]*V(0,-part.Size.Y*.5,0)-f.n*r.clearance[k]
			a.drift=math.max(a.drift,(sole-f.lock).Magnitude)
			a.planted+=1
			if p then q=f.lock else p=f.lock end
		end
	end
	local nearest=p
	if p and q then
		local d=flat(q-p)
		nearest=p+d*clamp(flat(a.com-p):Dot(d)/math.max(.001,d:Dot(d)),0,1)
	end
	a.balance=nearest and math.max(0,flat(nearest-a.com).Magnitude-.43*r.scale) or -1
end
function L.update(a,dt,stamp)
	local r,s,root=a.rig,a.rig.scale,a.frame
	local sim=a.sim
	local delta=root.Position-a.past.Position
	local reset=delta.Magnitude>math.max(4,dt*100) or a.clock==0
	a.clock+=dt
	local prev=a.vel
	local vel=if sim then sim.vel elseif reset then Z else D.limit(delta/dt,65)
	a.vel=vel
	a.acc=a.acc:Lerp(D.limit((vel-prev)/dt,135),D.alpha(21,dt))
	a.turn=if sim then sim.turn else clamp(select(2,a.past:ToObjectSpace(root):ToOrientation())/dt,-10,10)
	a.past=root
	local speed=flat(vel).Magnitude/s
	local course=D.unit(flat(vel),root.LookVector)
	local loc=root:VectorToObjectSpace(course)
	local hit=cast(a,root.Position-Y*r.high)
	a.hitGround=hit
	a.groundN=hit and hit.Normal or Y
	local floor=if sim then sim.ground else hit~=nil
	if floor and not a.floor and a.settings.Effects and hit and not a.v then a.fx:land(hit,.74,vel) end
	a.floor=floor
	a.land=if sim then sim.land else 0
	local air=D.drive(a.brace,if floor then 0 else 1,33,1,dt)
	a.air=air
	local flightW=D.drive(a.flightW,if sim and sim.flightPhase>0 then 1 else 0,9,1,dt)
	a.flightW=flightW
	local dash=if sim and sim.stepLeft>0 then 1 elseif sim and sim.cool>.1 and a.dash>.055 then D.ease((speed-1)/27) else 0
	a.dash+= (dash-a.dash)*D.alpha(dash>0 and 55 or 29,dt)
	local brake=if a.speed-speed>1 and a.speed>7 and floor then clamp((a.speed-speed)/dt/110,0,1) else 0
	a.brake=math.max(brake,a.brake*math.exp(-dt*10))
	a.speed=speed
	local settings=a.settings
	local run=D.ease((speed-T.Walk)/math.max(1,T.Sprint-T.Walk))*(1-a.dash)
	local gait=D.ease(speed/5)*(1-air)*(1-a.dash)*(1-flightW)
	a.walk+=(gait-a.walk)*D.alpha(22*settings.Blend,dt)
	a.sprint+=(run-a.sprint)*D.alpha(10*settings.Blend,dt)
	a.stride=1.47+T.WalkStride*math.min(speed,10)+T.SprintStride*run
	a.firstStep=not a.travelling
	if floor and a.dash<.11 and speed>1.15 then
		if not a.travelling then a.phase=.23 end
		a.phase=(a.phase+speed*dt/(2*a.stride))%1
		a.travelling=true
	else a.travelling=false
	end
	local swingPhase=a.phase
	local stride=cos(2*pi*swingPhase)*a.walk
	local carry=sin(2*pi*swingPhase)*a.walk
	local armPhase=(a.phase-T.ArmLagRun*a.sprint)%1
	local armStride=cos(2*pi*armPhase)*a.walk
	local base=a.weapon.Relaxed
	if sim then
		local p=S.root(sim):PointToObjectSpace(sim.grip)
		base={p.X,p.Y,p.Z,-math.deg(sim.aim.X),math.deg(sim.aim.Y),-math.deg(sim.aim.X)*.25,0,0,0,0}
	end
	local action=B.sample(a,stamp,dt,base)
	local preview=(a.state.move~=nil and a.state.move.equip~=nil) or a.state.stow==1
	local force=if sim and not preview then sim.engaged else 0
	local wind=if sim then clamp(sim.aim.X,-1.45,1.45)*force else 0
	local impulse=if sim then root:VectorToObjectSpace(sim.impulse) else Z
	local acc=root:VectorToObjectSpace(a.acc)
	local dashSide=if sim then root:VectorToObjectSpace(sim.dir) else Z
	local anchor=sin(pi*2*(a.phase+.065))*a.walk
	-- WEIGHT PASS (unverified in Studio): the body settles under an attack's anticipation and
	-- takes a decaying dip when a server-authored reaction lands. Only adds to the existing spring.
	local weight=0
	local mv=a.state.move
	if a.state.phase=="Load" and mv then weight+=.09*(if mv.heavy then 1.7 else 1) end
	local rp=a.reactPulse
	if rp then
		local age=stamp-rp.stamp
		if age<.7 then weight+=.2*math.exp(-age*7) else a.reactPulse=nil end
	end
	local compression=D.drive(a.sink,.37*a.land+.21*a.brake+.31*a.dash+weight,38,1,dt)
	local step=(a.phase*2)%1
	local down,up=mix(T.WalkDrop,T.SprintDrop,a.sprint),mix(T.WalkRise,T.SprintRise,a.sprint)
	a.bob=weightCurve(step,down,up)*a.walk
	local impact=sin(pi*math.min(step/.45,1))*a.walk
	local nod=sin(pi*clamp((step-.08)/.47,0,1))*a.walk
	-- Arms pump freely only with the sword put away and no action playing.
	local free=if a.state.stow==1 and a.state.move==nil then 1 else 0
	a.free+=(free-a.free)*D.alpha(12,dt)
	local dy=-.94-.05*a.walk-.054*a.sprint+a.bob-compression+.17*air+.12*flightW
	local breath=(.018*sin(a.clock*1.65)+.006*sin(a.clock*1.12))*(1-a.walk)*(1-air)
	local x=.085*(1-a.walk)+mix(T.Sway,T.SwayRun,a.sprint)*anchor+.105*dashSide.X*a.dash
	local change=action.pelvis+V(x,dy,-.047+.07*a.brake-.13*force)
	local swagger=1+.25*a.free
	local hipsR=root.Rotation*A(0,.134*(1-a.walk)-T.HipYaw*mix(1,T.YawRun,a.sprint)*stride*swagger+.22*wind,0)*angles(action.hips)
	local feet=a.solves
	for k,f in a.feet do feet[k]=place(a,k,f,root,action,dt,loc,course,reset) end
	local hip=root*(change*s)
	-- Pelvis travel allowed by the two rigid planted legs.
	for k,f in a.feet do
		if not f.stance then continue end
		local ankle=feet[k].Position
		local horizontal=flat(hip+hipsR*V(.45*f.side*s,0,-a.legFwd[k]*s)-ankle).Magnitude
		local maxHeight=ankle.Y+.16*s+sqrt(math.max(0,(1.974*s)^2-horizontal^2))
		hip=V(hip.X,math.max(root.Y-1.57*s,math.min(hip.Y,maxHeight)),hip.Z)
	end
	local hips=CF(hip)*hipsR
	local front=clamp(-loc.Z,-.5,1)
	local lean=(-.22*a.sprint)*front-mix(T.Nod,T.NodRun,a.sprint)*impact-.16*air-.27*a.dash+.12*a.brake
	lean+=clamp(acc.Z*.0014,-.12,.12)-.16*a.land
	lean+=flightW*(-.12+(if sim then sim.flightPitch else 0)*.6)
	local pitch=D.drive(a.tilt,lean*settings.Lean,settings.Stiffness*1.55,1,dt)
	local bank=clamp(-a.turn*.014*a.walk-.105*loc.X*a.walk-mix(T.Bank,T.BankRun,a.sprint)*anchor-.28*dashSide.X*a.dash,-.32,.32)
	bank=clamp(bank+(if sim then sim.flightBank else 0)*flightW,-.6,.6)
	local twist=.16*wind
	local chestR=hipsR*A(pitch-.038*(1-a.walk)+.04*impulse.Z,twist*swagger+T.ChestYaw*mix(1,T.YawRun,a.sprint)*stride*swagger-.14*(1-a.walk),bank)*angles(action.spine)
	local chest=CF(hip+(hipsR.UpVector*.39+chestR.UpVector*(.48+breath))*s)*chestR
	local skull=chest*V(0,.95*s,-.025*s)+Y*.535*s
	local head=CF(skull)*root.Rotation*A(.018+.21*pitch-.07*nod,clamp(wind*.11+action.spine.Y*.25,-.57,.57),bank*.19)
	-- Arms are pendulums hung from the shoulder, swinging in the torso's heading.
	-- Forward swing is bigger than the back swing, and the hand rises at the top.
	local heading=A(0,select(2,chest:ToOrientation()),0)
	local function pendulum(side,sw)
		local vary=1+a.sprint*(.07*side*sin(2*pi*armPhase)+.045*sin(4*pi*armPhase))
		local ang=sw*vary*(if sw>0 then mix(T.ArmFront,T.ArmFrontRun,a.sprint) else mix(T.ArmBack,T.ArmBackRun,a.sprint))
		local walkArmFwd=mix(-T.WalkArmBack,T.WalkArmFwd,.5+.5*sw)
		local runArmFwd=mix(-T.ArmBackPivot,T.ArmFwd,.5+.5*sw)
		local armOff=mix(walkArmFwd,runArmFwd,a.sprint)*a.free*a.walk
		a.armFwd[side==1 and "R" or "L"]=armOff
		local shoulder=chest*(V(1.43*side,.61,-armOff)*s)
		local hand=shoulder+heading*(V(mix(T.ArmOut,T.ArmOutRun,a.sprint)*side,-T.ArmLen*cos(ang),-T.ArmLen*sin(ang))*s)
		return root:PointToObjectSpace(hand)/s
	end
	local left=V(-1.49,-1.02,-.57):Lerp(pendulum(-1,armStride),a.walk)+V(-.21*a.dash,.45*air+.21*a.dash,-.13*a.sprint*(1-a.walk)+.4*a.dash)
	left+=V(-.14*force,.39*force,-.18*force)
	left=left:Lerp(action.offhand,action.weight)
	if sim then left+=sim.arms[2] end
	left+=V(-.25,.3,.5)*flightW*(1-force)
	local right=root*(action.hand*s)
	local blade=root.Rotation*action.blade
	if sim and not preview then
		right=sim.grip+(root.Position-sim.pos)
		blade=sim.rotation
	end
	local leftWorld=root*(left*s)
	-- The carried sword dips a fraction behind the body, so it reads as heavy.
	-- Fades out while the player is steering the blade.
	a.carry+=((if sim and (sim.drive or preview) then 0 else 1)-a.carry)*D.alpha(12,dt)
	if sim and not preview then
		right+=Y*(weightCurve((step-.07)%1,down,up)*a.walk*a.carry*.7*s)
	end
	-- Sword away: the right arm mirrors the left.
	local pump=V(1.49,-1.02,-.3):Lerp(pendulum(1,-armStride),a.walk)+V(0,.45*air,0)
	right=right:Lerp(root*(pump*s),a.free*a.walk)
	-- Draw: put the hand exactly on the sheathed hilt, then release into the pull.
	-- slack lets the R6 shoulders slide so both hands stay where the keys ask.
	local move=a.state.move
	local drawing=move~=nil and move.transfer==true
	local sheathing=move~=nil and move.sheathAlign==true
	local t=if move then math.max(0,(stamp-a.state.start)*a.state.rate) else 0
	if drawing then
		local load,pull=move.t[1],move.t[2]
		a.reach=D.ease(t/load)*(1-D.ease((t-load-.05*pull)/(.55*pull)))
	else a.reach-=a.reach*D.alpha(25,dt)
	end
	if move and move.slack then
		local hold=move.t[1]+move.t[2]+move.t[3]
		a.slack=D.ease(t/(move.t[1]*.6))*(1-D.ease((t-hold)/move.t[4]))
	else a.slack-=a.slack*D.alpha(25,dt)
	end
	if a.reach>.001 then
		local sheath=chest*a.weapon.Sheath*a.weapon.Grip:Inverse()
		right=right:Lerp(sheath.Position,a.reach)
		blade=blade:Lerp(sheath.Rotation,a.reach)
	end
	-- Two-handed sheathing: align the blade directly along the scabbard axis before insertion.
	if sheathing then
		local load,align,insert,rec=table.unpack(move.t)
		local wAlign=D.ease((t-load*.55)/math.max(.08,align*.75))*(1-D.settle((t-load-align-insert)/math.max(.08,rec)))
		local sheath=chest*a.weapon.Sheath*a.weapon.Grip:Inverse()
		right=right:Lerp(sheath.Position,wAlign*.92)
		blade=blade:Lerp(sheath.Rotation,wAlign*.92)
	end
	local weapon=a.weapon
	local stow=a.state.stow or 0
	if weapon.TwoHanded and drawing then
		-- Left hand steadies the sheath, then meets the hilt at the top of the pull.
		local load,pull,follow,recover=table.unpack(move.t)
		local throat=chest*(V(-1.2,-.55,-.35)*s)
		local hilt=E.offhand(E.pose(E.visualGrip(r,CF(right)*blade),chest,weapon,0),weapon).Position
		local join=D.ease((t-load-.5*pull)/(.5*pull+follow+.35*recover))
		leftWorld=leftWorld:Lerp(throat,D.ease(t/(load*.7))):Lerp(hilt,join)
	elseif weapon.TwoHanded and sheathing then
		-- Left hand leaves the hilt to guide the sayaguchi (scabbard throat) while the right hand inserts.
		local load,align,insert,rec=table.unpack(move.t)
		local throat=chest*(V(-1.2,-.55,-.35)*s)
		local guide=D.ease(t/math.max(.08,load+align*.45))*(1-D.settle((t-load-align-insert*.85)/math.max(.08,rec)))
		leftWorld=leftWorld:Lerp(throat,guide)
	elseif weapon.TwoHanded and stow<1 then
		local weaponPose=E.pose(E.visualGrip(r,CF(right)*blade),chest,weapon,stow)
		local offhand=E.offhand(weaponPose,weapon).Position
		local handControl=sim and sim.active==2 and sim.drive and (sim.arms[2].Magnitude>.045)
		local lock=if handControl then 0 else 1
		leftWorld=leftWorld:Lerp(offhand,lock*(1-clamp(stow,0,1)))
	end
	local body={legFwd=a.legFwd,armFwd=a.armFwd,reach=a.reach,slack=a.slack,stance=a.feet,floor=floor,preview=preview,hips=hips,chest=chest,head=head,R=right,L=leftWorld,blade=blade}
	r:pose(root,body,feet,dt)
	if sim and not preview then
		r.gripCF=CF(right)*blade
		r.owners.R="Simulation"
	end
	a.angular=if a.oldChest then clamp(select(2,a.oldChest:ToObjectSpace(chest):ToOrientation())/dt-a.turn,-10,10) else 0
	a.oldChest=chest
	balance(a,hips,chest)
	a.mode=if a.dash>.22 then (floor and "Flash" or "Sky Step") elseif sim and sim.flight then "Flight" elseif not floor then (vel.Y>0 and "Rise" or "Fall") elseif a.land>.15 then "Land" elseif a.brake>.25 then "Brake" elseif speed>14 then "Sprint" elseif speed>1.15 then "Walk" elseif force>0 then "Ready" else "Idle"
end
return L

end,
["ReplicatedStorage/OneFrame/Motion"]=function(script,require)
-- ONE FRAME | Rebuilt Sword Animation Library (R6 Procedural Keyframe System)
-- Hand contact in root space; blade azimuth, elevation, twist; torso yaw,
-- pitch, bank and compression. Angles in degrees. Negative Z is forward.
--
-- Principles synthesized from Ghost of Tsushima (sword lifecycle, draw/sheathe, zanshin),
-- Sekiro (crisp deflection & blade contact), For Honor (readable telegraphs & guard geometry),
-- Nioh 2 (committed stance flow), Metal Gear Rising (snap acceleration), and Black Myth: Wukong (weight).
local D=require(script.Parent.Dynamics)
local M={Moves={}, Order={}}
local radians=math.rad
local degrees=math.deg
local function add(name,t,load,cut,exit,flags)
	local a=flags or {}
	a.name=name
	a.t=t
	a.keys={load,cut,exit}
	a.total=t[1]+t[2]+t[3]+t[4]
	a.priority=a.priority or 2
	a.contactAt=a.contactAt or .5
	M.Moves[name]=a
	table.insert(M.Order,name)
end

-- Core asymmetric samurai anchor poses
local right={2.05,.38,.36, 128,12,72, -48,-9,10,.26}
local left={-1.08,.48,-1.36, -118,18,-68, 52,-11,-8,.29}
local reach={.42,.18,-2.52, -4,0,76, 18,-16,-7,.22}
local low={1.82,-.82,-.34, 94,-42,38, -42,-16,14,.32}
local high={1.08,2.02,-.28, 48,132,0, -32,12,10,.18}
local finish={-.54,-.72,-1.74, -76,-34,-28, 48,-24,-12,.40}
local guard={.18,.34,-1.76, -38,50,-22, 18,-10,-5,.20}
local front={.34,.52,-1.96, -20,64,22, 24,-13,-6,.24}
local back={1.52,.22,-1.52, 34,38,42, -18,8,9,.26}
local chudan={.24,.04,-1.08, 6,16,8, -8,-2,2,.04}
local sheathHilt={-.86,-.60,-.58, 178,-16,0, 22,-6,-4,.18}
local sheathClear={-.82,-.34,-1.98, 192,-10,0, 18,-4,-2,.14}
local sheathAlignPose={-.78,-.42,-1.78, 180,-12,0, 20,-5,-3,.14}

-- ===== CORE COMBAT LIBRARY (Preserves exact AttackOrder 1..16) =====
add("Cross",   {.12,.105,.155,.22},  right, reach, left,   {contactAt=.42})
add("Reverse", {.10,.105,.165,.22},  left,  {.68,.30,-2.46, 5,3,-92, 6,-14,-2,.22}, right, {contactAt=.40})
add("Overhead",{.185,.10,.195,.26},  high,  {.58,.78,-2.38, -6,18,8, 12,-18,-5,.24}, {.50,-.92,-1.44, -14,-44,6, 30,-30,-8,.44}, {contactAt=.38})
add("Rising",  {.15,.11,.175,.21},   low,   {.44,.12,-2.42, -10,14,34, 18,-10,-4,.20}, {-.58,1.82,-1.18, -98,82,-58, 42,10,-12,.04}, {contactAt=.40})
add("Diagonal",{.145,.10,.175,.22},  {2.04,1.48,.22, 118,58,38, -50,8,16,.20}, {.42,.20,-2.48, 2,-2,48, 18,-18,-8,.24}, finish, {contactAt=.38})
add("Thrust",  {.105,.082,.13,.19},  {1.62,-.28,.34, -8,3,90, -40,-5,6,.18}, reach, {.38,.06,-2.66, 1,2,74, 32,-20,-7,.28}, {thrust=true,contactAt=.48})
add("Lunge",   {.18,.10,.19,.28},    {1.88,-.28,.64, 10,4,90, -48,-12,15,.36}, reach, {.20,-.12,-2.72, -3,0,78, 36,-30,-11,.40}, {thrust=true,step=.70,contactAt=.48})
add("Turn",    {.165,.175,.21,.28},  {1.82,.42,.98, 128,14,76, -62,-15,14,.34}, {1.26,.02,-2.05, 40,-4,72, -16,-18,6,.26}, left, {spin=true,contactAt=.46})
add("Heavy",   {.30,.14,.22,.34},    {1.82,1.82,.72, 126,66,38, -60,14,14,.34}, {.42,.56,-2.45, 4,2,36, 16,-19,-4,.18}, finish, {heavy=true,step=.55,contactAt=.52})
add("Aerial",  {.13,.145,.165,.24},  {1.56,1.80,.14, 94,96,8, -48,14,18,0}, {.64,.40,-2.38, 6,-16,18, 18,-25,-7,0}, {-.38,-1.02,-1.14, -44,-54,-22, 42,-36,-11,.18}, {air=true,contactAt=.44})
add("Block",   {.065,.16,.09,.16},   guard, front, guard, {guard=true,contactAt=.58})
add("Parry",   {.042,.072,.13,.19},  guard, {.64,.76,-2.16, 8,50,38, 6,-17,5,.21}, {1.98,1.02,-.64, 68,42,62, -28,4,12,.11}, {priority=4,contact=true,contactAt=.42})
add("Riposte", {.082,.095,.18,.24},  back,  {.84,.57,-2.45, 7,1,68, 13,-16,-6,.17}, finish, {priority=4,contactAt=.42})
add("Swing",   {.28,.092,.24,.32},   {1.28,1.34,.36, 156,82,-28, -54,16,14,.22}, {.08,.12,-1.68, 30,-22,-58, -10,-16,-6,.30}, {-.64,-.68,-.96, -94,-56,-62, 42,-26,-14,.44}, {heavy=true,slack=true,contactAt=.38})

-- ===== SWORD LIFECYCLE: DRAW & SHEATHE =====
-- Standard standing draw (Ghost of Tsushima relaxed pull -> clean forward arc -> chudan settle)
add("Draw", {.28,.62,.26,.30}, sheathHilt, {1.38,-.02,-1.44, 344,14,-10, -10,-2,0,.10}, chudan,
	{equip=true,transfer=true,slack=true,contactAt=.70,clearOut=sheathClear})

-- Quick iaijutsu draw (explosive snap-out, minimal telegraph, ready to cut immediately)
add("DrawQuick", {.12,.22,.16,.18}, sheathHilt, {1.58,.08,-1.88, 326,8,-14, -22,-8,6,.24}, chudan,
	{equip=true,transfer=true,slack=true,contactAt=.62,clearOut={-.72,-.32,-2.12, 186,-8,0, 14,-6,-2,.20}})

-- Combat-ready draw (coiled posture, settles straight into guard angle)
add("DrawCombat", {.20,.42,.20,.22}, sheathHilt, {1.26,.16,-1.68, 352,20,-8, -16,-6,4,.18},
	{1.09,-.15,-1.55, -16,29,-24, -19,-4,4,.10},
	{equip=true,transfer=true,slack=true,contactAt=.66,clearOut=sheathClear})

-- Slow deliberate draw (dramatic cinematic tension, high weight)
add("DrawSlow", {.42,1.02,.34,.36}, sheathHilt, {1.32,-.06,-1.32, 348,16,-8, -8,-1,0,.08}, chudan,
	{equip=true,transfer=true,slack=true,contactAt=.74,clearOut=sheathClear})

-- Normal two-handed sheathe (blade flips -> aligns along sayaguchi throat -> slides in)
add("Sheathe", {.16,.24,.28,.22}, guard, sheathAlignPose, {-.98,-.72,-.54, 171,-18,9, 36,-7,-7,.10},
	{equip=false,sheathAlign=true,noTrail=true,slack=true,contactAt=.55})

-- Slow ceremonial sheathe (Ghost of Tsushima relaxed exit after a duel)
add("SheatheSlow", {.26,.42,.52,.32}, chudan, sheathAlignPose, {-.98,-.72,-.54, 171,-18,9, 34,-6,-6,.08},
	{equip=false,sheathAlign=true,noTrail=true,slack=true,contactAt=.58})

-- Post-combat Chiburi into Sheathe (right-side blood-flick -> crisp alignment -> insert)
add("SheathePostCombat", {.14,.28,.34,.26}, {1.92,.04,-1.05, 86,-8,84, -28,-6,8,.18}, sheathAlignPose, {-.98,-.72,-.54, 171,-18,9, 36,-7,-7,.10},
	{equip=false,sheathAlign=true,noTrail=true,slack=true,contactAt=.46})

-- Standalone Chiburi (blood-flick flourish)
add("Chiburi", {.16,.11,.34,.28}, {.85,.62,-1.55, -24,28,-12, 12,-4,-4,.12}, {1.92,.04,-1.05, 86,-8,84, -28,-6,8,.18}, {2.22,-.46,-.62, 128,-46,96, -34,-4,10,.20},
	{noTrail=true,contactAt=.42})

-- ===== DEFENSIVE & REACTION STUDIES =====
add("Feint",     {.043,.058,.07,.16},   back,  guard, back, {priority=3,noTrail=true})
add("Clash",     {.035,.066,.12,.247},  front, back,  {1.6,.7,-1, 49,55,41, -23,13,9,.19}, {priority=4,contact=true})
add("Blocked",   {.034,.071,.105,.22},  reach, back,  guard, {priority=4,contact=true})
add("Miss",      {.06,.125,.143,.24},   front, {-.62,.65,-1.86,-70,28,-47,39,-15,-10,.22}, finish, {priority=3,noTrail=true})
add("Hit",       {.028,.065,.104,.245}, back,  {1.75,-.32,.34,90,-5,22,-23,19,14,.16}, low, {priority=5,reaction=true})
add("Break",     {.062,.108,.33,.465},  back,  {1.75,.48,.74, 126,10,51,-38,27,12,.24}, {1.48,-.82,-.54, 39,-26,19,21,-37,-17,.52}, {priority=6,reaction=true})
add("Interrupt", {.04,.045,.065,.145},  guard, back,  guard, {priority=5,noTrail=true})

-- ===== AERIAL FINISHER & GET-UP (rework v2) =====
-- Plunge: air-to-ground slam. Coil high -> drive the blade down -> land crouch -> rise.
add("Plunge", {.14,.12,.20,.30}, {1.20,1.90,.10, 60,110,-10, -40,16,12,0}, {.30,-.90,-2.20, 8,-70,20, 20,-30,-8,.30}, {1.60,-.70,-.60, 60,-30,30, -30,-14,10,.34}, {air=true,heavy=true,contactAt=.55})
-- Recover: authored get-up from a knockdown. Low crouch -> push up -> settle to chudan.
add("Recover", {.10,.16,.14,.22}, {1.60,-.80,-.40, 70,-30,20, -26,-18,12,.40}, {.60,-.20,-1.40, 20,10,10, -8,-6,4,.20}, chudan, {noTrail=true,contactAt=.5})

function M.new()
	return {sequence=0,drawn=false,stow=1,last="Ready",phase="Ready"}
end
function M.phase(a,elapsed)
	local p=elapsed
	for i,len in a.t do
		if p<len then return i,math.clamp(p/len,0,1) end
		p-=len
	end
	return 5,1
end
function M.start(s,name,stamp,options)
	local a=M.Moves[name]
	if not a then return false end
	local o=options or {}
	local old=s.move
	local elapsed=old and (stamp-s.start)*s.rate or 0
	if old and old.guard and s.hold then elapsed=math.min(elapsed,old.t[1]+old.t[2]*old.contactAt) end
	local phase=old and M.phase(old,elapsed) or 5
	if not o.force and old and phase<4 then
		if name=="Feint" then
			if phase~=1 or old.priority>2 then return false end
		elseif name~="Interrupt" and a.priority<=old.priority and not old.guard then return false end
	end
	s.previous=old and old.name or s.last
	s.from=s.pose and table.clone(s.pose)
	s.keys=nil
	if name=="Feint" and phase==1 and s.from then
		local abort=table.create(3)
		for index, fraction in {.25,.73,.91} do
			local target=a.keys[index]
			local key=table.create(10)
			for j=1,10 do
				local travel=target[j]-s.from[j]
				if j>=4 and j<=6 then travel=degrees(D.wrap(radians(travel))) end
				key[j]=s.from[j]+travel*fraction
			end
			abort[index]=key
		end
		s.keys=abort
	end
	s.fromVelocity=s.velocity
	s.fromWeight=s.weight or 0
	s.fromSpin=s.spin or 0
	s.fromStow=s.stow or (s.drawn and 0 or 1)
	s.move=a
	s.start=stamp
	s.rate=math.clamp(o.speed or 1,.3,2)
	s.dir=math.clamp(o.direction or 0,-1,1)
	s.power=math.clamp(o.intensity or 1,0,1.55)
	s.contact=o.contact
	s.sequence+=1
	s.fired=false
	s.hold=o.hold
	if a.equip==nil and s.fromStow>0 and not a.reaction then s.drawn=true end
	s.phase="Load"
	s.segment,s.progress=1,0
	return true
end

function M.release(s,stamp)
	local move=s.move
	if not (s.hold and move and move.guard) then return false end
	local heldAt=move.t[1]+move.t[2]*move.contactAt
	s.start=math.max(s.start,stamp-heldAt/s.rate)
	s.hold=false
	return true
end

local function difference(a,b,index)
	local delta=b-a
	if index>=4 and index<=6 then return degrees(D.wrap(radians(delta))) end
	return delta
end

-- Monotone cubic through contact using snapEase into contact and smooth settle into zanshin.
function M.through(first,contact,last,u,at)
	local left=(contact-first)/at
	local right=(last-contact)/(1-at)
	local tangent=if left*right>0 then 2*left*right/(left+right) else 0
	if u<at then
		local v=u/at
		return first+(contact-first)*D.snapEase(v)+at*tangent*v*v*(v-1)
	end
	local v=(u-at)/(1-at)
	return contact+(last-contact)*D.ease(v)+(1-at)*tangent*v*(1-v)*(1-v)
end

-- Exact original 16 AttackOrder IDs preserved for network/route compatibility.
M.AttackOrder={"Cross","Reverse","Overhead","Rising","Diagonal","Thrust","Heavy","Lunge","Turn","Aerial","Block","Parry","Draw","Sheathe","Riposte","Swing","DrawQuick","DrawCombat","DrawSlow","SheatheSlow","SheathePostCombat","Chiburi","Plunge","Recover"}
M.AttackIds={}
for id,name in M.AttackOrder do M.AttackIds[name]=id end

local phases={"Load","Active","Follow","Recover","Ready"}
function M.sample(s,now,base,curve)
	local a=s.move
	local p=table.clone(base)
	local previous=s.pose
	local deltaTime=now-(s.sampledAt or now)
	s.active=false
	s.strike=nil
	s.weight=0
	s.spin=0
	s.segment,s.progress=5,1
	if a then
		local t=math.max(0,(now-s.start)*s.rate)
		if s.hold and a.guard then t=math.min(t,a.t[1]+a.t[2]*a.contactAt) end
		local i,u=M.phase(a,t)
		s.segment,s.progress=i,u
		s.phase=phases[i]
		if i>=2 and not s.fired then s.fired=true s.strike=a end
		if i==5 then
			if a.equip~=nil then s.drawn=a.equip end
			s.move=nil
			s.last=a.name
			s.stow=s.drawn and 0 or 1
		else
			local w=D.ease(u)
			local first,mid,last=table.unpack(s.keys or a.keys)
			local initial=s.from or base
			s.active=i==2
			s.weight=if i==1 then s.fromWeight+(1-s.fromWeight)*w elseif i==4 then 1-w else 1
			local influence=if i==1 then w else s.weight
			for j=1,10 do
				if i==1 then
					local travel=difference(initial[j],first[j],j)
					local limit=if j<=3 or j==10 then .9 else 62
					local drift=math.clamp((s.fromVelocity and s.fromVelocity[j] or 0)*a.t[1]/s.rate,-limit,limit)
					p[j]=initial[j]+travel*w+drift*u*(1-u)^3
				elseif i==2 then
					if a.clearOut then
						local midAt=.52
						if u<midAt then
							local v=D.ease(u/midAt)
							p[j]=first[j]+difference(first[j],a.clearOut[j],j)*v
						elseif u<a.contactAt then
							local v=D.snapEase((u-midAt)/(a.contactAt-midAt))
							p[j]=a.clearOut[j]+difference(a.clearOut[j],mid[j],j)*v
						else
							local v=D.ease((u-a.contactAt)/(1-a.contactAt))
							p[j]=mid[j]+difference(mid[j],last[j],j)*v
						end
					else
						local contact=mid[j]
						if j<=3 or j==5 then
							local linear=first[j]+(last[j]-first[j])*a.contactAt
							contact=linear+(contact-linear)*(curve or 1)
						end
						p[j]=M.through(first[j],contact,last[j],u,a.contactAt)
					end
				elseif i==3 then
					-- Crisp Zanshin hold: micro-recoil settle, then poised stillness.
					local pulse=math.sin(math.min(1,u*1.4)*math.pi)^2*(1-u*.55)
					p[j]=last[j]+(last[j]-mid[j])*.045*pulse
				else
					p[j]=last[j]+difference(last[j],base[j],j)*D.settle(u)
				end
			end
			if a.spin then s.spin=math.pi*2*D.snapEase((t-a.t[1]*.55)/(a.t[1]*.3+a.t[2]*.92)) end
			if i==1 then s.spin+=D.wrap(s.fromSpin)*(1-w) end
			local dir=s.dir*influence
			p[4]+=dir*(a.guard and 62 or 17)
			p[1]+=dir*(a.guard and .82 or .23)
			p[7]-=dir*10
			if a.reaction then
				p[9]+=dir*24*s.power
				p[8]*=1+(s.power-1)*influence
			end
			local endStow=if a.equip==false then 1 elseif a.equip==true or s.drawn then 0 else 1
			if a.transfer then
				s.stow=s.fromStow*(1-D.ease((t-a.t[1]+.02)/.04))
			elseif a.sheathAlign then
				-- Slide cleanly into the scabbard only AFTER alignment phase begins.
				local insertAt=a.t[1]+a.t[2]*.45
				local insertDur=math.max(.08,a.t[2]*.55+a.t[3]*.7)
				s.stow=s.fromStow+(endStow-s.fromStow)*D.settle((t-insertAt)/insertDur)
			else
				s.stow=s.fromStow+(endStow-s.fromStow)*D.ease((t-a.t[1]*.65)/(a.t[2]+a.t[1]*.6))
			end
		end
	end
	if previous and deltaTime>0 and deltaTime<=.1 then
		local velocity=table.create(10)
		for j=1,10 do velocity[j]=difference(previous[j],p[j],j)/deltaTime end
		s.velocity=velocity
	elseif deltaTime>.1 then
		s.velocity=nil
	end
	s.sampledAt=now
	s.pose=p
	return p
end
return M

end,
["ReplicatedStorage/OneFrame/Pilot"]=function(script,require)
local Input = game:GetService("UserInputService")
local Gui = game:GetService("GuiService")
local Motion = require(script.Parent.Motion)
local Routes = require(script.Parent.Route.Routes)

local Pilot = {}
Pilot.__index = Pilot

local Keys = Enum.KeyCode
local Primary = Enum.UserInputType.MouseButton1
local DefaultBindings = {
	Forward = Keys.W,
	Backward = Keys.S,
	Left = Keys.A,
	Right = Keys.D,
	Sprint = {Keys.LeftShift, Keys.RightShift},
	Step = Keys.Q,
	Jump = Keys.Space,
	Down = {Keys.LeftControl, Keys.RightControl},
	Flight = Keys.F,
	Light = Primary,          -- authored combo chain / dash attack / launcher / aerial (route intent)
	Strong = Keys.R,          -- heavy transitions + finishers (route intent)
	Cross = Keys.Five,        -- direct legacy studies (lab only; server still enforces route graph)
	Reverse = Keys.One,
	Overhead = Keys.Two,
	Rising = Keys.Three,
	Diagonal = Keys.Four,
	Thrust = Keys.E,
	Heavy = Keys.T,
	Lunge = Keys.Z,
	Turn = Keys.X,
	Aerial = Keys.C,
	Block = Keys.G,
	Parry = Keys.V,
	Sheathe = Keys.B,
	Chiburi = Keys.H,       -- standalone blood-flick flourish (rework v2)
	Cursor = Keys.LeftAlt,
}

local OrbitSensitivity = 0.0033
local PivotOffset = Vector3.new(0, 2, 0)

local function wrapAngle(angle)
	return (angle + math.pi) % (2 * math.pi) - math.pi
end

local function readBindingMap(overrides)
	local map = {}
	for action, default in DefaultBindings do
		local keys = overrides and overrides[action] or default
		if typeof(keys) == "EnumItem" then
			map[keys] = action
		else
			for _, key in keys do
				map[key] = action
			end
		end
	end
	return map
end

local function inputKey(input)
	if input.KeyCode ~= Keys.Unknown then
		return input.KeyCode
	end
	return input.UserInputType
end

function Pilot:_clearInput()
	self.previousPointer=nil
	table.clear(self.pressed)
	table.clear(self.held)
	self.step = false
	self.jump = false
	self.attack = 0
end

function Pilot:_canPlay()
	return self.root ~= nil and self.focused and not self.menuOpen and not self.textFocused
		and not self.cursorFree and not self.suspended and self.packet == nil
end

function Pilot:_updateMouse()
	local capture = self:_canPlay()
	if capture then
		self.ownsMouse = true
	end
	if self.ownsMouse then
		local mode = if capture then Enum.MouseBehavior.LockCenter else Enum.MouseBehavior.Default
		if Input.MouseBehavior ~= mode then
			Input.MouseBehavior = mode
		end
		if Input.MouseIconEnabled == capture then
			Input.MouseIconEnabled = not capture
		end
	end
end

function Pilot:_began(input, processed)
	local key = inputKey(input)
	local action = self.bindings[key]
	if not action or processed or self.packet ~= nil or self.pressed[key] then
		return
	end
	if action == "Cursor" then
		if self.focused and not self.textFocused and not self.menuOpen then
			self.cursorFree = not self.cursorFree
			self:_clearInput()
			self.pressed[key] = action
			self:_updateMouse()
		end
		return
	end
	if not self:_canPlay() then
		return
	end

	self.pressed[key] = action
	local count = (self.held[action] or 0) + 1
	self.held[action] = count
	if count > 1 then
		return
	end
	if action == "Flight" then
		self.fly = not self.fly
	elseif action == "Step" then
		self.step = true
	elseif action == "Jump" and not self.fly then
		self.jump = true
	elseif Routes.IntentIds[action] or Motion.AttackIds[action] then
		self.attack = Routes.IntentIds[action] or Motion.AttackIds[action]
	end
end

function Pilot:_ended(input)
	local key = inputKey(input)
	local action = self.pressed[key]
	if action then
		self.pressed[key] = nil
		local count = self.held[action]
		self.held[action] = if count and count > 1 then count - 1 else nil
	end
end

function Pilot:_changed(input, processed)
	if processed or not self:_canPlay() then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement then
		local delta = input.Delta
		if delta.Magnitude > 0 then
			self.hasRelative = true
		elseif not self.hasRelative and self.previousPointer and Input.MouseBehavior == Enum.MouseBehavior.LockCenter then
			local diff = input.Position - self.previousPointer
			if diff.Magnitude < 420 then delta = diff end
		end
		self.previousPointer = input.Position
		self.yaw = wrapAngle(self.yaw - delta.X * OrbitSensitivity)
		self.pitch = math.clamp(self.pitch - delta.Y * OrbitSensitivity, math.rad(if self.fly then -82 else -66), math.rad(if self.fly then 78 else 60))
	elseif input.UserInputType == Enum.UserInputType.MouseWheel then
		self.zoom = math.clamp(self.zoom - input.Position.Z * 1.1, 4, if self.fly then 26 else 19)
	end
end

function Pilot.new(player, bindings)
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.RespectCanCollide = true
	rayParams.IgnoreWater = true
	local self = setmetatable({
		player = player,
		bindings = readBindingMap(bindings),
		connections = {},
		pressed = {},
		held = {},
		rayParams = rayParams,
		focused = true,
		textFocused = Input:GetFocusedTextBox() ~= nil,
		menuOpen = Gui.MenuIsOpen,
		mouseBefore = Input.MouseBehavior,
		iconBefore = Input.MouseIconEnabled,
		yaw = 0,
		pitch = math.rad(-11),
		zoom = 9.5,
		distance = 9.5,
		attack = 0,
		fly = false,
		step = false,
		jump = false,
	}, Pilot)
	local function connect(signal, handler)
		table.insert(self.connections, signal:Connect(handler))
	end
	local function setBlocked(field, value)
		self[field] = value
		self:_clearInput()
		self:_updateMouse()
	end

	connect(Input.InputBegan, function(input, processed) self:_began(input, processed) end)
	connect(Input.InputEnded, function(input) self:_ended(input) end)
	connect(Input.InputChanged, function(input, processed) self:_changed(input, processed) end)
	connect(Input.WindowFocusReleased, function() setBlocked("focused", false) end)
	connect(Input.WindowFocused, function() setBlocked("focused", true) end)
	connect(Input.TextBoxFocused, function() setBlocked("textFocused", true) end)
	connect(Input.TextBoxFocusReleased, function() setBlocked("textFocused", false) end)
	connect(Gui.MenuOpened, function() setBlocked("menuOpen", true) end)
	connect(Gui.MenuClosed, function() setBlocked("menuOpen", false) end)
	connect(player.CharacterRemoving, function()
		self.root = nil
		self.fly = false
		self:_clearInput()
		self:_updateMouse()
	end)
	return self
end

function Pilot:setSuspended(suspended)
	suspended = suspended == true
	if (self.suspended == true) ~= suspended then
		self.suspended = suspended
		self:_clearInput()
		self:_updateMouse()
	end
end

function Pilot:override(packet)
	if self.packet ~= packet then
		local returningToPlay = packet == nil
		self.packet = packet
		self:_clearInput()
		if returningToPlay then
			self.root = nil
		end
		self:_updateMouse()
	end
end

function Pilot:_restoreCamera()
	local saved = self.cameraState
	if saved and saved.camera.Parent and saved.camera.CameraType == Enum.CameraType.Scriptable then
		saved.camera.CFrame = saved.cframe
		saved.camera.Focus = saved.focus
		saved.camera.CameraType = saved.cameraType
	end
	self.cameraState = nil
end

function Pilot:_camera(dt, root, heading)
	local camera = workspace.CurrentCamera
	if self.cameraState and self.cameraState.camera ~= camera then
		self:_restoreCamera()
	end
	if not camera then
		return
	end
	if not self.cameraState then
		self.cameraState = {
			camera = camera,
			cameraType = camera.CameraType,
			cframe = camera.CFrame,
			focus = camera.Focus,
		}
	end
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable
	end

	local character = self.player.Character
	local localVisuals = workspace:FindFirstChild("OF_Local")
	if not self.filterReady or self.filterCharacter ~= character or self.filterVisuals ~= localVisuals then
		local filter = {}
		if character then
			table.insert(filter, character)
		end
		if localVisuals then
			table.insert(filter, localVisuals)
		end
		self.rayParams.FilterDescendantsInstances = filter
		self.filterReady = true
		self.filterCharacter = character
		self.filterVisuals = localVisuals
	end

	local pivot = (self.predicted or root.Position) + PivotOffset
	local orientation = heading * CFrame.Angles(self.pitch, 0, 0)
	local back = -orientation.LookVector
	local hit = workspace:Raycast(pivot, back * self.zoom, self.rayParams)
	local limit = if hit then math.max(0.05, hit.Distance - 0.35) else self.zoom
	if limit < self.distance then
		self.distance = limit
	else
		self.distance += (limit - self.distance) * (1 - math.exp(-16 * math.max(dt, 0)))
	end
	camera.CFrame = CFrame.new(pivot + back * self.distance) * orientation
	camera.Focus = CFrame.new(pivot)
end

function Pilot:sample(dt, root)
	if self.packet ~= nil then
		return self.packet
	end
	if root ~= self.root then
		self.root = root
		self.fly = false
		self:_clearInput()
		if root then
			local look = root.CFrame.LookVector
			self.yaw = math.atan2(-look.X, -look.Z)
			self.distance = self.zoom
		end
	end
	self:_updateMouse()
	local heading = CFrame.Angles(0, self.yaw, 0)
	if root then
		self:_camera(dt, root, heading)
	else
		self:_restoreCamera()
	end

	local held = self.held
	local x = (if held.Right then 1 else 0) - (if held.Left then 1 else 0)
	local z = (if held.Backward then 1 else 0) - (if held.Forward then 1 else 0)
	local move = Vector3.new(x, 0, z)
	if x ~= 0 and z ~= 0 then
		move = move.Unit
	end
	local up = if self.fly then (if held.Jump then 1 else 0) - (if held.Down then 1 else 0) else 0
	local packet = {
		move = heading:VectorToWorldSpace(move),
		yaw = self.yaw,
		attack = self.attack,
		fly = self.fly,
		up = up,
		step = self.step,
		jump = self.jump,
		sprint = held.Sprint ~= nil,
	}
	self.step = false
	self.jump = false
	self.attack = 0
	return packet
end

function Pilot:destroy()
	for _, connection in self.connections do
		connection:Disconnect()
	end
	table.clear(self.connections)
	self:_restoreCamera()
	if self.ownsMouse then
		Input.MouseBehavior = self.mouseBefore
		Input.MouseIconEnabled = self.iconBefore
		self.ownsMouse = false
	end
end

return Pilot
end,
["ReplicatedStorage/OneFrame/Prediction"]=function(script,require)
local S=require(script.Parent.Simulation)
local P=require(script.Parent.Protocol)
local T=require(script.Parent.Tuning)
local D=require(script.Parent.Dynamics)
local Motion=require(script.Parent.Motion)
local Pilot=require(script.Parent.Pilot)
local Reactions=require(script.Parent.Route.Reactions)
local remote=script.Parent.Intent
local C={}
local Z=Vector3.zero
local h=1/T.Hz
local function syncAttack(a,s,stamp)
	if a.motionAttackStart==s.attackStart then return end
	a.motionAttackStart=s.attackStart
	if s.attackStart<0 then return end
	local name=S.AttackOrder[s.attackId] or S.AttackOrder[s.lastAttackId]
	if name and a.state then
		local age=math.max(0,(s.clock-s.attackStart)/T.Hz)
		Motion.start(a.state,name,stamp-age,{force=true})
	end
end
-- Server-authored reactions arrive inside the snapshot (reactId/reactStart). Start the matching
-- animation once per reaction, aligned to the server's clock so late packets do not desync.
local function syncReaction(a,s,stamp)
	if a.reactStartSeen==s.reactStart then return end
	a.reactStartSeen=s.reactStart
	if s.reactId<=0 or s.reactStart<0 then return end
	local name=Reactions.Order[s.reactId]
	local def=name and Reactions.Defs[name]
	if not def then return end
	local age=math.max(0,(s.clock-s.reactStart)/T.Hz)
	if age>=def.dur then return end
	a.reactName=name
	Motion.start(a.state,def.anim,stamp-age,{force=true,intensity=def.power,direction=s.reactSide})
	if a.fx then a.reactPulse={name=name,stamp=stamp-age} end
end
function C.start(R,link)
	R.pilot=Pilot.new(game.Players.LocalPlayer)
	link(script.Parent.Frame.OnClientEvent,function(model,ack,blob)
		local a=R.actors[model]
		if not a then return end
		local s=P.unpack(blob)
		if s.clock<=(a.lastClock or -1) then return end
		a.lastClock=s.clock a.netTime=os.clock()
		if a.localPlayer then
			local old=a.sim and a.sim.pos or s.pos
			local q=a.queue or {}
			while #q>0 and q[1].seq<=ack do table.remove(q,1) end
			for _,p in q do S.step(s,p.input,a.params) end
			local diff=old-s.pos
			a.error=diff.Magnitude
			a.bias=if a.error>3 then Z else D.limit((a.bias or Z)+diff,1.25)
		end
		a.sim=s
		syncAttack(a,s,workspace:GetServerTimeNow())
		syncReaction(a,s,workspace:GetServerTimeNow())
	end)
end
function C.predict(a,R,dt)
	local root=a.rig.root
	if not a.sim then
		local _,yaw=root.CFrame:ToOrientation()
		a.sim=S.new(root.Position,yaw)
	end
	R.pilot.predicted=a.sim.pos+(a.bias or Z)
	local raw=R.pilot:sample(dt,root)
	a.jumpPulse=a.jumpPulse or raw.jump
	a.stepPulse=a.stepPulse or raw.step or R.stepPulse
	if raw.attack and raw.attack>0 then a.attackPulse=raw.attack end
	R.stepPulse=false
	local budget=math.min((a.budget or 0)+dt,T.MaxBatch*h)
	local s=a.sim
	a.queue=a.queue or {}
	while budget>=h do
		budget-=h
		local i=table.clone(raw)
		i.step=a.stepPulse==true i.jump=a.jumpPulse==true
		i.attack=a.attackPulse or 0
		i.sprint=R.sprinting==true or i.sprint==true
		a.jumpPulse=false a.stepPulse=false a.attackPulse=0
		a.seq=(a.seq or 0)+1
		if a.outgoing or i.jump or i.step or i.attack>0 or a.seq==1 then
			remote:FireServer(a.rig.model,a.seq,workspace:GetServerTimeNow(),i,a.outgoing)
			a.outgoing=nil
		else
			a.outgoing=i
		end
		local priorAttackStart=s.attackStart
		local priorReactStart=s.reactStart
		S.step(s,i,a.params)
		if s.attackStart~=priorAttackStart and s.attackId>0 then syncAttack(a,s,workspace:GetServerTimeNow()) end
		if s.reactStart~=priorReactStart then syncReaction(a,s,workspace:GetServerTimeNow()) end
		table.insert(a.queue,{seq=a.seq,input=i})
		if #a.queue>T.History then table.remove(a.queue,1) end
	end
	a.budget=budget
	a.bias=(a.bias or Z)*math.exp(-dt*19)
	a.frame=S.root(s)+a.bias+s.vel*budget
end
function C.remote(a)
	if a.npc and a.rig.model:GetAttribute("OF_Reference") and not a.sim then
		a.sim=S.reference(a.rig.root.CFrame) a.netTime=os.clock()
		a.state.drawn=true a.state.stow=0
	end
	local s=a.sim
	if s then
		a.frame=S.root(s)+s.vel*math.clamp(os.clock()-a.netTime,0,.075)
	else a.frame=a.rig.root.CFrame end
end
return C
end,
["ReplicatedStorage/OneFrame/Probe"]=function(script,require)
-- Studio-only local diagnostics. No remote endpoint.
local C=require(script.Parent.Config)
local M=require(script.Parent.Motion)
local P={}
local function metrics(r)
	local a=r.current
	if not a then return {ready=false} end
	local num,lift,slip,base=0,0,0,0
	local drift=Vector3.zero
	for _,actor in r.actors do num+=1 end
	for _,chain in a.cloth.chains do
		for j,l in chain do
			assert(l.s.x.Magnitude<3 and l.s.v.Magnitude<=12.01)
			lift=math.max(lift,l.s.x.X)
		end
	end
	for k,f in a.feet do
		if f.stance and f.lock then
			local p=a.rig.j[k].Part1
			local foot=p.CFrame*Vector3.new(0,-p.Size.Y/2,0)-f.n*a.rig.clearance[k]
			slip=math.max(slip,(foot-f.lock).Magnitude)
			drift=foot-f.lock
			base+=1
		end
	end
	local s=a.sim
	return {ready=true,plantedDrift=slip,plannedDrift=a.drift,com=a.com,pelvis=a.pelvis,balance=a.balance,peakRate=a.rig.peakRate,
		owner=a.rig.owners,corrected=a.corrected,steps=a.stepCount,stepPhase={a.feet.RF.phase,a.feet.LF.phase},
		reconcile=a.error,frame=a.lastClock,pos=s and s.pos,tip=s and s.tip,burst=s and s.burst,omega=s and s.omega,aim=s and s.aim,
		lastContact=s and s.lastEngagement,contactPoint=s and s.lastPoint,contactImpulse=s and s.lastImpulse,swing=s and {id=s.attackId,last=s.lastAttackId,start=s.attackStart},mode=a.mode,speed=a.speed,ground=a.floor,errorVector=drift,lockError=slip,planted=base,phase=a.state.phase,
		action=a.state.move and a.state.move.name or a.state.last,sequence=a.state.sequence,actors=num,peak=r.fx.peak,
		active=#r.fx.live,capacity=r.fx.total,dropped=r.fx.dropped,rate=1/r.fx.frame,tilt=lift,
		ms=(r.stats.pose or 0)+(r.stats.render or 0),instances=#r.folder:GetDescendants(),lod=a.lod,
		travel=a.rig.root.Position,normal=a.groundN,scale=a.rig.scale,camera=workspace.CurrentCamera.FieldOfView}
end
function P.attach(r)
	local f=Instance.new("BindableFunction")
	f.Name="StudioProbe"
	f.OnInvoke=function(name,v,d)
		local a=r.current
		if name=="control" then r.pilot:override(v) return true end
		if name=="stats" then return metrics(r) end
		if name=="action" then return r.action(v,true,d) end
		if name=="dash" then return r.dash(v) end
		if name=="sprint" then return r.sprint(v) end
		if name=="set" then
			if r.settings[v]==nil or typeof(r.settings[v])~=typeof(d) then return false end
			r.settings[v]=d return true
		end
		if name=="replace" then
			local w,c=table.clone(C.Weapon),table.clone(C.Cape)
			w.Length=v c.Columns=d
			assert(r.replace(a.rig.model,w,c))
			return {columns=#a.cloth.chains,length=a.equip.model.Blade.Size.Z}
		end
		if name=="asset" then return r.replace(a.rig.model,v,d) end
		if name=="stress" then
			local count=0
			for m,b in r.actors do
				local action=v or M.Order[1+(count%#M.Order)]
				if r.play(m,action,{force=true,direction=count%2==0 and 1 or -1}) then count+=1 end
			end
			return count
		end
		if name=="reset" then
			for k,val in C.Settings do r.settings[k]=val end
			return r.replace(a.rig.model,C.Weapon,C.Cape)
		end
		error("Unknown probe command")
	end
	f.Parent=r.folder
end
return P
end,
["ReplicatedStorage/OneFrame/Protocol"]=function(script,require)
local T=require(script.Parent.Tuning)
local S=require(script.Parent.Simulation)
local P={}
local function finite(n) return typeof(n)=="number" and n==n and math.abs(n)<1e12 end
local function vector(v,r) return typeof(v)=="Vector3" and v.Magnitude<=r end
local fields={move=true,attack=true,yaw=true,up=true,step=true,jump=true,sprint=true,fly=true}
local function sanitize(i)
	if typeof(i)~="table" then return end
	for k in i do if not fields[k] then return end end
	if not vector(i.move,1.01) or not finite(i.yaw) or math.abs(i.yaw)>3.15
		or not finite(i.attack) or i.attack%1~=0 or i.attack<0 or i.attack>S.AttackCount
		or not finite(i.up) or math.abs(i.up)>1 then return end
	for _,k in {"step","jump","sprint","fly"} do if typeof(i[k])~="boolean" then return end end
	return {move=Vector3.new(i.move.X,0,i.move.Z),yaw=i.yaw,attack=i.attack,
		fly=i.fly,up=if i.fly then i.up else 0,sprint=i.sprint,jump=i.jump,step=i.step}
end
local function valid(rec,now,seq,stamp)
	return finite(seq) and finite(stamp) and seq%1==0 and seq>rec.seq and seq<=rec.seq+1200
		and stamp>=now-T.Horizon and stamp<=now+.14 and stamp>=rec.stamp
end
local function take(rec,now,seq,stamp)
	local b=math.min(12,rec.budget+math.max(0,now-rec.recv)*45)
	if b<1 then return end
	rec.seq=seq rec.stamp=stamp rec.recv=now rec.budget=b-1
	return true
end
-- One reliable envelope holds one or two consecutive tick samples. Never
-- authorize additional integration time from an envelope or a sequence jump.
function P.enqueue(rec,now,seq,stamp,latest,earlier)
	if not valid(rec,now,seq,stamp) then return end
	local count=earlier~=nil and 2 or 1
	if seq-count<rec.seq or #rec.pending+count>T.PendingLimit then return end
	local a=sanitize(latest)
	local b=if count==2 then sanitize(earlier) else nil
	if not a or (count==2 and not b) or not take(rec,now,seq,stamp) then return end
	if b then table.insert(rec.pending,{seq=seq-1,i=b,time=stamp-1/T.Hz}) end
	table.insert(rec.pending,{seq=seq,i=a,time=stamp})
	return true
end
function P.consume(rec,now)
	local q=rec.pending
	while #q>0 and q[1].time<now-T.Horizon do table.remove(q,1) end
	if #q>0 then
		local command=table.remove(q,1)
		rec.applied=command.seq rec.input=command.i
	else
		if now-rec.recv>T.Expire then rec.input={yaw=rec.s.yaw,fly=rec.s.flight} end
		rec.input.jump=false rec.input.step=false rec.input.attack=0
	end
	return rec.input
end
-- Convenience entry point for the one-sample deterministic harness.
function P.accept(rec,now,seq,stamp,i)
	rec.pending=rec.pending or {}
	if not P.enqueue(rec,now,seq,stamp,i) then return end
	P.consume(rec,now)
	return true
end
local vectors={"lastPoint","lastNormal","lastImpulse","pos","vel","omega","aim","desired","swingFrom","dir","normal","linear","angular","impulse","correction"}
local scalars={"lastEngagement","clock","carry","yaw","turn","engaged","active","stability","step","stepLeft","cool","vitality","exertion","burst","land","groundAge","gripStrength","attackId","lastAttackId","attackStart","attackCooldown",
	"buffer","bufferUntil","counterUntil","dashClock","reactId","reactStart","reactDirX","reactDirZ","reactPower","reactSide","poise","poiseClock","invulnUntil","lastHitClock",
	"flightPhase","flightBank","flightPitch","flightAlt","flightBoost","flightClock","flightLock"}
local flags={"flight","ground","drive","contact","weaponDrawn"}
local size=(#vectors*3+#scalars+18+10)*4+#flags
function P.pack(s)
	local b=buffer.create(size)
	local at=0
	local function put(v) buffer.writef32(b,at,v) at+=4 end
	local function vec(v) put(v.X) put(v.Y) put(v.Z) end
	for _,k in vectors do vec(s[k]) end
	for _,k in scalars do put(s[k]) end
	for n=2,4 do vec(s.arms[n]) vec(s.limbVel[n]) end
	for _,n in s.injury do put(n) end
	for _,n in s.stress do put(n) end
	for _,k in flags do buffer.writeu8(b,at,s[k] and 1 or 0) at+=1 end
	return b
end
function P.unpack(b)
	local s=S.new(Vector3.zero,0)
	local at=0
	local function get() local v=buffer.readf32(b,at) at+=4 return v end
	local function vec() return Vector3.new(get(),get(),get()) end
	for _,k in vectors do s[k]=vec() end
	for _,k in scalars do s[k]=get() end
	for n=2,4 do s.arms[n]=vec() s.limbVel[n]=vec() end
	for i=1,6 do s.injury[i]=get() end
	for i=1,4 do s.stress[i]=get() end
	for _,k in flags do s[k]=buffer.readu8(b,at)==1 at+=1 end
	S.geometry(s)
	s.oldTip,s.oldBase=s.tip,s.base
	return s
end
return P
end,
["ReplicatedStorage/OneFrame/Rig"]=function(script,require)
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

end,
["ReplicatedStorage/OneFrame/Runtime"]=function(script,require)
-- ONE FRAME | client director and public event interface
local RS=game:GetService("RunService")
local Players=game:GetService("Players")
local Tags=game:GetService("CollectionService")
local me=Players.LocalPlayer
local root=script.Parent
local C=require(root.Config)
local Rig=require(root.Rig)
local Cloth=require(root.Cloth)
local E=require(root.Equipment)
local FX=require(root.FX)
local Director=require(root.VFX.Director)
local Camera=require(root.Camera)
local Motion=require(root.Motion)
local Prediction=require(root.Prediction)
local L=require(root.Locomotion)
local D=require(root.Dynamics)
local V,CF=Vector3.new,CFrame.new
local R={actors={},links={},pending={},bindingReason=nil,bindingStatus=nil,settings=table.clone(C.Settings),studio=RS:IsStudio(),stats={}}
local function now() return workspace:GetServerTimeNow() end
local function link(signal,f)
	local h=signal:Connect(f)
	table.insert(R.links,h)
	return h
end
local function folder(n,parent)
	local p=Instance.new("Folder")
	p.Name=n p.Parent=parent return p
end
local function remove(model)
	R.pending[model]=nil
	local a=R.actors[model]
	if not a then return end
	if a==R.current then
		if R.sprinting then R.sprint(false) end
		R.current=nil
		R.bindingReason=nil
		R.bindingStatus=nil
	end
	for _,b in R.actors do if b.near==a then b.near=nil end if b.opponent==model then b.opponent=nil end end
	Director.detach(a)
	a.rig:destroy()
	a.folder:Destroy()
	R.actors[model]=nil
end
local function queue(m)
	if m and not R.actors[m] then
		R.pending[m]=os.clock()+12
		if m==me.Character then R.bindingReason=nil R.bindingStatus=nil end
	end
end
local function build(model)
	if R.actors[model] then return end
	local rig,reason=Rig.new(model)
	if not rig then
		if me.Character==model then R.bindingReason=reason end
		return
	end
	if me.Character==model then R.bindingReason=nil R.bindingStatus=nil end
	local own=me.Character==model
	local a={rig=rig,localPlayer=own,npc=Tags:HasTag(model,"OF_Dummy"),folder=folder(model.Name,R.folder),
		camera=R.camera,fx=R.fx,state=Motion.new(),settings=R.settings,elapsed=0,lod=0,quality=1,weapon=C.Weapon}
	rig:show(true)
	a.equip=E.new(a,a.weapon)
	a.cloth=Cloth.new(a,C.Cape)
	L.init(a)
	Director.attach(a)
	R.actors[model]=a
	R.pending[model]=nil
	if own then R.current=a end
end
function R.replace(model,weapon,cape)
	local a=R.actors[model]
	if not a then return false end
	if weapon then
		local new=E.new(a,weapon)
		a.equip:destroy() a.equip=new a.weapon=weapon
	end
	if cape then
		local new=Cloth.new(a,cape)
		a.cloth:destroy() a.cloth=new
	end
	return true
end
function R.mask(model,weights)
	local a=R.actors[model]
	if a then a.rig.mask=weights end
end
function R.opponent(model,other)
	local a=R.actors[model]
	if a then a.opponent=other end
end
-- Apply a server-timed cosmetic event. Never computes damage, movement or hitboxes.
function R.play(model,name,options)
	local a=R.actors[model]
	if not a or a.rig.h.Health<=0 then return false end
	local o=options or {}
	local t=o.time or now()
	if name=="Dash" then R.stepPulse=true return true end
	if name=="Release" then Motion.release(a.state,t) return true end
	if name=="Jump" then a.jumpPulse=true return true end
	local ok=Motion.start(a.state,name,t,o)
	if ok then
		a.equip:clear()
		a.impact=nil
	end
	return ok
end
function R.action(name,force,direction,hold)
	if not R.studio or not R.current then return false end
	return R.play(R.current.rig.model,name,{speed=R.settings.Speed,force=force,direction=direction or 0,hold=hold})
end
function R.sprint(on) if R.studio then R.sprinting=on end end
function R.dash() if R.studio then R.stepPulse=true return true end end
local function onStrike(a,m)
	local r,x,e=a.rig,a.state,a.equip
	local v=r.root.CFrame.LookVector
	local point=x.contact or (e.b and e.b:Lerp(e.t,.67) or r.root.Position+v*2)
	if m.contact then
		local other=a.near and a.near.equip
		if not x.contact and e.t and other and other.t then
			local mid,dist=D.closest(e.b,e.t,other.b,other.t)
			if dist<2 then point=mid end
		end
		local perfect=m.name=="Parry"
		a.fx:contact(point,v,perfect,e.model)
		if a.localPlayer then a.camera:kick(V(.38,.18+x.dir*.5,.41),perfect) end
		if perfect and a.settings.Hitstop then a.freeze=now()+.034 end
	elseif m.heavy then
		a.fx:line(point-v*1.5,point+v*3,Color3.fromRGB(255,199,122),.25,.117,Vector3.yAxis*.35)
		if a.localPlayer then a.camera:kick(V(-.71,.07,.52)) end
		a.impact=now()+m.t[2]*.74/x.rate
	elseif m.reaction and a.localPlayer then
		a.camera:kick(V(.57,x.dir*.7,-.27)*x.power,false,m.name=="Break")
	end
end
local function simulate(dt)
	local stamp=now()
	for m,deadline in R.pending do
		if deadline<os.clock() then
			R.pending[m]=nil
			if m==me.Character and not R.current then R.bindingStatus=R.bindingReason or "Character did not load" end
		elseif m:IsDescendantOf(workspace) then
			build(m)
		end
	end
	local cam=workspace.CurrentCamera
	if not cam then return end
	local pre=os.clock()
	for m,a in R.actors do
		local r=a.rig
		if not m:IsDescendantOf(workspace) or not r.root.Parent or r.h.Health<=0 or not m:FindFirstChild("Torso") then remove(m) continue end
		if a.localPlayer then Prediction.predict(a,R,dt) else Prediction.remote(a) end
		local d=if a.localPlayer then 0 else (r.root.Position-cam.CFrame.Position).Magnitude
		a.lod=if d<C.Near then 0 elseif d<C.Mid then 1 elseif d<C.AnimationRange then 2 else 3
		if a.lod==3 then
			if a.folder.Parent then a.folder.Parent=nil a.equip:clear() r:show(false) end
			continue
		elseif not a.folder.Parent then a.folder.Parent=R.folder r:show(true) end
		a.elapsed+=dt
		local period=if a.lod==0 then 0 elseif a.lod==1 then 1/30 else 1/15
		if a.elapsed<period or stamp<(a.freeze or 0) then continue end
		local h=math.clamp(a.elapsed,1/1000,.18)
		a.elapsed=0
		a.quality=R.fx.quality
		r:show(true)
		L.update(a,h,stamp)
		if a.settings.Effects and a.state.strike then a.pendingStrike=a.state.strike end
	end
	R.stats.pose=(os.clock()-pre)*1e3
end
local function render(dt)
	simulate(dt)
	local pre=os.clock()
	local stamp=now()
	if R.settings.Effects then R.camera:render(R.current,dt) end
	R.fx:update(dt)
	Director.tick(dt)
	for _,a in R.actors do
		if a.lod==3 or not a.state.pose then
			if a.v and (a.v.wind.wasMoving or a.v.slash and a.v.slash.active) then Director.update(a,dt,stamp) a.v.wind:update(dt,3,0) a.v.slash:cancel() end
			continue
		end
		local show=a.fx:allow(a.rig.root.Position)
		a.equip:update(dt,show)
		a.cloth:update(dt)
		Director.update(a,dt,stamp)
		if a.pendingStrike then local move=a.pendingStrike a.pendingStrike=nil onStrike(a,move) end
		if a.impact and stamp>=a.impact then
			if a.floor then a.fx:land(a.hitGround,1.14,a.vel) end
			a.impact=nil
		end
		if show then a.fx:motion(a,stamp) end
	end
	if R.ui then R.ui:update(dt) end
	R.stats.render=(os.clock()-pre)*1e3
end
function R.start()
	if R.folder then return end
	R.folder=folder("OF_Local",workspace)
	R.fx=FX.new(folder("Pool",R.folder),R.settings)
	R.camera=Camera.new(R.settings)
	Director.start(R,R.folder)
	task.spawn(function()
		local strike=root:WaitForChild("Strike",30)
		if strike and R.folder then Director.listen(strike) end
	end)
	Prediction.start(R,link)
	local watches={}
	local function follow(p)
		-- Subscribe before reading Character so a spawn between those operations
		-- cannot be missed, leaving the R6 lab waiting forever.
		watches[p]={p.CharacterAdded:Connect(queue),p.CharacterRemoving:Connect(remove)}
		if p.Character then queue(p.Character) end
	end
	local function unwatch(p)
		for _,h in watches[p] or {} do h:Disconnect() end
		watches[p]=nil
		if p.Character then remove(p.Character) end
	end
	R.unwatch=unwatch
	link(Players.PlayerAdded,follow)
	link(Players.PlayerRemoving,unwatch)
	for _,p in Players:GetPlayers() do follow(p) end
	link(Tags:GetInstanceAddedSignal("OF_Dummy"),queue)
	link(Tags:GetInstanceRemovedSignal("OF_Dummy"),remove)
	for _,m in Tags:GetTagged("OF_Dummy") do queue(m) end
	link(RS.PreAnimation,function() for _,a in R.actors do a.rig:releaseAnimator() end end)
	link(RS.PreSimulation,function() for _,a in R.actors do a.rig:readAnimator() end end)
	RS:BindToRenderStep("OF_Reset",Enum.RenderPriority.Camera.Value-1,function() R.camera:restore() end)
	RS:BindToRenderStep("OF_Visual",Enum.RenderPriority.Camera.Value+2,render)
	if R.studio and C.StudioControls then
		R.ui=require(root.Console).new(R,link)
		require(root.Probe).attach(R)
	end
end
function R.stop()
	for _,h in R.links do h:Disconnect() end
	table.clear(R.links)
	for _,p in Players:GetPlayers() do R.unwatch(p) end
	RS:UnbindFromRenderStep("OF_Reset") RS:UnbindFromRenderStep("OF_Visual")
	for m in R.actors do remove(m) end
	if R.ui then R.ui:destroy() R.ui=nil end
	Director.stop()
	R.pilot:destroy() R.camera:destroy() R.folder:Destroy() R.folder=nil
	table.clear(R.pending)
end
return R
end,
["ReplicatedStorage/OneFrame/Simulation"]=function(script,require)
-- Single fixed-step character. All distances in studs, all angles in radians.
local D=require(script.Parent.Dynamics)
local T=require(script.Parent.Tuning)
local Motion=require(script.Parent.Motion)
local Routes=require(script.Parent.Route.Routes)
local Reactions=require(script.Parent.Route.Reactions)
local F=require(script.Parent.Flight)
local S={}
S.AttackOrder=Motion.AttackOrder
S.AttackIds=Motion.AttackIds
S.AttackCount=#Motion.AttackOrder+Routes.IntentCount -- direct moves + route intents (Light, Strong)
S.Intents=Routes.IntentIds
S.MaxOmega=T.MaxOmega
local V,CF,A=Vector3.new,CFrame.new,CFrame.Angles
local Z,Y=Vector3.zero,Vector3.yAxis
local cap,clamp,unit=D.limit,math.clamp,D.unit
local h=1/T.Hz
local function planar(v) return V(v.X,0,v.Z) end
function S.root(s) return CF(s.pos)*A(0,s.yaw,0) end
function S.localBlade(a,speed,effort)
	local rot=A(0,a.X,0)*A(a.Y,0,-a.X*.25)
	-- Neutral grip stays near the sternum so the R6 offhand can reach the hilt.
	-- Sprint carry moves the joined hands only slightly rearward; the sword keeps
	-- following the body instead of being left behind at the old hip anchor.
	local low=V(.48+.10*speed,.50-.06*speed,-.40+.16*speed)
	local extension=1.31+.46*a.Z
	local shoulderYaw=.37*clamp(a.X,-1.45,1.45)*effort
	local shoulder=A(0,shoulderYaw,0)*V(1.4,.56,-.11)-Vector3.zAxis*(.14*effort+.43*speed)
	local desired=A(0,a.X*.68,0)*A(a.Y*.68-.135,0,0)
	local arm=unit((low-shoulder):Lerp(desired.LookVector*extension,effort),-Y)
	local grip=shoulder+arm*((low-shoulder).Magnitude*(1-effort)+extension*effort)
	-- R6 crossovers stay in front of the chest, with a finite shoulder reach.
	grip=V(grip.X,grip.Y,math.min(grip.Z,-.93*D.ease((1.26-grip.X)/.57)))
	return grip,rot
end
function S.geometry(s)
	local root=S.root(s)
	local grip,rot=S.localBlade(s.aim,s.carry,s.engaged)
	s.grip=root*grip
	s.rotation=root.Rotation*rot
	s.base=s.grip+s.rotation.LookVector*T.Pivot
	s.tip=s.base+s.rotation.LookVector*T.Length
	s.center=s.grip+s.rotation.LookVector*T.Balance
end
function S.new(pos,yaw)
	local s={pos=pos,yaw=yaw or 0,vel=Z,turn=0,omega=Z,aim=T.Idle,desired=T.Idle,engaged=0,carry=0,
		active=1,arms={Z,Z,Z,Z},limbVel={Z,Z,Z,Z},stability=1,injury={0,0,0,0,0,0},
		attackId=0,lastAttackId=0,attackStart=-1,attackCooldown=0,swingFrom=T.Idle,weaponDrawn=false,
		flight=false,ground=true,normal=Y,step=0,clock=0,stepLeft=0,cool=0,dir=Z,
		vitality=100,exertion=100,burst=100,gripStrength=T.Grip,stress={0,0,0,0},
		impulse=Z,correction=Z,material=Enum.Material.Air,land=0,metal=Z,linear=Z,
		angular=Z,groundAge=0,contact=false,lastEngagement=-1,lastPoint=Z,lastNormal=Y,lastImpulse=Z,drive=false,
		-- authored-route state (all packed by Protocol so prediction and server agree)
		buffer=0,bufferUntil=0,counterUntil=0,dashClock=-1e6,
		reactId=0,reactStart=-1,reactDirX=0,reactDirZ=0,reactPower=1,reactSide=1,
		poise=0,poiseClock=0,invulnUntil=0,lastHitClock=-1e6}
	F.init(s)
	S.geometry(s)
	s.oldBase,s.oldTip=s.base,s.tip
	return s
end
-- Fixed calibration reference in the Studio lab. It never tracks an opponent.
function S.reference(cf)
	local _,yaw=cf:ToOrientation()
	local s=S.new(cf.Position,yaw)
	s.fixed=true
	s.aim=V(1.18,.055,.54) s.desired=s.aim s.engaged=1
	S.geometry(s)
	s.oldBase,s.oldTip=s.base,s.tip
	return s
end
function S.copy(s)
	local t=table.clone(s)
	for _,k in {"arms","limbVel","injury","stress"} do t[k]=table.clone(s[k]) end
	return t
end
function S.world(model)
	local p=RaycastParams.new()
	p.RespectCanCollide=true
	p.FilterDescendantsInstances={model}
	return p
end
local function resolve(s,delta,p)
	local pos=s.pos
	s.contact=false
	s.unembed=false
	s.correction=Z
	local prior=s.ground
	s.ground=false
	if p then
		local xz=planar(delta)
		-- Sweep the lower and upper body separately, then retain the tangential part.
		if xz.Magnitude>1e-5 then
			local hit
			for _,y in {-1.54,-.23,1.04} do
				local q=workspace:Spherecast(pos+Y*y,T.Radius,xz,p)
				if q and q.Normal.Y<.62 and (not hit or q.Distance<hit.Distance) then hit=q end
			end
			if hit then
				local n=unit(planar(hit.Normal),-xz.Unit)
				local travel=xz.Unit*math.max(0,hit.Distance-.015)
				local slide=xz-travel
				s.correction=-n*math.min(0,slide:Dot(n))
				xz=travel+cap(slide+s.correction,.4)
				s.vel-=n*math.min(0,s.vel:Dot(n))
				s.contact=true s.normal=hit.Normal
			end
			pos+=xz
		end
		if delta.Y>0 then
			local roof=workspace:Spherecast(pos+Y*1.14,.82,Y*delta.Y,p)
			if roof then
				delta=Y*math.max(0,roof.Distance-.01) s.vel=planar(s.vel)
				s.contact=true s.normal=roof.Normal
			end
		end
	else pos+=planar(delta) end
	local plane=0
	local normal=Y
	if p then
		local depth=T.Height+math.max(0,-delta.Y)+(prior and .53 or .045)
		local q=workspace:Raycast(pos,-Y*depth,p)
		plane=-math.huge
		if q and q.Normal.Y>.56 then
			local intrusion=q.Position.Y+T.Height-pos.Y
			if intrusion>T.StrideRise+.001 and delta.Y<=0 then
				local under=workspace:Raycast(s.pos,-Y*depth,p)
				if under and under.Position.Y+T.Height-s.pos.Y<=T.StrideRise+.001 then
					-- A ledge above the step budget blocks the horizontal move.
					local stop=s.pos-pos
					pos=s.pos q=under s.contact=true
					s.normal=unit(stop,Y) s.correction+=stop
					s.vel=Y*s.vel.Y
				else
					-- Existing overlap (spawn or edited support). Recover gradually,
					-- never treat this correction as player-generated momentum.
					local shift=Y*math.min(.42,intrusion)
					s.unembed=true s.contact=true s.normal=q.Normal s.correction+=shift
					s.pos=pos+shift s.vel=Z s.ground=true
					return
				end
			end
			plane=q.Position.Y normal=q.Normal s.material=q.Material
		end
	end
	pos+=Y*delta.Y
	local drop=plane+T.Height-pos.Y
	if delta.Y<=0 and drop>=-(prior and .53 or .01) and drop<=T.StrideRise+math.abs(delta.Y) then
		if not prior then s.land=clamp(-s.vel.Y/52,0,1) end
		s.ground=true
		pos+=Y*drop s.vel=planar(s.vel)
		if not s.contact then s.normal=normal end
	end
	s.pos=pos
end
-- Authored-route helpers --------------------------------------------------------------
local function routeOf(s)
	if s.attackId>0 and s.attackStart>=0 then
		local name=Motion.AttackOrder[s.attackId]
		return name,(s.clock-s.attackStart)*h
	end
end
S.routeOf=routeOf
local function reactionOf(s)
	if s.reactId>0 and s.reactStart>=0 then
		local name=Reactions.Order[s.reactId]
		local t=(s.clock-s.reactStart)*h
		local d=name and Reactions.Defs[name]
		if d and t<d.dur then return name,t,d end
	end
end
S.reactionOf=reactionOf
-- Server-only entry point (also callable by deterministic tests): begin an authored reaction.
function S.react(s,name,dx,dz,power,side)
	local id=Reactions.Ids[name]
	if not id then return false end
	F.abort(s)
	local m=math.sqrt(dx*dx+dz*dz)
	if m<1e-4 then dx,dz=0,1 m=1 end
	s.reactId=id s.reactStart=s.clock+1
	s.reactDirX=dx/m s.reactDirZ=dz/m
	s.reactPower=power or 1 s.reactSide=side or 1
	s.attackId=0 s.buffer=0 s.stepLeft=0
	s.lastHitClock=s.clock
	local d=Reactions.Defs[name]
	if d.invuln>0 then s.invulnUntil=s.clock+1+math.ceil((d.dur+d.invuln)*T.Hz) end
	return true
end
function S.openCounter(s)
	s.counterUntil=s.clock+math.ceil(Routes.CounterWindow*T.Hz)
end
function S.invulnerable(s) return s.clock<s.invulnUntil end

local function move(s,i,p)
	local routeName,routeT=routeOf(s)
	local react,reactT,reactDef=reactionOf(s)
	local stunned=react~=nil and reactT<reactDef.stun
	if react then F.abort(s) else F.edge(s,i) end
	local delta=if stunned then 0 else D.wrap((i.yaw or s.yaw)-s.yaw)
	s.turn+=clamp(delta*16-s.turn,-h*92,h*92)
	s.turn=clamp(s.turn,-8,8)
	-- Authored rotation profile: turn authority depends on the route phase.
	local turnLimit=if routeName and not stunned then Routes.turnLimit(routeName,routeT) else nil
	if turnLimit then s.turn=clamp(s.turn,-turnLimit,turnLimit) end
	local reactYaw=0
	if stunned or react then
		local _sp,yawRate=Reactions.sample(react,reactT+h*.5,h,s.reactPower,s.reactSide)
		reactYaw=yawRate
		if stunned then s.turn=0 end
	end
	s.yaw=D.wrap(s.yaw+s.turn*h+reactYaw*h)
	s.cool=math.max(0,s.cool-h)
	s.stepLeft=math.max(0,s.stepLeft-h)
	s.land=math.max(0,s.land-3.6*h)
	local heading=cap(planar(i.move or Z),1)
	if stunned then heading=Z end
	local direction=cap(heading+Y*(if s.flight then i.up or 0 else 0),1)
	local canDash=not stunned and Routes.canDash(routeName,routeT or 0)
	if i.step and s.cool<=0 and s.burst>=T.StepCost and canDash then
		s.dir=unit(direction,A(0,s.yaw,0).LookVector)
		s.stepLeft=T.Duration s.cool=T.Duration+T.Recovery
		s.dashClock=s.clock
		s.burst-=T.StepCost s.step+=1
	elseif s.cool==0 then s.burst=math.min(100,s.burst+h*6) end
	local v=s.vel
	local drive=(1-.18*math.max(s.injury[3],s.injury[4]))*(.75+.25*s.exertion/100)
	if react then
		-- Controlled reaction: authored push + launch, never random forces.
		local speed,_,launch=Reactions.sample(react,reactT+h*.5,h,s.reactPower,s.reactSide)
		local xz=planar(v)
		xz=V(s.reactDirX,0,s.reactDirZ)*speed -- authored: velocity is the profile, nothing else
		local vy=if launch>0 then launch else math.max(-94,v.Y-T.Gravity*h)
		v=xz+Y*vy
	elseif s.stepLeft>0 then
		local u=1-s.stepLeft/T.Duration
		local peak=.45+.55*D.ease(u/.19)-.69*D.ease((u-.69)/.31)
		local wanted=s.dir*(T.Flash*peak)
		if not s.flight and math.abs(s.dir.Y)<.01 then wanted+=Y*(v.Y-T.Gravity*h) end
		v+=cap(wanted-v,460*h)
	elseif s.flight then
		local gd=nil
		if p and s.flightPhase==4 then
			local q=workspace:Raycast(s.pos,-Y*80,p)
			gd=q and math.max(0,s.pos.Y-q.Position.Y-T.Height) or nil
		end
		v=F.step(s,i,h,v,gd,drive)
	else
		local speed=if i.sprint then T.Sprint else T.Walk
		local xz=planar(v)
		local accel=if heading.Magnitude<.1 then T.StopDecel elseif i.sprint and xz.Magnitude>=T.Walk-.5 then T.SprintAccel else T.WalkAccel
		local route=routeName and Routes.Routes[routeName]
		local jumpOk=not (route and not route.air and route.class~="util")
		if route and route.class~="util" then
			-- Authored movement profile replaces free steering for the length of the route.
			local sp,racc,rbrake=Routes.movement(routeName,routeT+h*.5) -- midpoint rule: exact authored distance
			local facing=A(0,s.yaw,0).LookVector
			local drift=heading*(if route.guard then T.Walk*.55 else T.Walk*.22)
			local wanted=drift+(if sp then facing*sp else Z)
			if sp and sp>0 and s.ground then
				xz=wanted -- authored push: the profile IS the velocity (exact distance)
			else
				local rate=if sp and sp>0 then racc else (rbrake or accel)
				xz+=cap(wanted-xz,h*drive*(if s.ground then rate else math.min(rate,150)))
			end
		else
			xz+=cap(heading*speed-xz,h*drive*(s.ground and accel or 34))
		end
		local vy=if i.jump and s.ground and jumpOk and not stunned then T.Jump else math.max(-94,v.Y-T.Gravity*h)
		v=xz+Y*vy
	end
	s.vel=cap(v,112)
	resolve(s,s.vel*h,p)
	if s.flightPhase>0 and s.ground and s.flightPhase~=1 then F.touchdown(s) end
	s.groundAge=if s.ground then s.groundAge+h else 0
	s.stability+=((s.ground and 1 or .67)-.26*s.land-.16*math.abs(s.turn)/8-s.stability)*.15
end
local function steer(s,i)
	local function aimFromPose(key)
		return V(math.rad(key[4] or 0),math.rad(key[5] or 0),clamp(.18+(.26-(key[3] or -.4))*.28,0,1))
	end
	local function curve(a,b,c,u,at)
		return V(Motion.through(a.X,b.X,c.X,u,at),Motion.through(a.Y,b.Y,c.Y,u,at),Motion.through(a.Z,b.Z,c.Z,u,at))
	end
	local elapsed=if s.attackStart>=0 then math.max(0,(s.clock-s.attackStart)*h) else 0
	local current=Motion.AttackOrder[s.attackId]
	local currentMove=current and Motion.Moves[current]
	s.attackCooldown=math.max(0,s.attackCooldown-h)
	-- Reactions own the body: authored attacks are cancelled and input is ignored while locked.
	local react,reactT=reactionOf(s)
	local locked=react~=nil and Reactions.attackLocked(react,reactT)
	if locked then
		s.attackId=0 current=nil currentMove=nil elapsed=0 s.buffer=0
	end
	if s.attackId>0 and currentMove and elapsed>=currentMove.total then current=nil end
	local requested=i.attack or 0
	local fresh=requested>0
	-- Input buffer: a request that arrived slightly early is replayed until its window opens.
	if requested==0 and s.buffer>0 then
		if s.clock<=s.bufferUntil then requested=s.buffer else s.buffer=0 end
	end
	local A=Motion.AttackIds
	local drawVariants={[A.Draw]=true,[A.DrawQuick]=true,[A.DrawCombat]=true,[A.DrawSlow]=true}
	local sheathVariants={[A.Sheathe]=true,[A.SheatheSlow]=true,[A.SheathePostCombat]=true}
	local function pickDraw()
		if i.sprint==true then return A.DrawQuick end
		if s.counterUntil>s.clock then return A.DrawCombat end
		return A.Draw
	end
	if requested==A.Chiburi then
		if not s.weaponDrawn then requested=0 end
	elseif sheathVariants[requested] then
		if not s.weaponDrawn then requested=0
		elseif requested==A.Sheathe then
			local last=s.lastAttackId
			local recentCombat=last>0 and not drawVariants[last] and not sheathVariants[last] and last~=A.Chiburi
				and last~=A.Recover and (s.clock-s.attackStart)*h<4
			if recentCombat then requested=A.SheathePostCombat end
		end
	elseif drawVariants[requested] then
		if s.weaponDrawn then requested=0
		elseif requested==A.Draw then requested=pickDraw() end
	elseif requested>0 and not s.weaponDrawn then
		requested=pickDraw()
	end
	if requested>0 and requested<=S.AttackCount and not locked then
		local mv=i.move or Z
		local fwd,side=Routes.relative(mv.X,mv.Z,s.yaw)
		local counter=s.counterUntil>s.clock
		local ctx={current=current,grounded=s.ground,sprint=i.sprint==true,fwd=fwd,side=side,counter=counter,recentParry=counter,
			dashAge=if s.stepLeft>0 or s.cool>.11 then (s.clock-s.dashClock)*h else nil}
		local name,_,edge=Routes.resolve(requested,ctx)
		local nextMove=name and Motion.Moves[name]
		local route=name and Routes.Routes[name]
		if nextMove then
			local ok,bufferable=Routes.canStart(current,elapsed,name,edge,ctx)
			if ok and s.attackCooldown>h then ok=false bufferable=s.attackCooldown<=Routes.BufferLead end
			if ok and route.stamina and s.exertion<route.stamina then ok=false bufferable=false end
			if ok then
				s.attackId=Motion.AttackIds[name]
				s.lastAttackId=s.attackId
				s.attackStart=s.clock
				s.swingFrom=s.aim
				s.attackCooldown=Routes.MinRepeat
				s.buffer=0
				if name=="Parry" then s.counterUntil=0 end
				currentMove=nextMove current=name
				elapsed=0
			elseif bufferable and fresh then
				s.buffer=requested
				s.bufferUntil=s.clock+math.ceil(Routes.BufferHold*T.Hz)
			end
		end
	end
	local attacking=currentMove~=nil and elapsed<currentMove.total
	local target=T.Idle
	if attacking then
		local t1,t2,t3,t4=table.unpack(currentMove.t)
		local load,cut,exit=table.unpack(currentMove.keys)
		local first,contact,last=aimFromPose(load),aimFromPose(cut),aimFromPose(exit)
		if elapsed<t1 then
			target=s.swingFrom:Lerp(first,D.ease(elapsed/t1))
		elseif elapsed<t1+t2 then
			local u=clamp((elapsed-t1)/t2,0,1)
			target=curve(first,contact,last,u,currentMove.contactAt or .5)
		elseif elapsed<t1+t2+t3 then
			local u=clamp((elapsed-t1-t2)/t3,0,1)
			target=last+(last-contact)*(.07*math.sin(math.pi*u)^2)
		else
			local u=clamp((elapsed-t1-t2-t3)/math.max(t4,.001),0,1)
			target=last:Lerp(T.Idle,D.ease(u))
		end
	else
		if currentMove and currentMove.equip==true and elapsed>=currentMove.total then s.weaponDrawn=true end
		if currentMove and currentMove.equip==false and elapsed>=currentMove.total then s.weaponDrawn=false end
		s.attackId=0
		if s.weaponDrawn then
			local recent=s.lastAttackId>0 and (s.clock-s.attackStart)*h<5
			target=if s.exertion<25 then T.StanceLow elseif recent then T.StancePost else T.Idle
		end
	end
	-- A single authored action owns the sword. Direct limb and aim fields are ignored.
	s.active=1
	s.drive=attacking
	s.engaged=clamp(s.engaged+h*(attacking and 6.5 or -5.5),0,1)
	s.desired=target:Max(T.MinAim):Min(T.MaxAim)
	for n=2,4 do s.arms[n]=Z s.limbVel[n]=Z end
	local power=(.6+.4*s.exertion/100)*(.62+.38*s.stability)*(1-.30*s.injury[1])
	local acceleration=if attacking then (s.desired-s.aim)*316-s.omega*24 else -s.omega*8
	local torque=cap(acceleration*T.Inertia,T.Torque*power*s.gripStrength)
	s.omega=cap(s.omega+torque*(h/T.Inertia),T.MaxOmega)
	local q=s.aim+s.omega*h
	s.aim=q:Max(T.MinAim):Min(T.MaxAim)
	s.omega=V(q.X==s.aim.X and s.omega.X or 0,q.Y==s.aim.Y and s.omega.Y or 0,q.Z==s.aim.Z and s.omega.Z or 0)
	s.exertion=clamp(s.exertion+h*((attacking and 3 or 9)-torque.Magnitude*.054-(s.stepLeft>0 and 15 or 0)-F.drain(s)),0,100)
end

function S.step(s,i,world)
	s.clock+=1
	if s.poise>0 and (s.clock-s.lastHitClock)*h>2 then s.poise=math.max(0,s.poise-18*h) end
	s.oldAim,s.oldYaw,s.oldCarry,s.oldEngaged=s.aim,s.yaw,s.carry,s.engaged
	s.oldBase,s.oldTip=s.base,s.tip
	local center=s.center
	s.impulse=Z
	move(s,i,world)
	steer(s,i)
	-- Authored get-up: a finished Knockdown chains into Recovery (deterministic; server + prediction).
	do
		local rn=reactionOf(s)
		if not rn and s.reactId>0 and s.reactStart>=0 then
			local pname=Reactions.Order[s.reactId]
			local pd=pname and Reactions.Defs[pname]
			if pd and pd.chain and (s.clock-s.reactStart)*h>=pd.dur then
				S.react(s,pd.chain,s.reactDirX,s.reactDirZ,.6,s.reactSide)
			end
		end
	end
	s.carry+=(D.ease((planar(s.vel).Magnitude-3)/21)-s.carry)*.17
	S.geometry(s)
	if s.unembed then s.oldBase=s.base s.oldTip=s.tip center=s.center end
	s.linear=cap((s.center-center)/h,164)*T.Mass
	s.angular=(Y*(s.omega.X+s.turn)+s.rotation.RightVector*s.omega.Y)*T.Inertia
end
return S

end,
["ReplicatedStorage/OneFrame/Tuning"]=function(script,require)
-- Experimental laboratory defaults. No prestige or entitlement modifies these.
-- Overhaul: restored natural hip/chest counter-rotation, subtle banking, and grounded weight drop.
return table.freeze({
	Hz=60, MaxBatch=6, InputHz=30, SnapshotHz=20, Expire=.32, Horizon=.5, History=42, PendingLimit=16,
	RearSwing=90, FrontSwing=90,
	-- Gait weight. Distances in studs. Raise Drop for a heavier footfall,
	-- raise Stride for a slower, longer step at the same movement speed.
	WalkStride=.10, SprintStride=3.15,
	WalkLead=.78, SprintLead=.96,
	WalkLift=.50, SprintLift=1.08,
	WalkDrop=.30, SprintDrop=.18, WalkRise=.11, SprintRise=.26,
	-- Upper body. Yaw is radians per unit of stride phase; arms swing about the shoulder.
	HipYaw=.13, ChestYaw=-.10, YawRun=1.35, Sway=.13, SwayRun=.10, Bank=.028, BankRun=.052, Nod=.032, NodRun=.095,
	ArmFront=.38, ArmFrontRun=1.74, ArmBack=.32, ArmBackRun=1.50, ArmLen=1.62, ArmLagRun=.09,
	-- Studs the leg pivot (and the resting feet) sit in front of the torso centre.
	LegFwd=.45, LegBack=.45, WalkLegFwd=.20, WalkLegBack=.19, ArmFwd=.35, ArmBackPivot=.35, WalkArmFwd=.14, WalkArmBack=.14, ArmOut=0, ArmOutRun=0,
	-- Step style: Hang >1 holds the foot up longer before it drops; Knee tips the toe up on the swing.
	Hang=1.55, Knee=.38,
	Walk=9, Sprint=25, WalkAccel=89, SprintAccel=18, StopDecel=82, Fly=18, Jump=42, Gravity=128, Flash=52, StepCost=22,
	Duration=.23, Recovery=.38, Height=3, Radius=.82, StrideRise=.64,
	Mass=1.1, Length=3.6, Pivot=.40, Balance=1.33, Inertia=2.2,
	MaxOmega=14, Torque=392, Grip=1, BodyMass=8, Reach=.96,
	-- Two-handed ready angle: blade tracks forward across the left shoulder line.
	Idle=Vector3.new(1.05,.28,.18), MinAim=Vector3.new(-2.65,-1.32,0),
	MaxAim=Vector3.new(2.48,1.46,1),
	-- Flight (authored, server-validated). Speeds studs/s, angles radians.
	FlySpeed=26, FlyBoostSpeed=42, FlyAccel=58, FlyBrake=88, FlyVert=16,
	FlyTakeoff=.5, FlyRise=12, FlyHoverRate=6, FlyCeiling=235,
	FlyDrain=11.4, FlyBoostDrain=2.2, FlyHoverDrain=10.2, FlyMin=12, FlyRecover=25,
	FlyTakeoffCost=8, FlyLandRate=17, FlyFlare=6, FlyBoostRate=3,
	FlyBankMax=.55, FlyBankGain=.07, FlyBankRate=7, FlyPitchMax=.34, FlyPitchGain=.012,
	StanceLow=Vector3.new(.92,.08,.10), StancePost=Vector3.new(1.14,.36,.22),
})

end,
["ReplicatedStorage/OneFrame/Route/Reactions"]=function(script,require)
-- ONE FRAME | Controlled hit-reaction library. Pure numbers, deterministic.
-- Every reaction is an authored displacement + rotation + lift profile. The
-- simulation samples it each tick; no physics forces are applied to victims.
local Routes=require(script.Parent.Routes)
local Rx={Defs={},Order={}}
local pi=math.pi
local GRAVITY=128 -- must equal Tuning.Gravity (asserted in tests)
Rx.Gravity=GRAVITY

local function def(name,d)
	d.name=name
	d.moveDur=d.moveDur or .2
	d.dist=d.dist or 0
	d.yaw=d.yaw or 0
	d.lift=d.lift or 0
	d.shape=d.shape or "burst"
	d.launchV=if d.lift>0 then math.sqrt(2*GRAVITY*d.lift) else 0
	d.anim=d.anim or "Hit"
	d.power=d.power or 1
	d.invuln=d.invuln or 0
	d.hitstop=d.hitstop or .03
	d.lockAttack=d.lockAttack or d.stun
	Rx.Defs[name]=d
	table.insert(Rx.Order,name)
end
--            stun = no input at all, lockAttack = no attacks (movement allowed afterwards), dur = total
def("LightHit",  {stun=.24,dur=.32,dist=.55,moveDur=.12,anim="Hit",power=.85,hitstop=.03})
def("HeavyHit",  {stun=.42,dur=.55,dist=1.5,moveDur=.20,anim="Hit",power=1.25,hitstop=.055})
def("SideHit",   {stun=.28,dur=.38,dist=.75,moveDur=.14,yaw=.55,anim="Hit",power=1.0,hitstop=.035})
def("RearHit",   {stun=.32,dur=.42,dist=1.0,moveDur=.16,yaw=0,anim="Hit",power=1.1,hitstop=.04,dirScale=1})
def("Stagger",   {stun=.60,dur=.78,dist=1.1,moveDur=.24,anim="Break",power=1.0,hitstop=.05})
def("Knockback", {stun=.62,dur=.80,dist=5.2,moveDur=.34,anim="Hit",power=1.45,hitstop=.06})
def("Launch",    {stun=.95,dur=1.15,dist=1.9,moveDur=.40,lift=5.6,yaw=-pi*.5,anim="Break",power=1.3,hitstop=.05})
def("Knockdown", {stun=1.30,dur=1.70,dist=4.4,moveDur=.32,anim="Break",power=1.6,hitstop=.075,invuln=.55,chain="Recovery"})
def("GuardBreak",{stun=.85,dur=1.05,dist=1.3,moveDur=.22,anim="Break",power=1.4,hitstop=.07})
def("GuardHit",  {stun=.10,dur=.18,dist=.45,moveDur=.10,anim="Hit",power=.5,hitstop=.04,lockAttack=.10})
def("Parried",   {stun=.45,dur=.60,dist=.9,moveDur=.18,anim="Break",power=1.1,hitstop=.09})
-- Authored get-up chained after Knockdown (rework v2). Controlled rise, brief invulnerability.
def("Recovery",  {stun=.30,dur=.55,dist=0,moveDur=.10,anim="Recover",power=.6,hitstop=0,invuln=.25,lockAttack=.30})

Rx.Ids={}
for i,n in Rx.Order do Rx.Ids[n]=i end

-- ctx: angle (0=attacker in front .. 180=behind, degrees), side (+1/-1), guarding,
--      airborne, poiseBroken, down (already knocked down)
function Rx.select(hint,ctx)
	if ctx.parrying then return "Parried" end
	if ctx.guarding then
		if hint=="Knockdown" or hint=="Heavy" or hint=="Knockback" or ctx.poiseBroken then return "GuardBreak" end
		return "GuardHit"
	end
	if ctx.airborne or hint=="Launch" then return "Launch" end
	if hint=="Knockdown" then return "Knockdown" end
	if hint=="Knockback" then return "Knockback" end
	if hint=="Stagger" or ctx.poiseBroken then return "Stagger" end
	local a=ctx.angle or 0
	if a>135 then return "RearHit" end
	if a>60 then return "SideHit" end
	if hint=="Heavy" then return "HeavyHit" end
	return "LightHit"
end

local shapes=Routes.Shapes
-- Sample at time t (seconds since reaction start).
-- returns pushSpeed (studs/s along push direction), yawRate (rad/s), launchV (nonzero only
-- on the first tick), active(bool)
function Rx.sample(name,t,h,power,side)
	local d=Rx.Defs[name]
	if not d then return 0,0,0,false end
	if t<0 or t>=d.dur then return 0,0,0,false end
	local speed,yaw,lv=0,0,0
	if d.dist>0 and t<d.moveDur then
		local u=t/d.moveDur
		speed=d.dist*(power or 1)/d.moveDur*shapes[d.shape](u)
		if d.yaw~=0 then yaw=d.yaw*(side or 1)/d.moveDur*shapes.bell(u) end
	end
	if d.launchV>0 and t<h then lv=d.launchV end
	return speed,yaw,lv,true
end
function Rx.stunned(name,t)
	local d=Rx.Defs[name]
	return d~=nil and t<d.stun
end
function Rx.attackLocked(name,t)
	local d=Rx.Defs[name]
	return d~=nil and t<d.lockAttack
end

-- Poise: damage accumulates, decays after 2s without hits. Returns new poise, broken.
function Rx.poise(current,add,limit)
	local p=current+add
	if p>=limit then return 0,true end
	return p,false
end
return Rx

end,
["ReplicatedStorage/OneFrame/Route/Routes"]=function(script,require)
-- ONE FRAME | Authored combat routes.
-- Pure data + pure functions (numbers only, no Roblox types) so the exact same
-- code runs in the server simulation, the client prediction and the headless tests.
--
-- A route = one authored action. Phases map 1:1 onto Motion.Moves[anim].t:
--   t[1] anticipation/load, t[2] strike (hitbox lives here), t[3] follow-through, t[4] recovery.
-- Times below are SECONDS FROM ATTACK START unless noted.
local Motion=require(script.Parent.Parent.Motion)
local R={Routes={},Intents={},IntentIds={}}

local base=#Motion.AttackOrder
R.IntentBase=base
for i,name in {"Light","Strong"} do R.Intents[i]=name R.IntentIds[name]=base+i end
R.IntentCount=#R.Intents

R.BufferLead=.10        -- seconds before a window opens during which input is remembered (v2: real dead-zone)
R.BufferHold=.40        -- hard cap a remembered input stays alive
R.DashCancelFrom=.0     -- per-route override below
R.MinRepeat=.10         -- global minimum spacing between two route starts
R.DashWindow=.50        -- seconds after a dash start in which Light becomes a Dash Attack
R.CounterWindow=.80     -- seconds a successful parry opens the counter route

-- helpers ------------------------------------------------------------------------
local function def(name,spec)
	local m=Motion.Moves[name]
	assert(m,"route "..name.." has no Motion move")
	spec.name=name
	spec.anim=spec.anim or name
	local t=m.t
	local strikeAt=t[1]
	local strikeEnd=t[1]+t[2]
	spec.t=t
	spec.total=m.total
	spec.strikeAt=strikeAt
	spec.strikeEnd=strikeEnd
	spec.impactAt=t[1]+t[2]*(m.contactAt or .5)
	spec.followEnd=t[1]+t[2]+t[3]
	spec.class=spec.class or "light"
	-- Hitbox: active slice of the strike phase, as fractions of t[2].
	local h=spec.hit
	if h then
		h.from=h.from or .12 h.to=h.to or .95
		h.start=t[1]+t[2]*h.from h.finish=t[1]+t[2]*h.to
		h.radius=h.radius or .55
		h.reach=h.reach or 1
	end
	-- Follow-up windows.  from/to are seconds from attack start.
	for _,f in spec.follow or {} do
		f.from=f.from or spec.impactAt
		f.to=f.to or spec.total
	end
	spec.dashCancel=spec.dashCancel or spec.followEnd
	spec.cost=spec.cost or 0
	R.Routes[name]=spec
	return spec
end
R.def=def

-- Movement profile shapes. Each integrates to 1 over u in [0,1].
local shapes={
	burst=function(u) return 3*(1-u)^2 end,                 -- explosive start, decays
	bell=function(u) return (math.pi/2)*math.sin(math.pi*u) end, -- smooth push
	ramp=function(u) return 2*u end,                        -- accelerates into strike
	flat=function(u) return 1 end,
}
R.Shapes=shapes

-- ROUTES ---------------------------------------------------------------------------
-- Light chain: Cross -> Reverse -> Diagonal -> Turn (finisher)
def("Cross",{class="light",damage=9,poise=9,
	hit={from=.10,to=.92,radius=.6},
	move={from=.06,to=.24,distance=1.7,shape="burst",accel=420,brake=110},
	rotate={assist=7.5,strike=.7,after=3.5,until_="strike"},
	reaction="Light",
	slash="FastHorizontal",
	follow={
		{go="Reverse",input="Light"},
		{go="Overhead",input="Strong",from=.20},
		{go="Thrust",input="Light",dir="forward",from=.20},
		{go="Rising",input="Light",dir="back",from=.20},
	},
	dashCancel=.30})
def("Reverse",{class="light",damage=10,poise=10,
	hit={from=.10,to=.92,radius=.6},
	move={from=.05,to=.25,distance=1.5,shape="burst",accel=420,brake=110},
	rotate={assist=6.5,strike=.6,after=3.5},
	reaction="Light",
	slash="ComboMulti",
	follow={
		{go="Diagonal",input="Light"},
		{go="Heavy",input="Strong",from=.22},
		{go="Rising",input="Light",dir="back",from=.20},
	},
	dashCancel=.30})
def("Diagonal",{class="light",damage=12,poise=14,
	hit={from=.08,to=.95,radius=.7},
	move={from=.06,to=.28,distance=2.1,shape="bell",accel=380,brake=100},
	rotate={assist=6,strike=.5,after=3},
	reaction="Stagger",
	slash="Diagonal",
	follow={
		{go="Turn",input="Light",from=.24},
		{go="Swing",input="Strong",from=.24},
	},
	dashCancel=.34})
def("Turn",{class="finisher",damage=20,poise=40,
	hit={from=.05,to=.95,radius=.95},
	move={from=.10,to=.42,distance=1.2,shape="bell",accel=300,brake=100},
	rotate={assist=4,strike=0,after=2.5,spin=true},
	reaction="Knockback",
	slash="Finisher",ground=true,
	follow={},
	dashCancel=.50})
-- Heavy route
def("Overhead",{class="heavy",damage=18,poise=30,stamina=14,
	hit={from=.10,to=.90,radius=.7},
	move={from=.10,to=.40,distance=2.0,shape="ramp",accel=300,brake=120},
	rotate={assist=5,strike=.3,after=2.5},
	reaction="Heavy",
	slash="HeavyVertical",ground=true,charge=true,
	follow={{go="Reverse",input="Light",from=.38}},
	dashCancel=.55})
def("Heavy",{class="heavy",damage=26,poise=45,stamina=22,
	hit={from=.05,to=.95,radius=.85},
	move={from=.34,to=.66,distance=2.4,shape="ramp",accel=300,brake=120},
	rotate={assist=4.5,strike=.2,after=2},
	reaction="Knockdown",
	slash="Charged",ground=true,charge=true,
	follow={{go="Swing",input="Strong",from=.55}},
	dashCancel=.62})
def("Swing",{class="finisher",damage=34,poise=70,stamina=26,
	hit={from=.05,to=.95,radius=.95},
	move={from=.28,to=.52,distance=2.6,shape="ramp",accel=300,brake=120},
	rotate={assist=4,strike=.2,after=2},
	reaction="Knockdown",
	slash="Finisher",ground=true,charge=true,
	follow={},
	dashCancel=.70})
-- Directional / launcher / thrust
def("Thrust",{class="light",damage=11,poise=12,
	hit={from=.05,to=.95,radius=.45,reach=1.08},
	move={from=.05,to=.20,distance=2.6,shape="burst",accel=520,brake=140},
	rotate={assist=8,strike=.4,after=3},
	reaction="Stagger",
	slash="Thrust",
	follow={{go="Reverse",input="Light",from=.22},{go="Lunge",input="Strong",from=.22}},
	dashCancel=.26})
def("Rising",{class="launcher",damage=13,poise=22,
	hit={from=.08,to=.95,radius=.65},
	move={from=.08,to=.30,distance=1.1,shape="burst",accel=380,brake=100},
	rotate={assist=6,strike=.5,after=3},
	reaction="Launch",
	slash="Diagonal",
	follow={{go="Aerial",input="Light",from=.28,air=true}},
	dashCancel=.40})
def("Aerial",{class="light",damage=12,poise=16,air=true,
	hit={from=.08,to=.95,radius=.7},
	move={from=.0,to=.2,distance=1.2,shape="bell",accel=300,brake=60},
	rotate={assist=7,strike=.8,after=3},
	reaction="Launch",
	slash="Aerial",
	follow={{go="Aerial",input="Light",from=.32,air=true},{go="Plunge",input="Strong",from=.30,air=true}},
	dashCancel=.40})
-- Aerial finisher: air-to-ground slam (rework v2)
def("Plunge",{class="finisher",damage=24,poise=55,stamina=18,air=true,
	hit={from=.10,to=.90,radius=.8},
	move={from=.05,to=.30,distance=1.6,shape="ramp",accel=300,brake=120},
	rotate={assist=5,strike=.3,after=2.5},
	reaction="Knockdown",
	slash="Plunge",ground=true,
	follow={},
	dashCancel=.55})
-- Dash attack
def("Lunge",{class="dash",damage=15,poise=20,stamina=10,
	hit={from=.05,to=.95,radius=.55,reach=1.06},
	move={from=.0,to=.30,distance=7.0,shape="ramp",accel=900,brake=160},
	rotate={assist=1.5,strike=.3,after=2.5},
	reaction="Knockback",
	slash="Thrust",ground=false,
	follow={{go="Reverse",input="Light",from=.30}},
	dashCancel=.46})
-- Defensive
def("Block",{class="guard",stamina=0,guard=true,
	move={from=0,to=.1,distance=0,shape="flat",accel=60,brake=60},
	rotate={assist=6,strike=6,after=6},
	follow={{go="Parry",input="Parry",from=0,to=.2}},
	dashCancel=.0})
def("Parry",{class="parry",stamina=8,
	parry={from=.052,to=.135},                   -- precise parry window (seconds from start)
	move={from=0,to=.1,distance=0,shape="flat",accel=60,brake=60},
	rotate={assist=6,strike=2,after=2},
	follow={
		{go="Riposte",input="Light",from=.135,needs="counter"},
		{go="Riposte",input="Strong",from=.135,needs="counter"},
	},
	dashCancel=.135})
def("Riposte",{class="counter",damage=22,poise=45,
	hit={from=.05,to=.95,radius=.7,reach=1.05},
	move={from=.06,to=.26,distance=2.6,shape="burst",accel=520,brake=130},
	rotate={assist=9,strike=.6,after=3},
	reaction="Knockback",
	slash="Finisher",
	follow={{go="Reverse",input="Light",from=.30},{go="Turn",input="Strong",from=.34}},
	dashCancel=.35})
-- Studio-only legacy studies stay reachable from idle with direct keys; no hitbox.
for _,n in {"Draw","Sheathe","Blocked","Miss","Hit","Break","Interrupt","Feint","Clash","DrawQuick","DrawCombat","DrawSlow","SheatheSlow","SheathePostCombat","Chiburi","Recover"} do
	def(n,{class="util",follow={},dashCancel=Motion.Moves[n].total})
end

-- QUERIES --------------------------------------------------------------------------
-- Map a request id to a route name. ctx is plain numbers/booleans:
--   current (route name or nil), grounded, sprint, dashAge (seconds since dash start or nil),
--   fwd/side (move input relative to facing, -1..1), counter (bool)
-- Returns routeName, input ("Light"/"Strong"/nil)
local function relative(mx,mz,yaw)
	-- Facing in this project: LookVector=(-sin yaw,0,-cos yaw), RightVector=(cos yaw,0,-sin yaw)
	local s,c=math.sin(yaw),math.cos(yaw)
	return mx*(-s)+mz*(-c), mx*c+mz*(-s)
end
R.relative=relative

function R.resolve(id,ctx)
	if id>base then
		local input=R.Intents[id-base]
		if not input then return nil end
		local cur=ctx.current and R.Routes[ctx.current]
		-- 1) explicit follow edges from the current route that match the held direction
		if cur then
			local fwd=ctx.fwd or 0
			local best
			for _,f in cur.follow do
				if f.input==input then
					local ok=true
					if f.dir=="forward" then ok=fwd>.55 elseif f.dir=="back" then ok=fwd<-.55 end
					if f.air and ctx.grounded then ok=false end
					if f.needs=="counter" and not ctx.counter then ok=false end
					if ok and (not best or f.dir) then best=f end
				end
			end
			if best then return best.go,input,best end
			return nil,input
		end
		-- 2) openers
		if input=="Light" then
			if not ctx.grounded then return "Aerial",input end
			if ctx.counter and ctx.recentParry then return "Riposte",input end
			if ctx.dashAge and ctx.dashAge<=R.DashWindow then return "Lunge",input end
			if ctx.sprint then return "Lunge",input end
			local fwd=ctx.fwd or 0
			if fwd<-.55 then return "Rising",input end
			return "Cross",input
		else
			if not ctx.grounded then return "Plunge",input end
			if ctx.counter and ctx.recentParry then return "Riposte",input end
			if ctx.dashAge and ctx.dashAge<=R.DashWindow then return "Heavy",input end
			return "Overhead",input
		end
	end
	return Motion.AttackOrder[id],nil
end

-- Can `name` begin right now?  elapsed is seconds since current route start.
-- Returns ok, bufferable.  bufferable=true means "not yet, but remember it".
function R.canStart(current,elapsed,name,edge,ctx)
	local to=R.Routes[name]
	if not to then return false,false end
	if not current then
		-- from idle: nothing blocks except global cooldown (handled by caller)
		return true,false
	end
	local cur=R.Routes[current]
	if elapsed>=cur.total then return true,false end
	-- explicit edge (from resolve) or legacy name match in follow list
	local e=edge
	if not e then
		for _,f in cur.follow do if f.go==name then e=f break end end
	end
	if e then
		if e.needs=="counter" and not ctx.counter then return false,false end
		if elapsed>=e.from and elapsed<=e.to then return true,false end
		if elapsed<e.from and e.from-elapsed<=R.BufferLead then return false,true end
		return false,false
	end
	-- Defensive cancels out of recovery only (never out of anticipation/strike).
	if (name=="Block" or name=="Parry") and elapsed>=cur.followEnd and elapsed<cur.total then
		return true,false
	end
	return false,false
end

function R.canDash(current,elapsed)
	if not current then return true end
	local cur=R.Routes[current]
	if not cur then return true end
	return elapsed>=cur.total or elapsed>=cur.dashCancel and elapsed>=cur.followEnd
end

-- Movement: returns speed along facing (studs/s), accel, brake for the current time.
function R.movement(name,elapsed)
	local r=R.Routes[name]
	local m=r and r.move
	if not m or m.distance==0 then return nil end
	local dur=m.to-m.from
	if elapsed<m.from or elapsed>m.to or dur<=0 then return 0,m.accel,m.brake,m.distance end
	local u=(elapsed-m.from)/dur
	local v=m.distance/dur*shapes[m.shape](u)
	return v,m.accel,m.brake,m.distance
end

-- Maximum yaw rate (rad/s) allowed during the route.
function R.turnLimit(name,elapsed)
	local r=R.Routes[name]
	local o=r and r.rotate
	if not o then return nil end
	if elapsed<r.strikeAt then return o.assist end
	if elapsed<r.followEnd then return o.strike end
	return o.after
end

-- Hit window: returns true if the hitbox is live now. Also returns the window table.
function R.hitActive(name,elapsed)
	local r=R.Routes[name]
	local h=r and r.hit
	if not h then return false end
	return elapsed>=h.start and elapsed<=h.finish,h
end
function R.parryActive(name,elapsed)
	local r=R.Routes[name]
	local p=r and r.parry
	return p~=nil and elapsed>=p.from and elapsed<=p.to
end
function R.guarding(name,elapsed)
	local r=R.Routes[name]
	return r~=nil and r.guard==true and elapsed>=r.strikeAt*.5 and elapsed<r.total
end

-- VFX events: deterministic list, times in seconds from attack start.
-- kinds: charge, trailOn, slash, impact, ground, trailOff, residue
function R.events(name)
	local r=R.Routes[name]
	if not r or not r.slash then return {} end
	local e={}
	if r.charge then table.insert(e,{at=r.t[1]*.15,kind="charge",to=r.strikeAt}) end
	table.insert(e,{at=r.strikeAt,kind="trailOn",profile=r.slash})
	table.insert(e,{at=r.impactAt,kind="slash",profile=r.slash})
	if r.ground then table.insert(e,{at=r.impactAt+.02,kind="ground",profile=r.slash,heavy=r.class=="heavy" or r.class=="finisher"}) end
	table.insert(e,{at=r.followEnd,kind="trailOff"})
	table.insert(e,{at=r.followEnd+.02,kind="residue",profile=r.slash})
	return e
end

return R

end,
["ReplicatedStorage/OneFrame/World/Atmosphere"]=function(script,require)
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

end,
["ReplicatedStorage/OneFrame/World/Layout"]=function(script,require)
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

end,
["ReplicatedStorage/OneFrame/VFX/CombatFX"]=function(script,require)
-- ONE FRAME | Combat/locomotion effect library. Every function is stateless apart from the shared
-- Pool/FX, takes world-space inputs, and returns immediately. All colours come from Palette.
local Pal=require(script.Parent.Palette)
local Profiles=require(script.Parent.SlashProfiles)
local CombatFX={}
CombatFX.__index=CombatFX
local V=Vector3.new
local rand=Random.new(1337)
local function rnd(a,b) return rand:NextNumber(a or 0,b or 1) end
local function scaled(counts,q)
	local o={}
	for k,v in counts do o[k]=math.floor(v*q+.5) end
	return o
end

function CombatFX.new(pool,fx,settings)
	return setmetatable({pool=pool,fx=fx,s=settings,q=1},CombatFX)
end
function CombatFX:setQuality(q) self.q=q end

-- Radial dark-energy burst with an optional ring on the surface.
function CombatFX:impact(pos,normal,spec,owner)
	local q=self.q
	self.pool:burst(pos,normal,scaled({spark=spec.shards or 8,shard=(spec.shards or 8)*.5,wisp=(spec.dark or 4),smoke=(spec.dark or 4)*.7,mote=(spec.dark or 4)*.5},q),spec.flash or 1,spec.color,owner)
	if spec.ring and q>.3 then self.fx:ring(pos,normal,spec.ring,spec.color or Pal.Crimson,.32)
	if spec.ring>2 and q>.45 then self.fx:ring(pos,normal,spec.ring*.72,Pal.Black,.44) end end
end

-- Weapon-on-flesh. `power` ~0.6..1.5 from server.
function CombatFX:hit(pos,normal,power,heavy,owner)
	local k=math.clamp(power or 1,.5,1.6)*(heavy and 1.35 or 1)
	self:impact(pos,normal,{flash=.9*k,ring=1.2+1.6*k,shards=math.floor(8*k),dark=math.floor(5*k),color=Pal.CrimsonBright},owner)
	-- a hard, short line along the strike direction reads as the "impact frame"
	self.fx:line(pos-normal*.4,pos+normal*(1.6+k*1.6),Pal.Pale,.22+.1*k,.09,Vector3.zero)
end
function CombatFX:block(pos,normal,owner)
	self:impact(pos,normal,{flash=.7,ring=1.6,shards=10,dark=2,color=Pal.Gold},owner)
end
function CombatFX:parry(pos,normal,owner)
	-- perfect parry: white flash, gold ring, crisp radial lines. Distinct from block.
	self:impact(pos,normal,{flash=1.6,ring=3.4,shards=20,dark=3,color=Pal.Pale},owner)
	for i=1,6 do
		local d=(normal+V(rnd(-1,1),rnd(-.2,1),rnd(-1,1))).Unit
		self.fx:line(pos+d*.3,pos+d*(2.2+rnd()*1.6),i%2==0 and Pal.Gold or Pal.Pale,.09,.14,Vector3.zero)
	end
end
function CombatFX:guardBreak(pos,normal,owner)
	self:impact(pos,normal,{flash=1.4,ring=4.2,shards=24,dark=14,color=Pal.Crimson},owner)
	self.fx:ring(pos,Vector3.yAxis,3.2,Pal.Violet,.4)
end
function CombatFX:death(pos,owner)
	-- dissolving residue: upward violet motes, black smoke, one slow ring on the floor
	self.pool:burst(pos,Vector3.yAxis,scaled({wisp=26,mote=30,smoke=22,spark=10},self.q),.6,Pal.Violet,owner)
	self.fx:ring(pos-V(0,2.6,0),Vector3.yAxis,6,Pal.Void,.9)
end
function CombatFX:respawn(pos,owner)
	self.pool:burst(pos,Vector3.yAxis,scaled({mote=28,wisp=14,spark=8},self.q),.8,Pal.VioletBright,owner)
	self.fx:ring(pos-V(0,2.6,0),Vector3.yAxis,4.5,Pal.Pale,.6)
end
-- Ground impact for slams: expanding ring, radial crack lines, dust, debris. Heavy is bigger, darker.
function CombatFX:ground(pos,normal,heavy,owner)
	local g=if heavy then Profiles.Ground.Heavy else Profiles.Ground.Light
	local q=self.q
	self.pool:burst(pos,normal,scaled({smoke=g.dust,shard=g.debris,wisp=g.dark,spark=g.debris},q),if heavy then 1.2 else .7,Pal.Crimson,owner)
	self.fx:ring(pos+normal*.08,normal,g.radius,if heavy then Pal.CrimsonBright else Pal.Violet,if heavy then .45 else .3)
	if self.q>.4 then self.fx:scar(pos,normal,g.radius*(heavy and .8 or .55),Pal.Black) end
	if q>.35 then
		local tangent=normal:Cross(Vector3.xAxis)
		if tangent.Magnitude<.1 then tangent=normal:Cross(Vector3.zAxis) end
		tangent=tangent.Unit
		local n=math.max(3,math.floor(g.cracks*q))
		for i=1,n do
			local ang=(i/n)*6.2832+rnd(-.2,.2)
			local d=(CFrame.fromAxisAngle(normal,ang)*tangent)
			self.fx:line(pos+d*.5+normal*.06,pos+d*g.radius*rnd(.7,1.1)+normal*.06,Pal.Black,.18+rnd()*.12,if heavy then 1.05 else .65,Vector3.zero)
			if heavy and i%2==0 then self.fx:line(pos+d*.4+normal*.08,pos+d*g.radius*.62+normal*.08,Pal.Crimson,.06,.55,Vector3.zero) end
		end
	end
end
-- Destructible prop broke (server-confirmed). power ~ size of the prop.
function CombatFX:shatter(pos,normal,power,owner)
	local k=math.clamp(power or 1,.5,2)
	self.pool:burst(pos,normal,scaled({shard=math.floor(14*k),smoke=math.floor(9*k),spark=math.floor(6*k),mote=3},self.q),.5,Pal.Gold,owner)
	self.fx:ring(pos-Vector3.new(0,.6,0),Vector3.yAxis,2.4*k,Pal.Void,.3)
end
-- Locomotion
function CombatFX:dash(pos,dir,owner)
	-- dark streak behind and a floor scuff at the launch point
	self.pool:burst(pos-dir*.8,-dir+Vector3.yAxis*.3,scaled({spark=6,smoke=8,wisp=6},self.q),.3,Pal.Violet,owner)
	for i=1,3 do
		local o=V(rnd(-1,1),rnd(-.8,1.6),rnd(-1,1))
		self.fx:line(pos+o,pos+o-dir*rnd(3,5),i==1 and Pal.Pale or Pal.VioletBright,.06,.16,Vector3.zero)
	end
end
function CombatFX:dodge(pos,dir,owner)
	self.pool:burst(pos,Vector3.yAxis,scaled({wisp=10,smoke=8,mote=8},self.q),.2,Pal.Blue,owner)
	self.fx:ring(pos-V(0,2.4,0),Vector3.yAxis,2.4,Pal.BlueBright,.25)
end
function CombatFX:jump(pos,owner)
	self.pool:burst(pos-V(0,2.5,0),Vector3.yAxis,scaled({smoke=6,mote=6,wisp=3},self.q),0,nil,owner)
	self.fx:ring(pos-V(0,2.45,0),Vector3.yAxis,1.8,Pal.Violet,.22)
end
function CombatFX:land(pos,normal,power,owner)
	local heavy=(power or 0)>.95
	self.pool:burst(pos,normal,scaled({smoke=if heavy then 14 else 6,mote=4,spark=if heavy then 8 else 2},self.q),if heavy then .6 else 0,Pal.Violet,owner)
	self.fx:ring(pos+normal*.08,normal,if heavy then 4.4 else 2,Pal.Violet,if heavy then .4 else .22)
end
-- Charge: energy converges on the blade tip. Called repeatedly while charging (rate-limited by Director).
function CombatFX:charge(tip,level,owner)
	for i=1,if self.q>.6 then 2 else 1 do
		local v=rand:NextUnitVector()
		self.fx:line(tip+v*(2.4-level*.8),tip+v*.15,i==1 and Pal.VioletBright or Pal.CrimsonBright,.05,.14,Vector3.yAxis*.3)
	end
	if level>.6 then self.pool:burst(tip,Vector3.yAxis,scaled({mote=1,spark=1},self.q),.2*level,Pal.CrimsonBright,owner) end
end
-- Slash-end: residual energy bursting from the blade tip / drifting wisps
function CombatFX:residue(tip,profile,owner)
	local p=Profiles.Profiles[profile]
	if not p then return end
	self.pool:burst(tip,Vector3.yAxis,scaled({wisp=math.floor(p.wisps*.6),mote=math.floor(p.wisps*.5),smoke=math.floor(p.smokeRate*.12)},self.q),0,nil,owner)
end
return CombatFX

end,
["ReplicatedStorage/OneFrame/VFX/Director"]=function(script,require)
-- ONE FRAME | VFX Director. The only place where gameplay state becomes effects.
--
--   per actor : Director.attach(a) / Director.update(a,dt,stamp) / Director.detach(a)
--   global    : Director.start(R,parent) / Director.listen(remote) / Director.stop()
--
-- Route effects are fired from Routes.events(name): a list of {at,kind,...} in ROUTE seconds.
-- `elapsed=(stamp-state.start)*state.rate` is the same clock the pose uses, so a trail can never
-- begin before the weapon is actually moving. A new motion sequence (cancel, interrupt, hit)
-- hard-cancels the previous route's effects first.
local Players=game:GetService("Players")
local Routes=require(script.Parent.Parent.Route.Routes)
local Motion=require(script.Parent.Parent.Motion)
local Pool=require(script.Parent.Pool)
local Slash=require(script.Parent.Slash)
local Wind=require(script.Parent.Wind)
local CombatFX=require(script.Parent.CombatFX)
local FlightFX=require(script.Parent.FlightFX)
local Sound=require(script.Parent.Sound)
local Profiles=require(script.Parent.SlashProfiles)

local Director={}
local V=Vector3.new
local KIND={Hit=1,Guard=2,Parry=3,GuardBreak=4,Death=5,Respawn=6,Clash=7,Prop=8}
local STALE=.22 -- an event later than this past its time is skipped (late join / hitch)
local LODQ={[0]=1,.6,.3}

local R,pool,cfx,ffx,folder,conn
local rayParams=RaycastParams.new()
rayParams.FilterType=Enum.RaycastFilterType.Exclude

function Director.start(runtime,parent)
	if folder then return end
	R=runtime
	folder=Instance.new("Folder") folder.Name="OF_VFX" folder.Parent=parent
	pool=Pool.new(folder,16)
	cfx=CombatFX.new(pool,R.fx,R.settings)
	ffx=FlightFX.new(pool,R.fx,R.settings)
	Sound.start(folder)
	Director.pool,Director.fx=pool,cfx
end
function Director.stop()
	if conn then conn:Disconnect() conn=nil end
	Sound.stop()
	if pool then pool:destroy() pool=nil end
	if folder then folder:Destroy() folder=nil end
cfx=nil ffx=nil
end

local function qualityOf(a)
	local q=(a.quality or 1)*(LODQ[a.lod] or .3)
	if a.settings.EffectsReduced then q*=.5 end
	return math.clamp(q,0,1)
end

function Director.attach(a)
	a.v={slash=Slash.new(a.equip),wind=Wind.new(a),equip=a.equip,seq=-1,events={},idx=1,
		floor=true,vy=0,dash=0,chargeAt=0,chargeOn=false,flightPhase=0}
end
local function cancelRoute(v)
	if v.slash then v.slash:cancel() end
	v.chargeOn=false
	v.events=table.create(0) v.idx=1
end
function Director.detach(a)
	local v=a.v
	if not v then return end
	if pool then pool:clearOwner(a) end
	if v.slash then v.slash:cancel() v.slash:destroy() end
	if v.wind then v.wind:destroy() end
	a.v=nil
end

local function groundBelow(a,from)
	rayParams.FilterDescendantsInstances={a.rig.model,folder,R.folder}
	local r=workspace:Raycast(from,V(0,-14,0),rayParams)
	if r then return r.Position,r.Normal end
	if a.hitGround then return a.hitGround.Position,a.hitGround.Normal end
	return a.rig.root.Position-V(0,3,0),Vector3.yAxis
end

local function fire(a,v,ev,q)
	local e=a.equip
	local tip=e.t
	if ev.kind=="charge" then
		v.chargeOn=true v.chargeEnd=ev.to
	elseif ev.kind=="trailOn" then
		v.chargeOn=false
		if v.slash then v.slash:begin(ev.profile,q,a.state.power or 1) end
		local pr=Profiles.Profiles[ev.profile]
		if pr and tip then Sound.play(pr.sound or "SlashLight",tip) end
	elseif ev.kind=="slash" then
		local p=Profiles.Profiles[ev.profile]
		if p and tip and q>.3 then
			-- Mid-arc crack: a small spark/wisp shed from the blade, never a hit effect.
			pool:burst(tip,V(0,1,0),{spark=math.floor(p.sparks*.12*q),wisp=math.floor(p.wisps*.3*q)},.0,nil,a)
		end
		if a.localPlayer and p and a.camera and p.kick and p.kick>.9 then a.v.kick=p.kick end
	elseif ev.kind=="ground" then
		if tip then
			local pos,n=groundBelow(a,tip+V(0,2,0))
			cfx:ground(pos,n,ev.heavy,a)
			Sound.play("HitHeavy",pos,if ev.heavy then 1 else .6)
		end
	elseif ev.kind=="trailOff" then
		if v.slash then v.slash:finish() end
		v.chargeOn=false
	elseif ev.kind=="residue" then
		if tip then cfx:residue(tip,ev.profile,a) end
	end
end

function Director.update(a,dt,stamp)
	local v=a.v
	if not v or not cfx then return end
	local s=a.settings
	if not s.Effects then
		if v.slash and v.slash.active then cancelRoute(v) end
		if v.wind then v.wind:update(dt,3,0) end
		return
	end
	-- weapon swapped (R.replace): rebuild the slash rig on the new mount
	if v.equip~=a.equip then
		if v.slash then v.slash:destroy() end
		v.slash=Slash.new(a.equip) v.equip=a.equip
	end
	local q=qualityOf(a)
	cfx:setQuality(q)
	if ffx then ffx:setQuality(q) end
	local x=a.state
	-- route timeline
	if x.sequence~=v.seq then
		cancelRoute(v)
		v.seq=x.sequence
		local name=x.move and x.move.name
		if name then v.events=Routes.events(name) v.idx=1 end
	end
	local events=v.events
	if #events>0 and x.move then
		local elapsed=(stamp-x.start)*x.rate
		while v.idx<=#events and events[v.idx].at<=elapsed do
			local ev=events[v.idx]
			if elapsed-ev.at<=STALE or ev.kind=="trailOff" then fire(a,v,ev,q) end
			v.idx+=1
		end
	end
	if v.slash then v.slash:update(dt,a.equip.b,a.equip.t) end
	-- charge energy accumulation while the route is in its preparation phase
	if v.chargeOn and a.equip.t and stamp>v.chargeAt and q>.25 then
		v.chargeAt=stamp+.05/math.max(q,.3)
		local elapsed=(stamp-x.start)*x.rate
		cfx:charge(a.equip.t,math.clamp(elapsed/math.max(.1,v.chargeEnd or .5),0,1),a)
	end
	-- locomotion edges (driven by the predicted/replicated actor state, not by input)
	local vel=a.vel or Vector3.zero
	local root=a.rig.root
	if a.floor and not v.floor and a.hitGround then
		local power=math.clamp(-v.vy/60,0,1.5)
		if power>.35 then Sound.play("Land",a.hitGround.Position,power) cfx:land(a.hitGround.Position,a.hitGround.Normal,power,a) end
	elseif v.floor and not a.floor and vel.Y>10 then
		Sound.play("Jump",root.Position)
		cfx:jump(root.Position,a)
	end
	v.floor=a.floor
	if not a.floor then v.vy=vel.Y end
	local dashing=(a.dash or 0)>.35
	if dashing and not v.dash then
		local flat=V(vel.X,0,vel.Z)
		local dir=if flat.Magnitude>1 then flat.Unit else root.CFrame.LookVector
		Sound.play("Dash",root.Position)
		if dir:Dot(root.CFrame.LookVector)<-.35 then cfx:dodge(root.Position,dir,a) else cfx:dash(root.Position,dir,a) end
	end
	v.dash=dashing
	-- flight phase edges -> FlightFX (takeoff / hover / landing)
	local ph=(a.sim and a.sim.flightPhase) or 0
	if ffx and ph~=v.flightPhase then
		local prev=v.flightPhase
		v.flightPhase=ph
		if ph==1 then ffx:takeoff(a)
		elseif prev>0 and ph==0 and a.floor then ffx:landing(a,math.clamp((a.land or 0)*1.4+.4,.4,1.6))
		elseif ph==3 then Sound.play("Hover",a.rig.root.Position,.5) end
	end
	if ffx then ffx:update(a,dt,q,ph) end
	-- running wind (flight mode strengthens the airflow ribbons)
	v.wind:update(dt,a.lod or 0,q,if ph>0 then 1 else 0)
end

-- ===== server-authoritative strike events =====
local function modelPos(m)
	local r=m and m:FindFirstChild("HumanoidRootPart")
	return r and r.Position
end
local function onStrike(kind,attacker,victim,reactionId,point,routeId,power)
	if not cfx or typeof(point)~="Vector3" then return end
	if not R.settings.Effects then return end
	local ap,vp=modelPos(attacker),modelPos(victim)
	local n=Vector3.yAxis
	if ap and vp then
		local d=V(ap.X-vp.X,0,ap.Z-vp.Z)
		if d.Magnitude>.05 then n=d.Unit end
	end
	local name=Motion.AttackOrder[routeId]
	local class=name and Routes.Routes[name] and Routes.Routes[name].class
	local heavy=class=="heavy" or class=="finisher"
	local owner=victim
	local cam=workspace.CurrentCamera
	if cam and (cam.CFrame.Position-point).Magnitude>170 then return end
	if kind==KIND.Hit then cfx:hit(point,n,power,heavy,owner) Sound.play(if heavy then "HitHeavy" else "Hit",point)
	elseif kind==KIND.Guard then cfx:block(point,n,owner) Sound.play("Block",point)
	elseif kind==KIND.Parry or kind==KIND.Clash then cfx:parry(point,n,owner) Sound.play("Parry",point)
	elseif kind==KIND.GuardBreak then cfx:guardBreak(point,n,owner) Sound.play("GuardBreak",point)
	elseif kind==KIND.Prop then cfx:shatter(point,n,power,owner) Sound.play("Break",point)
	elseif kind==KIND.Death then cfx:death(point,owner) Sound.play("Death",point)
	elseif kind==KIND.Respawn then cfx:respawn(point,owner) end
	-- camera feedback for the local player only (their own hit or being hit)
	local me=Players.LocalPlayer and Players.LocalPlayer.Character
	if R.camera and (victim==me or attacker==me) and (kind==KIND.Hit or kind==KIND.GuardBreak or kind==KIND.Parry) then
		local k=(power or 1)*(if heavy then 1.3 else 1)
		R.camera:kick(V(.4*k,(if victim==me then .3 else -.2),.3*k),kind==KIND.Parry,kind==KIND.GuardBreak)
		local av=R.actors and R.actors[attacker]
		if av and R.settings.Hitstop and kind~=KIND.Respawn then av.freeze=workspace:GetServerTimeNow()+(if heavy then .05 else .028) end
	end
end
function Director.listen(remote)
	if conn then conn:Disconnect() end
	conn=remote.OnClientEvent:Connect(onStrike)
end
Director.onStrike=onStrike
function Director.tick(dt)
	if pool then pool:update(dt) end
end
function Director.stats()
	return pool and {live=#pool.live,free=#pool.free,peak=pool.peak,denied=pool.denied} or nil
end
return Director

end,
["ReplicatedStorage/OneFrame/VFX/FlightFX"]=function(script,require)
-- ONE FRAME | Flight presentation: takeoff burst, hover motes, boost streaks, landing impact.
local Pal=require(script.Parent.Palette)
local Sound=require(script.Parent.Sound)
local FlightFX={}
FlightFX.__index=FlightFX
local V=Vector3.new
function FlightFX.new(pool,fx,settings)
	return setmetatable({pool=pool,fx=fx,s=settings,q=1},FlightFX)
end
function FlightFX:setQuality(q) self.q=q end
function FlightFX:takeoff(a)
	local root=a.rig.root
	local pos=root.Position-V(0,2.4,0)
	self.pool:burst(pos,V(0,1,0),{smoke=10,mote=8,wisp=6,spark=4},.5,Pal.VioletBright,a)
	self.fx:ring(pos,V(0,1,0),3.2,Pal.VioletBright,.35)
	Sound.play("Takeoff",root.Position)
	if a.localPlayer and a.camera then a.camera:kick(V(.2,-.3,.25)) end
end
function FlightFX:landing(a,power)
	local hit=a.hitGround
	local pos=hit and hit.Position or a.rig.root.Position-V(0,2.6,0)
	local n=hit and hit.Normal or V(0,1,0)
	local k=math.clamp(power or .6,.3,1.6)
	self.pool:burst(pos,n,{smoke=math.floor(12*k),shard=math.floor(6*k),mote=4,spark=math.floor(6*k)},.7*k,Pal.Violet,a)
	self.fx:ring(pos+n*.08,n,2.5+2.5*k,Pal.VioletBright,.4)
	if self.q>.4 then self.fx:scar(pos,n,1.6*k,Pal.Black) end
	Sound.play("FlightLand",pos,k)
	if a.localPlayer and a.camera then a.camera:kick(V(.3*k,.2,.35*k)) end
end
function FlightFX:update(a,dt,q,ph)
	if ph<2 or not a.v then return end
	local sim=a.sim
	local root=a.rig.root
	local t=os.clock()
	if ph==3 and q>.4 and t>(a.v.hoverAt or 0) then
		a.v.hoverAt=t+.12
		self.pool:burst(root.Position-V(0,2.2,0),V(0,1,0),{mote=2,wisp=1},0,nil,a)
	end
	if sim and sim.flightBoost>.55 and q>.4 and t>(a.v.boostAt or 0) then
		a.v.boostAt=t+.05
		local dir=if a.vel.Magnitude>1 then a.vel.Unit else root.CFrame.LookVector
		local p=root.Position+V(0,.5,0)
		self.fx:line(p-dir*1.5,p-dir*6,Pal.BlueBright,.08,.14,V(0,.1,0))
		if t>(a.v.boostSnd or 0) then a.v.boostSnd=t+.4 Sound.play("Boost",root.Position,.6) end
	end
end
return FlightFX

end,
["ReplicatedStorage/OneFrame/VFX/Palette"]=function(script,require)
-- ONE FRAME | Shared dark-magic visual language. Every effect pulls from here.
-- Obsidian black, abyssal ink, arterial crimson, midnight indigo, cold bone-silver, tarnished gold.
local RGB=Color3.fromRGB
local P={
	Black=RGB(4,3,7), Ink=RGB(12,7,18), Void=RGB(24,10,38),
	Violet=RGB(72,28,128), VioletBright=RGB(122,62,206),
	Crimson=RGB(98,10,24), CrimsonBright=RGB(182,24,46),
	Blue=RGB(16,22,58), BlueBright=RGB(52,76,152),
	Pale=RGB(218,210,236), Gold=RGB(176,132,64),
	Ash=RGB(36,30,44),
	Leaf=RGB(156,78,102), LeafDark=RGB(68,26,40),
}
P.Texture={
	Sparkle="rbxasset://textures/particles/sparkles_main.dds",
	Smoke="rbxasset://textures/particles/smoke_main.dds",
	Fire="rbxasset://textures/particles/fire_main.dds",
}
local NS,NK,CS,CK=NumberSequence.new,NumberSequenceKeypoint.new,ColorSequence.new,ColorSequenceKeypoint.new
P.NS,P.NK,P.CS,P.CK=NS,NK,CS,CK
function P.ramp(...)
	local c={...}
	local k={}
	for i,col in c do k[i]=CK((i-1)/math.max(1,#c-1),col) end
	return CS(k)
end
-- Fade helper: opaque-ish start, fully transparent end.
function P.fade(start,hold)
	return NS({NK(0,start),NK(hold or .5,math.min(1,start+(1-start)*.35)),NK(1,1)})
end
-- Dark-ink fade: holds weight longer before shredding into transparency.
function P.darkFade(start,hold)
	return NS({NK(0,start),NK(hold or .58,math.min(1,start+(1-start)*.22)),NK(.86,math.min(1,start+(1-start)*.68)),NK(1,1)})
end
function P.grow(a,b,c)
	return NS({NK(0,a),NK(.35,b),NK(1,c or 0)})
end
return P

end,
["ReplicatedStorage/OneFrame/VFX/Pool"]=function(script,require)
-- ONE FRAME | Burst pool. A fixed set of anchored, invisible emitter parts. A burst borrows one,
-- emits a one-shot particle volley, and returns it when the longest particle has died.
-- One scheduler (Pool:update) drives all returns: no task.delay per effect, no leaks.
local Pal=require(script.Parent.Palette)
local Pool={}
Pool.__index=Pool
local CF=CFrame.new
local NS,NK=Pal.NS,Pal.NK

local function emitter(part,name,spec)
	local e=Instance.new("ParticleEmitter")
	e.Name=name e.Rate=0 e.Enabled=false
	e.Texture=spec.tex e.Color=spec.color e.LightEmission=spec.emission e.LightInfluence=spec.influence or 0
	e.Lifetime=NumberRange.new(spec.life[1],spec.life[2])
	e.Speed=NumberRange.new(spec.speed[1],spec.speed[2])
	e.SpreadAngle=Vector2.new(spec.spread,spec.spread)
	e.Size=spec.size e.Transparency=spec.transparency
	e.Drag=spec.drag or 0 e.Acceleration=spec.accel or Vector3.zero
	e.Rotation=NumberRange.new(0,360) e.RotSpeed=NumberRange.new(-spec.rot,spec.rot)
	e.LockedToPart=false e.ZOffset=spec.z or 0
	e.EmissionDirection=Enum.NormalId.Top
	e.Parent=part
	return e
end
-- Style table. Dark-first palette: high-contrast glints against dense obsidian ink.
local styles={
	spark={tex=Pal.Texture.Sparkle,color=Pal.ramp(Pal.Pale,Pal.CrimsonBright,Pal.Crimson,Pal.Black),emission=.92,
		life={.16,.40},speed={11,30},spread=68,size=NS({NK(0,.30),NK(1,0)}),transparency=NS({NK(0,0),NK(.65,.22),NK(1,1)}),drag=3.2,accel=Vector3.new(0,-18,0),rot=0},
	wisp={tex=Pal.Texture.Sparkle,color=Pal.ramp(Pal.VioletBright,Pal.Violet,Pal.Void,Pal.Black),emission=.42,
		life={.50,1.05},speed={2,8},spread=180,size=NS({NK(0,.10),NK(.35,.62),NK(1,0)}),transparency=Pal.darkFade(.18,.52),drag=2.6,accel=Vector3.new(0,2.4,0),rot=160},
	smoke={tex=Pal.Texture.Smoke,color=Pal.ramp(Pal.Ash,Pal.Ink,Pal.Black),emission=0,influence=.6,
		life={.65,1.25},speed={1,6.5},spread=180,size=NS({NK(0,.85),NK(1,3.1)}),transparency=Pal.darkFade(.38,.58),drag=3.2,accel=Vector3.new(0,1.2,0),rot=70,z=-1},
	mote={tex=Pal.Texture.Sparkle,color=Pal.ramp(Pal.Pale,Pal.VioletBright,Pal.Void),emission=.78,
		life={.75,1.35},speed={1,4.2},spread=180,size=NS({NK(0,.16),NK(.5,.28),NK(1,0)}),transparency=NS({NK(0,.05),NK(1,1)}),drag=1.6,accel=Vector3.new(0,3.6,0),rot=40},
	shard={tex=Pal.Texture.Sparkle,color=Pal.ramp(Pal.Gold,Pal.CrimsonBright,Pal.Crimson,Pal.Black),emission=.35,
		life={.24,.56},speed={15,36},spread=42,size=NS({NK(0,.38),NK(1,.04)}),transparency=NS({NK(0,0),NK(1,1)}),drag=2.2,accel=Vector3.new(0,-42,0),rot=420},
}
local kinds={"spark","wisp","smoke","mote","shard"}
local LIFE=1.4 -- longest particle (+ margin)

function Pool.new(folder,count)
	local self=setmetatable({folder=folder,free={},live={},peak=0,denied=0},Pool)
	for i=1,count or 14 do
		local p=Instance.new("Part")
		p.Name="Burst" p.Anchored=true p.CanCollide=false p.CanQuery=false p.CanTouch=false p.CastShadow=false
		p.Transparency=1 p.Size=Vector3.new(.4,.4,.4) p.Parent=folder
		local o={part=p,emit={}}
		for _,k in kinds do o.emit[k]=emitter(p,k,styles[k]) end
		local light=Instance.new("PointLight") light.Range=8 light.Enabled=false light.Parent=p
		o.light=light
		table.insert(self.free,o)
	end
	return self
end
-- counts = {spark=n, wisp=n, smoke=n, mote=n, shard=n}; color tints the flash only (particles keep palette)
function Pool:burst(pos,normal,counts,flash,color,owner)
	local o=table.remove(self.free)
	if not o then
		if (flash or 0)>=.8 then
			local pick,pickAge=nil,-1
			for i,l in self.live do if (l.flash or 0)<.8 and l.age>pickAge then pick=i pickAge=l.age end end
			if pick then self:release(pick) o=table.remove(self.free) end
		end
		if not o then self.denied+=1 return false end
	end
	o.age=0 o.owner=owner o.flash=flash or 0
	local n=normal or Vector3.yAxis
	-- Particles emit along the part's Top face: orient it to the surface normal.
	o.part.CFrame=CF(pos)*CFrame.fromRotationBetweenVectors(Vector3.yAxis,n)
	for k,e in o.emit do
		local c=counts[k]
		if c and c>0 then e:Emit(c) end
	end
	if flash and flash>0 then
		o.light.Color=color or Pal.CrimsonBright o.light.Brightness=1.8*flash o.light.Enabled=true
	end
	table.insert(self.live,o)
	self.peak=math.max(self.peak,#self.live)
	return true
end
function Pool:release(i)
	local o=self.live[i]
	o.light.Enabled=false o.owner=nil
	for _,e in o.emit do e:Clear() end
	table.insert(self.free,o)
	local n=#self.live
	self.live[i]=self.live[n] self.live[n]=nil
end
function Pool:update(dt)
	for i=#self.live,1,-1 do
		local o=self.live[i]
		o.age+=dt
		if o.light.Enabled then
			o.light.Brightness=o.light.Brightness*math.exp(-dt*16)
			if o.age>.16 then o.light.Enabled=false end
		end
		if o.age>=LIFE then self:release(i) end
	end
end
-- Drop every live burst owned by `owner` (death/respawn/interrupt cleanup).
function Pool:clearOwner(owner)
	for i=#self.live,1,-1 do if self.live[i].owner==owner then self:release(i) end end
end
function Pool:destroy()
	for _,o in self.live do o.part:Destroy() end
	for _,o in self.free do o.part:Destroy() end
	table.clear(self.live) table.clear(self.free)
end
return Pool

end,
["ReplicatedStorage/OneFrame/VFX/Slash"]=function(script,require)
-- ONE FRAME | Dark-magic slash rig. One persistent rig per actor (built lazily on the actor's
-- weapon mount). Nothing is spawned per swing: layers are toggled by authored route events,
-- so the cost of a slash is attribute writes, not instance creation.
-- Every ribbon is a Trail between two attachments that are pinned to the REAL blade each frame
-- (equip.b / equip.t), therefore the arc is the actual weapon trajectory.
local Pal=require(script.Parent.Palette)
local Profiles=require(script.Parent.SlashProfiles)
local Slash={}
Slash.__index=Slash
local NS,NK=Pal.NS,Pal.NK
local V=Vector3.new
local function col(c) return Color3.fromRGB(c[1],c[2],c[3]) end
local LAYERS={"core","aura","smoke","echo"}

local function trail(mount,name,faceCamera)
	local a0=Instance.new("Attachment") a0.Name="OF_"..name.."0" a0.Parent=mount
	local a1=Instance.new("Attachment") a1.Name="OF_"..name.."1" a1.Parent=mount
	local t=Instance.new("Trail")
	t.Name="OF_"..name t.Attachment0=a0 t.Attachment1=a1 t.Enabled=false
	t.FaceCamera=faceCamera t.MinLength=.02 t.MaxLength=40 t.LightInfluence=0
	t.Parent=mount
	return {trail=t,a0=a0,a1=a1}
end
local function emitter(att,name,tex)
	local e=Instance.new("ParticleEmitter")
	e.Name="OF_"..name e.Texture=tex e.Rate=0 e.Enabled=false e.LockedToPart=false
	e.Parent=att
	return e
end

function Slash.new(equip)
	if not equip.mount then return nil end
	local self=setmetatable({equip=equip,active=false,profile=nil,layers={},t=0,fade=0},Slash)
	local mount=equip.mount
	self.layers.core=trail(mount,"SlashCore",true)
	self.layers.aura=trail(mount,"SlashAura",true)
	self.layers.smoke=trail(mount,"SlashSmoke",false)
	self.layers.echo=trail(mount,"SlashEcho",true)
	local tip=Instance.new("Attachment") tip.Name="OF_SlashTip" tip.Parent=mount
	self.tipAtt=tip
	self.spark=emitter(tip,"SlashSparks",Pal.Texture.Sparkle)
	self.wisp=emitter(tip,"SlashWisps",Pal.Texture.Sparkle)
	self.smoke=emitter(tip,"SlashSmoke",Pal.Texture.Smoke)
	local s=self.spark
	s.Color=Pal.ramp(Pal.Pale,Pal.CrimsonBright,Pal.Crimson,Pal.Black) s.LightEmission=.95 s.Lifetime=NumberRange.new(.14,.34)
	s.Speed=NumberRange.new(5,15) s.SpreadAngle=Vector2.new(32,32) s.Size=NS({NK(0,.22),NK(1,0)})
	s.Transparency=NS({NK(0,0),NK(.65,.28),NK(1,1)}) s.Drag=4.2 s.Acceleration=V(0,-16,0) s.VelocityInheritance=.35
	local w=self.wisp
	w.Color=Pal.ramp(Pal.VioletBright,Pal.Violet,Pal.Void,Pal.Black) w.LightEmission=.42 w.Lifetime=NumberRange.new(.45,.95)
	w.Speed=NumberRange.new(.4,2.8) w.SpreadAngle=Vector2.new(180,180) w.Size=NS({NK(0,.08),NK(.35,.48),NK(1,0)})
	w.Transparency=Pal.darkFade(.18,.52) w.Drag=2.4 w.Acceleration=V(0,1.8,0) w.RotSpeed=NumberRange.new(-140,140) w.Rotation=NumberRange.new(0,360)
	local m=self.smoke
	m.Color=Pal.ramp(Pal.Ash,Pal.Ink,Pal.Black) m.LightEmission=0 m.LightInfluence=.65 m.Lifetime=NumberRange.new(.55,1.15)
	m.Speed=NumberRange.new(.3,2.2) m.SpreadAngle=Vector2.new(180,180) m.Size=NS({NK(0,.65),NK(1,2.4)})
	m.Transparency=Pal.darkFade(.42,.58) m.Drag=3.2 m.Acceleration=V(0,.9,0) m.ZOffset=-1 m.RotSpeed=NumberRange.new(-60,60) m.Rotation=NumberRange.new(0,360)
	return self
end

local function layerStyle(t,spec,quality)
	t.Lifetime=spec.life*(.72+.28*quality)
	t.Color=ColorSequence.new(col(spec.c0),col(spec.c1))
	if spec.tex=="smoke" then
		t.Transparency=Pal.darkFade(spec.t0,.62)
		t.WidthScale=NS({NK(0,spec.width*.85),NK(.28,spec.width),NK(.72,spec.width*.7),NK(1,0)})
		t.LightEmission=0
		t.LightInfluence=.65
		t.Texture=Pal.Texture.Smoke
		t.TextureMode=Enum.TextureMode.Stretch
		t.TextureLength=1
	else
		t.Transparency=NS({NK(0,spec.t0),NK(.32,math.min(1,spec.t0+.22)),NK(1,1)})
		t.WidthScale=NS({NK(0,spec.width),NK(.38,spec.width*.76),NK(1,0)})
		t.LightEmission=spec.emit
		t.LightInfluence=0
		t.Texture=""
	end
end

-- Begin a slash profile. quality 0..1 reduces layers and emission (distance/perf scaling).
function Slash:begin(name,quality,intensity)
	local p=Profiles.Profiles[name]
	if not p then return end
	self.profile=p self.name=name self.active=true self.fade=0
	self.quality=quality or 1
	self.intensity=intensity or 1
	for _,l in LAYERS do
		local lay=self.layers[l]
		local spec=p[l]
		-- quality gating: lowest tier keeps only the core, then core+aura, then everything
		local on=(l=="core") or (l=="aura" and self.quality>=.35) or (l=="echo" and self.quality>=.55) or (l=="smoke" and self.quality>=.7)
		lay.on=on
		if on then
			layerStyle(lay.trail,spec,self.quality)
			lay.trail:Clear()
			lay.trail.Enabled=true
		else lay.trail.Enabled=false end
	end
	local q=self.quality
	self.spark.Rate=p.sparks*q*(self.intensity) self.spark.Enabled=q>=.35
	self.wisp.Rate=p.wisps*4*q self.wisp.Enabled=q>=.5
	self.smoke.Rate=p.smokeRate*q self.smoke.Enabled=q>=.7
end

-- Per-frame: pin the ribbons to the real blade. b/t are world-space base and tip.
function Slash:update(dt,b,t)
	if not self.active or not b or not t then return end
	local p=self.profile
	for _,l in LAYERS do
		local lay=self.layers[l]
		if lay.on then
			local spec=p[l]
			lay.a0.WorldPosition=b:Lerp(t,spec.from)
			lay.a1.WorldPosition=b:Lerp(t,spec.to)
		end
	end
	self.tipAtt.WorldPosition=t
end

-- Stop emitting. Ribbons already drawn keep fading on their own lifetime (natural dissipation).
function Slash:finish()
	if not self.active then return end
	self.active=false
	for _,l in LAYERS do self.layers[l].trail.Enabled=false end
	self.spark.Enabled=false self.wisp.Enabled=false self.smoke.Enabled=false
end
-- Hard stop for interrupt/death: also wipes drawn ribbons so nothing lingers after cancel.
function Slash:cancel()
	self.active=false
	for _,l in LAYERS do local t=self.layers[l].trail t.Enabled=false t:Clear() end
	self.spark.Enabled=false self.wisp.Enabled=false self.smoke.Enabled=false
	self.spark:Clear() self.wisp:Clear() self.smoke:Clear()
end
function Slash:destroy()
	for _,l in self.layers do
		l.trail:Destroy() l.a0:Destroy() l.a1:Destroy()
	end
	self.tipAtt:Destroy()
end
return Slash

end,
["ReplicatedStorage/OneFrame/VFX/SlashProfiles"]=function(script,require)
-- ONE FRAME | Dark-style slash identities. Pure data: colours are {r,g,b} so this table is testable headless.
-- Layers (all follow the REAL blade via Trails; nothing is spawned at a guessed position):
--   core   razor-thin bone-silver / blood-glint cutting edge
--   aura   darker crimson/abyssal veil wrapping the arc (restrained light emission)
--   smoke  wide obsidian-ink wake (zero emission, heavy opacity, long decay)
--   echo   haunting bruise-violet/arterial after-ribbon that outlives the cut
-- from/to are fractions of the blade (0 = base, 1 = tip; >1 extends past the tip).
local S={}
local function layer(from,to,life,width,c0,c1,tr0,emit,tex)
	return {from=from,to=to,life=life,width=width,c0=c0,c1=c1,t0=tr0,emit=emit,tex=tex}
end
local PALE,VIOLET,VB,CRIM,CRIMB,VOID,INK,BLACK,GOLD=
	{218,210,236},{72,28,128},{122,62,206},{98,10,24},{182,24,46},{24,10,38},{12,7,18},{4,3,7},{176,132,64}
S.Profiles={
	FastHorizontal={
		core=layer(.68,1.02,.10,.82,PALE,VB,.04,.85),
		aura=layer(.24,1.16,.17,1.15,VIOLET,VOID,.34,.35),
		smoke=layer(-.04,1.28,.28,1.45,INK,BLACK,.48,.0,"smoke"),
		echo=layer(.46,1.04,.42,.95,VOID,BLACK,.56,.18),
		sparks=24,wisps=6,smokeRate=26,
		impact={flash=.42,ring=1.6,shards=8,dark=7,color=CRIMB},kick=.35,sound="SlashLight"},
	ComboMulti={
		core=layer(.64,1.02,.11,.88,PALE,CRIMB,.02,.92),
		aura=layer(.18,1.18,.19,1.35,CRIM,VOID,.30,.42),
		smoke=layer(-.06,1.32,.32,1.65,INK,BLACK,.44,0,"smoke"),
		echo=layer(.38,1.08,.50,1.15,CRIM,BLACK,.48,.22),
		sparks=30,wisps=8,smokeRate=34,
		impact={flash=.50,ring=1.9,shards=10,dark=9,color=CRIMB},kick=.42,sound="SlashLight"},
	Diagonal={
		core=layer(.60,1.03,.13,.96,PALE,VB,.02,.95),
		aura=layer(.12,1.22,.22,1.6,VIOLET,CRIM,.28,.45),
		smoke=layer(-.08,1.38,.36,1.95,INK,BLACK,.40,0,"smoke"),
		echo=layer(.32,1.10,.56,1.35,VIOLET,BLACK,.46,.24),
		sparks=34,wisps=10,smokeRate=40,
		impact={flash=.58,ring=2.2,shards=12,dark=10,color=VB},kick=.5,sound="SlashMid"},
	HeavyVertical={
		core=layer(.52,1.05,.19,1.45,PALE,CRIMB,.0,.98),
		aura=layer(.06,1.30,.30,2.6,CRIM,VOID,.22,.50),
		smoke=layer(-.16,1.50,.52,3.1,BLACK,BLACK,.34,0,"smoke"),
		echo=layer(.26,1.14,.74,2.1,CRIM,BLACK,.40,.28),
		sparks=48,wisps=14,smokeRate=62,
		impact={flash=.82,ring=3.4,shards=16,dark=16,color=CRIMB,ground=true},kick=.9,sound="SlashHeavy"},
	Charged={
		core=layer(.46,1.06,.23,1.72,PALE,GOLD,.0,1),
		aura=layer(.02,1.36,.36,3.2,VB,CRIM,.20,.58),
		smoke=layer(-.20,1.58,.60,3.6,VOID,BLACK,.32,0,"smoke"),
		echo=layer(.22,1.18,.86,2.5,VIOLET,BLACK,.36,.32),
		sparks=66,wisps=18,smokeRate=78,
		impact={flash=1.0,ring=4.2,shards=22,dark=22,color=VB,ground=true},kick=1.1,sound="SlashHeavy"},
	Finisher={
		core=layer(.42,1.08,.25,1.95,PALE,CRIMB,.0,1),
		aura=layer(-.04,1.42,.40,3.5,CRIMB,VOID,.18,.62),
		smoke=layer(-.24,1.66,.68,4.1,BLACK,BLACK,.28,0,"smoke"),
		echo=layer(.18,1.24,.96,2.9,CRIM,BLACK,.34,.35),
		sparks=82,wisps=24,smokeRate=92,
		impact={flash=1.15,ring=4.8,shards=28,dark=26,color=CRIMB,ground=true},kick=1.35,sound="SlashFinisher"},
	Aerial={
		core=layer(.62,1.02,.12,.86,PALE,VB,.03,.90),
		aura=layer(.18,1.18,.21,1.35,VIOLET,VOID,.34,.38),
		smoke=layer(-.04,1.26,.32,1.55,INK,BLACK,.48,0,"smoke"),
		echo=layer(.42,1.06,.48,1.1,VIOLET,BLACK,.52,.20),
		sparks=28,wisps=12,smokeRate=28,
		impact={flash=.48,ring=1.9,shards=9,dark=8,color=VB},kick=.4,sound="SlashLight"},
	Thrust={
		core=layer(.80,1.14,.09,.48,PALE,VB,.0,.95),
		aura=layer(.48,1.28,.15,.85,VIOLET,VOID,.38,.36),
		smoke=layer(.18,1.40,.25,1.05,INK,BLACK,.52,0,"smoke"),
		echo=layer(.58,1.18,.36,.72,VOID,BLACK,.56,.16),
		sparks=22,wisps=5,smokeRate=20,
		impact={flash=.40,ring=1.35,shards=9,dark=6,color=PALE},kick=.38,sound="SlashLight"},
	Plunge={
		core=layer(.50,1.06,.16,1.55,PALE,VB,.0,.98),
		aura=layer(.04,1.32,.28,2.7,VB,CRIM,.20,.55),
		smoke=layer(-.18,1.52,.50,3.2,BLACK,BLACK,.32,0,"smoke"),
		echo=layer(.24,1.16,.78,2.2,VIOLET,BLACK,.38,.30),
		sparks=52,wisps=16,smokeRate=66,
		impact={flash=.9,ring=3.8,shards=18,dark=18,color=VB,ground=true},kick=1.0,sound="SlashHeavy"},

}
-- Ground impact is an event, not a blade ribbon. radius in studs.
S.Ground={
	Light={radius=3.4,cracks=6,dust=14,debris=6,dark=8},
	Heavy={radius=6.0,cracks=10,dust=24,debris=12,dark=14},
}
S.Order={"FastHorizontal","ComboMulti","Diagonal","HeavyVertical","Charged","Finisher","Aerial","Thrust","Plunge"}
return S

end,
["ReplicatedStorage/OneFrame/VFX/Sound"]=function(script,require)
-- ONE FRAME | Positional sound events. The project ships no audio, so the defaults below point at
-- Roblox's built-in client sounds (rbxasset://sounds/*). They are cosmetic placeholders chosen by
-- name from memory: a missing file is silent, never an error. To use real assets, replace the
-- `Bank` ids (asset ids like "rbxassetid://123") - nothing else needs to change.
-- A fixed pool of Sound objects is reused; at most MAX sounds play at once.
local Sound={}
local MAX=10
local Bank={
	SlashLight={id="rbxasset://sounds/swordslash.wav",vol=.45,pitch=1.25,jit=.08},
	SlashMid={id="rbxasset://sounds/swordslash.wav",vol=.55,pitch=1.0,jit=.06},
	SlashHeavy={id="rbxasset://sounds/swordlunge.wav",vol=.7,pitch=.78,jit=.05},
	SlashFinisher={id="rbxasset://sounds/swordlunge.wav",vol=.85,pitch=.62,jit=.03},
	Hit={id="rbxasset://sounds/snap.mp3",vol=.7,pitch=.85,jit=.1},
	HitHeavy={id="rbxasset://sounds/bass.wav",vol=.8,pitch=1.1,jit=.05},
	Block={id="rbxasset://sounds/snap.mp3",vol=.6,pitch=1.6,jit=.06},
	Parry={id="rbxasset://sounds/electronicpingshort.wav",vol=.6,pitch=1.7,jit=.02},
	GuardBreak={id="rbxasset://sounds/bass.wav",vol=.9,pitch=.7,jit=.02},
	Death={id="rbxasset://sounds/uuhhh.mp3",vol=.5,pitch=.7,jit=.0},
	Jump={id="rbxasset://sounds/action_jump.mp3",vol=.25,pitch=.9,jit=.05},
	Land={id="rbxasset://sounds/action_jump_land.mp3",vol=.4,pitch=.8,jit=.05},
	Dash={id="rbxasset://sounds/swordslash.wav",vol=.3,pitch=.6,jit=.05},
	Break={id="rbxasset://sounds/bass.wav",vol=.7,pitch=1.4,jit=.1},
	Takeoff={id="rbxasset://sounds/action_jump.mp3",vol=.4,pitch=.7,jit=.04},
	FlightLand={id="rbxasset://sounds/action_jump_land.mp3",vol=.55,pitch=.65,jit=.04},
	Hover={id="rbxasset://sounds/electronicpingshort.wav",vol=.15,pitch=.5,jit=.02},
	Boost={id="rbxasset://sounds/swordlunge.wav",vol=.35,pitch=1.3,jit=.05},
}
Sound.Bank=Bank
local pool,folder,rand={},nil,nil
function Sound.start(parent)
	if folder then return end
	rand=Random.new(55)
	folder=Instance.new("Folder") folder.Name="OF_Sound" folder.Parent=parent
	for i=1,MAX do
		local p=Instance.new("Part") p.Anchored=true p.CanCollide=false p.CanQuery=false p.CanTouch=false p.Transparency=1 p.Size=Vector3.one*.2 p.Parent=folder
		local s=Instance.new("Sound") s.RollOffMaxDistance=140 s.RollOffMinDistance=12 s.RollOffMode=Enum.RollOffMode.InverseTapered s.Parent=p
		pool[i]={part=p,sound=s}
	end
end
function Sound.play(name,pos,volScale,pitchScale)
	local b=Bank[name]
	if not b or not folder then return end
	local slot
	for _,o in pool do if not o.sound.IsPlaying then slot=o break end end
	if not slot then return end -- all voices busy: drop, never queue
	slot.part.Position=pos
	local s=slot.sound
	s.SoundId=b.id s.Volume=b.vol*(volScale or 1)
	s.PlaybackSpeed=b.pitch*(pitchScale or 1)*(1+rand:NextNumber(-b.jit,b.jit))
	s:Play()
end
function Sound.stop()
	if folder then folder:Destroy() folder=nil end
	table.clear(pool)
end
return Sound

end,
["ReplicatedStorage/OneFrame/VFX/Wind"]=function(script,require)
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

end,
["ServerStorage/CombatServer"]=function(script,require)
-- ONE FRAME | Server-authoritative combat resolution for authored routes.
-- Called once per fixed tick from Match.server.luau after every Simulation.step.
-- Clients never report hits: they only send sanitized Intent packets (Protocol.sanitize).
-- This module:
--   * validates route + hit window timing from the SERVER's own simulation state
--   * sweeps the blade segment (3 sub-samples per tick) against victim capsules
--   * resolves parry / guard / hit, applies damage and authored reactions
--   * broadcasts one compact Strike event to nearby clients for VFX / camera
local storage=game:GetService("ReplicatedStorage").OneFrame
local Tags=game:GetService("CollectionService")
local Players=game:GetService("Players")
local S=require(storage.Simulation)
local T=require(storage.Tuning)
local D=require(storage.Dynamics)
local Routes=require(storage.Route.Routes)
local Rx=require(storage.Route.Reactions)
local Motion=require(storage.Motion)

local C={}
C.Kind={Hit=1,Guard=2,Parry=3,GuardBreak=4,Death=5,Respawn=6,Clash=7,Prop=8}
local V=Vector3.new
local VIEW=185
local BROAD=10
local capsuleTop,capsuleBottom,capsuleRadius=1.1,-2.1,.95

local strike -- RemoteEvent
local targets={}   -- non-player hittable models: model -> {h=Humanoid,root=Part,react=nil,...}
local sanctuaries={}
local props={}     -- destructible BaseParts tagged OF_Destructible: part -> {hp,max,solid,transparency,restore}
local PROP_RESPAWN=28

function C.init(remote)
	strike=remote
	local function addTarget(m)
		local h=m:FindFirstChildOfClass("Humanoid")
		local r=m:FindFirstChild("HumanoidRootPart")
		if h and r then targets[m]={model=m,h=h,root=r,home=r.CFrame,max=h.MaxHealth,s=S.new(r.Position,select(2,r.CFrame:ToOrientation())),regen=0} end
	end
	for _,m in Tags:GetTagged("OF_Target") do addTarget(m) end
	Tags:GetInstanceAddedSignal("OF_Target"):Connect(addTarget)
	Tags:GetInstanceRemovedSignal("OF_Target"):Connect(function(m) targets[m]=nil end)
	local function addProp(p)
		if p:IsA("BasePart") then
			local hp=p:GetAttribute("Hp") or 2
			props[p]={hp=hp,max=hp,solid=p.CanCollide,trans=p.Transparency,restore=0}
		end
	end
	for _,p in Tags:GetTagged("OF_Destructible") do addProp(p) end
	Tags:GetInstanceAddedSignal("OF_Destructible"):Connect(addProp)
	Tags:GetInstanceRemovedSignal("OF_Destructible"):Connect(function(p) props[p]=nil end)
	local function addSanct(p) if p:IsA("BasePart") then sanctuaries[p]=true end end
	for _,p in Tags:GetTagged("OF_Sanctuary") do addSanct(p) end
	Tags:GetInstanceAddedSignal("OF_Sanctuary"):Connect(addSanct)
	Tags:GetInstanceRemovedSignal("OF_Sanctuary"):Connect(function(p) sanctuaries[p]=nil end)
end

-- Sanctuary = any part tagged OF_Sanctuary whose box contains the point. No combat inside.
local function inSanctuary(pos)
	for p in sanctuaries do
		if p.Parent then
			local l=p.CFrame:PointToObjectSpace(pos)
			local h=p.Size*.5
			if math.abs(l.X)<=h.X and math.abs(l.Y)<=h.Y+6 and math.abs(l.Z)<=h.Z then return true end
		end
	end
	return false
end
C.inSanctuary=inSanctuary

local function broadcast(kind,at,attacker,victim,reaction,route,power)
	if not strike then return end
	local rid=if reaction then Rx.Ids[reaction] or 0 else 0
	local routeId=Motion.AttackIds[route] or 0
	for _,p in Players:GetPlayers() do
		local c=p.Character
		local root=c and c:FindFirstChild("HumanoidRootPart")
		if root and (root.Position-at).Magnitude<VIEW then
			strike:FireClient(p,kind,attacker,victim,rid,at,routeId,power or 1)
		end
	end
end
C.broadcast=broadcast

local function bladeSamples(s)
	local out={}
	for _,f in {0,.5,1} do
		out[#out+1]={s.oldBase:Lerp(s.base,f),s.oldTip:Lerp(s.tip,f)}
	end
	return out
end

local function victimFrame(vs)
	local look=V(-math.sin(vs.yaw),0,-math.cos(vs.yaw))
	return look
end

local function resolveVictim(att,vic,route,rname,point)
	local as,vs=att.s,vic.s
	if S.invulnerable(vs) then return end
	local push=V(vs.pos.X-as.pos.X,0,vs.pos.Z-as.pos.Z)
	if push.Magnitude<.05 then push=V(0,0,-1) end
	push=push.Unit
	local look=victimFrame(vs)
	local toAtt=-push
	local angle=math.deg(math.acos(math.clamp(look:Dot(toAtt),-1,1)))
	local side=if look:Cross(toAtt).Y>=0 then 1 else -1
	local vname,vt=S.routeOf(vs)
	local vroute=vname and Routes.Routes[vname]
	local at=point
	-- Parry: precise window, frontal only.
	if vroute and angle<100 and Routes.parryActive(vname,vt+1/T.Hz) then
		S.openCounter(vs)
		S.react(as,"Parried",-push.X,-push.Z,1,1)
		vs.poise=0
		broadcast(C.Kind.Parry,at,att.model,vic.model,"Parried",rname,1)
		return "parry"
	end
	local guarding=vroute~=nil and Routes.guarding(vname,vt) and angle<100
	local damage=route.damage or 0
	local poiseDamage=route.poise or 0
	local ctx={angle=angle,side=side,guarding=guarding,airborne=not vs.ground}
	if guarding then
		poiseDamage*=.8 damage*=.12
	end
	local poise,broken=Rx.poise(vs.poise,poiseDamage,100)
	vs.poise=poise vs.lastHitClock=vs.clock
	ctx.poiseBroken=broken
	local reaction=Rx.select(route.reaction or "Light",ctx)
	local def=Rx.Defs[reaction]
	S.react(vs,reaction,push.X,push.Z,1,side)
	if guarding and reaction~="GuardBreak" then
		-- Guard stays up: the reaction pushes but must not cancel the guard pose.
	end
	if damage>0 and vic.h.Health>0 then vic.h:TakeDamage(damage) end
	local kind=if reaction=="GuardBreak" then C.Kind.GuardBreak elseif guarding then C.Kind.Guard else C.Kind.Hit
	broadcast(kind,at,att.model,vic.model,reaction,rname,def.power)
	if vic.h.Health<=0 then broadcast(C.Kind.Death,at,att.model,vic.model,reaction,rname,1) end
	-- Attacker feel: tiny hit-stop is cosmetic and sent to clients as def.hitstop; sim never pauses.
	return "hit"
end

-- Player vs player / dummy resolution for one attacker.
local function attackerStep(att,list)
	local s=att.s
	local name,elapsed=S.routeOf(s)
	if not name then att.hitStart=nil return end
	local route=Routes.Routes[name]
	if not route or not route.hit then return end
	local active,box=Routes.hitActive(name,elapsed)
	if not active then return end
	if att.hitStart~=s.attackStart then att.hitStart=s.attackStart att.hitSet={} end
	if att.h.Health<=0 or inSanctuary(s.pos) then return end
	local samples=bladeSamples(s)
	local function tryTarget(key,vic)
		if att.hitSet[key] or vic.h.Health<=0 then return end
		local vs=vic.s
		if (vs.pos-s.pos).Magnitude>BROAD+box.reach*T.Length then return end
		if inSanctuary(vs.pos) then return end
		local a=vs.pos+V(0,capsuleBottom,0)
		local b=vs.pos+V(0,capsuleTop,0)
		local best,bestPoint
		for _,seg in samples do
			local base,tip=seg[1],seg[2]
			if box.reach~=1 then tip=base+(tip-base)*box.reach end
			local mid,dist=D.closest(base,tip,a,b)
			if not best or dist<best then best=dist bestPoint=mid end
		end
		if best and best<=capsuleRadius+box.radius then
			att.hitSet[key]=true
			resolveVictim(att,vic,route,name,bestPoint)
		end
	end
	for _,other in list do
		if other~=att then tryTarget(other.player,other) end
	end
	for m,t in targets do
		tryTarget(m,t)
	end
	-- destructible props: closest approach of any blade sample to the prop's centre
	local heavy=route.class=="heavy" or route.class=="finisher"
	for p,st in props do
		if st.hp>0 and p.Parent and not att.hitSet[p] and (p.Position-s.pos).Magnitude<BROAD+box.reach*T.Length+p.Size.Magnitude then
			local reach=p.Size.Magnitude*.5
			for _,seg in samples do
				local _,dist=D.closest(seg[1],seg[2],p.Position,p.Position)
				if dist<=reach*.8+.5 then
					att.hitSet[p]=true
					st.hp-=if heavy then 2 else 1
					if st.hp<=0 then
						p.Transparency=1 p.CanCollide=false p.CanQuery=false
						st.restore=os.clock()+PROP_RESPAWN
						broadcast(C.Kind.Prop,p.Position,att.model,att.model,nil,name,math.clamp(reach/1.5,.5,2))
					else
						broadcast(C.Kind.Hit,p.Position,att.model,att.model,"LightHit",name,.6)
					end
					break
				end
			end
		end
	end
end

local function propUpkeep()
	local t=os.clock()
	for p,st in props do
		if st.hp<=0 and t>=st.restore and p.Parent then
			st.hp=st.max p.Transparency=st.trans p.CanCollide=st.solid p.CanQuery=true
		end
	end
end
local function targetUpkeep(dt,now)
	propUpkeep()
	for m,t in targets do
		if not m.Parent then targets[m]=nil continue end
		local s=t.s
		-- Dummies are anchored fixtures: they run the same reaction sampler to move, then return home.
		if S.reactionOf(s) then
			s.clock+=1
			local react,rt,def=S.reactionOf(s)
			if react then
				local speed,yaw=Rx.sample(react,rt+1/T.Hz*.5,1/T.Hz,s.reactPower,s.reactSide)
				s.pos+=V(s.reactDirX,0,s.reactDirZ)*speed/T.Hz
				s.yaw+=yaw/T.Hz
				t.root.CFrame=CFrame.new(s.pos)*CFrame.Angles(0,s.yaw,0)
			end
			t.regen=now+3
		else
			s.clock+=1
			if t.regen>0 and now>t.regen then
				t.root.CFrame=t.home t.h.Health=t.max t.regen=0
				local _,yaw=t.home:ToOrientation()
				s.pos=t.home.Position s.yaw=yaw s.poise=0 s.invulnUntil=0
			end
		end
	end
end

-- Entry point: list = Match.server.luau record list (each has .s, .player, .model, .h)
function C.step(list,now)
	for _,att in list do
		if att.h.Health>0 then attackerStep(att,list) end
	end
	targetUpkeep(1/T.Hz,now)
end
return C

end,
["ServerStorage/ContactChecks"]=function(script,require)
-- Contact and protocol regression checks. Each group is isolated and reports
-- its own failure instead of stopping the remaining checks.
local V = Vector3.new

return function(S, P, C)
	local results = {}
	local function group(name, run)
		local ok, err = pcall(run)
		table.insert(results, { name = name, ok = ok, error = if ok then nil else tostring(err) })
	end
	local function intent(fields)
		local i = { move=V(0,0,0), yaw=0, attack=0, up=0,
			step=false, jump=false, sprint=false, fly=false }
		for k, v in fields or {} do i[k] = v end
		return i
	end
	local function rec(now)
		return { seq=0, stamp=now-.1, recv=now, budget=12, input=intent() }
	end
	local function accept(Pmod, r, now, seq, stamp, i)
		return Pmod.accept(r, now, seq, stamp, i)
	end

	group("sweep high speed crossing", function()
		local hit = C.sweep(V(-1,0,0),V(1,0,0),V(-1,0,0),V(1,0,0),
			V(0,-1,-3),V(0,1,-3),V(0,-1,3),V(0,1,3),.05)
		assert(hit ~= nil, "crossing sweep missed blades")
		assert(hit.time >= 0 and hit.time <= 1, "hit time outside frame")
		assert(typeof(hit.point) == "Vector3" and typeof(hit.normal) == "Vector3", "missing contact geometry")
		assert(math.abs(hit.normal.Magnitude-1) < 1e-4, "contact normal is not unit length")
	end)

	group("sweep start overlap", function()
		local hit = C.sweep(V(-1,0,0),V(1,0,0),V(-1,0,0),V(1,0,0),
			V(0,-1,0),V(0,1,0),V(0,-1,0),V(0,1,0),.1)
		assert(hit ~= nil and hit.time >= 0 and hit.time <= 1, "initial overlap not reported")
	end)

	group("sweep separated gap", function()
		local hit = C.sweep(V(-1,0,0),V(1,0,0),V(-1,0,0),V(1,0,0),
			V(0,2,-3),V(0,2,3),V(0,2,-3),V(0,2,3),.1)
		assert(hit == nil, "separated blades reported contact")
	end)

	group("sweep parallel and degenerate inputs", function()
		local parallel = C.sweep(V(0,0,0),V(2,0,0),V(0,0,0),V(2,0,0),
			V(0,.2,0),V(2,.2,0),V(0,.2,0),V(2,.2,0),.1)
		assert(parallel == nil, "parallel separated blades reported contact")
		local point = C.sweep(V(0,0,0),V(0,0,0),V(0,0,0),V(0,0,0),
			V(0,1,-2),V(0,1,-2),V(0,-1,2),V(0,-1,2),.05)
		assert(point == nil or (point.time >= 0 and point.time <= 1), "degenerate result has invalid time")
	end)

	group("sweep repeated input stability", function()
		local args = { V(-1,0,0),V(1,0,0),V(-1,0,0),V(1,0,0),
			V(0,-1,-3),V(0,1,-3),V(0,-1,3),V(0,1,3),.05 }
		local a = C.sweep(table.unpack(args))
		local b = C.sweep(table.unpack(args))
		assert((a == nil) == (b == nil), "repeated result presence differed")
		if a then
			assert(math.abs(a.time-b.time) < 1e-6, "repeated hit time differed")
			assert((a.point-b.point).Magnitude < 1e-5, "repeated contact point differed")
			assert((a.normal-b.normal).Magnitude < 1e-5, "repeated normal differed")
		end
	end)

	group("protocol rejects stale, future, NaN and malformed packets", function()
		local now, valid = 10, intent()
		local cases = {
			{ seq=1, stamp=now-1, input=valid },
			{ seq=1, stamp=now+.2, input=valid },
			{ seq=0/0, stamp=now, input=valid },
			{ seq=1, stamp=now, input={ move=V(0,0,0), aim=V(0,0,0), yaw=0,
				attack=0, up=0, step=false, jump=false, sprint=false,
				fly=false, aim=V(1,0,0), active=4, pos=V(1e6,1e6,1e6), vitality=0, impulse=V(1e6,0,0) } },
		}
		for _, c in cases do
			local r = rec(now)
			assert(accept(P,r,now,c.seq,c.stamp,c.input) == nil, "malicious packet accepted")
		end
	end)

	group("protocol rejects replay and duplicate sequence", function()
		local now, r, i = 10, rec(10), intent()
		assert(accept(P,r,now,1,now,i) == true, "valid packet rejected")
		assert(accept(P,r,now,1,now,i) == nil, "duplicate sequence accepted")
		assert(accept(P,r,now,1,now-.01,i) == nil, "replayed sequence accepted")
	end)

	group("protocol token budget rate limit", function()
		local now, r, i = 10, rec(10), intent()
		local accepted = 0
		for seq=1,20 do if accept(P,r,now,seq,now,i) then accepted += 1 end end
		assert(accepted == 12, "initial token budget did not limit burst")
		assert(accept(P,r,now+.1,21,now+.1,i) == true, "reasonable refill did not permit input")
	end)

	group("preset swing preserves bounded blade momentum", function()
		local s=S.new(V(0,3,0),0)
		S.step(s,intent({attack=S.AttackIds.Draw}),nil)
		for _=1,8 do S.step(s,intent(),nil) end
		local before=s.omega
		assert(before.Magnitude>0 and s.lastAttackId==S.AttackIds.Draw, "preset did not accelerate the blade")
		for _=1,8 do S.step(s,intent(),nil) end
		assert(s.omega.Magnitude>0 and s.omega.Magnitude<=S.MaxOmega+1e-5, "blade momentum was lost or unbounded")
	end)

	group("protocol pack and unpack roundtrip", function()
		local s = S.new(V(2,4,-3),.4)
		for _=1,20 do S.step(s,intent({attack=1}),nil) end
		local copy = P.unpack(P.pack(s))
		assert((copy.pos-s.pos).Magnitude < .01, "position roundtrip changed")
		assert((copy.vel-s.vel).Magnitude < .01, "velocity roundtrip changed")
		assert((copy.omega-s.omega).Magnitude < .01, "omega roundtrip changed")
		assert((copy.aim-s.aim).Magnitude < .01 and (copy.swingFrom-s.swingFrom).Magnitude < .01, "aim path roundtrip changed")
		assert(copy.attackId==s.attackId and copy.lastAttackId==s.lastAttackId and copy.attackStart==s.attackStart, "preset state changed")
		assert(copy.active==1 and copy.flight==s.flight and copy.weaponDrawn==s.weaponDrawn, "owner or equipment state changed")
	end)

	group("persistent contact remains inert at rest",function()
		local a,b=S.new(V(0,3,0),0),S.new(V(0,3,0),0)
		local previous
		for j=1,180 do
			local hit=C.check(a,b,previous)
			assert(hit and hit.age==j and hit.new==(j==1) and hit.impulse.Magnitude==0)
			previous=hit
		end
	end)
	group("opposed contact transfers bounded momentum",function()
		local a,b=S.new(V(0,3,0),0),S.new(V(0,3,0),0)
		a.oldBase-=Vector3.zAxis a.oldTip-=Vector3.zAxis
		local c=C.check(a,b,nil)
		assert(c and c.impulse.Magnitude>.01)
		C.respond(a,c.point,c.impulse) C.respond(b,c.point,-c.impulse)
		assert((a.vel+b.vel).Magnitude<.001 and a.omega.Magnitude<=14)
	end)
	group("consume exact input order once per tick",function()
		local r=rec(4) r.pending={} r.applied=0
		local first=intent({jump=true,up=1})
		assert(P.enqueue(r,4,2,4,intent({sprint=true}),first))
		assert(r.applied==0)
		local a=P.consume(r,4)
		assert(a.jump and a.up==0 and r.applied==1)
		local b=P.consume(r,4.02)
		assert(not b.jump and b.sprint and r.applied==2)
		assert(not P.enqueue(r,4.03,3,4.03,intent(),first))
		assert(P.consume(r,4.04).sprint and r.applied==2)
	end)
	group("crossing blades cannot rebound twice on separation",function()
		local a,b=S.new(V(0,3,0),0),S.new(V(0,3,0),0)
		a.base=V(-1,0,.15) a.tip=V(1,0,.15)
		a.oldBase=V(-1,0,-.32) a.oldTip=V(1,0,-.32)
		b.base=V(0,-1,0) b.tip=V(0,1,0) b.oldBase=b.base b.oldTip=b.tip
		local first=C.check(a,b,nil)
		assert(first and first.new and first.impulse.Magnitude>.01)
		a.oldBase=a.base a.oldTip=a.tip
		a.base+=V(0,0,.31) a.tip+=V(0,0,.31)
		local after=C.check(a,b,first)
		assert(not after or after.impulse.Magnitude==0)
	end)
	return results
end
end,
["ServerStorage/MotionChecks"]=function(script,require)
-- Offline fixed-dt replay against the same pose modules and world plane used by the lab.
return function(root)
	local Rig,L,S,M,C=require(root.Rig),require(root.Locomotion),require(root.Simulation),require(root.Motion),require(root.Config)
	local stats={}
	for _,hz in {30,60,120} do
		local dt=1/hz
		local storage=Instance.new("Folder")
		local model=game.ServerStorage.OF_LabRig:Clone()
		model.Parent=storage
		local rig=Rig.new(model)
		local s=S.new(Vector3.new(12,3,12),0)
		local a={rig=rig,sim=s,state=M.new(),settings=table.clone(C.Settings),weapon=C.Weapon}
		L.init(a)
		local slip,support,rate,ms,dist,maxGap=0,0,0,0,0,0
		local function advance(i)
			local intent={move=Vector3.zero,yaw=0}
			if i>=60 and i<135 then intent.move=-Vector3.zAxis end
			if i>=135 and i<210 then intent.move=-Vector3.zAxis intent.sprint=true end
			if i>=240 and i<291 then intent.yaw=1.38 end
			if i==300 then intent.step=true intent.move=Vector3.xAxis end
			if i==360 then intent.jump=true end
			if i==420 or i==540 then intent.attack=S.AttackIds.Cross end
			local prior=s.attackStart
			S.step(s,intent,nil)
			if s.attackStart~=prior and s.attackId>0 then M.start(a.state,S.AttackOrder[s.attackId],i/60,{force=true}) end
		end
		local tick=0
		local start=os.clock()
		for f=1,hz*10 do
			local t=f*dt
			while tick<math.floor(t*60+.001) do tick+=1 advance(tick) end
			a.frame=S.root(s)+s.vel*(t-tick/60)
			L.update(a,dt,t)
			slip=math.max(slip,a.drift)
			rate=math.max(rate,a.rig.peakRate)
			if a.planted>0 then support+=1 end
			local gap=(a.rig.goals.R*Vector3.new(0,-.335*a.rig.j.R.Part1.Size.Y,0)-s.grip-(a.frame.Position-s.pos)).Magnitude
			maxGap=math.max(maxGap,gap)
			assert(a.com.Magnitude<200 and a.pelvis.Magnitude<200)
		end
		ms=(os.clock()-start)*1000/(hz*10)
		table.insert(stats,{hz=hz,meanMs=ms,slip=slip,angular=rate,lockFrames=support,stepCount=a.stepCount,corrections=a.corrected,maxGripGap=maxGap,finish=s.pos})
		rig:destroy() storage:Destroy()
	end
	return stats
end
end,
["ServerStorage/OneFrameGuide"]=function(script,require)
-- Studio reference. This module has no gameplay effects.
return [==[
# ONE FRAME · R6 laboratory

Play in the existing Studio session. All movement and review are designed for the native StarterCharacter. Use a single local client for inspection. This place is a development build.

## Desktop controls

| Input | Action |
| --- | --- |
| Mouse | Orbit manually |
| WASD and Shift | Travel and sprint |
| Left mouse | Draw if sheathed; cross swing if drawn |
| 1, 2, 3, 4 | Reverse, overhead, rising, diagonal swings |
| E, R, Z, X, C | Thrust, heavy, lunge, turning, aerial swings |
| G, V | Block pose, parry pose |
| B | Sheathe sword |
| Mouse wheel | Zoom |
| Q | Directional Flash Step or aerial Sky Step when burst allows |
| Space | Jump or ascend in flight |
| F and left Control | Toggle flight and descend |
| Left Alt | Release or recapture the pointer |
| F4 | Open or close previews, tuning and diagnostics |

The temporary test sword uses a configurable two-handed grip. Buttons select authored swing poses; the server simulates the blade along each preset trajectory with bounded torque. There is no direct limb steering, target lock or automatic defensive interception. Transfers, unarmed damage and elimination remain unfinished.

## Review

The Anchor on the center circle holds a stationary blade. Use the preset keys to review authored trajectories and physical contact. Inspect → Velocity and balance shows body direction, support normals, motion vectors and transient contact vectors. Inspect → Tip path plots recent samples. The HUD shows the current swing, burst, exertion, projected leg drift, estimated frame rate and local script time.

Heavy and the other named actions are Studio-only visual studies. They cannot report hits to the server. The test sword and connected fabric rig exist in Play only. Effects start disabled. No gear template is needed.

See docs/CURRENT_STATE.md for remaining work and docs/TEST_MATRIX.md for reproducible tests. The offline viewer in ONE FRAME - R6 Review/index.html includes stationary angles, adjustable playback speed, frame stepping and note export. The six short main videos each show normal and half-speed playback.
]==]
end,
["ServerStorage/OneFrameLab"]=function(script,require)
-- Private Studio fixture. Built only on Play, completely absent in released servers.
local Lab={}
local CF,A,V,RGB=CFrame.new,CFrame.Angles,Vector3.new,Color3.fromRGB
local deck,ink,teal,amber,white=RGB(39,53,64),RGB(24,35,46),RGB(71,195,181),RGB(237,142,71),RGB(200,213,207)
function Lab.start()
	local map=Instance.new("Model")
	map.Name="ONE FRAME  |  R6 Studio Lab"
	map.Parent=workspace
	local function box(name,cf,size,color,solid,mat)
		local p=Instance.new("Part")
		p.Name=name p.Size=size p.Anchored=true p.CFrame=cf
		p.Color=color p.Material=mat or Enum.Material.SmoothPlastic
		p.CanCollide=solid==true p.CanQuery=solid==true p.CanTouch=false
		p.CastShadow=solid==true p.Parent=map
		return p
	end
	local function strip(x,z,w,d,color)
		return box("Inlay",CF(x,1.018,z),V(w,.025,d),color)
	end
	local function mark(x,z,w,d,text,color)
		local p=box("Mark",CF(x,1.047,z)*A(0,math.pi*.5,0),V(d,.016,w),deck)
		local s=Instance.new("SurfaceGui")
		s.Face=Enum.NormalId.Top s.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud
		s.PixelsPerStud=36 s.Parent=p
		local l=Instance.new("TextLabel")
		l.Rotation=180 l.BackgroundTransparency=1 l.Size=UDim2.fromScale(1,1)
		l.Font=Enum.Font.GothamBold l.TextScaled=true l.Text=text l.TextColor3=color
		l.Parent=s
	end
	local function circle(x,z,r,col)
		local count=40
		for i=1,count do
			local cf=CF(x,1.027,z)*A(0,math.pi*2*i/count,0)*CF(0,0,r)
			box("Arc",cf,V(2*r*math.tan(math.pi/count)+.015,.02,.093),col)
		end
	end
	box("Practice floor",CF(0,.49,-22),V(84,1.02,80),deck,true,Enum.Material.Concrete)
	for i=-4,4 do strip(i*9,-22,.042,79,ink) end
	for i=-6,1 do strip(0,i*9,83,.042,ink) end
	strip(0,0,12.15,12.15,ink)
	mark(0,-3.9,9,1.25,"O N E   F R A M E",white)
	mark(0,3.78,6,.73,"R 6    /    M O T I O N",teal)
	for _,x in {-5.5,5.5} do strip(x,0,.09,11,teal) end
	circle(0,-20,10.1,white) circle(0,-20,9.73,teal)
	circle(-21,-19,7.7,amber)
	mark(0,-8.5,8.7,.93,"01     /     STRIKE",teal)
	mark(-21,-9.76,10.8,1.03,"02     /     DEFLECT",amber)
	mark(25,3,9,.95,"03     /     SPRINT",white)
	mark(-13,-32,9,.96,"04     /     ASCENT",white)
	for _,side in {-1,1} do
		strip(11*side,-20,.078,22,ink)
		box("Rail",CF(13*side,1.35,-42),V(.45,.72,28),ink,true)
		for j=1,5 do
			local x,z=side*(9+6*j),-51
			if x>18 and x<32 then continue end
			box("Pylon",CF(x,4.08,z),V(1.2,6.16,1.2),ink,true)
			box("Band",CF(x,6.02,z),V(1.23,.38,1.23),side<0 and amber or teal)
		end
	end
	box("Sprint track",CF(25,.49,-63),V(13,1.023,128),ink,true,Enum.Material.Asphalt)
	for _,x in {19,31} do strip(x,-63,.144,127,teal) end
	for n=1,12 do
		local z=-10*n
		strip(25,z,11.8,.083,n%5==0 and amber or white)
		mark(29,z+1,1.81,.69,tostring(10*n),white)
	end
	for i=1,6 do
		local h=i*.43
		box("Step",CF(-13,1+h*.5,-33.5-2.28*i),V(8,h,2.28),i%2==0 and RGB(96,99,103) or RGB(112,116,121),true,Enum.Material.Rock)
	end
	box("Slope",CF(-22,2.1,-41)*A(math.rad(11),0,math.rad(4)),V(7,.35,14),RGB(153,111,71),true,Enum.Material.WoodPlanks)
	local function dummy(name,x,z,scale,color)
		local model=game.ServerStorage.OF_LabRig:Clone()
		model.Name=name
		model:ScaleTo(scale)
		model["Body Colors"].TorsoColor3=color
		model.HumanoidRootPart.Anchored=true
		model.Humanoid.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
		for _,p in model:GetChildren() do if p:IsA("BasePart") then p.CanCollide=false end end
		model:PivotTo(CF(x,1+3*scale,z)*A(0,math.pi,0))
		model.Parent=map model:AddTag("OF_Dummy") if name~="Traverse" then model:AddTag("OF_Target") end
		return model
	end
	dummy("Anchor",0,-16,1,RGB(45,122,129))
	dummy("Counter",-21,-19,1.13,RGB(141,67,38))
	local runner=dummy("Traverse",0,-26,.87,RGB(80,91,113))
	local time=0
	local conn
	conn=game:GetService("RunService").Heartbeat:Connect(function(dt)
		if not runner.Parent then conn:Disconnect() return end
		time+=dt
		local angle=time*1.32
		runner:PivotTo(CF(7*math.sin(angle),3.61,-26)*A(0,math.pi-.58*math.cos(angle),0))
	end)
end
return Lab
end,
["ServerStorage/PeerChecks"]=function(script,require)
-- Synthetic multi-actor checks for the server simulation and contact broad phase.
-- Timings exclude networking, replication, rendering, and Roblox scheduler work.

return function(root)
	local S = require(root.Simulation)
	local P = require(root.Protocol)
	local C = require(root.Contact)
	local results = {}
	local function run(name, callback)
		local started = os.clock()
		local ok, value = pcall(callback)
		local row = { name=name, ok=ok, seconds=os.clock()-started }
		if not ok then row.error=tostring(value) elseif type(value)=="table" then
			for k,v in value do row[k]=v end
		end
		table.insert(results,row)
	end
	local V = Vector3.new
	local function input(attack,move,yaw)
		return {move=move or V(0,0,0),attack=attack or 0,yaw=yaw or 0,up=0,step=false,jump=false,sprint=false,fly=false}
	end
	local function actor(id, pos)
		return { player={UserId=id}, s=S.new(pos,0), recv=os.clock(), seq=0,
			stamp=os.clock(), budget=12, input=input() }
	end
	local function pairKey(a,b)
		if a < b then return tostring(a).."/"..tostring(b) end
		return tostring(b).."/"..tostring(a)
	end
	local function finiteVec(v)
		return typeof(v)=="Vector3" and v.X==v.X and v.Y==v.Y and v.Z==v.Z
			and v.Magnitude < 1e8
	end
	local function packet(actorRow, now, seq, i)
		return P.accept(actorRow,now,seq,now,i)
	end

	run("mirrored crossing, hold, and disengage", function()
		local a,b=actor(101,V(-1.4,3,0)),actor(202,V(1.4,3,0))
		local cache={} local events,hold,final=0,0,0
		for tick=1,240 do
			local attackA=if tick==1 then S.AttackIds.Draw elseif tick==115 then S.AttackIds.Cross elseif tick==165 then S.AttackIds.Reverse else 0
			local attackB=if tick==1 then S.AttackIds.Draw elseif tick==115 then S.AttackIds.Reverse elseif tick==165 then S.AttackIds.Cross else 0
			S.step(a.s,input(attackA),nil)
			S.step(b.s,input(attackB),nil)
			cache=C.tick({a,b},cache)
			for id,c in cache do
				assert(id==pairKey(a.player.UserId,b.player.UserId),"unordered or incorrect pair key")
				assert(finiteVec(c.impulse),"nonfinite impulse")
				if c.new then events+=1 end
				hold=math.max(hold,c.age) final=tick
			end
		end
		assert(events>0 and hold>=2 and final<240,"preset swings did not contact or disengage")
		assert(finiteVec(a.s.vel) and finiteVec(b.s.vel),"nonfinite actor velocity")
		return {episodes=events,longest=hold,releasedAfter=final}
	end)

	run("sequence variation and respawn pair-cache isolation", function()
		local oldA,oldB=actor(303,V(0,3,0)),actor(404,V(0,3,0))
		local cache={ [pairKey(303,404)]={age=8,normal=V(1,0,0)} }
		local now=os.clock()
		for seq=1,6 do
			local at=now+(seq-1)/60
			assert(packet(oldA,at,seq,input(seq==1 and 1 or 0)),"valid sequence rejected")
		end
		local freshA,freshB=actor(505,V(0,3,0)),actor(606,V(0,3,0))
		assert(cache[pairKey(505,606)]==nil,"respawn pair inherited previous cache")
		local contacts=C.tick({freshA,freshB},cache)
		for id,c in contacts do
			assert(id==pairKey(505,606),"respawn emitted stale actor pair")
			assert(not c.impulse or finiteVec(c.impulse),"respawn collision impulse invalid")
		end
		return { retainedOldPair=cache[pairKey(303,404)]~=nil }
	end)

	local function loadCase(count, dense)
		local actors={}
		local cols=math.ceil(math.sqrt(count))
		for n=1,count do
			local x=((n-1)%cols)*32
			local z=math.floor((n-1)/cols)*32
			if dense then x=((n-1)%4)*2; z=math.floor((n-1)/4)*2 end
			actors[n]=actor(10000+n,V(x,3,z))
		end
		local cache,elapsed,distinct={}, {}, {}
		for tick=1,120 do
			local start=os.clock()
			for n,a in ipairs(actors) do
				local sway=(tick%12)*.002
				S.step(a.s,input(tick%60==1 and S.AttackIds.Cross or 0,V(sway,0,.35)),nil)
			end
			local contacts=C.tick(actors,cache)
			for id,c in contacts do
				distinct[id]=true
				assert(id==id:match("^%d+/%d+$"),"pair key is not ordered numeric IDs")
				assert(not c.impulse or finiteVec(c.impulse),"nonfinite impulse")
				assert(not c.impulse or c.impulse.Magnitude<=20.001,"impulse exceeded contact bound")
				end
			cache=contacts
			elapsed[tick]=(os.clock()-start)*1000
		end
		table.sort(elapsed)
		local total=0 for _,ms in elapsed do total+=ms end
		local distinctCount=0 for _ in distinct do distinctCount+=1 end
		return { synthetic=true, actorCount=count, ticks=120, dense=dense==true,
			meanMilliseconds=total/#elapsed, maxMilliseconds=elapsed[#elapsed],
			distinctPairContacts=distinctCount, contactedPairsCached=(function() local n=0 for _ in cache do n+=1 end return n end)(),
			networkIncluded=false }
	end

	run("24 actor spatial-cell synthetic load",function() return loadCase(24,false) end)
	run("32 actor spatial-cell synthetic load",function() return loadCase(32,false) end)
	run("bounded dense 24 actor synthetic load",function() return loadCase(24,true) end)
	return results
end
end,
["ServerStorage/SimulationChecks"]=function(script,require)
-- Pure, deterministic regression checks for the simulation module.
-- Each case is isolated so one failure does not hide later results.
local V = Vector3.new

local function near(a, b, epsilon)
	return math.abs(a - b) <= (epsilon or 1e-5)
end

local function sameVector(a, b, epsilon)
	epsilon = epsilon or 1e-5
	return (a - b).Magnitude <= epsilon
end

return function(S)
	local results = { cases = {}, passed = 0, failed = 0 }
	local function case(name, callback)
		local started = os.clock()
		local ok, err = pcall(callback)
		local elapsed = os.clock() - started
		local row = { name = name, ok = ok, seconds = elapsed }
		if not ok then row.error = tostring(err)
		results.failed += 1 else results.passed += 1 end
		table.insert(results.cases, row)
	end
	local function fresh()
		return S.new(V(0, 3, 0), 0)
	end
	local function replay()
		local s = fresh()
		for i = 1, 120 do
			S.step(s, {
				move = (i < 40 and V(0, 0, -1) or V(1, 0, 0)),
				yaw = i < 60 and 0.2 or -0.15,
				attack = if i % 48 == 1 then 1 + math.floor(i / 48) % S.AttackCount else 0,
			}, nil)
		end
		return s
	end

	case("deterministic repeated input", function()
		local a, b = replay(), replay()
		assert(sameVector(a.pos, b.pos), "position diverged")
		assert(sameVector(a.vel, b.vel), "velocity diverged")
		assert(sameVector(a.omega, b.omega), "angular velocity diverged")
		assert(sameVector(a.aim, b.aim), "aim diverged")
		assert(a.active == b.active and a.burst == b.burst, "state diverged")
	end)

	case("preset swings keep bounded angular velocity", function()
		local s=fresh()
		S.step(s,{attack=S.AttackIds.Draw},nil)
		for _=1,120 do S.step(s,{attack=0},nil) end
		assert(s.weaponDrawn, "draw preset did not equip the sword")
		for id=1,S.AttackIds.Draw-1 do
			S.step(s,{attack=id},nil)
			for _=1,90 do
				S.step(s,{attack=0},nil)
				assert(s.omega.Magnitude<=S.MaxOmega+1e-5,"swing exceeded omega limit")
			end
			assert(s.lastAttackId==id and s.active==1,"preset did not own the weapon")
		end
	end)

	case("left click draws once, then starts the cross swing", function()
		local s=fresh()
		S.step(s,{attack=S.AttackIds.Cross},nil)
		assert(s.lastAttackId==S.AttackIds.Draw and not s.weaponDrawn,"first click did not draw")
		for _=1,120 do S.step(s,{attack=0},nil) end
		assert(s.weaponDrawn,"draw did not complete")
		S.step(s,{attack=S.AttackIds.Cross},nil)
		assert(s.lastAttackId==S.AttackIds.Cross,"second click did not cross-swing")
	end)

	case("Light intent draws once, then starts the first combo route", function()
		local s=fresh()
		S.step(s,{attack=S.Intents.Light},nil)
		assert(s.lastAttackId==S.AttackIds.Draw,"first Light did not draw")
		for _=1,160 do S.step(s,{attack=0},nil) end
		S.step(s,{attack=S.Intents.Light},nil)
		assert(s.lastAttackId==S.AttackIds.Cross,"Light did not resolve to Cross")
	end)

	case("Strong intent resolves to a heavy route and a reaction cancels it", function()
		local s=fresh()
		S.step(s,{attack=S.AttackIds.Draw},nil)
		for _=1,160 do S.step(s,{attack=0},nil) end
		S.step(s,{attack=S.Intents.Strong},nil)
		assert(s.lastAttackId~=0 and s.active==1,"Strong did not start a route")
		S.react(s,"LightHit",0,1,1,0)
		for _=1,3 do S.step(s,{attack=S.Intents.Light},nil) end
		assert(S.reactionOf(s),"reaction not active")
	end)

	case("direct joint and aim fields do not steer", function()
		local a,b=fresh(),fresh()
		for i=1,90 do
			local packet={move=V(0,0,-1),yaw=.2,attack=0}
			S.step(a,packet,nil)
			S.step(b,{move=packet.move,yaw=packet.yaw,attack=packet.attack,aim=V(2,1,1),active=4,drive=true},nil)
		end
		assert(sameVector(a.aim,b.aim) and a.active==1 and b.active==1, "untrusted limb fields affected the simulation")
	end)

	case("sustained flight does not spend burst", function()
		local s = fresh()
		s.burst=0
		local burst = s.burst
		for _ = 1, 180 do S.step(s, { fly = true, up = 1 }, nil) end
		assert(s.flight == true, "flight did not remain enabled")
		assert(s.burst >= burst and s.pos.Y>40, "flight consumed burst")
	end)

	case("vitality never heals", function()
		local s = fresh()
		s.vitality=42
		local prior = s.vitality
		for _ = 1, 300 do
			S.step(s, { move = V(0, 0, -1), sprint = true, drive = true }, nil)
			assert(s.vitality <= prior + 1e-6, "vitality increased")
			prior = s.vitality
		end
	end)

	case("jump transitions into step", function()
		local s = fresh()
		S.step(s, { jump = true }, nil)
		local jumped = s.pos.Y > 3 or s.vel.Y > 0
		S.step(s, {step=true, move=V(1,0,0)}, nil)
		assert(jumped, "jump pulse had no effect")
		assert(s.step == 1 and not s.ground, "step state missing after jump transition")
	end)

	case("step pulse respects cooldown", function()
		local s = fresh()
		S.step(s, { step = true }, nil)
		local initial = s.step
		local initialBurst = s.burst
		local control=S.copy(s)
		S.step(control, {}, nil)
		S.step(s, { step = true }, nil)
		assert(sameVector(s.pos, control.pos) and near(initialBurst,s.burst), "repeated pulse retriggered within cooldown")
		assert(s.step == initial, "step state retriggered within cooldown")
	end)

	case("24 states repeated 60 Hz performance", function()
		local states = {}
		for i = 1, 24 do states[i] = fresh() end
		local started = os.clock()
		for frame = 1, 600 do
			for i, s in ipairs(states) do
				S.step(s, { move = V(0, 0, -1), yaw = 0.01 * (i % 5), drive = frame % 2 == 0 }, nil)
			end
		end
		results.performance = {
			states = #states,
			framesPerState = 600,
			steps = #states * 600,
			seconds = os.clock() - started,
		}
	end)

	return results
end
end,
["ServerStorage/StrideChecks"]=function(script,require)
-- Offline real pose graph. Report sagittal angles in degrees with positive toward travel.
return function(root)
	local R,L,S,M,C=require(root.Rig),require(root.Locomotion),require(root.Simulation),require(root.Motion),require(root.Config)
	local results={}
	for _,hz in {30,60,120} do
		local model=game.ServerStorage.OF_LabRig:Clone()
		local rig=R.new(model)
		local s=S.new(Vector3.new(10,3,10),0)
		local a={rig=rig,sim=s,state=M.new(),settings=table.clone(C.Settings),weapon=C.Weapon}
		L.init(a)
		local info={fps=hz,front=0,back=0,split=0,drift=0,peak=0,avg=0,samples=0,walk=0,height=0,under=0}
		local dt,tick=1/hz,0
		local function pitch(k)
			local cf=rig.goals[k]
			return math.deg(math.atan2(cf.UpVector.Z,cf.UpVector.Y))
		end
		for f=1,hz*4 do
			local t=f*dt
			while tick<math.floor(t*60+.0001) do
				tick+=1
				S.step(s,{move=tick<193 and -Vector3.zAxis or Vector3.zero,sprint=tick>=60},nil)
			end
			a.frame=S.root(s)+s.vel*(t-tick/60)
			L.update(a,dt,t)
			local right,left=pitch("RF"),pitch("LF")
			info.drift=math.max(info.drift,a.drift)
			if t>.3 and t<.95 then info.walk=math.max(info.walk,math.abs(right-left)) end
			if t>1.5 and t<3.16 then
				info.front=math.max(info.front,right,left)
				info.back=math.min(info.back,right,left)
				info.split=math.max(info.split,math.abs(right-left))
				info.avg+=math.abs(right-left) info.samples+=1
				info.peak=math.max(info.peak,rig.peakRate)
				for _,k in {"RF","LF"} do
					local cf=rig.goals[k]
					local clearance=cf.Y-cf.UpVector.Y-.5*(math.abs(cf.RightVector.Y)+math.abs(cf.LookVector.Y))
					info.under=math.min(info.under,clearance) info.height=math.max(info.height,clearance)
				end
			end
		end
		info.avg/=info.samples
		info.braked=a.mode=="Idle" and a.planted==2
		info.finish=s.pos.Z
		rig:destroy() model:Destroy()
		table.insert(results,info)
	end
	return results
end
end,
["ServerStorage/TerrainChecks"]=function(script,require)
-- Run in Studio's server during Play. Read-only world probes.
return function()
	local S=require(game.ReplicatedStorage.OneFrame.Simulation)
	local v=Vector3.new
	local tests={}
	local function check(name,initial,dir,frames,expected)
		local s=S.new(initial,0)
		local p=RaycastParams.new()
		p.RespectCanCollide=true
		local minY,maxY=initial.Y,initial.Y
		local peak=0
		for i=1,frames do
			S.step(s,{move=dir},p)
			minY=math.min(minY,s.pos.Y) maxY=math.max(maxY,s.pos.Y)
			if s.unembed then assert(s.linear.Magnitude==0,"correction generated momentum") end
			peak=math.max(peak,s.correction.Magnitude)
		end
		local ok=expected(s,minY,maxY)
		tests[name]={ok=ok,finish=s.pos,minY=minY,maxY=maxY,correction=peak}
	end
	check("railOverlap",v(-13,4,-30),-Vector3.zAxis,110,function(s,lo,hi) return lo>=3.98 and hi>6 end)
	check("railApproach",v(-10,4,-30),-Vector3.xAxis,55,function(s,lo,hi) return s.pos.X> -12.78 and lo>3.98 and hi<4.1 end)
	check("stairs",v(-11.3,4,-32),-Vector3.zAxis,102,function(s,lo,hi) return lo>3.98 and hi>6.5 end)
	check("ramp",v(-22,4,-31),-Vector3.zAxis,80,function(s,lo,hi) return lo>3.98 and hi>5 end)
	return tests
end
end,
["ServerStorage/World/Builder"]=function(script,require)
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

end,
["ServerStorage/World/Props"]=function(script,require)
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

end,
["ServerStorage/UnitTest/RunUnitTest"]=function(script,require)
-- RunUnitTest: discovers and runs unit test cases under ServerStorage.UnitTest.Cases.
-- Each case module returns: function(t) ... end, using t.test(name, fn) and t.expect.
-- Usage: require(ServerStorage.UnitTest.RunUnitTest)(filter, timeout)
--   filter   optional string; runs only case modules whose name contains it
--   timeout  optional seconds per case (default 5)
local ServerStorage = game:GetService("ServerStorage")

local function fmt(v)
	if type(v) == "string" then return string.format("%q", v) end
	return tostring(v)
end

local expect = {}
function expect.equal(actual, expected)
	if actual ~= expected then
		error(string.format("expected %s, got %s", fmt(expected), fmt(actual)), 2)
	end
end
function expect.truthy(value)
	if not value then error(string.format("expected truthy, got %s", fmt(value)), 2) end
end
function expect.falsy(value)
	if value then error(string.format("expected falsy, got %s", fmt(value)), 2) end
end
function expect.near(actual, expected, tolerance) -- use for floating point results
	tolerance = tolerance or 1e-6
	if type(actual) ~= "number" or math.abs(actual - expected) > tolerance then
		error(string.format("expected %s within %s of %s", fmt(actual), fmt(tolerance), fmt(expected)), 2)
	end
end
function expect.throws(fn) -- asserts fn raises; returns the error message
	local ok, err = pcall(fn)
	if ok then error("expected the function to throw, but it returned normally", 2) end
	return err
end
function expect.deepEqual(actual, expected)
	local function eq(a, b)
		if a == b then return true end
		if type(a) ~= "table" or type(b) ~= "table" then return false end
		for k, v in pairs(a) do if not eq(v, b[k]) then return false end end
		for k in pairs(b) do if a[k] == nil then return false end end
		return true
	end
	if not eq(actual, expected) then error("tables are not deeply equal", 2) end
end

-- Runs one test in isolation with a yield-based timeout.
-- A case that never yields (for example a tight infinite loop) cannot be
-- preempted; the timeout only bounds cases that yield while waiting.
local function runOne(fn, timeout)
	local done, ok, err = false, false, nil
	local cpuStart = os.clock()
	task.spawn(function()
		ok, err = pcall(fn)
		done = true
	end)
	local waited = 0
	while not done and waited < timeout do
		waited += task.wait()
	end
	local elapsed = waited > 0 and waited or (os.clock() - cpuStart)
	if not done then
		return "timeout", elapsed, string.format("exceeded %.1fs", timeout)
	elseif ok then
		return "pass", elapsed, nil
	else
		return "fail", elapsed, tostring(err)
	end
end

return function(filter, timeout)
	timeout = timeout or 5
	local totals = { run = 0, passed = 0, failed = 0 }
	local sessionStart = os.clock()

	for _, module in ipairs(ServerStorage.UnitTest.Cases:GetDescendants()) do
		if module:IsA("ModuleScript") and (filter == nil or string.find(module.Name, filter, 1, true)) then
			local okRequire, caseFn = pcall(require, module)
			if not okRequire or type(caseFn) ~= "function" then
				totals.run += 1; totals.failed += 1
				warn(string.format("[FAIL] %s | case did not return a function: %s", module.Name, tostring(caseFn)))
			else
				local t = { expect = expect }
				function t.test(name, fn)
					totals.run += 1
					local status, elapsed, message = runOne(fn, timeout)
					if status == "pass" then
						totals.passed += 1
						print(string.format("[PASS] %s > %s (%.3fs)", module.Name, name, elapsed))
					else
						totals.failed += 1
						warn(string.format("[%s] %s > %s (%.3fs) | %s", string.upper(status), module.Name, name, elapsed, message))
					end
				end
				local okRun, runErr = pcall(caseFn, t)
				if not okRun then
					totals.run += 1; totals.failed += 1
					warn(string.format("[FAIL] %s | error while building cases: %s", module.Name, tostring(runErr)))
				end
			end
		end
	end

	print(string.format("[SUMMARY] %d run, %d passed, %d failed, %.3fs", totals.run, totals.passed, totals.failed, os.clock() - sessionStart))
	return totals
end

end,
["ServerStorage/UnitTest/Cases/Foundation_Test"]=function(script,require)
return function(t)
	local r=game.ReplicatedStorage.OneFrame
	local D,M=require(r.Dynamics),require(r.Motion)
	local expect=t.expect
	for _,z in {.45,1} do
		t.test("spring response independent of step size "..z,function()
			local u,v=D.step(0,1,6,13,z,.5)
			for _,hz in {10,30,60,144,240} do
				local x,y=0,1
				for _=1,hz/2 do x,y=D.step(x,y,6,13,z,1/hz) end
				expect.near(x,u,.00001)
				expect.near(y,v,.00001)
			end
		end)
	end
	t.test("closest pair of finite blade segments",function()
		local p,d=D.closest(-Vector3.xAxis,Vector3.xAxis,-Vector3.yAxis,Vector3.yAxis)
		expect.near(p.Magnitude,0)
		expect.near(d,0)
		local _,gap=D.closest(Vector3.zero,Vector3.xAxis,Vector3.yAxis,Vector3.xAxis+Vector3.yAxis)
		expect.near(gap,1)
	end)
	local base=require(r.Config).Weapon.Relaxed
	t.test("every action fires once and returns to stance at 10 through 240 Hz",function()
		for _,a in M.Moves do
			for _,hz in {10,30,60,144,240} do
				local s=M.new()
				expect.truthy(M.start(s,a.name,0))
				local n=0
				for j=0,math.ceil(a.total*hz)+2 do
					local p=M.sample(s,j/hz,base,1)
					if s.strike then n+=1 end
					for _,x in p do expect.truthy(math.abs(x)<1000) end
				end
				expect.equal(n,1)
				expect.equal(s.move,nil)
				expect.equal(s.phase,"Ready")
			end
		end
	end)
	t.test("feint interrupts anticipation continuously, late cancel rejected",function()
		local s=M.new()
		for i=1,300 do
			local stamp=i*2
			M.start(s,"Heavy",stamp)
			local before=M.sample(s,stamp+.1,base,1)
			expect.truthy(M.start(s,"Feint",stamp+.1))
			local after=M.sample(s,stamp+.1,base,1)
			for k=1,10 do expect.near(after[k],before[k]) end
			M.sample(s,stamp+.6,base,1)
			M.start(s,"Heavy",stamp+.7)
			M.sample(s,stamp+1.12,base,1)
			expect.falsy(M.start(s,"Feint",stamp+1.12))
			expect.truthy(M.start(s,"Interrupt",stamp+1.12))
			M.sample(s,stamp+1.6,base,1)
		end
	end)
	t.test("no lost contact crossing an active window during a hitch",function()
		local s=M.new()
		M.start(s,"Parry",0)
		M.sample(s,.22,base,1)
		expect.equal(s.strike.name,"Parry")
		M.sample(s,.23,base,1)
		expect.equal(s.strike,nil)
	end)
end
end,
}