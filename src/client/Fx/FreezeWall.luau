-- Freeze Wall look (Epic batch 15: an old Legendary recipe slot, now an ordinary Epic, W-062). Server: copied from
-- IceWall (same Form). Look: IceWall drawn in the mix colours (Common.element), plus the family flourishes from
-- Fx/FreezeMix.

local K = require(script.Parent.FreezeMix)
local Common = require(script.Parent.Common)
local IceWall = require(script.Parent.IceWall)

local FreezeWall = {}
FreezeWall.OwnSteps = true

FreezeWall.charge = IceWall.charge

function FreezeWall.up(data)
	local state = IceWall.up(data)
	local el, spell = Common.element(data.spell)
	local cf: CFrame? = data.cframe
	if typeof(cf) == "CFrame" then
		local half = (spell.Width or 14) / 2
		K.small(cf.Position - cf.RightVector * half, el, data)
		K.small(cf.Position + cf.RightVector * half, el, data)
	end
	return state
end

function FreezeWall.crash(data, state)
	IceWall.crash(data, state)
	local cf: CFrame? = data.cframe
	if typeof(cf) == "CFrame" then
		task.delay(data.fall or 0.35, function()
			K.big(data, cf.Position + cf.LookVector * (data.reach or 9) * 0.5, 6)
		end)
	end
end

FreezeWall.hit = K.hit

return FreezeWall
