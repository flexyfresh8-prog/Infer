-- ONE FRAME | Burst pool. A fixed set of anchored, invisible emitter parts. A burst borrows one,
-- emits a one-shot particle volley, and returns it when the longest particle has died.
-- One scheduler (Pool:update) drives all returns: no task.delay per effect, no leaks.
local Pal=require(script.Parent.Palette)
local Pool={}
Pool.__index=Pool
local CF=CFrame.new
local NS,NK=Pal.NS,Pal.NK

local function emitter(part,name,spec)
	local e=Instance.new("ParticleEmitter")
	e.Name=name e.Rate=0 e.Enabled=false
	e.Texture=spec.tex e.Color=spec.color e.LightEmission=spec.emission e.LightInfluence=spec.influence or 0
	e.Lifetime=NumberRange.new(spec.life[1],spec.life[2])
	e.Speed=NumberRange.new(spec.speed[1],spec.speed[2])
	e.SpreadAngle=Vector2.new(spec.spread,spec.spread)
	e.Size=spec.size e.Transparency=spec.transparency
	e.Drag=spec.drag or 0 e.Acceleration=spec.accel or Vector3.zero
	e.Rotation=NumberRange.new(0,360) e.RotSpeed=NumberRange.new(-spec.rot,spec.rot)
	e.LockedToPart=false e.ZOffset=spec.z or 0
	e.EmissionDirection=Enum.NormalId.Top
	e.Parent=part
	return e
end
-- Style table. Dark-first palette: high-contrast glints against dense obsidian ink.
local styles={
	spark={tex=Pal.Texture.Sparkle,color=Pal.ramp(Pal.Pale,Pal.CrimsonBright,Pal.Crimson,Pal.Black),emission=.92,
		life={.16,.40},speed={11,30},spread=68,size=NS({NK(0,.30),NK(1,0)}),transparency=NS({NK(0,0),NK(.65,.22),NK(1,1)}),drag=3.2,accel=Vector3.new(0,-18,0),rot=0},
	wisp={tex=Pal.Texture.Sparkle,color=Pal.ramp(Pal.VioletBright,Pal.Violet,Pal.Void,Pal.Black),emission=.42,
		life={.50,1.05},speed={2,8},spread=180,size=NS({NK(0,.10),NK(.35,.62),NK(1,0)}),transparency=Pal.darkFade(.18,.52),drag=2.6,accel=Vector3.new(0,2.4,0),rot=160},
	smoke={tex=Pal.Texture.Smoke,color=Pal.ramp(Pal.Ash,Pal.Ink,Pal.Black),emission=0,influence=.6,
		life={.65,1.25},speed={1,6.5},spread=180,size=NS({NK(0,.85),NK(1,3.1)}),transparency=Pal.darkFade(.38,.58),drag=3.2,accel=Vector3.new(0,1.2,0),rot=70,z=-1},
	mote={tex=Pal.Texture.Sparkle,color=Pal.ramp(Pal.Pale,Pal.VioletBright,Pal.Void),emission=.78,
		life={.75,1.35},speed={1,4.2},spread=180,size=NS({NK(0,.16),NK(.5,.28),NK(1,0)}),transparency=NS({NK(0,.05),NK(1,1)}),drag=1.6,accel=Vector3.new(0,3.6,0),rot=40},
	shard={tex=Pal.Texture.Sparkle,color=Pal.ramp(Pal.Gold,Pal.CrimsonBright,Pal.Crimson,Pal.Black),emission=.35,
		life={.24,.56},speed={15,36},spread=42,size=NS({NK(0,.38),NK(1,.04)}),transparency=NS({NK(0,0),NK(1,1)}),drag=2.2,accel=Vector3.new(0,-42,0),rot=420},
}
local kinds={"spark","wisp","smoke","mote","shard"}
local LIFE=1.4 -- longest particle (+ margin)

function Pool.new(folder,count)
	local self=setmetatable({folder=folder,free={},live={},peak=0,denied=0},Pool)
	for i=1,count or 14 do
		local p=Instance.new("Part")
		p.Name="Burst" p.Anchored=true p.CanCollide=false p.CanQuery=false p.CanTouch=false p.CastShadow=false
		p.Transparency=1 p.Size=Vector3.new(.4,.4,.4) p.Parent=folder
		local o={part=p,emit={}}
		for _,k in kinds do o.emit[k]=emitter(p,k,styles[k]) end
		local light=Instance.new("PointLight") light.Range=8 light.Enabled=false light.Parent=p
		o.light=light
		table.insert(self.free,o)
	end
	return self
end
-- counts = {spark=n, wisp=n, smoke=n, mote=n, shard=n}; color tints the flash only (particles keep palette)
function Pool:burst(pos,normal,counts,flash,color,owner)
	local o=table.remove(self.free)
	if not o then
		if (flash or 0)>=.8 then
			local pick,pickAge=nil,-1
			for i,l in self.live do if (l.flash or 0)<.8 and l.age>pickAge then pick=i pickAge=l.age end end
			if pick then self:release(pick) o=table.remove(self.free) end
		end
		if not o then self.denied+=1 return false end
	end
	o.age=0 o.owner=owner o.flash=flash or 0
	local n=normal or Vector3.yAxis
	-- Particles emit along the part's Top face: orient it to the surface normal.
	o.part.CFrame=CF(pos)*CFrame.fromRotationBetweenVectors(Vector3.yAxis,n)
	for k,e in o.emit do
		local c=counts[k]
		if c and c>0 then e:Emit(c) end
	end
	if flash and flash>0 then
		o.light.Color=color or Pal.CrimsonBright o.light.Brightness=1.8*flash o.light.Enabled=true
	end
	table.insert(self.live,o)
	self.peak=math.max(self.peak,#self.live)
	return true
end
function Pool:release(i)
	local o=self.live[i]
	o.light.Enabled=false o.owner=nil
	for _,e in o.emit do e:Clear() end
	table.insert(self.free,o)
	local n=#self.live
	self.live[i]=self.live[n] self.live[n]=nil
end
function Pool:update(dt)
	for i=#self.live,1,-1 do
		local o=self.live[i]
		o.age+=dt
		if o.light.Enabled then
			o.light.Brightness=o.light.Brightness*math.exp(-dt*16)
			if o.age>.16 then o.light.Enabled=false end
		end
		if o.age>=LIFE then self:release(i) end
	end
end
-- Drop every live burst owned by `owner` (death/respawn/interrupt cleanup).
function Pool:clearOwner(owner)
	for i=#self.live,1,-1 do if self.live[i].owner==owner then self:release(i) end end
end
function Pool:destroy()
	for _,o in self.live do o.part:Destroy() end
	for _,o in self.free do o.part:Destroy() end
	table.clear(self.live) table.clear(self.free)
end
return Pool
