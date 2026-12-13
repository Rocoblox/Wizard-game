-- Form "SeraphVerdict": Legendary A1 Seraph's Verdict (Angel, greatsword, area clear). Vault: Wizard Legendary
-- Abilities.md, W-063 – W-067. The server decides every hit; clients draw (client Fx/SeraphsVerdict.luau).
--
-- Timeline after G (all numbers in Config, PLACEHOLDER):
--   charge   WindUp s: the sword is summoned (the caster can't be hurt from the press on, W-064)
--   rise     RiseTime s: the caster rises RiseHeight studs straight up; the gold warning ring (Radius) shows on
--            the ground under them on every screen, so players can run out of it (the only counter, W-064)
--   hover    HoverTime s: sword raised at the top
--   dive     DiveTime s: the caster dives back down onto the ring's centre
--   wave     WaveTime s: from the impact a shockwave races from the centre to the edge (W-066); a body is hit
--            when the wave reaches it: Damage within InnerRadius, EdgeDamage further out, thrown outward and
--            ragdolled. Rock slabs burst up behind the wave and stay RockStay s (drawn by clients).
-- A player's own computer moves their body (it owns it, like Leap Slam); the server moves dummies.
-- Arena pieces in the ring break on the impact (ArenaBreak reads the "strike" step's point + radius).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local HitService = require(script.Parent.Parent.HitService)
local Kit = require(script.Parent.TechniqueKit)

local SeraphVerdict = {}

-- Where the body is at time t (s) after the rise starts. Same formula on the client (Fx/SeraphsVerdict.luau).
function SeraphVerdict.pathAt(from: Vector3, top: Vector3, land: Vector3, s, t: number): Vector3
	if t <= s.RiseTime then
		local k = t / s.RiseTime
		k = 1 - (1 - k) ^ 3 -- fast lift, easing into the top
		return from:Lerp(top, k)
	end
	t -= s.RiseTime
	if t <= s.HoverTime then
		return top + Vector3.new(0, 0.6 * math.sin(t / s.HoverTime * math.pi), 0) -- a small lift with the sword
	end
	t -= s.HoverTime
	local k = math.clamp(t / s.DiveTime, 0, 1)
	return top:Lerp(land, k * k) -- accelerating dive
end

function SeraphVerdict.cast(ctx)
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
	local flightTime = s.RiseTime + s.HoverTime + s.DiveTime

	Kit.send("SeraphsVerdict", "rise", {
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
		startAt = workspace:GetServerTimeNow(),
	})
	if ctx.player then
		task.wait(flightTime)
	else
		Kit.follow(root, flightTime, function(k)
			return SeraphVerdict.pathAt(from, top, land, s, k * flightTime)
		end, dir)
	end
	if not root.Parent or not Targets.isAlive(ctx.caster) then
		return
	end

	-- the impact: the wave starts at the centre
	Kit.send("SeraphsVerdict", "strike", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		point = point,
		normal = normal,
		radius = s.Radius,
		dir = dir,
	})
	local hit: { [Model]: boolean } = { [ctx.caster] = true }
	local t0 = os.clock()
	while true do
		local t = os.clock() - t0
		local reach = s.Radius * math.clamp(t / s.WaveTime, 0, 1)
		for _, victim in ipairs(Targets.all()) do
			local vRoot = not hit[victim] and Targets.root(victim)
			if vRoot then
				local off = vRoot.Position - point
				local flatDist = Vector3.new(off.X, 0, off.Z).Magnitude
				if flatDist <= reach and off.Y > -6 and off.Y < s.HitHeight then
					hit[victim] = true
					local away = Kit.flat(off)
					if away == Vector3.zero then
						away = dir
					end
					local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
						from = point + Vector3.new(0, 1, 0),
						dir = away,
						point = vRoot.Position,
						damage = if flatDist <= s.InnerRadius then s.Damage else s.EdgeDamage,
					})
					if outcome == "hit" then
						Kit.send("SeraphsVerdict", "victim", {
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
		if t >= s.WaveTime then
			break
		end
		task.wait()
	end
end

return SeraphVerdict
