-- Hurricane Wall look (Epic batch 13, Hurricane + Wall). Server: copied from Waterfall (same Form). Look: Waterfall
-- drawn in Hurricane colours (Common.element), plus the Rare Hurricane burst and sprays of foam from Fx/HurricaneKit.

local K = require(script.Parent.HurricaneKit)
local Common = require(script.Parent.Common)
local Waterfall = require(script.Parent.Waterfall)

local HurricaneWall = {}
HurricaneWall.OwnSteps = true

HurricaneWall.charge = Waterfall.charge

function HurricaneWall.up(data)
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

function HurricaneWall.crash(data, state)
	Waterfall.crash(data, state)
	local cf: CFrame? = data.cframe
	if typeof(cf) == "CFrame" then
		task.delay(data.fall or 0.35, function()
			K.big(data, cf.Position + cf.LookVector * (data.reach or 9) * 0.5, 6)
		end)
	end
end

HurricaneWall.hit = K.hit

return HurricaneWall
