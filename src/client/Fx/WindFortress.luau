-- Wind Fortress look (Epic batch 9, Wind + Fortress; Source "Ground", pose "Fortress"). "Walls of wind rise in a ring
-- around you, then burst outward in a spray of wind blades." Server: Forms/Fortress + Cluster. Look: the Fortress
-- with its panels turned to pale see-through air, a whirlwind spinning inside the ring and dust swept round it;
-- the crash adds gusts round the ring; the shots are wind blades.

local Common = require(script.Parent.Common)
local Fortress = require(script.Parent.Fortress)
local Kit = require(script.Parent.Kit)
local TechniqueFx = require(script.Parent.TechniqueFx)
local Wind = require(script.Parent.Wind)
local WindEpic = require(script.Parent.WindEpic)

local WindFortress = {}
WindFortress.OwnSteps = true

WindFortress.charge = Fortress.charge
WindFortress.shove = Fortress.shove
WindFortress.crashHit = Fortress.crashHit

function WindFortress.rise(data)
	Fortress.rise(data)
	local el = Common.element(data.spell)
	local fort = Fortress.forts[tostring(data.caster) .. ":" .. tostring(data.seq)]
	if fort then
		for _, p in ipairs(fort.panels) do
			if p.mesh then
				p.mesh.Material = Enum.Material.Glass
				p.mesh.Color = Wind.AIR
				p.mesh.Transparency = 0.45
			end
			p.core.Color = el.Core
		end
	end
	local center: Vector3 = data.center
	local r: number = data.r1 or 10
	local budget = Kit.budget.new(center, Kit.isMine(data.caster))
	WindEpic.whirl(center, r * 0.85, 8, (data.advance or 0.35) + (data.duration or 4), el, budget)
	WindEpic.burst(center, Vector3.yAxis, el, 0.8, budget)
end

function WindFortress.crash(data)
	Fortress.crash(data)
	local el = Common.element(data.spell)
	local center: Vector3 = data.center
	local r: number = data.r or 10
	local budget = Kit.budget.new(center, Kit.isMine(data.caster))
	task.delay(data.fall or 0.35, function()
		for _, out in ipairs(data.outs or {}) do
			WindEpic.burst(center + out * (r + 3), Vector3.yAxis, el, 0.6, budget)
		end
	end)
end

function WindFortress.shots(data)
	local el, spell = Common.element(data.spell)
	local c = spell.Cluster
	TechniqueFx.flyShots(data, { speed = c.Speed, range = c.Range, radius = 0.45, make = WindEpic.shotMaker(el, 0.5) })
end

function WindFortress.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, el.Secondary)
end

WindFortress.hit = WindEpic.hit

return WindFortress
