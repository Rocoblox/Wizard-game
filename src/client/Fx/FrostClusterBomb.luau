-- Ice Shard Bomb look (Epic batch 15: an old Legendary recipe slot, now an ordinary Epic, W-062). Renamed from the
-- approved WaterClusterBomb (same steps, same server Form), drawn with this Element's Epic kit.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local TechniqueFx = require(script.Parent.TechniqueFx)
local IceShards = require(script.Parent.IceShards)
local FrostEpic = require(script.Parent.FrostEpic)

local FrostClusterBomb = {}
FrostClusterBomb.OwnSteps = true

FrostClusterBomb.charge = IceShards.charge
FrostClusterBomb.muzzle = IceShards.muzzle
FrostClusterBomb.make = IceShards.make
FrostClusterBomb.step = IceShards.step
FrostClusterBomb.stop = IceShards.stop
FrostClusterBomb.late = IceShards.late

function FrostClusterBomb.impact(data, el, entry)
	IceShards.impact(data, el, entry)
	if data.outcome ~= "fizzle" then
		local point: Vector3 = data.point
		FrostEpic.burst(point, data.normal or Vector3.yAxis, el, 1, Kit.budget.new(point, Kit.isMine(data.caster)))
	end
end

function FrostClusterBomb.shots(data)
	local el, spell = Common.element(data.spell)
	local c = spell.Cluster
	TechniqueFx.flyShots(
		data,
		{ speed = c.Speed, range = c.Range, radius = 0.45, make = FrostEpic.shotMaker(el, 0.55) }
	)
end

function FrostClusterBomb.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, el.Secondary)
end

FrostClusterBomb.hit = FrostEpic.hit

return FrostClusterBomb
