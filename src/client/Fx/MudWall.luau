-- Mud Wall look (Epic batch 14, Mud + Wall). Server: copied from Waterfall (same Form). Look: Waterfall drawn in Mud
-- colours (Common.element), plus mud from Fx/Water's palette-driven pieces from Fx/MudKit.

local K = require(script.Parent.MudKit)
local Common = require(script.Parent.Common)
local Waterfall = require(script.Parent.Waterfall)

local MudWall = {}
MudWall.OwnSteps = true

MudWall.charge = Waterfall.charge

function MudWall.up(data)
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

function MudWall.crash(data, state)
	Waterfall.crash(data, state)
	local cf: CFrame? = data.cframe
	if typeof(cf) == "CFrame" then
		task.delay(data.fall or 0.35, function()
			K.big(data, cf.Position + cf.LookVector * (data.reach or 9) * 0.5, 6)
		end)
	end
end

MudWall.hit = K.hit

return MudWall
