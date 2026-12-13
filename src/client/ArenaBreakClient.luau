-- Draws arena breaking (server: server/ArenaBreak.luau). When a piece breaks, it falls apart into a few chunks of
-- its own colour and material that fly away from the hit, tumble and fade, with a dust puff and a break sound.
-- When it grows back it fades in. Only looks: the server already made the piece invisible / solid again.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Common = require(script.Parent.Fx.Common)

local CFG = Config.Arena.Break
local ArenaBreakClient = {}

local live = 0
local folder

local function chunk(src: BasePart, from: Vector3)
	if live >= CFG.MaxDebris then
		return
	end
	local h = src.Size
	local s = math.clamp(math.min(h.X, h.Y, h.Z) * (0.35 + math.random() * 0.3), 0.35, 2.2)
	local local_ = Vector3.new((math.random() - 0.5) * h.X, (math.random() - 0.5) * h.Y, (math.random() - 0.5) * h.Z) * 0.8
	local pos = src.CFrame:PointToWorldSpace(local_)
	local p = Instance.new("Part")
	p.Name = "Chunk"
	p.Size = Vector3.new(s, s * (0.6 + math.random() * 0.5), s * (0.7 + math.random() * 0.5))
	p.CFrame = CFrame.new(pos) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
	p.Color = src.Color
	p.Material = src.Material
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	local away = pos - from
	away = if away.Magnitude > 0.1 then away.Unit else Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit
	p.AssemblyLinearVelocity = away * (12 + math.random() * 18) + Vector3.new(0, 14 + math.random() * 16, 0)
	p.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 20
	p.Parent = folder
	live += 1
	task.delay(CFG.DebrisLife, function()
		TweenService:Create(p, TweenInfo.new(0.5), { Transparency = 1, Size = p.Size * 0.4 }):Play()
		task.wait(0.55)
		p:Destroy()
		live -= 1
	end)
end

local function onBreak(parts, from: Vector3)
	if type(parts) ~= "table" then
		return
	end
	local visible = {}
	local volume = 0
	for _, p in parts do
		if typeof(p) == "Instance" and p:IsA("BasePart") and p.Size.Magnitude > 0.6 then
			table.insert(visible, p)
			volume += p.Size.X * p.Size.Y * p.Size.Z
		end
	end
	if #visible == 0 then
		return
	end
	-- more chunks for bigger props, split over their parts
	local total = math.clamp(math.floor(CFG.DebrisPerPiece + volume ^ 0.33 * 0.8), CFG.DebrisPerPiece, 10)
	table.sort(visible, function(a, b)
		return a.Size.Magnitude > b.Size.Magnitude
	end)
	for k = 1, total do
		chunk(visible[(k - 1) % #visible + 1], from)
	end
	local big = visible[1]
	local _, att = Common.anchor(CFrame.new(big.Position), 2)
	Common.smoke(att, math.clamp(#visible, 3, 8), big.Color:Lerp(Color3.new(0.8, 0.78, 0.72), 0.5))
	Common.sound("PropBreak", big.Position)
end

local function onRegrow(parts)
	if type(parts) ~= "table" then
		return
	end
	for _, p in parts do
		if typeof(p) == "Instance" and p:IsA("BasePart") then
			p.LocalTransparencyModifier = 1
			TweenService:Create(p, TweenInfo.new(CFG.RegrowTime), { LocalTransparencyModifier = 0 }):Play()
		end
	end
end

function ArenaBreakClient.start()
	folder = Instance.new("Folder")
	folder.Name = "ArenaDebris"
	folder.Parent = workspace
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ArenaBreak")
	remote.OnClientEvent:Connect(function(what, parts, from)
		if what == "break" then
			onBreak(parts, if typeof(from) == "Vector3" then from else Vector3.zero)
		elseif what == "regrow" then
			onRegrow(parts)
		end
	end)
end

return ArenaBreakClient
