-- Exact homogeneous spring solution for a held goal. Scalar and Vector3.
local D = {}
local exp, sin, cos, sqrt = math.exp, math.sin, math.cos, math.sqrt
function D.step(x,v,goal,w,z,dt)
	local d=x-goal
	local b=v+d*(z*w)
	local e=exp(-z*w*dt)
	local c,s
	if z>=.99999 then
		c,s=1,dt
		e=exp(-w*dt)
		b=v+d*w
		z=1
	else
		local h=w*sqrt(1-z*z)
		c,s=cos(h*dt),sin(h*dt)/h
	end
	return goal+(d*c+b*s)*e,(v*c-(v*(z*w)+d*(w*w))*s)*e
end
function D.spring(x)
	return {x=x,v=x*0}
end
function D.drive(s,target,w,z,dt)
	s.x,s.v=D.step(s.x,s.v,target,w,z,dt)
	return s.x
end
function D.ease(x)
	x=math.clamp(x,0,1)
	return x*x*(3-2*x)
end
-- Explosive sword acceleration: rapid launch into contact, crisp deceleration into zanshin.
function D.snapEase(x)
	x=math.clamp(x,0,1)
	return 1-(1-x)^3.2
end
-- Weighted deceleration for deliberate sheathing, heavy recoveries, and breathing settles.
function D.settle(x)
	x=math.clamp(x,0,1)
	return 1-(1-x)^2.2
end
function D.unit(v,default)
	return if v.Magnitude<.00001 then default else v.Unit
end
function D.limit(v,n)
	return if v.Magnitude>n then v.Unit*n else v
end
function D.alpha(rate,dt)
	return 1-exp(-rate*dt)
end
function D.wrap(r)
	return math.atan2(sin(r),cos(r))
end
-- Minimum-twist rotation from the anatomical down axis. Use shortest-arc
-- quaternion interpolation (CFrame:Lerp) only for local blends, never for spins.
function D.aim(dir,limit)
	local down=-Vector3.yAxis
	local n=D.unit(dir,down)
	local axis=down:Cross(n)
	local angle=math.acos(math.clamp(-n.Y,-1,1))
	return CFrame.fromAxisAngle(D.unit(axis,Vector3.xAxis),math.min(angle,limit))
end
function D.closest(a,b,c,d)
	local u,v,r=b-a,d-c,a-c
	local uu,vv,uv=u:Dot(u),v:Dot(v),u:Dot(v)
	local ur,vr=u:Dot(r),v:Dot(r)
	local denom=uu*vv-uv*uv
	local s=if denom>1e-6 then math.clamp((uv*vr-vv*ur)/denom,0,1) else 0
	local t=math.clamp((uv*s+vr)/math.max(vv,1e-6),0,1)
	s=math.clamp((uv*t-ur)/math.max(uu,1e-6),0,1)
	return (a+u*s+c+v*t)*.5,(a+u*s-c-v*t).Magnitude
end
return D
