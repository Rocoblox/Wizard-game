-- Sinkhole Beam look (Epic batch 14, Sinkhole + Beam). Server: copied from SpikeLine (same Form). Look: SpikeLine
-- drawn in Sinkhole colours (Common.element), plus the Rare Sinkhole's pit opening and Earth debris from
-- Fx/SinkholeKit.

local K = require(script.Parent.SinkholeKit)
local Common = require(script.Parent.Common)
local SpikeLine = require(script.Parent.SpikeLine)

local SinkholeBeam = {}
SinkholeBeam.OwnSteps = true

SinkholeBeam.charge = SpikeLine.charge

function SinkholeBeam.cast(data)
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

SinkholeBeam.hit = K.hit

return SinkholeBeam
