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