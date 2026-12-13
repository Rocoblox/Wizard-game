-- Thunder Fortress look (Epic batch 11, Lightning + Fortress; shared template with Light Fortress). "Walls of
-- lightning rise in a ring around you, then burst outward in a spray of sparks." Server: Forms/Fortress + Cluster.
-- Look: the Fortress with see-through electric panels, a strike in the middle and the ground crackling inside for its
-- life; strikes round the ring on the crash; spark-ball shots.

local Common = require(script.Parent.Common)
local Fortress = require(script.Parent.Fortress)
local Kit = require(script.Parent.Kit)
local TechniqueFx = require(script.Parent.TechniqueFx)
local LightningEpic = require(script.Parent.LightningEpic)

local LightningFortress = {}
LightningFortress.OwnSteps = true

LightningFortress.charge = Fortress.charge
LightningFortress.shove = Fortress.shove
LightningFortress.crashHit = Fortress.crashHit

function LightningFortress.rise(data)
	Fortress.rise(data)
	local el = Common.element(data.spell)
	local fort = Fortress.forts[tostring(data.caster) .. ":" .. tostring(data.seq)]
	if fort then
		for _, p in ipairs(fort.panels) do
			if p.mesh then
				p.mesh.Material = Enum.Material.Glass
				p.mesh.Color = el.Secondary
				p.mesh.Transparency = 0.35
			end
			p.core.Color = el.Core
		end
	end
	local center: Vector3 = data.center
	local life = (data.advance or 0.35) + (data.duration or 4)
	local budget = Kit.budget.new(center, Kit.isMine(data.caster))
	LightningEpic.burst(center, Vector3.yAxis, el, 0.9, budget)
	LightningEpic.spikes(center, Vector3.yAxis, Vector3.zAxis, 3, 1, el, budget, life)
end

function LightningFortress.crash(data)
	Fortress.crash(data)
	local el = Common.element(data.spell)
	local center: Vector3 = data.center
	local r: number = data.r or 10
	local budget = Kit.budget.new(center, Kit.isMine(data.caster))
	task.delay(data.fall or 0.35, function()
		for _, out in ipairs(data.outs or {}) do
			LightningEpic.burst(center + out * (r + 3), Vector3.yAxis, el, 0.6, budget)
		end
	end)
end

function LightningFortress.shots(data)
	local el, spell = Common.element(data.spell)
	local c = spell.Cluster
	TechniqueFx.flyShots(
		data,
		{ speed = c.Speed, range = c.Range, radius = 0.45, make = LightningEpic.shotMaker(el, 0.5) }
	)
end

function LightningFortress.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, el.Secondary)
end

LightningFortress.hit = LightningEpic.hit

return LightningFortress
