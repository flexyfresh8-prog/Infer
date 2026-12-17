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