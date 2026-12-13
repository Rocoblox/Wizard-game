-- Eclipse Beam look (Epic batch 14, Eclipse + Beam). Server: copied from VoidBeam (same Form). Look: VoidBeam drawn
-- in Eclipse colours (Common.element), plus the Rare Eclipse (a dark disc with a blazing rim) and gold stars in
-- darkness from Fx/EclipseKit.

local K = require(script.Parent.EclipseKit)
local Common = require(script.Parent.Common)
local VoidBeam = require(script.Parent.VoidBeam)

local EclipseBeam = {}
EclipseBeam.OwnSteps = true

EclipseBeam.charge = VoidBeam.charge

function EclipseBeam.cast(data)
	VoidBeam.cast(data)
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

EclipseBeam.hit = K.hit

return EclipseBeam
