-- The hub portal's life, drawn on your own screen only (the teleport itself is server/PortalService).
--   * the round swirl layers (MeshParts tagged "PortalFX", attribute spin_deg_per_s from Blender) turn
--     around the portal axis; the stone ring never moves. Negative speed = counter-clockwise seen from
--     the front, so the spiral arms crawl inward. The bright core (speed 0) breathes instead.
--   * motes drift from the rim into the centre, soft mist rolls at the foot, lightning crackles on the rim,
--     the violet light pulses, and two looping sounds (hum + deep drone) make it hum like another world.
--   * walking in gives a short violet flash and a whoosh.
-- Markers (invisible parts with attribute Kind) come from Tools/Portal/portal.py. Numbers: Config.Hub.Portal.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)

local PortalClient = {}

local cfg = Config.Hub.Portal
local TEX = Config.Vfx.Textures
local VIOLET = Color3.fromRGB(154, 85, 255)
local PALE = Color3.fromRGB(226, 208, 255)

local player = Players.LocalPlayer

type Layer = { part: BasePart, base: CFrame, size: Vector3, spin: number }
type Portal = {
	layers: { Layer },
	centre: Vector3,
	light: PointLight?,
	sparks: { ParticleEmitter },
	crackle: Sound?,
	trigger: BasePart?,
	nextSpark: number,
}

local portals: { Portal } = {}

local function sound(spec, parent: Instance, looped: boolean): Sound
	local s = Instance.new("Sound")
	s.SoundId = spec.Id
	s.Volume = spec.Volume or 0.5
	s.PlaybackSpeed = spec.Pitch or 1
	s.Looped = looped
	if spec.Range then
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = spec.MinRange or 5
		s.RollOffMaxDistance = spec.Range
	end
	s.Parent = parent
	return s
end

local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.LightInfluence = 0
	e.LockedToPart = false
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

local function seq(...): NumberSequence
	local pts = table.pack(...)
	local keys = {}
	for i = 1, pts.n, 2 do
		table.insert(keys, NumberSequenceKeypoint.new(pts[i], pts[i + 1]))
	end
	return NumberSequence.new(keys)
end

-- one portal = one placed PortalFX model; its markers live in the PRP_Portal model next to it
local function markersNear(centre: Vector3): { BasePart }
	local found = {}
	for _, d in workspace:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Kind") and (d.Position - centre).Magnitude < 14 then
			table.insert(found, d)
		end
	end
	return found
end

local function setup(fxModel: Instance)
	local layers: { Layer } = {}
	local centre = Vector3.zero
	for _, p in fxModel:GetDescendants() do
		if p:IsA("BasePart") and CollectionService:HasTag(p, "PortalFX") then
			table.insert(
				layers,
				{ part = p, base = p.CFrame, size = p.Size, spin = p:GetAttribute("spin_deg_per_s") or 0 }
			)
			centre += p.Position
		end
	end
	if #layers == 0 then
		return
	end
	centre /= #layers

	local portal: Portal = { layers = layers, centre = centre, sparks = {}, nextSpark = 0 }
	for _, mk in markersNear(centre) do
		local kind = mk:GetAttribute("Kind")
		if kind == "light" then
			-- the violet light in the ring (made by the template from the Portal_Light marker)
			portal.light = mk:FindFirstChildOfClass("PointLight")
		elseif kind == "sound" then
			sound(cfg.Sounds.Hum, mk, true):Play()
			sound(cfg.Sounds.Drone, mk, true):Play()
			portal.crackle = sound(cfg.Sounds.Crackle, mk, false)
		elseif kind == "portal_trigger" then
			portal.trigger = mk
		elseif kind == "portal_motes" then
			-- a flat disc as big as the swirl, facing out of the portal: motes start on its rim and drift inward
			local radius = mk:GetAttribute("radius") or 5.8
			mk.Size = Vector3.new(radius * 2, 0.1, radius * 2)
			mk.CFrame = mk.CFrame * CFrame.Angles(math.rad(90), 0, 0)
			emitter(mk, {
				Shape = Enum.ParticleEmitterShape.Disc,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
				ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
				Texture = TEX.GlowSoft,
				Color = ColorSequence.new(PALE, VIOLET),
				LightEmission = 1,
				Size = seq(0, 0.12, 0.3, 0.32, 1, 0),
				Transparency = seq(0, 1, 0.25, 0.1, 1, 1),
				Lifetime = NumberRange.new(1.4, 2.4),
				Speed = NumberRange.new(1.6, 3.2),
				Rate = 28,
				Drag = 0.4,
			})
		elseif kind == "portal_mist" then
			local size = mk:GetAttribute("size")
			if typeof(size) == "Vector3" then
				mk.Size = size
			end
			emitter(mk, {
				Shape = Enum.ParticleEmitterShape.Box,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
				Texture = TEX.GlowSoft,
				Color = ColorSequence.new(Color3.fromRGB(120, 70, 220), Color3.fromRGB(60, 30, 120)),
				LightEmission = 0.6,
				Size = seq(0, 2.2, 1, 4.5),
				Transparency = seq(0, 1, 0.3, 0.82, 1, 1),
				Lifetime = NumberRange.new(3, 5),
				Speed = NumberRange.new(0.2, 0.6),
				EmissionDirection = Enum.NormalId.Front,
				Acceleration = Vector3.new(0, 0.15, 0),
				Rotation = NumberRange.new(0, 360),
				RotSpeed = NumberRange.new(-15, 15),
				Rate = 5,
			})
		elseif kind == "portal_spark" then
			table.insert(
				portal.sparks,
				emitter(mk, {
					Enabled = false,
					Texture = TEX.ElectricSplash,
					FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
					FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
					Color = ColorSequence.new(PALE),
					LightEmission = 1,
					Size = seq(0, 2.2, 1, 2.6),
					Lifetime = NumberRange.new(0.3, 0.4),
					Speed = NumberRange.new(0),
					Rotation = NumberRange.new(0, 360),
					ZOffset = 1,
				})
			)
		end
	end
	table.insert(portals, portal)
