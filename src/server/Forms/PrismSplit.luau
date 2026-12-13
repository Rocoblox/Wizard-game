-- Option "Split" (Epic wave 4: the Prism family = Frost + Light + a Form). Prism's own behaviour ("an ice crystal
-- that splits into several light beams", Wizard Combo Spells §4 row 13; the Rare: Forms/Prism.luau) carried into
-- the Forms that have no ready-made option for it. Not a Form itself: Bolt, Slam, Wall and Dash call it. Every hit
-- goes through HitService, so the spell's Effect (Heal: the CASTER gets a share of the damage back, the Rare's rule,
-- W-034) and ExtraEffects (Slow) work as everywhere else; never the caster, nobody downed or domed (W-046).
-- Every screen draws it from SpellStep (client Fx/<spell id>.luau). All numbers PLACEHOLDER in Config (Split = {...}).
--
--   fromBolt(ctx, point, normal, dir, victim)   Prism Bolt: where the ice bolt strikes, its light splits into a fan
--        of Split.Beams beams Split.FanAngle degrees wide: through a struck body (on along the flight), or bounced
--        back off a wall / the floor. Each beam hits the first OTHER body along it (Split.Range long, Split.Radius
--        fat, walls stop it): Split.Damage + Split.Knock. SpellStep "split" { from, ends, hits }.
--   spokes(ctx, center)   Prism Slam: a crystal stands over the slam and throws Split.Beams beams out level all
--        round, turning Split.Turn degrees over Split.Time s (a lighthouse); checked Split.Ticks times, each beam
--        hits the first body along it; one body is hit at most once. SpellStep "spokes" (start) and "spokeHit".
--   wall(ctx, part, size)   Prism Wall: while the wall stands (it slides, then falls), every Split.Every s it throws
--        one beam from its face at the nearest body in front of it within Split.Range and Split.Angle degrees of
--        its facing, with a clear line. SpellStep "ray" { from, to, victim, outcome }.
--   dash(ctx, from, to, dir, hit)   Prism Dash: the light splits as the caster dashes: Split.Beams copies of the
--        streak run beside his path at +/- Split.Angle degrees, the same length; anyone within Split.Radius of
--        one that the dash itself didn't hit is hit. SpellStep "sides" { from, ends, hits }.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local HitService = require(script.Parent.Parent.HitService)
local TechniqueKit = require(script.Parent.TechniqueKit)

local PrismSplit = {}

local BODY_HALF = 1.2 -- studs added to a beam's radius: touching the side of a body counts

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.zero
end

-- Directions spread evenly over `width` degrees round the vertical, centred on `dir`.
local function fan(dir: Vector3, n: number, width: number): { Vector3 }
	local out = {}
	for i = 1, n do
		local a = if n > 1 then math.rad(-width / 2 + width * (i - 1) / (n - 1)) else 0
		table.insert(out, (CFrame.Angles(0, a, 0) * dir).Unit)
	end
	return out
end

-- Where a beam from `from` along `d` stops: the first wall or floor, else `range` away.
local function beamEnd(from: Vector3, d: Vector3, range: number, params: RaycastParams): Vector3
	local hit = workspace:Raycast(from, d * range, params)
	return if hit then hit.Position else from + d * range
end

-- The first body (not the caster, not in `skip`) along the segment from -> to within `radius` (+ half a body).
local function firstAlong(
	ctx,
	from: Vector3,
	to: Vector3,
	radius: number,
	skip: { [Model]: boolean }
): (Model?, Vector3?)
	local seg = to - from
	local len = seg.Magnitude
	if len < 1e-3 then
		return nil, nil
	end
	local unit = seg / len
	local reach = radius + BODY_HALF
	local best, bestT, bestPoint = nil, math.huge, nil
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and not skip[victim] and Targets.isAlive(victim) and Targets.root(victim)
		if vRoot then
			local t = (vRoot.Position - from):Dot(unit)
			if t > 0 and t <= len + BODY_HALF and t < bestT then
				local closest = from + unit * t
				if (vRoot.Position - closest).Magnitude <= reach then
					best, bestT, bestPoint = victim, t, closest
				end
			end
		end
	end
	return best, bestPoint
