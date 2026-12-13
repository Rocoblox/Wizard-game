-- Ice Fortress look (Epic batch 4, Frost + Fortress = Frost + Push + Wall; Source "Ground", pose "Fortress").
-- "Walls of ice burst up in a ring around you. When they fall they shatter into icicles that fly outward." Server:
-- Forms/Fortress + option Cluster (shards fly out from the middle as the walls fall). Look: the Fortress in frost
-- colours; the floor inside frosts over with mist pooling while it stands; the crash adds ice bursts round the
-- ring; the shards are spinning icicles (FrostEpic.shotMaker).

local Common = require(script.Parent.Common)
local Fortress = require(script.Parent.Fortress)
local Frost = require(script.Parent.Frost)
local FrostEpic = require(script.Parent.FrostEpic)
local Kit = require(script.Parent.Kit)
local TechniqueFx = require(script.Parent.TechniqueFx)

local FrostFortress = {}
FrostFortress.OwnSteps = true

FrostFortress.charge = Fortress.charge
FrostFortress.shove = Fortress.shove
FrostFortress.crashHit = Fortress.crashHit

function FrostFortress.rise(data)
	Fortress.rise(data)
	local el = Common.element(data.spell)
	-- the panels as clear ice instead of dark stone
	local fort = Fortress.forts[tostring(data.caster) .. ":" .. tostring(data.seq)]
	if fort then
		for _, p in ipairs(fort.panels) do
			if p.mesh then
				p.mesh.Material = Enum.Material.Glass
				p.mesh.Color = Frost.ICE
				p.mesh.Transparency = 0.2
			end
			p.core.Color = Frost.EDGE
		end
	end
	local center: Vector3 = data.center
	local r: number = data.r1 or 10
	FrostEpic.patch(center, el, { Radius = r, Duration = (data.advance or 0.35) + (data.duration or 4) })
	Frost.puff(center + Vector3.new(0, 1, 0), 4, 3, Kit.budget.new(center, Kit.isMine(data.caster)))
end

function FrostFortress.crash(data)
	Fortress.crash(data)
	local el = Common.element(data.spell)
	local center: Vector3 = data.center
	local r: number = data.r or 10
	local budget = Kit.budget.new(center, Kit.isMine(data.caster))
	task.delay(data.fall or 0.35, function()
		for _, out in ipairs(data.outs or {}) do
			FrostEpic.burst(center + out * (r + 3), Vector3.yAxis, el, 0.6, budget)
		end
	end)
end

function FrostFortress.shots(data)
	local el, spell = Common.element(data.spell)
	local c = spell.Cluster
	TechniqueFx.flyShots(data, { speed = c.Speed, range = c.Range, radius = 0.45, make = FrostEpic.shotMaker(el, 0.5) })
end

function FrostFortress.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, el.Primary)
end

FrostFortress.hit = FrostEpic.hit

return FrostFortress
