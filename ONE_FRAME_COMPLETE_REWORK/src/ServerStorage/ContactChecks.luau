-- Contact and protocol regression checks. Each group is isolated and reports
-- its own failure instead of stopping the remaining checks.
local V = Vector3.new

return function(S, P, C)
	local results = {}
	local function group(name, run)
		local ok, err = pcall(run)
		table.insert(results, { name = name, ok = ok, error = if ok then nil else tostring(err) })
	end
	local function intent(fields)
		local i = { move=V(0,0,0), yaw=0, attack=0, up=0,
			step=false, jump=false, sprint=false, fly=false }
		for k, v in fields or {} do i[k] = v end
		return i
	end
	local function rec(now)
		return { seq=0, stamp=now-.1, recv=now, budget=12, input=intent() }
	end
	local function accept(Pmod, r, now, seq, stamp, i)
		return Pmod.accept(r, now, seq, stamp, i)
	end

	group("sweep high speed crossing", function()
		local hit = C.sweep(V(-1,0,0),V(1,0,0),V(-1,0,0),V(1,0,0),
			V(0,-1,-3),V(0,1,-3),V(0,-1,3),V(0,1,3),.05)
		assert(hit ~= nil, "crossing sweep missed blades")
		assert(hit.time >= 0 and hit.time <= 1, "hit time outside frame")
		assert(typeof(hit.point) == "Vector3" and typeof(hit.normal) == "Vector3", "missing contact geometry")
		assert(math.abs(hit.normal.Magnitude-1) < 1e-4, "contact normal is not unit length")
	end)

	group("sweep start overlap", function()
		local hit = C.sweep(V(-1,0,0),V(1,0,0),V(-1,0,0),V(1,0,0),
			V(0,-1,0),V(0,1,0),V(0,-1,0),V(0,1,0),.1)
		assert(hit ~= nil and hit.time >= 0 and hit.time <= 1, "initial overlap not reported")
	end)

	group("sweep separated gap", function()
		local hit = C.sweep(V(-1,0,0),V(1,0,0),V(-1,0,0),V(1,0,0),
			V(0,2,-3),V(0,2,3),V(0,2,-3),V(0,2,3),.1)
		assert(hit == nil, "separated blades reported contact")
	end)

	group("sweep parallel and degenerate inputs", function()
		local parallel = C.sweep(V(0,0,0),V(2,0,0),V(0,0,0),V(2,0,0),
			V(0,.2,0),V(2,.2,0),V(0,.2,0),V(2,.2,0),.1)
		assert(parallel == nil, "parallel separated blades reported contact")
		local point = C.sweep(V(0,0,0),V(0,0,0),V(0,0,0),V(0,0,0),
			V(0,1,-2),V(0,1,-2),V(0,-1,2),V(0,-1,2),.05)
		assert(point == nil or (point.time >= 0 and point.time <= 1), "degenerate result has invalid time")
	end)

	group("sweep repeated input stability", function()
		local args = { V(-1,0,0),V(1,0,0),V(-1,0,0),V(1,0,0),
			V(0,-1,-3),V(0,1,-3),V(0,-1,3),V(0,1,3),.05 }
		local a = C.sweep(table.unpack(args))
		local b = C.sweep(table.unpack(args))
		assert((a == nil) == (b == nil), "repeated result presence differed")
		if a then
			assert(math.abs(a.time-b.time) < 1e-6, "repeated hit time differed")
			assert((a.point-b.point).Magnitude < 1e-5, "repeated contact point differed")
			assert((a.normal-b.normal).Magnitude < 1e-5, "repeated normal differed")
		end
	end)

	group("protocol rejects stale, future, NaN and malformed packets", function()
		local now, valid = 10, intent()
		local cases = {
			{ seq=1, stamp=now-1, input=valid },
			{ seq=1, stamp=now+.2, input=valid },
			{ seq=0/0, stamp=now, input=valid },
			{ seq=1, stamp=now, input={ move=V(0,0,0), aim=V(0,0,0), yaw=0,
				attack=0, up=0, step=false, jump=false, sprint=false,
				fly=false, aim=V(1,0,0), active=4, pos=V(1e6,1e6,1e6), vitality=0, impulse=V(1e6,0,0) } },
		}
		for _, c in cases do
			local r = rec(now)
			assert(accept(P,r,now,c.seq,c.stamp,c.input) == nil, "malicious packet accepted")
		end
	end)

	group("protocol rejects replay and duplicate sequence", function()
		local now, r, i = 10, rec(10), intent()
		assert(accept(P,r,now,1,now,i) == true, "valid packet rejected")
		assert(accept(P,r,now,1,now,i) == nil, "duplicate sequence accepted")
		assert(accept(P,r,now,1,now-.01,i) == nil, "replayed sequence accepted")
	end)

	group("protocol token budget rate limit", function()
		local now, r, i = 10, rec(10), intent()
		local accepted = 0
		for seq=1,20 do if accept(P,r,now,seq,now,i) then accepted += 1 end end
		assert(accepted == 12, "initial token budget did not limit burst")
		assert(accept(P,r,now+.1,21,now+.1,i) == true, "reasonable refill did not permit input")
	end)

	group("preset swing preserves bounded blade momentum", function()
		local s=S.new(V(0,3,0),0)
		S.step(s,intent({attack=S.AttackIds.Draw}),nil)
		for _=1,8 do S.step(s,intent(),nil) end
		local before=s.omega
		assert(before.Magnitude>0 and s.lastAttackId==S.AttackIds.Draw, "preset did not accelerate the blade")
		for _=1,8 do S.step(s,intent(),nil) end
		assert(s.omega.Magnitude>0 and s.omega.Magnitude<=S.MaxOmega+1e-5, "blade momentum was lost or unbounded")
	end)

	group("protocol pack and unpack roundtrip", function()
		local s = S.new(V(2,4,-3),.4)
		for _=1,20 do S.step(s,intent({attack=1}),nil) end
		local copy = P.unpack(P.pack(s))
		assert((copy.pos-s.pos).Magnitude < .01, "position roundtrip changed")
		assert((copy.vel-s.vel).Magnitude < .01, "velocity roundtrip changed")
		assert((copy.omega-s.omega).Magnitude < .01, "omega roundtrip changed")
		assert((copy.aim-s.aim).Magnitude < .01 and (copy.swingFrom-s.swingFrom).Magnitude < .01, "aim path roundtrip changed")
		assert(copy.attackId==s.attackId and copy.lastAttackId==s.lastAttackId and copy.attackStart==s.attackStart, "preset state changed")
		assert(copy.active==1 and copy.flight==s.flight and copy.weaponDrawn==s.weaponDrawn, "owner or equipment state changed")
	end)

	group("persistent contact remains inert at rest",function()
		local a,b=S.new(V(0,3,0),0),S.new(V(0,3,0),0)
		local previous
		for j=1,180 do
			local hit=C.check(a,b,previous)
			assert(hit and hit.age==j and hit.new==(j==1) and hit.impulse.Magnitude==0)
			previous=hit
		end
	end)
	group("opposed contact transfers bounded momentum",function()
		local a,b=S.new(V(0,3,0),0),S.new(V(0,3,0),0)
		a.oldBase-=Vector3.zAxis a.oldTip-=Vector3.zAxis
		local c=C.check(a,b,nil)
		assert(c and c.impulse.Magnitude>.01)
		C.respond(a,c.point,c.impulse) C.respond(b,c.point,-c.impulse)
		assert((a.vel+b.vel).Magnitude<.001 and a.omega.Magnitude<=14)
	end)
	group("consume exact input order once per tick",function()
		local r=rec(4) r.pending={} r.applied=0
		local first=intent({jump=true,up=1})
		assert(P.enqueue(r,4,2,4,intent({sprint=true}),first))
		assert(r.applied==0)
		local a=P.consume(r,4)
		assert(a.jump and a.up==0 and r.applied==1)
		local b=P.consume(r,4.02)
		assert(not b.jump and b.sprint and r.applied==2)
		assert(not P.enqueue(r,4.03,3,4.03,intent(),first))
		assert(P.consume(r,4.04).sprint and r.applied==2)
	end)
	group("crossing blades cannot rebound twice on separation",function()
		local a,b=S.new(V(0,3,0),0),S.new(V(0,3,0),0)
		a.base=V(-1,0,.15) a.tip=V(1,0,.15)
		a.oldBase=V(-1,0,-.32) a.oldTip=V(1,0,-.32)
		b.base=V(0,-1,0) b.tip=V(0,1,0) b.oldBase=b.base b.oldTip=b.tip
		local first=C.check(a,b,nil)
		assert(first and first.new and first.impulse.Magnitude>.01)
		a.oldBase=a.base a.oldTip=a.tip
		a.base+=V(0,0,.31) a.tip+=V(0,0,.31)
		local after=C.check(a,b,first)
		assert(not after or after.impulse.Magnitude==0)
	end)
	return results
end