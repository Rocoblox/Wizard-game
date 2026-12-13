-- Form "MercyRadiance": Legendary A8 Mercy's Radiance (Angel, a sceptre, a wide cone of light). Vault: Wizard
-- Legendary Abilities.md "Batch 3", W-071. The server decides every hit; clients draw (client Fx/MercysRadiance.luau).
--
-- Timeline after G (numbers in Config, PLACEHOLDER):
--   charge   WindUp s: the sceptre forms, wings open
--   warn     WarnTime s: a fan of light (Length studs, ConeAngle degrees wide) on the ground in front, along the aim
--            locked at the press, on every screen
--   wave     a wave of light sweeps out over WaveTime s: everyone in the fan is hit as it reaches them (Damage),
--            dazzled (a white screen for DazzleTime s) and shoved back (Knockback). The caster heals Heal HP.
-- Walls don't stop the light (it is a blinding flash, not a projectile).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local HitService = require(script.Parent.Parent.HitService)
local StatusService = require(script.Parent.Parent.StatusService)
local Remotes = require(script.Parent.Parent.Remotes)
local Kit = require(script.Parent.TechniqueKit)

local MercyRadiance = {}

-- A longer Dazzle than Flash's (client/ShadowVision.luau follows whatever end time is stamped).
local function dazzle(victim: Model, time: number)
	victim:SetAttribute("DazzleUntil", workspace:GetServerTimeNow() + time)
	Remotes.SpellFx:FireAllClients("Status", { victim = victim, effect = "Dazzle", time = time })
end

function MercyRadiance.cast(ctx)
	local s = ctx.spell
	local root: BasePart = ctx.root
	local dir = Kit.aimDir(ctx) -- locked at the press
	if not CastCharge.wait(ctx) then
		return
	end
	if not Targets.isAlive(ctx.caster) then
		return
	end
	local origin = root.Position
	Kit.send("MercysRadiance", "warn", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true, -- (not a hit: ArenaBreak skips it)
		origin = origin,
		dir = dir,
		length = s.Length,
		angle = s.ConeAngle,
		warnTime = s.WarnTime,
		startAt = workspace:GetServerTimeNow(),
	})
	task.wait(s.WarnTime)
	if not root.Parent or not Targets.isAlive(ctx.caster) then
		return
	end
	origin = root.Position
	Kit.send("MercysRadiance", "wave", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true,
		origin = origin,
		dir = dir,
		length = s.Length,
		angle = s.ConeAngle,
		waveTime = s.WaveTime,
	})
	StatusService.heal(ctx.caster, s.Heal)
	local cosHalf = math.cos(math.rad(s.ConeAngle / 2))
	local done = { [ctx.caster] = true }
	local t0 = os.clock()
	while true do
		task.wait()
		local reach = s.Length * math.clamp((os.clock() - t0) / s.WaveTime, 0, 1)
		for _, victim in ipairs(Targets.all()) do
			local vRoot = not done[victim] and Targets.root(victim)
			if vRoot then
				local off = vRoot.Position - origin
				local flat = Vector3.new(off.X, 0, off.Z)
				local d = flat.Magnitude
				local inCone = d < 2 or flat.Unit:Dot(dir) >= cosHalf
				if d <= reach and inCone and off.Y > -6 and off.Y < s.HitHeight then
					done[victim] = true
					local away = if d > 0.5 then flat.Unit else dir
					local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
						from = vRoot.Position - away * 2,
						dir = away,
						point = vRoot.Position,
						damage = s.Damage,
					})
					if outcome == "hit" then
						dazzle(victim, s.DazzleTime)
					end
				end
			end
		end
		if reach >= s.Length then
			break
		end
	end
end

return MercyRadiance
