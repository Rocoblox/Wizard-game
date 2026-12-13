-- Health, ragdoll, combat timer and hit feedback. PLACEHOLDER values (W-025) until playtests.

return {
	MaxHealth = 100, -- Q-W03
	RespawnTime = 3, -- seconds after death (Q-W14)

	Ragdoll = {
		-- While knocked down you are shielded: no damage, no effects, not thrown again (W-028; owner 2026-12-10).
		-- Owner 2026-12-10: "he also cant get ragdolled as well so he has a chance to stand back up and fight":
		-- after standing up you can't be knocked down again for this long (you can still be hit and pushed).
		ImmuneAfterGetUp = 1, -- seconds (owner confirmed 1 s, 2026-12-10; W-046)
		MaxAirTime = 1.5, -- seconds of flying before the on-the-ground timer starts anyway
		MaxTime = 4.0, -- a ragdoll never lasts longer than this in total (safety)
		GetUpLift = 2.5, -- studs the body is lifted when standing back up
	},

	-- W-055: every ability hit knocks the victim down (and the down-shield covers them until they stand up).
	-- A hit whose spell already ragdolls keeps its own numbers; a lighter one is raised to at least these.
	-- Spells that hold a player still instead (Freeze, Root, a Bubble/Cage trap) are left alone, or the hold
	-- would never happen (a knocked-down body can't be frozen).
	HitKnockdown = {
		Enabled = true,
		Ragdoll = 1.25, -- PLACEHOLDER seconds on the ground (W-030: 1-2 s)
		Push = 18, -- PLACEHOLDER studs/s for a hit that had no push of its own
		Up = 12, -- PLACEHOLDER
		HoldEffects = { Freeze = true, Root = true },
		RecentHit = 0.5, -- a form's own shove within this many seconds of a hit counts as part of that hit
	},

	CombatTimer = 15, -- seconds since last hit before you may return to the hub (W-019)

	FallDeathHeight = -60, -- below this Y you die (knocked off the edge)

	DamageNumbers = {
		Enabled = true,
		Lifetime = 0.9, -- seconds
		Rise = 4, -- studs
	},

	Shake = { -- camera shake for the local player; kept light (W-007)
		Bolt = { Strength = 0.15, Time = 0.15, Range = 25 },
		Gust = { Strength = 0.25, Time = 0.2, Range = 30 },
		Slam = { Strength = 0.8, Time = 0.4, Range = 45 },
		HitByStrong = { Strength = 0.6, Time = 0.3 },
	},
}
