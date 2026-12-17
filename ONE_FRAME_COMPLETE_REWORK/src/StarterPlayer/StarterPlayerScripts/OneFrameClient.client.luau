local engine=require(game:GetService("ReplicatedStorage"):WaitForChild("OneFrame"):WaitForChild("Runtime"))
engine.start()
script.Destroying:Connect(engine.stop)
-- World atmosphere (post-processing, drifting petals/wisps, vegetation sway, floating anomalies).
-- Protected so a visual failure can never stop the combat runtime.
local RS=game:GetService("ReplicatedStorage")
local ok,err=pcall(function()
	local atmosphere=require(RS:WaitForChild("OneFrame"):WaitForChild("World"):WaitForChild("Atmosphere"))
	local q=settings().Rendering.QualityLevel.Value -- 0 = Automatic
	atmosphere.start(if q==0 then 1 elseif q<=3 then 0 elseif q<=6 then 1 else 2)
	script.Destroying:Connect(atmosphere.stop)
end)
if not ok then warn("[OneFrame] atmosphere failed: "..tostring(err)) end
