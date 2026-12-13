-- Arcane Beam look (Beam alone): energy is sucked into the wand while a ball of light grows on its tip, then
-- a straight beam fires: a white-hot core inside a blue glow with energy streaming along it and lightning
-- coiling around it. Where it ends it sprays sparks, rings and smoke, and burns a glowing crack into the
-- ground. It thins out and snaps off when it stops. Each computer measures the beam itself (it stops at the
-- first thing in its way, like on the server: Forms/Beam.luau).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Mesh = require(script.Parent.Mesh)
local Ground = require(script.Parent.Ground)

local BeamFx = {}

-- Element beams with their own look (W-038): the module draws the whole beam (charge, beam, end) from the
-- same BeamCast data; a spell not listed here gets the Arcane look below. Modules are loaded lazily so a
-- missing module just falls back. Entries: spellId = "ModuleName" (a ModuleScript next to this one).
local Own: { [string]: string } = {
	FlameBeam = "FlameBeam",
	ArcaneBeam = "ArcaneBeam", -- Arcane (Phase C)
	FreezeRay = "FreezeRay",
	JetStream = "JetStream",
	WaterJet = "WaterJet",
	SpikeLine = "SpikeLine",
	LightningBeam = "LightningBeam",
	VoidBeam = "VoidBeam", -- Shadow (Phase E)
	Sunray = "Sunray", -- Light (Phase E)
	ChainShockBeam = "ChainShockBeam", -- Epic pilot: Chain Shock + Beam
	SteamBeam = "SteamBeam", -- Epic wave 1, Steam: a roaring jet of steam that piles up where it hits
	LavaBeam = "LavaBeam", -- Epic wave 1, Lava: a pouring stream of molten rock
	PlasmaBeam = "PlasmaBeam", -- Epic wave 1: Plasma + Beam (its jumps by SpellStep)
	FirestormBeam = "FirestormBeam", -- Epic wave 1, Firestorm: a jet of fire wind corkscrewing out of the palm
	DarkFlameBeam = "DarkFlameBeam", -- Epic wave 2, Dark Flame: a torrent of black fire (its leaps by SpellStep)
	SolarFlareBeam = "SolarFlareBeam", -- Epic wave 2, Solar Flare: focused sunlight (its ray jumps by SpellStep)
	CrystalShockBeam = "CrystalShockBeam", -- Epic wave 2, Crystal Shock: a beam of cold current; its row of crystals by SpellStep
	GeyserBeam = "GeyserBeam", -- Epic wave 2, Geyser: a jet of boiling water (its geyser by SpellStep)
	GlacierBeam = "GlacierBeam", -- Epic wave 3, Glacier: a freezing torrent of ice (its row of spikes by SpellStep)
	BlizzardBeam = "BlizzardBeam", -- Epic wave 3, Blizzard: a held gale of driving snow, snow drifting off its sides
	FreezeBeam = "FreezeBeam", -- Epic wave 3, Freeze: a jet of freezing water (the freeze jumps on by SpellStep)
	FrostbiteBeam = "FrostbiteBeam", -- Epic wave 3, Frostbite: cold darkness pouring along a pale ice core (its bites by SpellStep)
	BlackThunderBeam = "BlackThunderBeam", -- Epic batch 12, Black Thunder: Lightning Beam + black bolts along its line
	LaserBeam = "LaserBeam", -- Epic batch 13
	SandstormBeam = "SandstormBeam", -- Epic batch 13
	HurricaneBeam = "HurricaneBeam", -- Epic batch 13
	SmokeBeam = "SmokeBeam", -- Epic batch 13
	AuroraBeam = "AuroraBeam", -- Epic batch 13
	MudBeam = "MudBeam", -- Epic batch 14
	SinkholeBeam = "SinkholeBeam", -- Epic batch 14
	CrystalBeam = "CrystalBeam", -- Epic batch 14
	InkBeam = "InkBeam", -- Epic batch 14
	HealingSpringBeam = "HealingSpringBeam", -- Epic batch 14
	EclipseBeam = "EclipseBeam", -- Epic batch 14
}

local function ownLook(spellId: string)
	local name = Own[spellId]
	local mod = name and script.Parent:FindFirstChild(name)
	if not mod then
		return nil
	end
	local ok, look = pcall(require, mod)
	return if ok and type(look) == "table" and look.cast then look else nil
end

local function makeBeam(
	a0: Attachment,
	a1: Attachment,
	width: number,
	color: ColorSequence,
	transparency: number,
	parent: Instance
)
	local b = Instance.new("Beam")
	b.Attachment0 = a0
	b.Attachment1 = a1
	b.Width0 = width
	b.Width1 = width
	b.FaceCamera = true
	b.LightEmission = 1
	b.LightInfluence = 0
	b.Segments = 1
	b.Color = color
	b.Transparency = NumberSequence.new(transparency)
	b.Parent = parent
	return b
end

