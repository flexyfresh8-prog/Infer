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
