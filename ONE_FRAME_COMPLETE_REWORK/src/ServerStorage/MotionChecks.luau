-- Offline fixed-dt replay against the same pose modules and world plane used by the lab.
return function(root)
	local Rig,L,S,M,C=require(root.Rig),require(root.Locomotion),require(root.Simulation),require(root.Motion),require(root.Config)
	local stats={}
	for _,hz in {30,60,120} do
		local dt=1/hz
		local storage=Instance.new("Folder")
		local model=game.ServerStorage.OF_LabRig:Clone()
		model.Parent=storage
		local rig=Rig.new(model)
		local s=S.new(Vector3.new(12,3,12),0)
		local a={rig=rig,sim=s,state=M.new(),settings=table.clone(C.Settings),weapon=C.Weapon}
		L.init(a)
		local slip,support,rate,ms,dist,maxGap=0,0,0,0,0,0
		local function advance(i)
			local intent={move=Vector3.zero,yaw=0}
			if i>=60 and i<135 then intent.move=-Vector3.zAxis end
			if i>=135 and i<210 then intent.move=-Vector3.zAxis intent.sprint=true end
			if i>=240 and i<291 then intent.yaw=1.38 end
			if i==300 then intent.step=true intent.move=Vector3.xAxis end
			if i==360 then intent.jump=true end
			if i==420 or i==540 then intent.attack=S.AttackIds.Cross end
			local prior=s.attackStart
			S.step(s,intent,nil)
			if s.attackStart~=prior and s.attackId>0 then M.start(a.state,S.AttackOrder[s.attackId],i/60,{force=true}) end
		end
		local tick=0
		local start=os.clock()
		for f=1,hz*10 do
			local t=f*dt
			while tick<math.floor(t*60+.001) do tick+=1 advance(tick) end
			a.frame=S.root(s)+s.vel*(t-tick/60)
			L.update(a,dt,t)
			slip=math.max(slip,a.drift)
			rate=math.max(rate,a.rig.peakRate)
			if a.planted>0 then support+=1 end
			local gap=(a.rig.goals.R*Vector3.new(0,-.335*a.rig.j.R.Part1.Size.Y,0)-s.grip-(a.frame.Position-s.pos)).Magnitude
			maxGap=math.max(maxGap,gap)
			assert(a.com.Magnitude<200 and a.pelvis.Magnitude<200)
		end
		ms=(os.clock()-start)*1000/(hz*10)
		table.insert(stats,{hz=hz,meanMs=ms,slip=slip,angular=rate,lockFrames=support,stepCount=a.stepCount,corrections=a.corrected,maxGripGap=maxGap,finish=s.pos})
		rig:destroy() storage:Destroy()
	end
	return stats
end