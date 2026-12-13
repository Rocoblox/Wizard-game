-- Water Bomb look (Epic batch 8, Water + Mortar). "Lob a heavy ball of water that splashes down and leaves a puddle
-- that keeps you soaked." Server: Forms/Lob + Crater (Soaked). Look: the Mortar in Water colours; the landing adds a
-- big splash and a puddle for the Crater's life.

local Common = require(script.Parent.Common)
local WaterEpic = require(script.Parent.WaterEpic)
local Kit = require(script.Parent.Kit)
local Mortar = require(script.Parent.Mortar)

local WaterMortar = {}
WaterMortar.OwnSteps = true

WaterMortar.charge = Mortar.charge
WaterMortar.lob = Mortar.lob

function WaterMortar.land(data)
	Mortar.land(data)
	if data.outcome == "blocked" then
		return
	end
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	WaterEpic.burst(point, normal, el, 1.3, Kit.budget.new(point, Kit.isMine(data.caster)))
	if spell.Crater then
		WaterEpic.patch(point, el, spell.Crater)
	end
	WaterEpic.flash(data.victims, el)
end

WaterMortar.hit = WaterEpic.hit

return WaterMortar
