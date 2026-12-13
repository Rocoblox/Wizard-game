-- Building blocks for spell effects, drawn only on this computer (never sent to the server).
-- Glowing and readable (W-007) but cool, not cartoonish (W-027): small hot cores, streak sparks,
-- lightning arcs and dark smoke for contrast, instead of big soft balls and stars.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local CastPoint = require(Shared.Modules.CastPoint)

local Common = {}
Common.Config = Config

-- Built-in Roblox textures, available on every device without uploading anything.
Common.Tex = {
	Sparkle = "rbxasset://textures/particles/sparkles_main.dds",
	Ring = "rbxasset://textures/particles/explosion01_shockwave_main.dds",
	Core = "rbxasset://textures/particles/explosion01_core_main.dds",
	Implode = "rbxasset://textures/particles/explosion01_implosion_main.dds",
	Smoke = "rbxasset://textures/particles/smoke_main.dds",
	Glow = "rbxasset://textures/particles/forcefield_glow_main.dds",
	Vortex = "rbxasset://textures/particles/forcefield_vortex_main.dds",
	Square = "rbxasset://textures/particles/SquareParticle.png",
}
-- our own textures (Config.Vfx.Textures): CrackA, CrackB, Scorch, RingSharp, Crescent, Shard, Starburst,
-- Spark4, Swoosh, Specs, SmokeFlip, FireFlip, Rocks
for k, v in pairs(Config.Vfx.Textures) do
	Common.Tex[k] = v
end

local folder = Instance.new("Folder")
folder.Name = "SpellFx"
folder.Parent = workspace
Common.Folder = folder

function Common.part(props): BasePart
	local p = Instance.new(props.ClassName or "Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		if k ~= "ClassName" and k ~= "Parent" then
			(p :: any)[k] = v
		end
	end
	p.Parent = props.Parent or folder
	return p
end

function Common.tween(obj: Instance, time: number, goal, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local t = TweenService:Create(
		obj,
		TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
		goal
	)
	t:Play()
	return t
end

function Common.cleanup(obj: Instance, after: number)
	Debris:AddItem(obj, after)
end

-- An invisible anchor point in the world to hang particles/lights on.
function Common.anchor(cf: CFrame, life: number): (BasePart, Attachment)
	local p = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = cf })
	local a = Instance.new("Attachment")
	a.Parent = p
	Common.cleanup(p, life)
	return p, a
end

function Common.seq(...): ColorSequence
	local colors = { ... }
	if #colors == 1 then
		return ColorSequence.new(colors[1])
	end
	local keys = {}
	for i, c in ipairs(colors) do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#colors - 1), c))
	end
	return ColorSequence.new(keys)
end

function Common.nseq(points: { { number } }): NumberSequence
	local keys = {}
	for _, p in ipairs(points) do
		table.insert(keys, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0))
	end
	return NumberSequence.new(keys)
end

-- A particle emitter with sensible glowing defaults; props override.
function Common.emitter(parent: Instance, props): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = Common.Tex.Sparkle
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Rate = 0
	e.Lifetime = NumberRange.new(0.3, 0.5)
	e.Speed = NumberRange.new(0)
	e.Transparency = Common.nseq({ { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } })
	for k, v in pairs(props) do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

-- Emit a burst once (the emitter stays until its parent is cleaned up).
function Common.burst(parent: Instance, count: number, props): ParticleEmitter
	local e = Common.emitter(parent, props)
	e:Emit(count)
	return e
end

function Common.light(parent: Instance, color: Color3, range: number, brightness: number, fade: number?)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
	if fade then
		Common.tween(l, fade, { Brightness = 0 })
	end
	return l
end

-- A sphere that pops outwards and fades: the basic "flash".
function Common.flash(
	pos: Vector3,
	color: Color3,
	fromSize: number,
	toSize: number,
	time: number,
	transparency: number?
)
	local p = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * fromSize,
		CFrame = CFrame.new(pos),
		Color = color,
		Transparency = transparency or 0,
	})
	Common.tween(p, time, { Size = Vector3.one * toSize, Transparency = 1 })
	Common.cleanup(p, time + 0.05)
	return p
end

