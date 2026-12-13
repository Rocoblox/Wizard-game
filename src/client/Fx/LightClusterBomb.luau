-- Starburst Bomb look (Epic batch 11, Light + ClusterBomb). Renamed from the approved WindClusterBomb (Fx/LightArrow
-- shots, same steps, same server Form). Look: the base Technique in Light colours with bursts of holy light
-- (white-hot star, a column of light, white and gold rings, a flat flare of rays, gold sparkles), pillars of light
-- from the sky where Earth had stone spikes, gold sparkles rising off bodies (Fx/LightEpic).

local Common = require(script.Parent.Common)
local LightEpic = require(script.Parent.LightEpic)
local Kit = require(script.Parent.Kit)
local LightArrow = require(script.Parent.LightArrow)
local TechniqueFx = require(script.Parent.TechniqueFx)

local LightClusterBomb = {}
LightClusterBomb.OwnSteps = true

LightClusterBomb.charge = LightArrow.charge
LightClusterBomb.muzzle = LightArrow.muzzle
LightClusterBomb.make = LightArrow.make
LightClusterBomb.step = LightArrow.step
LightClusterBomb.stop = LightArrow.stop
LightClusterBomb.late = LightArrow.late

function LightClusterBomb.impact(data, el, entry)
	LightArrow.impact(data, el, entry)
	if data.outcome ~= "fizzle" then
		local point: Vector3 = data.point
		LightEpic.burst(point, data.normal or Vector3.yAxis, el, 1, Kit.budget.new(point, Kit.isMine(data.caster)))
	end
end

function LightClusterBomb.shots(data)
	local el, spell = Common.element(data.spell)
	local c = spell.Cluster
	TechniqueFx.flyShots(
		data,
		{ speed = c.Speed, range = c.Range, radius = 0.45, make = LightEpic.shotMaker(el, 0.55) }
	)
end

function LightClusterBomb.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, el.Secondary)
end

LightClusterBomb.hit = LightEpic.hit

return LightClusterBomb
