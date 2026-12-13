-- Spark Shower look (Epic batch 10, Lightning + Volley). "Throw a fan of lightning balls that arc down and strike the
-- spot you aim at." Server: Forms/Rain Volley. Look: the Volley in Lightning colours; each landing is a small
-- lightning strike.

local Common = require(script.Parent.Common)
local LightningEpic = require(script.Parent.LightningEpic)
local Kit = require(script.Parent.Kit)
local Volley = require(script.Parent.Volley)

local LightningVolley = {}
LightningVolley.OwnSteps = true

LightningVolley.charge = Volley.charge
LightningVolley.lob = Volley.lob

function LightningVolley.land(data)
	Volley.land(data)
	if data.outcome == "blocked" then
		return
	end
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	LightningEpic.burst(point, data.normal or Vector3.yAxis, el, 0.55, Kit.budget.new(point, Kit.isMine(data.caster)))
	LightningEpic.flash(data.victims, el)
end

LightningVolley.hit = LightningEpic.hit

return LightningVolley
