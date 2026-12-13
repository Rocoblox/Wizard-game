-- Water Bomb Run look (Epic batch 9, Water + Bomber Run). "Dash forward while water bombs fall behind you and splash
-- into puddles." Server: Forms/Dash + Bombs + Crater. Look: the Bomber Run in Water colours with water off the body;
-- each bomb lands in a splash, a spout and a puddle.

local BomberRun = require(script.Parent.BomberRun)
local Common = require(script.Parent.Common)
local WaterEpic = require(script.Parent.WaterEpic)
local Kit = require(script.Parent.Kit)

local WaterBomberRun = {}
WaterBomberRun.OwnSteps = true -- Fx/Dash routes cast here; the bombs come by SpellStep "drop"

WaterBomberRun.charge = BomberRun.charge

function WaterBomberRun.cast(data)
	BomberRun.cast(data)
	local el, spell = Common.element(data.spell)
	WaterEpic.onBody(data.caster, (spell.DashTime or 0.5) + 0.15, el, 1)
end

function WaterBomberRun.drop(data)
	BomberRun.drop(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	task.delay(data.fall or 0.35, function()
		local budget = Kit.budget.new(point, Kit.isMine(data.caster))
		WaterEpic.burst(point, Vector3.yAxis, el, 0.6, budget)
		if spell.Crater then
			WaterEpic.patch(point, el, spell.Crater)
		end
		WaterEpic.spikes(point, Vector3.yAxis, data.dir or Vector3.zAxis, 1, 1, el, budget, 0.9)
		WaterEpic.flash(data.victims, el)
	end)
end

WaterBomberRun.hit = WaterEpic.hit

return WaterBomberRun
