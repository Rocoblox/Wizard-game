-- Form "BrimstoneTrident": Legendary D5 Brimstone Trident (Demon, trident, launcher). Vault: Wizard Legendary
-- Abilities.md "Batch 2", W-070. The server decides every hit; clients draw (client Fx/BrimstoneTrident.luau).
--
-- Timeline after G (numbers in Config, PLACEHOLDER):
--   charge   WindUp s: lava drips upward into the hand and hardens into the trident; a crown of horns
--   warn     WarnTime s: a ring of steaming vents (Radius) cracks open at the point under the mouse at the press
--            (pushed out to MinRange / pulled in to MaxRange, on the ground) on every screen; the trident raised
--   erupt    the trident is driven into the ground: fire geysers blow, everyone inside takes Damage and is thrown
--            high into the air (Knockback). Arena pieces in the ring break.
-- The caster stays where they are.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local HitService = require(script.Parent.Parent.HitService)
local Kit = require(script.Parent.TechniqueKit)
local HeavensLance = require(script.Parent.HeavensLance)

local BrimstoneTrident = {}

function BrimstoneTrident.cast(ctx)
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
	Kit.send("BrimstoneTrident", "warn", {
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
	local hits = {}
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot then
			local off = vRoot.Position - point
			local flat = Vector3.new(off.X, 0, off.Z)
			if flat.Magnitude <= s.Radius and off.Y > -6 and off.Y < s.HitHeight then
				local away = if flat.Magnitude > 0.5 then flat.Unit else dir
				local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = vRoot.Position - away - Vector3.new(0, 3, 0),
					dir = away,
					point = vRoot.Position,
					damage = s.Damage,
				})
				if outcome == "hit" then
					table.insert(hits, victim)
				end
			end
		end
	end
	Kit.send("BrimstoneTrident", "erupt", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		point = point, -- (ArenaBreak breaks the arena within radius of point)
		normal = normal,
		radius = s.Radius,
		dir = dir,
		victims = hits,
		stay = s.LeftoverStay,
	})
end

return BrimstoneTrident
