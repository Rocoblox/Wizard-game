-- Splash Bomb look (Epic batch 8, Water + Cluster Bomb; Source "RightHand"). "Throw a ball of water that bursts into
-- a spray of water shots flying outward." Server: Forms/Bolt Explode + Cluster (steps "shots" / "shotEnd"). Look:
-- Water Bullet's shot; where it bursts a splash, then water drops fly out (WaterEpic.shotMaker).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local TechniqueFx = require(script.Parent.TechniqueFx)
local WaterBullet = require(script.Parent.WaterBullet)
local WaterEpic = require(script.Parent.WaterEpic)

local WaterClusterBomb = {}
WaterClusterBomb.OwnSteps = true

WaterClusterBomb.charge = WaterBullet.charge
WaterClusterBomb.muzzle = WaterBullet.muzzle
WaterClusterBomb.make = WaterBullet.make
WaterClusterBomb.step = WaterBullet.step
WaterClusterBomb.stop = WaterBullet.stop
WaterClusterBomb.late = WaterBullet.late

function WaterClusterBomb.impact(data, el, entry)
	WaterBullet.impact(data, el, entry)
	if data.outcome ~= "fizzle" then
		local point: Vector3 = data.point
		WaterEpic.burst(point, data.normal or Vector3.yAxis, el, 1, Kit.budget.new(point, Kit.isMine(data.caster)))
	end
end

function WaterClusterBomb.shots(data)
	local el, spell = Common.element(data.spell)
	local c = spell.Cluster
	TechniqueFx.flyShots(
		data,
		{ speed = c.Speed, range = c.Range, radius = 0.45, make = WaterEpic.shotMaker(el, 0.55) }
	)
end

function WaterClusterBomb.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, el.Secondary)
end

WaterClusterBomb.hit = WaterEpic.hit

return WaterClusterBomb
