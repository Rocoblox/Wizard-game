-- Elements, crafting and Coins (vault W-050 – W-053). Every amount is a PLACEHOLDER until playtests.
--   Coins are earned by hitting and knocking out players (W-052) and saved between sessions (W-053).
--   Elements are bought with Coins (Pieces.Order is the buying order); a craft = 2 Elements and costs Coins.
--   No levels: price is the only gate (W-052).

return {
	-- Test mode: everything is free and the shop shows a "Give me every Element" button, so new spells can be
	-- tried straight away. Off for real play.
	TestMode = false,

	Currency = "Coins", -- W-053
	StartCoins = 0, -- PLACEHOLDER

	-- Coins for fighting (W-052). A hit = one ability or punch landing on another player (dummies give nothing).
	-- Ticks of the same spell on the same player within HitCooldown count once, so beams and clouds aren't
	-- worth more than a bolt.
	CoinsPerHit = 1, -- PLACEHOLDER
	CoinsPerKill = 25, -- PLACEHOLDER (goes to whoever hit the victim last)
	HitCooldown = 0.5, -- PLACEHOLDER seconds

	-- Element prices in Coins (W-052): cheap early ones up to a very expensive last one (~10 000 hits).
	-- The starters are free and owned from the start.
	StarterElements = { "Strike", "Push", "Wind" },
	-- Order set by the owner 2026-12-12 (same price steps): Light and Shadow are the most expensive, so their
	-- crafts may be a bit stronger and look bigger.
	ElementPrices = { -- PLACEHOLDER
		Strike = 0,
		Push = 0,
		Wind = 0,
		Fire = 100,
		Frost = 200,
		Earth = 350,
		Water = 500,
		Dash = 750,
		Wall = 1000,
		Hook = 1500,
		Rain = 2000,
		Orb = 3000,
		Lightning = 4000,
		Beam = 5500,
		Light = 7500,
		Shadow = 10000,
	},

	-- Craft fee by the tier of the ability made (Common .. Mythic). PLACEHOLDER; the 3-Element specials
	-- (Legendary, Mythic) get their price when each one is made with the owner (W-045, W-051).
	-- Epic (tier 4) = the 3-Element Epic crafts brought back by W-056.
	CraftFee = { 0, 50, 150, 400, 1000, 2500 },

	-- A craft is 2 Elements (W-051). 3-Element crafts (W-056) need a 3rd Craft-bench slot, bought once.
	CraftSlots = 2,
	MaxCraftSlots = 3,
	ThirdSlotPrice = 1500, -- PLACEHOLDER Coins (W-056)

	AttackSlots = 4, -- keys 1-4; Block on F; the Punch on left click (W-054)

	-- Saving (W-053). DataStore name; bump the version only to start everyone fresh.
	DataStore = "WizardProgress_v1",
	AutoSaveEvery = 120, -- seconds

	-- Emblem image for each Element (W-050). Filled in when the emblems are uploaded; until then the
	-- shop draws the Element's colour and its first letter.
	-- Element icons: 2D art drawn by Tools/Emblems/make_icons.py (sources in Tools/Emblems/icons), uploaded 2026-12-12.
	ElementEmblems = {
		Strike = "rbxassetid://106057034641411",
		Push = "rbxassetid://107848009259275",
		Wind = "rbxassetid://97084684347096",
		Fire = "rbxassetid://71351666156397",
		Frost = "rbxassetid://106811362141721",
		Earth = "rbxassetid://85921362597807",
		Water = "rbxassetid://138175816421504",
		Orb = "rbxassetid://124003033906849",
		Wall = "rbxassetid://77846839531367",
		Hook = "rbxassetid://125367690739993",
		Lightning = "rbxassetid://126566971222446",
		Beam = "rbxassetid://101272403353175",
		Dash = "rbxassetid://117096983722174",
		Rain = "rbxassetid://133772839412900",
		Shadow = "rbxassetid://102098609483094",
		Light = "rbxassetid://86628205206417",
	} :: { [string]: string },

	-- Opening the Spellbook from anywhere (to swap spells quickly).
	SpellbookKey = Enum.KeyCode.B,
}
