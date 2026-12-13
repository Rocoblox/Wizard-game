-- Void Bomb look (Epic batch 12, Shadow + ClusterBomb). Renamed from the approved WaterClusterBomb (Shadow Bolt
-- shots, same steps, same server Form). Look: the base Technique in Shadow colours with Fx/ShadowEpic: bursts of
-- darkness with torn void rifts and shards, columns of darkness erupting, pools of shadow that keep blinding
-- (Crater), dark wisps off bodies.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local TechniqueFx = require(script.Parent.TechniqueFx)
local ShadowBolt = require(script.Parent.ShadowBolt)
local ShadowEpic = require(script.Parent.ShadowEpic)

local ShadowClusterBomb = {}
ShadowClusterBomb.OwnSteps = true

ShadowClusterBomb.charge = ShadowBolt.charge
ShadowClusterBomb.muzzle = ShadowBolt.muzzle
ShadowClusterBomb.make = ShadowBolt.make
ShadowClusterBomb.step = ShadowBolt.step
ShadowClusterBomb.stop = ShadowBolt.stop
ShadowClusterBomb.late = ShadowBolt.late

function ShadowClusterBomb.impact(data, el, entry)
	ShadowBolt.impact(data, el, entry)
	if data.outcome ~= "fizzle" then
		local point: Vector3 = data.point
		ShadowEpic.burst(point, data.normal or Vector3.yAxis, el, 1, Kit.budget.new(point, Kit.isMine(data.caster)))
	end
end

function ShadowClusterBomb.shots(data)
	local el, spell = Common.element(data.spell)
	local c = spell.Cluster
	TechniqueFx.flyShots(
		data,
		{ speed = c.Speed, range = c.Range, radius = 0.45, make = ShadowEpic.shotMaker(el, 0.55) }
	)
end

function ShadowClusterBomb.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, el.Secondary)
end

ShadowClusterBomb.hit = ShadowEpic.hit

return ShadowClusterBomb
