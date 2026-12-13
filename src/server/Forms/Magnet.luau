-- Form "Magnet" (Magnet = Lightning + Earth, a Rare Reaction cast alone; Wizard Combo Spells §4 row 15):
-- "Pulls nearby players together". Effect: Pull.
--
-- In plain words: after the charge, a charged lodestone (magnetised rock) is hurled from both hands and slams
-- into the aimed spot (no further than Range) Travel seconds later. It stays PullTime seconds and drags everyone
-- within Radius of it toward it (the Pull effect, StatusService.pull: they slide in together, never through it).
-- When the pull ends it snaps: everyone within SnapRadius takes Damage and a short jolt (they crash together).
-- Every screen draws the stone, the field and the snap (SpellFx "SpellStep", client Fx/Magnet.luau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local StatusService = require(script.Parent.Parent.StatusService)
local Pillar = require(script.Parent.Pillar)
local RareHit = require(script.Parent.RareHit)

local Magnet = {}

function Magnet.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local spell = ctx.spell
	local point, normal = Pillar.spot(ctx)
	Remotes.SpellFx:FireAllClients("SpellStep", {
		spell = ctx.spellId,
		fx = ctx.spellId,
		step = "throw",
		caster = ctx.caster,
		from = ctx.origin,
		point = point,
		normal = normal,
		travel = spell.Travel,
		pullTime = spell.PullTime,
		radius = spell.Radius,
	})
	task.wait(spell.Travel)
	-- the pull: everyone in reach is dragged toward the stone (centre a little above the floor)
	local centre = point + Vector3.new(0, 2.5, 0)
	local pull = { Time = spell.PullTime, Speed = spell.PullSpeed, StopAt = spell.StopAt }
	local caught = {}
	for _, v in ipairs(RareHit.inside(ctx, point, spell.Radius, 4, 10, Targets)) do
		if not v.model:GetAttribute("Ragdolled") then
			StatusService.pull(v.model, centre, pull)
			table.insert(caught, v.model)
		end
	end
	Remotes.SpellFx:FireAllClients("SpellStep", {
		spell = ctx.spellId,
		fx = ctx.spellId,
		step = "field",
		caster = ctx.caster,
		point = point,
		normal = normal,
		pullTime = spell.PullTime,
		radius = spell.Radius,
		caught = caught,
	})
	task.wait(spell.PullTime)
	-- the snap: the stone discharges and everyone dragged together crashes into each other
	local hits = {}
	for _, v in ipairs(RareHit.inside(ctx, point, spell.SnapRadius, 4, 10, Targets)) do
		local outcome = RareHit.hit(ctx, v.model, {
			from = point,
			dir = if v.flat.Magnitude > 0.2 then v.flat else Vector3.xAxis,
			point = v.root.Position,
		})
		table.insert(hits, { victim = v.model, outcome = outcome })
	end
	Remotes.SpellFx:FireAllClients("SpellStep", {
		spell = ctx.spellId,
		fx = ctx.spellId,
		step = "snap",
		caster = ctx.caster,
		point = point,
		normal = normal,
		radius = spell.SnapRadius,
		hits = hits,
	})
end

return Magnet