-- A flat glowing disc that grows and fades (shockwave), lying in the plane given by `normal`.
function Common.disc(
	pos: Vector3,
	normal: Vector3,
	color: Color3,
	fromSize: number,
	toSize: number,
	time: number,
	transparency: number?
)
	-- cylinders point along X; turn X to the normal
	local cf = CFrame.lookAt(pos, pos + normal) * CFrame.Angles(0, math.rad(90), 0)
	local p = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.15, fromSize, fromSize),
		CFrame = cf,
		Color = color,
		Transparency = transparency or 0.2,
	})
	Common.tween(p, time, { Size = Vector3.new(0.05, toSize, toSize), Transparency = 1 })
	Common.cleanup(p, time + 0.05)
	return p
end

-- A crackling lightning arc from p0 to p1: a jagged line of thin glowing segments that
-- flickers out quickly. Used to make arcane energy feel dangerous instead of cute.
function Common.arc(
	p0: Vector3,
	p1: Vector3,
	color: Color3,
	width: number,
	life: number,
	jitter: number?,
	segments: number?
)
	local n = segments or 5
	local dir = p1 - p0
	if dir.Magnitude < 1e-3 then
		return
	end
	local j = jitter or dir.Magnitude * 0.18
	local side = dir:Cross(Vector3.yAxis)
	if side.Magnitude < 1e-3 then
		side = dir:Cross(Vector3.xAxis)
	end
	side = side.Unit
	local up = side:Cross(dir).Unit
	local prev = p0
	for i = 1, n do
		local pt = p0 + dir * (i / n)
		if i < n then
			pt += side * (math.random() * 2 - 1) * j + up * (math.random() * 2 - 1) * j
		end
		local d = (pt - prev).Magnitude
		local seg = Common.part({
			Size = Vector3.new(width, width, d + width * 0.5),
			CFrame = CFrame.lookAt((prev + pt) / 2, pt),
			Color = color,
		})
		Common.tween(seg, life, { Transparency = 1, Size = Vector3.new(width * 0.3, width * 0.3, d) })
		Common.cleanup(seg, life + 0.05)
		prev = pt
	end
end

-- Thin fast streak sparks (stretched along their flight), not cartoon stars.
function Common.sparks(parent: Instance, count: number, props): ParticleEmitter
	local base = {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.6 }, { 1, 2.2 } }),
		Size = Common.nseq({ { 0, 0.35 }, { 1, 0 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 1, 0.4 } }),
		Drag = 5,
	}
	for k, v in pairs(props) do
		base[k] = v
	end
	return Common.burst(parent, count, base)
end

-- A flat shockwave ring lying in the plane of the attachment's front face.
function Common.ring(
	parent: Instance,
	color: ColorSequence,
	fromSize: number,
	toSize: number,
	life: number,
	transparency: number?
)
	return Common.burst(parent, 1, {
		Texture = Common.Tex.Ring,
		Color = color,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(0, 0),
		Speed = NumberRange.new(0.01),
		Size = Common.nseq({ { 0, fromSize }, { 1, toSize } }),
		Transparency = Common.nseq({ { 0, transparency or 0 }, { 0.6, 0.45 }, { 1, 1 } }),
		Lifetime = NumberRange.new(life),
	})
end

-- Dark, unlit smoke for contrast under the glow.
function Common.smoke(parent: Instance, count: number, color: Color3, props)
	local base = {
		Texture = Common.Tex.Smoke,
		Color = Common.seq(color),
		LightEmission = 0,
		LightInfluence = 0,
		Size = Common.nseq({ { 0, 1.5 }, { 1, 5 } }),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(2, 6),
		Drag = 3,
		SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-60, 60),
	}
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	return Common.burst(parent, count, base)
end

-- ===== Sound (each sound has its own hearing distance, owner rule) =====
-- Id may be one id or a list of variants (each an id string or { Id, Pitch?, Volume? }): one is picked at
-- random per play, never the same one twice in a row, so repeats don't all sound alike.
-- Optional fields: StartAt = seconds into the clip to start from (skip a slow lead-in); NoJitter = true keeps the
-- pitch exact (a riser timed to land on a beat). Returns the Sound (nil when there is none).
--
-- Element layer (owner 2026-12-13: spells "sound like all the other ones"): a shared Form sound listed in
-- Config.Sounds.LayerRoles (BoltCast, OrbImpact, SlamImpact...) also plays the element's own layer on top
-- (Layer_Fire_Hit, Layer_Frost_Cast...). The element comes from the optional 3rd argument (an element name,
-- a spell id, an Elements colour table or a spell data table) or, when left out, from the calling module's
-- name when that module is one spell's own effect (its name is the spell id). Mixes use Config.Sounds.LayerMixes.
local lastVariant: { [string]: number } = {}
local elementOfTable: { [any]: string } = {}
for elementName, el in Config.Spells.Elements do
	elementOfTable[el] = elementName
