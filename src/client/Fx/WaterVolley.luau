-- Splash Shower look (Epic batch 8, Water + Volley). "Throw a fan of water balls that arc down and splash on the spot
-- you aim at." Server: Forms/Rain Volley. Look: the Volley in Water colours; each landing adds a splash.

local Common = require(script.Parent.Common)
local WaterEpic = require(script.Parent.WaterEpic)
local Kit = require(script.Parent.Kit)
local Volley = require(script.Parent.Volley)

local WaterVolley = {}
WaterVolley.OwnSteps = true

WaterVolley.charge = Volley.charge
WaterVolley.lob = Volley.lob

function WaterVolley.land(data)
	Volley.land(data)
	if data.outcome == "blocked" then
		return
	end
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	WaterEpic.burst(point, data.normal or Vector3.yAxis, el, 0.55, Kit.budget.new(point, Kit.isMine(data.caster)))
	WaterEpic.flash(data.victims, el)
end

WaterVolley.hit = WaterEpic.hit

return WaterVolley
