-- Flame Grapple look (Epic batch 3, Fire + Grapple = Dash + Fire + Hook; Source "RightHand", pose "Grapple").
-- "Throw a burning hook, pull yourself to it and land in a burst of fire." Server: Forms/Grapple with the option
-- ArriveBlast (a fire burst round the caster on landing). Effect: Burn. Shape word: HOOK.
-- Charge, throw, bite and pull are the Grapple look in fire colours (the claw on a tether of fire); on top, the
-- caster is wreathed in flame while being pulled. Arrive: the Grapple arrival, then Blazing Charge's fire blast
-- (ring of flame out to the blast's edge) where they land.

local Common = require(script.Parent.Common)
local FireEpic = require(script.Parent.FireEpic)
local FireRam = require(script.Parent.FireRam)
local Grapple = require(script.Parent.Grapple)

local FireGrapple = {}
FireGrapple.OwnSteps = true

local burning: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

FireGrapple.charge = Grapple.charge

function FireGrapple.cast(data)
	Grapple.cast(data)
	local el, spell = Common.element(data.spell)
	local g = spell.Grapple
	local dist = (data.anchor - data.origin).Magnitude
	local time = dist / g.HookSpeed + g.MaxPullTime + 0.2
	burning[key(data)] = FireEpic.onBody(data.caster, time, el, 1.2)
end

local function endFire(data)
	local stop = burning[key(data)]
	burning[key(data)] = nil
	if stop then
		stop()
	end
end

function FireGrapple.arrive(data)
	Grapple.arrive(data)
	endFire(data)
	if data.blast then
		FireRam.slam({
			caster = data.caster,
			spell = data.spell,
			seq = data.seq,
			point = data.point - Vector3.new(0, 3, 0),
			normal = Vector3.yAxis,
			radius = data.blast,
			victims = data.victims,
		})
	end
end

function FireGrapple.release(data)
	Grapple.release(data)
	endFire(data)
end

FireGrapple.hit = FireEpic.hit

return FireGrapple
