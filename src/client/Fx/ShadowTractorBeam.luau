-- Shadow Tether look (Epic batch 12, Shadow + TractorBeam). Renamed from the approved WaterTractorBeam (same steps,
-- same server Form). Look: the base Technique in Shadow colours with Fx/ShadowEpic: bursts of darkness with torn void
-- rifts and shards, columns of darkness erupting, pools of shadow that keep blinding (Crater), dark wisps off bodies.

local Common = require(script.Parent.Common)
local ShadowEpic = require(script.Parent.ShadowEpic)
local TractorBeam = require(script.Parent.TractorBeam)

local ShadowTractorBeam = {}
ShadowTractorBeam.OwnSteps = true

local held: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

ShadowTractorBeam.charge = TractorBeam.charge
ShadowTractorBeam.miss = TractorBeam.miss

function ShadowTractorBeam.latch(data)
	TractorBeam.latch(data)
	local el = Common.element(data.spell)
	held[key(data)] = ShadowEpic.onBody(data.victim, (data.time or 2) + 0.2, el, 1)
end

function ShadowTractorBeam.release(data)
	TractorBeam.release(data)
	local stop = held[key(data)]
	held[key(data)] = nil
	if stop then
		stop()
	end
end

ShadowTractorBeam.hit = ShadowEpic.hit

return ShadowTractorBeam
