-- Smoke Beam look (Epic batch 13, Smoke + Beam). Server: copied from JetStream (same Form). Look: JetStream drawn in
-- Smoke colours (Common.element), plus heavy rolling smoke from Fx/SmokeKit.

local K = require(script.Parent.SmokeKit)
local Common = require(script.Parent.Common)
local JetStream = require(script.Parent.JetStream)

local SmokeBeam = {}
SmokeBeam.OwnSteps = true

SmokeBeam.charge = JetStream.charge

function SmokeBeam.cast(data)
	JetStream.cast(data)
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

SmokeBeam.hit = K.hit

return SmokeBeam
