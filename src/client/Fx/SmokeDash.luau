-- Smoke Dash look (Epic batch 13, Smoke + Dash). Server: copied from GaleDash (same Form). Look: GaleDash drawn in
-- Smoke colours (Common.element), plus heavy rolling smoke from Fx/SmokeKit.

local K = require(script.Parent.SmokeKit)
local Common = require(script.Parent.Common)
local GaleDash = require(script.Parent.GaleDash)

local SmokeDash = {}
SmokeDash.OwnSteps = true

SmokeDash.charge = GaleDash.charge

function SmokeDash.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model? = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local start = root and root.Position
	GaleDash.cast(data)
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

SmokeDash.hit = K.hit

return SmokeDash
