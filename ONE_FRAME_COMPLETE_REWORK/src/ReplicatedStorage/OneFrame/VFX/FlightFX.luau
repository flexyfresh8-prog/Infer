-- ONE FRAME | Flight presentation: takeoff burst, hover motes, boost streaks, landing impact.
local Pal=require(script.Parent.Palette)
local Sound=require(script.Parent.Sound)
local FlightFX={}
FlightFX.__index=FlightFX
local V=Vector3.new
function FlightFX.new(pool,fx,settings)
	return setmetatable({pool=pool,fx=fx,s=settings,q=1},FlightFX)
end
function FlightFX:setQuality(q) self.q=q end
function FlightFX:takeoff(a)
	local root=a.rig.root
	local pos=root.Position-V(0,2.4,0)
	self.pool:burst(pos,V(0,1,0),{smoke=10,mote=8,wisp=6,spark=4},.5,Pal.VioletBright,a)
	self.fx:ring(pos,V(0,1,0),3.2,Pal.VioletBright,.35)
	Sound.play("Takeoff",root.Position)
	if a.localPlayer and a.camera then a.camera:kick(V(.2,-.3,.25)) end
end
function FlightFX:landing(a,power)
	local hit=a.hitGround
	local pos=hit and hit.Position or a.rig.root.Position-V(0,2.6,0)
	local n=hit and hit.Normal or V(0,1,0)
	local k=math.clamp(power or .6,.3,1.6)
	self.pool:burst(pos,n,{smoke=math.floor(12*k),shard=math.floor(6*k),mote=4,spark=math.floor(6*k)},.7*k,Pal.Violet,a)
	self.fx:ring(pos+n*.08,n,2.5+2.5*k,Pal.VioletBright,.4)
	if self.q>.4 then self.fx:scar(pos,n,1.6*k,Pal.Black) end
	Sound.play("FlightLand",pos,k)
	if a.localPlayer and a.camera then a.camera:kick(V(.3*k,.2,.35*k)) end
end
function FlightFX:update(a,dt,q,ph)
	if ph<2 or not a.v then return end
	local sim=a.sim
	local root=a.rig.root
	local t=os.clock()
	if ph==3 and q>.4 and t>(a.v.hoverAt or 0) then
		a.v.hoverAt=t+.12
		self.pool:burst(root.Position-V(0,2.2,0),V(0,1,0),{mote=2,wisp=1},0,nil,a)
	end
	if sim and sim.flightBoost>.55 and q>.4 and t>(a.v.boostAt or 0) then
		a.v.boostAt=t+.05
		local dir=if a.vel.Magnitude>1 then a.vel.Unit else root.CFrame.LookVector
		local p=root.Position+V(0,.5,0)
		self.fx:line(p-dir*1.5,p-dir*6,Pal.BlueBright,.08,.14,V(0,.1,0))
		if t>(a.v.boostSnd or 0) then a.v.boostSnd=t+.4 Sound.play("Boost",root.Position,.6) end
	end
end
return FlightFX
