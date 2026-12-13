-- Form "ChainsAbyss": Legendary D2 Chains of the Abyss (Demon, chains, lockdown). Vault: Wizard Legendary
-- Abilities.md "Batch 2", W-070. The server decides every hit; clients draw (client Fx/ChainsOfTheAbyss.luau).
--
-- Timeline after G (numbers in Config, PLACEHOLDER):
--   charge   WindUp s: red cracks at the caster's feet, chains coil up both arms
--   warn     WarnTime s: red cracks spread over a circle (Radius) at the point under the mouse at the press (pushed
--            out to MinRange / pulled in to MaxRange, on the ground), on every screen
--   bind     chains burst up: everyone inside takes BindDamage and is rooted RootTime s (can't walk or jump, can
--            still cast; nobody thrown)
--   drag     DragDelay s later the chains drag everyone still bound down: DragDamage, knocked flat (DragKnock).
--            Arena pieces in the circle break.
-- The caster stays where they are.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local HitService = require(script.Parent.Parent.HitService)
local StatusService = require(script.Parent.Parent.StatusService)
local Kit = require(script.Parent.TechniqueKit)
local HeavensLance = require(script.Parent.HeavensLance)

local ChainsAbyss = {}

local SLACK = 4 -- studs past the circle a bound body may be (pushed by something) and still be dragged

local function inside(point: Vector3, r: number, height: number, vRoot: BasePart): (boolean, Vector3)
	local off = vRoot.Position - point
	local flat = Vector3.new(off.X, 0, off.Z)
	return flat.Magnitude <= r and off.Y > -6 and off.Y < height, flat
end

function ChainsAbyss.cast(ctx)
	local s = ctx.spell
	local point, normal = HeavensLance.target(ctx, s.MinRange, s.MaxRange) -- locked at the press
	if not CastCharge.wait(ctx) then
		return
	end
	if not Targets.isAlive(ctx.caster) then
		return
	end
	local root: BasePart = ctx.root
	local dir = Kit.flat(point - root.Position)
	if dir == Vector3.zero then
		dir = Kit.aimDir(ctx)
	end
	Kit.send("ChainsOfTheAbyss", "warn", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true, -- (not a hit: ArenaBreak skips it)
		ground = point,
		normal = normal,
		radius = s.Radius,
		dir = dir,
		warnTime = s.WarnTime,
		startAt = workspace:GetServerTimeNow(),
	})
	task.wait(s.WarnTime)
	if not root.Parent or not Targets.isAlive(ctx.caster) then
		return
	end

	-- the bind
	local bound: { Model } = {}
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot then
			local ok, flat = inside(point, s.Radius, s.HitHeight, vRoot)
			if ok then
				local toward = if flat.Magnitude > 0.5 then -flat.Unit else dir
				local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = vRoot.Position - toward,
					dir = toward,
					point = vRoot.Position,
					damage = s.BindDamage,
					noKnock = true, -- (held in place, not thrown)
				})
				if outcome == "hit" then
					StatusService.stun(victim, s.RootTime, true) -- (the chains are drawn instead of a Shock)
					table.insert(bound, victim)
				end
			end
		end
	end
	Kit.send("ChainsOfTheAbyss", "bind", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true,
		ground = point,
		normal = normal,
		radius = s.Radius,
		victims = bound,
		root = s.RootTime,
		dragDelay = s.DragDelay,
	})
	task.wait(s.DragDelay)

	-- the drag down (it happens even if the caster fell: the chains are already up)
	local dragged: { Model } = {}
	for _, victim in ipairs(bound) do
		local vRoot = Targets.isAlive(victim) and Targets.root(victim)
		if vRoot then
			local ok = inside(point, s.Radius + SLACK, s.HitHeight, vRoot)
			if ok then
				local flat = Kit.flat(point - vRoot.Position)
				local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = vRoot.Position + Vector3.new(0, 3, 0),
					dir = if flat == Vector3.zero then dir else flat,
					point = vRoot.Position,
					damage = s.DragDamage,
					knock = s.DragKnock,
				})
				if outcome == "hit" then
					table.insert(dragged, victim)
				end
			end
		end
	end
	Kit.send("ChainsOfTheAbyss", "drag", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		point = point, -- (ArenaBreak breaks the arena within radius of point)
		normal = normal,
		radius = s.Radius,
		victims = dragged,
		stay = s.LeftoverStay,
	})
end

return ChainsAbyss