end

local function hitOne(ctx, victim: Model, from: Vector3, dir: Vector3, s): string?
	local vRoot = Targets.root(victim)
	return HitService.hit(ctx.caster, victim, ctx.spellId, {
		from = from,
		dir = dir,
		point = if vRoot then vRoot.Position else from,
		damage = s.Damage,
		knock = s.Knock,
	})
end

-- ===== Prism Bolt: the fan out of the strike =====

function PrismSplit.fromBolt(ctx, point: Vector3, normal: Vector3, dir: Vector3, victim: Model?)
	local s = ctx.spell.Split
	-- through a body: on along the flight; off a wall or the floor: bounced back out of it
	local d = dir
	if not victim then
		d = dir - normal * 2 * dir:Dot(normal)
	end
	d = flat(d)
	if d == Vector3.zero then
		d = flat(normal)
	end
	if d == Vector3.zero then
		d = flat(dir)
	end
	if d == Vector3.zero then
		return
	end
	local from = point + normal * (if victim then 0 else 0.6) + Vector3.new(0, if victim then 0 else 1.5, 0)
	local params = TechniqueKit.params({ ctx.caster })
	local ends = {}
	for i, b in ipairs(fan(d, s.Beams, s.FanAngle)) do
		ends[i] = beamEnd(from, b, s.Range, params)
	end
	task.wait(s.Delay or 0)
	local skip: { [Model]: boolean } = {}
	if victim then
		skip[victim] = true
	end
	local hits = {}
	for i, e in ipairs(ends) do
		local body, at = firstAlong(ctx, from, e, s.Radius, skip)
		if body then
			skip[body] = true -- two beams can't both hit the same body
			local outcome = hitOne(ctx, body, from, e - from, s)
			table.insert(hits, { victim = body, point = at, beam = i, outcome = outcome })
		end
	end
	TechniqueKit.send(
		ctx.spellId,
		"split",
		{ caster = ctx.caster, spell = ctx.spellId, from = from, ends = ends, hits = hits }
	)
end

-- ===== Prism Slam: the turning spokes =====

function PrismSplit.spokes(ctx, center: Vector3)
	local s = ctx.spell.Split
	local from = center + Vector3.new(0, s.Height or 2.5, 0)
	local a0 = math.random() * math.pi * 2
	local turn = math.rad(s.Turn)
	local params = TechniqueKit.params({ ctx.caster })
	TechniqueKit.send(ctx.spellId, "spokes", {
		caster = ctx.caster,
		spell = ctx.spellId,
		center = center,
		from = from,
		angle = a0,
		turn = turn,
		time = s.Time,
		beams = s.Beams,
		range = s.Range,
	})
	local done: { [Model]: boolean } = {}
	local ticks = math.max(s.Ticks, 1)
	for k = 0, ticks - 1 do
		task.wait(s.Time / ticks)
		local a = a0 + turn * (k + 0.5) / ticks
		local hits = {}
		for i = 1, s.Beams do
			local b = a + (i - 1) / s.Beams * math.pi * 2
			local d = Vector3.new(math.cos(b), 0, math.sin(b))
			local e = beamEnd(from, d, s.Range, params)
			local body, at = firstAlong(ctx, from, e, s.Radius, done)
			if body then
				done[body] = true
				local outcome = hitOne(ctx, body, from, d, s)
				table.insert(hits, { victim = body, point = at, beam = i, outcome = outcome })
			end
		end
		if #hits > 0 then
			TechniqueKit.send(ctx.spellId, "spokeHit", { caster = ctx.caster, spell = ctx.spellId, hits = hits })
		end
	end
