-- Freeze status (Ice Wall: anyone it hits or its burst catches is frozen; the server anchors them for `time`).
-- Drawn on every screen (W-041: natural ice, never a block): jagged ice crystals grow up the body from the feet,
-- in one of three variants picked at random ("Crust": crystal cuffs on legs, body and arms; "Spiked": big spike
-- clusters out of the shoulders and back, spires round the feet; "Rime": limbs glazed in thin frosted ice with
-- small crystals creeping up), on a frozen patch of ground, with a subtle cold tint, frost mist and glints,
-- and a FREEZE ICON over the head for the whole time: a snowflake in a round badge with a bar draining as the
-- time runs out. At the end the ice cracks and shatters off and the icon pops.
-- Called from ElementFx.status (SpellFx "Status" { victim, effect = "Freeze", time }).
--
-- VFX overhaul phase C (frost reel "Freeze target + shatter", Docs/VfxReference/frost_breakdown.md section 8):
--   converge  lavender-white speed streaks rush in onto the body from all round (~70 ms), the body flashes
--             frost blue (Kit.hitOverlay)
--   encase    every piece of ice pops in overexposed WHITE (Neon) for a moment, then cools to solid frosted ice
--             (no Glass: it hid particles and read as a block); solid crystal spires (CrystalSpireB/ShardC with
--             their baked bright edges, Fx/Frost) spring up round the feet; frost mist at the base
--   shatter   the ice heats to white, then the pieces pop ONE BY ONE from the head down (Kit.removeInOrder,
--             white for 2 frames, then mist and chips), the spires last; the base mist fades last

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local Freeze = {}

local active: { [Model]: () -> () } = setmetatable({}, { __mode = "k" }) :: any

local ICE_BLUE = Color3.fromRGB(140, 215, 255)

