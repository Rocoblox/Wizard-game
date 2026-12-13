-- Ink Wall look (Epic batch 14, Ink + Wall). Server: copied from Waterfall (same Form). Look: Waterfall drawn in Ink
-- colours (Common.element), plus ink from Fx/Water's pieces and puffs of darkness from Fx/InkKit.

local K = require(script.Parent.InkKit)
local Common = require(script.Parent.Common)
local Waterfall = require(script.Parent.Waterfall)

local InkWall = {}
InkWall.OwnSteps = true

InkWall.charge = Waterfall.charge

function InkWall.up(data)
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

function InkWall.crash(data, state)
	Waterfall.crash(data, state)
	local cf: CFrame? = data.cframe
	if typeof(cf) == "CFrame" then
		task.delay(data.fall or 0.35, function()
			K.big(data, cf.Position + cf.LookVector * (data.reach or 9) * 0.5, 6)
		end)
	end
end

InkWall.hit = K.hit

return InkWall
