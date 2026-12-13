-- Thunder Grapple look (Epic batch 11, Lightning + Grapple). Renamed from the approved EarthGrapple (same steps, same
-- server Form). Look: the base Technique in Lightning colours with lightning strikes (spark, forks over the ground,
-- jagged shock ring, scorch), bolts from the sky where Earth had stone spikes, current crawling over hit bodies
-- (Fx/LightningEpic).

local Common = require(script.Parent.Common)
local LightningEpic = require(script.Parent.LightningEpic)
local Grapple = require(script.Parent.Grapple)
local Kit = require(script.Parent.Kit)

local LightningGrapple = {}
LightningGrapple.OwnSteps = true

local pulled: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

LightningGrapple.charge = Grapple.charge

function LightningGrapple.cast(data)
	Grapple.cast(data)
	local el, spell = Common.element(data.spell)
	local g = spell.Grapple
	local dist = (data.anchor - data.origin).Magnitude
	pulled[key(data)] = LightningEpic.onBody(data.caster, dist / g.HookSpeed + g.MaxPullTime + 0.2, el, 1)
end

local function endPull(data)
	local stop = pulled[key(data)]
	pulled[key(data)] = nil
	if stop then
		stop()
	end
end

function LightningGrapple.arrive(data)
	Grapple.arrive(data)
	endPull(data)
	if data.blast then
		local el = Common.element(data.spell)
		local feet = data.point - Vector3.new(0, 3, 0)
		local budget = Kit.budget.new(feet, Kit.isMine(data.caster))
		LightningEpic.burst(feet, Vector3.yAxis, el, data.blast / 7, budget)
		LightningEpic.spikes(feet, Vector3.yAxis, Vector3.zAxis, 4, 1.1, el, budget, 1)
		LightningEpic.flash(data.victims, el)
	end
end

function LightningGrapple.release(data)
	Grapple.release(data)
	endPull(data)
end

LightningGrapple.hit = LightningEpic.hit

return LightningGrapple
