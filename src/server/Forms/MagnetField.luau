-- Not a Form: the Magnet Epics' magnetic pulls (Epic wave 4, Magnet = Lightning + Earth: "pulls nearby players
-- together", effect Pull). Magnet's one effect is the Pull, so each Form carries it its own way (W-048 new
-- behaviours, all PROPOSALS for the owner; numbers in Config, all PLACEHOLDER):
--   magnetise (Bolt option Magnetise, Magnet Bolt)  the struck body turns into a magnet for Magnetise.Time s:
--               everyone within Radius of it is dragged toward it and CLASHES into it (both take Damage + a jolt;
--               each body clashes once).
--   slam      (Slam option Repulse, Magnet Slam)  after the slam everyone within Repulse.Radius is dragged in to
--               the caster for Repulse.Time s, then the field flips: everyone within Repulse.Blast is hit and
--               thrown outward.
--   line      (Beam option FieldLine, Magnet Beam)  when the beam ends its field line stays along the ground for
--               FieldLine.Time s and drags anyone within Reach sideways onto the line.
--   wall      (Wall option Attract, Magnet Wall)  while the lodestone wall slides, anyone up to Attract.Reach
--               studs in front of its face is dragged toward it (into the shove and the crash).
--   stone     (Rain option Stones, Magnet Rain)  each lodestone that falls stays planted for Stones.Time s and
--               drags the bodies near it (each body to its nearest stone).
--   wake      (Bolt option Wake with Pull, Magnet Hook)  bodies near the caught one are dragged along after it.
--   dash      (Dash option Drag, Magnet Dash)  when the dash ends, bodies near the path are dragged after the
--               caster, stopping Drag.StopAt studs short of him.
-- Never the caster; never a downed, domed, frozen, bubbled or burrowed body (they are skipped while so). Each pull
-- is short repeated shoves like StatusService.pull (RagdollService.knock, no knockdown); every screen draws it on
-- the body from "PullPoint" / "PullUntil" and the SpellFx "Status" Pull (Fx/Pull.luau), and the spell's own
-- pieces from SpellStep steps (client Fx/Magnet<Form>.luau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)
local RagdollService = require(script.Parent.Parent.RagdollService)
local StatusService = require(script.Parent.Parent.StatusService)

local MagnetField = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function step(ctx, name: string, data)
	data.spell = ctx.spellId
	data.fx = ctx.spellId
	data.step = name
	data.caster = ctx.caster
	Remotes.SpellFx:FireAllClients("SpellStep", data)
end

-- can this body be dragged right now? (alive, not the caster, not down / domed / burrowed)
local function free(ctx, victim: Model): boolean
	return victim ~= ctx.caster
		and Targets.isAlive(victim)
		and not victim:GetAttribute("Ragdolled")
		and not victim:GetAttribute("Burrowed")
		and not RagdollService.isProtected(victim)
end

