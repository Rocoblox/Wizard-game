-- Crystal Wall look (Epic batch 14, Crystal + Wall). Server: copied from StoneWall (same Form). Look: StoneWall drawn
-- in Crystal colours (Common.element), plus the Rare Crystal's crystal cluster and glinting sparkles from
-- Fx/CrystalKit.

local K = require(script.Parent.CrystalKit)
local Common = require(script.Parent.Common)
local StoneWall = require(script.Parent.StoneWall)

local CrystalWall = {}
CrystalWall.OwnSteps = true

CrystalWall.charge = StoneWall.charge

function CrystalWall.up(data)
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

function CrystalWall.crash(data, state)
	StoneWall.crash(data, state)
	local cf: CFrame? = data.cframe
	if typeof(cf) == "CFrame" then
		task.delay(data.fall or 0.35, function()
			K.big(data, cf.Position + cf.LookVector * (data.reach or 9) * 0.5, 6)
		end)
	end
end

CrystalWall.hit = K.hit

return CrystalWall
