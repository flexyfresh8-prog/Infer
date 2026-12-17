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
