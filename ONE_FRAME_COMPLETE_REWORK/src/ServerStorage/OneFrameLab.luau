-- Private Studio fixture. Built only on Play, completely absent in released servers.
local Lab={}
local CF,A,V,RGB=CFrame.new,CFrame.Angles,Vector3.new,Color3.fromRGB
local deck,ink,teal,amber,white=RGB(39,53,64),RGB(24,35,46),RGB(71,195,181),RGB(237,142,71),RGB(200,213,207)
function Lab.start()
	local map=Instance.new("Model")
	map.Name="ONE FRAME  |  R6 Studio Lab"
	map.Parent=workspace
	local function box(name,cf,size,color,solid,mat)
		local p=Instance.new("Part")
		p.Name=name p.Size=size p.Anchored=true p.CFrame=cf
		p.Color=color p.Material=mat or Enum.Material.SmoothPlastic
		p.CanCollide=solid==true p.CanQuery=solid==true p.CanTouch=false
		p.CastShadow=solid==true p.Parent=map
		return p
	end
	local function strip(x,z,w,d,color)
		return box("Inlay",CF(x,1.018,z),V(w,.025,d),color)
	end
	local function mark(x,z,w,d,text,color)
		local p=box("Mark",CF(x,1.047,z)*A(0,math.pi*.5,0),V(d,.016,w),deck)
		local s=Instance.new("SurfaceGui")
		s.Face=Enum.NormalId.Top s.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud
		s.PixelsPerStud=36 s.Parent=p
		local l=Instance.new("TextLabel")
		l.Rotation=180 l.BackgroundTransparency=1 l.Size=UDim2.fromScale(1,1)
		l.Font=Enum.Font.GothamBold l.TextScaled=true l.Text=text l.TextColor3=color
		l.Parent=s
	end
	local function circle(x,z,r,col)
		local count=40
		for i=1,count do
			local cf=CF(x,1.027,z)*A(0,math.pi*2*i/count,0)*CF(0,0,r)
			box("Arc",cf,V(2*r*math.tan(math.pi/count)+.015,.02,.093),col)
		end
	end
	box("Practice floor",CF(0,.49,-22),V(84,1.02,80),deck,true,Enum.Material.Concrete)
	for i=-4,4 do strip(i*9,-22,.042,79,ink) end
	for i=-6,1 do strip(0,i*9,83,.042,ink) end
	strip(0,0,12.15,12.15,ink)
	mark(0,-3.9,9,1.25,"O N E   F R A M E",white)
	mark(0,3.78,6,.73,"R 6    /    M O T I O N",teal)
	for _,x in {-5.5,5.5} do strip(x,0,.09,11,teal) end
	circle(0,-20,10.1,white) circle(0,-20,9.73,teal)
	circle(-21,-19,7.7,amber)
	mark(0,-8.5,8.7,.93,"01     /     STRIKE",teal)
	mark(-21,-9.76,10.8,1.03,"02     /     DEFLECT",amber)
	mark(25,3,9,.95,"03     /     SPRINT",white)
	mark(-13,-32,9,.96,"04     /     ASCENT",white)
	for _,side in {-1,1} do
		strip(11*side,-20,.078,22,ink)
		box("Rail",CF(13*side,1.35,-42),V(.45,.72,28),ink,true)
		for j=1,5 do
			local x,z=side*(9+6*j),-51
			if x>18 and x<32 then continue end
			box("Pylon",CF(x,4.08,z),V(1.2,6.16,1.2),ink,true)
			box("Band",CF(x,6.02,z),V(1.23,.38,1.23),side<0 and amber or teal)
		end
	end
	box("Sprint track",CF(25,.49,-63),V(13,1.023,128),ink,true,Enum.Material.Asphalt)
	for _,x in {19,31} do strip(x,-63,.144,127,teal) end
	for n=1,12 do
		local z=-10*n
		strip(25,z,11.8,.083,n%5==0 and amber or white)
		mark(29,z+1,1.81,.69,tostring(10*n),white)
	end
	for i=1,6 do
		local h=i*.43
		box("Step",CF(-13,1+h*.5,-33.5-2.28*i),V(8,h,2.28),i%2==0 and RGB(96,99,103) or RGB(112,116,121),true,Enum.Material.Rock)
	end
	box("Slope",CF(-22,2.1,-41)*A(math.rad(11),0,math.rad(4)),V(7,.35,14),RGB(153,111,71),true,Enum.Material.WoodPlanks)
	local function dummy(name,x,z,scale,color)
		local model=game.ServerStorage.OF_LabRig:Clone()
		model.Name=name
		model:ScaleTo(scale)
		model["Body Colors"].TorsoColor3=color
		model.HumanoidRootPart.Anchored=true
		model.Humanoid.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
		for _,p in model:GetChildren() do if p:IsA("BasePart") then p.CanCollide=false end end
		model:PivotTo(CF(x,1+3*scale,z)*A(0,math.pi,0))
		model.Parent=map model:AddTag("OF_Dummy") if name~="Traverse" then model:AddTag("OF_Target") end
		return model
	end
	dummy("Anchor",0,-16,1,RGB(45,122,129))
	dummy("Counter",-21,-19,1.13,RGB(141,67,38))
	local runner=dummy("Traverse",0,-26,.87,RGB(80,91,113))
	local time=0
	local conn
	conn=game:GetService("RunService").Heartbeat:Connect(function(dt)
		if not runner.Parent then conn:Disconnect() return end
		time+=dt
		local angle=time*1.32
		runner:PivotTo(CF(7*math.sin(angle),3.61,-26)*A(0,math.pi-.58*math.cos(angle),0))
	end)
end
return Lab