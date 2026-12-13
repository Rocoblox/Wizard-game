-- Stone Grapple look (Epic batch 8, Earth + Grapple = Dash + Earth + Hook; Source "RightHand", pose "Grapple"). "Throw
-- a stone hook, pull yourself to it and land in a burst of rock." Server: Forms/Grapple + option ArriveBlast. Look:
-- the Grapple in Earth colours, dust and grit off the caster while pulled, a rock burst and stone spikes on landing.

local Common = require(script.Parent.Common)
local EarthEpic = require(script.Parent.EarthEpic)
local Grapple = require(script.Parent.Grapple)
local Kit = require(script.Parent.Kit)

local EarthGrapple = {}
EarthGrapple.OwnSteps = true

local pulled: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

EarthGrapple.charge = Grapple.charge

function EarthGrapple.cast(data)
	Grapple.cast(data)
	local el, spell = Common.element(data.spell)
	local g = spell.Grapple
	local dist = (data.anchor - data.origin).Magnitude
	pulled[key(data)] = EarthEpic.onBody(data.caster, dist / g.HookSpeed + g.MaxPullTime + 0.2, el, 1)
end

local function endPull(data)
	local stop = pulled[key(data)]
	pulled[key(data)] = nil
	if stop then
		stop()
	end
end

function EarthGrapple.arrive(data)
	Grapple.arrive(data)
	endPull(data)
	if data.blast then
		local el = Common.element(data.spell)
		local feet = data.point - Vector3.new(0, 3, 0)
		local budget = Kit.budget.new(feet, Kit.isMine(data.caster))
		EarthEpic.burst(feet, Vector3.yAxis, el, data.blast / 7, budget)
		EarthEpic.spikes(feet, Vector3.yAxis, Vector3.zAxis, 4, 1.1, el, budget, 1)
		EarthEpic.flash(data.victims, el)
	end
end

function EarthGrapple.release(data)
	Grapple.release(data)
	endPull(data)
end

EarthGrapple.hit = EarthEpic.hit

return EarthGrapple
