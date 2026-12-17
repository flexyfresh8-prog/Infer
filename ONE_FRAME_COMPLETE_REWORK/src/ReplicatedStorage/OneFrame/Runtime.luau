-- ONE FRAME | client director and public event interface
local RS=game:GetService("RunService")
local Players=game:GetService("Players")
local Tags=game:GetService("CollectionService")
local me=Players.LocalPlayer
local root=script.Parent
local C=require(root.Config)
local Rig=require(root.Rig)
local Cloth=require(root.Cloth)
local E=require(root.Equipment)
local FX=require(root.FX)
local Director=require(root.VFX.Director)
local Camera=require(root.Camera)
local Motion=require(root.Motion)
local Prediction=require(root.Prediction)
local L=require(root.Locomotion)
local D=require(root.Dynamics)
local V,CF=Vector3.new,CFrame.new
local R={actors={},links={},pending={},bindingReason=nil,bindingStatus=nil,settings=table.clone(C.Settings),studio=RS:IsStudio(),stats={}}
local function now() return workspace:GetServerTimeNow() end
local function link(signal,f)
	local h=signal:Connect(f)
	table.insert(R.links,h)
	return h
end
local function folder(n,parent)
	local p=Instance.new("Folder")
	p.Name=n p.Parent=parent return p
end
local function remove(model)
	R.pending[model]=nil
	local a=R.actors[model]
	if not a then return end
	if a==R.current then
		if R.sprinting then R.sprint(false) end
		R.current=nil
		R.bindingReason=nil
		R.bindingStatus=nil
	end
	for _,b in R.actors do if b.near==a then b.near=nil end if b.opponent==model then b.opponent=nil end end
	Director.detach(a)
	a.rig:destroy()
	a.folder:Destroy()
	R.actors[model]=nil
end
local function queue(m)
	if m and not R.actors[m] then
		R.pending[m]=os.clock()+12
		if m==me.Character then R.bindingReason=nil R.bindingStatus=nil end
	end
end
local function build(model)
	if R.actors[model] then return end
	local rig,reason=Rig.new(model)
	if not rig then
		if me.Character==model then R.bindingReason=reason end
		return
	end
	if me.Character==model then R.bindingReason=nil R.bindingStatus=nil end
	local own=me.Character==model
	local a={rig=rig,localPlayer=own,npc=Tags:HasTag(model,"OF_Dummy"),folder=folder(model.Name,R.folder),
		camera=R.camera,fx=R.fx,state=Motion.new(),settings=R.settings,elapsed=0,lod=0,quality=1,weapon=C.Weapon}
	rig:show(true)
	a.equip=E.new(a,a.weapon)
	a.cloth=Cloth.new(a,C.Cape)
	L.init(a)
	Director.attach(a)
	R.actors[model]=a
	R.pending[model]=nil
	if own then R.current=a end
end
function R.replace(model,weapon,cape)
	local a=R.actors[model]
	if not a then return false end
	if weapon then
		local new=E.new(a,weapon)
		a.equip:destroy() a.equip=new a.weapon=weapon
	end
	if cape then
		local new=Cloth.new(a,cape)
		a.cloth:destroy() a.cloth=new
	end
	return true
end
function R.mask(model,weights)
	local a=R.actors[model]
	if a then a.rig.mask=weights end
end
function R.opponent(model,other)
	local a=R.actors[model]
	if a then a.opponent=other end
end
-- Apply a server-timed cosmetic event. Never computes damage, movement or hitboxes.
function R.play(model,name,options)
	local a=R.actors[model]
	if not a or a.rig.h.Health<=0 then return false end
	local o=options or {}
	local t=o.time or now()
	if name=="Dash" then R.stepPulse=true return true end
	if name=="Release" then Motion.release(a.state,t) return true end
	if name=="Jump" then a.jumpPulse=true return true end
	local ok=Motion.start(a.state,name,t,o)
	if ok then
		a.equip:clear()
		a.impact=nil
	end
	return ok
end
function R.action(name,force,direction,hold)
	if not R.studio or not R.current then return false end
	return R.play(R.current.rig.model,name,{speed=R.settings.Speed,force=force,direction=direction or 0,hold=hold})
end
function R.sprint(on) if R.studio then R.sprinting=on end end
function R.dash() if R.studio then R.stepPulse=true return true end end
local function onStrike(a,m)
	local r,x,e=a.rig,a.state,a.equip
	local v=r.root.CFrame.LookVector
	local point=x.contact or (e.b and e.b:Lerp(e.t,.67) or r.root.Position+v*2)
	if m.contact then
		local other=a.near and a.near.equip
		if not x.contact and e.t and other and other.t then
			local mid,dist=D.closest(e.b,e.t,other.b,other.t)
			if dist<2 then point=mid end
		end
		local perfect=m.name=="Parry"
		a.fx:contact(point,v,perfect,e.model)
		if a.localPlayer then a.camera:kick(V(.38,.18+x.dir*.5,.41),perfect) end
		if perfect and a.settings.Hitstop then a.freeze=now()+.034 end
	elseif m.heavy then
		a.fx:line(point-v*1.5,point+v*3,Color3.fromRGB(255,199,122),.25,.117,Vector3.yAxis*.35)
		if a.localPlayer then a.camera:kick(V(-.71,.07,.52)) end
		a.impact=now()+m.t[2]*.74/x.rate
	elseif m.reaction and a.localPlayer then
		a.camera:kick(V(.57,x.dir*.7,-.27)*x.power,false,m.name=="Break")
	end
