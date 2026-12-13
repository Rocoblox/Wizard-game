-- Holy Crush look (Epic batch 15: an old Legendary recipe slot, now an ordinary Epic, W-062). Renamed from the
-- approved EarthCrush (same steps, same server Form), drawn with this Element's Epic kit.

local Common = require(script.Parent.Common)
local Crush = require(script.Parent.Crush)
local LightEpic = require(script.Parent.LightEpic)
local Kit = require(script.Parent.Kit)

local LightCrush = {}
LightCrush.OwnSteps = true

LightCrush.charge = Crush.charge

function LightCrush.pull(data)
	Crush.pull(data)
	local el = Common.element(data.spell)
	if type(data.victims) == "table" then
		for _, v in ipairs(data.victims) do
			LightEpic.onBody(v, (data.time or 0.45) + 0.3, el, 0.8)
		end
	end
end

function LightCrush.slam(data)
	Crush.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	LightEpic.burst(point, n, el, 1.5, budget)
	LightEpic.spikes(point, n, Vector3.zAxis, 6, 1.2, el, budget, 1.1)
	LightEpic.flash(data.victims, el)
end

LightCrush.hit = LightEpic.hit

return LightCrush
