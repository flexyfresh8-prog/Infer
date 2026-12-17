-- Run in Studio's server during Play. Read-only world probes.
return function()
	local S=require(game.ReplicatedStorage.OneFrame.Simulation)
	local v=Vector3.new
	local tests={}
	local function check(name,initial,dir,frames,expected)
		local s=S.new(initial,0)
		local p=RaycastParams.new()
		p.RespectCanCollide=true
		local minY,maxY=initial.Y,initial.Y
		local peak=0
		for i=1,frames do
			S.step(s,{move=dir},p)
			minY=math.min(minY,s.pos.Y) maxY=math.max(maxY,s.pos.Y)
			if s.unembed then assert(s.linear.Magnitude==0,"correction generated momentum") end
			peak=math.max(peak,s.correction.Magnitude)
		end
		local ok=expected(s,minY,maxY)
		tests[name]={ok=ok,finish=s.pos,minY=minY,maxY=maxY,correction=peak}
	end
	check("railOverlap",v(-13,4,-30),-Vector3.zAxis,110,function(s,lo,hi) return lo>=3.98 and hi>6 end)
	check("railApproach",v(-10,4,-30),-Vector3.xAxis,55,function(s,lo,hi) return s.pos.X> -12.78 and lo>3.98 and hi<4.1 end)
	check("stairs",v(-11.3,4,-32),-Vector3.zAxis,102,function(s,lo,hi) return lo>3.98 and hi>6.5 end)
	check("ramp",v(-22,4,-31),-Vector3.zAxis,80,function(s,lo,hi) return lo>3.98 and hi>5 end)
	return tests
end