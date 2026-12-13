-- Water Grapple look (Epic batch 9, Water + Grapple). "Throw a water hook, pull yourself to it and land in a big
-- splash." Server: Forms/Grapple + ArriveBlast. Look: the Grapple in Water colours, water streaming off you while
-- pulled, a splash and spouts on landing.

local Common = require(script.Parent.Common)
local WaterEpic = require(script.Parent.WaterEpic)
local Grapple = require(script.Parent.Grapple)
local Kit = require(script.Parent.Kit)

local WaterGrapple = {}
WaterGrapple.OwnSteps = true

local pulled: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

WaterGrapple.charge = Grapple.charge

function WaterGrapple.cast(data)
	Grapple.cast(data)
	local el, spell = Common.element(data.spell)
	local g = spell.Grapple
	local dist = (data.anchor - data.origin).Magnitude
	pulled[key(data)] = WaterEpic.onBody(data.caster, dist / g.HookSpeed + g.MaxPullTime + 0.2, el, 1)
end

local function endPull(data)
	local stop = pulled[key(data)]
	pulled[key(data)] = nil
	if stop then
		stop()
	end
end

function WaterGrapple.arrive(data)
	Grapple.arrive(data)
	endPull(data)
	if data.blast then
		local el = Common.element(data.spell)
		local feet = data.point - Vector3.new(0, 3, 0)
		local budget = Kit.budget.new(feet, Kit.isMine(data.caster))
		WaterEpic.burst(feet, Vector3.yAxis, el, data.blast / 7, budget)
		WaterEpic.spikes(feet, Vector3.yAxis, Vector3.zAxis, 4, 1.1, el, budget, 1)
		WaterEpic.flash(data.victims, el)
	end
end

function WaterGrapple.release(data)
	Grapple.release(data)
	endPull(data)
end

WaterGrapple.hit = WaterEpic.hit

return WaterGrapple
