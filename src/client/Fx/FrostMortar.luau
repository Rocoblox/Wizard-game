-- Ice Mortar look (Epic batch 4, Frost + Mortar = Frost + Push + Strike; Source "BothHands", pose "Mortar"). "Lob a
-- heavy ball of ice that smashes into the ground and leaves a patch of ice that slows." Server: Forms/Lob + option
-- Crater (TickEffect Slow). Look: the Mortar's shell and arc in frost colours; the landing is the Mortar blast plus
-- an ice burst (chunks of ice, frost mist, a white flash on the ground) and a frozen patch for the Crater's life.

local Common = require(script.Parent.Common)
local FrostEpic = require(script.Parent.FrostEpic)
local Kit = require(script.Parent.Kit)
local Mortar = require(script.Parent.Mortar)

local FrostMortar = {}
FrostMortar.OwnSteps = true

FrostMortar.charge = Mortar.charge
FrostMortar.lob = Mortar.lob

function FrostMortar.land(data)
	Mortar.land(data)
	if data.outcome == "blocked" then
		return
	end
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	FrostEpic.burst(point, normal, el, 1.3, Kit.budget.new(point, Kit.isMine(data.caster)))
	if spell.Crater then
		FrostEpic.patch(point, el, spell.Crater)
	end
	FrostEpic.flash(data.victims, el)
end

FrostMortar.hit = FrostEpic.hit

return FrostMortar