-- Drag a body toward a point that may move (getPoint() -> Vector3?, nil ends it) for p.Time s at up to p.Speed
-- studs/s, stopping p.StopAt studs from it. onArrive(victim) once when it gets there. A new drag on the same body
-- replaces the old one. Returns a function that ends it.
local dragToken: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local function drag(victim: Model, getPoint: () -> Vector3?, p, onArrive: ((Model) -> ())?): () -> ()
	local hrp = Targets.root(victim)
	local first = getPoint()
	if not hrp or not first or p.Time <= 0 then
		return function() end
	end
	local token = (dragToken[victim] or 0) + 1
	dragToken[victim] = token
	victim:SetAttribute("PullPoint", first)
	victim:SetAttribute("PullUntil", now() + p.Time)
	Remotes.SpellFx:FireAllClients("Status", { victim = victim, effect = "Pull", time = p.Time, point = first })
	task.spawn(function()
		local t0 = os.clock()
		local nextMark = 0
		local arrived = false
		while os.clock() - t0 < p.Time and dragToken[victim] == token and hrp.Parent do
			local point = getPoint()
			if not point then
				break
			end
			local stuck = victim:GetAttribute("Ragdolled")
				or (victim:GetAttribute("FrozenUntil") or 0) > now()
				or (victim:GetAttribute("TrappedUntil") or 0) > now()
				or RagdollService.isProtected(victim)
			local f = flat(point - hrp.Position)
			local d = f.Magnitude
			if os.clock() >= nextMark then -- every screen turns the flow lines toward where it is dragged now
				nextMark = os.clock() + 0.3
				victim:SetAttribute("PullPoint", point)
			end
			if not stuck and d > p.StopAt then
				RagdollService.knock(victim, f.Unit * math.min(p.Speed, (d - p.StopAt) / 0.15), 0, 0.14, nil)
			elseif d <= p.StopAt + 0.6 and not arrived then
				arrived = true
				if onArrive then
					onArrive(victim)
				end
			end
			task.wait(0.1)
		end
		if dragToken[victim] == token then
			victim:SetAttribute("PullUntil", 0)
		end
	end)
	return function()
		if dragToken[victim] == token then
			dragToken[victim] = token + 1
			victim:SetAttribute("PullUntil", 0)
		end
	end
end
MagnetField.drag = drag

-- ===== Magnet Bolt: the struck body becomes a magnet, the others clash into it =====

function MagnetField.magnetise(ctx, struck: Model)
	local m = ctx.spell.Magnetise
	step(ctx, "magnetise", { victim = struck, time = m.Time, radius = m.Radius })
	local caught: { [Model]: () -> () } = {}
	local clashed: { [Model]: boolean } = {}
	local struckHit = false
	local function core(): Vector3?
		local r = Targets.isAlive(struck) and Targets.root(struck)
		return r and r.Position or nil
	end
	local function clash(victim: Model)
		if clashed[victim] then
			return
		end
		clashed[victim] = true
		local stop = caught[victim]
		if stop then
			stop()
		end
		local a, b = core(), Targets.root(victim)
		if not a or not b then
			return
		end
		local away = flat(b.Position - a)
		away = if away.Magnitude > 0.2 then away.Unit else Vector3.xAxis
		local hits = {}
		table.insert(hits, {
			victim = victim,
			outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
				from = a,
				dir = away,
				point = b.Position,
				damage = m.Damage,
				knock = m.Knock,
			}),
		})
		if not struckHit then -- the magnetised body takes the first crash too (once)
			struckHit = true
			table.insert(hits, {
				victim = struck,
				outcome = HitService.hit(ctx.caster, struck, ctx.spellId, {
					from = b.Position,
					dir = -away,
					point = a,
					damage = m.Damage,
					knock = m.Knock,
				}),
			})
		end
		step(ctx, "clash", { a = struck, b = victim, point = (a + b.Position) / 2, hits = hits })
	end
	local t0 = os.clock()
	while os.clock() - t0 < m.Time do
		local c = core()
		if not c then
			break
		end
		local left = m.Time - (os.clock() - t0)
		for _, victim in ipairs(Targets.all()) do
			local r = victim ~= struck and not caught[victim] and Targets.root(victim)
			if r and free(ctx, victim) then
				local o = r.Position - c
				if flat(o).Magnitude <= m.Radius and math.abs(o.Y) < 8 then
					caught[victim] = drag(victim, core, { Time = left, Speed = m.Speed, StopAt = m.Clash - 0.5 }, clash)
				end
			end
		end
		task.wait(0.1)
	end
	step(ctx, "release", { victim = struck })
end

-- ===== Magnet Slam: dragged in to the caster, then thrown out =====

