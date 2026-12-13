-- Shadow Fortress look (Epic batch 12, Shadow + Fortress). Renamed from the approved LightningFortress (shared
-- template, same steps, same server Form). Look: the base Technique in Shadow colours with Fx/ShadowEpic: bursts of
-- darkness with torn void rifts and shards, columns of darkness erupting, pools of shadow that keep blinding
-- (Crater), dark wisps off bodies.

local Common = require(script.Parent.Common)
local Fortress = require(script.Parent.Fortress)
local Kit = require(script.Parent.Kit)
local TechniqueFx = require(script.Parent.TechniqueFx)
local ShadowEpic = require(script.Parent.ShadowEpic)

local ShadowFortress = {}
ShadowFortress.OwnSteps = true

ShadowFortress.charge = Fortress.charge
ShadowFortress.shove = Fortress.shove
ShadowFortress.crashHit = Fortress.crashHit

function ShadowFortress.rise(data)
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
	ShadowEpic.burst(center, Vector3.yAxis, el, 0.9, budget)
	ShadowEpic.spikes(center, Vector3.yAxis, Vector3.zAxis, 3, 1, el, budget, life)
end

function ShadowFortress.crash(data)
	Fortress.crash(data)
	local el = Common.element(data.spell)
	local center: Vector3 = data.center
	local r: number = data.r or 10
	local budget = Kit.budget.new(center, Kit.isMine(data.caster))
	task.delay(data.fall or 0.35, function()
		for _, out in ipairs(data.outs or {}) do
			ShadowEpic.burst(center + out * (r + 3), Vector3.yAxis, el, 0.6, budget)
		end
	end)
end

function ShadowFortress.shots(data)
	local el, spell = Common.element(data.spell)
	local c = spell.Cluster
	TechniqueFx.flyShots(
		data,
		{ speed = c.Speed, range = c.Range, radius = 0.45, make = ShadowEpic.shotMaker(el, 0.5) }
	)
end

function ShadowFortress.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, el.Secondary)
end

ShadowFortress.hit = ShadowEpic.hit

return ShadowFortress
