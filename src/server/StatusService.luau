-- Status effects that Elements add when they are mixed into a combo spell (Wizard Combo Spells §2,
-- Wizard Base Spells "Effect it adds to combos"). A combo spell names its effect in Config ("Effect").
--   Burn      small damage every few moments for a short time (Fire)
--   Slow      walks slower for a moment (Frost); StrongSlow: heavier and longer (Mud, Rare)
--   Root      feet stuck in the ground, can still turn and cast (Sinkhole, Rare), then immune for a bit
--   Soaked    wet for a while: sets up Frost and Lightning reactions later (Water)
--   Freeze    frozen in a block of ice, can't move for a moment (Ice Wall, W-040), then immune for a bit
--   Shock     "very short freeze" (Lightning): can't walk or jump for a split second, then immune for a bit
--             so nobody gets stun-locked. The hit's push still lands (it holds the legs, not the body).
--   Blind     the victim's own screen goes dark for a moment (Shadow): a server-time stamp "BlindUntil" on the
--             body that their computer reads (client/ShadowVision.luau); a new Blind restarts the timer
--   Pull      dragged toward a point for a moment (Magnet, Hurricane; StatusService.pull, Rare)
--   Speed     the caster walks faster for a moment (Aurora, Rare)
--   Knockback / Launch change the hit itself (HitService), not a lasting state.
-- The server owns every status; clients only draw it (SpellFx "Status").
-- Every number is in Config.Spells.Effects and is a PLACEHOLDER (W-015).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(script.Parent.Remotes)
local RagdollService = require(script.Parent.RagdollService) -- (Pull drags bodies with short shoves)

local StatusService = {}

local effects = Config.Spells.Effects
local slowUntil: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local shockUntil: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
-- Root (Sinkhole, Phase E Rare): feet stuck; slowScale: the walk speed scale of the slow running now (Slow or
-- StrongSlow), so a shock or root ending puts the right slow back
local rootUntil: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local slowScale: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

-- legs held by a Shock or a Root right now (walk speed stays 0)
local function legsHeld(victim: Model): boolean
	local t = workspace:GetServerTimeNow()
	return (shockUntil[victim] or 0) > t or (rootUntil[victim] or 0) > t
end

-- the walk speed a body goes back to when nothing holds its legs: its base, or slowed if a slow is still running
local function freeWalkSpeed(victim: Model): number
	local base = victim:GetAttribute("BaseWalkSpeed")
	local slowed = (slowUntil[victim] or 0) > workspace:GetServerTimeNow()
	return if slowed then base * (slowScale[victim] or effects.Slow.SpeedScale) else base
end

local function now()
	return workspace:GetServerTimeNow()
end

-- kind: "Burn", or a Fire Reaction's variant (Rare): "LongBurn" (Dark Flame: burns for longer) or "StrongBurn"
-- (Lava: burns harder). Same system, other numbers (Config.Spells.Effects). A new burn on a burning body doesn't
-- stack: it refills the ticks left (and the stronger burn wins) while the ticking keeps its rhythm, so something
-- that keeps re-lighting you (Lava's pool, Steam's cloud) keeps you burning instead of resetting the first tick.
type BurnState = { left: number, e: any, attacker: Model? }
local burning: { [Model]: BurnState } = setmetatable({}, { __mode = "k" }) :: any

local function burn(victim: Model, attacker: Model?, kind: string?)
	local e = effects[kind or "Burn"] or effects.Burn
	local st = burning[victim]
	if st then
		st.left = math.max(st.left, e.Ticks)
		if e.Damage / e.Every >= st.e.Damage / st.e.Every then
			st.e = e
		end
		st.attacker = attacker or st.attacker
		return e.Ticks * e.Every
	end
	local state: BurnState = { left = e.Ticks, e = e, attacker = attacker }
	burning[victim] = state
	local hum = victim:FindFirstChildOfClass("Humanoid")
	task.spawn(function()
		while state.left > 0 do
			task.wait(state.e.Every)
			if burning[victim] ~= state or not hum or hum.Health <= 0 or not victim.Parent then
				break
			end
			state.left -= 1
			if RagdollService.isProtected(victim) then
				continue -- down or inside their Dome: the burn doesn't hurt (owner rule 2026-12-10)
			end
			hum:TakeDamage(state.e.Damage)
			local player = state.attacker and Players:GetPlayerFromCharacter(state.attacker)
			if player then
				Remotes.DamageNumber:FireClient(player, victim, state.e.Damage, (victim:GetPivot()).Position)
			end
		end
		if burning[victim] == state then
			burning[victim] = nil
		end
	end)
	return e.Ticks * e.Every
