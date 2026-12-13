-- Wind Tether look (Epic batch 10, Wind + Tractor Beam). "A stream of wind grabs your target and slowly drags them to
-- you." Server: Forms/TractorBeam. Look: the Tractor Beam in Wind colours; wind ribbons whirl round the held body.

local Common = require(script.Parent.Common)
local WindEpic = require(script.Parent.WindEpic)
local TractorBeam = require(script.Parent.TractorBeam)

local WindTractorBeam = {}
WindTractorBeam.OwnSteps = true

local held: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

WindTractorBeam.charge = TractorBeam.charge
WindTractorBeam.miss = TractorBeam.miss

function WindTractorBeam.latch(data)
	TractorBeam.latch(data)
	local el = Common.element(data.spell)
	held[key(data)] = WindEpic.onBody(data.victim, (data.time or 2) + 0.2, el, 1)
end

function WindTractorBeam.release(data)
	TractorBeam.release(data)
	local stop = held[key(data)]
	held[key(data)] = nil
	if stop then
		stop()
	end
end

WindTractorBeam.hit = WindEpic.hit

return WindTractorBeam