end
local elementOfSource: { [string]: string | false } = {}
local layerLast: { [string]: number } = {}

local function elementOf(e: any): string?
	local list = Config.Spells.List
	if type(e) == "string" then
		if Config.Spells.Elements[e] then
			return e
		end
		local spell = list[e]
		return spell and spell.Element or nil
	elseif type(e) == "table" then
		if elementOfTable[e] then
			return elementOfTable[e]
		end
		if type(e.Element) == "string" then
			return e.Element
		end
		local id = e.spell or e.spellId or e.Spell
		if type(id) == "string" then
			return elementOf(id)
		elseif type(id) == "table" and type(id.Element) == "string" then
			return id.Element
		end
	end
	return nil
end

local function elementOfCaller(source: string?): string?
	if not source then
		return nil
	end
	local known = elementOfSource[source]
	if known == nil then
		local moduleName = string.match(source, "([%w_]+)$")
		known = (moduleName and elementOf(moduleName)) or false
		if not known and moduleName then -- "SteamBolt", "FirestormKit": the longest element name it starts with
			local best = ""
			for elementName in Config.Spells.Elements do
				if #elementName > #best and string.sub(moduleName, 1, #elementName) == elementName then
					best = elementName
				end
			end
			known = best ~= "" and best or false
		end
		elementOfSource[source] = known
	end
	return known or nil
end

local function playLayer(name: string, at: Vector3 | Instance, element: any, source: string?)
	local roles = Config.Sounds.LayerRoles
	local role = roles and roles[name]
	if not role then
		return
	end
	local el = elementOf(element) or elementOfCaller(source)
	if not el then
		return
	end
	local mix = Config.Sounds.LayerMixes and Config.Sounds.LayerMixes[el]
	if mix then
		el = if role == "Cast" then mix[1] else (mix[2] or mix[1])
	end
	local key = "Layer_" .. el .. "_" .. role
	local now = os.clock()
	if now - (layerLast[key] or 0) < 0.1 then -- rain and multi-hits: one layer per tenth of a second
		return
	end
	layerLast[key] = now
	Common.sound(key, at)
end

function Common.sound(name: string, at: Vector3 | Instance, element: any?): Sound?
	local s = Config.Sounds[name]
	if type(s) ~= "table" or s.Id == "" then
		return nil
	end
	playLayer(name, at, element, debug.info(2, "s"))
	local id, pitch, volume = s.Id, s.Pitch, s.Volume
	if type(id) == "table" then
		local n = #id
		if n == 0 then
			return nil
		end
		local i = math.random(n)
		if n > 1 and i == lastVariant[name] then
			i = i % n + 1
		end
		lastVariant[name] = i
		local v = id[i]
		if type(v) == "table" then
			id, pitch, volume = v.Id, v.Pitch or pitch, v.Volume or volume
		else
			id = v
		end
	end
	local parent: Instance
	if typeof(at) == "Vector3" then
		parent = Common.anchor(CFrame.new(at), math.max(6, (s.Length or 0) + 0.5))
	else
		parent = at
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = s.MinRange
	sound.RollOffMaxDistance = s.Range
	local jitter = if s.NoJitter then 0 else (Config.Sounds.PitchJitter or 0.05)
	sound.PlaybackSpeed = (pitch or 1) * (1 - jitter + math.random() * 2 * jitter)
	sound.Parent = parent
	if s.StartAt then
		sound.TimePosition = s.StartAt
	end
	sound:Play()
	if s.Length then -- cut long clips short with a quick fade
		task.delay(s.Length, function()
			if sound.Parent then
				Common.tween(sound, 0.15, { Volume = 0 })
			end
		end)
		Common.cleanup(sound, s.Length + 0.2)
	else
		Common.cleanup(sound, 6)
	end
	return sound
end

-- ===== Camera shake for this player (kept light) =====
local shakes = {}
RunService:BindToRenderStep("SpellShake", Enum.RenderPriority.Camera.Value + 1, function()
	local cam = workspace.CurrentCamera
	local t = os.clock()
	local total = 0
	for i = #shakes, 1, -1 do
		local s = shakes[i]
		local k = 1 - (t - s.t0) / s.time
		if k <= 0 then
			table.remove(shakes, i)
		else
			total += s.strength * k * k
		end
	end
	if total > 0 then
		local r = math.rad(total)
		cam.CFrame *= CFrame.Angles(
			(math.noise(t * 25, 1) * r),
			(math.noise(t * 25, 2) * r),
			(math.noise(t * 25, 3) * r * 0.5)
		)
	end
end)

