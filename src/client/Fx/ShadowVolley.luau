-- Shadow Shower look (Epic batch 12, Shadow + Volley). Renamed from the approved WaterVolley (same steps, same server
-- Form). Look: the base Technique in Shadow colours with Fx/ShadowEpic: bursts of darkness with torn void rifts and
-- shards, columns of darkness erupting, pools of shadow that keep blinding (Crater), dark wisps off bodies.

local Common = require(script.Parent.Common)
local ShadowEpic = require(script.Parent.ShadowEpic)
local Kit = require(script.Parent.Kit)
local Volley = require(script.Parent.Volley)

local ShadowVolley = {}
ShadowVolley.OwnSteps = true

ShadowVolley.charge = Volley.charge
ShadowVolley.lob = Volley.lob

function ShadowVolley.land(data)
	Volley.land(data)
	if data.outcome == "blocked" then
		return
	end
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	ShadowEpic.burst(point, data.normal or Vector3.yAxis, el, 0.55, Kit.budget.new(point, Kit.isMine(data.caster)))
	ShadowEpic.flash(data.victims, el)
end

ShadowVolley.hit = ShadowEpic.hit

return ShadowVolley
