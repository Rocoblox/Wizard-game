-- Thunder Bomb Run look (Epic batch 11, Lightning + BomberRun). Renamed from the approved EarthBomberRun (same steps,
-- same server Form). Look: the base Technique in Lightning colours with lightning strikes (spark, forks over the
-- ground, jagged shock ring, scorch), bolts from the sky where Earth had stone spikes, current crawling over hit
-- bodies (Fx/LightningEpic).

local BomberRun = require(script.Parent.BomberRun)
local Common = require(script.Parent.Common)
local LightningEpic = require(script.Parent.LightningEpic)
local Kit = require(script.Parent.Kit)

local LightningBomberRun = {}
LightningBomberRun.OwnSteps = true -- Fx/Dash routes cast here; the bombs come by SpellStep "drop"

LightningBomberRun.charge = BomberRun.charge

function LightningBomberRun.cast(data)
	BomberRun.cast(data)
	local el, spell = Common.element(data.spell)
	LightningEpic.onBody(data.caster, (spell.DashTime or 0.5) + 0.15, el, 1)
end

function LightningBomberRun.drop(data)
	BomberRun.drop(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	task.delay(data.fall or 0.35, function()
		local budget = Kit.budget.new(point, Kit.isMine(data.caster))
		LightningEpic.burst(point, Vector3.yAxis, el, 0.6, budget)
		LightningEpic.spikes(point, Vector3.yAxis, data.dir or Vector3.zAxis, 1, 1, el, budget, 0.9)
		LightningEpic.flash(data.victims, el)
	end)
end

LightningBomberRun.hit = LightningEpic.hit

return LightningBomberRun
