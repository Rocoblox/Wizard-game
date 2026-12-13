-- Rock Shower look (Epic batch 7, Earth + Volley; Source "RightHand", pose "Volley"). "Throw a fan of rocks that arc
-- down on the spot you aim at." Server: Forms/Rain Volley. Look: the Volley in Earth colours; each landing adds a
-- small rock burst.

local Common = require(script.Parent.Common)
local EarthEpic = require(script.Parent.EarthEpic)
local Kit = require(script.Parent.Kit)
local Volley = require(script.Parent.Volley)

local EarthVolley = {}
EarthVolley.OwnSteps = true

EarthVolley.charge = Volley.charge
EarthVolley.lob = Volley.lob

function EarthVolley.land(data)
	Volley.land(data)
	if data.outcome == "blocked" then
		return
	end
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	EarthEpic.burst(point, data.normal or Vector3.yAxis, el, 0.55, Kit.budget.new(point, Kit.isMine(data.caster)))
	EarthEpic.flash(data.victims, el)
end

EarthVolley.hit = EarthEpic.hit

return EarthVolley
