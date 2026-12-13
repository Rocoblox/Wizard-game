-- Eclipse Wall look (Epic batch 14, Eclipse + Wall). Server: copied from ShadowVeil (same Form). Look: ShadowVeil
-- drawn in Eclipse colours (Common.element), plus the Rare Eclipse (a dark disc with a blazing rim) and gold stars in
-- darkness from Fx/EclipseKit.

local K = require(script.Parent.EclipseKit)
local Common = require(script.Parent.Common)
local ShadowVeil = require(script.Parent.ShadowVeil)

local EclipseWall = {}
EclipseWall.OwnSteps = true

EclipseWall.charge = ShadowVeil.charge

function EclipseWall.up(data)
	local state = ShadowVeil.up(data)
	local el, spell = Common.element(data.spell)
	local cf: CFrame? = data.cframe
	if typeof(cf) == "CFrame" then
		local half = (spell.Width or 14) / 2
		K.small(cf.Position - cf.RightVector * half, el, data)
		K.small(cf.Position + cf.RightVector * half, el, data)
	end
	return state
end

function EclipseWall.crash(data, state)
	ShadowVeil.crash(data, state)
	local cf: CFrame? = data.cframe
	if typeof(cf) == "CFrame" then
		task.delay(data.fall or 0.35, function()
			K.big(data, cf.Position + cf.LookVector * (data.reach or 9) * 0.5, 6)
		end)
	end
end

EclipseWall.hit = K.hit

return EclipseWall
