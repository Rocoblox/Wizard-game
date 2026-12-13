-- Small shared helpers for the Rare Techniques built in Phase E wave 2 (Fissure, Bounce Bomb, Fortress, Leap Slam,
-- Crush, Laser Orb, Ram's end slam). Not a Form itself: no spell uses Form = "TechniqueKit".
-- The server decides every hit here; clients only draw what they are told through the "SpellStep" message
-- (client Fx/init.luau routes it to Fx/<fx>.luau, function <step>).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)

local TechniqueKit = {}

function TechniqueKit.flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.zero
end

-- The flat direction from the caster to the aim (the caster's facing if the aim is right under them).
function TechniqueKit.aimDir(ctx): Vector3
	local d = TechniqueKit.flat(ctx.aim - ctx.root.Position)
	if d == Vector3.zero then
		d = TechniqueKit.flat(ctx.root.CFrame.LookVector)
	end
	if d == Vector3.zero then
		d = Vector3.new(0, 0, -1)
	end
	return d
end

-- Things the ground / wall rays must skip: every body and the spell walls (they are walls, not ground).
function TechniqueKit.params(extra: { Instance }?): RaycastParams
	local ignore: { Instance } = table.clone(Targets.all())
	local walls = workspace:FindFirstChild("SpellWalls")
	if walls then
		table.insert(ignore, walls)
	end
	for _, e in ipairs(extra or {}) do
		table.insert(ignore, e)
	end
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.FilterDescendantsInstances = ignore
	return p
end

-- The ground under a point, searched from `above` studs over it down to `below` under it.
function TechniqueKit.ground(p: Vector3, params: RaycastParams, above: number?, below: number?): (Vector3?, Vector3?)
	local a = above or 8
	local r = workspace:Raycast(p + Vector3.new(0, a, 0), Vector3.new(0, -(a + (below or 30)), 0), params)
	if r then
		return r.Position, r.Normal
	end
	return nil, nil
end

-- Distance from p to the segment a-b.
function TechniqueKit.toSegment(p: Vector3, a: Vector3, b: Vector3): number
	local ab = b - a
	local len2 = ab:Dot(ab)
	local t = if len2 > 1e-6 then math.clamp((p - a):Dot(ab) / len2, 0, 1) else 0
	return (p - (a + ab * t)).Magnitude
end

-- Tell every screen to draw a step of a technique: Fx/<fx>.luau's function <step>(data). A step that hits sends
-- data.victims (the bodies the server really hit), so the look flashes exactly those.
function TechniqueKit.send(fx: string, step: string, data)
	data.fx = fx
	data.step = step
	Remotes.SpellFx:FireAllClients("SpellStep", data)
end

-- A slam on the ground at `center`: everyone (not the caster) within `radius` flat studs and 8 studs up or down
-- is hit, thrown up and away, weaker toward the edge (edgeForce at the edge). opts: damage, knock (a Knockback
-- table; default the spell's), hit (a set of bodies already hit, skipped and filled in), maxHits / hits (counts).
-- Returns the bodies really hit (not shielded or deflected).
function TechniqueKit.slamArea(ctx, center: Vector3, radius: number, edgeForce: number, opts: any?): { Model }
	local o = opts or {}
	local out = {}
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot and not (o.hit and o.hit[victim]) then
			local off = vRoot.Position - center
			local flatDist = Vector3.new(off.X, 0, off.Z).Magnitude
			local counts = o.hits
			local under = not counts or (counts[victim] or 0) < (o.maxHits or math.huge)
			if flatDist <= radius and math.abs(off.Y) <= 8 and under then
				local force = 1 + (edgeForce - 1) * (flatDist / radius)
				local dir = TechniqueKit.flat(off)
				if dir == Vector3.zero then
					dir = TechniqueKit.flat(ctx.root.CFrame.LookVector)
				end
				local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = center + Vector3.new(0, 2, 0),
					dir = dir,
					force = force,
					point = vRoot.Position,
					damage = o.damage,
					knock = o.knock,
				})
				if outcome then
					if o.hit then
						o.hit[victim] = true
					end
					if counts then
						counts[victim] = (counts[victim] or 0) + 1
					end
					if outcome == "hit" then -- (not a down-shield or a deflect)
						table.insert(out, victim)
					end
				end
			end
		end
	end
	return out
end

-- Ram (Slam + Dash, Wizard Combo Spells §5 row 13: "Charge forward and slam at the end"): called by Forms/Dash
-- when its dash is over (Config EndSlam). Slams the ground where the caster stopped: everyone within
-- EndSlam.Radius is hit with EndSlam.Damage and thrown up and away. Knocked down mid-charge = no slam.
function TechniqueKit.endSlam(ctx, dir: Vector3)
	local e = ctx.spell.EndSlam
	local root: BasePart = ctx.root
	if not root.Parent or not Targets.isAlive(ctx.caster) or ctx.caster:GetAttribute("Ragdolled") then
		return
	end
	local g, n = TechniqueKit.ground(root.Position, TechniqueKit.params(), 1, 14)
	local point = g or (root.Position - Vector3.new(0, 3, 0))
	local victims = TechniqueKit.slamArea(ctx, point, e.Radius, e.EdgeForce, {
		damage = e.Damage,
		knock = { Push = e.Push, Up = e.Up, Ragdoll = e.Ragdoll, Tumble = e.Tumble, PushTime = 0 },
	})
	TechniqueKit.send(e.Fx or "Ram", "slam", { -- (e.Fx: Epic Plasma Dash draws its own blast)
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		point = point,
		normal = n or Vector3.yAxis,
		dir = dir,
		radius = e.Radius,
		victims = victims, -- the bodies really hit (the look flashes only these)
	})
end

-- Move a body along a path for `time` seconds with a LinearVelocity that follows pathAt(k) (k = 0..1), used for
-- dummies (a player's own computer moves their body, client Fx/LeapSlam.luau). Ends early if the body is knocked
-- down. Returns when it is done.
function TechniqueKit.follow(root: BasePart, time: number, pathAt: (number) -> Vector3, face: Vector3?)
	local att = root:FindFirstChild("RootAttachment")
	if not att then
		att = Instance.new("Attachment")
		att.Parent = root
	end
	local lv = Instance.new("LinearVelocity")
	lv.Name = "TechniqueVelocity"
	lv.Attachment0 = att :: Attachment
	lv.MaxForce = 1e6
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.Parent = root
	if face and face.Magnitude > 0.1 then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + face)
	end
	local t0 = os.clock()
	while true do
		local dt = task.wait()
		local t = os.clock() - t0
		local char = root.Parent
		if t >= time or not char or char:GetAttribute("Ragdolled") then
			break
		end
		local k = math.clamp(t / time, 0, 1)
		local k2 = math.clamp((t + dt) / time, 0, 1)
		local want = pathAt(k2)
		lv.VectorVelocity = (want - pathAt(k)) / math.max(dt, 1 / 120) + (pathAt(k) - root.Position) * 8
	end
	lv:Destroy()
	root.AssemblyLinearVelocity = Vector3.new(0, -10, 0)
end

return TechniqueKit
