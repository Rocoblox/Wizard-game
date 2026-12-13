-- Flame Tether look (Epic batch 3, Fire + Tractor Beam = Beam + Fire + Hook; Source "BothHands", pose
-- "TractorBeam"). "Catch an enemy with a beam of fire and slowly drag them to you while they burn." Server:
-- Forms/TractorBeam. Effect: Burn. Shape word: TETHER.
-- Charge, miss, latch and release are the Tractor Beam look in fire colours (the beam from both palms, rings sliding
-- along it toward the hands, a cage turning round the held body); on top, the held body burns (flames and embers
-- clinging to it) until it is let go.

local Common = require(script.Parent.Common)
local FireEpic = require(script.Parent.FireEpic)
local TractorBeam = require(script.Parent.TractorBeam)

local FireTractorBeam = {}
FireTractorBeam.OwnSteps = true

local burning: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

FireTractorBeam.charge = TractorBeam.charge
FireTractorBeam.miss = TractorBeam.miss

function FireTractorBeam.latch(data)
	TractorBeam.latch(data)
	local el = Common.element(data.spell)
	local old = burning[key(data)]
	if old then
		old()
	end
	burning[key(data)] = FireEpic.onBody(data.victim, (data.time or 2) + 0.2, el, 1)
	Common.sound("FlameCast", data.caster and data.caster:GetPivot().Position or Vector3.zero)
end

function FireTractorBeam.release(data)
	TractorBeam.release(data)
	local stop = burning[key(data)]
	burning[key(data)] = nil
	if stop then
		stop()
	end
end

FireTractorBeam.hit = FireEpic.hit

return FireTractorBeam
