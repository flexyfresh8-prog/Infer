local T=require(script.Parent.Tuning)
local S=require(script.Parent.Simulation)
local P={}
local function finite(n) return typeof(n)=="number" and n==n and math.abs(n)<1e12 end
local function vector(v,r) return typeof(v)=="Vector3" and v.Magnitude<=r end
local fields={move=true,attack=true,yaw=true,up=true,step=true,jump=true,sprint=true,fly=true}
local function sanitize(i)
	if typeof(i)~="table" then return end
	for k in i do if not fields[k] then return end end
	if not vector(i.move,1.01) or not finite(i.yaw) or math.abs(i.yaw)>3.15
		or not finite(i.attack) or i.attack%1~=0 or i.attack<0 or i.attack>S.AttackCount
		or not finite(i.up) or math.abs(i.up)>1 then return end
	for _,k in {"step","jump","sprint","fly"} do if typeof(i[k])~="boolean" then return end end
	return {move=Vector3.new(i.move.X,0,i.move.Z),yaw=i.yaw,attack=i.attack,
		fly=i.fly,up=if i.fly then i.up else 0,sprint=i.sprint,jump=i.jump,step=i.step}
end
local function valid(rec,now,seq,stamp)
	return finite(seq) and finite(stamp) and seq%1==0 and seq>rec.seq and seq<=rec.seq+1200
		and stamp>=now-T.Horizon and stamp<=now+.14 and stamp>=rec.stamp
end
local function take(rec,now,seq,stamp)
	local b=math.min(12,rec.budget+math.max(0,now-rec.recv)*45)
	if b<1 then return end
	rec.seq=seq rec.stamp=stamp rec.recv=now rec.budget=b-1
	return true
end
-- One reliable envelope holds one or two consecutive tick samples. Never
-- authorize additional integration time from an envelope or a sequence jump.
function P.enqueue(rec,now,seq,stamp,latest,earlier)
	if not valid(rec,now,seq,stamp) then return end
	local count=earlier~=nil and 2 or 1
	if seq-count<rec.seq or #rec.pending+count>T.PendingLimit then return end
	local a=sanitize(latest)
	local b=if count==2 then sanitize(earlier) else nil
	if not a or (count==2 and not b) or not take(rec,now,seq,stamp) then return end
	if b then table.insert(rec.pending,{seq=seq-1,i=b,time=stamp-1/T.Hz}) end
	table.insert(rec.pending,{seq=seq,i=a,time=stamp})
	return true
end
function P.consume(rec,now)
	local q=rec.pending
	while #q>0 and q[1].time<now-T.Horizon do table.remove(q,1) end
	if #q>0 then
		local command=table.remove(q,1)
		rec.applied=command.seq rec.input=command.i
	else
		if now-rec.recv>T.Expire then rec.input={yaw=rec.s.yaw,fly=rec.s.flight} end
		rec.input.jump=false rec.input.step=false rec.input.attack=0
	end
	return rec.input
end
-- Convenience entry point for the one-sample deterministic harness.
function P.accept(rec,now,seq,stamp,i)
	rec.pending=rec.pending or {}
	if not P.enqueue(rec,now,seq,stamp,i) then return end
	P.consume(rec,now)
	return true
end
local vectors={"lastPoint","lastNormal","lastImpulse","pos","vel","omega","aim","desired","swingFrom","dir","normal","linear","angular","impulse","correction"}
local scalars={"lastEngagement","clock","carry","yaw","turn","engaged","active","stability","step","stepLeft","cool","vitality","exertion","burst","land","groundAge","gripStrength","attackId","lastAttackId","attackStart","attackCooldown",
	"buffer","bufferUntil","counterUntil","dashClock","reactId","reactStart","reactDirX","reactDirZ","reactPower","reactSide","poise","poiseClock","invulnUntil","lastHitClock",
	"flightPhase","flightBank","flightPitch","flightAlt","flightBoost","flightClock","flightLock"}
local flags={"flight","ground","drive","contact","weaponDrawn"}
local size=(#vectors*3+#scalars+18+10)*4+#flags
function P.pack(s)
	local b=buffer.create(size)
	local at=0
	local function put(v) buffer.writef32(b,at,v) at+=4 end
	local function vec(v) put(v.X) put(v.Y) put(v.Z) end
	for _,k in vectors do vec(s[k]) end
	for _,k in scalars do put(s[k]) end
	for n=2,4 do vec(s.arms[n]) vec(s.limbVel[n]) end
	for _,n in s.injury do put(n) end
	for _,n in s.stress do put(n) end
	for _,k in flags do buffer.writeu8(b,at,s[k] and 1 or 0) at+=1 end
	return b
end
function P.unpack(b)
	local s=S.new(Vector3.zero,0)
	local at=0
	local function get() local v=buffer.readf32(b,at) at+=4 return v end
	local function vec() return Vector3.new(get(),get(),get()) end
	for _,k in vectors do s[k]=vec() end
	for _,k in scalars do s[k]=get() end
	for n=2,4 do s.arms[n]=vec() s.limbVel[n]=vec() end
	for i=1,6 do s.injury[i]=get() end
	for i=1,4 do s.stress[i]=get() end
	for _,k in flags do s[k]=buffer.readu8(b,at)==1 at+=1 end
	S.geometry(s)
	s.oldTip,s.oldBase=s.tip,s.base
	return s
end
return P