-- Mud Beam look (Epic batch 14, Mud + Beam). Server: copied from WaterJet (same Form). Look: WaterJet drawn in Mud
-- colours (Common.element), plus mud from Fx/Water's palette-driven pieces from Fx/MudKit.

local K = require(script.Parent.MudKit)
local Common = require(script.Parent.Common)
local WaterJet = require(script.Parent.WaterJet)

local MudBeam = {}
MudBeam.OwnSteps = true

MudBeam.charge = WaterJet.charge

function MudBeam.cast(data)
	WaterJet.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model? = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local time: number = spell.BeamTime or 1.5
	local range: number = spell.Range or 60
	for i = 1, 3 do
		task.delay(time * (i - 0.5) / 3, function()
			if root.Parent then
				K.small(root.Position + root.CFrame.LookVector * range * 0.25 * i, el, data)
			end
		end)
	end
end

MudBeam.hit = K.hit

return MudBeam
