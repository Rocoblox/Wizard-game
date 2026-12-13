-- Aurora Dash look (Epic batch 13, Aurora + Dash). Server: copied from GaleDash (same Form). Look: GaleDash drawn in
-- Aurora colours (Common.element), plus green-cyan stars and rising lit motes (every hit speeds up the caster) from
-- Fx/AuroraKit.

local K = require(script.Parent.AuroraKit)
local Common = require(script.Parent.Common)
local GaleDash = require(script.Parent.GaleDash)

local AuroraDash = {}
AuroraDash.OwnSteps = true

AuroraDash.charge = GaleDash.charge

function AuroraDash.cast(data)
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

AuroraDash.hit = K.hit

return AuroraDash
