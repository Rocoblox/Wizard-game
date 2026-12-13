-- Water Fortress look (Epic batch 8, Water + Fortress; Source "Ground", pose "Fortress"). "Walls of water rise in a
-- ring around you, then crash outward in a burst of water shots." Server: Forms/Fortress + option Cluster. Look:
-- the Fortress with its panels turned to clear glossy water (white foam core), wet ground and a foam ring inside;
-- the crash adds splashes round the ring; the shots are water drops.

local Common = require(script.Parent.Common)
local Fortress = require(script.Parent.Fortress)
local Kit = require(script.Parent.Kit)
local TechniqueFx = require(script.Parent.TechniqueFx)
local Water = require(script.Parent.Water)
local WaterEpic = require(script.Parent.WaterEpic)

local WaterFortress = {}
WaterFortress.OwnSteps = true

WaterFortress.charge = Fortress.charge
WaterFortress.shove = Fortress.shove
WaterFortress.crashHit = Fortress.crashHit

function WaterFortress.rise(data)
	Fortress.rise(data)
	local el = Common.element(data.spell)
	local c = Water.colors(el)
	local fort = Fortress.forts[tostring(data.caster) .. ":" .. tostring(data.seq)]
	if fort then
		for _, p in ipairs(fort.panels) do
			if p.mesh then
				p.mesh.Material = Enum.Material.Glass
				p.mesh.Color = c.water
				p.mesh.Transparency = 0.25
			end
			p.core.Color = c.foam
		end
	end
	local center: Vector3 = data.center
	local r: number = data.r1 or 10
	local feet, n = WaterEpic.ground(center)
	Water.wetGround(feet, n, r * 2.2, (data.advance or 0.35) + (data.duration or 4), el)
	Water.foamRing(feet, n, 1, r, 0.8, el)
	Water.splash(feet + n * 2, 3, el, nil, Kit.budget.new(center, Kit.isMine(data.caster)))
end

function WaterFortress.crash(data)
	Fortress.crash(data)
	local el = Common.element(data.spell)
	local center: Vector3 = data.center
	local r: number = data.r or 10
	local budget = Kit.budget.new(center, Kit.isMine(data.caster))
	task.delay(data.fall or 0.35, function()
		for _, out in ipairs(data.outs or {}) do
			WaterEpic.burst(center + out * (r + 3), Vector3.yAxis, el, 0.7, budget)
		end
	end)
end

function WaterFortress.shots(data)
	local el, spell = Common.element(data.spell)
	local cl = spell.Cluster
	TechniqueFx.flyShots(
		data,
		{ speed = cl.Speed, range = cl.Range, radius = 0.45, make = WaterEpic.shotMaker(el, 0.5) }
	)
end

function WaterFortress.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, el.Secondary)
end

WaterFortress.hit = WaterEpic.hit

return WaterFortress