-- The badge over the head: a snowflake made of bars (no uploaded image needed) and a draining time bar.
local function icon(adornee: BasePart, time: number, el): (BillboardGui, () -> ())
	local gui = Instance.new("BillboardGui")
	gui.Name = "FreezeIcon"
	gui.Size = UDim2.fromOffset(64, 78)
	gui.StudsOffset = Vector3.new(0, 3.4, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 150
	gui.Adornee = adornee

	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(1, 1)
	holder.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Scale = 0.2
	scale.Parent = holder

	local badge = Instance.new("Frame")
	badge.Size = UDim2.fromOffset(56, 56)
	badge.AnchorPoint = Vector2.new(0.5, 0)
	badge.Position = UDim2.fromScale(0.5, 0)
	badge.BackgroundColor3 = el.Dark
	badge.BackgroundTransparency = 0.15
	badge.Parent = holder
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = badge
	local stroke = Instance.new("UIStroke")
	stroke.Color = ICE_BLUE
	stroke.Thickness = 3
	stroke.Parent = badge
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(el.Dark:Lerp(ICE_BLUE, 0.35), el.Dark)
	grad.Rotation = 90
	grad.Parent = badge

	-- the snowflake: three long arms (0, 60, 120 degrees), each with two small branch pairs
	local flake = Instance.new("Frame")
	flake.BackgroundTransparency = 1
	flake.AnchorPoint = Vector2.new(0.5, 0.5)
	flake.Position = UDim2.fromScale(0.5, 0.5)
	flake.Size = UDim2.fromOffset(40, 40)
	flake.Parent = badge
	local function bar(parent: Instance, len: number, thick: number, rot: number, pos: UDim2)
		local b = Instance.new("Frame")
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Position = pos
		b.Size = UDim2.fromOffset(thick, len)
		b.Rotation = rot
		b.BorderSizePixel = 0
		b.BackgroundColor3 = el.Core
		b.Parent = parent
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = b
		return b
	end
	for _, rot in ipairs({ 0, 60, 120 }) do
		local arm = bar(flake, 38, 4, rot, UDim2.fromScale(0.5, 0.5))
		arm.BackgroundTransparency = 1
		bar(arm, 38, 4, 0, UDim2.fromScale(0.5, 0.5))
		for _, y in ipairs({ 0.18, 0.82 }) do -- branches near both tips, a V each
			for _, r in ipairs({ 40, -40 }) do
				bar(arm, 11, 3, r, UDim2.fromScale(0.5, y))
			end
		end
	end

	-- the time bar under the badge, draining
	local track = Instance.new("Frame")
	track.AnchorPoint = Vector2.new(0.5, 0)
	track.Position = UDim2.new(0.5, 0, 0, 64)
	track.Size = UDim2.fromOffset(52, 8)
	track.BackgroundColor3 = el.Dark
	track.BackgroundTransparency = 0.2
	track.BorderSizePixel = 0
	track.Parent = holder
	local tc = Instance.new("UICorner")
	tc.CornerRadius = UDim.new(1, 0)
	tc.Parent = track
	local ts = Instance.new("UIStroke")
	ts.Color = ICE_BLUE
	ts.Thickness = 1.5
	ts.Parent = track
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = ICE_BLUE
	fill.BorderSizePixel = 0
	fill.Parent = track
	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(1, 0)
	fc.Parent = fill

	gui.Parent = adornee
	Common.tween(scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	Common.tween(fill, time, { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Linear)
	-- the flake turns slowly and the badge pulses a little
	local t0 = os.clock()
	local conn = RunService.RenderStepped:Connect(function()
		local tt = os.clock() - t0
		flake.Rotation = tt * 25
		stroke.Thickness = 3 + math.sin(tt * 6) * 0.8
	end)
	local function pop()
		conn:Disconnect()
		Common.tween(scale, 0.18, { Scale = 1.35 }, Enum.EasingStyle.Quad)
		for _, d in ipairs(gui:GetDescendants()) do
			if d:IsA("Frame") then
				Common.tween(d, 0.18, { BackgroundTransparency = 1 })
			elseif d:IsA("UIStroke") then
				Common.tween(d, 0.18, { Transparency = 1 })
			end
		end
		Common.cleanup(gui, 0.25)
	end
	return gui, pop
end

-- ---------------------------------------------------------------------------------------------------------------
-- The ice itself (W-041: natural ice growing over the body, never a block; several variants).
-- Meshes from Blender (Tools/VfxMeshes/vfxkit_freeze.py), each centred on its bounding box:
--   IceCrust        jagged cuff of crystals round an open middle (axis = Y), wraps a limb / the torso
--   IceSpikeCluster crystals fanning up out of one base; base is BASE.IceSpikeCluster * height below the centre
--   IceShardSpire   one tall bent crystal with small ones at its foot; base likewise
--   IceFeetPatch    frozen-ground slab with crystals round its rim; slab bottom likewise
-- Without the meshes it falls back to spiky CornerWedge crystals (never a box).

-- how far below the mesh centre its base sits, as a share of its height (from VfxKitFreeze.json)
local BASE = {
	IceSpikeCluster = 0.96 / 2.39,
	IceShardSpire = 1.86 / 4.07,
	IceFeetPatch = 0.44 / 1.03,
	IceCrust = 0,
}

type Piece = {
	part: BasePart,
	core: BasePart?,
	on: BasePart, -- the body part it sits on (follows it every frame)
	rel: CFrame, -- where its centre sits, relative to `on`
	full: Vector3,
	coreFull: Vector3?,
	delay: number, -- grows from the feet up
}

local VARIANTS = { "Crust", "Spiked", "Rime" }

local function bodyParts(victim: Model)
	local function get(...)
		for _, n in ipairs({ ... }) do
			local p = victim:FindFirstChild(n)
			if p and p:IsA("BasePart") then
				return p
			end
		end
		return nil
	end
	return {
		root = get("HumanoidRootPart"),
		head = get("Head"),
		torso = get("UpperTorso", "Torso"),
		lowerTorso = get("LowerTorso"),
		lowerLegs = { get("LeftLowerLeg", "Left Leg"), get("RightLowerLeg", "Right Leg") },
		upperLegs = { get("LeftUpperLeg"), get("RightUpperLeg") },
		upperArms = { get("LeftUpperArm", "Left Arm"), get("RightUpperArm", "Right Arm") },
		lowerArms = { get("LeftLowerArm"), get("RightLowerArm") },
	}
end

local function rnd(a: number, b: number): number
	return a + (b - a) * math.random()
end

-- A spiky stand-in crystal when the Blender meshes aren't there.
local function fallbackCrystal(height: number, width: number, color: Color3): BasePart
	return Common.part({
		ClassName = "CornerWedgePart",
		Size = Vector3.new(width, height, width),
		Color = color,
		Material = Enum.Material.Ice,
		Transparency = 0.1,
	})
end

local CONVERGE = 0.07 -- seconds the speed streaks rush in before the ice appears
local WHITE_TIME = 0.08 -- seconds each piece stays white-hot before it cools to ice

-- The ice on the body, and the frost around it; returns a function that shatters it all.
local function encase(victim: Model, _time: number, el, forced: string?): () -> ()
	local b = bodyParts(victim)
	local root = b.root
	if not root then
		return function() end
	end
	local torso = b.torso or root
	local ice = el.Secondary:Lerp(el.Primary, 0.35)
	local pieces: { Piece } = {}

	-- the ground under the feet (the patch sits on it)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { victim, Common.Folder }
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -8, 0), params)
	local groundY = if hit then hit.Position.Y else root.Position.Y - 3
	local bodyH = math.max((b.head and b.head.Position.Y or root.Position.Y + 1.5) - groundY, 3)

	-- one piece of ice: `name` scaled by `scale`, its base (or centre, for crusts) at `at` relative to `on`
	local function add(name: string, on: BasePart?, at: CFrame, scale: number, glow: boolean?)
		if not on then
			return
		end
		local p = Mesh.clone(name, {
			Material = Enum.Material.Neon, -- white-hot as it forms; cools to ICE_MAT in the grow loop
			Color = Color3.new(1, 1, 1),
			Transparency = 0.08,
			Reflectance = 0,
		})
		local full: Vector3
		if p then
			full = p.Size * scale
		else
			local h = (if name == "IceShardSpire" then 4 elseif name == "IceSpikeCluster" then 2.4 else 1.2) * scale
			full = Vector3.new(h * 0.35, h, h * 0.35)
			p = fallbackCrystal(full.Y, full.X, ice)
		end
		local lift = (BASE[name] or 0) * full.Y
		local rel = at * CFrame.new(0, lift, 0)
		local core, coreFull
		if glow and p:IsA("MeshPart") then
			-- a faint cold glow inside the crystal
			core = p:Clone()
			core.Material = Enum.Material.Neon
			core.Color = el.Primary
			core.Transparency = 0.78
			core.Reflectance = 0
			core.Parent = Common.Folder
			coreFull = full * 0.62
		end
		local worldY = (on.CFrame * rel).Position.Y
		local delay = math.clamp((worldY - groundY) / bodyH, 0, 1) * 0.22 + rnd(0, 0.04)
		p.Size = full * 0.05
		if core then
			core.Size = (coreFull :: Vector3) * 0.05
		end
		table.insert(pieces, {
			part = p,
			core = core,
			on = on,
			rel = rel,
			full = full,
			coreFull = coreFull,
			delay = delay,
		})
	end

	-- crust round a limb: centred on it, axis along the limb (the part's Y)
	local function crust(on: BasePart?, scale: number, yShare: number?)
		if not on then
			return
		end
		local y = (yShare or 0) * on.Size.Y
		add(
			"IceCrust",
			on,
			CFrame.new(0, y, 0) * CFrame.Angles(rnd(-0.15, 0.15), rnd(0, 6.28), rnd(-0.15, 0.15)),
			scale
		)
	end
	-- something standing on the ground round the feet: `dist` studs out at angle `a`, leaning outward by `lean`
	local function onGround(name: string, a: number, dist: number, lean: number, scale: number, glow: boolean?)
		local flatCf = CFrame.new(root.Position.X, groundY, root.Position.Z) * (root.CFrame - root.Position)
		local rel = root.CFrame:ToObjectSpace(flatCf)
			* CFrame.Angles(0, a, 0)
			* CFrame.new(0, 0, -dist)
			* CFrame.Angles(-lean, 0, 0)
		add(name, root, rel, scale, glow)
	end
	-- a cluster bursting out of the torso: at (x, y, z) shares of its size, pointing along `dir` (torso space)
	local function burst(name: string, on: BasePart?, x: number, y: number, z: number, dir: Vector3, scale: number)
		if not on then
			return
		end
		local pos = Vector3.new(x * on.Size.X / 2, y * on.Size.Y / 2, z * on.Size.Z / 2)
		local up = dir.Unit
		local right = up:Cross(Vector3.new(0, 0, 1))
		if right.Magnitude < 0.1 then
			right = up:Cross(Vector3.new(1, 0, 0))
		end
		right = right.Unit
		local back = right:Cross(up).Unit
		local cf = CFrame.fromMatrix(pos, right, up, back) * CFrame.Angles(0, rnd(0, 6.28), 0)
		add(name, on, cf, scale, true)
	end

	local variant = forced or VARIANTS[math.random(1, #VARIANTS)]
	if variant == "Crust" then
		-- "Crystal Crust": jagged crusts climbing the legs and body, a cluster on one shoulder
		onGround("IceFeetPatch", 0, 0, 0, 0.55)
		for _, leg in ipairs(b.lowerLegs) do
			crust(leg, 0.62, rnd(-0.25, 0.1))
		end
		for _, leg in ipairs(b.upperLegs) do
			crust(leg, 0.58, 0)
		end
		crust(b.lowerTorso, 0.9, 0)
		crust(torso, 0.95, rnd(-0.35, -0.1))
		for _, arm in ipairs(b.upperArms) do
			crust(arm, 0.5, rnd(-0.3, 0.2))
		end
		local side = if math.random() < 0.5 then -1 else 1
		burst("IceSpikeCluster", torso, side * 0.9, 0.9, 0, Vector3.new(side * 0.6, 1, 0.15), 0.55)
		onGround("IceShardSpire", rnd(0, 6.28), 1.6, 0.35, 0.45, true)
	elseif variant == "Spiked" then
		-- "Spiked": big spike clusters bursting from the shoulders and back, spires round the feet
		onGround("IceFeetPatch", 0, 0, 0, 0.8)
		local a0 = rnd(0, 6.28)
		for i = 1, 4 do
			onGround(
				"IceShardSpire",
				a0 + i * 1.57 + rnd(-0.4, 0.4),
				rnd(1.6, 2.2),
				rnd(0.25, 0.5),
				rnd(0.45, 0.7),
				true
			)
		end
		burst("IceSpikeCluster", torso, -0.95, 0.85, 0, Vector3.new(-0.8, 1, 0.1), 0.7)
		burst("IceSpikeCluster", torso, 0.95, 0.85, 0, Vector3.new(0.8, 1, 0.1), 0.7)
		burst("IceSpikeCluster", torso, 0, 0.3, 1, Vector3.new(0, 0.7, 1), 0.8)
		for _, leg in ipairs(b.lowerLegs) do
			crust(leg, 0.62, -0.2)
		end
		crust(torso, 0.9, -0.4)
	else
		-- "Rime": every limb glazed in a thin shell of clear ice with frost on it, small crystals creeping up
		onGround("IceFeetPatch", 0, 0, 0, 0.5)
		for _, d in ipairs(victim:GetChildren()) do
			if d:IsA("BasePart") and d ~= root and d.Transparency < 0.9 then
				local g = Common.part({
					Size = d.Size * 0.05,
					Color = ice:Lerp(Color3.new(1, 1, 1), 0.35),
					Material = Enum.Material.Ice, -- a frosted glaze (the dark crack decals read as veins: removed)
					Transparency = 0.55,
					Reflectance = 0.15,
				})
				g:SetAttribute("Full", d.Size + Vector3.new(0.18, 0.12, 0.18))
				table.insert(pieces, {
					part = g,
					on = d,
					rel = CFrame.identity,
					full = g:GetAttribute("Full"),
					delay = math.clamp((d.Position.Y - groundY) / bodyH, 0, 1) * 0.22,
				})
			end
		end
		for _, leg in ipairs(b.lowerLegs) do
			if leg then
				for _ = 1, 2 do
					burst(
						"IceSpikeCluster",
						leg,
						rnd(-1, 1),
						rnd(-0.9, -0.2),
						rnd(-1, 1),
						Vector3.new(rnd(-1, 1), 1.4, rnd(-1, 1)),
						rnd(0.22, 0.3)
					)
				end
			end
		end
		for _, arm in ipairs(b.upperArms) do
			burst("IceSpikeCluster", arm, 0, 0.8, 0, Vector3.new(rnd(-0.5, 0.5), 1, rnd(-0.5, 0.5)), 0.25)
		end
	end

	local function place()
		for _, pc in ipairs(pieces) do
			if pc.part.Parent and pc.on.Parent then
				local cf = pc.on.CFrame * pc.rel
				pc.part.CFrame = cf
				if pc.core then
					pc.core.CFrame = cf
				end
			end
		end
	end
	place()

	-- the ice grows up from the feet: each piece springs out after its delay
	local t0 = os.clock()
	local iceColor = ice:Lerp(el.Core, 0.25)
	for _, pc in ipairs(pieces) do
		if pc.part.Material == Enum.Material.Neon then
			pc.part.Transparency = 1 -- hidden until its turn (then white-hot, then ice)
		end
	end
	local conn = RunService.RenderStepped:Connect(function()
		local now = os.clock() - t0 - CONVERGE
		for _, pc in ipairs(pieces) do
			local p = pc.part
			if now >= pc.delay and p.Material == Enum.Material.Neon then
				if p.Transparency >= 1 then
					p.Transparency = 0.05 -- pops in white
				elseif now - pc.delay >= WHITE_TIME then
					p.Material = Enum.Material.Ice -- cooled: solid frosted ice
					p.Color = iceColor
					p.Transparency = 0.1
				end
			end
			local k = math.clamp((now - pc.delay) / 0.16, 0, 1)
			if k < 1 or pc.part.Size ~= pc.full then
				-- ease out with a small overshoot (ice snapping into place)
				local e = 1 + 2.2 * (k - 1) ^ 3 + 1.2 * (k - 1) ^ 2
				e = math.max(e, 0.05)
				pc.part.Size = pc.full * e
				if pc.core then
					pc.core.Size = (pc.coreFull :: Vector3) * e
				end
			end
		end
		place()
	end)

	-- the converge: lavender-white speed streaks rush in onto the body from all round; it flashes frost blue
	local streakAt = Instance.new("Attachment")
	streakAt.Parent = torso
	Common.cleanup(streakAt, 1)
	local rush = Common.emitter(streakAt, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 2 } }),
		Color = Common.seq(Frost.WHITE, Frost.LAVENDER),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.16 }, { 1, 0.05 } }),
		Speed = NumberRange.new(-60, -45),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.06, 0.08),
	})
	rush.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	rush:Emit(Kit.budget.count(22, Kit.budget.lod(root.Position, Kit.isMine(nil, victim))))
	Kit.hitOverlay(victim, el.Primary)

	-- solid crystal spires springing up round the feet (Frost Nova's crystals, baked bright edges)
	local spires: { Frost.Crystal } = {}
	local nSp = if variant == "Spiked" then 2 else 3
	local a0 = math.random() * math.pi * 2
	for i = 1, nSp do
		local a = a0 + (i / nSp) * math.pi * 2
		local o = Vector3.new(math.cos(a), 0, math.sin(a))
		local base = Vector3.new(root.Position.X, groundY, root.Position.Z) + o * rnd(1.2, 1.7)
		local d = (o * rnd(0.35, 0.6) + Vector3.yAxis).Unit
		local c = Frost.crystal(
			if i == 1 then "CrystalSpireB" else "CrystalShardC",
			Mesh.along(base - Vector3.yAxis * 0.15, d, rnd(0, 6.28)),
			if i == 1 then rnd(2, 2.8) else rnd(1.2, 1.8),
			if i == 1 then 0.7 else 1.8
		)
		if c then
			task.delay(CONVERGE + 0.04 * i, function()
				Frost.grow(c)
			end)
			table.insert(spires, c)
		end
	end

	-- a cold tint on the body (subtle) once the hit flash is over, a cold light, frost mist and glints
	local hl = Instance.new("Highlight")
	hl.FillColor = el.Primary
	hl.FillTransparency = 0.72
	hl.OutlineColor = el.Core
	hl.OutlineTransparency = 0.6
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	local over = false
	task.delay(0.5, function()
		if not over then
			hl.Parent = victim
		end
	end)
	local light = Common.light(torso, el.Light, 10, 1.4)
	local mistAt = Instance.new("Attachment")
	mistAt.Position = Vector3.new(0, -1, 0)
	mistAt.Parent = torso
	local mist = Common.emitter(mistAt, {
		Texture = Common.Tex.SmokeSim,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = Common.seq(el.Core),
		LightEmission = 0.15,
		LightInfluence = 0.7,
		Size = Common.nseq({ { 0, 1 }, { 1, 2.8 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.68 }, { 1, 1 } }),
		Speed = NumberRange.new(0.2, 0.8),
		SpreadAngle = Vector2.new(180, 30),
		Acceleration = Vector3.new(0, -3, 0),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-20, 20),
		Lifetime = NumberRange.new(1, 1.5),
		Rate = 7,
	})
	local glints = Common.emitter(torso, {
		Texture = Common.Tex.Spark4,
		Color = Common.seq(el.Core),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0 }, { 0.5, 0.55 }, { 1, 0 } }),
		Rotation = NumberRange.new(0, 90),
		Lifetime = NumberRange.new(0.3, 0.5),
		Rate = 5,
		SpreadAngle = Vector2.new(180, 180),
		Speed = NumberRange.new(0.5, 1.5),
	})
	Common.sound("ShardCast", root.Position)

	local done = false
	return function()
		if done then
			return
		end
		done = true
		conn:Disconnect()
		mist.Enabled = false
		glints.Enabled = false
		Common.cleanup(mistAt, 1.6)
		hl:Destroy()
		light:Destroy()
		over = true
		local center = torso.Position
		-- the ice heats to white, then the pieces pop one by one from the head down (white for 2 frames, then
		-- mist and chips), the spires round the feet last
		local order = {}
		for _, pc in ipairs(pieces) do
			if pc.part.Parent then
				table.insert(order, pc.part)
				Common.tween(pc.part, 0.1, { Color = el.Core })
				if pc.core then
					pc.core:Destroy()
				end
			end
		end
		table.sort(order, function(x, y)
			return x.Position.Y > y.Position.Y
		end)
		local budget = Kit.budget.new(center, Kit.isMine(nil, victim))
		local left = Kit.removeInOrder(order, 0.03, "ice", {
			el = el,
			color = Frost.ICE,
			core = Frost.EDGE,
			budget = budget,
			delay = 0.1,
		})
		task.delay(left * 0.7, function()
			Frost.popInOrder(spires, 0.05, el, Kit.budget.new(center, false), 0.08)
		end)
		-- shards, glitter and a puff of frost where the body was
		local _, att = Common.anchor(CFrame.new(center), 2)
		local holder = att.Parent :: BasePart
		holder.Size = Vector3.new(2.5, bodyH, 2.5)
		Common.shards(holder, 28, el.Secondary, {
			Size = Common.nseq({ { 0, 0.8 }, { 1, 0.1 } }),
			Speed = NumberRange.new(10, 22),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -50, 0),
			Lifetime = NumberRange.new(0.4, 0.75),
		})
		Common.burst(holder, 24, {
			Texture = Common.Tex.Spark4,
			Color = Common.seq(el.Core),
			LightEmission = 1,
			Size = Common.nseq({ { 0, 0.5 }, { 1, 0 } }),
			Speed = NumberRange.new(4, 10),
			SpreadAngle = Vector2.new(180, 180),
			Lifetime = NumberRange.new(0.4, 0.8),
		})
		Common.burst(holder, 6, {
			Texture = Common.Tex.SmokeSim,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			Color = Common.seq(el.Core),
			LightInfluence = 0.7,
			Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
			Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
			Speed = NumberRange.new(2, 5),
			SpreadAngle = Vector2.new(180, 60),
			Lifetime = NumberRange.new(0.6, 0.9),
		})
		Common.sound("ShardImpact", center)
	end
