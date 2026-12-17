-- ONE FRAME | Dark-magic slash rig. One persistent rig per actor (built lazily on the actor's
-- weapon mount). Nothing is spawned per swing: layers are toggled by authored route events,
-- so the cost of a slash is attribute writes, not instance creation.
-- Every ribbon is a Trail between two attachments that are pinned to the REAL blade each frame
-- (equip.b / equip.t), therefore the arc is the actual weapon trajectory.
local Pal=require(script.Parent.Palette)
local Profiles=require(script.Parent.SlashProfiles)
local Slash={}
Slash.__index=Slash
local NS,NK=Pal.NS,Pal.NK
local V=Vector3.new
local function col(c) return Color3.fromRGB(c[1],c[2],c[3]) end
local LAYERS={"core","aura","smoke","echo"}

local function trail(mount,name,faceCamera)
	local a0=Instance.new("Attachment") a0.Name="OF_"..name.."0" a0.Parent=mount
	local a1=Instance.new("Attachment") a1.Name="OF_"..name.."1" a1.Parent=mount
	local t=Instance.new("Trail")
	t.Name="OF_"..name t.Attachment0=a0 t.Attachment1=a1 t.Enabled=false
	t.FaceCamera=faceCamera t.MinLength=.02 t.MaxLength=40 t.LightInfluence=0
	t.Parent=mount
	return {trail=t,a0=a0,a1=a1}
end
local function emitter(att,name,tex)
	local e=Instance.new("ParticleEmitter")
	e.Name="OF_"..name e.Texture=tex e.Rate=0 e.Enabled=false e.LockedToPart=false
	e.Parent=att
	return e
end

function Slash.new(equip)
	if not equip.mount then return nil end
	local self=setmetatable({equip=equip,active=false,profile=nil,layers={},t=0,fade=0},Slash)
	local mount=equip.mount
	self.layers.core=trail(mount,"SlashCore",true)
	self.layers.aura=trail(mount,"SlashAura",true)
	self.layers.smoke=trail(mount,"SlashSmoke",false)
	self.layers.echo=trail(mount,"SlashEcho",true)
	local tip=Instance.new("Attachment") tip.Name="OF_SlashTip" tip.Parent=mount
	self.tipAtt=tip
	self.spark=emitter(tip,"SlashSparks",Pal.Texture.Sparkle)
	self.wisp=emitter(tip,"SlashWisps",Pal.Texture.Sparkle)
	self.smoke=emitter(tip,"SlashSmoke",Pal.Texture.Smoke)
	local s=self.spark
	s.Color=Pal.ramp(Pal.Pale,Pal.CrimsonBright,Pal.Crimson,Pal.Black) s.LightEmission=.95 s.Lifetime=NumberRange.new(.14,.34)
	s.Speed=NumberRange.new(5,15) s.SpreadAngle=Vector2.new(32,32) s.Size=NS({NK(0,.22),NK(1,0)})
	s.Transparency=NS({NK(0,0),NK(.65,.28),NK(1,1)}) s.Drag=4.2 s.Acceleration=V(0,-16,0) s.VelocityInheritance=.35
	local w=self.wisp
	w.Color=Pal.ramp(Pal.VioletBright,Pal.Violet,Pal.Void,Pal.Black) w.LightEmission=.42 w.Lifetime=NumberRange.new(.45,.95)
	w.Speed=NumberRange.new(.4,2.8) w.SpreadAngle=Vector2.new(180,180) w.Size=NS({NK(0,.08),NK(.35,.48),NK(1,0)})
	w.Transparency=Pal.darkFade(.18,.52) w.Drag=2.4 w.Acceleration=V(0,1.8,0) w.RotSpeed=NumberRange.new(-140,140) w.Rotation=NumberRange.new(0,360)
	local m=self.smoke
	m.Color=Pal.ramp(Pal.Ash,Pal.Ink,Pal.Black) m.LightEmission=0 m.LightInfluence=.65 m.Lifetime=NumberRange.new(.55,1.15)
	m.Speed=NumberRange.new(.3,2.2) m.SpreadAngle=Vector2.new(180,180) m.Size=NS({NK(0,.65),NK(1,2.4)})
	m.Transparency=Pal.darkFade(.42,.58) m.Drag=3.2 m.Acceleration=V(0,.9,0) m.ZOffset=-1 m.RotSpeed=NumberRange.new(-60,60) m.Rotation=NumberRange.new(0,360)
	return self
