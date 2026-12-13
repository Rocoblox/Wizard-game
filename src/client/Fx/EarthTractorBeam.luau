-- Stone Tether look (Epic batch 7, Earth + Tractor Beam; Source "RightHand", pose "TractorBeam"). "A beam that grabs
-- your target and slowly drags them to you." Server: Forms/TractorBeam. Look: the Tractor Beam in Earth colours;
-- the held body drags dust and grit along the ground.

local Common = require(script.Parent.Common)
local EarthEpic = require(script.Parent.EarthEpic)
local TractorBeam = require(script.Parent.TractorBeam)

local EarthTractorBeam = {}
EarthTractorBeam.OwnSteps = true

local held: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

EarthTractorBeam.charge = TractorBeam.charge
EarthTractorBeam.miss = TractorBeam.miss

function EarthTractorBeam.latch(data)
	TractorBeam.latch(data)
	local el = Common.element(data.spell)
	held[key(data)] = EarthEpic.onBody(data.victim, (data.time or 2) + 0.2, el, 1)
end

function EarthTractorBeam.release(data)
	TractorBeam.release(data)
	local stop = held[key(data)]
	held[key(data)] = nil
	if stop then
		stop()
	end
end

EarthTractorBeam.hit = EarthEpic.hit

return EarthTractorBeam
