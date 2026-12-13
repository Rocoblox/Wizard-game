-- Form "Pool" (Rare, Lava = Fire + Earth: "a lava pool that burns anyone standing in it", Wizard Combo Spells §4).
-- A glob of lava is lobbed from the caster's hands onto the aimed spot (Pillar.spot: no further than Range). When it
-- lands it splashes: everyone within Radius takes Damage and the spell's Effect (Strong Burn). Then a pool of lava
-- stays there for Duration seconds: every TickEvery seconds anyone standing in it (never the caster) gets
-- TickEffect again, so standing in it keeps you burning. The pool is only drawn (client Fx/Lava.luau); it isn't solid.
-- Every number is in Config.Spells.List.Lava and is a PLACEHOLDER (W-015).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)
local StatusService = require(script.Parent.Parent.StatusService)
local Pillar = require(script.Parent.Pillar)

local Pool = {}

local function inPool(point: Vector3, radius: number, pos: Vector3): boolean
	local o = pos - point
	return Vector3.new(o.X, 0, o.Z).Magnitude <= radius and o.Y > -2 and o.Y < 5.5 -- standing on it (feet in it)
end

function Pool.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local spell = ctx.spell
	local point, normal = Pillar.spot(ctx)
	Remotes.SpellFx:FireAllClients("SpellStep", { -- drawn by Fx/<spell id>.luau's cast (Fx/Lava.luau)
		fx = ctx.spellId,
		step = "cast",
		caster = ctx.caster,
		spell = ctx.spellId,
		origin = ctx.origin,
		point = point,
		normal = normal,
		seq = ctx.seq,
	})
	task.wait(spell.Travel) -- the glob flies from the hands to the spot
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot then
			local o = vRoot.Position - point
			if Vector3.new(o.X, 0, o.Z).Magnitude <= spell.Radius + 1 and o.Y > -2 and o.Y < 8 then
				HitService.hit(ctx.caster, victim, ctx.spellId, { from = point, point = vRoot.Position })
			end
		end
	end
	-- the pool: standing in it keeps burning you
	local untilT = os.clock() + spell.Duration
	while os.clock() < untilT do
		task.wait(spell.TickEvery)
		for _, victim in ipairs(Targets.all()) do
			local vRoot = victim ~= ctx.caster and Targets.root(victim)
			if
				vRoot
				and Targets.isAlive(victim)
				and not victim:GetAttribute("Burrowed")
				and not victim:GetAttribute("Ragdolled") -- (knocked down = shielded, W-028)
				and inPool(point, spell.Radius, vRoot.Position)
			then
				StatusService.apply(victim, spell.TickEffect, ctx.caster)
			end
		end
	end
end

return Pool
