-- Holy Bomb look (Epic batch 11, Light + Mortar). Renamed from the approved EarthMortar (same steps, same server
-- Form). Look: the base Technique in Light colours with bursts of holy light (white-hot star, a column of light,
-- white and gold rings, a flat flare of rays, gold sparkles), pillars of light from the sky where Earth had stone
-- spikes, gold sparkles rising off bodies (Fx/LightEpic).

local Common = require(script.Parent.Common)
local LightEpic = require(script.Parent.LightEpic)
local Kit = require(script.Parent.Kit)
local Mortar = require(script.Parent.Mortar)

local LightMortar = {}
LightMortar.OwnSteps = true

LightMortar.charge = Mortar.charge
LightMortar.lob = Mortar.lob

function LightMortar.land(data)
	Mortar.land(data)
	if data.outcome == "blocked" then
		return
	end
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	LightEpic.burst(point, normal, el, 1.3, budget)
	LightEpic.spikes(point, normal, Vector3.zAxis, 4, 1, el, budget, 1)
	LightEpic.flash(data.victims, el)
end

LightMortar.hit = LightEpic.hit

return LightMortar
