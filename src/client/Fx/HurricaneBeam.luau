-- Hurricane Beam look (Epic batch 13, Hurricane + Beam). Server: copied from WaterJet (same Form). Look: WaterJet
-- drawn in Hurricane colours (Common.element), plus the Rare Hurricane burst and sprays of foam from Fx/HurricaneKit.

local K = require(script.Parent.HurricaneKit)
local Common = require(script.Parent.Common)
local WaterJet = require(script.Parent.WaterJet)

local HurricaneBeam = {}
HurricaneBeam.OwnSteps = true

HurricaneBeam.charge = WaterJet.charge

function HurricaneBeam.cast(data)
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

HurricaneBeam.hit = K.hit

return HurricaneBeam
