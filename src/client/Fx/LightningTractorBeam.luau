-- Thunder Tether look (Epic batch 11, Lightning + TractorBeam). Renamed from the approved EarthTractorBeam (same
-- steps, same server Form). Look: the base Technique in Lightning colours with lightning strikes (spark, forks over
-- the ground, jagged shock ring, scorch), bolts from the sky where Earth had stone spikes, current crawling over hit
-- bodies (Fx/LightningEpic).

local Common = require(script.Parent.Common)
local LightningEpic = require(script.Parent.LightningEpic)
local TractorBeam = require(script.Parent.TractorBeam)

local LightningTractorBeam = {}
LightningTractorBeam.OwnSteps = true

local held: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

LightningTractorBeam.charge = TractorBeam.charge
LightningTractorBeam.miss = TractorBeam.miss

function LightningTractorBeam.latch(data)
	TractorBeam.latch(data)
	local el = Common.element(data.spell)
	held[key(data)] = LightningEpic.onBody(data.victim, (data.time or 2) + 0.2, el, 1)
end

function LightningTractorBeam.release(data)
	TractorBeam.release(data)
	local stop = held[key(data)]
	held[key(data)] = nil
	if stop then
		stop()
	end
end

LightningTractorBeam.hit = LightningEpic.hit

return LightningTractorBeam
