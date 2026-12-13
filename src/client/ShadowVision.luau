-- Your own screen goes dark in two cases (the same darkness, a little deeper for Blind):
--   inside a Shadow Cloud (Forms/Cloud.luau): the server stamps "InShadowCloud" on your character (a server time)
--     while you stand in it;
--   Blinded (Shadow's combo effect, server StatusService): the server stamps "BlindUntil" (a server time) when a
--     Shadow spell hits you; Config.Spells.Effects.Blind.Darkness says how dark.
-- The dark fades in fast and out smoothly.
-- Also Dazzle (Flash): the middle of your screen whites out for a moment (ShadowVision.startDazzle, below).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local ShadowVision = {}

local CLOUD_DARK = 0.55 -- how far the brightness drops inside a cloud (amount 1)

function ShadowVision.start()
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "ShadowVision"
	cc.Enabled = false
	cc.Parent = game:GetService("Lighting")
	local blindDark = (Config.Spells.Effects.Blind and Config.Spells.Effects.Blind.Darkness) or CLOUD_DARK
	local blindAmount = blindDark / CLOUD_DARK
	local amount = 0
	RunService.RenderStepped:Connect(function(dt)
		local char = Players.LocalPlayer.Character
		local now = workspace:GetServerTimeNow()
		local stamp = char and char:GetAttribute("InShadowCloud")
		local inside = typeof(stamp) == "number" and stamp > now
		local blind = char and char:GetAttribute("BlindUntil")
		local blinded = typeof(blind) == "number" and blind > now
		local target = math.max(if inside then 1 else 0, if blinded then blindAmount else 0)
		local rising = target > amount
		amount += (target - amount) * math.min(1, dt * (if rising then (if blinded then 14 else 6) else 3))
		cc.Enabled = amount > 0.01
		cc.Brightness = -CLOUD_DARK * amount
		cc.Contrast = -0.3 * amount
		cc.Saturation = math.max(-1, -0.7 * amount)
		cc.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(150, 130, 200), math.min(amount, 1))
	end)
	task.spawn(ShadowVision.startDazzle) -- (waits for PlayerGui)
end

-- ===== Dazzle (Flash, owner 2026-12-10) =====
-- "Whiten out the middle with white like it would in real life", not the whole screen: when a Flash hits you the
-- server stamps "DazzleUntil" (a server time) on your character. Your screen gets:
--   a soft white bloom over the middle (two stacked radial glows: a dense core and a wide soft halo), clear toward
--   the edges, so you still see what's round you;
--   the whole picture over-exposed for a moment (brighter, washed-out colours) and a strong bloom on bright things;
--   as the white fades, a faint cool afterimage spot lingers in the middle (what your eye does after a flash).
-- Peak at once, held ~0.12 s, then fading out over the rest of Effects.Dazzle.Time. A new Dazzle restarts it.
local GLOW = "rbxassetid://90285707760776" -- GlowSoft (Config.Vfx.Textures): soft radial glow with a hot core

local function radial(parent: Instance, name: string, size: number, color: Color3, z: number): GuiObject
	local tex = (Config.Vfx and Config.Vfx.Textures and Config.Vfx.Textures.GlowSoft) or GLOW
	local img = Instance.new("ImageLabel")
	img.Name = name
	img.BackgroundTransparency = 1
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromScale(0.5, 0.5)
	img.SizeConstraint = Enum.SizeConstraint.RelativeYY -- round on any screen shape
	img.Size = UDim2.fromScale(size, size)
	img.Image = tex
	img.ImageColor3 = color
	img.ImageTransparency = 1
	img.ZIndex = z
	img.Parent = parent
	return img
end

function ShadowVision.startDazzle()
	local e = Config.Spells.Effects.Dazzle or { Time = 1.5, Strength = 0.95 }
	local strength = e.Strength or 0.95
	local lighting = game:GetService("Lighting")
	local gui = Instance.new("ScreenGui")
	gui.Name = "DazzleVision"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Enabled = false
	-- the wide soft halo (reaches about two thirds of the way to the screen's sides, never the corners)
	local halo = radial(gui, "Halo", 2.1, Color3.fromRGB(255, 252, 240), 1)
	-- the dense white core over the crosshair
	local core = radial(gui, "Core", 1.15, Color3.new(1, 1, 1), 2)
	local core2 = radial(gui, "Core2", 0.75, Color3.new(1, 1, 1), 3) -- (stacked: a really white centre)
	-- the afterimage: a faint cool grey-blue spot once the white thins
	local after = radial(gui, "After", 0.55, Color3.fromRGB(150, 175, 200), 4)
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui.Parent = pg

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "DazzleExposure"
	cc.Enabled = false
	cc.Parent = lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "DazzleBloom"
	bloom.Enabled = false
	bloom.Threshold = 0.8
	bloom.Size = 40
	bloom.Intensity = 0
	bloom.Parent = lighting

	local startT, endT = 0, 0 -- os.clock() times of the dazzle running now
	local lastStamp = 0
	RunService.RenderStepped:Connect(function()
		local char = Players.LocalPlayer.Character
		local stamp = char and char:GetAttribute("DazzleUntil")
		local now = os.clock()
		if typeof(stamp) == "number" and stamp ~= lastStamp then
			lastStamp = stamp
			local left = stamp - workspace:GetServerTimeNow()
			if left > 0.05 then -- a new Dazzle (or a refresh): back to full white
				startT, endT = now, now + left
			end
		end
		if not char or now >= endT then
			if gui.Enabled then
				gui.Enabled = false
				cc.Enabled = false
				bloom.Enabled = false
			end
			return
		end
		local dur = math.max(endT - startT, 0.2)
		local t = now - startT
		local hold = 0.12
		local p = math.clamp((t - hold) / math.max(dur - hold, 0.05), 0, 1)
		local k = if t < hold then 1 else (1 - p) ^ 1.6 -- white strength 1 -> 0
		local exposure = if t < hold then 1 else (1 - p) ^ 2.4 -- the over-exposure goes first
		-- (the core lags behind the halo: the very middle stays white longest, the edges clear first)
		local kHalo = k * k
		gui.Enabled = true
		core.ImageTransparency = 1 - strength * k
		core2.ImageTransparency = 1 - strength * math.min(1, k * 1.15)
		halo.ImageTransparency = 1 - 0.75 * strength * kHalo
		halo.Size = UDim2.fromScale(2.1 + 0.4 * (1 - kHalo), 2.1 + 0.4 * (1 - kHalo)) -- the halo spreads as it thins
		-- the afterimage shows only while the white is mid-fade
		local a = math.clamp(math.sin(math.clamp((p - 0.25) / 0.75, 0, 1) * math.pi), 0, 1)
		after.ImageTransparency = 1 - 0.35 * a
		cc.Enabled = true
		cc.Brightness = 0.35 * exposure
		cc.Contrast = -0.25 * exposure
		cc.Saturation = -0.6 * k
		cc.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(255, 250, 235), exposure)
		bloom.Enabled = true
		bloom.Intensity = 2.2 * exposure
		bloom.Threshold = 0.95 - 0.35 * exposure
	end)
end

return ShadowVision
