-- Spell Lab: a floating test floor with training dummies, built when the server starts, only in
-- the places in Config.Lab.PlaceIds (Wizard Test). Used to tune how spells look and feel (W-012).
--   * plain dummies at several distances, two near the edge to knock off
--   * a dummy that walks left and right (practice hitting a moving target)
--   * a dummy that sends out its deflect wave every few seconds (see it deflect spells)
--   * a dummy on the high ground that shoots Arcane Bolts at you (practice your Block)

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Targets = require(Shared.Modules.Targets)
local RagdollService = require(script.Parent.RagdollService)
local SpellService = require(script.Parent.SpellService)
local DeflectService = require(script.Parent.DeflectService)

local SpellLab = {}

local cfg = Config.Lab
local O = cfg.Origin
local labFolder: Folder

local function part(props): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		(p :: any)[k] = v
	end
	p.Parent = props.Parent or labFolder
	return p
end

local function buildArena()
	local half = cfg.FloorSize / 2
	-- floor: top surface at O.Y
	part({
		Name = "Floor",
		Size = Vector3.new(cfg.FloorSize, 6, cfg.FloorSize),
		CFrame = CFrame.new(O - Vector3.new(0, 3, 0)),
		Material = Enum.Material.Grass,
		Color = Color3.fromRGB(88, 150, 72),
	})
	-- stone rim under the floor so the edge reads clearly
	part({
		Name = "Rim",
		Size = Vector3.new(cfg.FloorSize + 1, 10, cfg.FloorSize + 1),
		CFrame = CFrame.new(O - Vector3.new(0, 8.5, 0)),
		Material = Enum.Material.Slate,
		Color = Color3.fromRGB(120, 112, 140),
	})
	-- a lump of rock hanging below, so it looks like a floating island
	part({
		Name = "Underside",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * (cfg.FloorSize * 0.75),
		CFrame = CFrame.new(O - Vector3.new(0, cfg.FloorSize * 0.375 + 12, 0)),
		Material = Enum.Material.Slate,
		Color = Color3.fromRGB(95, 88, 115),
	})

	-- high ground with stairs (test Slam and Bolt across heights)
	local hx, hz, hh = 42, -38, 12
	part({
		Name = "HighGround",
		Size = Vector3.new(36, hh, 36),
		CFrame = CFrame.new(O + Vector3.new(hx, hh / 2, hz)),
		Material = Enum.Material.Cobblestone,
		Color = Color3.fromRGB(150, 142, 170),
	})
	part({
		Name = "HighGroundTop",
		Size = Vector3.new(36, 0.4, 36),
		CFrame = CFrame.new(O + Vector3.new(hx, hh + 0.2, hz)),
		Material = Enum.Material.Grass,
		Color = Color3.fromRGB(88, 150, 72),
	})
	local steps = 8
	for i = 1, steps do
		local h = hh * i / steps
		part({
			Name = "Step",
			Size = Vector3.new(10, h, 2.2),
			CFrame = CFrame.new(O + Vector3.new(hx - 6, h / 2, hz + 18 + (steps - i + 1) * 2.2 - 1.1)),
			Material = Enum.Material.Cobblestone,
			Color = Color3.fromRGB(165, 158, 185),
		})
	end

	-- glowing crystals at the corners for colour
	local crystalColors = {
		Color3.fromRGB(45, 110, 255),
		Color3.fromRGB(110, 225, 255),
		Color3.fromRGB(140, 215, 205),
		Color3.fromRGB(70, 90, 200),
	}
	local corners = { Vector3.new(-1, 0, -1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, 1), Vector3.new(1, 0, 1) }
	for i, c in ipairs(corners) do
		local base = O + c * (half - 8)
		for j = 1, 3 do
			local height = 6 + j * 3
			part({
				Name = "Crystal",
				Size = Vector3.new(2, height, 2),
				CFrame = CFrame.new(base + Vector3.new(j * 1.6 - 3, height / 2 - 1, (j % 2) * 1.5))
					* CFrame.Angles(math.rad(8 * j - 12), math.rad(37 * j), math.rad(10 - 6 * j)),
				Material = Enum.Material.Neon,
				Color = crystalColors[i],
				Transparency = 0.15,
				CanCollide = false,
			})
		end
	end

	-- spawn pad
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LabSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.CFrame = CFrame.new(O + Vector3.new(0, 0.5, 52))
	spawn.Material = Enum.Material.Slate
	spawn.Color = Color3.fromRGB(120, 125, 140)
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = labFolder
end

local function effect(className: string): any
	local e = Lighting:FindFirstChildOfClass(className)
	if not e then
		e = Instance.new(className)
		e.Parent = Lighting
	end
	return e
end

local function applyLighting()
	local l = cfg.Lighting
	Lighting.ClockTime = l.ClockTime
	Lighting.Brightness = l.Brightness
	local bloom = effect("BloomEffect")
	bloom.Intensity = l.BloomIntensity
	bloom.Size = l.BloomSize
	bloom.Threshold = l.BloomThreshold
	local cc = effect("ColorCorrectionEffect")
	cc.Saturation = l.Saturation
	cc.Contrast = l.Contrast
	local dof = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
	if dof then
		dof.Enabled = false
	end
end

-- ===== Dummies =====

