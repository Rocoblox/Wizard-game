-- Smoke Wall look (Epic batch 13, Smoke + Wall). Server: copied from WindWall (same Form). Look: WindWall drawn in
-- Smoke colours (Common.element), plus heavy rolling smoke from Fx/SmokeKit.

local K = require(script.Parent.SmokeKit)
local Common = require(script.Parent.Common)
local WindWall = require(script.Parent.WindWall)

local SmokeWall = {}
SmokeWall.OwnSteps = true

SmokeWall.charge = WindWall.charge

function SmokeWall.up(data)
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

function SmokeWall.crash(data, state)
	WindWall.crash(data, state)
	local cf: CFrame? = data.cframe
	if typeof(cf) == "CFrame" then
		task.delay(data.fall or 0.35, function()
			K.big(data, cf.Position + cf.LookVector * (data.reach or 9) * 0.5, 6)
		end)
	end
end

SmokeWall.hit = K.hit

return SmokeWall
