-- Knocked-down shield (W-028): while a body is knocked down (ragdolled) a see-through bubble
-- covers it. The server ignores every hit on it then, so nobody can be knocked down over and
-- over. The bubble pops the moment the body stands up again.
-- Drawn for every player and training dummy, from the "Ragdolled" attribute the server sets.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local DownShield = {}

local SIZE = 7.5 -- studs across
-- The bubble shows up this long after the knock-down, so the hit's explosion is seen first: its ForceField
-- surface hides any particles behind it (a Fireball's blast vanished inside it). Drawing only: the server
-- protects the body from the first moment. PLACEHOLDER
local SHOW_DELAY = 0.5
local bubbles: { [Model]: { part: BasePart, inner: BasePart, conn: RBXScriptConnection } } = {}

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)

local function el()
	return Config.Spells.Elements.Arcane
end

local function center(char: Model): Vector3?
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("HumanoidRootPart")
	return torso and (torso :: BasePart).Position
end

local function remove(char: Model)
	local b = bubbles[char]
	if not b then
		return
	end
	bubbles[char] = nil
	local pos = b.part.Position
	Common.tween(b.part, 0.15, { Size = Vector3.one * SIZE * 1.15, Transparency = 1 })
	Common.tween(b.inner, 0.15, { Transparency = 1 })
	task.delay(0.16, function()
		b.conn:Disconnect()
		b.part:Destroy()
	end)
	local _, att = Common.anchor(CFrame.new(pos), 1)
	Common.sparks(att, 14, {
		Color = Common.seq(el().Core, el().Secondary),
		Speed = NumberRange.new(14, 26),
		Lifetime = NumberRange.new(0.15, 0.3),
		SpreadAngle = Vector2.new(180, 180),
	})
end

local function add(char: Model)
	if bubbles[char] then
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local pos = center(char)
	if not hum or hum.Health <= 0 or not pos then
		return
	end
	local e = el()
	local part = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 2,
		CFrame = CFrame.new(pos),
		Color = e.Secondary,
		Material = Enum.Material.ForceField,
	})
	local inner = Common.part({ -- faint tint inside so it reads on phones
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * (SIZE - 0.3),
		CFrame = CFrame.new(pos),
		Color = e.Primary,
		Transparency = 1,
		Parent = part,
	})
	Common.tween(part, 0.18, { Size = Vector3.one * SIZE }, Enum.EasingStyle.Back)
	Common.tween(inner, 0.18, { Transparency = 0.9 })
	local conn = RunService.RenderStepped:Connect(function()
		local p = center(char)
		if not p or char.Parent == nil or hum.Health <= 0 then
			remove(char)
			return
		end
		part.CFrame = CFrame.new(p)
		inner.CFrame = part.CFrame
	end)
	bubbles[char] = { part = part, inner = inner, conn = conn }
end

local function watch(char: Model)
	local function update()
		local hum = char:FindFirstChildOfClass("Humanoid")
		if char:GetAttribute("Ragdolled") and hum and hum.Health > 0 then
			task.delay(SHOW_DELAY, function()
				local h = char:FindFirstChildOfClass("Humanoid")
				if char.Parent and char:GetAttribute("Ragdolled") and h and h.Health > 0 then
					add(char)
				end
			end)
		else
			remove(char)
		end
	end
	char:GetAttributeChangedSignal("Ragdolled"):Connect(update)
	local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
	if hum then
		hum.Died:Connect(function()
			remove(char)
		end)
	end
	update()
end

-- A spell bounced off the bubble.
function DownShield.hit(data)
	local b = bubbles[data.victim]
	local e = el()
	local point = data.point
	if b then
		point = b.part.Position + (data.from - b.part.Position).Unit * (SIZE / 2)
		b.inner.Transparency = 0.6
		Common.tween(b.inner, 0.3, { Transparency = 0.9 })
	end
	local normal = (data.from - point).Unit
	local _, att = Common.anchor(CFrame.lookAt(point, point + normal), 1)
	Common.ring(att, Common.seq(e.Core, e.Secondary), 1, 6, 0.25, 0.1)
	Common.sparks(att, 12, {
		Color = Common.seq(e.Core, e.Secondary),
		Speed = NumberRange.new(15, 30),
		Lifetime = NumberRange.new(0.12, 0.25),
		SpreadAngle = Vector2.new(70, 70),
		EmissionDirection = Enum.NormalId.Front,
	})
	Common.sound("BlockHit", point)
end

function DownShield.start()
	local function onPlayer(plr: Player)
		plr.CharacterAdded:Connect(function(char)
			task.spawn(watch, char)
		end)
		if plr.Character then
			task.spawn(watch, plr.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, plr in ipairs(Players:GetPlayers()) do
		onPlayer(plr)
	end
	CollectionService:GetInstanceAddedSignal(Targets.DUMMY_TAG):Connect(function(m)
		if m:IsA("Model") then
			task.spawn(watch, m)
		end
	end)
	for _, m in ipairs(CollectionService:GetTagged(Targets.DUMMY_TAG)) do
		if m:IsA("Model") then
			task.spawn(watch, m)
		end
	end
end

return DownShield
