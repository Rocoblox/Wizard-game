-- Light Tether look (Epic batch 11, Light + TractorBeam). Renamed from the approved EarthTractorBeam (same steps,
-- same server Form). Look: the base Technique in Light colours with bursts of holy light (white-hot star, a column of
-- light, white and gold rings, a flat flare of rays, gold sparkles), pillars of light from the sky where Earth had
-- stone spikes, gold sparkles rising off bodies (Fx/LightEpic).

local Common = require(script.Parent.Common)
local LightEpic = require(script.Parent.LightEpic)
local TractorBeam = require(script.Parent.TractorBeam)

local LightTractorBeam = {}
LightTractorBeam.OwnSteps = true

local held: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

LightTractorBeam.charge = TractorBeam.charge
LightTractorBeam.miss = TractorBeam.miss

function LightTractorBeam.latch(data)
	TractorBeam.latch(data)
	local el = Common.element(data.spell)
	held[key(data)] = LightEpic.onBody(data.victim, (data.time or 2) + 0.2, el, 1)
end

function LightTractorBeam.release(data)
	TractorBeam.release(data)
	local stop = held[key(data)]
	held[key(data)] = nil
	if stop then
		stop()
	end
end

LightTractorBeam.hit = LightEpic.hit

return LightTractorBeam
