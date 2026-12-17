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