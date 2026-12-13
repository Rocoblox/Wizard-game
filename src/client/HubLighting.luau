-- Dusk lighting while your character is inside the hub (Config.Hub.Bounds); the normal lighting
-- (e.g. the Spell Lab's bright day) comes back when you leave. Only changes your own screen.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)

local HubLighting = {}

local cfg = Config.Hub
local LIGHTING_PROPS = {
	"ClockTime",
	"Brightness",
	"Ambient",
	"OutdoorAmbient",
	"ColorShift_Top",
	"ColorShift_Bottom",
	"EnvironmentDiffuseScale",
	"EnvironmentSpecularScale",
	"ExposureCompensation",
}
local EFFECTS = {
	Atmosphere = { "Density", "Offset", "Color", "Decay", "Glare", "Haze" },
	BloomEffect = { "Intensity", "Size", "Threshold" },
	ColorCorrectionEffect = { "Brightness", "Contrast", "Saturation", "TintColor" },
}
local HUB_KEYS = { Atmosphere = "Atmosphere", BloomEffect = "Bloom", ColorCorrectionEffect = "ColorCorrection" }

local saved: { [any]: any }? = nil
local made: { Instance } = {}

local function inHub(pos: Vector3): boolean
	local rel = pos - cfg.Origin
	local mn, mx = cfg.Bounds.Min, cfg.Bounds.Max
	return rel.X > mn.X and rel.X < mx.X and rel.Y > mn.Y and rel.Y < mx.Y and rel.Z > mn.Z and rel.Z < mx.Z
end

local function enter()
	saved = { props = {}, effects = {} }
	local look = cfg.Lighting
	for _, p in LIGHTING_PROPS do
		saved.props[p] = (Lighting :: any)[p]
		if look[p] ~= nil then
			(Lighting :: any)[p] = look[p]
		end
	end
	for className, props in EFFECTS do
		local e = Lighting:FindFirstChildOfClass(className)
		if e then
			local old = {}
			for _, p in props do
				old[p] = (e :: any)[p]
			end
			saved.effects[e] = old
		else
			e = Instance.new(className)
			e.Name = "Hub" .. className
			e.Parent = Lighting
			table.insert(made, e)
		end
		local values = look[HUB_KEYS[className]]
		for _, p in props do
			if values and values[p] ~= nil then
				(e :: any)[p] = values[p]
			end
		end
	end
end

local function leave()
	if not saved then
		return
	end
	for p, v in saved.props do
		(Lighting :: any)[p] = v
	end
	for e, old in saved.effects do
		if e.Parent then
			for p, v in old do
				(e :: any)[p] = v
			end
		end
	end
	for _, e in made do
		e:Destroy()
	end
	table.clear(made)
	saved = nil
end

function HubLighting.start()
	local player = Players.LocalPlayer
	task.spawn(function()
		local inside = false
		while true do
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local now = root ~= nil and inHub((root :: BasePart).Position)
			if now ~= inside then
				inside = now
				if now then
					enter()
				else
					leave()
				end
			end
			task.wait(0.4)
		end
	end)
end

return HubLighting
