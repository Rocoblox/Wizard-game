-- Shadow Lance look (Epic batch 12, Shadow + Lance). Renamed from the approved WaterLance (same steps, same server
-- Form). Look: the base Technique in Shadow colours with Fx/ShadowEpic: bursts of darkness with torn void rifts and
-- shards, columns of darkness erupting, pools of shadow that keep blinding (Crater), dark wisps off bodies.

local Common = require(script.Parent.Common)
local ShadowEpic = require(script.Parent.ShadowEpic)
local Kit = require(script.Parent.Kit)
local Lance = require(script.Parent.Lance)

local ShadowLance = {}
ShadowLance.OwnSteps = true -- Fx/Dash routes cast here

ShadowLance.charge = Lance.charge
ShadowLance.trail = ShadowEpic.trail -- (Fx/Dash only draws a module's own trail)

function ShadowLance.cast(data)
	Lance.cast(data)
	local el, spell = Common.element(data.spell)
	local time = (spell.DashTime or 0.35) + 0.05
	ShadowEpic.onBody(data.caster, time + 0.15, el, 1)
	local char: Model? = data.caster
	task.delay(time, function()
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local at = root.Position - Vector3.new(0, 3, 0)
			ShadowEpic.burst(at, Vector3.yAxis, el, 0.7, Kit.budget.new(at, Kit.isMine(char)))
		end
	end)
end

ShadowLance.hit = ShadowEpic.hit

return ShadowLance
