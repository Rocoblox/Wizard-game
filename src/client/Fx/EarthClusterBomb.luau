-- Cluster Boulder look (Epic batch 7, Earth + Cluster Bomb; Source "RightHand"). "Throw a boulder that bursts into
-- a spray of rocks flying outward." Server: Forms/Bolt Explode + Cluster (steps "shots" / "shotEnd"). Look: Stone
-- Bullet's tumbling rock; where it bursts a rock burst, then tumbling rocks fly out (EarthEpic.shotMaker).

local Common = require(script.Parent.Common)
local EarthEpic = require(script.Parent.EarthEpic)
local Kit = require(script.Parent.Kit)
local StoneBullet = require(script.Parent.StoneBullet)
local TechniqueFx = require(script.Parent.TechniqueFx)

local EarthClusterBomb = {}
EarthClusterBomb.OwnSteps = true

EarthClusterBomb.charge = StoneBullet.charge
EarthClusterBomb.muzzle = StoneBullet.muzzle
EarthClusterBomb.make = StoneBullet.make
EarthClusterBomb.step = StoneBullet.step
EarthClusterBomb.stop = StoneBullet.stop
EarthClusterBomb.late = StoneBullet.late

function EarthClusterBomb.impact(data, el, entry)
	StoneBullet.impact(data, el, entry)
	if data.outcome ~= "fizzle" then
		local point: Vector3 = data.point
		EarthEpic.burst(point, data.normal or Vector3.yAxis, el, 1, Kit.budget.new(point, Kit.isMine(data.caster)))
	end
end

function EarthClusterBomb.shots(data)
	local el, spell = Common.element(data.spell)
	local c = spell.Cluster
	TechniqueFx.flyShots(
		data,
		{ speed = c.Speed, range = c.Range, radius = 0.45, make = EarthEpic.shotMaker(el, 0.55) }
	)
end

function EarthClusterBomb.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, el.Secondary)
end

EarthClusterBomb.hit = EarthEpic.hit

return EarthClusterBomb
