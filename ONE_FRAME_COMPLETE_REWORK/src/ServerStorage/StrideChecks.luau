-- Offline real pose graph. Report sagittal angles in degrees with positive toward travel.
return function(root)
	local R,L,S,M,C=require(root.Rig),require(root.Locomotion),require(root.Simulation),require(root.Motion),require(root.Config)
	local results={}
	for _,hz in {30,60,120} do
		local model=game.ServerStorage.OF_LabRig:Clone()
		local rig=R.new(model)
		local s=S.new(Vector3.new(10,3,10),0)
		local a={rig=rig,sim=s,state=M.new(),settings=table.clone(C.Settings),weapon=C.Weapon}
		L.init(a)
		local info={fps=hz,front=0,back=0,split=0,drift=0,peak=0,avg=0,samples=0,walk=0,height=0,under=0}
		local dt,tick=1/hz,0
		local function pitch(k)
			local cf=rig.goals[k]
			return math.deg(math.atan2(cf.UpVector.Z,cf.UpVector.Y))
		end
		for f=1,hz*4 do
			local t=f*dt
			while tick<math.floor(t*60+.0001) do
				tick+=1
				S.step(s,{move=tick<193 and -Vector3.zAxis or Vector3.zero,sprint=tick>=60},nil)
			end
			a.frame=S.root(s)+s.vel*(t-tick/60)
			L.update(a,dt,t)
			local right,left=pitch("RF"),pitch("LF")
			info.drift=math.max(info.drift,a.drift)
			if t>.3 and t<.95 then info.walk=math.max(info.walk,math.abs(right-left)) end
			if t>1.5 and t<3.16 then
				info.front=math.max(info.front,right,left)
				info.back=math.min(info.back,right,left)
				info.split=math.max(info.split,math.abs(right-left))
				info.avg+=math.abs(right-left) info.samples+=1
				info.peak=math.max(info.peak,rig.peakRate)
				for _,k in {"RF","LF"} do
					local cf=rig.goals[k]
					local clearance=cf.Y-cf.UpVector.Y-.5*(math.abs(cf.RightVector.Y)+math.abs(cf.LookVector.Y))
					info.under=math.min(info.under,clearance) info.height=math.max(info.height,clearance)
				end
			end
		end
		info.avg/=info.samples
		info.braked=a.mode=="Idle" and a.planted==2
		info.finish=s.pos.Z
		rig:destroy() model:Destroy()
		table.insert(results,info)
	end
	return results
end