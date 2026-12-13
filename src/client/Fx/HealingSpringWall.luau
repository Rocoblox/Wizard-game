-- Healing Spring Wall look (Epic batch 14, HealingSpring + Wall). Server: copied from Waterfall (same Form). Look:
-- Waterfall drawn in HealingSpring colours (Common.element), plus spring water with rising gold sparkles from
-- Fx/HealingSpringKit.

local K = require(script.Parent.HealingSpringKit)
local Common = require(script.Parent.Common)
local Waterfall = require(script.Parent.Waterfall)

local HealingSpringWall = {}
HealingSpringWall.OwnSteps = true

HealingSpringWall.charge = Waterfall.charge

function HealingSpringWall.up(data)
	local state = Waterfall.up(data)
	local el, spell = Common.element(data.spell)
	local cf: CFrame? = data.cframe
	if typeof(cf) == "CFrame" then
		local half = (spell.Width or 14) / 2
		K.small(cf.Position - cf.RightVector * half, el, data)
		K.small(cf.Position + cf.RightVector * half, el, data)
	end
	return state
end

function HealingSpringWall.crash(data, state)
	Waterfall.crash(data, state)
	local cf: CFrame? = data.cframe
	if typeof(cf) == "CFrame" then
		task.delay(data.fall or 0.35, function()
			K.big(data, cf.Position + cf.LookVector * (data.reach or 9) * 0.5, 6)
		end)
	end
end

HealingSpringWall.hit = K.hit

return HealingSpringWall
