-- Spell effect settings shared by every spell's look (src/client/Fx).
-- Style reference: the VFX pack the owner imported into Wizard Test (reference only, none of its assets
-- are used). Our own textures are made by Tools/VfxTextures/make_textures.py and uploaded to Roblox.

return {
	-- Our own textures (Assets/VfxTextures). White/grey with alpha, tinted per element.
	Textures = {
		CrackA = "rbxassetid://70851934509105", -- spider-web ground crack with a broken centre
		CrackB = "rbxassetid://129286532723600",
		CrackAGlow = "rbxassetid://72893361627102", -- the same cracks in white, for the hot glow before they cool
		CrackBGlow = "rbxassetid://100883203070473",
		Scorch = "rbxassetid://101244085352353", -- burnt ground blotch
		RingSharp = "rbxassetid://81531638516417", -- shockwave ring with a hard edge
		Crescent = "rbxassetid://104278011355112", -- slash / wave arc
		Shard = "rbxassetid://107677444551042", -- thin sharp shard
		Starburst = "rbxassetid://72777540260747", -- spiky impact flash
		Spark4 = "rbxassetid://79077180096108", -- 4-point glint
		Swoosh = "rbxassetid://103143884955812", -- curved air streak
		Specs = "rbxassetid://87302334250827", -- small hard dot
		SmokeFlip = "rbxassetid://87754869645548", -- 4x4 flipbook puff
		FireFlip = "rbxassetid://98409071516251", -- 4x4 flipbook flame tongue
		Rocks = "rbxassetid://77020698506635", -- 2x2 rock debris
		-- simulated in Blender (Tools/VfxTextures/blender_fire.py, blender_spray.py), 4x4 OneShot flipbooks
		FireSim = "rbxassetid://84969655003459", -- a burst of real fire: flare, rolling tongues, burn-out (own colours)
		SmokeSim = "rbxassetid://106521551517083", -- a rolling smoke puff (greyscale: dark soot or white mist)
		SprayBurst = "rbxassetid://83450039183175", -- water droplets fountaining up and falling back (greyscale)
		-- portfolio-reel overhaul set (Tools/VfxTextures/README.md): white/grey with alpha unless noted, hot cores white
		FireBurstHD = "rbxassetid://73916493929114", -- 8x8 OneShot: fire burst, flares then licks up in tongues (own colours)
		FireLoop = "rbxassetid://100774824377919", -- 8x8 Loop: torch/candle flame tongue for a held fireball (own colours)
		SmokeRoll = "rbxassetid://140661420801777", -- 8x8 OneShot: thick billowing smoke puff lit from above (greyscale)
		DustBurst = "rbxassetid://133238023534525", -- 8x8 OneShot: ground dust kick, flat bottom on the floor (greyscale)
		ExplosionHD = "rbxassetid://77138334612756", -- 8x8 OneShot: fireball that turns into dark smoke (own colours)
		FrostMist = "rbxassetid://131069455897331", -- 8x8 OneShot: cold white mist puff that breaks up into wisps
		ElectricSplash = "rbxassetid://112780462139035", -- 4x4 OneShot: branching electric burst, flash then breaks up
		StarFlash4 = "rbxassetid://75828853025188", -- single 512: crisp 4-point star flash, long thin rays, hot core
		SlashGradient = "rbxassetid://87302169850686", -- single 1024x256: tail (left) to hard bright head (right), streaks
		RuneCircle = "rbxassetid://89187659600498", -- single 1024: magic circle / area warning ring, thin lines
		GlowSoft = "rbxassetid://90285707760776", -- single 512: soft radial glow with a tight hot core
		EmberSpecks = "rbxassetid://91095669449514", -- 2x2 (Random): round ember, spark streak, ash flake, glint
		-- Water (Phase C, Tools/VfxTextures/make_water.py)
		WaterSplash = "rbxassetid://115039056719726", -- 8x8 OneShot: side-on splash, full size on frame one, jets break into falling drops (greyscale: foam white, thin water grey)
		WaterDrops = "rbxassetid://88389906140429", -- 2x2 (Random): round drop with rim + glint, falling tear, drop cluster, splat ring
		-- Waterfall curtain (owner fix 2026-12-10, Tools/VfxTextures/make_waterfall.py)
		WaterfallSheet = "rbxassetid://140587530182142", -- single 512x1024, tiles top-bottom: solid falling water, foam streaks, feathered ragged sides
		WaterfallStreaks = "rbxassetid://102070778387106", -- single 256x1024, tiles both ways: sparse white foam ropes on clear
	},

	-- Ground marks: after a slam or impact the floor looks cracked / burnt for a few seconds (owner,
	-- 2026-12-09: "3-5 seconds after the animation is done"). Visual only: nothing here can be walked on,
	-- touched or hit by spells.
	Ground = {
		MarkTime = 4, -- seconds a crack or scorch mark stays before fading
		FadeTime = 0.8, -- seconds it takes to fade
		RubbleTime = 4, -- seconds the pushed-up ground chunks stay before sinking back
		SinkTime = 0.7, -- seconds they take to sink back into the ground
	},

	-- Extra flipbooks for Kit.flip (Phase C helpers add theirs here instead of editing Kit.luau).
	-- name = { layout = "2x2"/"4x4"/"8x8", mode = "OneShot"/"Loop"/"Random"/"PingPong",
	--         light = LightEmission, lit = LightInfluence (optional), fallback = older texture name }
	-- The texture id itself goes in Textures above under the same name.
	Flipbooks = {
		WaterSplash = { layout = "8x8", mode = "OneShot", light = 0.15, lit = 0.6, fallback = "SprayBurst" }, -- Water helper
		WaterDrops = { layout = "2x2", mode = "Random", light = 0.2, lit = 0.5, fallback = "Specs" }, -- Water helper
	},
}
