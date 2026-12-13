-- Spell Showcase (test places only, Config.Lab.PlaceIds): a small dark stage next to the Spell Lab where a
-- wizard casts whichever spell you pick at four dummies, so each spell's animation and VFX can be watched
-- from outside, from any camera angle, on loop (SPELL_PLAN.md). Uses the real cast path (SpellService), so
-- what you see here is exactly what players see in a fight.
--
-- Remotes.Showcase (player -> server):
--   "Cast", spellId      the wizard casts it once
--   "Loop", spellId|nil  keep casting it (nil = stop)
--   "Interrupt", spellId the wizard starts casting it and is hit halfway through the charge: the cast is
--                        cancelled (W-037) - for checking the fizzle and that nothing is released
--   "Against", {wall, shot}  the wizard puts up a wall (Wind Wall, Waterfall...) and the front dummy fires
--                        a spell back through it (to watch it bend aside or be put out)
--   "Reset"              heal the dummies and put everyone back on their marks
--   "Go", "Hub"|"Lab"|"Showcase"|"Arena"   teleport the player (test buttons)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Targets = require(Shared.Modules.Targets)
local Remotes = require(script.Parent.Remotes)
local SpellService = require(script.Parent.SpellService)
local SpellLab = require(script.Parent.SpellLab)
local HitService = require(script.Parent.HitService)

local SpellShowcase = {}

local cfg = Config.Lab.Showcase
local O = cfg.Origin
local folder: Folder
local caster: Model? = nil
local targets: { [number]: Model } = {}
local loopSpell: string? = nil
local loopToken = 0
local seq = 0

local function part(props): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		(p :: any)[k] = v
	end
	p.Parent = props.Parent or folder
	return p
end

