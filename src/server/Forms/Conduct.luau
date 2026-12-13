-- Option "Conduct" (Epic wave 4: the Chain Shock family = Lightning + Water + a Form). Chain Shock's own behaviour
-- ("lightning that jumps between nearby players", Wizard Combo Spells §4 row 16; Effect Shock, chains) carried into
-- each Form's shape. Chaining is the family's whole identity, so each Form chains in its OWN way (Conduct.Shape,
-- picked by the hook that calls in). All PROPOSALS for the owner; every number PLACEHOLDER.
--   grow    (Bolt)  from what the bolt strikes (a body, or the splash on the ground) lightning jumps body to body,
--                   and every jump reaches FARTHER and hits HARDER than the one before (Reach x Grow^n, Damage x
--                   Rise^n): a small spark that swells into a big arc.
--   loop    (Slam)  the current runs out of the caster's feet, round every body inside the slam's circle (nearest
--                   first) and back into the caster: a closed loop, run Laps times (each lap picks up whoever is
--                   inside the circle then). Each pass through a body is a small jolt.
--   puddle  (Orb)   the orb bursts into a wide puddle of charged water that stays Duration s: every Every s the
--                   puddle discharges into EVERYONE standing in it at once (arcs leaping from body to body over
--                   the water).
--   fan     (Wall)  when the wall of water crashes, its current leaps out sideways and forward to up to Arcs
--                   bodies at once (farther than the crash itself reaches, within Reach), and from each of them
--                   jumps on once more (JumpReach).
--   body    (Hook)  the hooked body becomes a conductor for Duration s: every Every s an arc leaps off it into the
--                   nearest other body within Reach (each body at most once every Again s; never the caster).
--   path    (Dash)  a moment after the dash, the lightning races back down the dash path from where it started
--                   to the caster, jumping into everyone within Reach of the path on its way (once each).
-- Every hit goes through HitService (never the caster, downed / domed bodies shielded, deflect waves deflect,
-- W-046) and gives the spell's Effect (Shock). Arcs need a clear line (walls stop them).
-- Every screen draws each step through "SpellStep" (fx = the spell id): Fx/<spell id>.luau
--   arc(data)       one jump { from, to, victim, outcome, n, kind }   (every Shape)
--   loop(data)      a lap starts { center, lap, radius }               (Shape loop)
--   puddle(data)    the puddle forms { point, radius, duration }       (Shape puddle)
--   pulse(data)     the puddle discharges { point, radius, n }         (Shape puddle)
--   conductor(data) the caught body is live { victim, duration, reach } (Shape body)
--   path(data)      the run back along the path starts { from, to, speed } (Shape path)
-- Config: Conduct = { Shape, Damage, Knock?, ... } (the fields of each Shape are listed in Config/Spells.luau)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local HitService = require(script.Parent.Parent.HitService)
local TechniqueKit = require(script.Parent.TechniqueKit)

local Conduct = {}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- a clear line from a to b (bodies and spell walls don't block an arc; the map does)
local function clear(a: Vector3, b: Vector3): boolean
	return workspace:Raycast(a, b - a, TechniqueKit.params()) == nil
end

-- the bodies (not the caster, alive, not in `skip`) whose root is within `reach` of `p`, nearest first
local function near(
	ctx,
	p: Vector3,
	reach: number,
	skip: { [Model]: any }?
): { { body: Model, root: BasePart, d: number } }
	local out = {}
	for _, body in ipairs(Targets.all()) do
		local r = body ~= ctx.caster and not (skip and skip[body]) and Targets.isAlive(body) and Targets.root(body)
		if r then
			local d = (r.Position - p).Magnitude
			if d <= reach then
				table.insert(out, { body = body, root = r, d = d })
			end
		end
	end
	table.sort(out, function(a, b)
		return a.d < b.d
	end)
	return out
end

-- One arc from `from` into `victim`: the hit (Damage, the arc's own small jolt) and the step every screen draws.
local function strike(ctx, from: Vector3, victim: Model, damage: number, n: number, kind: string, extra: any?): string?
	local c = ctx.spell.Conduct
	local vRoot = Targets.root(victim)
	if not vRoot then
		return nil
	end
	local to = vRoot.Position
	local dir = flat(to - from)
	local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
		from = from,
		dir = if dir.Magnitude > 0.1 then dir else Vector3.xAxis,
		point = to,
		damage = math.max(1, math.floor(damage + 0.5)),
		knock = c.Knock,
	})
	local data = {
		caster = ctx.caster,
		spell = ctx.spellId,
		from = from,
		to = to,
		victim = victim,
		outcome = outcome,
		n = n,
		kind = kind,
	}
	for k, v in pairs(extra or {}) do
		data[k] = v
	end
	TechniqueKit.send(ctx.spellId, "arc", data)
	return outcome