end

local function layerStyle(t,spec,quality)
	t.Lifetime=spec.life*(.72+.28*quality)
	t.Color=ColorSequence.new(col(spec.c0),col(spec.c1))
	if spec.tex=="smoke" then
		t.Transparency=Pal.darkFade(spec.t0,.62)
		t.WidthScale=NS({NK(0,spec.width*.85),NK(.28,spec.width),NK(.72,spec.width*.7),NK(1,0)})
		t.LightEmission=0
		t.LightInfluence=.65
		t.Texture=Pal.Texture.Smoke
		t.TextureMode=Enum.TextureMode.Stretch
		t.TextureLength=1
	else
		t.Transparency=NS({NK(0,spec.t0),NK(.32,math.min(1,spec.t0+.22)),NK(1,1)})
		t.WidthScale=NS({NK(0,spec.width),NK(.38,spec.width*.76),NK(1,0)})
		t.LightEmission=spec.emit
		t.LightInfluence=0
		t.Texture=""
	end
end

-- Begin a slash profile. quality 0..1 reduces layers and emission (distance/perf scaling).
function Slash:begin(name,quality,intensity)
	local p=Profiles.Profiles[name]
	if not p then return end
	self.profile=p self.name=name self.active=true self.fade=0
	self.quality=quality or 1
	self.intensity=intensity or 1
	for _,l in LAYERS do
		local lay=self.layers[l]
		local spec=p[l]
		-- quality gating: lowest tier keeps only the core, then core+aura, then everything
		local on=(l=="core") or (l=="aura" and self.quality>=.35) or (l=="echo" and self.quality>=.55) or (l=="smoke" and self.quality>=.7)
		lay.on=on
		if on then
			layerStyle(lay.trail,spec,self.quality)
			lay.trail:Clear()
			lay.trail.Enabled=true
		else lay.trail.Enabled=false end
	end
	local q=self.quality
	self.spark.Rate=p.sparks*q*(self.intensity) self.spark.Enabled=q>=.35
	self.wisp.Rate=p.wisps*4*q self.wisp.Enabled=q>=.5
	self.smoke.Rate=p.smokeRate*q self.smoke.Enabled=q>=.7
end

-- Per-frame: pin the ribbons to the real blade. b/t are world-space base and tip.
function Slash:update(dt,b,t)
	if not self.active or not b or not t then return end
	local p=self.profile
	for _,l in LAYERS do
		local lay=self.layers[l]
		if lay.on then
			local spec=p[l]
			lay.a0.WorldPosition=b:Lerp(t,spec.from)
			lay.a1.WorldPosition=b:Lerp(t,spec.to)
		end
	end
	self.tipAtt.WorldPosition=t
end

-- Stop emitting. Ribbons already drawn keep fading on their own lifetime (natural dissipation).
function Slash:finish()
	if not self.active then return end
	self.active=false
	for _,l in LAYERS do self.layers[l].trail.Enabled=false end
	self.spark.Enabled=false self.wisp.Enabled=false self.smoke.Enabled=false
end
-- Hard stop for interrupt/death: also wipes drawn ribbons so nothing lingers after cancel.
function Slash:cancel()
	self.active=false
	for _,l in LAYERS do local t=self.layers[l].trail t.Enabled=false t:Clear() end
	self.spark.Enabled=false self.wisp.Enabled=false self.smoke.Enabled=false
	self.spark:Clear() self.wisp:Clear() self.smoke:Clear()
end
function Slash:destroy()
	for _,l in self.layers do
		l.trail:Destroy() l.a0:Destroy() l.a1:Destroy()
	end
	self.tipAtt:Destroy()
end
return Slash
