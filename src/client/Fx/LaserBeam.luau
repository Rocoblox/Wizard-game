-- Laser Beam look (Epic batch 13, Laser + Beam). Server: copied from Sunray (same Form). Look: Sunray drawn in Laser
-- colours (Common.element), plus red plasma flares (white-hot star, red sparks, scorch) from Fx/LaserKit.

local K = require(script.Parent.LaserKit)
local Common = require(script.Parent.Common)
local Sunray = require(script.Parent.Sunray)

local LaserBeam = {}
LaserBeam.OwnSteps = true

LaserBeam.charge = Sunray.charge

function LaserBeam.cast(data)
	Sunray.cast(data)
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

LaserBeam.hit = K.hit

return LaserBeam
