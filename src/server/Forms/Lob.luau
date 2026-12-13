-- Form "Lob" (Phase E, Rare Techniques, Wizard Combo Spells section 5): shots thrown high that arc down onto the
-- aimed spot and pound the ground where they land.
--   Mortar (Bolt + Slam): "a lobbed shot that pounds the ground where it lands" - one heavy shell; everyone within
--     Radius of the landing is hit, weaker toward the edge (EdgeForce), like a Slam centred on the landing.
--   Volley (Bolt + Rain): "a fan of bolts arcing down on the aimed area" - Volley.Count bolts thrown one after
--     another (Volley.Stagger s apart), landing in a fan across the aimed spot (Volley.Width studs wide, at right
--     angles to the throw, Volley.Depth of jitter along it); each one hits everyone within Radius of where it lands,
--     a body at most MaxHitsEach times.
-- Each shot flies a fixed arc: from the hand to its landing spot in FlightTime s, Apex studs above the straight line
-- at the middle. Every screen draws the same arc from "SpellStep" step "lob" (with a ground mark at every landing
-- spot, so it can be dodged); the server flies its own copy and stops it early if it runs into a wall, a body or a
-- deflect wave on the way ("land" says where each one really came down and which bodies it hit: victims).

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastPoint = require(Shared.Modules.CastPoint)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)
local DeflectService = require(script.Parent.Parent.DeflectService)
local Pillar = require(script.Parent.Pillar)
local Crater = require(script.Parent.Crater) -- (Epic Fire Mortar: option Crater, a burning crater where it lands)

local Lob = {}

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.zero
end

-- Where a shot is k (0..1) of the way along its arc. Same maths on every screen (client: Fx/Mortar, Fx/Volley).
function Lob.at(from: Vector3, to: Vector3, apex: number, k: number): Vector3
	return from:Lerp(to, k) + Vector3.new(0, 4 * apex * k * (1 - k), 0)
end

local function groundUnder(p: Vector3, fallback: Vector3): (Vector3, Vector3)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = Targets.all()
	local hit = workspace:Raycast(p + Vector3.new(0, 25, 0), Vector3.new(0, -60, 0), params)
	if hit then
		return hit.Position, hit.Normal
	end
	return fallback, Vector3.yAxis
end

-- Everyone near the landing with nothing solid in between is hit; the force fades toward the edge.
-- Returns the bodies really hit (so every screen flashes exactly those).
local function pound(ctx, point: Vector3, hits: { [Model]: number }?): { Model }
	local struck = {}
	local spell = ctx.spell
	local radius = spell.Radius
	local center = point + Vector3.new(0, 1, 0)
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot then
			local offset = vRoot.Position - center
			local dist = Vector3.new(offset.X, 0, offset.Z).Magnitude
			local count = if hits then hits[victim] or 0 else 0
			if dist <= radius + 1 and offset.Y > -3 and offset.Y < 8 and count < (spell.MaxHitsEach or math.huge) then
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				params.FilterDescendantsInstances = Targets.all()
				if not workspace:Raycast(center, offset, params) then
					local k = math.clamp(dist / radius, 0, 1)
					local d = flat(offset)
					local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
						from = center,
						dir = if d == Vector3.zero then flat(vRoot.CFrame.LookVector) else d,
						force = 1 + ((spell.EdgeForce or 1) - 1) * k,
						point = vRoot.Position,
					})
					if outcome == "hit" then
						table.insert(struck, victim)
						if hits then
							hits[victim] = count + 1
						end
					end
				end
			end
		end
	end
	return struck
end

-- One shot: fly the arc, stop at the first thing in the way, then pound the ground there.
local function fly(ctx, shot, hits)
	local spell = ctx.spell
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { ctx.caster }
	local t, prev = 0, shot.from
	local conn
	local function land(point: Vector3, normal: Vector3, outcome: string?, victim: Model?)
		conn:Disconnect()
		local victims = if outcome ~= "blocked" then pound(ctx, point, hits) else {}
		if spell.Crater and outcome ~= "blocked" then
			Crater.start(ctx, point) -- (Epic Fire Mortar)
		end
		Remotes.SpellFx:FireAllClients("SpellStep", {
			fx = ctx.spellId,
			step = "land",
			caster = ctx.caster,
			spell = ctx.spellId,
			seq = ctx.seq,
			i = shot.i,
			point = point,
			normal = normal,
			outcome = outcome,
			victim = victim,
			victims = victims,
			radius = spell.Radius,
		})
	end
	conn = RunService.Heartbeat:Connect(function(dt)
		t += dt
		local k = math.min(t / spell.FlightTime, 1)
		local pos = Lob.at(shot.from, shot.to, shot.apex, k)
		local step = pos - prev
		if step.Magnitude > 1e-3 then
			local blocker, at = DeflectService.catch(ctx.caster, prev, pos)
			if blocker and at then
				DeflectService.deflected(blocker, at, shot.from, ctx.spellId)
				land(at, -step.Unit, "blocked", blocker)
				return
			end
			local r = workspace:Spherecast(prev, spell.HitRadius, step, params)
			if r then
				land(r.Position, r.Normal, nil, Targets.fromPart(r.Instance))
				return
			end
		end
		prev = pos
		if k >= 1 then
			land(shot.to, shot.normal, nil, nil)
		end
	end)
end

function Lob.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local spell = ctx.spell
	local root: BasePart = ctx.root
	local target, normal = Pillar.spot(ctx)
	local from = CastPoint.origin(root, ctx.aim, ctx.spellId)
	local fwd = flat(target - root.Position)
	if fwd == Vector3.zero then
		fwd = flat(root.CFrame.LookVector)
	end
	local side = fwd:Cross(Vector3.yAxis)
	local shots = {}
	local v = spell.Volley
	if v then
		local rng = Random.new()
		for i = 1, v.Count do
			-- across the fan from one side to the other, a little jitter so it doesn't look like a ruler
			local across = ((i - 1) / math.max(v.Count - 1, 1) - 0.5) * v.Width + rng:NextNumber(-0.6, 0.6)
			local along = rng:NextNumber(-v.Depth, v.Depth)
			local p, n = groundUnder(target + side * across + fwd * along, target)
			table.insert(shots, { i = i, to = p, normal = n, delay = (i - 1) * v.Stagger })
		end
	else
		table.insert(shots, { i = 1, to = target, normal = normal, delay = 0 })
	end
	for _, s in ipairs(shots) do
		s.from = from
		s.apex = spell.Apex + math.max(from.Y - s.to.Y, 0) * 0.25
	end
	Remotes.SpellFx:FireAllClients("SpellStep", {
		fx = ctx.spellId,
		step = "lob",
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		target = target,
		shots = shots,
	})
	local hits: { [Model]: number } = {}
	for _, s in ipairs(shots) do
		task.delay(s.delay, fly, ctx, s, hits)
	end
end

return Lob
