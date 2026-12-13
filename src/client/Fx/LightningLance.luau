-- Thunder Lance look (Epic batch 11, Lightning + Lance). Renamed from the approved EarthLance (same steps, same
-- server Form). Look: the base Technique in Lightning colours with lightning strikes (spark, forks over the ground,
-- jagged shock ring, scorch), bolts from the sky where Earth had stone spikes, current crawling over hit bodies
-- (Fx/LightningEpic).

local Common = require(script.Parent.Common)
local LightningEpic = require(script.Parent.LightningEpic)
local Kit = require(script.Parent.Kit)
local Lance = require(script.Parent.Lance)

local LightningLance = {}
LightningLance.OwnSteps = true -- Fx/Dash routes cast here

LightningLance.charge = Lance.charge

function LightningLance.cast(data)
	Lance.cast(data)
	local el, spell = Common.element(data.spell)
	local time = (spell.DashTime or 0.35) + 0.05
	LightningEpic.onBody(data.caster, time + 0.15, el, 1)
	local char: Model? = data.caster
	task.delay(time, function()
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local at = root.Position - Vector3.new(0, 3, 0)
			LightningEpic.burst(at, Vector3.yAxis, el, 0.7, Kit.budget.new(at, Kit.isMine(char)))
		end
	end)
end

LightningLance.hit = LightningEpic.hit

return LightningLance
