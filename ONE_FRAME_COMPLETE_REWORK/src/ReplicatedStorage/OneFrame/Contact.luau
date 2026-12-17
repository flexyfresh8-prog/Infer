-- Swept capsules with linearly interpolated endpoints over one fixed tick.
local C={}
local S=require(script.Parent.Simulation)
local D=require(script.Parent.Dynamics)
local T=require(script.Parent.Tuning)
local clamp=math.clamp
local function nearest(a,b,c,d)
	local u,v,w=b-a,d-c,a-c
	local x,y,z=u:Dot(u),u:Dot(v),v:Dot(v)
	local l,m=u:Dot(w),v:Dot(w)
	local det=x*z-y*y
	local k=if det>1e-7*x*z then clamp((y*m-z*l)/det,0,1) else 0
	local t=if z>1e-10 then clamp((m+y*k)/z,0,1) else 0
	k=if x>1e-10 then clamp((y*t-l)/x,0,1) else 0
	return a+u*k,c+v*t,k,t
end
function C.sweep(a,b,e,f,c,d,g,h,radius)
	local va,vb,vc,vd=e-a,f-b,g-c,h-d
	-- A convex combination of endpoint velocities cannot close faster than this.
	local bound=math.max((va-vc).Magnitude,(va-vd).Magnitude,(vb-vc).Magnitude,(vb-vd).Magnitude)
	local u=0
	for _=1,32 do
		local p,q,s,t=nearest(a+va*u,b+vb*u,c+vc*u,d+vd*u)
		local gap=(p-q).Magnitude-radius
		if gap<=.0002 then
			local relative=va:Lerp(vb,s)-vc:Lerp(vd,t)
			return {time=u,point=(p+q)*.5,normal=D.unit(p-q,D.unit(-relative,Vector3.yAxis)),
				u=s,v=t,relative=relative*T.Hz,depth=math.max(0,-gap)}
		end
		if bound<.00001 or gap>(1-u)*bound then return nil end
		u+=gap/bound
	end
	return nil
end
-- The same contact Jacobian is used for constrained inverse mass and response.
-- Sample in local space at impact to avoid subtracting large world coordinates.
local function columns(s,along,fraction)
	if s.fixed then return nil end
	local old=s.oldAim or s.aim
	local q=old:Lerp(s.aim,fraction)
	local carry=s.carry+((s.oldCarry or s.carry)-s.carry)*(1-fraction)
	local effort=s.engaged+((s.oldEngaged or s.engaged)-s.engaged)*(1-fraction)
	local frame=CFrame.Angles(0,s.yaw+D.wrap((s.oldYaw or s.yaw)-s.yaw)*(1-fraction),0)
	local dist=T.Pivot+T.Length*along
	local function point(aim)
		local grip,angle=S.localBlade(aim,carry,effort)
		return grip+angle.LookVector*dist
	end
	local function derivative(axis)
		local dq=axis*.002
		return frame:VectorToWorldSpace((point(q+dq)-point(q-dq))*250)
	end
	return {derivative(Vector3.xAxis),derivative(Vector3.yAxis),derivative(Vector3.zAxis)}
end
local function transpose(j,n)
	return Vector3.new(j[1]:Dot(n),j[2]:Dot(n),j[3]:Dot(n))
end
local function inverseMass(j,n)
	if not j then return 0 end
	local w=transpose(j,n)
	return 1/T.BodyMass+w:Dot(w)/T.Inertia
