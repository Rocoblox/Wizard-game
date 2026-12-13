-- Light Grapple look (Epic batch 12, Light + Grapple). Renamed from the approved EarthGrapple (same steps, same
-- server Form). Look: the base Technique in Light colours with Fx/LightEpic: bursts of holy light, pillars of light
-- from the sky, gold sparkles off bodies.

local Common = require(script.Parent.Common)
local LightEpic = require(script.Parent.LightEpic)
local Grapple = require(script.Parent.Grapple)
local Kit = require(script.Parent.Kit)

local LightGrapple = {}
LightGrapple.OwnSteps = true

local pulled: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

LightGrapple.charge = Grapple.charge

function LightGrapple.cast(data)
	Grapple.cast(data)
	local el, spell = Common.element(data.spell)
	local g = spell.Grapple
	local dist = (data.anchor - data.origin).Magnitude
	pulled[key(data)] = LightEpic.onBody(data.caster, dist / g.HookSpeed + g.MaxPullTime + 0.2, el, 1)
end

local function endPull(data)
	local stop = pulled[key(data)]
	pulled[key(data)] = nil
	if stop then
		stop()
	end
end

function LightGrapple.arrive(data)
	Grapple.arrive(data)
	endPull(data)
	if data.blast then
		local el = Common.element(data.spell)
		local feet = data.point - Vector3.new(0, 3, 0)
		local budget = Kit.budget.new(feet, Kit.isMine(data.caster))
		LightEpic.burst(feet, Vector3.yAxis, el, data.blast / 7, budget)
		LightEpic.spikes(feet, Vector3.yAxis, Vector3.zAxis, 4, 1.1, el, budget, 1)
		LightEpic.flash(data.victims, el)
	end
end

function LightGrapple.release(data)
	Grapple.release(data)
	endPull(data)
end

LightGrapple.hit = LightEpic.hit

return LightGrapple
