-- Holy Fortress look (Epic batch 11, Light + Fortress; shared template with Thunder Fortress). "Walls of light rise
-- in a ring around you, then burst outward in a spray of golden stars." Server: Forms/Fortress + Cluster. Look: the
-- Fortress with glowing glass panels, a burst of holy light and a pillar of light standing in the middle; bursts
-- round the ring on the crash; gold-star shots.

local Common = require(script.Parent.Common)
local Fortress = require(script.Parent.Fortress)
local Kit = require(script.Parent.Kit)
local TechniqueFx = require(script.Parent.TechniqueFx)
local LightEpic = require(script.Parent.LightEpic)

local LightFortress = {}
LightFortress.OwnSteps = true

LightFortress.charge = Fortress.charge
LightFortress.shove = Fortress.shove
LightFortress.crashHit = Fortress.crashHit

function LightFortress.rise(data)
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
	LightEpic.burst(center, Vector3.yAxis, el, 0.9, budget)
	LightEpic.spikes(center, Vector3.yAxis, Vector3.zAxis, 3, 1, el, budget, life)
end

function LightFortress.crash(data)
	Fortress.crash(data)
	local el = Common.element(data.spell)
	local center: Vector3 = data.center
	local r: number = data.r or 10
	local budget = Kit.budget.new(center, Kit.isMine(data.caster))
	task.delay(data.fall or 0.35, function()
		for _, out in ipairs(data.outs or {}) do
			LightEpic.burst(center + out * (r + 3), Vector3.yAxis, el, 0.6, budget)
		end
	end)
end

function LightFortress.shots(data)
	local el, spell = Common.element(data.spell)
	local c = spell.Cluster
	TechniqueFx.flyShots(data, { speed = c.Speed, range = c.Range, radius = 0.45, make = LightEpic.shotMaker(el, 0.5) })
end

function LightFortress.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, el.Secondary)
end

LightFortress.hit = LightEpic.hit

return LightFortress
