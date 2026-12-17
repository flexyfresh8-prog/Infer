-- Developer console and input context. Loaded only in Studio.
local Input=game:GetService("UserInputService")
local Motion=require(script.Parent.Motion)
local E=require(script.Parent.Equipment)
local Console={}
Console.__index=Console
local RGB,V,UD,CF=Color3.fromRGB,Vector3.new,UDim2.fromOffset,CFrame.new
local dark,soft,white,muted,teal,amber=RGB(13,23,31),RGB(29,46,57),RGB(232,241,240),RGB(160,181,194),RGB(116,232,210),RGB(250,173,98)
local function make(kind,parent,props)
	local obj=Instance.new(kind)
	for k,v in props do obj[k]=v end
	obj.Parent=parent
	return obj
end
local function round(p,n) make("UICorner",p,{CornerRadius=UDim.new(0,n or 6)}) end
local function panel(parent,x,y,w,h,color)
	local p=make("Frame",parent,{Position=UD(x,y),Size=UD(w,h),BorderSizePixel=0,BackgroundColor3=color})
	round(p,8) return p
end
local function text(p,x,y,w,h,str,color,size)
	return make("TextLabel",p,{Text=str,Position=UD(x,y),Size=UD(w,h),TextSize=size or 13,TextColor3=color or white,
		TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,Font=Enum.Font.GothamMedium})
end
local function button(p,x,y,w,h,str,fn,col)
	local b=make("TextButton",p,{Position=UD(x,y),Size=UD(w,h),Text=str,Font=Enum.Font.GothamMedium,
		TextColor3=col or white,BackgroundColor3=soft,TextSize=13,BorderSizePixel=0})
	round(b,5)
	b.Activated:Connect(fn)
	return b
end
local params={
	{"Stiffness","Spring frequency",7,36,2},{"Damping","Damping ratio",.25,1,.05},{"Lean","Body lean",0,1.6,.1},
	{"Speed","Attack speed",.3,2,.1},{"Curve","Arc curvature",.5,1.5,.1},{"Blend","Joint response",.45,2,.1},
	{"Inertia","Cape inertia",0,2,.15},{"Wind","Wind strength",0,42,2},{"WindAngle","Wind bearing",0,360,15},
	{"Width","Ribbon width",.3,1.4,.1},{"Lifetime","Trail seconds",.055,.355,.025},{"Particles","Particle gain",0,2,.15},
	{"Impulse","Camera impulse",0,1.5,.1},{"Quality","Effects budget",0,1,.1}}