function BeamFx.cast(data)
	local own = ownLook(data.spell)
	if own then
		own.cast(data)
		return
	end
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local dir: Vector3 = data.dir
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local function startPos(): Vector3
		return Common.castPoint(char, data.spell) or root.Position
	end

	-- 1. charge: energy pulled in, a ball of light growing on the wand tip
	local chargeHolder, chargeAtt = Common.anchor(CFrame.new(startPos()), spell.WindUp + spell.BeamTime + 0.5)
	local pull = Common.emitter(chargeAtt, {
		Texture = Common.Tex.Specs,
		Rate = 120,
		Color = Common.seq(el.Core, el.Secondary),
		Size = Common.nseq({ { 0, 0.25 }, { 1, 0.05 } }),
		Speed = NumberRange.new(-12, -8),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.25),
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local ball = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.3,
		CFrame = CFrame.new(startPos()),
		Color = el.Core,
	})
	Common.tween(ball, spell.WindUp, { Size = Vector3.one * 1.4 })
	local glowBall = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.6,
		CFrame = CFrame.new(startPos()),
		Color = el.Primary,
		Transparency = 0.5,
	})
	Common.tween(glowBall, spell.WindUp, { Size = Vector3.one * 2.6 })
	Common.sound("BeamCharge", root, el)

	-- 2. the beam
	local startPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(startPos()) })
	local endPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(startPos()) })
	local a0 = Instance.new("Attachment")
	a0.Parent = startPart
	local a1 = Instance.new("Attachment")
	a1.Parent = endPart
	local beams = {}
	local endEmitters = {}
	local light = Common.light(endPart, el.Light, 14, 0)
	local startLight = Common.light(startPart, el.Light, 12, 0)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char, Common.Folder }

	local firing = false
	local cracked = false
	local t0 = os.clock()
	local nextArc, nextRing = 0, 0
	-- 3D: a solid glowing core rod and twisting energy strands wrapped around the beam (made when it fires)
	local rod: MeshPart?, helix: MeshPart?, helix2: MeshPart?
	local nextEndRing = 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - t0
		local hum = char:FindFirstChildOfClass("Humanoid")
		local stopped = char.Parent == nil
			or not hum
			or hum.Health <= 0
			or char:GetAttribute("Ragdolled")
			or Common.cancelledSince(char, t0) -- hit while charging (W-037)
		local s = startPos()
		ball.CFrame = CFrame.new(s)
		glowBall.CFrame = CFrame.new(s)
		chargeHolder.CFrame = CFrame.new(s)
		if not firing and t >= spell.WindUp and not stopped then
			firing = true
			pull.Enabled = false
			table.insert(beams, makeBeam(a0, a1, 0.55, Common.seq(el.Core), 0, startPart))
			table.insert(beams, makeBeam(a0, a1, 1.6, Common.seq(el.Secondary, el.Primary), 0.35, startPart))
			table.insert(beams, makeBeam(a0, a1, 3.2, Common.seq(el.Primary), 0.75, startPart))
			local flow = makeBeam(a0, a1, 2.2, Common.seq(el.Core, el.Secondary), 0.45, startPart)
			flow.Texture = Common.Tex.Swoosh
			flow.TextureMode = Enum.TextureMode.Wrap
			flow.TextureLength = 5
			flow.TextureSpeed = 6
			table.insert(beams, flow)
			local endAtt = Instance.new("Attachment")
			endAtt.Parent = endPart
			table.insert(
				endEmitters,
				Common.emitter(endAtt, { -- sparks spraying off the end
					Texture = Common.Tex.Square,
					Orientation = Enum.ParticleOrientation.VelocityParallel,
					Squash = Common.nseq({ { 0, 2.4 }, { 1, 2 } }),
					Rate = 90,
					Color = Common.seq(el.Core, el.Secondary),
					Size = Common.nseq({ { 0, 0.3 }, { 1, 0 } }),
					Speed = NumberRange.new(20, 40),
					Acceleration = Vector3.new(0, -40, 0),
					Drag = 3,
					Lifetime = NumberRange.new(0.2, 0.4),
					SpreadAngle = Vector2.new(70, 70),
					EmissionDirection = Enum.NormalId.Front,
				})
			)
			table.insert(
				endEmitters,
				Common.emitter(endAtt, { -- glow at the end
					Texture = Common.Tex.Glow,
					Rate = 30,
					Color = Common.seq(el.Primary),
					Size = Common.nseq({ { 0, 5 }, { 1, 7 } }),
					Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.12, 0.18),
				})
			)
			table.insert(
				endEmitters,
				Common.emitter(endAtt, { -- dark smoke boiling off
					Texture = Common.Tex.SmokeFlip,
					FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
					FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
					Rate = 14,
					Color = Common.seq(el.Dark),
					LightEmission = 0,
					Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
					Transparency = Common.nseq({ { 0, 0.4 }, { 1, 0.9 } }),
					Speed = NumberRange.new(3, 6),
					Lifetime = NumberRange.new(0.5, 0.8),
					SpreadAngle = Vector2.new(60, 60),
					EmissionDirection = Enum.NormalId.Front,
				})
			)
			light.Brightness = 4
			startLight.Brightness = 3
			Common.sound("BeamFire", root, el)
		end
		if firing then
			local hit = workspace:Spherecast(s, spell.Radius * 0.5, dir * spell.Range, params)
			local e = if hit then hit.Position else s + dir * spell.Range
			local n = if hit then hit.Normal else -dir
			startPart.CFrame = CFrame.lookAt(s, e)
			if not rod then
				rod = Mesh.clone("BeamCore", { Color = el.Core, Material = Enum.Material.Neon, Transparency = 0.1 })
				helix = Mesh.clone(
					"HelixStrands",
					{ Color = el.Secondary, Material = Enum.Material.Neon, Transparency = 0.25 }
				)
				helix2 = Mesh.clone(
					"HelixStrands",
					{ Color = el.Primary, Material = Enum.Material.Neon, Transparency = 0.55 }
				)
			end
			local beamLen = (e - s).Magnitude
			local along = CFrame.lookAt(s, e) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.new(0, beamLen / 2, 0)
			local rodPulse = 1 + math.sin(t * 40) * 0.08
			if rod then
				rod.Size = Vector3.new(0.5 * rodPulse, beamLen, 0.5 * rodPulse)
				rod.CFrame = along
			end
			if helix then
				helix.Size = Vector3.new(1.5, beamLen, 1.5)
				helix.CFrame = along * CFrame.Angles(0, t * 14, 0)
			end
			if helix2 then
				helix2.Size = Vector3.new(2.3, beamLen, 2.3)
				helix2.CFrame = along * CFrame.Angles(0, -t * 9 + 1, 0)
			end
			nextEndRing -= dt
			if nextEndRing <= 0 and hit then -- pressure rings pulsing off the surface the beam burns into
				nextEndRing = 0.09
				Mesh.energy("ThinRing", {
					cf = Mesh.up(e + n * 0.1, n),
					scale = Vector3.new(0.6, 2, 0.6),
					grow = Vector3.new(4, 1, 4),
					time = 0.22,
					hold = 0,
					alpha = { 0.2, 1 },
					dark = false,
				}, el)
			end
			endPart.CFrame = CFrame.lookAt(e, e + n)
			local pulse = 1 + math.sin(t * 40) * 0.12
			for i, b in ipairs(beams) do
				local w = ({ 0.55, 1.6, 3.2, 2.2 })[i] * pulse
				b.Width0, b.Width1 = w * 0.8, w
			end
			light.Brightness = 3.5 + math.sin(t * 30) * 1
			nextArc -= dt
			if nextArc <= 0 then -- lightning coiling around the beam
				nextArc = 0.05
				local len = (e - s).Magnitude
				local k = math.random() * 0.8
				local p = s + (e - s) * k
				local side = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5).Unit
				Common.arc(
					p + side * 0.8,
					p + (e - s).Unit * math.min(len * 0.2, 5) - side * 0.8,
					el.Secondary,
					0.08,
					0.07,
					0.6,
					4
				)
			end
			nextRing -= dt
			if nextRing <= 0 and hit then -- rings pushed out where it hits
				nextRing = 0.18
				Common.sharpRing(
					endPart:FindFirstChildOfClass("Attachment") :: Attachment,
					el.Secondary,
					el.Dark,
					1,
					6,
					0.25
				)
			end
			if hit and not cracked and hit.Normal.Y > 0.6 then
				cracked = true
				local look = Ground.find(e, hit.Normal, 3)
				if look then -- the beam burns a glowing crack into the ground
					Ground.crack(
						look.position,
						look.normal,
						6,
						{ glow = el.Primary, glowCore = el.Core, glowTime = spell.BeamTime }
					)
					Ground.scorch(look.position, look.normal, 5)
				end
			end
		end
		if t >= spell.WindUp + spell.BeamTime or stopped then
			conn:Disconnect()
			pull.Enabled = false
			for _, em in ipairs(endEmitters) do
				em.Enabled = false
			end
			-- thin out and snap off
			local fadeStart = os.clock()
			local fade
			fade = RunService.RenderStepped:Connect(function()
				local k = math.clamp((os.clock() - fadeStart) / 0.15, 0, 1)
				for _, b in ipairs(beams) do
					b.Width0 *= 1 - k
					b.Width1 *= 1 - k
				end
				if k >= 1 then
					fade:Disconnect()
				end
			end)
			for _, m in ipairs({ rod, helix, helix2 }) do
				if m then
					Common.tween(m, 0.15, { Transparency = 1, Size = m.Size * Vector3.new(0.1, 1, 0.1) })
					Common.cleanup(m, 0.3)
				end
			end
			Common.tween(ball, 0.15, { Size = Vector3.zero, Transparency = 1 })
			Common.tween(glowBall, 0.15, { Size = Vector3.zero, Transparency = 1 })
			Common.tween(light, 0.2, { Brightness = 0 })
			Common.tween(startLight, 0.2, { Brightness = 0 })
			for _, p in ipairs({ startPart, endPart, ball, glowBall }) do
				Common.cleanup(p, 0.8)
			end
		end
	end)
	Common.shake(0.15, spell.WindUp + spell.BeamTime, root.Position, 25)
end

return BeamFx
