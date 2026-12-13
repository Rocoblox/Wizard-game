-- Healing Spring Beam look (Epic batch 14, HealingSpring + Beam). Server: copied from WaterJet (same Form). Look:
-- WaterJet drawn in HealingSpring colours (Common.element), plus spring water with rising gold sparkles from
-- Fx/HealingSpringKit.

local K = require(script.Parent.HealingSpringKit)
local Common = require(script.Parent.Common)
local WaterJet = require(script.Parent.WaterJet)

local HealingSpringBeam = {}
HealingSpringBeam.OwnSteps = true

HealingSpringBeam.charge = WaterJet.charge

function HealingSpringBeam.cast(data)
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

HealingSpringBeam.hit = K.hit

return HealingSpringBeam
