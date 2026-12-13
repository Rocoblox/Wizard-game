-- Wind Grapple look (Epic batch 10, Wind + Grapple). "Throw a hook of wind, pull yourself to it and land in a blast
-- of wind." Server: Forms/Grapple + ArriveBlast. Look: the Grapple in Wind colours, wind round you while pulled, a
-- gust and a whirlwind on landing.

local Common = require(script.Parent.Common)
local WindEpic = require(script.Parent.WindEpic)
local Grapple = require(script.Parent.Grapple)
local Kit = require(script.Parent.Kit)

local WindGrapple = {}
WindGrapple.OwnSteps = true

local pulled: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

WindGrapple.charge = Grapple.charge

function WindGrapple.cast(data)
	Grapple.cast(data)
	local el, spell = Common.element(data.spell)
	local g = spell.Grapple
	local dist = (data.anchor - data.origin).Magnitude
	pulled[key(data)] = WindEpic.onBody(data.caster, dist / g.HookSpeed + g.MaxPullTime + 0.2, el, 1)
end

local function endPull(data)
	local stop = pulled[key(data)]
	pulled[key(data)] = nil
	if stop then
		stop()
	end
end

function WindGrapple.arrive(data)
	Grapple.arrive(data)
	endPull(data)
	if data.blast then
		local el = Common.element(data.spell)
		local feet = data.point - Vector3.new(0, 3, 0)
		local budget = Kit.budget.new(feet, Kit.isMine(data.caster))
		WindEpic.burst(feet, Vector3.yAxis, el, data.blast / 7, budget)
		WindEpic.spikes(feet, Vector3.yAxis, Vector3.zAxis, 4, 1.1, el, budget, 1)
		WindEpic.flash(data.victims, el)
	end
end

function WindGrapple.release(data)
	Grapple.release(data)
	endPull(data)
end

WindGrapple.hit = WindEpic.hit

return WindGrapple
