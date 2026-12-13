-- The hub (spawn alley, W-016 / W-017 / W-018): a Japanese village back alley at dusk with three shops.
-- The world itself is built in Blender (Tools/SpawnAlley) and saved in the place as Workspace.SpawnAlley.
-- This file holds the numbers the game code uses.

return {
	-- Workspace.SpawnAlley is placed here (Blender origin = middle of the south edge of the spawn square).
	Origin = Vector3.new(0, 0, 300),

	-- W-018 says players respawn in the hub. While the Spell Lab is still the main test area and there is no
	-- portal yet, this decides which spawn is used. true = the hub spawn pad, false = the Spell Lab.
	SpawnInHub = true, -- PLACEHOLDER (owner to confirm while there is no portal)

	-- The three vendors. All open the same shop window (its content comes later).
	Shops = {
		Spell = { Title = "Spell Shop", Action = "Browse spells" },
		Wand = { Title = "Wand Shop", Action = "Browse wands" },
		Forge = { Title = "Spell Forge", Action = "Merge spells" },
	},
	-- Vendor characters stand behind each counter (ReplicatedStorage.Assets.HubVendors, placed by
	-- Tools/SpawnAlley). They loop Roblox's standard R15 idle animation.
	VendorIdleAnimation = "rbxassetid://507766666",
	PromptDistance = 9, -- studs, how close you must be to a vendor's counter
	CloseDistance = 16, -- the shop window closes when you walk further than this from the vendor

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
