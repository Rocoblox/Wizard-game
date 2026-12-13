-- Form "AegisSanctum": Legendary A5 Aegis Sanctum (Angel, a tower shield and short sword, a dome of light). Vault:
-- Wizard Legendary Abilities.md "Batch 4", W-072. The server decides every hit; clients draw (client
-- Fx/AegisSanctum.luau).
--
-- Timeline after G (numbers in Config, PLACEHOLDER):
--   charge   WindUp s: shield and sword form, the wings wrap forward
--   rise     the shield is planted and the caster can't walk (CasterSpeed); a dome of Radius studs rises over RiseTime
--            s. Enemies inside take RiseDamage and are shoved out past its edge (RiseKnock).
--   hold     HoldTime s: the dome stands. Enemy spells are stopped on it (the Dome spell's own blocking,
--            DeflectService.addDome); an enemy who walks into it is pushed back out (no damage). For the last
--            GlowTime s its edge glows brighter (the warning).
--   burst    the dome shatters: everyone within BurstRadius takes Damage and is thrown out (Knockback).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local HitService = require(script.Parent.Parent.HitService)
local RagdollService = require(script.Parent.Parent.RagdollService)
local DeflectService = require(script.Parent.Parent.DeflectService)
local CasterSpeed = require(script.Parent.Parent.CasterSpeed)
local Kit = require(script.Parent.TechniqueKit)

local AegisSanctum = {}

local SHOVE_EVERY = 0.35 -- s between two shoves on the same body walking into the dome

-- every enemy within `radius` flat studs of `center` (and HitHeight up / 6 down), with the flat way out
local function inside(ctx, center: Vector3, radius: number): { { victim: Model, root: BasePart, away: Vector3 } }
	local s = ctx.spell
	local out = {}
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.isAlive(victim) and Targets.root(victim)
		if vRoot then
			local off = vRoot.Position - center
			local flat = Vector3.new(off.X, 0, off.Z)
			if flat.Magnitude <= radius and off.Y > -6 and off.Y < s.HitHeight then
				local away = if flat.Magnitude > 0.5 then flat.Unit else Kit.flat(ctx.root.CFrame.LookVector)
				table.insert(out, { victim = victim, root = vRoot, away = away })
			end
		end
	end
	return out
end

function AegisSanctum.cast(ctx)
	local s = ctx.spell
	local root: BasePart = ctx.root
	local dir = Kit.aimDir(ctx) -- the way the shield faces
	if not CastCharge.wait(ctx) then
		return
	end
	if not Targets.isAlive(ctx.caster) then
		return
	end
	local params = Kit.params()
	local center = Kit.ground(root.Position, params, 2, 12) or (root.Position - Vector3.new(0, 3, 0))
	local standing = s.RiseTime + s.HoldTime

	-- the plant and the rise
	CasterSpeed.hold(ctx.caster, 0, standing + 0.2, true)
	DeflectService.addDome(ctx.caster, ctx.spellId, s.Radius, standing)
	Kit.send("AegisSanctum", "rise", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true, -- (no step of this spell breaks the arena)
		center = center,
		dir = dir,
		radius = s.Radius,
		riseTime = s.RiseTime,
		holdTime = s.HoldTime,
		glowTime = s.GlowTime,
		burstRadius = s.BurstRadius,
		startAt = workspace:GetServerTimeNow(),
	})
	task.wait(s.RiseTime)
	if not Targets.isAlive(ctx.caster) then
		Kit.send("AegisSanctum", "fizzle", { caster = ctx.caster, spell = ctx.spellId, seq = ctx.seq, warning = true })
		return
	end
	local risen = {}
	for _, e in ipairs(inside(ctx, center, s.Radius)) do
		local outcome = HitService.hit(ctx.caster, e.victim, ctx.spellId, {
			from = e.root.Position - e.away * 2,
			dir = e.away,
			point = e.root.Position,
			damage = s.RiseDamage,
			knock = s.RiseKnock,
		})
		if outcome == "hit" then
			table.insert(risen, e.victim)
		end
	end
	if #risen > 0 then
		Kit.send("AegisSanctum", "shove", {
			caster = ctx.caster,
			spell = ctx.spellId,
			seq = ctx.seq,
			warning = true,
			victims = risen,
		})
	end

	-- the hold: anyone walking in is pushed back out
	local lastShove: { [Model]: number } = {}
	for _, v in ipairs(risen) do
		lastShove[v] = os.clock() + 0.6 -- (already flying out)
	end
	local glowSent = false
	local t0 = os.clock()
	while os.clock() - t0 < s.HoldTime do
		task.wait(0.1)
		if not Targets.isAlive(ctx.caster) then
			Kit.send(
				"AegisSanctum",
				"fizzle",
				{ caster = ctx.caster, spell = ctx.spellId, seq = ctx.seq, warning = true }
			)
			return
		end
		if not glowSent and os.clock() - t0 >= s.HoldTime - s.GlowTime then
			glowSent = true
			Kit.send(
				"AegisSanctum",
				"glow",
				{ caster = ctx.caster, spell = ctx.spellId, seq = ctx.seq, warning = true }
			)
		end
		for _, e in ipairs(inside(ctx, center, s.Radius - 0.5)) do
			if os.clock() - (lastShove[e.victim] or -99) >= SHOVE_EVERY then
				lastShove[e.victim] = os.clock()
				RagdollService.knock(e.victim, e.away * s.ShoveSpeed + Vector3.new(0, 12, 0), 0, 0.25)
			end
		end
	end

	-- the burst
	local hit = {}
	for _, e in ipairs(inside(ctx, center, s.BurstRadius)) do
		local outcome = HitService.hit(ctx.caster, e.victim, ctx.spellId, {
			from = center,
			dir = e.away,
			point = e.root.Position,
			damage = s.Damage,
		})
		if outcome == "hit" then
			table.insert(hit, e.victim)
		end
	end
	Kit.send("AegisSanctum", "burst", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true,
		center = center,
		radius = s.Radius,
		burstRadius = s.BurstRadius,
		victims = hit,
	})
end

return AegisSanctum
