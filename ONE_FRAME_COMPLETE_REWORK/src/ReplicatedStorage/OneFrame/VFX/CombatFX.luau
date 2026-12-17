-- ONE FRAME | Combat/locomotion effect library. Every function is stateless apart from the shared
-- Pool/FX, takes world-space inputs, and returns immediately. All colours come from Palette.
local Pal=require(script.Parent.Palette)
local Profiles=require(script.Parent.SlashProfiles)
local CombatFX={}
CombatFX.__index=CombatFX
local V=Vector3.new
local rand=Random.new(1337)
local function rnd(a,b) return rand:NextNumber(a or 0,b or 1) end
local function scaled(counts,q)
	local o={}
	for k,v in counts do o[k]=math.floor(v*q+.5) end
	return o
end

function CombatFX.new(pool,fx,settings)
	return setmetatable({pool=pool,fx=fx,s=settings,q=1},CombatFX)
end
function CombatFX:setQuality(q) self.q=q end

-- Radial dark-energy burst with an optional ring on the surface.
function CombatFX:impact(pos,normal,spec,owner)
	local q=self.q
	self.pool:burst(pos,normal,scaled({spark=spec.shards or 8,shard=(spec.shards or 8)*.5,wisp=(spec.dark or 4),smoke=(spec.dark or 4)*.7,mote=(spec.dark or 4)*.5},q),spec.flash or 1,spec.color,owner)
	if spec.ring and q>.3 then self.fx:ring(pos,normal,spec.ring,spec.color or Pal.Crimson,.32)
	if spec.ring>2 and q>.45 then self.fx:ring(pos,normal,spec.ring*.72,Pal.Black,.44) end end
end

-- Weapon-on-flesh. `power` ~0.6..1.5 from server.
function CombatFX:hit(pos,normal,power,heavy,owner)
	local k=math.clamp(power or 1,.5,1.6)*(heavy and 1.35 or 1)
	self:impact(pos,normal,{flash=.9*k,ring=1.2+1.6*k,shards=math.floor(8*k),dark=math.floor(5*k),color=Pal.CrimsonBright},owner)
	-- a hard, short line along the strike direction reads as the "impact frame"
	self.fx:line(pos-normal*.4,pos+normal*(1.6+k*1.6),Pal.Pale,.22+.1*k,.09,Vector3.zero)
end
function CombatFX:block(pos,normal,owner)
	self:impact(pos,normal,{flash=.7,ring=1.6,shards=10,dark=2,color=Pal.Gold},owner)
end
function CombatFX:parry(pos,normal,owner)
	-- perfect parry: white flash, gold ring, crisp radial lines. Distinct from block.
	self:impact(pos,normal,{flash=1.6,ring=3.4,shards=20,dark=3,color=Pal.Pale},owner)
	for i=1,6 do
		local d=(normal+V(rnd(-1,1),rnd(-.2,1),rnd(-1,1))).Unit
		self.fx:line(pos+d*.3,pos+d*(2.2+rnd()*1.6),i%2==0 and Pal.Gold or Pal.Pale,.09,.14,Vector3.zero)
	end
end
function CombatFX:guardBreak(pos,normal,owner)
	self:impact(pos,normal,{flash=1.4,ring=4.2,shards=24,dark=14,color=Pal.Crimson},owner)
	self.fx:ring(pos,Vector3.yAxis,3.2,Pal.Violet,.4)
end
function CombatFX:death(pos,owner)
	-- dissolving residue: upward violet motes, black smoke, one slow ring on the floor
	self.pool:burst(pos,Vector3.yAxis,scaled({wisp=26,mote=30,smoke=22,spark=10},self.q),.6,Pal.Violet,owner)
	self.fx:ring(pos-V(0,2.6,0),Vector3.yAxis,6,Pal.Void,.9)
end
function CombatFX:respawn(pos,owner)
	self.pool:burst(pos,Vector3.yAxis,scaled({mote=28,wisp=14,spark=8},self.q),.8,Pal.VioletBright,owner)
	self.fx:ring(pos-V(0,2.6,0),Vector3.yAxis,4.5,Pal.Pale,.6)
