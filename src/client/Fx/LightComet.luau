-- Holy Dash look (Epic batch 11, Light + Comet). Renamed from the approved EarthComet (same steps, same server Form).
-- Look: the base Technique in Light colours with bursts of holy light (white-hot star, a column of light, white and
-- gold rings, a flat flare of rays, gold sparkles), pillars of light from the sky where Earth had stone spikes, gold
-- sparkles rising off bodies (Fx/LightEpic).

local Comet = require(script.Parent.Comet)
local Common = require(script.Parent.Common)
local LightEpic = require(script.Parent.LightEpic)
local Kit = require(script.Parent.Kit)

local LightComet = {}
LightComet.OwnSteps = true

LightComet.charge = Comet.charge

function LightComet.cast(data)
	Comet.cast(data)
	local el, spell = Common.element(data.spell)
	LightEpic.onBody(data.caster, (spell.DashTime or 0.4) + 0.15, el, 1.3)
end

function LightComet.blast(data)
	Comet.blast(data)
	local el = Common.element(data.spell)
	local at: Vector3 = data.ground or data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(at, Kit.isMine(data.caster))
	LightEpic.burst(at, n, el, 1.5, budget)
	LightEpic.spikes(at, n, Vector3.zAxis, 5, 1.2, el, budget, 1.1)
	LightEpic.flash(data.victims, el)
end

LightComet.hit = LightEpic.hit

return LightComet
