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
