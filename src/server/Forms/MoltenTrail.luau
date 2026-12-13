-- A strip of molten lava left on the ground (Epic wave 1, Lava family: Lava Beam and Lava Hook). Not a Form of its
-- own: Forms/Beam.luau (option Molten: the beam drips lava onto the ground under it) and Forms/Bolt.luau (option
-- Molten with Pull: the caught body is dragged through a streak of lava) call it.
--
-- In plain words: Lava's own behaviour (lava on the ground burns whoever stands in it, Wizard Combo Spells §4)
-- carried into a line. For Molten.Time seconds, anyone standing on the strip (never the caster, never a downed or
-- burrowed body) gets Molten.Effect (Strong Burn) again every Molten.Every seconds, like Lava's pool and Lava Wall's
-- spill (Forms/MoltenSpill.luau). No damage of its own: the burn is the damage. Every screen draws it from the
-- SpellStep "molten" (client Fx/<spell id>.luau's molten(data), which draws it with Fx/MoltenKit.strip).
-- Config: Molten = { Time, Width, Every, Effect, Grow? } (all PLACEHOLDER).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local StatusService = require(script.Parent.Parent.StatusService)
local TechniqueKit = require(script.Parent.TechniqueKit)

local MoltenTrail = {}

-- the ground under a point (or 3 studs under it when there is none close)
local function ground(p: Vector3, params: RaycastParams): Vector3
	local g = TechniqueKit.ground(p, params, 6, 40)
	return g or (p - Vector3.new(0, 3, 0))
end

-- Lay a strip from a to b (both dropped onto the ground). grow: seconds the strip takes to spread from a to b on
-- screen (the burn covers the whole strip at once: it is short).
function MoltenTrail.lay(ctx, a: Vector3, b: Vector3, grow: number?)
	local m = ctx.spell.Molten
	local params = TechniqueKit.params()
	local ga, gb = ground(a, params), ground(b, params)
	TechniqueKit.send(ctx.spellId, "molten", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		from = ga,
		to = gb,
		width = m.Width,
		time = m.Time,
		grow = grow or m.Grow or 0,
	})
	local last: { [Model]: number } = {}
	local untilT = os.clock() + (grow or 0) + m.Time
	while os.clock() < untilT do
		for _, victim in ipairs(Targets.all()) do
			local vRoot = victim ~= ctx.caster and Targets.root(victim)
			if
				vRoot
				and Targets.isAlive(victim)
				and not victim:GetAttribute("Ragdolled")
				and not victim:GetAttribute("Burrowed")
				and os.clock() - (last[victim] or -99) >= m.Every
				and TechniqueKit.toSegment(vRoot.Position - Vector3.new(0, 3, 0), ga, gb) <= m.Width / 2 + 1
			then
				last[victim] = os.clock()
				StatusService.apply(victim, m.Effect, ctx.caster)
			end
		end
		task.wait(0.2)
	end
end

-- Lava Hook: the caught body is dragged through lava: a streak from where it was caught to where it stops
-- (Pull.StopAt studs in front of the caster), spreading on screen as fast as the pull.
function MoltenTrail.drag(ctx, victim: Model)
	local vRoot = Targets.root(victim)
	local root: BasePart? = ctx.root
	if not vRoot or not root then
		return
	end
	local off = Vector3.new(vRoot.Position.X - root.Position.X, 0, vRoot.Position.Z - root.Position.Z)
	local stopAt = ctx.spell.Pull.StopAt
	if off.Magnitude <= stopAt + 1 then
		return -- already close: no drag, no streak
	end
	local b = root.Position + off.Unit * stopAt
	MoltenTrail.lay(ctx, vRoot.Position, Vector3.new(b.X, vRoot.Position.Y, b.Z), ctx.spell.Knockback.PushTime)
end

return MoltenTrail
