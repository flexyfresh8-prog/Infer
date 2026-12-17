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