local function buildStage()
	local sx, sz = cfg.Size.X, cfg.Size.Y
	-- dark, plain floor so the effects read clearly
	part({
		Name = "Floor",
		Size = Vector3.new(sx, 4, sz),
		CFrame = CFrame.new(O - Vector3.new(0, 2, 0)),
		Material = Enum.Material.Slate,
		Color = Color3.fromRGB(46, 48, 58),
	})
	part({
		Name = "Underside",
		Size = Vector3.new(sx + 1, 6, sz + 1),
		CFrame = CFrame.new(O - Vector3.new(0, 6, 0)),
		Material = Enum.Material.Slate,
		Color = Color3.fromRGB(70, 66, 86),
	})
	-- faint distance lines every 5 studs in front of the caster (to judge range)
	local casterZ = cfg.CasterAt.Z
	for d = 5, 30, 5 do
		local z = casterZ - d
		if z < -sz / 2 + 1 then
			break
		end
		part({
			Name = "Range" .. d,
			Size = Vector3.new(if d % 10 == 0 then 22 else 12, 0.05, 0.15),
			CFrame = CFrame.new(O + Vector3.new(0, 0.03, z)),
			Material = Enum.Material.Neon,
			Color = Color3.fromRGB(90, 96, 130),
			Transparency = if d % 10 == 0 then 0.3 else 0.6,
			CanCollide = false,
			CanQuery = false,
		})
	end
	-- caster mark
	part({
		Name = "CasterMark",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.1, 5, 5),
		CFrame = CFrame.new(O + cfg.CasterAt + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(80, 110, 200),
		Transparency = 0.5,
		CanCollide = false,
		CanQuery = false,
	})
	-- dark back wall behind the dummies so bright effects stand out
	part({
		Name = "Backdrop",
		Size = Vector3.new(sx, 26, 2),
		CFrame = CFrame.new(O + Vector3.new(0, 13, -sz / 2 + 1)),
		Material = Enum.Material.Slate,
		Color = Color3.fromRGB(30, 31, 40),
	})
	-- low side rails (open sides for the side camera)
	for _, side in ipairs({ -1, 1 }) do
		part({
			Name = "Rail",
			Size = Vector3.new(1, 1.2, sz),
			CFrame = CFrame.new(O + Vector3.new(side * (sx / 2 - 0.5), 0.6, 0)),
			Material = Enum.Material.Slate,
			Color = Color3.fromRGB(70, 66, 86),
		})
	end
	-- sign
	local sign = part({
		Name = "Sign",
		Size = Vector3.new(20, 4, 0.5),
		CFrame = CFrame.new(O + Vector3.new(0, 22, -sz / 2 + 2.3)) * CFrame.Angles(0, math.pi, 0),
		Material = Enum.Material.SmoothPlastic,
		Color = Color3.fromRGB(30, 31, 40),
		CanCollide = false,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front -- the sign is turned to face the caster
	gui.LightInfluence = 0
	gui.PixelsPerStud = 40
	gui.Parent = sign
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Text = "SPELL SHOWCASE"
	text.Font = Enum.Font.GothamBlack
	text.TextScaled = true
	text.TextColor3 = Color3.fromRGB(180, 200, 255)
	text.Parent = gui
end

local function casterHome(): CFrame
	local p = O + cfg.CasterAt + Vector3.new(0, 3.2, 0)
	return CFrame.lookAt(p, p - Vector3.zAxis)
end

local function targetHome(i: number): CFrame
	local p = O + cfg.Targets[i] + Vector3.new(0, 3.2, 0)
	local c = O + cfg.CasterAt
	return CFrame.lookAt(p, Vector3.new(c.X, p.Y, c.Z))
end

local function putBack(char: Model?, home: CFrame)
	if not char or not char.Parent or char:GetAttribute("Ragdolled") then
		return
	end
	local root = Targets.root(char)
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end
	char:PivotTo(home)
end

local function makeTarget(i: number)
	local dummy, hum = SpellLab.makeDummy("Target", targetHome(i), Color3.fromRGB(230, 120, 80), folder)
	targets[i] = dummy
	-- the showcase dummies never stay dead: healed and put back a moment after every hit
	local lastHealth = hum.Health
	hum.HealthChanged:Connect(function(h)
		if h < lastHealth then
			local at = os.clock()
			dummy:SetAttribute("HitAt", at)
			task.delay(cfg.HealAfter, function()
				if dummy:GetAttribute("HitAt") == at and hum.Health > 0 then
					hum.Health = hum.MaxHealth
					putBack(dummy, targetHome(i))
				end
			end)
		end
		lastHealth = h
	end)
	hum.Died:Connect(function()
		task.delay(1.5, function()
			dummy:Destroy()
			makeTarget(i)
		end)
	end)
end

local function makeCaster()
	local dummy, hum = SpellLab.makeDummy("Showcase Wizard", casterHome(), Color3.fromRGB(45, 80, 170), folder)
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	caster = dummy
	hum.Died:Connect(function()
		task.delay(1.5, function()
			dummy:Destroy()
			makeCaster()
		end)
	end)
end

local function reset()
	for i, t in pairs(targets) do
		local hum = t:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			hum.Health = hum.MaxHealth
		end
		putBack(t, targetHome(i))
	end
	putBack(caster, casterHome())
end

local function castOnce(spellId: string): number
	local spell = Config.Spells.List[spellId]
	if not spell or not caster or not Targets.isAlive(caster) then
		return 2
	end
	putBack(caster, casterHome())
	SpellService.resetCooldowns(caster)
	seq += 1
	local aim = (O + cfg.Targets[1] + Vector3.new(0, 3, 0))
	SpellService.cast(nil, caster, spellId, aim, seq)
	-- how long the spell takes to play out (so the loop waits for it)
	local length = (spell.WindUp or 0.1) + (spell.StreamTime or 0) + (spell.Duration or 0)
	if spell.Form == "Bolt" then
		length += 0.4 + 25 / spell.Speed -- the targets stand about 20 studs away
		if spell.Explode or spell.Pull then
			length += 0.8
		end
	elseif spell.Form == "Slam" then
		length += 1.2
	elseif spell.Form == "Pillar" then
		length += spell.Warning + 1.5
	elseif spell.Form == "Beam" then
		length += spell.BeamTime + 0.5
	elseif spell.Form == "Dash" then
		length += spell.DashTime + 1
	elseif spell.Form == "Zap" then
		length += 0.6
	end
	return length
end

local function startLoop(spellId: string?)
	loopToken += 1
	loopSpell = spellId
	if not spellId then
		return
	end
	local token = loopToken
	task.spawn(function()
		while loopToken == token do
			local length = castOnce(spellId)
			task.wait(length + cfg.LoopGap)
		end
	end)
end

local function inTestPlace(): boolean
	return table.find(Config.Lab.PlaceIds, game.PlaceId) ~= nil
end

local function teleport(player: Player, where: string)
	local char = player.Character
	if not char or not Targets.isAlive(char) then
		return
	end
	local to
	if where == "Hub" then
		to = Config.Lab.HubSpawnAt
	elseif where == "Lab" then
		to = Config.Lab.LabSpawnAt
	elseif where == "Showcase" then
		to = O + cfg.CasterAt + Vector3.new(21, 3.5, 4) -- to the right of the caster: on the stage, outside the Force Slam radius (18)
	elseif where == "Arena" then
		-- the arrival shrine (Tools/Arena builds Workspace.Arena.Arrival.ArrivalPoint)
		local arena = workspace:FindFirstChild("Arena")
		local point = arena and arena:FindFirstChild("ArrivalPoint", true)
		if point and point:IsA("BasePart") then
			-- face north, toward the fight floor
			char:PivotTo(CFrame.lookAt(point.Position + Vector3.new(0, 2, 0), point.Position + Vector3.new(0, 2, -10)))
			return
		end
		to = Config.Arena.Origin + Config.Arena.ArrivalOffset
	end
	if to then
		char:PivotTo(CFrame.new(to))
	end
end

function SpellShowcase.start()
	if not inTestPlace() then
		return
	end
	folder = Instance.new("Folder")
	folder.Name = "SpellShowcase"
	folder.Parent = workspace
	buildStage()
	makeCaster()
	for i in ipairs(cfg.Targets) do
		makeTarget(i)
	end
	Remotes.Showcase.OnServerEvent:Connect(function(player, action, arg)
		if action == "Go" and typeof(arg) == "string" then
			teleport(player, arg)
		elseif action == "Cast" and typeof(arg) == "string" and Config.Spells.List[arg] then
			startLoop(nil)
			castOnce(arg)
		elseif
			action == "Against"
			and typeof(arg) == "table"
			and Config.Spells.List[arg[1]]
			and Config.Spells.List[arg[2]]
		then
			startLoop(nil)
			castOnce(arg[1])
			task.delay((Config.Spells.List[arg[1]].WindUp or 0) + 0.6, function()
				local from = targets[1]
				if caster and from and Targets.isAlive(from) then
					SpellService.resetCooldowns(from)
					seq += 1
					SpellService.cast(nil, from, arg[2], caster:GetPivot().Position + Vector3.new(0, 1, 0), seq)
				end
			end)
		elseif action == "Loop" then
			startLoop(if typeof(arg) == "string" and Config.Spells.List[arg] then arg else nil)
		elseif action == "Interrupt" and typeof(arg) == "string" and Config.Spells.List[arg] then
			startLoop(nil)
			castOnce(arg)
			local windUp = Config.Spells.List[arg].WindUp or 0
			task.delay(windUp * 0.5, function()
				local from = targets[1]
				if caster and from then
					local root = caster:FindFirstChild("HumanoidRootPart") :: BasePart
					-- a light hit (Ice Shards: no knock-down) from the first dummy
					HitService.hit(
						from,
						caster,
						"IceShards",
						{ from = from:GetPivot().Position, point = root.Position }
					)
				end
			end)
		elseif action == "Reset" then
			startLoop(nil)
			reset()
		end
		folder:SetAttribute("Looping", loopSpell or "")
	end)
end

return SpellShowcase
