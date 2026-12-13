-- Gust Bomb look (Epic batch 9, Wind + Cluster Bomb; Source "RightHand"). "Throw a ball of wind that bursts into wind
-- blades flying outward." Server: Forms/Bolt Explode + Cluster. Look: Air Blast's shot; a gust where it bursts, then
-- wind blades fly out (WindEpic.shotMaker).

local Common = require(script.Parent.Common)
local WindEpic = require(script.Parent.WindEpic)
local Kit = require(script.Parent.Kit)
local AirBlast = require(script.Parent.AirBlast)
local TechniqueFx = require(script.Parent.TechniqueFx)

local WindClusterBomb = {}
WindClusterBomb.OwnSteps = true

WindClusterBomb.charge = AirBlast.charge
WindClusterBomb.muzzle = AirBlast.muzzle
WindClusterBomb.make = AirBlast.make
WindClusterBomb.step = AirBlast.step
WindClusterBomb.stop = AirBlast.stop
WindClusterBomb.late = AirBlast.late

function WindClusterBomb.impact(data, el, entry)
	AirBlast.impact(data, el, entry)
	if data.outcome ~= "fizzle" then
		local point: Vector3 = data.point
		WindEpic.burst(point, data.normal or Vector3.yAxis, el, 1, Kit.budget.new(point, Kit.isMine(data.caster)))
	end
end

function WindClusterBomb.shots(data)
	local el, spell = Common.element(data.spell)
	local c = spell.Cluster
	TechniqueFx.flyShots(data, { speed = c.Speed, range = c.Range, radius = 0.45, make = WindEpic.shotMaker(el, 0.55) })
end

function WindClusterBomb.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, el.Secondary)
end

WindClusterBomb.hit = WindEpic.hit

return WindClusterBomb
