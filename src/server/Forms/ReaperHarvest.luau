-- Form "ReaperHarvest": Legendary D1 Reaper's Harvest (Demon, war scythe, group pull). Vault: Wizard Legendary
-- Abilities.md "Legendary 2", W-063 – W-068. The server decides every hit; clients draw (client Fx/ReapersHarvest.luau).
--
-- Timeline after G (all numbers in Config, PLACEHOLDER):
--   charge   WindUp s: the scythe is summoned (the caster can't be hurt from the press on, W-064)
--   rise     RiseTime s: the caster floats RiseHeight studs up; the dark warning circle (Radius) shows on the ground
--            under them on every screen, so players can run out of it (the only counter, W-064)
--   hover    HoverTime s: the scythe drawn back, coiling
--   sweep    SweepTime s: a full-turn sweep; a wave closes from the circle's edge to the centre (the mirror of
--            Seraph's outward wave, W-066). A body is yanked when the closing edge passes it: a small hit
--            (PullDamage) and thrown limp in a short arc to land PullStop studs from the centre in PullFlight s.
--   reap     ReapDelay s after the sweep the caster drops and drives the scythe into the ground: everything within
--            ReapRadius of the centre takes Damage and is thrown up and a little out (Knockback), ragdolled.
-- A player's own computer moves their body (like Seraph's Verdict); the server moves dummies.
-- Arena pieces in the circle break on the reap (ArenaBreak reads the "reap" step's point + radius).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local HitService = require(script.Parent.Parent.HitService)
local RagdollService = require(script.Parent.Parent.RagdollService)
local Kit = require(script.Parent.TechniqueKit)

local ReaperHarvest = {}

-- Where the body is at time t (s) after the rise starts. Same formula on the client (Fx/ReapersHarvest.luau).
function ReaperHarvest.pathAt(from: Vector3, top: Vector3, land: Vector3, s, t: number): Vector3
	if t <= s.RiseTime then
		local k = t / s.RiseTime
		k = 1 - (1 - k) ^ 3 -- a quick lift, easing into the float
		return from:Lerp(top, k)
	end
	t -= s.RiseTime
	if t <= s.HoverTime then
		return top + Vector3.new(0, 0.5 * math.sin(t / s.HoverTime * math.pi * 2), 0) -- a slow menacing bob
	end
	t -= s.HoverTime
	if t <= s.SweepTime then
		return top
	end
	t -= s.SweepTime
	local k = math.clamp(t / (s.ReapDelay * 0.8), 0, 1)
	return top:Lerp(land, k * k) -- dropping onto the reap
end

function ReaperHarvest.flightTime(s): number
	return s.RiseTime + s.HoverTime + s.SweepTime + s.ReapDelay
end

-- the velocity that throws a body from `from` in an arc to land at `to` after `time` s
local function arc(from: Vector3, to: Vector3, time: number): Vector3
	local g = workspace.Gravity
	local d = to - from
	return Vector3.new(d.X / time, (d.Y + 0.5 * g * time * time) / time, d.Z / time)
end

-- Drag a yanked (limp) body along a short arc from `from` to `spot` in `time` s (RagdollService.steer every
-- 0.05 s, like Sky Lift: a single throw alone is killed by the ground's friction). A body that can't go limp is
-- shoved there standing.
local ARC_HEIGHT = 3 -- studs the arc rises in the middle (PLACEHOLDER)
local REAP_STEER = 0.45 -- the reap's throw on a body already down, as a part of Knockback (PLACEHOLDER)
local hauls: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any -- the reap ends a haul early
local function haul(victim: Model, from: Vector3, spot: Vector3, time: number)
	local token = (hauls[victim] or 0) + 1
	hauls[victim] = token
	if not RagdollService.canRagdoll(victim) then
		RagdollService.knock(victim, (spot - from) / time, 0, time, nil)
		return
	end
	local function at(k: number): Vector3
		return from:Lerp(spot, k) + Vector3.new(0, ARC_HEIGHT * 4 * k * (1 - k), 0)
	end
	local t0 = os.clock()
	while true do
		task.wait(0.05)
		local r = Targets.root(victim)
		if not r or not victim:GetAttribute("Ragdolled") or hauls[victim] ~= token then
			return
		end
		local t = os.clock() - t0
		if t >= time then
			RagdollService.steer(victim, Vector3.new(0, -12, 0), Vector3.zero) -- set down
			return
		end
		local want = at(math.min((t + 0.05) / time, 1))
		local v = (want - r.Position) / 0.05
		if v.Magnitude > 140 then
			v = v.Unit * 140
		end
		RagdollService.steer(victim, v, Vector3.new(0, 6, 0))
	end
end

function ReaperHarvest.cast(ctx)
	if not CastCharge.wait(ctx) then
		return
	end
	if not Targets.isAlive(ctx.caster) then
		return
	end
	local s = ctx.spell
	local root: BasePart = ctx.root
	local params = Kit.params()
	local from = root.Position
	local g, n = Kit.ground(from, params, 2, 30)
	local point = g or (from - Vector3.new(0, 3, 0))
	local normal = n or Vector3.yAxis
	local hip = from.Y - point.Y
	local land = point + Vector3.new(0, hip, 0)
	local top = land + Vector3.new(0, s.RiseHeight, 0)
	local dir = Kit.aimDir(ctx)
	local flight = ReaperHarvest.flightTime(s)
	local sweepAt = s.RiseTime + s.HoverTime
	local startAt = workspace:GetServerTimeNow()

	Kit.send("ReapersHarvest", "rise", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true, -- (not a hit: ArenaBreak skips it)
		start = from,
		top = top,
		land = land,
		ground = point,
		normal = normal,
		dir = dir,
		radius = s.Radius,
		startAt = startAt,
	})
	if not ctx.player then -- (a player's own computer moves their body)
		task.spawn(function()
			Kit.follow(root, flight, function(k)
				return ReaperHarvest.pathAt(from, top, land, s, k * flight)
			end, dir)
		end)
	end
	task.wait(sweepAt)
	if not root.Parent or not Targets.isAlive(ctx.caster) then
		return
	end

	-- the sweep: the wave closes from the edge to the centre and yanks every body it passes
	Kit.send("ReapersHarvest", "sweep", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true,
		point = point,
		normal = normal,
		radius = s.Radius,
		dir = dir,
	})
	local done: { [Model]: boolean } = { [ctx.caster] = true }
	local t0 = os.clock()
	while true do
		local t = os.clock() - t0
		local reach = s.Radius * (1 - math.clamp(t / s.SweepTime, 0, 1))
		for _, victim in ipairs(Targets.all()) do
			local vRoot = not done[victim] and Targets.root(victim)
			if vRoot then
				local off = vRoot.Position - point
				local flat = Vector3.new(off.X, 0, off.Z)
				local flatDist = flat.Magnitude
				if flatDist <= s.Radius and flatDist >= reach and off.Y > -6 and off.Y < s.HitHeight then
					done[victim] = true
					if flatDist > s.PullStop + 1 then
						local inward = -flat.Unit
						local spot = point + -inward * s.PullStop + Vector3.new(0, hip, 0)
						local v = arc(vRoot.Position, spot, s.PullFlight)
						local horiz = Vector3.new(v.X, 0, v.Z).Magnitude
						local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
							from = vRoot.Position - inward * 2,
							dir = inward,
							point = vRoot.Position,
							damage = s.PullDamage,
							pull = true,
							knock = { Push = horiz, Up = v.Y, Ragdoll = 1.2, Tumble = "Flip", PushTime = 0 },
						})
						if outcome == "hit" then
							task.spawn(haul, victim, vRoot.Position, spot, s.PullFlight)
							Kit.send("ReapersHarvest", "yank", {
								caster = ctx.caster,
								spell = ctx.spellId,
								seq = ctx.seq,
								warning = true,
								victim = victim,
								at = vRoot.Position,
								to = spot,
								time = s.PullFlight,
							})
						end
					end
				end
			end
		end
		if t >= s.SweepTime then
			break
		end
		task.wait()
	end

	-- the reap
	task.wait(s.ReapDelay)
	if not root.Parent or not Targets.isAlive(ctx.caster) then
		return
	end
	Kit.send("ReapersHarvest", "reap", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		point = point,
		normal = normal,
		radius = s.ReapRadius,
		dir = dir,
	})
	local kb = s.Knockback
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot then
			local off = vRoot.Position - point
			local flat = Vector3.new(off.X, 0, off.Z)
			if flat.Magnitude <= s.ReapRadius and off.Y > -6 and off.Y < s.HitHeight then
				local away = if flat.Magnitude > 0.1 then flat.Unit else dir
				local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = point + Vector3.new(0, 1, 0),
					dir = away,
					point = vRoot.Position,
					damage = s.Damage,
					noKnock = true, -- thrown below, also when already down from the yank
				})
				if outcome == "hit" then
					hauls[victim] = (hauls[victim] or 0) + 1 -- (stops a haul still running)
					-- a yanked body is already down, and RagdollService.knock won't throw a downed body again unless
					-- told the move is wanted (its last argument, which also skips its own checks: done here instead)
					local protected = victim:GetAttribute("UltimateCasting")
						or (victim:GetAttribute("DomeUntil") or 0) > workspace:GetServerTimeNow()
					if protected then
						-- (casting their own Legendary, or inside their Dome: not thrown)
					elseif victim:GetAttribute("Ragdolled") then
						-- already down from the yank: the haul's steer still holds the body for a moment, so the
						-- throw goes through the same steer (held 0.25 s, then it flies; hence the smaller numbers)
						RagdollService.steer(
							victim,
							away * kb.Push * REAP_STEER + Vector3.new(0, kb.Up * REAP_STEER, 0),
							Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 10
						)
					else
						RagdollService.knock(
							victim,
							away * kb.Push + Vector3.new(0, kb.Up, 0),
							kb.Ragdoll,
							kb.PushTime,
							kb.Tumble
						)
					end
					Kit.send("ReapersHarvest", "victim", {
						caster = ctx.caster,
						spell = ctx.spellId,
						seq = ctx.seq,
						warning = true,
						victim = victim,
						at = vRoot.Position,
					})
				end
			end
		end
	end
end

return ReaperHarvest
