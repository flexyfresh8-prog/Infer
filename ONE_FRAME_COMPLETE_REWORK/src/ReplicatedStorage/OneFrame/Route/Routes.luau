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
