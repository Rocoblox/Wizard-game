-- Eclipse Dash look (Epic batch 14, Eclipse + Dash). Server: copied from ShadowStep (same Form). Look: ShadowStep
-- drawn in Eclipse colours (Common.element), plus the Rare Eclipse (a dark disc with a blazing rim) and gold stars in
-- darkness from Fx/EclipseKit.

local K = require(script.Parent.EclipseKit)
local Common = require(script.Parent.Common)
local ShadowStep = require(script.Parent.ShadowStep)

local EclipseDash = {}
EclipseDash.OwnSteps = true

EclipseDash.charge = ShadowStep.charge

function EclipseDash.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model? = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local start = root and root.Position
	ShadowStep.cast(data)
	if not (root and start) then
		return
	end
	K.small(start, el, data)
	task.delay((spell.DashTime or 0.2) + 0.05, function()
		if root.Parent then
			K.big(data, root.Position, 5)
		end
	end)
end

EclipseDash.hit = K.hit

return EclipseDash
