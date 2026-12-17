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
