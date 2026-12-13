-- Sandstorm Beam look (Epic batch 13, Sandstorm + Beam). Server: copied from JetStream (same Form). Look: JetStream
-- drawn in Sandstorm colours (Common.element), plus the Rare Sandstorm gust and clouds of sand from Fx/SandstormKit.

local K = require(script.Parent.SandstormKit)
local Common = require(script.Parent.Common)
local JetStream = require(script.Parent.JetStream)

local SandstormBeam = {}
SandstormBeam.OwnSteps = true

SandstormBeam.charge = JetStream.charge

function SandstormBeam.cast(data)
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

SandstormBeam.hit = K.hit

return SandstormBeam
