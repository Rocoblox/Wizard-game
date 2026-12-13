-- Form "Mark" (Black Thunder = Lightning + Shadow, a Rare Reaction cast alone; Wizard Combo Spells §4 row 17):
-- "A dark mark appears, then lightning strikes it after a delay". Effect: Shock, Blind.
--
-- In plain words: after the charge, a dark mark spreads on the ground at the aimed spot (no further than Range).
-- Delay seconds later (time to run out of it) black lightning strikes the mark: everyone within Radius of it takes
-- Damage, is knocked down (Knockback in Config), Shocked and Blinded (the second effect: "AlsoEffect").
-- Every screen draws the mark and the strike (SpellFx "SpellStep", client Fx/BlackThunder.luau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local Pillar = require(script.Parent.Pillar)
local RareHit = require(script.Parent.RareHit)

local Mark = {}

function Mark.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local spell = ctx.spell
	local point, normal = Pillar.spot(ctx)
	Remotes.SpellFx:FireAllClients("SpellStep", {
		spell = ctx.spellId,
		fx = ctx.spellId,
		step = "mark",
		caster = ctx.caster,
		from = ctx.origin,
		point = point,
		normal = normal,
		delay = spell.Delay,
		radius = spell.Radius,
	})
	task.wait(spell.Delay)
	local hits = {}
	for _, v in ipairs(RareHit.inside(ctx, point, spell.Radius, 3, 9, Targets)) do
		local outcome = RareHit.hit(ctx, v.model, {
			from = point + Vector3.new(0, 30, 0),
			dir = if v.flat.Magnitude > 0.2 then v.flat else Vector3.xAxis,
			point = v.root.Position,
		})
		table.insert(hits, { victim = v.model, outcome = outcome })
	end
	Remotes.SpellFx:FireAllClients("SpellStep", {
		spell = ctx.spellId,
		fx = ctx.spellId,
		step = "strike",
		caster = ctx.caster,
		point = point,
		normal = normal,
		radius = spell.Radius,
		hits = hits,
	})
end

return Mark
