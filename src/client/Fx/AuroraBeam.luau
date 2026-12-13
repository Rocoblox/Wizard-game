-- Aurora Beam look (Epic batch 13, Aurora + Beam). Server: copied from JetStream (same Form). Look: JetStream drawn
-- in Aurora colours (Common.element), plus green-cyan stars and rising lit motes (every hit speeds up the caster)
-- from Fx/AuroraKit.

local K = require(script.Parent.AuroraKit)
local Common = require(script.Parent.Common)
local JetStream = require(script.Parent.JetStream)

local AuroraBeam = {}
AuroraBeam.OwnSteps = true

AuroraBeam.charge = JetStream.charge

function AuroraBeam.cast(data)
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

AuroraBeam.hit = K.hit

return AuroraBeam
