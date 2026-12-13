-- Zone lighting on your own screen: the hub's dusk look while your character is inside the hub
-- (Config.Hub.Bounds), and the arena's bright daytime while inside the arena (Config.Arena.Bounds).
-- The normal lighting (e.g. the Spell Lab's bright day) comes back when you leave a zone.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)

local HubLighting = {}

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
local LOOK_KEYS = { Atmosphere = "Atmosphere", BloomEffect = "Bloom", ColorCorrectionEffect = "ColorCorrection" }

-- one zone = a box (Origin + Bounds) and a look table (Lighting props + Atmosphere / Bloom / ColorCorrection)
type Zone = { name: string, origin: Vector3, bounds: { Min: Vector3, Max: Vector3 }, look: { [string]: any } }

local ZONES: { Zone } = {
	{ name = "Hub", origin = Config.Hub.Origin, bounds = Config.Hub.Bounds, look = Config.Hub.Lighting },
	{ name = "Arena", origin = Config.Arena.Origin, bounds = Config.Arena.Bounds, look = Config.Arena.Lighting },
}

local saved: { [any]: any }? = nil
local made: { Instance } = {}

local function inside(zone: Zone, pos: Vector3): boolean
	local rel = pos - zone.origin
	local mn, mx = zone.bounds.Min, zone.bounds.Max
	return rel.X > mn.X and rel.X < mx.X and rel.Y > mn.Y and rel.Y < mx.Y and rel.Z > mn.Z and rel.Z < mx.Z
end

local function enter(zone: Zone)
	saved = { props = {}, effects = {} }
	local look = zone.look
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
			e.Name = zone.name .. className
			e.Parent = Lighting
			table.insert(made, e)
		end
		local values = look[LOOK_KEYS[className]]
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
		local current: Zone? = nil
		while true do
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local now: Zone? = nil
			if root then
				for _, zone in ZONES do
					if inside(zone, (root :: BasePart).Position) then
						now = zone
						break
					end
				end
			end
			if now ~= current then
				if current then
					leave()
				end
				current = now
				if now then
					enter(now)
				end
			end
			task.wait(0.4)
		end
	end)
end

return HubLighting
