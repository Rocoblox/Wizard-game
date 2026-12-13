-- Form "PactEmbers": Legendary D7 Pact of Embers (Demon, a cursed dagger, a spreading curse). Vault: Wizard
-- Legendary Abilities.md "Batch 3", W-071. The server decides every hit; clients draw (client Fx/PactOfEmbers.luau).
--
-- Timeline after G (numbers in Config, PLACEHOLDER):
--   charge   WindUp s: the dagger forms in the hand
--   throw    the dagger flies at the aim locked at the press (Speed studs/s, at most Range studs). It hits the first
--            body within HitRadius of its path, or sticks in a wall / the ground and fizzles.
--   mark     the body it hits takes MarkDamage and is branded: a ticking ring (SpreadRadius) burns round them on
--            every screen for FuseTime s. The caster is free right after the throw.
--   burst    the brand bursts: everyone within SpreadRadius of the branded body (them too) takes Damage and is
--            thrown out (Knockback). It does not chain further.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local HitService = require(script.Parent.Parent.HitService)
local Kit = require(script.Parent.TechniqueKit)

local PactEmbers = {}

local function hand(root: BasePart): Vector3
	return root.Position + Vector3.new(0, 1.2, 0) + root.CFrame.RightVector * 1
end

function PactEmbers.cast(ctx)
	local s = ctx.spell
	local root: BasePart = ctx.root
	local aimPoint: Vector3 = ctx.aim -- locked at the press
	local flatDir = Kit.aimDir(ctx)
	if not CastCharge.wait(ctx) then
		return
	end
	if not Targets.isAlive(ctx.caster) then
		return
	end
	local from = hand(root)
	local dir = aimPoint - from
	if dir.Magnitude < 4 or flatDir:Dot(Kit.flat(dir)) < 0.2 then
		dir = flatDir
	end
	dir = dir.Unit
	Kit.send("PactOfEmbers", "throw", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true, -- (not a hit: ArenaBreak skips it)
		from = from,
		dir = dir,
		speed = s.Speed,
		range = s.Range,
	})

	-- the flight: the first body near the path, or a wall
	local params = Kit.params()
	local travelled = 0
	local prev = from
	local hitBody: Model? = nil
	local stuck: RaycastResult? = nil
	while travelled < s.Range do
		local dt = RunService.Heartbeat:Wait()
		local step = math.min(s.Speed * dt, s.Range - travelled)
		local p = prev + dir * step
		local best = math.huge
		for _, victim in ipairs(Targets.all()) do
			local vRoot = victim ~= ctx.caster and Targets.isAlive(victim) and Targets.root(victim)
			if vRoot then
				local d = Kit.toSegment(vRoot.Position, prev, p)
				local along = (vRoot.Position - prev):Dot(dir)
				if d <= s.HitRadius and along < best then
					hitBody, best = victim, along
				end
			end
		end
		local wall = workspace:Raycast(prev, p - prev, params)
		if wall and (not hitBody or (wall.Position - prev):Dot(dir) < best) then
			hitBody = nil
			stuck = wall
			break
		end
		if hitBody then
			break
		end
		travelled += step
		prev = p
	end

	if not hitBody then
		Kit.send("PactOfEmbers", "stick", {
			caster = ctx.caster,
			spell = ctx.spellId,
			seq = ctx.seq,
			warning = true,
			at = if stuck then stuck.Position else prev,
			normal = if stuck then stuck.Normal else nil,
			dir = dir,
		})
		return
	end

	-- the mark
	local marked = hitBody :: Model
	local mRoot = Targets.root(marked)
	if not mRoot then
		return
	end
	local outcome = HitService.hit(ctx.caster, marked, ctx.spellId, {
		from = mRoot.Position - dir * 2,
		dir = Kit.flat(dir),
		point = mRoot.Position,
		damage = s.MarkDamage,
		noKnock = true, -- (the brand: they keep their feet until the burst)
	})
	if outcome ~= "hit" then
		Kit.send("PactOfEmbers", "stick", {
			caster = ctx.caster,
			spell = ctx.spellId,
			seq = ctx.seq,
			warning = true,
			at = mRoot.Position,
			dir = dir,
			bounced = true,
		})
		return
	end
	Kit.send("PactOfEmbers", "mark", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true,
		victim = marked,
		at = mRoot.Position,
		dir = dir,
		fuse = s.FuseTime,
		radius = s.SpreadRadius,
		startAt = workspace:GetServerTimeNow(),
	})
	local last = mRoot.Position
	local t0 = os.clock()
	while os.clock() - t0 < s.FuseTime do
		task.wait(0.1)
		local r = Targets.root(marked)
		if r then
			last = r.Position
		end
	end

	-- the burst round the branded body (wherever it is now)
	local hits = {}
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot then
			local off = vRoot.Position - last
			local flat = Vector3.new(off.X, 0, off.Z)
			if flat.Magnitude <= s.SpreadRadius and math.abs(off.Y) < s.HitHeight then
				local away = if flat.Magnitude > 0.5 then flat.Unit else Kit.flat(dir)
				local res = HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = vRoot.Position - away * 2 - Vector3.new(0, 2, 0),
					dir = away,
					point = vRoot.Position,
					damage = s.Damage,
				})
				if res == "hit" then
					table.insert(hits, victim)
				end
			end
		end
	end
	Kit.send("PactOfEmbers", "burst", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true,
		victim = marked,
		at = last,
		radius = s.SpreadRadius,
		victims = hits,
	})
end

return PactEmbers
