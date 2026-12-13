-- Thunder Charge look (Epic batch 11, Lightning + Ram). Renamed from the approved EarthRam (same steps, same server
-- Form). Look: the base Technique in Lightning colours with lightning strikes (spark, forks over the ground, jagged
-- shock ring, scorch), bolts from the sky where Earth had stone spikes, current crawling over hit bodies
-- (Fx/LightningEpic).

local Common = require(script.Parent.Common)
local LightningEpic = require(script.Parent.LightningEpic)
local Kit = require(script.Parent.Kit)
local Ram = require(script.Parent.Ram)

local LightningRam = {}
LightningRam.OwnSteps = true -- Fx/Dash routes cast here; the slam and the spikes come by SpellStep

LightningRam.charge = Ram.charge

function LightningRam.cast(data)
	Ram.cast(data)
	local el, spell = Common.element(data.spell)
	LightningEpic.onBody(data.caster, (spell.DashTime or 0.4) + 0.15, el, 1)
end

function LightningRam.slam(data)
	Ram.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	LightningEpic.burst(point, normal, el, (data.radius or 10) / 7, Kit.budget.new(point, Kit.isMine(data.caster)))
	LightningEpic.flash(data.victims, el)
end

LightningRam.spikes = LightningEpic.row
LightningRam.hit = LightningEpic.hit

return LightningRam
