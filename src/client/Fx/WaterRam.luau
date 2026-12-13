-- Wave Charge look (Epic batch 8, Water + Ram). "Charge forward and slam at the end, while water spouts burst up
-- along the path behind you." Server: Forms/Dash + EndSlam + Spikes (Forms/GlacierSpikes). Look: the Ram in Water
-- colours with water spraying off the body; the slam adds a splash; the spikes are water spouts (WaterEpic.row).

local Common = require(script.Parent.Common)
local WaterEpic = require(script.Parent.WaterEpic)
local Kit = require(script.Parent.Kit)
local Ram = require(script.Parent.Ram)

local WaterRam = {}
WaterRam.OwnSteps = true -- Fx/Dash routes cast here; the slam and the spikes come by SpellStep

WaterRam.charge = Ram.charge

function WaterRam.cast(data)
	Ram.cast(data)
	local el, spell = Common.element(data.spell)
	WaterEpic.onBody(data.caster, (spell.DashTime or 0.4) + 0.15, el, 1)
end

function WaterRam.slam(data)
	Ram.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	WaterEpic.burst(point, normal, el, (data.radius or 10) / 7, Kit.budget.new(point, Kit.isMine(data.caster)))
	WaterEpic.flash(data.victims, el)
end

WaterRam.spikes = WaterEpic.row
WaterRam.hit = WaterEpic.hit

return WaterRam
