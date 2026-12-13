-- What happens when a spell touches a body. The server is the only one that decides this.
--   1. Is the victim knocked down? Then their down-shield takes it: nothing happens (W-028).
--   2. Was the victim's deflect wave out, facing the spell? Then it is deflected (W-032).
--   3. Otherwise: damage, a damage number for the attacker, and the spell's push / ragdoll.
-- Legendaries / Mythics (Category "Ultimate", W-064 – W-067):
--   - a player casting one can't be hurt, slowed, ragdolled or interrupted (attribute UltimateCasting);
--   - their hits ignore the down-shield (1.), but one cast deals at most Config.Ultimate.DamageCapPerCast to one
--     player in total (cast id = the caster's UltimateCastId attribute);
--   - damage fills the Ultimate meter: the attacker's for damage dealt to another player (not with an Ultimate),
--     the victim's for damage taken (PlayerSpells.addMeter).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(script.Parent.Remotes)
local StatusService = require(script.Parent.StatusService)
local RagdollService = require(script.Parent.RagdollService)
local DeflectService = require(script.Parent.DeflectService)
local CastCharge = require(script.Parent.CastCharge)
local PlayerSpells = require(script.Parent.PlayerSpells)

local HitService = {}

local spells = Config.Spells
local ultCfg = Config.Ultimate

-- Damage each victim has taken from the current Ultimate cast: victim -> { cast = "<caster>|<id>", dealt = n }
local ultDealt: { [Model]: { cast: string, dealt: number } } = setmetatable({}, { __mode = "k" }) :: any

local function now()
	return workspace:GetServerTimeNow()
end

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.zero
end

-- Does this spell hold its victim still (Freeze, Root)? Then it must not knock them down too (W-055).
local function holds(spell): boolean
	local hold = Config.Combat.HitKnockdown.HoldEffects
	if spell.Effect and hold[spell.Effect] then
		return true
	end
	for _, e in ipairs(spell.ExtraEffects or {}) do
		if hold[e] then
			return true
		end
	end
	return false
end

-- Is the victim's deflect wave out and facing the point the spell came from?
function HitService.isBlocked(victim: Model, from: Vector3): boolean
	if DeflectService.domeBlocks(victim, from) then
		return true -- a Dome (Technique) stops spells coming at its owner from outside it, from any side
	end
	if (victim:GetAttribute("BlockUntil") or 0) < now() then
		return false
	end
	local root = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end
	local toAttack = flat(from - root.Position)
	if toAttack == Vector3.zero then
		return true
	end
	local facing = flat(root.CFrame.LookVector)
	local angle = math.deg(math.acos(math.clamp(facing:Dot(toAttack), -1, 1)))
	return angle <= spells.List.Block.Arc / 2
end

-- info.from: where the spell came from; info.dir: push direction; info.force: 0..1 multiplier;
-- info.point: where on the body it hit (for effects)
function HitService.hit(attackerChar: Model, victim: Model, spellId: string, info): string?
	if victim == attackerChar then
		return nil
	end
	local hum = victim:FindFirstChildOfClass("Humanoid")
	local root = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hum or not root or hum.Health <= 0 then
		return nil
	end
	if victim:GetAttribute("Burrowed") then
		return nil -- underground (Burrow): can't be hit
	end
	local spell = spells.List[spellId]
	local point = info.point or root.Position
	local isUlt = spell.Category == "Ultimate"

	if victim:GetAttribute("UltimateCasting") then
		return "immune" -- casting a Legendary / Mythic: nothing touches them (W-064)
	end

	if victim:GetAttribute("Ragdolled") and not isUlt then -- (Legendary hits ignore the down-shield, W-067)
		Remotes.SpellFx:FireAllClients("DownShieldHit", { victim = victim, point = point, from = info.from })
		return "shielded"
	end

	if (victim:GetAttribute("DomeUntil") or 0) > now() then
		-- owner rule (2026-12-10): while their Dome is up nothing hurts or knocks its owner, from any side
		DeflectService.deflected(victim, point, info.from, spellId)
		return "blocked"
	end

	if HitService.isBlocked(victim, info.from) then
		DeflectService.deflected(victim, point, info.from, spellId)
		return "blocked"
	end

	StatusService.release(victim) -- a hit pops a Bubble (it falls out, then takes the hit)

	local force = info.force or 1
	local damage = info.damage or spell.Damage -- (info.damage: a wall's advance or crash, a cloud's lash)
	if isUlt then
		-- one cast never deals more than the cap to one player (W-065, W-067)
		local cast = attackerChar:GetFullName() .. "|" .. tostring(attackerChar:GetAttribute("UltimateCastId") or 0)
		local rec = ultDealt[victim]
		if not rec or rec.cast ~= cast then
			rec = { cast = cast, dealt = 0 }
			ultDealt[victim] = rec
		end
		damage = math.min(damage, ultCfg.DamageCapPerCast - rec.dealt)
		if damage <= 0 then
			return nil -- already took the most this cast can deal
		end
		rec.dealt += damage
	end
	hum:TakeDamage(damage)
	CastCharge.interrupt(victim) -- a hit cancels the spell the victim was charging (W-037)
	victim:SetAttribute("LastHitAt", now()) -- combat timer for returning to the hub (W-019)
	-- W-055: a shove that follows this hit (the form's own push) is raised to a knockdown in RagdollService,
	-- unless the spell holds its victim still (Freeze, Root, a trap)
	victim:SetAttribute("KnockHitAt", if holds(spell) or spell.Trap then 0 else now())
	local attacker = Players:GetPlayerFromCharacter(attackerChar)
	victim:SetAttribute("LastHitBy", if attacker then attacker.UserId else 0)
	if attacker then
		Remotes.DamageNumber:FireClient(attacker, victim, damage, point)
		PlayerSpells.onHit(attacker, victim, spellId) -- Coins for landing it (W-052)
	end
	-- the Ultimate meter (W-067): dealt to another player (not with an Ultimate), and taken
	local victimPlayer = Players:GetPlayerFromCharacter(victim)
	if attacker and victimPlayer and attacker ~= victimPlayer and not isUlt then
		PlayerSpells.addMeter(attacker, damage * ultCfg.FillPerDamageDealt)
	end
	if victimPlayer then
		PlayerSpells.addMeter(victimPlayer, damage * ultCfg.FillPerDamageTaken)
	end
	local kb = info.knock or spell.Knockback -- (info.knock: the same, with their own push)
	local dir = flat(info.dir or (root.Position - info.from))
	-- every screen draws the hit, and the body's reaction to it (client/HitPose.luau)
	Remotes.SpellFx:FireAllClients("BodyHit", {
		victim = victim,
		point = point,
		spell = spellId,
		dir = dir,
		down = RagdollService.canRagdoll(victim)
			and (
				(Config.Combat.HitKnockdown.Enabled and not holds(spell) and not spell.Trap)
				or (kb ~= nil and (kb.Ragdoll > 0 or spell.Effect == "Launch"))
			),
	})
	if kb and not info.noKnock then -- (noKnock: a Wind Orb catches you; it throws you later)
		local velocity = dir * kb.Push * force + Vector3.new(0, kb.Up * force, 0)
		local ragdoll, tumble = kb.Ragdoll, kb.Tumble
		-- a combo's Knockback / Launch effect makes the hit itself stronger (StatusService)
		-- (a hook's pull is aimed to stop in front of the caster, so Knockback must not make it overshoot:
		-- Gale Lasso yanks harder through its own Knockback numbers instead)
		local effect = if info.pull and spell.Effect == "Knockback" then nil else spell.Effect
		velocity, ragdoll, tumble = StatusService.shapeHit(effect, velocity, ragdoll, tumble)
		RagdollService.knock(victim, velocity, ragdoll, kb.PushTime, tumble)
	end
	-- W-055: every ability hit knocks down. A hit with no push of its own (a zap, a beam tick, a cloud) gets a
	-- light knockdown here; one that only shoved (Ragdoll 0) was already raised inside RagdollService.knock.
	-- Spells that hold the victim still (Freeze, Root, a trap) and hits whose form moves the body itself
	-- (noKnock) are left alone.
	local kd = Config.Combat.HitKnockdown
	if kd.Enabled and not kb and not info.noKnock and not spell.Trap and not holds(spell) then
		RagdollService.knock(victim, dir * kd.Push + Vector3.new(0, kd.Up, 0), kd.Ragdoll, 0.2)
	end
	if spell.Effect then
		StatusService.apply(victim, spell.Effect, attackerChar, damage, true) -- Burn, Slow, Soaked... (Heal: share of damage)
	end
	-- Rare reactions with two effects (Mud: Slow + Soaked, Ink: Blind + Slow...): the second ones go in ExtraEffects
	for _, extra in ipairs(spell.ExtraEffects or {}) do
		StatusService.apply(victim, extra, attackerChar, damage, true)
	end
	return "hit"
end

return HitService