function Common.shake(strength: number, time: number, from: Vector3?, range: number?)
	if from and range then
		local cam = workspace.CurrentCamera
		local d = (cam.Focus.Position - from).Magnitude
		if d > range then
			return
		end
		strength *= 1 - d / range
	end
	table.insert(shakes, { strength = strength * 6, time = time, t0 = os.clock() })
end

-- ===== Damage numbers (only the attacker sees them) =====
function Common.damageNumber(_victim: Model, amount: number, point: Vector3)
	local cfg = Config.Combat.DamageNumbers
	if not cfg.Enabled then
		return
	end
	local p = Common.anchor(
		CFrame.new(point + Vector3.new(math.random() * 2 - 1, 1.5, math.random() * 2 - 1)),
		cfg.Lifetime + 0.1
	)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(3, 1.5)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Adornee = p
	gui.Parent = p
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Text = tostring(math.floor(amount + 0.5))
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = Color3.fromRGB(255, 235, 200)
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(20, 20, 30)
	stroke.Parent = label
	gui.Size = UDim2.fromScale(1.5, 0.75)
	Common.tween(gui, 0.12, { Size = UDim2.fromScale(3.4, 1.7) }, Enum.EasingStyle.Back)
	Common.tween(p, cfg.Lifetime, { CFrame = p.CFrame + Vector3.new(0, cfg.Rise, 0) })
	task.delay(cfg.Lifetime * 0.5, function()
		Common.tween(label, cfg.Lifetime * 0.5, { TextTransparency = 1 })
		Common.tween(stroke, cfg.Lifetime * 0.5, { Transparency = 1 })
	end)
end

-- ===== Layered impact pieces (the reference pack's style: every glowing layer gets a dark twin,
-- flashes pop big and vanish fast, debris and smoke are animated flipbooks) =====

-- A spiky flash that pops out and shrinks away in a blink.
function Common.starFlash(parent: Instance, color: Color3, size: number, life: number?)
	return Common.burst(parent, 2, {
		Texture = Common.Tex.Starburst,
		Color = Common.seq(color),
		Size = Common.nseq({ { 0, size }, { 1, size * 0.2 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 1, 0.6 } }),
		Lifetime = NumberRange.new(life or 0.14),
		Rotation = NumberRange.new(0, 360),
		Speed = NumberRange.new(0),
	})
end

-- A hard-edged shockwave ring flat in the attachment's front plane, with a dark unlit twin just behind it
-- (the twin gives contrast on bright ground and in daylight).
function Common.sharpRing(parent: Instance, color: Color3, dark: Color3, fromSize: number, toSize: number, life: number)
	Common.burst(parent, 1, {
		Texture = Common.Tex.RingSharp,
		Color = Common.seq(dark),
		LightEmission = 0,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(0, 0),
		Speed = NumberRange.new(0.01),
		Size = Common.nseq({ { 0, fromSize * 1.05 }, { 1, toSize * 1.04 } }),
		Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
		Lifetime = NumberRange.new(life),
	})
	return Common.burst(parent, 1, {
		Texture = Common.Tex.RingSharp,
		Color = Common.seq(color),
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(0, 0),
		Speed = NumberRange.new(0.01),
		Size = Common.nseq({ { 0, fromSize }, { 1, toSize } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.7, 0.4 }, { 1, 1 } }),
		Lifetime = NumberRange.new(life),
	})
end