function Console.new(engine,link)
	local player=game.Players.LocalPlayer
	local gui=make("ScreenGui",player:WaitForChild("PlayerGui"),{Name="OF_MotionLab",ResetOnSpawn=false,DisplayOrder=15})
	local self=setmetatable({engine=engine,gui=gui,debug={},scrolls={},buttons={},clock=0},Console)
	local s=engine.settings
	local main=panel(gui,16,14,300,93,dark)
	local scale=make("UIScale",main,{Scale=1})
	self.scale=scale
	panel(main,14,14,4,20,teal)
	text(main,28,11,173,25,"ONE FRAME",white,17).Font=Enum.Font.GothamBold
	text(main,150,13,60,21,"R6   /   LAB",teal,11)
	local toggle=button(main,232,10,57,28,"F4   +",function() self:toggle() end,teal)
	self.toggleButton=toggle self.main=main
	self.status=text(main,15,42,272,21,"Binding rig…",white,14)
	self.info=text(main,15,65,272,19,"",muted,12)
	local body=panel(main,0,94,300,410,dark)
	body.Visible=false self.body=body
	local function tab(n,label)
		local page=make("ScrollingFrame",body,{Position=UD(12,47),Size=UD(278,354),CanvasSize=UD(0,0),
			BackgroundTransparency=1,ScrollBarThickness=3,ScrollBarImageColor3=teal,BorderSizePixel=0,Visible=n==1})
		self.scrolls[n]=page
		self.buttons[n]=button(body,12+(n-1)*93,7,88,31,label,function()
			for i,b in self.buttons do
				b.TextColor3=if n==i then teal else muted
				self.scrolls[i].Visible=i==n
			end
		end,n==1 and teal or muted)
		return page
	end
	local show,tune,view=tab(1,"Previews"),tab(2,"Tuning"),tab(3,"Inspect")
	show.CanvasSize=UD(0,387)
	for i,name in Motion.Order do
		button(show,((i-1)%3)*91,math.floor((i-1)/3)*35,86,30,name,function() engine.action(name,true) end,
			(name=="Heavy" or name=="Clash") and amber or white)
	end
	button(show,91,280,86,30,"Dash",function() engine.dash() end,teal)
	button(show,182,280,86,30,"Sprint",function() engine.sprint(not engine.sprinting) end,teal)
	text(show,2,323,270,20,"POSE PREVIEW   /   LOCAL ONLY",amber,11)
	for i,p in params do
		local y=(i-1)*36
		text(tune,3,y,141,31,p[2],white,13)
		local val=text(tune,172,y,63,31,"",teal,13)
		val.TextXAlignment=Enum.TextXAlignment.Center
		local function change(d)
			s[p[1]]=math.clamp(s[p[1]]+p[5]*d,p[3],p[4])
			val.Text=string.format(p[1]=="Lifetime" and "%.3f" or "%.2f",s[p[1]])
		end
		button(tune,142,y,31,30,"−",function() change(-1) end)
		button(tune,235,y,31,30,"+",function() change(1) end)
		change(0)
	end
	tune.CanvasSize=UD(0,#params*36)
	local switches={{"Effects","Preview effects"},{"Joints","Joint origins"},{"IK","Limb targets"},{"Blade","Tip path"},{"Velocity","Velocity and balance"},{"Bones","Cloth nodes"},{"States","Live state"},
		{"ShakeReduced","Reduce camera motion"},{"FlashReduced","Reduce flashes"},{"EffectsReduced","Reduce effects"},{"Afterimages","Afterimages"},{"Hitstop","Cosmetic hitstop"},{"Finishers","Finisher contrast"}}
	for i,p in switches do
		local y=(i-1)*35
		text(view,3,y,196,29,p[2],white,13)
		local b
		local function sync()
			b.Text=if s[p[1]] then "On" else "Off"
			b.TextColor3=if s[p[1]] then teal else muted
		end
		b=button(view,204,y,62,29,"",function() s[p[1]]=not s[p[1]] sync() end)
		sync()
	end
	view.CanvasSize=UD(0,#switches*35)
	local help=panel(gui,0,0,648,35,dark)
	help.AnchorPoint=Vector2.new(.5,1) help.Position=UDim2.new(.5,0,1,-16)
	self.help=help
	text(help,0,0,648,35,"LMB Light chain   R Strong   (dash+LMB) Dash attack   (parry+LMB) Riposte   1–4 Swings   E Thrust   Z Lunge   X Turn   C Air   B Sheathe",white,13).TextXAlignment=Enum.TextXAlignment.Center
	local input=make("InputContext",gui,{Name="MotionLab",Priority=50,Sink=false,Enabled=true})
	local function bind(name,keys,press,release)
		local act=make("InputAction",input,{Name=name,Type=Enum.InputActionType.Bool})
		for _,k in keys do make("InputBinding",act,{Name=k,KeyCode=Enum.KeyCode[k]}) end
		act.Pressed:Connect(function() if not Input:GetFocusedTextBox() then press() end end)
		if release then act.Released:Connect(release) end
	end
	bind("Inspect",{"F4"},function() self:toggle() end)
	self.instrument=require(script.Parent.Instrument).new(engine,gui,link)
	return self
end
function Console:toggle()
	self.body.Visible=not self.body.Visible
	self.engine.pilot:setSuspended(self.body.Visible)
	self.toggleButton.Text=if self.body.Visible then "F4   −" else "F4   +"
end
function Console:update(dt)
	self.instrument:update(dt)
	local r=self.engine
	local a=r.current
	local s=r.settings
	self.clock+=dt
	if self.clock>.1 then
		self.clock=0
		local vp=workspace.CurrentCamera.ViewportSize
		local scale=math.clamp(math.min((vp.Y-74)/510,(vp.X-34)/300),.88,1)
		self.scale.Scale=scale
		local height=math.clamp((self.gui.AbsoluteSize.Y-22)/scale-94,120,410)
		self.body.Size=UD(300,height)
		for _,page in self.scrolls do page.Size=UD(278,height-56) end
		self.toggleButton.Text=if Input.PreferredInput==Enum.PreferredInput.Touch then (self.body.Visible and "Close" or "Lab") else (self.body.Visible and "F4   −" or "F4   +")
		self.help.Visible=vp.X>675 and vp.Y>470 and (not self.body.Visible or vp.X>1300) and Input.PreferredInput==Enum.PreferredInput.KeyboardAndMouse
		self.status.Text=if not a then (r.bindingStatus and ("R6 bind failed: "..r.bindingStatus) or "Binding R6…") elseif s.States then string.format("%s    /    %s    ·    %s",a.mode or "Idle",a.state.move and a.state.move.name or (a.state.drawn and "Armed" or "Stowed"),a.state.phase) else "Studio preview"
		self.info.Text=if s.States and a and a.sim then string.format("S%02d   B%02d   E%02d   Δ%.3f    %d fps    %.1f ms",a.sim.active,a.sim.burst,a.sim.exertion,a.drift or 0,1/r.fx.frame,(r.stats.pose or 0)+(r.stats.render or 0)) else "F3    Metrics        F4    Controls"
	end
	local index=0
	local function dot(x,color,y)
		index+=1
		local p=self.debug[index]
		if not p then
			p=E.part("Marker",Vector3.one*.12,color,r.folder)
			p.Material=Enum.Material.Neon self.debug[index]=p
			local bead=Instance.new("SphereHandleAdornment")
			bead.Name="Target" bead.Adornee=p bead.AlwaysOnTop=true bead.ZIndex=2 bead.Radius=.067
			bead.Parent=p
		end
		p.Color=color p.Transparency=.09
		p.Target.Color3=color p.Target.Visible=y==nil
		if y and (x-y).Magnitude>.001 then
			p.Size=V(.044,.044,(x-y).Magnitude) p.CFrame=CFrame.lookAt((x+y)*.5,y)
		else p.Size=Vector3.one*.118 p.CFrame=CF(x) end
	end
	if a then
		local root=a.frame
		if s.Joints then for _,v in a.rig.origins do dot(v,amber) end end
		if s.IK then for k,v in a.rig.targets do dot(v,teal) end end
		if s.Velocity then
			dot(a.com,amber) dot(root.Position,white,root.Position+a.vel*.13)
			dot(a.pelvis,teal,a.pelvis+root.LookVector*1.5)
			for _,f in a.feet do if f.lock then dot(f.lock,amber,f.lock+f.n*.7) end end
			local sim=a.sim
			if sim then
				dot(sim.grip,amber,sim.grip+sim.angular*.075)
				dot(sim.center,white,sim.center+sim.linear*.08)
				dot(sim.pos,teal,sim.pos+sim.correction*5)
				if sim.contact then dot(sim.pos,amber,sim.pos+sim.normal) end
				if sim.lastEngagement>=0 and sim.clock-sim.lastEngagement<25 then
					dot(sim.lastPoint,amber)
					dot(sim.lastPoint,teal,sim.lastPoint+sim.lastNormal*1.5)
					dot(sim.lastPoint,white,sim.lastPoint+sim.lastImpulse*.17)
				end
			end
		end
		if s.Blade then for i,v in a.equip.samples do dot(v,teal,a.equip.samples[i+1]) end end
		if s.Bones then for _,v in a.cloth.points do dot(v,amber) end end
	end
	for i=index+1,#self.debug do self.debug[i].Transparency=1 self.debug[i].Target.Visible=false end
end
function Console:destroy() self.instrument:destroy() self.gui:Destroy() end
return Console
