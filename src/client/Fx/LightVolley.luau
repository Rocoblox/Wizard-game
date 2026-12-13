-- Star Shower look (Epic batch 11, Light + Volley). Renamed from the approved EarthVolley (same steps, same server
-- Form). Look: the base Technique in Light colours with bursts of holy light (white-hot star, a column of light,
-- white and gold rings, a flat flare of rays, gold sparkles), pillars of light from the sky where Earth had stone
-- spikes, gold sparkles rising off bodies (Fx/LightEpic).

local Common = require(script.Parent.Common)
local LightEpic = require(script.Parent.LightEpic)
local Kit = require(script.Parent.Kit)
local Volley = require(script.Parent.Volley)

local LightVolley = {}
LightVolley.OwnSteps = true

LightVolley.charge = Volley.charge
LightVolley.lob = Volley.lob

function LightVolley.land(data)
	Volley.land(data)
	if data.outcome == "blocked" then
		return
	end
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	LightEpic.burst(point, data.normal or Vector3.yAxis, el, 0.55, Kit.budget.new(point, Kit.isMine(data.caster)))
	LightEpic.flash(data.victims, el)
end

LightVolley.hit = LightEpic.hit

return LightVolley