end
function C.check(a,b,old)
	if a.unembed or b.unembed then return nil end
	local radius=.19
	local c=C.sweep(a.oldBase,a.oldTip,a.base,a.tip,b.oldBase,b.oldTip,b.base,b.tip,radius)
	if not c and old then
		-- Hysteresis retains the episode at a tiny gap but cannot generate force.
		local p,q,u,v=nearest(a.base,a.tip,b.base,b.tip)
		if (p-q).Magnitude<=.223 then
			return {time=1,age=old.age+1,new=false,point=(p+q)*.5,normal=D.unit(p-q,old.normal),u=u,v=v,
				relative=Vector3.zero,depth=0,speed=0,slide=Vector3.zero,impulse=Vector3.zero,resting=true}
		end
	end
	if not c then return end
	c.age=old and old.age+1 or 1
	c.new=not old
	local p,q=nearest(a.base,a.tip,b.base,b.tip)
	if old and c.time==0 and (p-q).Magnitude>.223 and c.relative:Dot(c.normal)>=0 then return end
	if old and c.depth>radius-.001 then c.normal=old.normal end
	c.speed=math.max(0,-c.relative:Dot(c.normal))
	c.slide=c.relative-c.normal*c.relative:Dot(c.normal)
	c.impulse=Vector3.zero
	if c.speed<.001 then return c end
	c.jA=columns(a,c.u,c.time) c.jB=columns(b,c.v,c.time)
	local inv=inverseMass(c.jA,c.normal)+inverseMass(c.jB,c.normal)
	if inv<1e-6 then return c end
	local magnitude=math.min(18,c.speed*(c.new and 1.19 or 1)/inv)
	local tangent=Vector3.zero
	if c.slide.Magnitude>.001 then
		local u=c.slide.Unit
		local denom=inverseMass(c.jA,u)+inverseMass(c.jB,u)
		tangent=-u*math.min(magnitude*.24,c.slide.Magnitude/math.max(.001,denom))
	end
	c.impulse=c.normal*magnitude+tangent
	return c
end
function C.respond(a,point,impulse,normal,j,fraction)
	if a.fixed or impulse.Magnitude<.0001 then return end
	if not j then
		local u=clamp((point-a.base):Dot(a.rotation.LookVector)/T.Length,0,1)
		j=columns(a,u,1)
	end
	local previous=a.omega
	a.omega=D.limit(a.omega+D.limit(transpose(j,impulse)/T.Inertia,8),T.MaxOmega)
	-- Apply the velocity change for only the remaining part of this tick.
	-- World translation stays inside the next environment sweep.
	local residual=(1-(fraction or 1))/T.Hz
	if residual>0 then
		a.aim=(a.aim+(a.omega-previous)*residual):Max(T.MinAim):Min(T.MaxAim)
		S.geometry(a)
	end
	a.vel=D.limit(a.vel+impulse/T.BodyMass,112)
	a.angular=(Vector3.yAxis*(a.omega.X+a.turn)+a.rotation.RightVector*a.omega.Y)*T.Inertia
	a.impulse+=impulse
	a.contact=true
	a.stability=math.max(.16,a.stability-impulse.Magnitude*.009)
	a.lastEngagement=a.clock a.lastPoint=point a.lastNormal=normal or D.unit(impulse,Vector3.yAxis)
	a.lastImpulse=impulse
end
-- Stable traversal and a cell broad phase. Call only from the authoritative scheduler.
function C.tick(list,pairs)
	local cells={}
	local result={}
	for _,r in list do
		local a=r.s
		local key=(a.pos/16):Floor()
		for x=-1,1 do for y=-1,1 do for z=-1,1 do
			local group=cells[key+Vector3.new(x,y,z)]
			if not group then continue end
			for _,other in group do
				local b=other.s
				if (a.pos-b.pos).Magnitude>15 then continue end
				local id=math.min(r.player.UserId,other.player.UserId).."/"..math.max(r.player.UserId,other.player.UserId)
				local c=C.check(a,b,pairs[id])
				if not c then continue end
				result[id]=c
				if c.impulse.Magnitude>.0001 then
					C.respond(a,c.point,c.impulse,c.normal,c.jA,c.time)
					C.respond(b,c.point,-c.impulse,-c.normal,c.jB,c.time)
					a.normal=c.normal b.normal=-c.normal
				end
			end
		end end end
		if not cells[key] then cells[key]={} end
		table.insert(cells[key],r)
	end
	return result
end
return C