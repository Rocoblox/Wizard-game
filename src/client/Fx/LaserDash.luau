-- Laser Dash look (Epic batch 13, Laser + Dash). Server: copied from Blink (same Form). Look: Blink drawn in Laser
-- colours (Common.element), plus red plasma flares (white-hot star, red sparks, scorch) from Fx/LaserKit.

local K = require(script.Parent.LaserKit)
local Common = require(script.Parent.Common)
local Blink = require(script.Parent.Blink)

local LaserDash = {}
LaserDash.OwnSteps = true

LaserDash.charge = Blink.charge

function LaserDash.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model? = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local start = root and root.Position
	Blink.cast(data)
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

LaserDash.hit = K.hit

return LaserDash
