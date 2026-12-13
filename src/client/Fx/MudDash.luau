-- Mud Dash look (Epic batch 14, Mud + Dash). Server: copied from WaveRide (same Form). Look: WaveRide drawn in Mud
-- colours (Common.element), plus mud from Fx/Water's palette-driven pieces from Fx/MudKit.

local K = require(script.Parent.MudKit)
local Common = require(script.Parent.Common)
local WaveRide = require(script.Parent.WaveRide)

local MudDash = {}
MudDash.OwnSteps = true

MudDash.charge = WaveRide.charge

function MudDash.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model? = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local start = root and root.Position
	WaveRide.cast(data)
	if not (root and start) then
		return
	end
	K.small(start, el, data)
	task.delay((spell.DashTime or 0.2) + 0.05, function()
		if root.Parent then
			K.big(data, root.Position, 5)
		end
	end)
end

MudDash.hit = K.hit

return MudDash
