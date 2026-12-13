-- Form "Cage" (Rare Technique, Rain + Wall, cast in Arcane; Wizard Combo Spells section 5 row 23: "Walls drop from
-- the sky around the target"). Rain's warning + four Arcane walls:
--   1. a rune square marks the spot for Warning seconds (so it can be dodged); it snaps onto the nearest enemy
--      within Cage.Snap studs of the aim ("the target")
--   2. four walls fall out of the sky (Cage.Fall s) and stab into the ground in a square round it, Cage.Half studs
--      from the middle: everyone inside or under a wall is hit (Damage; under a wall: thrown out of the way)
--   3. the walls stand for Duration seconds: real solid parts, so whoever is inside is boxed in and spells stop on
--      them (like Arcane Wall)
--   4. W-040 (walls end with a crash): they topple inward onto whoever is still inside (Crash.Damage, knocked down)
-- Option Chill (Epic Frost Cage): everyone inside gets the spell's Effect again every Chill.Every s while it stands.
-- Every screen draws it from "SpellStep" (fx "Cage": cast, crash; the landing is timed on each computer). Numbers: Config Spells.List.Cage.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)
local StatusService = require(script.Parent.Parent.StatusService) -- option Chill (Epic Frost Cage)
local Pillar = require(script.Parent.Pillar)
local SkyLift = require(script.Parent.SkyLift)

local Cage = {}

local function folder(): Folder
	local f = workspace:FindFirstChild("SpellWalls")
	if not f then
		f = Instance.new("Folder")
		f.Name = "SpellWalls"
		f.Parent = workspace
	end
	return f :: Folder
end

-- The four walls' frames (each faces the middle: its LookVector points inward) for a cage standing on `base`.
function Cage.walls(base: CFrame, half: number, height: number): { CFrame }
	local list = {}
	for k = 0, 3 do
		local turn = base * CFrame.Angles(0, k * math.pi / 2, 0)
		local at = turn * CFrame.new(0, height / 2, -half)
		table.insert(list, CFrame.lookAt(at.Position, at.Position - turn.LookVector))
	end
	return list
end

function Cage.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local spell = ctx.spell
	local c = spell.Cage
	local point = SkyLift.snap(ctx, (Pillar.spot(ctx)), c.Snap)
	local facing = Vector3.new(point.X - ctx.root.Position.X, 0, point.Z - ctx.root.Position.Z)
	if facing.Magnitude < 0.5 then
		facing = Vector3.new(ctx.root.CFrame.LookVector.X, 0, ctx.root.CFrame.LookVector.Z)
	end
	local base = CFrame.lookAt(point, point + facing.Unit) -- the cage lines up with the caster's view
	local half, height, thick = c.Half, spell.Height, c.Thickness
	Remotes.SpellFx:FireAllClients("SpellStep", {
		fx = "Cage",
		step = "cast",
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		base = base,
		half = half,
		height = height,
		thick = thick,
		warning = spell.Warning,
		fall = c.Fall,
		duration = spell.Duration,
	})
	task.wait(spell.Warning + c.Fall)

	-- landed: the walls are solid now
	local parts = {}
	for _, cf in ipairs(Cage.walls(base, half, height)) do
		local p = Instance.new("Part")
		p.Name = "CageWall"
		p.Anchored = true
		p.CanCollide = true
		p.CanQuery = true
		p.CanTouch = false
		p.Transparency = 1 -- drawn on every computer (client Fx/Cage.luau)
		p.CastShadow = false
		p.Size = Vector3.new(half * 2 + thick, height, thick)
		p.CFrame = cf
		p.Parent = folder()
		table.insert(parts, p)
	end
	-- owner (2026-12-10): no jumping or digging out: a solid lid on top and a floor plate at the bottom
	-- (drawn on every computer as the cage's lid, client Fx/Cage.luau)
	for _, lid in ipairs({
		{ "CageLid", base * CFrame.new(0, height + thick / 2, 0) },
		{ "CageFloor", base * CFrame.new(0, -0.5, 0) },
	}) do
		local p = Instance.new("Part")
		p.Name = lid[1]
		p.Anchored = true
		p.CanCollide = true
		p.CanQuery = true
		p.CanTouch = false
		p.Transparency = 1
		p.CastShadow = false
		p.Size = Vector3.new(half * 2 + thick * 2, thick, half * 2 + thick * 2)
		p.CFrame = lid[2]
		p.Parent = folder()
		table.insert(parts, p)
	end
	local reach = half + thick / 2 + 1.5
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot then
			local o = base:PointToObjectSpace(vRoot.Position)
			if math.abs(o.X) <= reach and math.abs(o.Z) <= reach and o.Y > -3 and o.Y < height + 2 then
				-- under a wall line: thrown out of its way; inside: shaken where they stand
				local edge = math.max(math.abs(o.X), math.abs(o.Z)) >= half - thick / 2 - 1
				local out = Vector3.new(o.X, 0, o.Z)
				local dir = if out.Magnitude > 0.1 then base:VectorToWorldSpace(out.Unit) else base.LookVector
				HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = vRoot.Position - dir * 3 + Vector3.new(0, 8, 0),
					dir = dir,
					point = vRoot.Position,
					force = if edge then 1 else 0.25,
				})
			end
		end
	end

	if c.Chill then
		-- option Chill (Epic Frost Cage): the cold inside the cage keeps everyone boxed in under the spell's Effect
		-- (Slow), given again every Chill.Every seconds while the walls stand (StatusService skips downed bodies)
		local t0 = os.clock()
		while os.clock() - t0 < spell.Duration do
			task.wait(math.min(c.Chill.Every, math.max(spell.Duration - (os.clock() - t0), 0.03)))
			for _, victim in ipairs(Targets.all()) do
				local vRoot = victim ~= ctx.caster and Targets.root(victim)
				if vRoot and spell.Effect then
					local o = base:PointToObjectSpace(vRoot.Position)
					if math.abs(o.X) <= half and math.abs(o.Z) <= half and o.Y > -3 and o.Y < height then
						StatusService.apply(victim, spell.Effect, ctx.caster)
					end
				end
			end
		end
	else
		task.wait(spell.Duration)
	end
	for _, p in ipairs(parts) do
		p:Destroy()
	end
	Remotes.SpellFx:FireAllClients("SpellStep", {
		fx = "Cage",
		step = "crash",
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		base = base,
		half = half,
		height = height,
		thick = thick,
		fall = c.Crash.Fall,
	})
	task.wait(c.Crash.Fall)
	local cr = c.Crash
	local knock = { Push = cr.Push, Up = cr.Up, Ragdoll = cr.Ragdoll, Tumble = cr.Tumble, PushTime = 0.2 }
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot then
			local o = base:PointToObjectSpace(vRoot.Position)
			if math.abs(o.X) <= half + 1 and math.abs(o.Z) <= half + 1 and o.Y > -3 and o.Y < height then
				local out = Vector3.new(o.X, 0, o.Z)
				local dir = if out.Magnitude > 0.1 then base:VectorToWorldSpace(out.Unit) else base.LookVector
				HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = vRoot.Position + Vector3.new(0, height, 0),
					dir = dir,
					point = vRoot.Position,
					damage = cr.Damage,
					knock = knock,
				})
			end
		end
	end
end

return Cage
