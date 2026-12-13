-- Rock Bomb Run look (Epic batch 8, Earth + Bomber Run = Dash + Earth + Rain; Source "Feet", pose "BomberRun"). "Dash
-- forward while rocks fall behind you and smash into the ground." Server: Forms/Dash + Bombs. Look: the Bomber Run
-- in Earth colours with dust off the body; each bomb lands in a rock burst with a stone spike.

local BomberRun = require(script.Parent.BomberRun)
local Common = require(script.Parent.Common)
local EarthEpic = require(script.Parent.EarthEpic)
local Kit = require(script.Parent.Kit)

local EarthBomberRun = {}
EarthBomberRun.OwnSteps = true -- Fx/Dash routes cast here; the bombs come by SpellStep "drop"

EarthBomberRun.charge = BomberRun.charge

function EarthBomberRun.cast(data)
	BomberRun.cast(data)
	local el, spell = Common.element(data.spell)
	EarthEpic.onBody(data.caster, (spell.DashTime or 0.5) + 0.15, el, 1)
end

function EarthBomberRun.drop(data)
	BomberRun.drop(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	task.delay(data.fall or 0.35, function()
		local budget = Kit.budget.new(point, Kit.isMine(data.caster))
		EarthEpic.burst(point, Vector3.yAxis, el, 0.6, budget)
		EarthEpic.spikes(point, Vector3.yAxis, data.dir or Vector3.zAxis, 1, 1, el, budget, 0.9)
		EarthEpic.flash(data.victims, el)
	end)
end

EarthBomberRun.hit = EarthEpic.hit

return EarthBomberRun
