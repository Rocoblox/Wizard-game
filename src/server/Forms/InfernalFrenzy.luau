-- Form "InfernalFrenzy": Legendary D3 Infernal Frenzy (Demon, twin blades, assassin). Vault: Wizard Legendary
-- Abilities.md "Batch 1", W-069. The server decides every hit; clients draw (client Fx/InfernalFrenzy.luau).
--
-- Timeline after G (numbers in Config, PLACEHOLDER):
--   charge   WindUp s: fire runs up both arms and hardens into the blades
--   mark     MarkTime s: up to MaxTargets bodies within Reach that the caster can see (nearest first) are marked on
--            every screen; a ring shows the reach
--   dashes   per target: DashTime s dashing to StopShort studs in front of them, a slash (Damage, knocked aside),
--            SlashTime s held. A target more than Reach + 4 studs from the start when their turn comes is skipped
--            (the caster slashes the air where they stand).
--   return   ReturnTime s dashing back to the start.
-- With nobody marked the caster only does the flourish in place. A player's own computer moves their body (it reads
-- each "dash" step); the server moves dummies.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local HitService = require(script.Parent.Parent.HitService)
local Kit = require(script.Parent.TechniqueKit)

local InfernalFrenzy = {}

local SLACK = 4 -- studs past Reach a target may have run and still be reached
local HIT_REACH = 9 -- studs from the dash's end a target may be and still be slashed

-- the line of sight from the caster's chest to a body's middle (walls and the arena block it, bodies don't)
local function canSee(from: Vector3, to: Vector3, params: RaycastParams): boolean
	return workspace:Raycast(from, to - from, params) == nil
end

function InfernalFrenzy.cast(ctx)
	local s = ctx.spell
	if not CastCharge.wait(ctx) then
		return
	end
	if not Targets.isAlive(ctx.caster) then
		return
	end
	local root: BasePart = ctx.root
	local params = Kit.params()
	local start = root.Position
	local face = Kit.flat(root.CFrame.LookVector)
	local g = Kit.ground(start, params, 2, 30)
	local hip = if g then start.Y - g.Y else 3

	-- the marks: nearest first
	local found = {}
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.isAlive(victim) and Targets.root(victim)
		if vRoot then
			local d = (vRoot.Position - start).Magnitude
			if d <= s.Reach and canSee(start + Vector3.new(0, 1.5, 0), vRoot.Position, params) then
				table.insert(found, { victim = victim, d = d })
			end
		end
	end
	table.sort(found, function(x, y)
		return x.d < y.d
	end)
	local marked: { Model } = {}
	for i = 1, math.min(#found, s.MaxTargets) do
		table.insert(marked, found[i].victim)
	end
	Kit.send("InfernalFrenzy", "mark", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true, -- (not a hit: ArenaBreak skips it)
		start = start,
		reach = s.Reach,
		targets = marked,
		count = #marked,
		markTime = s.MarkTime,
		startAt = workspace:GetServerTimeNow(),
	})
	task.wait(s.MarkTime)
	if not root.Parent or not Targets.isAlive(ctx.caster) then
		return
	end

	local at = start -- where the caster is (by the plan; a player's own computer moves them there)
	for i, victim in ipairs(marked) do
		if not root.Parent or not Targets.isAlive(ctx.caster) then
			return
		end
		local vRoot = Targets.isAlive(victim) and Targets.root(victim)
		local reachable = vRoot and (vRoot.Position - start).Magnitude <= s.Reach + SLACK
		local to = at
		local dir = face
		if vRoot and reachable then
			local off = Kit.flat(vRoot.Position - at)
			dir = if off == Vector3.zero then face else off
			local gp = Kit.ground(vRoot.Position, params, 3, 30)
			local y = if gp then gp.Y + hip else vRoot.Position.Y
			local spot = vRoot.Position - dir * s.StopShort
			to = Vector3.new(spot.X, y, spot.Z)
		end
		Kit.send("InfernalFrenzy", "dash", {
			caster = ctx.caster,
			spell = ctx.spellId,
			seq = ctx.seq,
			warning = true,
			index = i,
			start = at,
			to = to,
			dir = dir,
			victim = if reachable then victim else nil,
			time = s.DashTime,
		})
		if not ctx.player and to ~= at then
			local a, b = at, to
			task.spawn(function()
				Kit.follow(root, s.DashTime, function(k)
					return a:Lerp(b, 1 - (1 - k) ^ 2)
				end, dir)
			end)
		end
		task.wait(s.DashTime)
		at = to
		local hit = false
		vRoot = Targets.isAlive(victim) and Targets.root(victim)
		if reachable and vRoot and (vRoot.Position - to).Magnitude <= HIT_REACH then
			hit = HitService.hit(ctx.caster, victim, ctx.spellId, {
				from = to,
				dir = dir,
				point = vRoot.Position,
				damage = s.Damage,
			}) == "hit"
		end
		Kit.send("InfernalFrenzy", "slash", {
			caster = ctx.caster,
			spell = ctx.spellId,
			seq = ctx.seq,
			warning = true,
			index = i,
			at = to,
			dir = dir,
			victim = victim,
			hit = hit,
			last = i == #marked,
		})
		task.wait(s.SlashTime)
	end
	if #marked == 0 then
		task.wait(s.DashTime + s.SlashTime) -- (the flourish in place)
	end
	if not root.Parent or not Targets.isAlive(ctx.caster) then
		return
	end
	-- back to the start
	Kit.send("InfernalFrenzy", "back", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true,
		start = at,
		to = start,
		time = s.ReturnTime,
	})
	if not ctx.player and at ~= start then
		Kit.follow(root, s.ReturnTime, function(k)
			return at:Lerp(start, 1 - (1 - k) ^ 2)
		end, face)
	end
end

return InfernalFrenzy
