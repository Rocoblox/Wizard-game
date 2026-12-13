-- Water Tether look (Epic batch 8, Water + TractorBeam). "A stream of water grabs your target and slowly drags them
-- to you." Server: Forms/TractorBeam. Look: the Tractor Beam in Water colours; the held body drips and sprays
-- water.

local Common = require(script.Parent.Common)
local WaterEpic = require(script.Parent.WaterEpic)
local TractorBeam = require(script.Parent.TractorBeam)

local WaterTractorBeam = {}
WaterTractorBeam.OwnSteps = true

local held: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

WaterTractorBeam.charge = TractorBeam.charge
WaterTractorBeam.miss = TractorBeam.miss

function WaterTractorBeam.latch(data)
	TractorBeam.latch(data)
	local el = Common.element(data.spell)
	held[key(data)] = WaterEpic.onBody(data.victim, (data.time or 2) + 0.2, el, 1)
end

function WaterTractorBeam.release(data)
	TractorBeam.release(data)
	local stop = held[key(data)]
	held[key(data)] = nil
	if stop then
		stop()
	end
end

WaterTractorBeam.hit = WaterEpic.hit

return WaterTractorBeam
