-- Crystal Beam look (Epic batch 14, Crystal + Beam). Server: copied from SpikeLine (same Form). Look: SpikeLine drawn
-- in Crystal colours (Common.element), plus the Rare Crystal's crystal cluster and glinting sparkles from
-- Fx/CrystalKit.

local K = require(script.Parent.CrystalKit)
local Common = require(script.Parent.Common)
local SpikeLine = require(script.Parent.SpikeLine)

local CrystalBeam = {}
CrystalBeam.OwnSteps = true

CrystalBeam.charge = SpikeLine.charge

function CrystalBeam.cast(data)
	SpikeLine.cast(data)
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

CrystalBeam.hit = K.hit

return CrystalBeam