end

-- ===== grow (Bolt): every jump longer and stronger =====

function Conduct.grow(ctx, start: Model?, point: Vector3)
	local c = ctx.spell.Conduct
	local done: { [Model]: boolean } = {}
	local current: Model? = start
	if start then
		done[start] = true
	end
	local at = point
	for n = 1, c.Jumps do
		task.wait(c.JumpDelay)
		if current then
			local r = Targets.root(current)
			if not r then
				return
			end
			at = r.Position
		end
		local reach = c.Reach * c.Grow ^ (n - 1)
		local best
		for _, e in ipairs(near(ctx, at, reach, done)) do
			if clear(at, e.root.Position) then
				best = e.body
				break
			end
		end
		if not best then
			return
		end
		done[best] = true
		local outcome = strike(ctx, at, best, c.Damage * c.Rise ^ (n - 1), n, "grow", {
			fromBody = current,
			scale = c.Grow ^ (n - 1),
		})
		if outcome ~= "hit" then
			return -- deflected or on a down-shield: the chain stops there
		end
		current = best
	end
end

-- ===== loop (Slam): out of the caster, round the circle, back into the caster =====

function Conduct.loop(ctx)
	local c = ctx.spell.Conduct
	local radius = c.Radius or ctx.spell.Radius
	task.wait(c.Delay or 0.15)
	for lap = 1, c.Laps do
		local root = ctx.root
		if not root.Parent or not Targets.isAlive(ctx.caster) or ctx.caster:GetAttribute("Ragdolled") then
			return
		end
		local center = root.Position
		-- the tour: from the caster, always on to the nearest body not yet visited this lap
		local left = near(ctx, center, radius)
		if #left == 0 then
			return -- nobody in the circle: no loop
		end
		local tour = {}
		local at = center
		local seen: { [Model]: boolean } = {}
		while #tour < (c.MaxBodies or 6) do
			local best, bestD = nil, math.huge
			for _, e in ipairs(left) do
				if not seen[e.body] then
					local d = (e.root.Position - at).Magnitude
					if d < bestD then
						best, bestD = e, d
					end
				end
			end
			if not best then
				break
			end
			seen[best.body] = true
			table.insert(tour, best)
			at = best.root.Position
		end
		TechniqueKit.send(ctx.spellId, "loop", {
			caster = ctx.caster,
			spell = ctx.spellId,
			center = center,
			lap = lap,
			radius = radius,
		})
		local from = center
		local fromBody: Model? = ctx.caster
		for i, e in ipairs(tour) do
			task.wait(c.LinkDelay)
			local r = Targets.root(e.body)
			if r and Targets.isAlive(e.body) and clear(from, r.Position) then
				strike(ctx, from, e.body, c.Damage, i, "loop", { fromBody = fromBody, lap = lap })
				from = r.Position
				fromBody = e.body
			end
		end
		-- ...and back into the caster: the loop closes (only drawn: the caster is never hurt)
		task.wait(c.LinkDelay)
		if root.Parent and fromBody ~= ctx.caster then
			TechniqueKit.send(ctx.spellId, "arc", {
				caster = ctx.caster,
				spell = ctx.spellId,
				from = from,
				to = root.Position,
				fromBody = fromBody,
				victim = nil,
				n = #tour + 1,
				kind = "close",
				lap = lap,
			})
		end
		task.wait(c.LapDelay)
	end
