-- Ice Crush look (Epic batch 5, Frost + Crush = Frost + Hook + Push; Source "BothHands", pose "Crush"). "Pull
-- everyone nearby in with chains of ice, then slam the ground and freeze it so it slows." Server: Forms/Crush +
-- option Crater (Slow). Look: the Crush in frost colours, the pulled bodies frosting over; the slam is the Crush slam
-- plus a big ice burst and a frozen patch.

local Common = require(script.Parent.Common)
local Crush = require(script.Parent.Crush)
local FrostEpic = require(script.Parent.FrostEpic)
local Kit = require(script.Parent.Kit)

local FrostCrush = {}
FrostCrush.OwnSteps = true

FrostCrush.charge = Crush.charge

function FrostCrush.pull(data)
	Crush.pull(data)
	local el = Common.element(data.spell)
	if type(data.victims) == "table" then
		for _, v in ipairs(data.victims) do
			FrostEpic.onBody(v, (data.time or 0.45) + 0.3, el, 0.8)
		end
	end
end

function FrostCrush.slam(data)
	Crush.slam(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	FrostEpic.burst(point, data.normal or Vector3.yAxis, el, 1.5, Kit.budget.new(point, Kit.isMine(data.caster)))
	if spell.Crater then
		FrostEpic.patch(point, el, spell.Crater)
	end
	FrostEpic.flash(data.victims, el)
end

FrostCrush.hit = FrostEpic.hit

return FrostCrush
