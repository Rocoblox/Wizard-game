-- Falling Void look (Epic batch 12, Shadow + GiantDrop). Renamed from the approved WaterGiantDrop (same steps, same
-- server Form). Look: the base Technique in Shadow colours with Fx/ShadowEpic: bursts of darkness with torn void
-- rifts and shards, columns of darkness erupting, pools of shadow that keep blinding (Crater), dark wisps off bodies.

local Common = require(script.Parent.Common)
local GiantDrop = require(script.Parent.GiantDrop)
local Kit = require(script.Parent.Kit)
local ShadowEpic = require(script.Parent.ShadowEpic)

local ShadowGiantDrop = {}
ShadowGiantDrop.OwnSteps = true

ShadowGiantDrop.charge = GiantDrop.charge
ShadowGiantDrop.warn = GiantDrop.warn

function ShadowGiantDrop.impact(data)
	GiantDrop.impact(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local up: Vector3 = data.normal or Vector3.yAxis
	local radius: number = data.radius or 14
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	ShadowEpic.burst(point, up, el, radius / 6, budget)
	local n = if budget.lod > 0.5 then 6 else 3
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + math.random() * 0.4
		local at = point + Vector3.new(math.cos(a), 0, math.sin(a)) * radius * 0.55
		task.delay(0.08 + i * 0.03, function()
			ShadowEpic.spikes(at, up, Vector3.zAxis, 3, 1.2, el, budget, 0.6)
		end)
	end
	if spell.Crater then
		ShadowEpic.patch(point, el, spell.Crater)
	end
	Common.shake(0.5, 0.35, point, 80)
	ShadowEpic.flash(data.victims, el)
end

ShadowGiantDrop.hit = ShadowEpic.hit

return ShadowGiantDrop