end

local function slow(victim: Model, kind: string?)
	local e = effects[kind or "Slow"] or effects.Slow
	local hum = victim:FindFirstChildOfClass("Humanoid")
	if not hum then
		return 0
	end
	if victim:GetAttribute("BaseWalkSpeed") == nil then
		victim:SetAttribute("BaseWalkSpeed", hum.WalkSpeed)
	end
	local base = victim:GetAttribute("BaseWalkSpeed")
	local untilT = now() + e.Time
	slowUntil[victim] = untilT
	slowScale[victim] = e.SpeedScale
	if not legsHeld(victim) then
		hum.WalkSpeed = base * e.SpeedScale
	end
	task.delay(e.Time, function()
		if slowUntil[victim] == untilT and hum.Parent then
			slowUntil[victim] = nil
			slowScale[victim] = nil
			if not legsHeld(victim) then
				hum.WalkSpeed = base
			end
		end
	end)
	return e.Time
end

-- Root (Earth + Shadow reaction, Sinkhole; Combo Spells §2 "feet stuck, can still cast"): no walking or jumping for
-- Root.Time, the wizard can still turn and cast; then can't be rooted again for Root.Immune seconds (no root-lock).
-- Returns 0 when it didn't root (immune).
local function rootFeet(victim: Model): number
	local e = effects.Root
	local hum = victim:FindFirstChildOfClass("Humanoid")
	if not hum or (victim:GetAttribute("RootImmuneUntil") or 0) > now() then
		return 0
	end
	if victim:GetAttribute("BaseWalkSpeed") == nil then
		victim:SetAttribute("BaseWalkSpeed", hum.WalkSpeed)
	end
	if victim:GetAttribute("BaseJumpHeight") == nil then
		victim:SetAttribute("BaseJumpHeight", hum.JumpHeight)
	end
	local untilT = now() + e.Time
	rootUntil[victim] = untilT
	victim:SetAttribute("RootedUntil", untilT)
	victim:SetAttribute("RootImmuneUntil", untilT + e.Immune)
	hum.WalkSpeed = 0
	hum.JumpHeight = 0
	task.delay(e.Time, function()
		if rootUntil[victim] ~= untilT or not hum.Parent then
			return
		end
		rootUntil[victim] = nil
		victim:SetAttribute("RootedUntil", 0)
		if legsHeld(victim) then
			return -- a Shock still holds the legs: it puts them back itself
		end
		hum.WalkSpeed = freeWalkSpeed(victim)
		hum.JumpHeight = victim:GetAttribute("BaseJumpHeight")
	end)
	return e.Time
end

-- Freeze (W-040): the body is held still (anchored) for Freeze.Time, then can't be frozen again for
-- Freeze.Immune seconds. Returns 0 when it didn't freeze (immune, down, already trapped).
local function freeze(victim: Model): number
	local e = effects.Freeze
	local root = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	if
		not root
		or victim:GetAttribute("Ragdolled")
		or (victim:GetAttribute("FreezeImmuneUntil") or 0) > now()
		or (victim:GetAttribute("TrappedUntil") or 0) > now()
	then
		return 0
	end
	local untilT = now() + e.Time
	victim:SetAttribute("FrozenUntil", untilT)
	victim:SetAttribute("FreezeImmuneUntil", untilT + e.Immune)
	root.AssemblyLinearVelocity = Vector3.zero
	root.Anchored = true
	task.delay(e.Time, function()
		if victim:GetAttribute("FrozenUntil") == untilT then
			victim:SetAttribute("FrozenUntil", 0)
			if root.Parent and (victim:GetAttribute("TrappedUntil") or 0) <= now() then
				root.Anchored = false
			end
		end
	end)
	return e.Time
