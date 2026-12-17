return function(t)
	local r=game.ReplicatedStorage.OneFrame
	local D,M=require(r.Dynamics),require(r.Motion)
	local expect=t.expect
	for _,z in {.45,1} do
		t.test("spring response independent of step size "..z,function()
			local u,v=D.step(0,1,6,13,z,.5)
			for _,hz in {10,30,60,144,240} do
				local x,y=0,1
				for _=1,hz/2 do x,y=D.step(x,y,6,13,z,1/hz) end
				expect.near(x,u,.00001)
				expect.near(y,v,.00001)
			end
		end)
	end
	t.test("closest pair of finite blade segments",function()
		local p,d=D.closest(-Vector3.xAxis,Vector3.xAxis,-Vector3.yAxis,Vector3.yAxis)
		expect.near(p.Magnitude,0)
		expect.near(d,0)
		local _,gap=D.closest(Vector3.zero,Vector3.xAxis,Vector3.yAxis,Vector3.xAxis+Vector3.yAxis)
		expect.near(gap,1)
	end)
	local base=require(r.Config).Weapon.Relaxed
	t.test("every action fires once and returns to stance at 10 through 240 Hz",function()
		for _,a in M.Moves do
			for _,hz in {10,30,60,144,240} do
				local s=M.new()
				expect.truthy(M.start(s,a.name,0))
				local n=0
				for j=0,math.ceil(a.total*hz)+2 do
					local p=M.sample(s,j/hz,base,1)
					if s.strike then n+=1 end
					for _,x in p do expect.truthy(math.abs(x)<1000) end
				end
				expect.equal(n,1)
				expect.equal(s.move,nil)
				expect.equal(s.phase,"Ready")
			end
		end
	end)
	t.test("feint interrupts anticipation continuously, late cancel rejected",function()
		local s=M.new()
		for i=1,300 do
			local stamp=i*2
			M.start(s,"Heavy",stamp)
			local before=M.sample(s,stamp+.1,base,1)
			expect.truthy(M.start(s,"Feint",stamp+.1))
			local after=M.sample(s,stamp+.1,base,1)
			for k=1,10 do expect.near(after[k],before[k]) end
			M.sample(s,stamp+.6,base,1)
			M.start(s,"Heavy",stamp+.7)
			M.sample(s,stamp+1.12,base,1)
			expect.falsy(M.start(s,"Feint",stamp+1.12))
			expect.truthy(M.start(s,"Interrupt",stamp+1.12))
			M.sample(s,stamp+1.6,base,1)
		end
	end)
	t.test("no lost contact crossing an active window during a hitch",function()
		local s=M.new()
		M.start(s,"Parry",0)
		M.sample(s,.22,base,1)
		expect.equal(s.strike.name,"Parry")
		M.sample(s,.23,base,1)
		expect.equal(s.strike,nil)
	end)
end