-- Glowing specks plus the same number of dark specks (the reference's "Specs" / "SpecsDark" pair).
function Common.specks(parent: Instance, count: number, color: Color3, dark: Color3, props)
	local base = {
		Texture = Common.Tex.Specs,
		Size = Common.nseq({ { 0, 0.22 }, { 1, 0 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 1, 0.2 } }),
		Speed = NumberRange.new(15, 35),
		Drag = 4,
		Lifetime = NumberRange.new(0.4, 0.8),
		SpreadAngle = Vector2.new(180, 180),
	}
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	local glow = table.clone(base)
	glow.Color = Common.seq(color)
	Common.burst(parent, count, glow)
	local unlit = table.clone(base)
	unlit.Color = Common.seq(dark)
	unlit.LightEmission = 0
	unlit.Size = Common.nseq({ { 0, 0.18 }, { 1, 0 } })
	return Common.burst(parent, math.ceil(count * 0.7), unlit)
end

-- Thin sharp shards flying out (energy shards, or ground grit when dark/unlit).
function Common.shards(parent: Instance, count: number, color: Color3, props)
	local base = {
		Texture = Common.Tex.Shard,
		Color = Common.seq(color),
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Size = Common.nseq({ { 0, 0.9 }, { 1, 0.1 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 1, 0.3 } }),
		Speed = NumberRange.new(30, 55),
		Drag = 5,
		Lifetime = NumberRange.new(0.2, 0.4),
		SpreadAngle = Vector2.new(70, 70),
		EmissionDirection = Enum.NormalId.Front,
	}
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	return Common.burst(parent, count, base)
end

-- Animated smoke puffs (flipbook), unlit by default.
function Common.flipSmoke(parent: Instance, count: number, color: Color3, props)
	local base = {
		Texture = Common.Tex.SmokeFlip,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = Common.seq(color),
		LightEmission = 0,
		LightInfluence = 0.6,
		Size = Common.nseq({ { 0, 2 }, { 1, 6 } }),
		Transparency = Common.nseq({ { 0, 0.15 }, { 1, 0.6 } }),
		Lifetime = NumberRange.new(0.7, 1.1),
		Speed = NumberRange.new(3, 8),
		Drag = 3,
		SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-40, 40),
	}
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	return Common.burst(parent, count, base)
end

-- Rock debris (flipbook with 4 different rocks, each particle picks one) in the ground's colour.
function Common.rocks(parent: Instance, count: number, color: Color3, props)
	local base = {
		Texture = Common.Tex.Rocks,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2,
		FlipbookMode = Enum.ParticleFlipbookMode.Random,
		Color = Common.seq(color),
		LightEmission = 0,
		LightInfluence = 1,
		Size = Common.nseq({ { 0, 0.9 }, { 1, 0.6 } }),
		Speed = NumberRange.new(20, 40),
		Acceleration = Vector3.new(0, -80, 0),
		Lifetime = NumberRange.new(0.7, 1.2),
		SpreadAngle = Vector2.new(50, 50),
		EmissionDirection = Enum.NormalId.Front,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-300, 300),
		Transparency = Common.nseq({ { 0, 0 }, { 0.85, 0 }, { 1, 1 } }),
	}
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	return Common.burst(parent, count, base)
end

function Common.element(spellId: string)
	local spell = Config.Spells.List[spellId]
	return Config.Spells.Elements[spell.Element], spell
end

-- Where a spell comes out of this body right now (W-042: no wands): its Source in Config.Spells, e.g. just in
-- front of the right palm, between both palms, past the fist, in front of the chest or on the ground. Without a
-- spellId: the right palm. Follows the cast pose, so effects sit on the moving hand (shared/Modules/CastPoint).
function Common.castPoint(char: Model, spellId: string?): Vector3?
	return CastPoint.live(char, spellId)
end

-- DEPRECATED (wands removed, W-042): use Common.castPoint(char, spellId). Kept so older code still runs.
function Common.wandTip(char: Model, spellId: string?): Vector3?
	return Common.castPoint(char, spellId)
end

-- ===== charging and cancelling (W-037) =====
-- A hit during a spell's charge cancels it (decided by the server, server/CastCharge). Effects that release
-- something after the charge use Common.afterCharge, so a cancelled cast never releases on any screen.
local cancelledAt: { [Instance]: number } = {}
Common.Cancelled = Instance.new("BindableEvent") -- (caster)

function Common.cancelCast(caster: Instance)
	cancelledAt[caster] = os.clock()
	Common.Cancelled:Fire(caster)
end

-- Was this caster's cast cancelled after `since` (an os.clock() time)?
function Common.cancelledSince(caster: Instance?, since: number): boolean
	return caster ~= nil and (cancelledAt[caster] or -1) >= since
end

-- Run fn after the charge (delay seconds) unless the cast was cancelled in the meantime.
function Common.afterCharge(caster: Instance?, delay: number, fn: () -> ())
	local t0 = os.clock()
	task.delay(delay, function()
		if not Common.cancelledSince(caster, t0) then
			fn()
		end
	end)
end

return Common