end

-- ===== puddle (Orb): a puddle of charged water that discharges into everyone in it =====

function Conduct.puddle(ctx, point: Vector3)
	local c = ctx.spell.Conduct
	local ground = TechniqueKit.ground(point, TechniqueKit.params(), 4, 12)
	if not ground then
		return -- burst in the air: no puddle
	end
	TechniqueKit.send(ctx.spellId, "puddle", {
		caster = ctx.caster,
		spell = ctx.spellId,
		point = ground,
		radius = c.Radius,
		duration = c.Duration,
		every = c.Every,
	})
	local t0 = os.clock()
	local n = 0
	while os.clock() - t0 < c.Duration do
		task.wait(c.Every)
		n += 1
		-- everyone standing in it (feet near the water, inside the radius)
		local inside = {}
		for _, e in ipairs(near(ctx, ground, c.Radius + 4)) do
			local off = e.root.Position - ground
			if flat(off).Magnitude <= c.Radius and off.Y >= -1 and off.Y <= 5 then
				table.insert(inside, e)
			end
		end
		TechniqueKit.send(ctx.spellId, "pulse", {
			caster = ctx.caster,
			spell = ctx.spellId,
			point = ground,
			radius = c.Radius,
			n = #inside,
		})
		-- the water carries it into all of them at once; drawn as arcs out of the water, then body to body
		local prev: Model? = nil
		for i, e in ipairs(inside) do
			local foot = Vector3.new(e.root.Position.X, ground.Y + 0.3, e.root.Position.Z)
			strike(ctx, foot, e.body, c.Damage, i, "puddle", { fromBody = prev, point = ground })
			prev = e.body
		end
	end
end

-- ===== fan (Wall): the crashing wall throws its current out to several bodies at once =====

function Conduct.fan(ctx, cf: CFrame, size: Vector3)
	local c = ctx.spell.Conduct
	task.wait(c.Delay or 0.15)
	local crash = ctx.spell.Crash
	-- inside what the crash itself hits (Forms/Wall.luau Wall.crash: a Burst round it, or Reach in front)?
	local function crashed(p: Vector3): boolean
		if not crash then
			return false
		elseif crash.Burst then
			return Vector3.new(p.X, 0, p.Z).Magnitude <= crash.Burst
		end
		return p.Z <= size.Z / 2 and p.Z >= -(size.Z / 2 + (crash.Reach or 0)) and math.abs(p.X) <= size.X / 2 + 1
	end
	-- the targets: those the crash did not reach (it already hit them), within Reach of the wall's middle
	local picked = {}
	for _, e in ipairs(near(ctx, cf.Position, c.Reach)) do
		local p = cf:PointToObjectSpace(e.root.Position)
		if not crashed(p) and math.abs(p.Y) <= size.Y / 2 + 6 then
			-- the arc leaves the wall from the point of its line nearest the body
			local x = math.clamp(p.X, -size.X / 2, size.X / 2)
			local from = cf:PointToWorldSpace(Vector3.new(x, -size.Y / 2 + 2.5, 0))
			if clear(from, e.root.Position) then
				table.insert(picked, { body = e.body, from = from })
				if #picked >= c.Arcs then
					break
				end
			end
		end
	end
	local done: { [Model]: boolean } = {}
	for _, p in ipairs(picked) do
		done[p.body] = true
	end
	for i, p in ipairs(picked) do
		task.spawn(function()
			local outcome = strike(ctx, p.from, p.body, c.Damage, 1, "fan", { branch = i })
			if outcome ~= "hit" or not c.JumpReach then
				return
			end
			-- ...and from each one, once more on to its nearest neighbour
			task.wait(c.JumpDelay or 0.12)
			local r = Targets.root(p.body)
			if not r then
				return
			end
			for _, e in ipairs(near(ctx, r.Position, c.JumpReach, done)) do
				if clear(r.Position, e.root.Position) then
					done[e.body] = true
					strike(ctx, r.Position, e.body, c.Damage * (c.Falloff or 0.7), 2, "fan", {
						fromBody = p.body,
						branch = i,
					})
					break
				end
			end
		end)
	end
