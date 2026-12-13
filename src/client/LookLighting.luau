-- Applies a lighting profile from Config/Look.luau (Profiles.Showcase / Hub / Arena) on this player's own
-- screen, and puts the old lighting back exactly when asked. Not wired into init.client.luau yet (owner decides).
--
-- LookLighting.apply(name)   use profile `name` (restores any profile applied before it first)
-- LookLighting.restore()     put back exactly what was there before apply
-- LookLighting.current()     the name of the profile in use, or nil
-- LookLighting.startShowcase()  use "Showcase" while your character is on the Showcase stage
--                               (Config.Lab.Showcase + Look.ShowcaseZone), restore when you leave.
--
-- Note: HubLighting.luau changes the same Lighting properties in the hub. Don't apply "Hub" here while
-- HubLighting is running; instead copy the Hub profile's values into Config.Hub.Lighting if the owner likes them.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Look = require(Shared.Config:WaitForChild("Look"))

local LookLighting = {}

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
	Atmosphere = { key = "Atmosphere", props = { "Density", "Offset", "Color", "Decay", "Glare", "Haze" } },
	BloomEffect = { key = "Bloom", props = { "Intensity", "Size", "Threshold" } },
	ColorCorrectionEffect = {
		key = "ColorCorrection",
		props = { "Brightness", "Contrast", "Saturation", "TintColor" },
	},
}

local active: string? = nil
local saved: { props: { [string]: any }, effects: { [Instance]: { [string]: any } } }? = nil
local made: { Instance } = {}

function LookLighting.restore()
	if not saved then
		return
	end
	for p, v in pairs(saved.props) do
		(Lighting :: any)[p] = v
	end
	for e, old in pairs(saved.effects) do
		if e.Parent then
			for p, v in pairs(old) do
				(e :: any)[p] = v
			end
		end
	end
	for _, e in ipairs(made) do
		e:Destroy()
	end
	table.clear(made)
	saved = nil
	active = nil
end

function LookLighting.apply(name: string)
	local profile = Look.Profiles[name]
	if not profile then
		warn("[LookLighting] no profile " .. tostring(name))
		return
	end
	LookLighting.restore()
	local s = { props = {}, effects = {} }
	local values = profile.Lighting or {}
	for _, p in ipairs(LIGHTING_PROPS) do
		if values[p] ~= nil then
			s.props[p] = (Lighting :: any)[p];
			(Lighting :: any)[p] = values[p]
		end
	end
	for className, info in pairs(EFFECTS) do
		local want = profile[info.key]
		if want then
			-- the top-level effect directly under Lighting (the camera's own effects are left alone)
			local e = Lighting:FindFirstChildOfClass(className)
			if e then
				local old = {}
				for _, p in ipairs(info.props) do
					old[p] = (e :: any)[p]
				end
				s.effects[e] = old
			else
				e = Instance.new(className)
				e.Name = "Look" .. className
				e.Parent = Lighting
				table.insert(made, e)
			end
			for _, p in ipairs(info.props) do
				if want[p] ~= nil then
					((e :: Instance) :: any)[p] = want[p]
				end
			end
		end
	end
	saved = s
	active = name
end

function LookLighting.current(): string?
	return active
end

local function onShowcase(pos: Vector3): boolean
	local sc = Config.Lab.Showcase
	local z = Look.ShowcaseZone
	local rel = pos - sc.Origin
	return math.abs(rel.X) < sc.Size.X / 2 + z.Margin
		and math.abs(rel.Z) < sc.Size.Y / 2 + z.Margin
		and rel.Y > -z.Height / 2
		and rel.Y < z.Height
end

function LookLighting.startShowcase()
	local player = Players.LocalPlayer
	task.spawn(function()
		local inside = false
		while true do
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local now = root ~= nil and onShowcase((root :: BasePart).Position)
			if now ~= inside then
				inside = now
				if now then
					LookLighting.apply("Showcase")
				elseif active == "Showcase" then
					LookLighting.restore()
				end
			end
			task.wait(0.4)
		end
	end)
end

return LookLighting
