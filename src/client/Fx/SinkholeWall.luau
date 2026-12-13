-- Sinkhole Wall look (Epic batch 14, Sinkhole + Wall). Server: copied from StoneWall (same Form). Look: StoneWall
-- drawn in Sinkhole colours (Common.element), plus the Rare Sinkhole's pit opening and Earth debris from
-- Fx/SinkholeKit.

local K = require(script.Parent.SinkholeKit)
local Common = require(script.Parent.Common)
local StoneWall = require(script.Parent.StoneWall)

local SinkholeWall = {}
SinkholeWall.OwnSteps = true

SinkholeWall.charge = StoneWall.charge

function SinkholeWall.up(data)
	local state = StoneWall.up(data)
	local el, spell = Common.element(data.spell)
	local cf: CFrame? = data.cframe
	if typeof(cf) == "CFrame" then
		local half = (spell.Width or 14) / 2
		K.small(cf.Position - cf.RightVector * half, el, data)
		K.small(cf.Position + cf.RightVector * half, el, data)
	end
	return state
end

function SinkholeWall.crash(data, state)
	StoneWall.crash(data, state)
	local cf: CFrame? = data.cframe
	if typeof(cf) == "CFrame" then
		task.delay(data.fall or 0.35, function()
			K.big(data, cf.Position + cf.LookVector * (data.reach or 9) * 0.5, 6)
		end)
	end
end

SinkholeWall.hit = K.hit

return SinkholeWall
