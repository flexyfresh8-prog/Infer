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