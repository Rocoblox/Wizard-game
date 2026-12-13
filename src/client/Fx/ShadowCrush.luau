-- Void Crush look (Epic batch 12, Shadow + Crush). Renamed from the approved WaterCrush (same steps, same server
-- Form). Look: the base Technique in Shadow colours with Fx/ShadowEpic: bursts of darkness with torn void rifts and
-- shards, columns of darkness erupting, pools of shadow that keep blinding (Crater), dark wisps off bodies.

local Common = require(script.Parent.Common)
local Crush = require(script.Parent.Crush)
local ShadowEpic = require(script.Parent.ShadowEpic)
local Kit = require(script.Parent.Kit)

local ShadowCrush = {}
ShadowCrush.OwnSteps = true

ShadowCrush.charge = Crush.charge

function ShadowCrush.pull(data)
	Crush.pull(data)
	local el = Common.element(data.spell)
	if type(data.victims) == "table" then
		for _, v in ipairs(data.victims) do
			ShadowEpic.onBody(v, (data.time or 0.45) + 0.3, el, 0.8)
		end
	end
end

function ShadowCrush.slam(data)
	Crush.slam(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	ShadowEpic.burst(point, data.normal or Vector3.yAxis, el, 1.5, Kit.budget.new(point, Kit.isMine(data.caster)))
	if spell.Crater then
		ShadowEpic.patch(point, el, spell.Crater)
	end
	ShadowEpic.flash(data.victims, el)
end

ShadowCrush.hit = ShadowEpic.hit

return ShadowCrush