end

-- Shock (Lightning): legs locked for Shock.Time (no walking or jumping), then can't be shocked again for
-- Shock.Immune seconds. Unlike Freeze the body isn't anchored, so the hit's jolt still pushes it.
-- Returns 0 when it didn't shock (immune).
local function shock(victim: Model, time: number?): number
	local e = effects.Shock
	local hum = victim:FindFirstChildOfClass("Humanoid")
	-- (a body the same hit knocked down is still shocked: the crackle shows and the legs stay locked)
	-- (a given time is a Legendary's stun: it skips the Shock immunity)
	if not hum or (not time and (victim:GetAttribute("ShockImmuneUntil") or 0) > now()) then
		return 0
	end
	local length = time or e.Time
	if victim:GetAttribute("BaseWalkSpeed") == nil then
		victim:SetAttribute("BaseWalkSpeed", hum.WalkSpeed)
	end
	if victim:GetAttribute("BaseJumpHeight") == nil then
		victim:SetAttribute("BaseJumpHeight", hum.JumpHeight)
	end
	local untilT = now() + length
	shockUntil[victim] = untilT
	victim:SetAttribute("ShockedUntil", untilT)
	victim:SetAttribute("ShockImmuneUntil", untilT + e.Immune)
	hum.WalkSpeed = 0
	hum.JumpHeight = 0
	task.delay(length, function()
		if shockUntil[victim] ~= untilT or not hum.Parent then
			return
		end
		shockUntil[victim] = nil
		victim:SetAttribute("ShockedUntil", 0)
		if legsHeld(victim) then
			return -- still rooted (Sinkhole): the root puts the legs back when it ends
		end
		hum.WalkSpeed = freeWalkSpeed(victim)
		hum.JumpHeight = victim:GetAttribute("BaseJumpHeight")
	end)
	return length
end

-- ===== Pull and Speed (Reactions only, Wizard Combo Spells §2; Phase E Rare, Lightning + Wind helper) =====

-- Speed (Aurora): the body walks Speed.SpeedScale x faster for Speed.Time s; a new Speed restarts the timer.
-- Kept up by a 0.1 s watch instead of set once, so a Slow, Shock or Root that starts or ends meanwhile still wins
-- (they set the walk speed themselves; Speed only raises it while the legs are free and nothing slows them).
-- "SpeedUntil" (server time) on the body lets every screen draw it (client Fx/Aurora.luau). PLACEHOLDER numbers.
local speedUntil: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local function speed(char: Model): number
	local e = effects.Speed
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not e or not hum or hum.Health <= 0 then
		return 0
	end
	if char:GetAttribute("BaseWalkSpeed") == nil then
		char:SetAttribute("BaseWalkSpeed", hum.WalkSpeed)
	end
	local running = (speedUntil[char] or 0) > now()
	speedUntil[char] = now() + e.Time
	char:SetAttribute("SpeedUntil", speedUntil[char])
	if running then
		return e.Time -- the watch below is still going and picks up the new end
	end
	local function free(): boolean
		return not legsHeld(char) and (slowUntil[char] or 0) <= now()
	end
	task.spawn(function()
		while hum.Parent and hum.Health > 0 and (speedUntil[char] or 0) > now() do
			if free() then
				hum.WalkSpeed = char:GetAttribute("BaseWalkSpeed") * e.SpeedScale
			end
			task.wait(0.1)
		end
		speedUntil[char] = nil
		if hum.Parent and free() then
			hum.WalkSpeed = char:GetAttribute("BaseWalkSpeed")
		end
	end)
	return e.Time
end

-- Pull ("dragged toward a point": Magnet, Hurricane; Techniques that pull may reuse it). For p.Time seconds the
-- victim is dragged (flat) toward `point` at up to p.Speed studs/s by short repeated shoves (RagdollService.knock
-- without a knockdown), stopping p.StopAt studs from it; p.Swirl (0..1) adds a sideways spin round the point.
-- Never on a knocked-down, frozen or trapped body (they skip those moments). One pull per body: a new one replaces
-- it. "PullPoint" / "PullUntil" on the body let every screen draw it. p defaults to Config.Spells.Effects.Pull.
local pullToken: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
function StatusService.pull(victim: Model, point: Vector3, p: any?)
	local e = p or effects.Pull
	local hrp = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp or not e or victim:GetAttribute("Burrowed") or RagdollService.isProtected(victim) then
		return -- (down or inside their Dome: not pulled, owner rule 2026-12-10)
	end
	local token = (pullToken[victim] or 0) + 1
	pullToken[victim] = token
	victim:SetAttribute("PullPoint", point)
	victim:SetAttribute("PullUntil", now() + e.Time)
	Remotes.SpellFx:FireAllClients("Status", { victim = victim, effect = "Pull", time = e.Time, point = point })
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < e.Time and pullToken[victim] == token and hrp.Parent do
			local stuck = victim:GetAttribute("Ragdolled")
				or (victim:GetAttribute("FrozenUntil") or 0) > now()
				or (victim:GetAttribute("TrappedUntil") or 0) > now()
			local o = point - hrp.Position
			local f = Vector3.new(o.X, 0, o.Z)
			local d = f.Magnitude
			if not stuck and d > e.StopAt then
				local dir = f.Unit
				local v = dir * math.min(e.Speed, (d - e.StopAt) / 0.15)
				if e.Swirl then
					v += Vector3.new(-dir.Z, 0, dir.X) * e.Speed * e.Swirl
				end
				RagdollService.knock(victim, v, 0, 0.14, nil)
			end
			task.wait(0.1)
		end
	end)