local SPECS = {
	{ name = "Dummy", pos = Vector3.new(0, 0, 18) },
	{ name = "Dummy", pos = Vector3.new(-14, 0, 2) },
	{ name = "Dummy", pos = Vector3.new(14, 0, 2) },
	{ name = "Far Dummy", pos = Vector3.new(0, 0, -30) },
	{ name = "Edge Dummy", pos = Vector3.new(-12, 0, -66) },
	{ name = "Edge Dummy", pos = Vector3.new(-60, 0, 10) },
	{ name = "Moving Dummy", pos = Vector3.new(0, 0, -12), behaviour = "Strafe" },
	{ name = "Blocking Dummy", pos = Vector3.new(-28, 0, 22), behaviour = "Block" },
	{ name = "Bolt Dummy", pos = Vector3.new(42, 12.4, -42), behaviour = "Shoot" },
}

local spawnFacing = O + Vector3.new(0, 0, 52)

-- A training dummy: an R15 body (no wand, W-042), ragdoll joints and full health. Also used by the
-- Spell Showcase (SpellShowcase.luau).
function SpellLab.makeDummy(name: string, cf: CFrame, shirt: Color3, parent: Instance): (Model, Humanoid)
	local desc = Instance.new("HumanoidDescription")
	local skin = Color3.fromRGB(235, 205, 160)
	desc.HeadColor = skin
	desc.LeftArmColor = skin
	desc.RightArmColor = skin
	desc.TorsoColor = shirt
	desc.LeftLegColor = Color3.fromRGB(90, 70, 60)
	desc.RightLegColor = Color3.fromRGB(90, 70, 60)
	local dummy = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	dummy.Name = name
	local hum = dummy:FindFirstChildOfClass("Humanoid")
	hum.DisplayName = name
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOn
	hum.MaxHealth = Config.Combat.MaxHealth
	hum.Health = Config.Combat.MaxHealth
	local animate = dummy:FindFirstChild("Animate")
	if animate then
		animate:Destroy()
	end
	dummy:PivotTo(cf)
	CollectionService:AddTag(dummy, Targets.DUMMY_TAG)
	dummy.Parent = parent
	dummy.HumanoidRootPart:SetNetworkOwner(nil)
	RagdollService.prepare(dummy)
	return dummy, hum
end

local function makeDummy(spec)
	local shirt = if spec.behaviour == "Shoot"
		then Color3.fromRGB(45, 80, 170)
		elseif spec.behaviour == "Block" then Color3.fromRGB(110, 200, 255)
		else Color3.fromRGB(230, 120, 80)
	local pos = O + spec.pos + Vector3.new(0, 3.2, 0)
	local look = Vector3.new(spawnFacing.X, pos.Y, spawnFacing.Z)
	return SpellLab.makeDummy(spec.name, CFrame.lookAt(pos, look), shirt, labFolder)
end

local function nearestPlayer(from: Vector3, range: number): BasePart?
	local best, bestDist = nil, range
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		if c and Targets.isAlive(c) then
			local r = Targets.root(c)
			local d = (r.Position - from).Magnitude
			if d < bestDist then
				best, bestDist = r, d
			end
		end
	end
	return best
end

local function faceToward(root: BasePart, target: Vector3)
	local flatTarget = Vector3.new(target.X, root.Position.Y, target.Z)
	if (flatTarget - root.Position).Magnitude > 0.5 then
		root.CFrame = CFrame.lookAt(root.Position, flatTarget)
	end
end

local function runBehaviour(dummy: Model, hum: Humanoid, spec)
	local root = Targets.root(dummy)
	local alive = function()
		return dummy.Parent ~= nil and hum.Health > 0
	end
	if spec.behaviour == "Strafe" then
		local a = O + spec.pos + Vector3.new(-18, 0, 0)
		local b = O + spec.pos + Vector3.new(18, 0, 0)
		local toB = true
		hum.WalkSpeed = 12
		while alive() do
			if not dummy:GetAttribute("Ragdolled") then
				hum:MoveTo(if toB then b else a)
				hum.MoveToFinished:Wait()
				toB = not toB
			else
				task.wait(0.3)
			end
		end
	elseif spec.behaviour == "Block" then
		local block = Config.Spells.List.Block
		while alive() do
			task.wait(1.25)
			if alive() and not dummy:GetAttribute("Ragdolled") then
				local target = nearestPlayer(root.Position, 200)
				if target then
					faceToward(root, target.Position)
				end
				DeflectService.cast(dummy, root, root.CFrame.LookVector, "Block", 0)
				task.wait(block.Duration)
			end
		end
	elseif spec.behaviour == "Shoot" then
		local seq = 0
		while alive() do
			task.wait(2.5)
			local target = nearestPlayer(root.Position, 130)
			if target and alive() and not dummy:GetAttribute("Ragdolled") then
				faceToward(root, target.Position)
				task.wait(0.15)
				seq += 1
				SpellService.cast(nil, dummy, "ArcaneBolt", target.Position + Vector3.new(0, 0.5, 0), seq)
			end
		end
	end
end

local function spawnDummy(spec)
	local dummy, hum = makeDummy(spec)
	hum.Died:Connect(function()
		task.delay(cfg.DummyRespawn, function()
			dummy:Destroy()
			spawnDummy(spec)
		end)
	end)
	if spec.behaviour then
		task.spawn(runBehaviour, dummy, hum, spec)
	end
end

function SpellLab.start()
	if not table.find(cfg.PlaceIds, game.PlaceId) then
		return
	end
	labFolder = Instance.new("Folder")
	labFolder.Name = "SpellLab"
	labFolder.Parent = workspace
	-- the lab replaces the default baseplate and spawn of the empty test place
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	local oldSpawn = workspace:FindFirstChild("SpawnLocation")
	if oldSpawn then
		oldSpawn:Destroy()
	end
	buildArena()
	applyLighting()
	for _, spec in ipairs(SPECS) do
		task.spawn(spawnDummy, spec)
	end
end

return SpellLab