end

-- Freeze a body for `time` seconds (a new Freeze replaces the old one). `variant` ("Crust" | "Spiked" | "Rime")
-- is only for testing; normally one is picked at random.
function Freeze.apply(victim: Model, time: number, variant: string?)
	local old = active[victim]
	if old then
		old()
	end
	local el = Common.Config.Spells.Elements.Frost
	local head = (victim:FindFirstChild("Head") or victim:FindFirstChild("HumanoidRootPart")) :: BasePart?
	if not head or time <= 0 then
		return
	end
	local shatter = encase(victim, time, el, variant)
	local _, pop = icon(head, time, el)
	local ended = false
	local function stop()
		if ended then
			return
		end
		ended = true
		if active[victim] == stop then
			active[victim] = nil
		end
		shatter()
		pop()
	end
	active[victim] = stop
	task.delay(time, stop)
	-- gone early (died, left)
	local anc
	anc = victim.AncestryChanged:Connect(function()
		if not victim.Parent then
			anc:Disconnect()
			stop()
		end
	end)
	task.delay(time + 0.5, function()
		if anc.Connected then
			anc:Disconnect()
		end
	end)
end

-- Break the crystals off a frozen body now (Epic wave 3, Freeze Bolt: its burst as the freeze ends shatters them,
-- so the shatter lands with the burst instead of a frame apart). Returns false if the body isn't frozen here.
function Freeze.shatter(victim: Model?): boolean
	local stop = victim and active[victim]
	if not stop then
		return false
	end
	stop()
	return true
end

return Freeze
