-- Wind Lance look (Epic batch 10, Wind + Lance). "Dash forward behind a spear of wind, blasting anyone in your path."
-- Server: Forms/Dash Lance. Look: the Lance in Wind colours with wind round the body and a gust where it stops.

local Common = require(script.Parent.Common)
local WindEpic = require(script.Parent.WindEpic)
local Kit = require(script.Parent.Kit)
local Lance = require(script.Parent.Lance)

local WindLance = {}
WindLance.OwnSteps = true -- Fx/Dash routes cast here

WindLance.charge = Lance.charge

function WindLance.cast(data)
	Lance.cast(data)
	local el, spell = Common.element(data.spell)
	local time = (spell.DashTime or 0.35) + 0.05
	WindEpic.onBody(data.caster, time + 0.15, el, 1)
	local char: Model? = data.caster
	task.delay(time, function()
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local at = root.Position - Vector3.new(0, 3, 0)
			WindEpic.burst(at, Vector3.yAxis, el, 0.7, Kit.budget.new(at, Kit.isMine(char)))
		end
	end)
end

WindLance.hit = WindEpic.hit

return WindLance
