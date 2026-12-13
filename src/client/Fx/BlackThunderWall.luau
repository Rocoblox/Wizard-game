-- Black Thunder Wall look (Epic batch 12, Black Thunder + Wall). "Raise a wall of black lightning that stops spells
-- and players." Server: Forms/Wall (copied from Electric Fence, with its advance and crash). Look: Electric Fence in
-- Black Thunder colours; black bolts crack down on both ends as it rises, and the Rare's black strike where it
-- crashes.

local BK = require(script.Parent.BlackThunderKit)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local ElectricFence = require(script.Parent.ElectricFence)

local BlackThunderWall = {}
BlackThunderWall.OwnSteps = true -- Fx/Wall draws it through up / crash

BlackThunderWall.charge = ElectricFence.charge

function BlackThunderWall.up(data)
	local state = ElectricFence.up(data)
	local el, spell = Common.element(data.spell)
	local cf: CFrame? = data.cframe
	if typeof(cf) == "CFrame" then
		local half = (spell.Width or 14) / 2
		local budget = Kit.budget.new(cf.Position, Kit.isMine(data.caster))
		BK.zap(cf.Position - cf.RightVector * half, el, 0.8, budget)
		task.delay(0.08, function()
			BK.zap(cf.Position + cf.RightVector * half, el, 0.8, budget)
		end)
	end
	return state
end

function BlackThunderWall.crash(data, state)
	ElectricFence.crash(data, state)
	local cf: CFrame? = data.cframe
	if typeof(cf) == "CFrame" then
		task.delay(data.fall or 0.35, function()
			BK.strike(data, cf.Position + cf.LookVector * (data.reach or 9) * 0.5, 6)
		end)
	end
end

BlackThunderWall.hit = BK.hit

return BlackThunderWall
