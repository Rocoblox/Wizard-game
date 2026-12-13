-- Water Lance look (Epic batch 9, Water + Lance). "Dash forward behind a spear of water, leaving a trail of puddles
-- that keep you soaked." Server: Forms/Dash Lance + Trail (Kind Water). Look: the Lance in Water colours, water off
-- the body, a splash where it stops, puddles on the path (WaterEpic.trail).

local Common = require(script.Parent.Common)
local WaterEpic = require(script.Parent.WaterEpic)
local Kit = require(script.Parent.Kit)
local Lance = require(script.Parent.Lance)

local WaterLance = {}
WaterLance.OwnSteps = true -- Fx/Dash routes cast here

WaterLance.charge = Lance.charge
WaterLance.trail = WaterEpic.trail -- (Fx/Dash only draws a module's own trail)

function WaterLance.cast(data)
	Lance.cast(data)
	local el, spell = Common.element(data.spell)
	local time = (spell.DashTime or 0.35) + 0.05
	WaterEpic.onBody(data.caster, time + 0.15, el, 1)
	local char: Model? = data.caster
	task.delay(time, function()
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local at = root.Position - Vector3.new(0, 3, 0)
			WaterEpic.burst(at, Vector3.yAxis, el, 0.7, Kit.budget.new(at, Kit.isMine(char)))
		end
	end)
end

WaterLance.hit = WaterEpic.hit

return WaterLance
