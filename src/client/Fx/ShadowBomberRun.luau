-- Shadow Bomb Run look (Epic batch 12, Shadow + BomberRun). Renamed from the approved WaterBomberRun (same steps,
-- same server Form). Look: the base Technique in Shadow colours with Fx/ShadowEpic: bursts of darkness with torn void
-- rifts and shards, columns of darkness erupting, pools of shadow that keep blinding (Crater), dark wisps off bodies.

local BomberRun = require(script.Parent.BomberRun)
local Common = require(script.Parent.Common)
local ShadowEpic = require(script.Parent.ShadowEpic)
local Kit = require(script.Parent.Kit)

local ShadowBomberRun = {}
ShadowBomberRun.OwnSteps = true -- Fx/Dash routes cast here; the bombs come by SpellStep "drop"

ShadowBomberRun.charge = BomberRun.charge

function ShadowBomberRun.cast(data)
	BomberRun.cast(data)
	local el, spell = Common.element(data.spell)
	ShadowEpic.onBody(data.caster, (spell.DashTime or 0.5) + 0.15, el, 1)
end

function ShadowBomberRun.drop(data)
	BomberRun.drop(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	task.delay(data.fall or 0.35, function()
		local budget = Kit.budget.new(point, Kit.isMine(data.caster))
		ShadowEpic.burst(point, Vector3.yAxis, el, 0.6, budget)
		if spell.Crater then
			ShadowEpic.patch(point, el, spell.Crater)
		end
		ShadowEpic.spikes(point, Vector3.yAxis, data.dir or Vector3.zAxis, 1, 1, el, budget, 0.9)
		ShadowEpic.flash(data.victims, el)
	end)
end

ShadowBomberRun.hit = ShadowEpic.hit

return ShadowBomberRun
