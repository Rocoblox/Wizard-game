-- Water Vortex look (Epic batch 15: an old Legendary recipe slot, now an ordinary Epic, W-062). Renamed from the
-- approved LightVortex (same steps, same server Form), drawn with this Element's Epic kit.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Vortex = require(script.Parent.Vortex)
local WaterEpic = require(script.Parent.WaterEpic)

local WaterVortex = {}
WaterVortex.OwnSteps = true

WaterVortex.charge = Vortex.charge
WaterVortex.fire = Vortex.fire

function WaterVortex.hold(data)
	Vortex.hold(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local time: number = data.time or 2.5
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	WaterEpic.burst(point, Vector3.yAxis, el, 0.7, budget)
	WaterEpic.spikes(point, Vector3.yAxis, Vector3.zAxis, 3, 1.2, el, budget, time)
end

WaterVortex["end"] = function(data)
	Vortex["end"](data)
	if data.blocked then
		return
	end
	local el, spell = Common.element(data.spell)
	local feet, n = WaterEpic.ground(data.point)
	WaterEpic.burst(feet, n, el, 1.3, Kit.budget.new(feet, Kit.isMine(data.caster)))
	if spell.Crater and WaterEpic.patch then
		WaterEpic.patch(feet, el, spell.Crater)
	end
end

WaterVortex.hit = WaterEpic.hit

return WaterVortex