end
local function simulate(dt)
	local stamp=now()
	for m,deadline in R.pending do
		if deadline<os.clock() then
			R.pending[m]=nil
			if m==me.Character and not R.current then R.bindingStatus=R.bindingReason or "Character did not load" end
		elseif m:IsDescendantOf(workspace) then
			build(m)
		end
	end
	local cam=workspace.CurrentCamera
	if not cam then return end
	local pre=os.clock()
	for m,a in R.actors do
		local r=a.rig
		if not m:IsDescendantOf(workspace) or not r.root.Parent or r.h.Health<=0 or not m:FindFirstChild("Torso") then remove(m) continue end
		if a.localPlayer then Prediction.predict(a,R,dt) else Prediction.remote(a) end
		local d=if a.localPlayer then 0 else (r.root.Position-cam.CFrame.Position).Magnitude
		a.lod=if d<C.Near then 0 elseif d<C.Mid then 1 elseif d<C.AnimationRange then 2 else 3
		if a.lod==3 then
			if a.folder.Parent then a.folder.Parent=nil a.equip:clear() r:show(false) end
			continue
		elseif not a.folder.Parent then a.folder.Parent=R.folder r:show(true) end
		a.elapsed+=dt
		local period=if a.lod==0 then 0 elseif a.lod==1 then 1/30 else 1/15
		if a.elapsed<period or stamp<(a.freeze or 0) then continue end
		local h=math.clamp(a.elapsed,1/1000,.18)
		a.elapsed=0
		a.quality=R.fx.quality
		r:show(true)
		L.update(a,h,stamp)
		if a.settings.Effects and a.state.strike then a.pendingStrike=a.state.strike end
	end
	R.stats.pose=(os.clock()-pre)*1e3
end
local function render(dt)
	simulate(dt)
	local pre=os.clock()
	local stamp=now()
	if R.settings.Effects then R.camera:render(R.current,dt) end
	R.fx:update(dt)
	Director.tick(dt)
	for _,a in R.actors do
		if a.lod==3 or not a.state.pose then
			if a.v and (a.v.wind.wasMoving or a.v.slash and a.v.slash.active) then Director.update(a,dt,stamp) a.v.wind:update(dt,3,0) a.v.slash:cancel() end
			continue
		end
		local show=a.fx:allow(a.rig.root.Position)
		a.equip:update(dt,show)
		a.cloth:update(dt)
		Director.update(a,dt,stamp)
		if a.pendingStrike then local move=a.pendingStrike a.pendingStrike=nil onStrike(a,move) end
		if a.impact and stamp>=a.impact then
			if a.floor then a.fx:land(a.hitGround,1.14,a.vel) end
			a.impact=nil
		end
		if show then a.fx:motion(a,stamp) end
	end
	if R.ui then R.ui:update(dt) end
	R.stats.render=(os.clock()-pre)*1e3
end
function R.start()
	if R.folder then return end
	R.folder=folder("OF_Local",workspace)
	R.fx=FX.new(folder("Pool",R.folder),R.settings)
	R.camera=Camera.new(R.settings)
	Director.start(R,R.folder)
	task.spawn(function()
		local strike=root:WaitForChild("Strike",30)
		if strike and R.folder then Director.listen(strike) end
	end)
	Prediction.start(R,link)
	local watches={}
	local function follow(p)
		-- Subscribe before reading Character so a spawn between those operations
		-- cannot be missed, leaving the R6 lab waiting forever.
		watches[p]={p.CharacterAdded:Connect(queue),p.CharacterRemoving:Connect(remove)}
		if p.Character then queue(p.Character) end
	end
	local function unwatch(p)
		for _,h in watches[p] or {} do h:Disconnect() end
		watches[p]=nil
		if p.Character then remove(p.Character) end
	end
	R.unwatch=unwatch
	link(Players.PlayerAdded,follow)
	link(Players.PlayerRemoving,unwatch)
	for _,p in Players:GetPlayers() do follow(p) end
	link(Tags:GetInstanceAddedSignal("OF_Dummy"),queue)
	link(Tags:GetInstanceRemovedSignal("OF_Dummy"),remove)
	for _,m in Tags:GetTagged("OF_Dummy") do queue(m) end
	link(RS.PreAnimation,function() for _,a in R.actors do a.rig:releaseAnimator() end end)
	link(RS.PreSimulation,function() for _,a in R.actors do a.rig:readAnimator() end end)
	RS:BindToRenderStep("OF_Reset",Enum.RenderPriority.Camera.Value-1,function() R.camera:restore() end)
	RS:BindToRenderStep("OF_Visual",Enum.RenderPriority.Camera.Value+2,render)
	if R.studio and C.StudioControls then
		R.ui=require(root.Console).new(R,link)
		require(root.Probe).attach(R)
	end
end
function R.stop()
	for _,h in R.links do h:Disconnect() end
	table.clear(R.links)
	for _,p in Players:GetPlayers() do R.unwatch(p) end
	RS:UnbindFromRenderStep("OF_Reset") RS:UnbindFromRenderStep("OF_Visual")
	for m in R.actors do remove(m) end
	if R.ui then R.ui:destroy() R.ui=nil end
	Director.stop()
	R.pilot:destroy() R.camera:destroy() R.folder:Destroy() R.folder=nil
	table.clear(R.pending)
end
return R