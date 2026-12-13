-- Holy Bomb Run look (Epic batch 12, Light + BomberRun). Renamed from the approved EarthBomberRun (same steps, same
-- server Form). Look: the base Technique in Light colours with Fx/LightEpic: bursts of holy light, pillars of light
-- from the sky, gold sparkles off bodies.

local BomberRun = require(script.Parent.BomberRun)
local Common = require(script.Parent.Common)
local LightEpic = require(script.Parent.LightEpic)
local Kit = require(script.Parent.Kit)

local LightBomberRun = {}
LightBomberRun.OwnSteps = true -- Fx/Dash routes cast here; the bombs come by SpellStep "drop"

LightBomberRun.charge = BomberRun.charge

function LightBomberRun.cast(data)
	BomberRun.cast(data)
	local el, spell = Common.element(data.spell)
	LightEpic.onBody(data.caster, (spell.DashTime or 0.5) + 0.15, el, 1)
end

function LightBomberRun.drop(data)
	BomberRun.drop(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	task.delay(data.fall or 0.35, function()
		local budget = Kit.budget.new(point, Kit.isMine(data.caster))
		LightEpic.burst(point, Vector3.yAxis, el, 0.6, budget)
		LightEpic.spikes(point, Vector3.yAxis, data.dir or Vector3.zAxis, 1, 1, el, budget, 0.9)
		LightEpic.flash(data.victims, el)
	end)
end

LightBomberRun.hit = LightEpic.hit

return LightBomberRun
