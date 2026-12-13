-- Boulder Mortar look (Epic batch 7, Earth + Mortar = Earth + Push + Strike; Source "BothHands", pose "Mortar").
-- "Lob a heavy boulder that smashes into the ground and throws everyone near it into the air." Server: Forms/Lob
-- (Effect Launch). Look: the Mortar's shell and arc in Earth colours; the landing is the Mortar blast plus a rock
-- burst (rocks flying, dust rolling out, cracks) and stone spikes punching up round the spot.

local Common = require(script.Parent.Common)
local EarthEpic = require(script.Parent.EarthEpic)
local Kit = require(script.Parent.Kit)
local Mortar = require(script.Parent.Mortar)

local EarthMortar = {}
EarthMortar.OwnSteps = true

EarthMortar.charge = Mortar.charge
EarthMortar.lob = Mortar.lob

function EarthMortar.land(data)
	Mortar.land(data)
	if data.outcome == "blocked" then
		return
	end
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	EarthEpic.burst(point, normal, el, 1.3, budget)
	EarthEpic.spikes(point, normal, Vector3.zAxis, 4, 1, el, budget, 1)
	EarthEpic.flash(data.victims, el)
end

EarthMortar.hit = EarthEpic.hit

return EarthMortar
