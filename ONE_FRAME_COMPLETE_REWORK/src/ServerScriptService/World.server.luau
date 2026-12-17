-- Builds the ONE FRAME world around the existing training lab. Protected: a failure here must never
-- take down combat/Match, so the whole build is pcall'd and logged.
local SS=game:GetService("ServerStorage")
task.spawn(function()
	local ok,err=pcall(function()
		local B=require(SS:WaitForChild("World"):WaitForChild("Builder"))
		B.build(function(s) print("[OneFrame World] "..s) end)
	end)
	if not ok then warn("[OneFrame World] build failed: "..tostring(err)) end
end)
