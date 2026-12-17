-- ONE FRAME | Flight state machine (pure, deterministic, headless-testable).
-- Server-authoritative: identical code runs in Simulation.step (server) and client prediction.
-- No physics forces; velocity is authored. Bank/pitch are packed by Protocol for every client.
-- Phases: 0 none | 1 takeoff | 2 cruise | 3 hover | 4 landing.
local T=require(script.Parent.Tuning)
local D=require(script.Parent.Dynamics)
local F={}
F.Phase={None=0,Takeoff=1,Cruise=2,Hover=3,Landing=4}
local V=Vector3.new
local Z=Vector3.zero
local clamp=math.clamp
local function planar(v) return V(v.X,0,v.Z) end

function F.init(s)
	s.flightPhase=0 s.flightBank=0 s.flightPitch=0 s.flightAlt=s.pos.Y
	s.flightBoost=0 s.flightClock=0 s.flightLock=0
end
function F.airborne(s) return s.flightPhase>0 end
function F.beginLanding(s)
	if s.flightPhase>0 and s.flightPhase~=4 then s.flightPhase=4 s.flightClock=0 end
end
function F.abort(s)
	s.flightPhase=0 s.flight=false s.flightBoost=0 s.flightBank=0 s.flightPitch=0 s.flightClock=0
end
function F.touchdown(s)
	s.flightPhase=0 s.flight=false s.flightBoost=0 s.flightClock=0 s.flightBank=0 s.flightPitch=0
end
function F.edge(s,i)
	local want=i.fly==true
	if s.flightLock==1 and s.exertion>=T.FlyRecover then s.flightLock=0 end
	if want and s.flightPhase==0 then
		if s.flightLock==0 and s.exertion>=T.FlyMin then
			s.flightPhase=if s.ground then 1 else 2
			s.flightClock=0 s.flightAlt=s.pos.Y
			s.exertion=math.max(0,s.exertion-T.FlyTakeoffCost)
		end
	elseif not want and s.flightPhase>0 then
		F.beginLanding(s)
	end
	s.flight=s.flightPhase>0
end
function F.drain(s)
	local ph=s.flightPhase
	if ph==2 then return T.FlyDrain+s.flightBoost*T.FlyBoostDrain end
	if ph==3 then return T.FlyHoverDrain end
	return 0
end
function F.step(s,i,h,v,gd,drive)
	local ph=s.flightPhase
	s.flightClock+=1
	if s.exertion<=0 and ph>0 and ph~=4 then F.beginLanding(s) s.flightLock=1 ph=4 end
	local heading=planar(i.move or Z)
	if heading.Magnitude>1 then heading=heading.Unit end
	local up=clamp(i.up or 0,-1,1)
	local boostT=(i.sprint==true and ph==2) and 1 or 0
	s.flightBoost+=(boostT-s.flightBoost)*math.min(1,T.FlyBoostRate*h)
	local hxz=planar(v)
	local speed=hxz.Magnitude
	local vy=v.Y
	if ph==1 then
		local u=clamp(s.flightClock*h/T.FlyTakeoff,0,1)
		vy=T.FlyRise*(math.pi/2)*math.sin(math.pi*u)+up*T.FlyVert*u
		hxz+=D.limit(heading*T.FlySpeed*.5-hxz,T.FlyAccel*drive*h)
		if u>=1 then
			s.flightPhase=if heading.Magnitude<.1 and up==0 then 3 else 2
			s.flightClock=0 s.flightAlt=s.pos.Y
		end
	elseif ph==2 then
		local target=T.FlySpeed+(T.FlyBoostSpeed-T.FlySpeed)*s.flightBoost
		local rate=if heading.Magnitude<.1 then T.FlyBrake else T.FlyAccel
		hxz+=D.limit(heading*target-hxz,rate*drive*h)
		if up~=0 then vy=up*T.FlyVert s.flightAlt=s.pos.Y
		else vy=clamp((s.flightAlt-s.pos.Y)*2.4,-7,7) end
		if heading.Magnitude<.1 and up==0 and speed<2.5 then
			s.flightPhase=3 s.flightClock=0 s.flightAlt=s.pos.Y
		end
	elseif ph==3 then
		hxz+=D.limit(-hxz,T.FlyHoverRate*6*drive*h)
		vy=clamp((s.flightAlt-s.pos.Y)*2.6,-6,6)
		if heading.Magnitude>.1 or up~=0 then s.flightPhase=2 s.flightClock=0 end
	elseif ph==4 then
		hxz+=D.limit(heading*T.FlySpeed*.35-hxz,T.FlyBrake*drive*h)
		local dist=gd or 80
		vy=-math.min(T.FlyLandRate,3+dist*1.1)
		if dist<T.FlyFlare then vy=-math.max(2.5,dist*1.4) end
	end
	if s.pos.Y>=T.FlyCeiling and vy>0 then vy=0 end
	local bankT=clamp(s.turn*T.FlyBankGain*(speed/T.FlySpeed),-T.FlyBankMax,T.FlyBankMax)
	s.flightBank+=(bankT-s.flightBank)*math.min(1,T.FlyBankRate*h)
	local pitchT=clamp(vy*T.FlyPitchGain,-T.FlyPitchMax,T.FlyPitchMax)
	s.flightPitch+=(pitchT-s.flightPitch)*math.min(1,T.FlyBankRate*h)
	return hxz+V(0,vy,0)
end
return F
