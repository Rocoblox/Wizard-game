-- Rock Fortress look (Epic batch 15: an old Legendary recipe slot, now an ordinary Epic, W-062). Renamed from the
-- approved LightningFortress (same steps, same server Form), drawn with this Element's Epic kit.

local Common = require(script.Parent.Common)
local Fortress = require(script.Parent.Fortress)
local Kit = require(script.Parent.Kit)
local TechniqueFx = require(script.Parent.TechniqueFx)
local EarthEpic = require(script.Parent.EarthEpic)

local EarthFortress = {}
EarthFortress.OwnSteps = true

EarthFortress.charge = Fortress.charge
EarthFortress.shove = Fortress.shove
EarthFortress.crashHit = Fortress.crashHit

function EarthFortress.rise(data)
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
	EarthEpic.burst(center, Vector3.yAxis, el, 0.9, budget)
	EarthEpic.spikes(center, Vector3.yAxis, Vector3.zAxis, 3, 1, el, budget, life)
end

function EarthFortress.crash(data)
	Fortress.crash(data)
	local el = Common.element(data.spell)
	local center: Vector3 = data.center
	local r: number = data.r or 10
	local budget = Kit.budget.new(center, Kit.isMine(data.caster))
	task.delay(data.fall or 0.35, function()
		for _, out in ipairs(data.outs or {}) do
			EarthEpic.burst(center + out * (r + 3), Vector3.yAxis, el, 0.6, budget)
		end
	end)
end

function EarthFortress.shots(data)
	local el, spell = Common.element(data.spell)
	local c = spell.Cluster
	TechniqueFx.flyShots(data, { speed = c.Speed, range = c.Range, radius = 0.45, make = EarthEpic.shotMaker(el, 0.5) })
end

function EarthFortress.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, el.Secondary)
end

EarthFortress.hit = EarthEpic.hit

return EarthFortress