end

-- violet flash on your screen as you step through
local flashGui: ScreenGui? = nil
local lastFlash = 0
local function flash()
	if os.clock() - lastFlash < cfg.Cooldown then
		return
	end
	lastFlash = os.clock()
	if not flashGui then
		local g = Instance.new("ScreenGui")
		g.Name = "PortalFlash"
		g.IgnoreGuiInset = true
		g.DisplayOrder = 50
		g.ResetOnSpawn = false
		local f = Instance.new("Frame")
		f.Name = "Fill"
		f.Size = UDim2.fromScale(1, 1)
		f.BackgroundColor3 = Color3.fromRGB(150, 90, 255)
		f.BackgroundTransparency = 1
		f.BorderSizePixel = 0
		f.Parent = g
		g.Parent = player:WaitForChild("PlayerGui")
		flashGui = g
	end
	local fill = (flashGui :: ScreenGui).Fill :: Frame
	fill.BackgroundTransparency = 0.15
	TweenService:Create(
		fill,
		TweenInfo.new(cfg.FadeTime * 2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ BackgroundTransparency = 1 }
	):Play()
	local s = sound(cfg.Sounds.Enter, SoundService, false)
	s:Play()
	s.Ended:Once(function()
		s:Destroy()
	end)
end

local function insideBox(part: BasePart, pos: Vector3): boolean
	local rel = part.CFrame:PointToObjectSpace(pos)
	local h = part.Size / 2
	return math.abs(rel.X) < h.X and math.abs(rel.Y) < h.Y and math.abs(rel.Z) < h.Z
end

local function step()
	local t = os.clock()
	local cam = workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position or Vector3.zero
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	for _, portal in portals do
		if root and portal.trigger and insideBox(portal.trigger, root.Position) then
			flash()
		end
		if (camPos - portal.centre).Magnitude > cfg.ActiveDistance then
			continue
		end
		local parts, cframes = {}, {}
		for _, L in portal.layers do
			if L.spin ~= 0 then
				table.insert(parts, L.part)
				table.insert(cframes, L.base * CFrame.Angles(0, 0, math.rad(L.spin * t) % (2 * math.pi)))
			else
				local k = 1 + cfg.CorePulse.Amount * math.sin(t * 2 * math.pi / cfg.CorePulse.Period)
				L.part.Size = Vector3.new(L.size.X * k, L.size.Y * k, L.size.Z)
			end
		end
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
		if portal.light then
			local lp = cfg.LightPulse
			local a = 0.5 + 0.5 * math.sin(t * 2 * math.pi / lp.Period)
			portal.light.Brightness = lp.Min + (lp.Max - lp.Min) * a
		end
		if t >= portal.nextSpark and #portal.sparks > 0 then
			portal.nextSpark = t + cfg.SparkEvery.Min + math.random() * (cfg.SparkEvery.Max - cfg.SparkEvery.Min)
			portal.sparks[math.random(#portal.sparks)]:Emit(1)
			if portal.crackle and math.random() < 0.6 then
				portal.crackle.PlaybackSpeed = 0.9 + math.random() * 0.25
				portal.crackle:Play()
			end
		end
	end
end

function PortalClient.start()
	task.spawn(function()
		-- the alley is part of the saved place; wait until it has streamed in
		local deadline = os.clock() + 30
		local fxModels = {}
		while os.clock() < deadline do
			for _, p in CollectionService:GetTagged("PortalFX") do
				local m = p:FindFirstAncestorOfClass("Model")
				if p:IsDescendantOf(workspace) and m and not table.find(fxModels, m) then
					table.insert(fxModels, m)
				end
			end
			if #fxModels > 0 then
				break
			end
			task.wait(1)
		end
		for _, m in fxModels do
			setup(m)
		end
		RunService.RenderStepped:Connect(step)
	end)
end

return PortalClient