end
-- Ground impact for slams: expanding ring, radial crack lines, dust, debris. Heavy is bigger, darker.
function CombatFX:ground(pos,normal,heavy,owner)
	local g=if heavy then Profiles.Ground.Heavy else Profiles.Ground.Light
	local q=self.q
	self.pool:burst(pos,normal,scaled({smoke=g.dust,shard=g.debris,wisp=g.dark,spark=g.debris},q),if heavy then 1.2 else .7,Pal.Crimson,owner)
	self.fx:ring(pos+normal*.08,normal,g.radius,if heavy then Pal.CrimsonBright else Pal.Violet,if heavy then .45 else .3)
	if self.q>.4 then self.fx:scar(pos,normal,g.radius*(heavy and .8 or .55),Pal.Black) end
	if q>.35 then
		local tangent=normal:Cross(Vector3.xAxis)
		if tangent.Magnitude<.1 then tangent=normal:Cross(Vector3.zAxis) end
		tangent=tangent.Unit
		local n=math.max(3,math.floor(g.cracks*q))
		for i=1,n do
			local ang=(i/n)*6.2832+rnd(-.2,.2)
			local d=(CFrame.fromAxisAngle(normal,ang)*tangent)
			self.fx:line(pos+d*.5+normal*.06,pos+d*g.radius*rnd(.7,1.1)+normal*.06,Pal.Black,.18+rnd()*.12,if heavy then 1.05 else .65,Vector3.zero)
			if heavy and i%2==0 then self.fx:line(pos+d*.4+normal*.08,pos+d*g.radius*.62+normal*.08,Pal.Crimson,.06,.55,Vector3.zero) end
		end
	end
end
-- Destructible prop broke (server-confirmed). power ~ size of the prop.
function CombatFX:shatter(pos,normal,power,owner)
	local k=math.clamp(power or 1,.5,2)
	self.pool:burst(pos,normal,scaled({shard=math.floor(14*k),smoke=math.floor(9*k),spark=math.floor(6*k),mote=3},self.q),.5,Pal.Gold,owner)
	self.fx:ring(pos-Vector3.new(0,.6,0),Vector3.yAxis,2.4*k,Pal.Void,.3)
end
-- Locomotion
function CombatFX:dash(pos,dir,owner)
	-- dark streak behind and a floor scuff at the launch point
	self.pool:burst(pos-dir*.8,-dir+Vector3.yAxis*.3,scaled({spark=6,smoke=8,wisp=6},self.q),.3,Pal.Violet,owner)
	for i=1,3 do
		local o=V(rnd(-1,1),rnd(-.8,1.6),rnd(-1,1))
		self.fx:line(pos+o,pos+o-dir*rnd(3,5),i==1 and Pal.Pale or Pal.VioletBright,.06,.16,Vector3.zero)
	end
end
function CombatFX:dodge(pos,dir,owner)
	self.pool:burst(pos,Vector3.yAxis,scaled({wisp=10,smoke=8,mote=8},self.q),.2,Pal.Blue,owner)
	self.fx:ring(pos-V(0,2.4,0),Vector3.yAxis,2.4,Pal.BlueBright,.25)
end
function CombatFX:jump(pos,owner)
	self.pool:burst(pos-V(0,2.5,0),Vector3.yAxis,scaled({smoke=6,mote=6,wisp=3},self.q),0,nil,owner)
	self.fx:ring(pos-V(0,2.45,0),Vector3.yAxis,1.8,Pal.Violet,.22)
end
function CombatFX:land(pos,normal,power,owner)
	local heavy=(power or 0)>.95
	self.pool:burst(pos,normal,scaled({smoke=if heavy then 14 else 6,mote=4,spark=if heavy then 8 else 2},self.q),if heavy then .6 else 0,Pal.Violet,owner)
	self.fx:ring(pos+normal*.08,normal,if heavy then 4.4 else 2,Pal.Violet,if heavy then .4 else .22)
end
-- Charge: energy converges on the blade tip. Called repeatedly while charging (rate-limited by Director).
function CombatFX:charge(tip,level,owner)
	for i=1,if self.q>.6 then 2 else 1 do
		local v=rand:NextUnitVector()
		self.fx:line(tip+v*(2.4-level*.8),tip+v*.15,i==1 and Pal.VioletBright or Pal.CrimsonBright,.05,.14,Vector3.yAxis*.3)
	end
	if level>.6 then self.pool:burst(tip,Vector3.yAxis,scaled({mote=1,spark=1},self.q),.2*level,Pal.CrimsonBright,owner) end
end
-- Slash-end: residual energy bursting from the blade tip / drifting wisps
function CombatFX:residue(tip,profile,owner)
	local p=Profiles.Profiles[profile]
	if not p then return end
	self.pool:burst(tip,Vector3.yAxis,scaled({wisp=math.floor(p.wisps*.6),mote=math.floor(p.wisps*.5),smoke=math.floor(p.smokeRate*.12)},self.q),0,nil,owner)
end
return CombatFX
