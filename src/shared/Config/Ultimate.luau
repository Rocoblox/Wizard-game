-- The Ultimate slot on G: the single Legendary / Mythic slot (vault W-059, W-063 – W-067).
--   A build holds one Legendary or Mythic at most, cast with G once the meter is full.
--   The meter fills from fighting: damage you deal to other players and damage you take (W-067).
--   It is kept when you die (W-067), and empties when you cast.
--   While casting, the caster cannot be hurt, slowed, ragdolled or interrupted (W-064).
--   Legendary hits ignore "a ragdolled player takes no damage", but one cast deals at most DamageCapPerCast
--   to one player in total (W-065, W-067).
-- Every number is a PLACEHOLDER until playtests.

return {
	Key = Enum.KeyCode.G,
	Pad = Enum.KeyCode.DPadDown,

	MeterMax = 100,
	-- Meter points per point of damage. Aimed at ~60–90 s of active fighting to fill (W-067). PLACEHOLDER
	FillPerDamageDealt = 0.25, -- damage you deal to other players (not dummies, not with your own Legendary)
	FillPerDamageTaken = 0.15, -- damage you take from anyone
	KeepOnDeath = true, -- W-067

	DamageCapPerCast = 35, -- W-065: above 35 is too strong; the most one cast can deal to one player

	-- Seconds the caster stays untouchable after pressing G, when a Legendary sets no ImmuneTime of its own.
	DefaultImmuneTime = 3,

	-- Studio test grant (W-067): the "TEST: Legendary" button gives a Legendary and a full meter; each press gives the
	-- next one in this list (the newest first). Real players can't get a Legendary until Trials exist (W-060).
	TestSpells = {
		"AegisSanctum",
		"WarlordsFlail",
		"HaloOfJudgement",
		"HellfireLash",
		"MercysRadiance",
		"PactOfEmbers",
		"ChoirOfBlades",
		"BrimstoneTrident",
		"Dawnbreaker",
		"ChainsOfTheAbyss",
		"InfernalFrenzy",
		"ThroneHammer",
		"CleaverOfRuin",
		"HeavensLance",
		"ReapersHarvest",
		"SeraphsVerdict",
	},
}
