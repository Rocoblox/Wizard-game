-- Holy Charge look (Epic batch 11, Light + Ram). Renamed from the approved EarthRam (same steps, same server Form).
-- Look: the base Technique in Light colours with bursts of holy light (white-hot star, a column of light, white and
-- gold rings, a flat flare of rays, gold sparkles), pillars of light from the sky where Earth had stone spikes, gold
-- sparkles rising off bodies (Fx/LightEpic).

local Common = require(script.Parent.Common)
local LightEpic = require(script.Parent.LightEpic)
local Kit = require(script.Parent.Kit)
local Ram = require(script.Parent.Ram)

local LightRam = {}
LightRam.OwnSteps = true -- Fx/Dash routes cast here; the slam and the spikes come by SpellStep

LightRam.charge = Ram.charge

function LightRam.cast(data)
	Ram.cast(data)
	local el, spell = Common.element(data.spell)
	LightEpic.onBody(data.caster, (spell.DashTime or 0.4) + 0.15, el, 1)
end

function LightRam.slam(data)
	Ram.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	LightEpic.burst(point, normal, el, (data.radius or 10) / 7, Kit.budget.new(point, Kit.isMine(data.caster)))
	LightEpic.flash(data.victims, el)
end

LightRam.spikes = LightEpic.row
LightRam.hit = LightEpic.hit

return LightRam
