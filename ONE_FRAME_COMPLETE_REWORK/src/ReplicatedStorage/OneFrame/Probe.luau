-- Studio-only local diagnostics. No remote endpoint.
local C=require(script.Parent.Config)
local M=require(script.Parent.Motion)
local P={}
local function metrics(r)
	local a=r.current
	if not a then return {ready=false} end
	local num,lift,slip,base=0,0,0,0
	local drift=Vector3.zero
	for _,actor in r.actors do num+=1 end
	for _,chain in a.cloth.chains do
		for j,l in chain do
			assert(l.s.x.Magnitude<3 and l.s.v.Magnitude<=12.01)
			lift=math.max(lift,l.s.x.X)
		end
	end
	for k,f in a.feet do
		if f.stance and f.lock then
			local p=a.rig.j[k].Part1
			local foot=p.CFrame*Vector3.new(0,-p.Size.Y/2,0)-f.n*a.rig.clearance[k]
			slip=math.max(slip,(foot-f.lock).Magnitude)
			drift=foot-f.lock
			base+=1
		end
	end
	local s=a.sim
	return {ready=true,plantedDrift=slip,plannedDrift=a.drift,com=a.com,pelvis=a.pelvis,balance=a.balance,peakRate=a.rig.peakRate,
		owner=a.rig.owners,corrected=a.corrected,steps=a.stepCount,stepPhase={a.feet.RF.phase,a.feet.LF.phase},
		reconcile=a.error,frame=a.lastClock,pos=s and s.pos,tip=s and s.tip,burst=s and s.burst,omega=s and s.omega,aim=s and s.aim,
		lastContact=s and s.lastEngagement,contactPoint=s and s.lastPoint,contactImpulse=s and s.lastImpulse,swing=s and {id=s.attackId,last=s.lastAttackId,start=s.attackStart},mode=a.mode,speed=a.speed,ground=a.floor,errorVector=drift,lockError=slip,planted=base,phase=a.state.phase,
		action=a.state.move and a.state.move.name or a.state.last,sequence=a.state.sequence,actors=num,peak=r.fx.peak,
		active=#r.fx.live,capacity=r.fx.total,dropped=r.fx.dropped,rate=1/r.fx.frame,tilt=lift,
		ms=(r.stats.pose or 0)+(r.stats.render or 0),instances=#r.folder:GetDescendants(),lod=a.lod,
		travel=a.rig.root.Position,normal=a.groundN,scale=a.rig.scale,camera=workspace.CurrentCamera.FieldOfView}
end
function P.attach(r)
	local f=Instance.new("BindableFunction")
	f.Name="StudioProbe"
	f.OnInvoke=function(name,v,d)
		local a=r.current
		if name=="control" then r.pilot:override(v) return true end
		if name=="stats" then return metrics(r) end
		if name=="action" then return r.action(v,true,d) end
		if name=="dash" then return r.dash(v) end
		if name=="sprint" then return r.sprint(v) end
		if name=="set" then
			if r.settings[v]==nil or typeof(r.settings[v])~=typeof(d) then return false end
			r.settings[v]=d return true
		end
		if name=="replace" then
			local w,c=table.clone(C.Weapon),table.clone(C.Cape)
			w.Length=v c.Columns=d
			assert(r.replace(a.rig.model,w,c))
			return {columns=#a.cloth.chains,length=a.equip.model.Blade.Size.Z}
		end
		if name=="asset" then return r.replace(a.rig.model,v,d) end
		if name=="stress" then
			local count=0
			for m,b in r.actors do
				local action=v or M.Order[1+(count%#M.Order)]
				if r.play(m,action,{force=true,direction=count%2==0 and 1 or -1}) then count+=1 end
			end
			return count
		end
		if name=="reset" then
			for k,val in C.Settings do r.settings[k]=val end
			return r.replace(a.rig.model,C.Weapon,C.Cape)
		end
		error("Unknown probe command")
	end
	f.Parent=r.folder
end
return P