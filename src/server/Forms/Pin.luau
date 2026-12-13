-- Pin (Rare Technique, Wall + Hook, cast in Arcane; Wizard Combo Spells section 5 row 24: "Pull the target and slam
-- them into a wall"). The hook is the Bolt Form with Pull (Forms/Bolt.luau, like Arcane Hook); its Config option
-- `Pin` calls Pin.slam when the claw catches someone:
--   1. a crystal wall bursts out of the ground between the caster and the victim, Pin.WallAt studs in front of the
--      caster (if the victim is already that close, just behind the victim), facing them: a real solid part
--   2. the hook's pull drags the victim into it; when they reach it they are slammed against it (Pin.Damage) and
--      crumple at its foot, knocked down (W-030: they stay down Pin.Ragdoll s after landing)
--   3. the wall shatters Pin.WallTime seconds after it rose
-- Every screen draws it from "SpellStep" (fx "Pin": wall, slam, shatter). Numbers: Config Spells.List.Pin.
-- Option Crater (Epic Fire Wall Slam): the ground at the wall's foot, where the victim crumples, keeps giving the
-- spell's effect for Crater.Duration s (Forms/Crater.luau), starting at the slam.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)

local Pin = {}

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.zero
end

function Pin.slam(ctx, victim: Model)
	local spell = ctx.spell
	local p = spell.Pin
	local kb = spell.Knockback
	local root: BasePart? = ctx.root
	local vRoot = Targets.root(victim)
	if not root or not vRoot then
		return
	end
	local toward = flat(vRoot.Position - root.Position)
	if toward == Vector3.zero then
		toward = flat(root.CFrame.LookVector)
	end
	local off = vRoot.Position - root.Position
	local dist = Vector3.new(off.X, 0, off.Z).Magnitude
	local behind = dist <= p.WallAt + 1 -- already close: the wall rises behind them and they are slammed back
	local wallDist = if behind then dist + p.Thickness / 2 + 1.6 else p.WallAt
	local center = root.Position + toward * wallDist

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = Targets.all()
	local g = workspace:Raycast(center + Vector3.new(0, 4, 0), Vector3.new(0, -14, 0), params)
	local groundY = if g then g.Position.Y else root.Position.Y - 3
	local mid = Vector3.new(center.X, groundY + p.Height / 2, center.Z)
	-- the face the victim hits looks at them
	local faceDir = if behind then -toward else toward
	local cf = CFrame.lookAt(mid, mid + faceDir)
	local size = Vector3.new(p.Width, p.Height, p.Thickness)

	local part = Instance.new("Part")
	part.Name = "PinWall"
	part.Anchored = true
	part.CanCollide = true
	part.CanQuery = true
	part.CanTouch = false
	part.Transparency = 1 -- drawn on every computer (client Fx/Pin.luau)
	part.CastShadow = false
	part.Size = size
	part.CFrame = cf
	local f = workspace:FindFirstChild("SpellWalls")
	if not f then
		f = Instance.new("Folder")
		f.Name = "SpellWalls"
		f.Parent = workspace
	end
	part.Parent = f

	-- when the pull carries them into it
	local gap = if behind then 0 else math.max(dist - wallDist - p.Thickness / 2 - 1.5, 0)
	local slamAt = math.clamp(gap / kb.Push, 0.08, kb.PushTime)
	if behind then
		slamAt = 0.1
	end
	Remotes.SpellFx:FireAllClients("SpellStep", {
		fx = "Pin",
		step = "wall",
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		cframe = cf,
		size = size,
		victim = victim,
		slamAt = slamAt,
		life = p.WallTime,
	})
	task.wait(slamAt)
	local now = Targets.root(victim)
	if now and Targets.isAlive(victim) then
		local face = cf.Position + cf.LookVector * (p.Thickness / 2)
		local hitPoint = Vector3.new(now.Position.X, now.Position.Y, now.Position.Z)
		-- they bounce off the face and crumple
		local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
			from = face - cf.LookVector * 3,
			dir = cf.LookVector,
			point = hitPoint,
			damage = p.Damage,
			knock = { Push = p.Bounce, Up = p.Up, Ragdoll = p.Ragdoll, Tumble = "Blast", PushTime = 0 },
		})
		Remotes.SpellFx:FireAllClients("SpellStep", {
			fx = "Pin",
			step = "slam",
			caster = ctx.caster,
			spell = ctx.spellId,
			seq = ctx.seq,
			cframe = cf,
			size = size,
			victim = victim,
			point = hitPoint,
			outcome = outcome,
		})
		if spell.Crater then
			require(script.Parent.Crater).start(
				ctx,
				Vector3.new(cf.Position.X, groundY, cf.Position.Z) + cf.LookVector * 2
			)
		end
	end
	task.wait(math.max(p.WallTime - slamAt, 0))
	part:Destroy()
	Remotes.SpellFx:FireAllClients("SpellStep", {
		fx = "Pin",
		step = "shatter",
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		cframe = cf,
		size = size,
	})
end

return Pin
