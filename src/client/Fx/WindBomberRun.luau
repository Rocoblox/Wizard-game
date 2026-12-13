-- Gust Bomb Run look (Epic batch 10, Wind + Bomber Run). "Dash forward while wind bombs fall behind you and burst."
-- Server: Forms/Dash + Bombs. Look: the Bomber Run in Wind colours with wind round the body; each bomb lands in a
-- gust and a small whirlwind.

local BomberRun = require(script.Parent.BomberRun)
local Common = require(script.Parent.Common)
local WindEpic = require(script.Parent.WindEpic)
local Kit = require(script.Parent.Kit)

local WindBomberRun = {}
WindBomberRun.OwnSteps = true -- Fx/Dash routes cast here; the bombs come by SpellStep "drop"

WindBomberRun.charge = BomberRun.charge

function WindBomberRun.cast(data)
	BomberRun.cast(data)
	local el, spell = Common.element(data.spell)
	WindEpic.onBody(data.caster, (spell.DashTime or 0.5) + 0.15, el, 1)
end

function WindBomberRun.drop(data)
	BomberRun.drop(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	task.delay(data.fall or 0.35, function()
		local budget = Kit.budget.new(point, Kit.isMine(data.caster))
		WindEpic.burst(point, Vector3.yAxis, el, 0.6, budget)
		WindEpic.spikes(point, Vector3.yAxis, data.dir or Vector3.zAxis, 1, 1, el, budget, 0.9)
		WindEpic.flash(data.victims, el)
	end)
end

WindBomberRun.hit = WindEpic.hit

return WindBomberRun
