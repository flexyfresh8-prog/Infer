-- Synthetic multi-actor checks for the server simulation and contact broad phase.
-- Timings exclude networking, replication, rendering, and Roblox scheduler work.

return function(root)
	local S = require(root.Simulation)
	local P = require(root.Protocol)
	local C = require(root.Contact)
	local results = {}
	local function run(name, callback)
		local started = os.clock()
		local ok, value = pcall(callback)
		local row = { name=name, ok=ok, seconds=os.clock()-started }
		if not ok then row.error=tostring(value) elseif type(value)=="table" then
			for k,v in value do row[k]=v end
		end
		table.insert(results,row)
	end
	local V = Vector3.new
	local function input(attack,move,yaw)
		return {move=move or V(0,0,0),attack=attack or 0,yaw=yaw or 0,up=0,step=false,jump=false,sprint=false,fly=false}
	end
	local function actor(id, pos)
		return { player={UserId=id}, s=S.new(pos,0), recv=os.clock(), seq=0,
			stamp=os.clock(), budget=12, input=input() }
	end
	local function pairKey(a,b)
		if a < b then return tostring(a).."/"..tostring(b) end
		return tostring(b).."/"..tostring(a)
	end
	local function finiteVec(v)
		return typeof(v)=="Vector3" and v.X==v.X and v.Y==v.Y and v.Z==v.Z
			and v.Magnitude < 1e8
	end
	local function packet(actorRow, now, seq, i)
		return P.accept(actorRow,now,seq,now,i)
	end

	run("mirrored crossing, hold, and disengage", function()
		local a,b=actor(101,V(-1.4,3,0)),actor(202,V(1.4,3,0))
		local cache={} local events,hold,final=0,0,0
		for tick=1,240 do
			local attackA=if tick==1 then S.AttackIds.Draw elseif tick==115 then S.AttackIds.Cross elseif tick==165 then S.AttackIds.Reverse else 0
			local attackB=if tick==1 then S.AttackIds.Draw elseif tick==115 then S.AttackIds.Reverse elseif tick==165 then S.AttackIds.Cross else 0
			S.step(a.s,input(attackA),nil)
			S.step(b.s,input(attackB),nil)
			cache=C.tick({a,b},cache)
			for id,c in cache do
				assert(id==pairKey(a.player.UserId,b.player.UserId),"unordered or incorrect pair key")
				assert(finiteVec(c.impulse),"nonfinite impulse")
				if c.new then events+=1 end
				hold=math.max(hold,c.age) final=tick
			end
		end
		assert(events>0 and hold>=2 and final<240,"preset swings did not contact or disengage")
		assert(finiteVec(a.s.vel) and finiteVec(b.s.vel),"nonfinite actor velocity")
		return {episodes=events,longest=hold,releasedAfter=final}
	end)

	run("sequence variation and respawn pair-cache isolation", function()
		local oldA,oldB=actor(303,V(0,3,0)),actor(404,V(0,3,0))
		local cache={ [pairKey(303,404)]={age=8,normal=V(1,0,0)} }
		local now=os.clock()
		for seq=1,6 do
			local at=now+(seq-1)/60
			assert(packet(oldA,at,seq,input(seq==1 and 1 or 0)),"valid sequence rejected")
		end
		local freshA,freshB=actor(505,V(0,3,0)),actor(606,V(0,3,0))
		assert(cache[pairKey(505,606)]==nil,"respawn pair inherited previous cache")
		local contacts=C.tick({freshA,freshB},cache)
		for id,c in contacts do
			assert(id==pairKey(505,606),"respawn emitted stale actor pair")
			assert(not c.impulse or finiteVec(c.impulse),"respawn collision impulse invalid")
		end
		return { retainedOldPair=cache[pairKey(303,404)]~=nil }
	end)

	local function loadCase(count, dense)
		local actors={}
		local cols=math.ceil(math.sqrt(count))
		for n=1,count do
			local x=((n-1)%cols)*32
			local z=math.floor((n-1)/cols)*32
			if dense then x=((n-1)%4)*2; z=math.floor((n-1)/4)*2 end
			actors[n]=actor(10000+n,V(x,3,z))
		end
		local cache,elapsed,distinct={}, {}, {}
		for tick=1,120 do
			local start=os.clock()
			for n,a in ipairs(actors) do
				local sway=(tick%12)*.002
				S.step(a.s,input(tick%60==1 and S.AttackIds.Cross or 0,V(sway,0,.35)),nil)
			end
			local contacts=C.tick(actors,cache)
			for id,c in contacts do
				distinct[id]=true
				assert(id==id:match("^%d+/%d+$"),"pair key is not ordered numeric IDs")
				assert(not c.impulse or finiteVec(c.impulse),"nonfinite impulse")
				assert(not c.impulse or c.impulse.Magnitude<=20.001,"impulse exceeded contact bound")
				end
			cache=contacts
			elapsed[tick]=(os.clock()-start)*1000
		end
		table.sort(elapsed)
		local total=0 for _,ms in elapsed do total+=ms end
		local distinctCount=0 for _ in distinct do distinctCount+=1 end
		return { synthetic=true, actorCount=count, ticks=120, dense=dense==true,
			meanMilliseconds=total/#elapsed, maxMilliseconds=elapsed[#elapsed],
			distinctPairContacts=distinctCount, contactedPairsCached=(function() local n=0 for _ in cache do n+=1 end return n end)(),
			networkIncluded=false }
	end

	run("24 actor spatial-cell synthetic load",function() return loadCase(24,false) end)
	run("32 actor spatial-cell synthetic load",function() return loadCase(32,false) end)
	run("bounded dense 24 actor synthetic load",function() return loadCase(24,true) end)
	return results
end