function MagnetField.slam(ctx, center: Vector3, normal: Vector3)
	local r = ctx.spell.Repulse
	local mid = center + Vector3.new(0, 2.5, 0)
	local caught = {}
	for _, victim in ipairs(Targets.all()) do
		local root = Targets.root(victim)
		if root and free(ctx, victim) then
			local o = root.Position - center
			if flat(o).Magnitude <= r.Radius and o.Y > -4 and o.Y < 10 then
				StatusService.pull(victim, mid, { Time = r.Time, Speed = r.Speed, StopAt = r.StopAt })
				table.insert(caught, victim)
			end
		end
	end
	step(ctx, "field", { point = center, normal = normal, radius = r.Radius, time = r.Time, caught = caught })
	task.wait(r.Time)
	if not Targets.isAlive(ctx.caster) then
		return
	end
	local hits = {}
	for _, victim in ipairs(Targets.all()) do
		local root = victim ~= ctx.caster and Targets.root(victim)
		if root then
			local o = root.Position - center
			local f = flat(o)
			if f.Magnitude <= r.Blast and o.Y > -4 and o.Y < 10 then
				table.insert(hits, {
					victim = victim,
					outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
						from = mid,
						dir = if f.Magnitude > 0.2 then f else ctx.root.CFrame.LookVector,
						point = root.Position,
						damage = r.Damage,
						knock = r.Knock,
					}),
				})
			end
		end
	end
	step(ctx, "repulse", { point = center, normal = normal, radius = r.Blast, hits = hits })
end

-- ===== Magnet Beam: the field line stays and drags people onto it =====

local function nearestOn(p: Vector3, a: Vector3, b: Vector3): Vector3
	local ab = b - a
	local len2 = ab:Dot(ab)
	local t = if len2 > 1e-6 then math.clamp((p - a):Dot(ab) / len2, 0, 1) else 0
	return a + ab * t
end

function MagnetField.line(ctx, from: Vector3, to: Vector3)
	local l = ctx.spell.FieldLine
	-- lay it on the ground under the beam
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = Targets.all()
	local function floor(p: Vector3): Vector3
		local g = workspace:Raycast(p + Vector3.new(0, 2, 0), Vector3.new(0, -16, 0), params)
		return if g then g.Position else p - Vector3.new(0, 3, 0)
	end
	local a, b = floor(from), floor(to)
	step(ctx, "line", { from = a, to = b, time = l.Time, reach = l.Reach })
	local caught: { [Model]: boolean } = {}
	local t0 = os.clock()
	while os.clock() - t0 < l.Time do
		local left = l.Time - (os.clock() - t0)
		for _, victim in ipairs(Targets.all()) do
			local root = not caught[victim] and Targets.root(victim)
			if root and free(ctx, victim) then
				local p = root.Position
				local q = nearestOn(Vector3.new(p.X, a.Y, p.Z), a, b)
				if flat(p - q).Magnitude <= l.Reach and p.Y - q.Y > -3 and p.Y - q.Y < 9 then
					caught[victim] = true
					drag(victim, function()
						local rr = Targets.root(victim)
						if not rr then
							return nil
						end
						local s = nearestOn(Vector3.new(rr.Position.X, a.Y, rr.Position.Z), a, b)
						return Vector3.new(s.X, rr.Position.Y, s.Z)
					end, { Time = left, Speed = l.Speed, StopAt = 0.8 })
				end
			end
		end
		task.wait(0.15)
	end
end

-- ===== Magnet Wall: dragged into the advancing face =====

function MagnetField.wall(ctx, part: BasePart, size: Vector3)
	local a = ctx.spell.Attract
	local caught: { [Model]: boolean } = {}
	local t0 = os.clock()
	local life = (ctx.spell.Advance and ctx.spell.Advance.Time) or ctx.spell.Duration
	while part.Parent and os.clock() - t0 < life do
		for _, victim in ipairs(Targets.all()) do
			local root = not caught[victim] and Targets.root(victim)
			if root and free(ctx, victim) then
				local p = part.CFrame:PointToObjectSpace(root.Position) -- the face is on -Z (the way it slides)
				if
					p.Z <= -(size.Z / 2 + 2)
					and p.Z >= -(size.Z / 2 + a.Reach)
					and math.abs(p.X) <= size.X / 2 + 2
					and math.abs(p.Y) <= size.Y / 2 + 4
				then
					caught[victim] = true
					drag(victim, function()
						local rr = Targets.root(victim)
						if not part.Parent or not rr then
							return nil
						end
						local q = part.CFrame:PointToObjectSpace(rr.Position)
						local x = math.clamp(q.X, -size.X / 2, size.X / 2)
						return part.CFrame:PointToWorldSpace(Vector3.new(x, q.Y, -size.Z / 2))
					end, { Time = life - (os.clock() - t0), Speed = a.Speed, StopAt = 2.5 })
				end
			end
		end
		task.wait(0.15)
	end
