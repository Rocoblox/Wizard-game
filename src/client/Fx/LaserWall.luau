-- Laser Wall look (Epic batch 13, Laser + Wall). Server: copied from LightBarrier (same Form). Look: LightBarrier
-- drawn in Laser colours (Common.element), plus red plasma flares (white-hot star, red sparks, scorch) from
-- Fx/LaserKit.

local K = require(script.Parent.LaserKit)
local Common = require(script.Parent.Common)
local LightBarrier = require(script.Parent.LightBarrier)

local LaserWall = {}
LaserWall.OwnSteps = true

LaserWall.charge = LightBarrier.charge

function LaserWall.up(data)
	local state = LightBarrier.up(data)
	local el, spell = Common.element(data.spell)
	local cf: CFrame? = data.cframe
	if typeof(cf) == "CFrame" then
		local half = (spell.Width or 14) / 2
		K.small(cf.Position - cf.RightVector * half, el, data)
		K.small(cf.Position + cf.RightVector * half, el, data)
	end
	return state
end

function LaserWall.crash(data, state)
	LightBarrier.crash(data, state)
	local cf: CFrame? = data.cframe
	if typeof(cf) == "CFrame" then
		task.delay(data.fall or 0.35, function()
			K.big(data, cf.Position + cf.LookVector * (data.reach or 9) * 0.5, 6)
		end)
	end
end

LaserWall.hit = K.hit

return LaserWall