end

-- ===== Prism Wall: beams thrown from its face =====

function PrismSplit.wall(ctx, part: BasePart, size: Vector3)
	local s = ctx.spell.Split
	local cosMax = math.cos(math.rad(s.Angle))
	while part.Parent do
		task.wait(s.Every)
		if not part.Parent then
			return
		end
		local cf = part.CFrame
		local look = cf.LookVector
		local best, bestD, bestFrom = nil, s.Range, nil
		for _, victim in ipairs(Targets.all()) do
			local vRoot = victim ~= ctx.caster and Targets.isAlive(victim) and Targets.root(victim)
			if vRoot and not victim:GetAttribute("Ragdolled") then
				local p = cf:PointToObjectSpace(vRoot.Position)
				if p.Z < -size.Z / 2 then -- in front of its face (the wall faces -Z)
					-- the beam leaves the face at the point nearest the body (on the wall's width, at chest height)
					local x = math.clamp(p.X, -size.X / 2 + 1, size.X / 2 - 1)
					local y = math.clamp(p.Y, -size.Y / 2 + 1.5, size.Y / 2 - 1)
					local from = (cf * CFrame.new(x, y, -size.Z / 2 - 0.3)).Position
					local off = vRoot.Position - from
					local d = off.Magnitude
					if d <= bestD and d > 0.1 and flat(off):Dot(flat(look)) >= cosMax then
						local p2 = TechniqueKit.params({ ctx.caster, victim })
						if not workspace:Raycast(from, off, p2) then
							best, bestD, bestFrom = victim, d, from
						end
					end
				end
			end
		end
		if best and bestFrom then
			local vRoot = Targets.root(best) :: BasePart
			local outcome = hitOne(ctx, best, bestFrom, vRoot.Position - bestFrom, s)
			TechniqueKit.send(ctx.spellId, "ray", {
				caster = ctx.caster,
				spell = ctx.spellId,
				from = bestFrom,
				to = vRoot.Position,
				victim = best,
				outcome = outcome,
			})
		end
	end
end

-- ===== Prism Dash: the split streaks beside the path =====

function PrismSplit.dash(ctx, from: Vector3, to: Vector3, dir: Vector3, hit: { [Model]: boolean })
	local s = ctx.spell.Split
	local len = (to - from):Dot(dir)
	if len < 2 then
		return
	end
	local params = TechniqueKit.params({ ctx.caster })
	local ends = {}
	local hits = {}
	local skip = table.clone(hit)
	local i = 0
	for side = -1, 1, 2 do
		for j = 1, math.max(math.floor(s.Beams / 2), 1) do
			i += 1
			local d = (CFrame.Angles(0, math.rad(s.Angle * j) * side, 0) * dir).Unit
			local e = beamEnd(from, d, len, params)
			ends[i] = e
			-- everyone along it (not only the first): it is the caster's own streak, split
			local seg = e - from
			local l2 = seg:Dot(seg)
			for _, victim in ipairs(Targets.all()) do
				local vRoot = victim ~= ctx.caster and not skip[victim] and Targets.root(victim)
				if vRoot and l2 > 1e-3 then
					local k = math.clamp((vRoot.Position - from):Dot(seg) / l2, 0, 1)
					if (vRoot.Position - (from + seg * k)).Magnitude <= s.Radius + BODY_HALF then
						skip[victim] = true
						local away = flat(vRoot.Position - (from + seg * k))
						local outcome = hitOne(ctx, victim, from, d * 0.6 + away * 0.8, s)
						table.insert(hits, { victim = victim, point = vRoot.Position, beam = i, outcome = outcome })
					end
				end
			end
		end
	end
	TechniqueKit.send(
		ctx.spellId,
		"sides",
		{ caster = ctx.caster, spell = ctx.spellId, from = from, ends = ends, hits = hits }
	)
end

return PrismSplit
