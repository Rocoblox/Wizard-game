-- Form "HellfireLash": Legendary D6 Hellfire Lash (Demon, a burning bone whip, grab and launch). Vault: Wizard
-- Legendary Abilities.md "Batch 3", W-071. The server decides every hit; clients draw (client Fx/HellfireLash.luau).
--
-- Timeline after G (numbers in Config, PLACEHOLDER):
--   charge   WindUp s: the whip forms in the hand, bat wings open
--   aim      AimTime s: the target is the closest player within ConeAngle degrees of the aim (locked at the press),
--            Reach studs and in sight; a burning line joins the whip to them on every screen. No target: the line
--            runs to the aim point.
--   crack    the whip cracks: the target (if still in sight and in reach) takes CrackDamage and is dragged to YankStop
--            studs in front of the caster (YankTime s). No target: the whip cracks at the aim point.
--   launch   LaunchDelay s later a second crack: Damage, thrown high in the caster's facing direction (Knockback).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local HitService = require(script.Parent.Parent.HitService)
local RagdollService = require(script.Parent.Parent.RagdollService)
local Kit = require(script.Parent.TechniqueKit)

local HellfireLash = {}

local SLACK = 8 -- studs past Reach the target may have run during the aim and still be caught
local ARC_HEIGHT = 3 -- studs the drag rises in the middle

local function arc(from: Vector3, to: Vector3, time: number): Vector3
	local g = workspace.Gravity
	local d = to - from
	return Vector3.new(d.X / time, (d.Y + 0.5 * g * time * time) / time, d.Z / time)
end

-- Drag the limp body along a short arc (RagdollService.steer every 0.05 s, like Reaper's Harvest: one throw alone
-- is killed by the ground's friction). A body that can't go limp is shoved there standing.
local function haul(victim: Model, from: Vector3, spot: Vector3, time: number)
	if not RagdollService.canRagdoll(victim) then
		RagdollService.knock(victim, (spot - from) / time, 0, time, nil)
		return
	end
	local t0 = os.clock()
	while true do
		task.wait(0.05)
		local r = Targets.root(victim)
		if not r or not victim:GetAttribute("Ragdolled") then
			return
		end
		local t = os.clock() - t0
		if t >= time then
			RagdollService.steer(victim, Vector3.new(0, -12, 0), Vector3.zero)
			return
		end
		local k = math.min((t + 0.05) / time, 1)
		local want = from:Lerp(spot, k) + Vector3.new(0, ARC_HEIGHT * 4 * k * (1 - k), 0)
		local v = (want - r.Position) / 0.05
		if v.Magnitude > 140 then
			v = v.Unit * 140
		end
		RagdollService.steer(victim, v, Vector3.new(0, 6, 0))
	end
end

local function inSight(from: Vector3, to: Vector3, params: RaycastParams): boolean
	return workspace:Raycast(from, to - from, params) == nil
end

function HellfireLash.cast(ctx)
	local s = ctx.spell
	local root: BasePart = ctx.root
	local dir = Kit.aimDir(ctx) -- locked at the press
	local aimPoint = ctx.aim
	if not CastCharge.wait(ctx) then
		return
	end
	if not Targets.isAlive(ctx.caster) then
		return
	end
	local params = Kit.params()
	local function eye()
		return root.Position + Vector3.new(0, 1.5, 0)
	end

	-- the target: the closest body in the cone, in reach and in sight
	local cosMax = math.cos(math.rad(s.ConeAngle))
	local target: Model? = nil
	local best = math.huge
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.isAlive(victim) and Targets.root(victim)
		if vRoot then
			local off = vRoot.Position - root.Position
			local d = off.Magnitude
			local f = Kit.flat(off)
			if d <= s.Reach and d < best and f:Dot(dir) >= cosMax and inSight(eye(), vRoot.Position, params) then
				target, best = victim, d
			end
		end
	end
	-- no target: the whip cracks at the aim point (pulled in to Reach)
	local flatAim = Vector3.new(aimPoint.X - root.Position.X, 0, aimPoint.Z - root.Position.Z)
	local missAt = root.Position + dir * math.clamp(flatAim.Magnitude, 8, s.Reach)
	local g = Kit.ground(missAt, params, 10, 40)
	if g then
		missAt = g
	end
	Kit.send("HellfireLash", "aim", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true, -- (not a hit: ArenaBreak skips it)
		target = target,
		at = missAt,
		aimTime = s.AimTime,
		startAt = workspace:GetServerTimeNow(),
	})
	task.wait(s.AimTime)
	if not root.Parent or not Targets.isAlive(ctx.caster) then
		return
	end

	-- the crack
	local vRoot = target and Targets.isAlive(target) and Targets.root(target)
	if
		not target
		or not vRoot
		or (vRoot.Position - root.Position).Magnitude > s.Reach + SLACK
		or not inSight(eye(), vRoot.Position, params)
	then
		Kit.send("HellfireLash", "crack", {
			caster = ctx.caster,
			spell = ctx.spellId,
			seq = ctx.seq,
			warning = true,
			at = if vRoot then vRoot.Position else missAt,
			stay = s.TrailStay,
		})
		return
	end
	local toward = Kit.flat(vRoot.Position - root.Position)
	if toward == Vector3.zero then
		toward = dir
	end
	local hip = vRoot.Position.Y - root.Position.Y
	local spot = root.Position + toward * s.YankStop + Vector3.new(0, math.max(hip, 0), 0)
	local v = arc(vRoot.Position, spot, s.YankTime)
	local from = vRoot.Position
	local outcome = HitService.hit(ctx.caster, target, ctx.spellId, {
		from = vRoot.Position + toward * 2,
		dir = -toward,
		point = vRoot.Position,
		damage = s.CrackDamage,
		pull = true,
		knock = {
			Push = Vector3.new(v.X, 0, v.Z).Magnitude,
			Up = v.Y,
			Ragdoll = s.Knockback.Ragdoll,
			Tumble = "Flip",
			PushTime = 0,
		},
	})
	Kit.send("HellfireLash", "crack", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true,
		victim = if outcome == "hit" then target else nil,
		at = from,
		to = spot,
		yank = s.YankTime,
		stay = s.TrailStay,
	})
	if outcome ~= "hit" then
		return
	end
	haul(target, from, spot, s.YankTime)
	task.wait(s.LaunchDelay)

	-- the launch, in the way the caster faces
	vRoot = Targets.isAlive(target) and Targets.root(target)
	if not vRoot or not root.Parent then
		return
	end
	local face = Kit.flat(root.CFrame.LookVector)
	if face == Vector3.zero then
		face = toward
	end
	local kb = s.Knockback
	outcome = HitService.hit(ctx.caster, target, ctx.spellId, {
		from = vRoot.Position - face * 2,
		dir = face,
		point = vRoot.Position,
		damage = s.Damage,
		noKnock = true, -- (thrown below: the body is already down from the crack)
	})
	if outcome == "hit" then
		local vel = face * kb.Push + Vector3.new(0, kb.Up, 0)
		if target:GetAttribute("Ragdolled") then
			RagdollService.steer(target, vel, RagdollService.spin(vel, kb.Tumble))
		else
			RagdollService.knock(target, vel, kb.Ragdoll, 0, kb.Tumble)
		end
	end
	Kit.send("HellfireLash", "launch", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true,
		victim = if outcome == "hit" then target else nil,
		at = vRoot.Position,
		dir = face,
	})
end

return HellfireLash
