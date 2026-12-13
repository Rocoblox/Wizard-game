-- Shadow Bomb look (Epic batch 12, Shadow + Mortar). Renamed from the approved WaterMortar (same steps, same server
-- Form). Look: the base Technique in Shadow colours with Fx/ShadowEpic: bursts of darkness with torn void rifts and
-- shards, columns of darkness erupting, pools of shadow that keep blinding (Crater), dark wisps off bodies.

local Common = require(script.Parent.Common)
local ShadowEpic = require(script.Parent.ShadowEpic)
local Kit = require(script.Parent.Kit)
local Mortar = require(script.Parent.Mortar)

local ShadowMortar = {}
ShadowMortar.OwnSteps = true

ShadowMortar.charge = Mortar.charge
ShadowMortar.lob = Mortar.lob

function ShadowMortar.land(data)
	Mortar.land(data)
	if data.outcome == "blocked" then
		return
	end
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	ShadowEpic.burst(point, normal, el, 1.3, Kit.budget.new(point, Kit.isMine(data.caster)))
	if spell.Crater then
		ShadowEpic.patch(point, el, spell.Crater)
	end
	ShadowEpic.flash(data.victims, el)
end

ShadowMortar.hit = ShadowEpic.hit

return ShadowMortar
