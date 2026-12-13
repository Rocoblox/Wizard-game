-- Ice Tether look (Epic batch 5, Frost + Tractor Beam = Beam + Frost + Hook; Source "BothHands", pose
-- "TractorBeam"). "Catch an enemy with a freezing beam and slowly drag them to you while they freeze." Server:
-- Forms/TractorBeam. Look: the Tractor Beam in frost colours; the held body frosts over (mist, glints, ice-blue).

local Common = require(script.Parent.Common)
local FrostEpic = require(script.Parent.FrostEpic)
local TractorBeam = require(script.Parent.TractorBeam)

local FrostTractorBeam = {}
FrostTractorBeam.OwnSteps = true

local held: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

FrostTractorBeam.charge = TractorBeam.charge
FrostTractorBeam.miss = TractorBeam.miss

function FrostTractorBeam.latch(data)
	TractorBeam.latch(data)
	local el = Common.element(data.spell)
	held[key(data)] = FrostEpic.onBody(data.victim, (data.time or 2) + 0.2, el, 1)
end

function FrostTractorBeam.release(data)
	TractorBeam.release(data)
	local stop = held[key(data)]
	held[key(data)] = nil
	if stop then
		stop()
	end
end

FrostTractorBeam.hit = FrostEpic.hit

return FrostTractorBeam
