-- Spell Lab: a test arena with training dummies, built when the server starts.
-- Only in the places listed here, so it never appears in the real game.

return {
	PlaceIds = { 133124718427358 }, -- Wizard Test
	Origin = Vector3.new(0, 50, 0), -- centre of the lab floor
	FloorSize = 150, -- studs, square; open edges you can fall off (W-020)
	DummyRespawn = 4, -- seconds after a dummy dies

	-- Bright, stylized lighting so glowing spells pop (W-007).
	Lighting = {
		ClockTime = 14.5,
		Brightness = 2,
		BloomIntensity = 0.55,
		BloomSize = 20,
		BloomThreshold = 0.95,
		Saturation = 0.05,
		Contrast = 0.08,
	},

	-- Spell Showcase: a small dark stage next to the lab where a wizard casts the chosen spell at dummies,
	-- so each spell's animation and VFX can be watched from outside (SPELL_PLAN.md). Test places only.
	Showcase = {
		Origin = Vector3.new(0, 50, -240), -- centre of the stage floor; far enough north that the lab's Bolt Dummy can't reach it
		Size = Vector2.new(64, 52), -- studs, X by Z
		CasterAt = Vector3.new(0, 0, 16), -- relative to Origin; the caster faces -Z toward the targets
		Targets = { -- relative to Origin
			Vector3.new(0, 0, 6), -- 10 studs in front
			Vector3.new(0, 0, -4), -- 20 studs
			Vector3.new(-7, 0, 2), -- to the sides, ~15 studs
			Vector3.new(7, 0, 2),
		},
		LoopGap = 1.6, -- seconds between casts on loop (after the spell has finished)
		HealAfter = 2.5, -- seconds after a hit the targets are healed and put back
	},
	-- Where the test teleport buttons take you (test places only).
	LabSpawnAt = Vector3.new(0, 53, 52),
	HubSpawnAt = Vector3.new(0, 4, 304),
}