end

-- ===== body (Hook): the caught body is a conductor =====

function Conduct.body(ctx, victim: Model)
	local c = ctx.spell.Conduct
	TechniqueKit.send(ctx.spellId, "conductor", {
		caster = ctx.caster,
		spell = ctx.spellId,
		victim = victim,
		duration = c.Duration,
		reach = c.Reach,
	})
	local last: { [Model]: number } = {}
	local skip: { [Model]: boolean } = { [victim] = true }
	local t0 = os.clock()
	local n = 0
	while os.clock() - t0 < c.Duration do
		task.wait(c.Every)
		local r = Targets.root(victim)
		if not r or not Targets.isAlive(victim) then
			return
		end
		for _, e in ipairs(near(ctx, r.Position, c.Reach, skip)) do
			if os.clock() - (last[e.body] or -99) >= c.Again and clear(r.Position, e.root.Position) then
				last[e.body] = os.clock()
				n += 1
				strike(ctx, r.Position, e.body, c.Damage, n, "body", { fromBody = victim })
				break -- one arc per pulse
			end
		end
	end
end

-- ===== path (Dash): the lightning races back along the path =====

function Conduct.path(ctx, a: Vector3, b: Vector3)
	local c = ctx.spell.Conduct
	task.wait(c.Delay)
	local len = (b - a).Magnitude
	if len < 2 then
		return
	end
	TechniqueKit.send(ctx.spellId, "path", {
		caster = ctx.caster,
		spell = ctx.spellId,
		from = a,
		to = b,
		speed = c.Speed,
	})
	local done: { [Model]: boolean } = {}
	local from = a
	local fromBody: Model? = nil
	local traveled = 0
	local n = 0
	local stepTime = 0.05
	while traveled < len do
		task.wait(stepTime)
		local s0 = a:Lerp(b, traveled / len)
		traveled = math.min(traveled + c.Speed * stepTime, len)
		local s1 = a:Lerp(b, traveled / len)
		-- anyone within Reach of this stretch of the path (once each), in order along the path
		local hits = {}
		for _, body in ipairs(Targets.all()) do
			local r = body ~= ctx.caster and not done[body] and Targets.isAlive(body) and Targets.root(body)
			if r and TechniqueKit.toSegment(r.Position, s0, s1) <= c.Reach then
				table.insert(hits, { body = body, root = r, k = (r.Position - a):Dot(b - a) })
			end
		end
		table.sort(hits, function(x, y)
			return x.k < y.k
		end)
		for _, e in ipairs(hits) do
			done[e.body] = true
			if clear(from, e.root.Position) then
				n += 1
				strike(ctx, from, e.body, c.Damage, n, "path", { fromBody = fromBody })
				from = e.root.Position
				fromBody = e.body
			end
		end
	end
	-- the last jump lands back at the caster's feet (only drawn)
	local root = ctx.root
	if root and root.Parent then
		TechniqueKit.send(ctx.spellId, "arc", {
			caster = ctx.caster,
			spell = ctx.spellId,
			from = from,
			to = root.Position - Vector3.new(0, 2.5, 0),
			fromBody = fromBody,
			n = n + 1,
			kind = "close",
		})
	end
end

-- ===== the Bolt hook (Forms/Bolt.luau calls this for every Bolt spell with Conduct) =====

function Conduct.fromBolt(ctx, point: Vector3, _normal: Vector3, victim: Model?, outcome: string?)
	local shape = ctx.spell.Conduct.Shape
	if shape == "grow" then
		if outcome == "hit" then
			Conduct.grow(ctx, victim, point)
		elseif outcome == nil and not victim then
			Conduct.grow(ctx, nil, point) -- the splash on the ground still finds the nearest body
		end
	elseif shape == "puddle" then
		if outcome == "explode" then
			Conduct.puddle(ctx, point)
		end
	elseif shape == "body" then
		if outcome == "hit" and victim then
			Conduct.body(ctx, victim)
		end
	end
end

return Conduct
