-- Fixed-step kinematic laboratory. Authority stays on this server regardless of network ownership.
local storage=game:GetService("ReplicatedStorage").OneFrame
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local S,T,P=require(storage.Simulation),require(storage.Tuning),require(storage.Protocol)
local Contact=require(storage.Contact)
local contacts={}
local input,snapshot=storage.Intent,storage.Frame
-- Strike: compact server->client combat confirmations (hit/guard/parry/death). Created here so
-- the original .rbxl needs no edits. Clients WaitForChild("Strike").
local strike=storage:FindFirstChild("Strike")
if not strike then
	strike=Instance.new("RemoteEvent") strike.Name="Strike" strike.Parent=storage
end
local CombatServer=require(game:GetService("ServerStorage"):WaitForChild("CombatServer"))
CombatServer.init(strike)
local list,byPlayer={},{}
local studio=Run:IsStudio()
local function remove(p,m)
	local rec=byPlayer[p]
	if not rec or (m and rec.model~=m) then return end
	table.remove(list,table.find(list,rec))
	for k in contacts do if ("/"..k.."/"):find("/"..p.UserId.."/",1,true) then contacts[k]=nil end end
	byPlayer[p]=nil
end
local function add(p,m)
	local root=m:WaitForChild("HumanoidRootPart",10)
	local h=m:WaitForChild("Humanoid",10)
	local untilTime=os.clock()+8
	while not m:IsDescendantOf(workspace) and os.clock()<untilTime and p.Character==m do Run.Heartbeat:Wait() end
	if p.Character~=m or not root or not h or not m:IsDescendantOf(workspace) then return end
	if byPlayer[p] and byPlayer[p].model==m then return end
	remove(p)
	root.Anchored=true h.AutoRotate=false
	for _,part in m:GetDescendants() do if part:IsA("BasePart") then part.CanCollide=false end end
	local _,yaw=root.CFrame:ToOrientation()
	local rec={player=p,model=m,part=root,h=h,world=S.world(m),s=S.new(root.Position,yaw),seq=0,applied=0,pending={},stamp=0,
		budget=12,recv=0,input={yaw=yaw},drops=0}
	byPlayer[p]=rec table.insert(list,rec)
	table.sort(list,function(a,b) return a.player.UserId<b.player.UserId end)
end
local function join(p)
	p.CharacterAdded:Connect(function(m)
		add(p,m)
		local root=m:WaitForChild("HumanoidRootPart",10)
		if root then CombatServer.broadcast(CombatServer.Kind.Respawn,root.Position,m,m,nil,nil,1) end
	end)
	p.CharacterRemoving:Connect(function(m) remove(p,m) end)
	if p.Character then task.spawn(add,p,p.Character) end
end
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(remove)
for _,p in Players:GetPlayers() do join(p) end
input.OnServerEvent:Connect(function(p,m,seq,stamp,packet,earlier)
	local rec=byPlayer[p]
	if not rec or rec.model~=m or rec.h.Health<=0 then return end
	if not P.enqueue(rec,workspace:GetServerTimeNow(),seq,stamp,packet,earlier) then rec.drops+=1 end
end)
local elapsed,tickCount,total,high,work,dropped=0,0,0,0,0,0
local reference
local function calibrate()
	if not reference then
		for _,m in game:GetService("CollectionService"):GetTagged("OF_Dummy") do
			if m.Name=="Anchor" and m:FindFirstChild("HumanoidRootPart") then
				m:SetAttribute("OF_Reference",true)
				reference=S.reference(m.HumanoidRootPart.CFrame)
				break
			end
		end
	end
	if not reference then return end
	for _,r in list do
		local s=r.s
		if (s.pos-reference.pos).Magnitude>14 then r.fixture=nil continue end
		local c=Contact.check(s,reference,r.fixture)
		r.fixture=c
		if c then
			if c.new then r.touches=(r.touches or 0)+1 end
			r.maxHold=math.max(r.maxHold or 0,c.age)
			if c.impulse.Magnitude>.001 then Contact.respond(s,c.point,c.impulse,c.normal,c.jA,c.time) end
		end
	end
end
local function advance()
	tickCount+=1
	if tickCount%60==0 then
		for _,p in Players:GetPlayers() do
			if not byPlayer[p] and p.Character and p.Character:IsDescendantOf(workspace) and p.Character:FindFirstChild("HumanoidRootPart") and p.Character:FindFirstChild("Humanoid") and p.Character.Humanoid.Health>0 then task.defer(add,p,p.Character) end
		end
	end
	local now=workspace:GetServerTimeNow()
	for i=#list,1,-1 do
		local r=list[i]
		if not r.part.Parent or r.h.Health<=0 then remove(r.player) continue end
		local intent=P.consume(r,now)
		S.step(r.s,intent,r.world)
		if r.s.pos.Y<workspace.FallenPartsDestroyHeight+15 then r.h.Health=0 end
	end
	if studio and #list==1 then calibrate() end
	if #list>1 then contacts=Contact.tick(list,contacts) end
	CombatServer.step(list,now)
	for _,r in list do
		local cf=S.root(r.s)
		if r.part.CFrame~=cf then r.part.CFrame=cf end
	end
	if tickCount%(T.Hz/T.SnapshotHz)==0 then
		for _,r in list do
			local b=P.pack(r.s)
			for _,viewer in list do
				if (r.s.pos-viewer.s.pos).Magnitude<185 then snapshot:FireClient(viewer.player,r.model,r.applied,b) end
			end
		end
	end
end
Run.Heartbeat:Connect(function(dt)
	elapsed+=dt
	local h=1/T.Hz
	if elapsed>h*(T.MaxBatch+1) then dropped+=math.floor(elapsed/h)-T.MaxBatch elapsed=h*T.MaxBatch end
	for _=1,T.MaxBatch do
		if elapsed<h then break end
		elapsed-=h
		local start=os.clock()
		advance()
		local cost=(os.clock()-start)*1000
		work+=1 total+=cost high=math.max(high,cost)
	end
	if studio and work>=120 then
		script:SetAttribute("MeanMs",total/work) script:SetAttribute("PeakMs",high)
		script:SetAttribute("DiscardedTicks",dropped) script:SetAttribute("Ticks",tickCount)
		high,total,work=0,0,0
	end
end)
if studio then
	-- Server-side review reset. Never exposed as a remote.
	local review=Instance.new("BindableFunction")
	review.Name="Review"
	review.OnInvoke=function(pos,heading)
		local r=list[1] if not r then return end
		if pos then
			table.clear(r.pending)
			r.fixture=nil r.touches=0 r.maxHold=0
			local tick=r.s.clock
			r.s=S.new(pos,heading or 0) r.s.clock=tick+1 r.input={yaw=heading or 0}
			r.part.CFrame=S.root(r.s)
		end
		return {touches=r.touches,maxHold=r.maxHold,point=r.s.lastPoint,impulse=r.s.lastImpulse,tick=r.s.clock,sequence=r.seq,applied=r.applied,pending=#r.pending,pos=r.s.pos,tip=r.s.tip,burst=r.s.burst,
			rejected=r.drops,active=r.s.active,flight=r.s.flight,speed=r.s.vel.Magnitude,step=r.s.step}
	end
	review.Parent=script
end