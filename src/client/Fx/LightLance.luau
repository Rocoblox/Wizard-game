-- Holy Lance look (Epic batch 11, Light + Lance). Renamed from the approved EarthLance (same steps, same server
-- Form). Look: the base Technique in Light colours with bursts of holy light (white-hot star, a column of light,
-- white and gold rings, a flat flare of rays, gold sparkles), pillars of light from the sky where Earth had stone
-- spikes, gold sparkles rising off bodies (Fx/LightEpic).

local Common = require(script.Parent.Common)
local LightEpic = require(script.Parent.LightEpic)
local Kit = require(script.Parent.Kit)
local Lance = require(script.Parent.Lance)

local LightLance = {}
LightLance.OwnSteps = true -- Fx/Dash routes cast here

LightLance.charge = Lance.charge

function LightLance.cast(data)
	Lance.cast(data)
	local el, spell = Common.element(data.spell)
	local time = (spell.DashTime or 0.35) + 0.05
	LightEpic.onBody(data.caster, time + 0.15, el, 1)
	local char: Model? = data.caster
	task.delay(time, function()
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local at = root.Position - Vector3.new(0, 3, 0)
			LightEpic.burst(at, Vector3.yAxis, el, 0.7, Kit.budget.new(at, Kit.isMine(char)))
		end
	end)
end

LightLance.hit = LightEpic.hit

return LightLance
