-- Ice Grapple look (Epic batch 5, Frost + Grapple = Dash + Frost + Hook; Source "RightHand", pose "Grapple"). "Throw
-- an ice hook, pull yourself to it and land in a burst of ice." Server: Forms/Grapple + option ArriveBlast. Look:
-- the Grapple in frost colours, frost mist streaming off the caster while pulled, an ice burst on landing.

local Common = require(script.Parent.Common)
local FrostEpic = require(script.Parent.FrostEpic)
local Grapple = require(script.Parent.Grapple)
local Kit = require(script.Parent.Kit)

local FrostGrapple = {}
FrostGrapple.OwnSteps = true

local pulled: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

FrostGrapple.charge = Grapple.charge

function FrostGrapple.cast(data)
	Grapple.cast(data)
	local el, spell = Common.element(data.spell)
	local g = spell.Grapple
	local dist = (data.anchor - data.origin).Magnitude
	pulled[key(data)] = FrostEpic.onBody(data.caster, dist / g.HookSpeed + g.MaxPullTime + 0.2, el, 1)
end

local function endPull(data)
	local stop = pulled[key(data)]
	pulled[key(data)] = nil
	if stop then
		stop()
	end
end

function FrostGrapple.arrive(data)
	Grapple.arrive(data)
	endPull(data)
	if data.blast then
		local el = Common.element(data.spell)
		local feet = data.point - Vector3.new(0, 3, 0)
		FrostEpic.burst(feet, Vector3.yAxis, el, data.blast / 7, Kit.budget.new(feet, Kit.isMine(data.caster)))
		FrostEpic.flash(data.victims, el)
	end
end

function FrostGrapple.release(data)
	Grapple.release(data)
	endPull(data)
end

FrostGrapple.hit = FrostEpic.hit

return FrostGrapple
