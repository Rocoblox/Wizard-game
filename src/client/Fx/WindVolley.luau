-- Gust Shower look (Epic batch 9, Wind + Volley). "Throw a fan of wind balls that arc down and burst on the spot you
-- aim at." Server: Forms/Rain Volley. Look: the Volley in Wind colours; each landing adds a gust.

local Common = require(script.Parent.Common)
local WindEpic = require(script.Parent.WindEpic)
local Kit = require(script.Parent.Kit)
local Volley = require(script.Parent.Volley)

local WindVolley = {}
WindVolley.OwnSteps = true

WindVolley.charge = Volley.charge
WindVolley.lob = Volley.lob

function WindVolley.land(data)
	Volley.land(data)
	if data.outcome == "blocked" then
		return
	end
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	WindEpic.burst(point, data.normal or Vector3.yAxis, el, 0.55, Kit.budget.new(point, Kit.isMine(data.caster)))
	WindEpic.flash(data.victims, el)
end

WindVolley.hit = WindEpic.hit

return WindVolley
