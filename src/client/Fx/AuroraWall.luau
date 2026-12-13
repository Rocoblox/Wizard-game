-- Aurora Wall look (Epic batch 13, Aurora + Wall). Server: copied from WindWall (same Form). Look: WindWall drawn in
-- Aurora colours (Common.element), plus green-cyan stars and rising lit motes (every hit speeds up the caster) from
-- Fx/AuroraKit.

local K = require(script.Parent.AuroraKit)
local Common = require(script.Parent.Common)
local WindWall = require(script.Parent.WindWall)

local AuroraWall = {}
AuroraWall.OwnSteps = true

AuroraWall.charge = WindWall.charge

function AuroraWall.up(data)
	local state = WindWall.up(data)
	local el, spell = Common.element(data.spell)
	local cf: CFrame? = data.cframe
	if typeof(cf) == "CFrame" then
		local half = (spell.Width or 14) / 2
		K.small(cf.Position - cf.RightVector * half, el, data)
		K.small(cf.Position + cf.RightVector * half, el, data)
	end
	return state
end

function AuroraWall.crash(data, state)
	WindWall.crash(data, state)
	local cf: CFrame? = data.cframe
	if typeof(cf) == "CFrame" then
		task.delay(data.fall or 0.35, function()
			K.big(data, cf.Position + cf.LookVector * (data.reach or 9) * 0.5, 6)
		end)
	end
end

AuroraWall.hit = K.hit

return AuroraWall