end

-- Apply a combo spell's lasting effect to a victim that was really hit (not blocked or shielded).
-- Give a wizard a few HP back (Light: Heal, Light Barrier's shelter; W-034: small heals only). Every screen draws a
-- soft heal glow on them (SpellFx "Status" "Heal", client Fx/Heal.luau). Returns the HP really given.
function StatusService.heal(char: Model, amount: number): number
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or amount <= 0 then
		return 0
	end
	local before = hum.Health
	hum.Health = math.min(hum.MaxHealth, before + amount)
	Remotes.SpellFx:FireAllClients("Status", { victim = char, effect = "Heal", time = 0.8, amount = amount })
	return hum.Health - before
end

-- amount: the damage the hit dealt (only Heal uses it: the caster gets a share of it back).
-- sameHit: HitService passes true for the effects of the hit that just knocked the victim down (it already
-- checked they weren't down or domed before it landed), so a Launch + Slow spell still slows them.
function StatusService.apply(victim: Model, effect: string, attacker: Model?, amount: number?, sameHit: boolean?)
	local time = 0
	if effect == "Speed" and attacker and attacker ~= victim then
		-- Aurora ("speeds you up", Wizard Combo Spells row 22): an Aurora attack that hits someone speeds up
		-- its CASTER, never the one it hit (like Heal; Epic batch 13)
		victim = attacker
	end
	if not sameHit and attacker ~= victim and effect ~= "Heal" and RagdollService.isProtected(victim) then
		return -- owner rule (2026-12-10): someone knocked down or inside their Dome gets no effects from others
	end
	if effect == "Heal" then -- Light: the CASTER heals a small part of the damage dealt (Effects.Heal)
		if attacker and amount and amount > 0 then
			StatusService.heal(attacker, math.min(amount * effects.Heal.Share, effects.Heal.Max))
		end
		return -- (touching a Light Barrier deals no damage, so it heals nothing)
	elseif effect == "Burn" or effect == "LongBurn" or effect == "StrongBurn" then
		time = burn(victim, attacker, effect)
	elseif effect == "Slow" or effect == "StrongSlow" then
		time = slow(victim, effect)
	elseif effect == "Root" then -- Sinkhole: feet stuck, can still cast
		time = rootFeet(victim)
		if time <= 0 then
			return
		end
	elseif effect == "Freeze" then
		time = freeze(victim)
		if time <= 0 then
			return
		end
	elseif effect == "Shock" then
		time = shock(victim)
		if time <= 0 then
			return
		end
	elseif effect == "Soaked" then
		time = effects.Soaked.Time
		victim:SetAttribute("SoakedUntil", now() + time)
	elseif effect == "Blind" then -- Shadow: the victim's own screen goes dark (client/ShadowVision.luau)
		time = effects.Blind.Time
		victim:SetAttribute("BlindUntil", now() + time)
	elseif effect == "Dazzle" then -- Flash: the middle of the victim's own screen whites out (client/ShadowVision.luau)
		time = effects.Dazzle.Time
		victim:SetAttribute("DazzleUntil", now() + time)
	elseif effect == "Speed" then -- Aurora: this body (the caster) walks faster for a moment
		time = speed(victim)
		if time <= 0 then
			return
		end
	else
		return -- Knockback / Launch are part of the hit itself
	end
	Remotes.SpellFx:FireAllClients("Status", { victim = victim, effect = effect, time = time })
end

-- Bubble (Water + Orb): the victim floats up in a bubble and can't move for trap.Time seconds.
-- Any spell hitting them pops it early (HitService).
-- A Legendary's stun (Throne Hammer): the legs locked for `time` s like a Shock (can still cast), whatever Shock
-- immunity the body has. Every screen draws it as a Shock (SpellFx "Status") unless `quiet` (the spell draws its own
-- hold: Chains of the Abyss's chains). Returns the time, 0 if none.
function StatusService.stun(victim: Model, time: number, quiet: boolean?): number
	local t = shock(victim, time)
	if t > 0 and not quiet then
		Remotes.SpellFx:FireAllClients("Status", { victim = victim, effect = "Shock", time = t })
	end
	return t
end

function StatusService.trap(victim: Model, trap)
	local root = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or victim:GetAttribute("Ragdolled") then
		return
	end
	local untilT = now() + trap.Time
	victim:SetAttribute("TrappedUntil", untilT)
	root.Anchored = true
	local start = root.CFrame
	Remotes.SpellFx:FireAllClients("Status", { victim = victim, effect = "Bubble", time = trap.Time })
	task.spawn(function()
		local t0 = os.clock()
		while victim:GetAttribute("TrappedUntil") == untilT and now() < untilT and root.Parent do
			local k = math.clamp((os.clock() - t0) / 0.4, 0, 1)
			local bob = math.sin((os.clock() - t0) * 3) * 0.3
			root.CFrame = start + Vector3.new(0, trap.Lift * (1 - (1 - k) ^ 2) + bob * k, 0)
			task.wait()
		end
		StatusService.release(victim, untilT)
	end)
end

-- Pop the bubble (time up, or hit). untilT: only if it is still that bubble.
function StatusService.release(victim: Model, untilT: number?)
	local current = victim:GetAttribute("TrappedUntil")
	if current == nil or current == 0 or (untilT and current ~= untilT) then
		return
	end
	victim:SetAttribute("TrappedUntil", 0)
	local root = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored = false
		root.AssemblyLinearVelocity = Vector3.zero
	end
	Remotes.SpellFx:FireAllClients("Status", { victim = victim, effect = "BubblePop", time = 0 })
end

-- How an effect changes the hit's push: returns the new velocity, ragdoll seconds and tumble.
function StatusService.shapeHit(effect: string?, velocity: Vector3, ragdoll: number, tumble: string?)
	if effect == "Knockback" then
		local s = effects.Knockback.Scale
		return Vector3.new(velocity.X * s, velocity.Y * effects.Knockback.UpScale, velocity.Z * s), ragdoll, tumble
	elseif effect == "Launch" then
		local e = effects.Launch
		return velocity + Vector3.new(0, e.Up, 0), math.max(ragdoll, e.Ragdoll), "Flip"
	end
	return velocity, ragdoll, tumble
end

return StatusService
