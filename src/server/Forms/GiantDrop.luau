-- Form "GiantDrop" (Rare Technique Orb + Rain, cast in Arcane; Wizard Combo Spells §5: "one huge orb falls from
-- the sky"). After the charge a rune circle marks the aimed spot (within Range, on the ground) for Warning seconds
-- while the orb gathers high above it (so it can be dodged), then the orb falls for FallTime seconds and bursts:
-- everyone within Radius with nothing solid in between is hit, weaker toward the edge (EdgeForce).
-- Every screen draws it from "SpellStep" (client Fx/GiantDrop.luau): "warn" (with warning / fall times), then "impact".

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)
local Pillar = require(script.Parent.Pillar)

local GiantDrop = {}

local Crater = require(script.Parent.Crater) -- option Crater (Epic Giant Fireball = Fire Giant Drop)

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.zero
end

function GiantDrop.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local spell = ctx.spell
	local point, normal = Pillar.spot(ctx)
	Remotes.SpellFx:FireAllClients("SpellStep", {
		fx = "GiantDrop",
		step = "warn",
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		point = point,
		normal = normal,
		warning = spell.Warning,
		fall = spell.FallTime,
		radius = spell.Radius,
	})
	task.wait(spell.Warning + spell.FallTime)
	Remotes.SpellFx:FireAllClients("SpellStep", {
		fx = "GiantDrop",
		step = "impact",
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		point = point,
		normal = normal,
		radius = spell.Radius,
	})
	if spell.Crater then
		Crater.start(ctx, point)
	end
	local center = point + Vector3.new(0, 2, 0)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = Targets.all()
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot then
			local offset = vRoot.Position - center
			local dist = offset.Magnitude
			-- only walls and the ground shield you from the blast, not other bodies
			if dist <= spell.Radius + 1.5 and not workspace:Raycast(center, offset, params) then
				local k = math.clamp(dist / spell.Radius, 0, 1)
				local away = flat(offset)
				HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = point + Vector3.new(0, 12, 0), -- it comes from above
					dir = if away == Vector3.zero then flat(vRoot.CFrame.LookVector) else away,
					force = 1 + (spell.EdgeForce - 1) * k,
					point = vRoot.Position,
				})
			end
		end
	end
end

return GiantDrop
