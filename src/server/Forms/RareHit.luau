-- Not a Form: small helpers for the Rare Lightning / Wind Reactions (Forms/Storm, Magnet, Mark, Swirl; Phase E
-- wave 2). A Reaction's two effects (Wizard Combo Spells §4, e.g. Storm = Shock + Knockback, Black Thunder = Shock +
-- Blind) come from Config: "Effect" (HitService shapes the hit for Knockback / Launch and applies Burn, Shock...)
-- and "ExtraEffects" (HitService applies them after a real hit, like every other Rare).

local HitService = require(script.Parent.Parent.HitService)

local RareHit = {}

-- HitService.hit (Effect and ExtraEffects included). Returns HitService's outcome ("hit", "blocked", ...).
function RareHit.hit(ctx, victim: Model, info): string?
	return HitService.hit(ctx.caster, victim, ctx.spellId, info)
end

-- Every body (never the caster) whose root is within `radius` (flat) of `point` and between `below` and `above`
-- studs of its height. Returns { { model, root, flat } } (flat = the flat offset from the point).
function RareHit.inside(ctx, point: Vector3, radius: number, below: number, above: number, Targets)
	local out = {}
	for _, victim in ipairs(Targets.all()) do
		local root = victim ~= ctx.caster and Targets.root(victim)
		if root then
			local o = root.Position - point
			local f = Vector3.new(o.X, 0, o.Z)
			if f.Magnitude <= radius and o.Y > -below and o.Y < above then
				table.insert(out, { model = victim, root = root, flat = f })
			end
		end
	end
	return out
end

return RareHit
