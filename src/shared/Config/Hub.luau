-- The hub (spawn alley, W-016 / W-017 / W-018): a Japanese village back alley at dusk with three shops.
-- The world itself is built in Blender (Tools/SpawnAlley) and saved in the place as Workspace.SpawnAlley.
-- This file holds the numbers the game code uses.

return {
	-- Workspace.SpawnAlley is placed here (Blender origin = middle of the south edge of the spawn square).
	Origin = Vector3.new(0, 0, 300),

	-- W-018 says players respawn in the hub. While the Spell Lab is still the main test area and there is no
	-- portal yet, this decides which spawn is used. true = the hub spawn pad, false = the Spell Lab.
	SpawnInHub = true, -- PLACEHOLDER (owner to confirm while there is no portal)

	-- The vendors (the Wand Shop is a plain house now, W-058). All open the same shop window (its content comes later).
	Shops = {
		Spell = { Title = "Spell Shop", Action = "Browse spells" },
		Forge = { Title = "Spell Forge", Action = "Merge spells" },
	},
	-- Vendor characters stand behind each counter (ReplicatedStorage.Assets.HubVendors, placed by
	-- Tools/SpawnAlley). They loop Roblox's standard R15 idle animation.
	VendorIdleAnimation = "rbxassetid://507766666",
	PromptDistance = 9, -- studs, how close you must be to a vendor's counter
	CloseDistance = 16, -- the shop window closes when you walk further than this from the vendor

	-- The battleground portal on the torii plaza (Tools/Portal). Stepping into it sends you to the arena's
	-- arrival shrine (Config.Arena). The spinning layers' speeds come from Blender (attribute spin_deg_per_s).
	Portal = {
		Cooldown = 2, -- seconds before the same player can be sent again
		FadeTime = 0.35, -- seconds of violet flash on your screen as you go through
		ActiveDistance = 160, -- studs: further away the portal stops spinning and sparking on your screen
		CorePulse = { Amount = 0.08, Period = 2.4 }, -- the bright centre breathes: +-8 % size every 2.4 s
		LightPulse = { Min = 2.2, Max = 3.6, Period = 2.4 }, -- violet PointLight brightness
		SparkEvery = { Min = 0.5, Max = 1.8 }, -- seconds between lightning crackles on the rim
		-- sounds (existing Roblox library sounds, PLACEHOLDER until the owner has listened). Range = silent beyond.
		Sounds = {
			Hum = { Id = "rbxassetid://9114330786", Volume = 0.45, MinRange = 8, Range = 70 }, -- PSE "Energy Field Constant Rotating Swooshes"
			Drone = { Id = "rbxassetid://1843958655", Volume = 0.35, MinRange = 6, Range = 45, Pitch = 0.8 }, -- APM "Low Drone 32"
			Crackle = { Id = "rbxassetid://9119583983", Volume = 0.25, MinRange = 4, Range = 30 }, -- PSE static burst
			Enter = { Id = "rbxassetid://9116414181", Volume = 0.6, Pitch = 0.7 }, -- PSE magic swoosh (also BoltCast)
		},
	},

	-- Box around the hub (relative to Origin, Roblox axes); inside it the client uses the dusk lighting.
	Bounds = { Min = Vector3.new(-70, -20, -60), Max = Vector3.new(70, 120, 190) },

	-- Dusk look inside the hub (applied on each player's own screen only).
	Lighting = {
		ClockTime = 18.35,
		Brightness = 1.6,
		Ambient = Color3.fromRGB(46, 44, 60),
		OutdoorAmbient = Color3.fromRGB(92, 88, 112),
		ColorShift_Top = Color3.fromRGB(255, 196, 140),
		ColorShift_Bottom = Color3.fromRGB(40, 44, 70),
		EnvironmentDiffuseScale = 0.6,
		EnvironmentSpecularScale = 0.6,
		ExposureCompensation = 0.1,
		Atmosphere = {
			Density = 0.32,
			Offset = 0.2,
			Color = Color3.fromRGB(196, 160, 136),
			Decay = Color3.fromRGB(72, 78, 118),
			Glare = 0.4,
			Haze = 1.6,
		},
		Bloom = { Intensity = 0.7, Size = 28, Threshold = 1.1 },
		ColorCorrection = {
			Brightness = 0,
			Contrast = 0.08,
			Saturation = 0.05,
			TintColor = Color3.fromRGB(255, 246, 236),
		},
	},
}
