local D=require(script.Parent.Dynamics)
local Camera={}
Camera.__index=Camera
function Camera.new(c)
	local cc=Instance.new("ColorCorrectionEffect")
	cc.Name="OF_Contact"
	cc.Parent=workspace.CurrentCamera
	return setmetatable({c=c,shake=D.spring(Vector3.zero),fov=D.spring(0),cc=cc,flash=0,finish=0},Camera)
end
function Camera:kick(axis,parry,finish)
	local strength=self.c.Impulse*(self.c.ShakeReduced and .12 or 1)
	self.shake.v+=D.limit(axis,1.6)*.34*strength
	if parry and not self.c.FlashReduced then self.flash=.078 end
	if finish and self.c.Finishers then self.finish=.23 end
end
function Camera:restore()
	local cam=self.cam
	if cam and cam.Parent then
		if cam.CFrame==self.last then cam.CFrame=self.before end
		if math.abs(cam.FieldOfView-self.afterFov)<.002 then cam.FieldOfView=self.beforeFov end
	end
	self.cam=nil
end
function Camera:render(a,dt)
	local cam=workspace.CurrentCamera
	self.flash*=math.exp(-dt*28)
	self.finish*=math.exp(-dt*12)
	self.cc.Contrast=self.flash+self.finish*.25 self.cc.Brightness=self.flash*.52
	if not a or not cam then return end
	if self.cc.Parent~=cam then self.cc.Parent=cam end
	local offset=D.drive(self.shake,Vector3.zero,32,.68,dt)
	local speed=math.clamp((a.speed-15)/18,0,1)
	local flight=if a.sim and a.sim.flightPhase>0 then math.clamp(a.speed/40,0,1)*4.5 else 0
	local goal=(speed*3.15+a.dash*1.65+flight-self.finish*6)*(self.c.ShakeReduced and .15 or 1)
	local zoom=D.drive(self.fov,goal,13,1,dt)
	self.cam=cam
	self.before=cam.CFrame self.beforeFov=cam.FieldOfView
	-- Translation and a small roll keep the optical axis stable.
	cam.CFrame=cam.CFrame*CFrame.new(offset.Y*3,offset.X*4,offset.Z*3)*CFrame.Angles(0,0,math.clamp(offset.Z,-.007,.007))
	cam.FieldOfView=math.clamp(cam.FieldOfView+zoom,1,120)
	self.last=cam.CFrame self.afterFov=cam.FieldOfView
end
function Camera:destroy()
	self:restore() self.cc:Destroy()
end
return Camera