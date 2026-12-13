-- Ink Beam look (Epic batch 14, Ink + Beam). Server: copied from WaterJet (same Form). Look: WaterJet drawn in Ink
-- colours (Common.element), plus ink from Fx/Water's pieces and puffs of darkness from Fx/InkKit.

local K = require(script.Parent.InkKit)
local Common = require(script.Parent.Common)
local WaterJet = require(script.Parent.WaterJet)

local InkBeam = {}
InkBeam.OwnSteps = true

InkBeam.charge = WaterJet.charge

function InkBeam.cast(data)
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

InkBeam.hit = K.hit

return InkBeam
