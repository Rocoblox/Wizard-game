-- Form "Chain" (Chain Shock = Lightning + Water, a Rare Reaction cast alone; Wizard Combo Spells §4 row 16):
-- "Lightning that jumps between nearby players". Effect: Shock (chains).
--
-- In plain words: after the charge, lightning strikes instantly from the palm into the body nearest the aim
-- (within SnapRadius of it, Range of the caster, with a clear line), or the ground there if nobody is near. From
-- the first body it JUMPS to the nearest body within Reach that it hasn't hit yet, again and again (at most Jumps
-- jumps, JumpDelay seconds apart). Each body is hit once: Damage x Falloff per jump, a jolt, and Shocked.
--
-- The chaining is the reusable "chaining Shock" effect (Phase E wave 2): Chain.jump(ctx, from, firstVictim, opts)
-- carries any spell's hit on from a body to its neighbours (Thunderstorm, Soaked's "next Lightning hit chains"
-- can use it later). Every screen draws each link (SpellFx "SpellStep", client Fx/ChainShock.luau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)
local DeflectService = require(script.Parent.Parent.DeflectService)

local Chain = {}

local function params(ignore: { Instance }): RaycastParams
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.FilterDescendantsInstances = ignore
	return p
end

-- The chaining Shock. From `victim` (already hit), jump to the nearest body within opts.Reach (clear line, not
-- yet in `done`, never the caster), hit it for opts.Damage x opts.Falloff^n, repeat up to opts.Jumps times,
-- opts.JumpDelay s apart. `done` = bodies already struck (a table used as a set). Each link is sent to every
-- screen as SpellStep "jump" { from, to, fromBody, victim, outcome, n } (fx = opts.fx, default the spell id; the
-- client's Fx/ChainShock.luau `link` draws a link for any spell). Only a real hit carries the chain on.
function Chain.jump(ctx, victim: Model, done: { [Model]: boolean }, opts)
	local current = victim
	for n = 1, opts.Jumps do
		task.wait(opts.JumpDelay)
		local cRoot = Targets.root(current)
		if not cRoot then
			return
		end
		local best, bestDist = nil, opts.Reach
		for _, other in ipairs(Targets.all()) do
			local oRoot = other ~= ctx.caster and not done[other] and Targets.isAlive(other) and Targets.root(other)
			if oRoot then
				local d = (oRoot.Position - cRoot.Position).Magnitude
				if
					d <= bestDist
					and not workspace:Raycast(
						cRoot.Position,
						oRoot.Position - cRoot.Position,
						params({ ctx.caster, current, other })
					)
				then
					best, bestDist = other, d
				end
			end
		end
		if not best then
			return
		end
		done[best] = true
		local bRoot = Targets.root(best) :: BasePart
		local outcome = HitService.hit(ctx.caster, best, ctx.spellId, {
			from = cRoot.Position,
			dir = bRoot.Position - cRoot.Position,
			point = bRoot.Position,
			damage = math.max(1, math.floor(opts.Damage * opts.Falloff ^ n + 0.5)),
			knock = opts.Knock, -- (optional own push; Epic Lightning Cluster Bomb's arcs only jolt)
		})
		Remotes.SpellFx:FireAllClients("SpellStep", {
			spell = ctx.spellId,
			fx = opts.fx or ctx.spellId, -- which client look draws the link (default Fx/<spell id>.luau)
			step = "jump",
			caster = ctx.caster,
			from = cRoot.Position,
			to = bRoot.Position,
			fromBody = current,
			victim = best,
			outcome = outcome,
			n = n,
		})
		if outcome ~= "hit" then
			return -- deflected or on a down-shield: the chain stops there
		end
		current = best
	end
end

function Chain.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	if not Targets.isAlive(ctx.caster) or ctx.caster:GetAttribute("Ragdolled") then
		return
	end
	local spell = ctx.spell
	local origin: Vector3 = ctx.origin
	local aim: Vector3 = ctx.aim
	if (aim - origin).Magnitude > spell.Range then
		aim = origin + (aim - origin).Unit * spell.Range
	end
	-- the first body: nearest the aim (like Zap)
	local first, firstDist = nil, spell.SnapRadius
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot then
			local d = (vRoot.Position - aim).Magnitude
			if
				d <= firstDist
				and (vRoot.Position - origin).Magnitude <= spell.Range + 2
				and not workspace:Raycast(origin, vRoot.Position - origin, params({ ctx.caster, victim }))
			then
				first, firstDist = victim, d
			end
		end
	end
	local point, normal, outcome
	if first then
		point = (Targets.root(first) :: BasePart).Position
		normal = (origin - point).Unit
	else
		local dir = aim - origin
		local hit = workspace:Raycast(origin, dir.Unit * (dir.Magnitude + 3), params({ ctx.caster }))
		point = if hit then hit.Position else aim
		normal = if hit then hit.Normal else Vector3.yAxis
		first = hit and Targets.fromPart(hit.Instance)
	end
	-- a deflect wave on the line catches it (W-032)
	local blocker, at = DeflectService.catch(ctx.caster, origin, point)
	if blocker and at then
		DeflectService.deflected(blocker, at, origin, ctx.spellId)
		Remotes.SpellFx:FireAllClients("SpellStep", {
			spell = ctx.spellId,
			fx = ctx.spellId,
			step = "strike",
			caster = ctx.caster,
			from = origin,
			point = at,
			normal = (origin - at).Unit,
		})
		return
	end
	if first then
		outcome = HitService.hit(ctx.caster, first, ctx.spellId, { from = origin, dir = point - origin, point = point })
	end
	Remotes.SpellFx:FireAllClients("SpellStep", {
		spell = ctx.spellId,
		fx = ctx.spellId,
		step = "strike",
		caster = ctx.caster,
		from = origin,
		point = point,
		normal = normal,
		victim = first,
		outcome = outcome,
	})
	if first and outcome == "hit" then
		Chain.jump(ctx, first, { [first] = true }, spell.Chain)
	end
end

return Chain