end

-- ===== Magnet Rain: lodestones that stay planted and pull =====

function MagnetField.stone(ctx, at: Vector3)
	local s = ctx.spell.Stones
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = Targets.all()
	local g = workspace:Raycast(at + Vector3.new(0, 4, 0), Vector3.new(0, -16, 0), params)
	local spot = (if g then g.Position else at) + Vector3.new(0, 2.5, 0)
	local list = ctx.magnetStones
	if not list then
		list = {}
		ctx.magnetStones = list
	end
	table.insert(list, { at = spot, untilT = os.clock() + s.Time })
	if ctx.magnetLoop then
		return
	end
	ctx.magnetLoop = true
	local assigned: { [Model]: any } = {}
	local stops: { [Model]: () -> () } = {}
	while true do
		local alive = {}
		for _, st in ipairs(list) do
			if os.clock() < st.untilT then
				table.insert(alive, st)
			end
		end
		if #alive == 0 then
			break
		end
		for _, victim in ipairs(Targets.all()) do
			local root = Targets.root(victim)
			if root and free(ctx, victim) then
				local best, bestD = nil, s.Reach
				for _, st in ipairs(alive) do
					local o = root.Position - st.at
					local d = flat(o).Magnitude
					if d <= bestD and math.abs(o.Y) < 8 then
						best, bestD = st, d
					end
				end
				if best and assigned[victim] ~= best then
					assigned[victim] = best
					if stops[victim] then
						stops[victim]()
					end
					local st = best
					stops[victim] = drag(victim, function()
						return if os.clock() < st.untilT then st.at else nil
					end, { Time = st.untilT - os.clock(), Speed = s.Speed, StopAt = s.StopAt })
				end
			end
		end
		task.wait(0.2)
	end
	ctx.magnetLoop = false
end

-- ===== Magnet Hook: the others near the catch are dragged along after it =====

function MagnetField.wake(ctx, caught: Model)
	local w = ctx.spell.Wake
	local c = Targets.root(caught)
	if not c then
		return
	end
	local list = {}
	for _, victim in ipairs(Targets.all()) do
		local root = victim ~= caught and Targets.root(victim)
		if root and free(ctx, victim) then
			local o = root.Position - c.Position
			if flat(o).Magnitude <= w.Radius and math.abs(o.Y) < 8 then
				table.insert(list, victim)
				drag(victim, function()
					local r = Targets.root(caught)
					return r and r.Position or nil
				end, { Time = w.Time, Speed = w.Speed, StopAt = w.StopAt })
			end
		end
	end
	step(ctx, "wake", { victim = caught, caught = list, time = w.Time })
end

-- ===== Magnet Dash: dragged along in the dasher's wake =====

function MagnetField.dash(ctx, from: Vector3, to: Vector3)
	local d = ctx.spell.Drag
	local list = {}
	for _, victim in ipairs(Targets.all()) do
		local root = Targets.root(victim)
		if root and free(ctx, victim) then
			local q = nearestOn(root.Position, from, to)
			if (root.Position - q).Magnitude <= d.Reach then
				table.insert(list, victim)
				drag(victim, function()
					local r = Targets.isAlive(ctx.caster) and Targets.root(ctx.caster)
					return r and r.Position or nil
				end, { Time = d.Time, Speed = d.Speed, StopAt = d.StopAt })
			end
		end
	end
	step(ctx, "wake", { from = from, to = to, caught = list, time = d.Time })
end

return MagnetField
