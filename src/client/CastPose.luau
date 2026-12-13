-- Casting animations, drawn on every computer for every wizard (players and dummies). Whole-body poses laid on
-- top of the normal walk/idle animation (Motor6D C0 offsets), so no animation upload is needed.
--
-- Every spell has three phases (KB "Spell VFX and Hit Reactions": readable anticipation, fast release,
-- follow-through and recovery; YorusDevs/SyphoDev notes):
--   charge   - keys at fractions (0..1) of the spell's WindUp: the wizard winds up while the spell grows at its
--              Source (W-037, W-042). The body moves *against* the release: arm drawn back, torso coiled, weight back.
--   release  - keys in seconds after the release: a snap of ~0.05 s with a little overshoot, the free arm and
--              hips moving the other way (counter-motion), then a short hold
--   recover  - the last key is the rest pose (empty table) - blends back into walking/idle.
-- "hold" in the release list = stays there while a Stream / Beam keeps going.
-- A cancelled cast (hit during the charge) drops the pose quickly (CastPose.cancel).
--
-- No wands any more (W-042, owner 2026-12-09): each spell comes out of its Source (Config.Spells: the right palm,
-- both hands, the right fist, the ground...; shared/Modules/CastPoint). The poses below were made for a wand and
-- are kept: where a comment says "the wand", read "the casting hand" - the arm that pointed the wand now points
-- the open palm. Fist spells (Source "RightFist") keep the wrist straight so the fist lines up with the forearm.
--
-- Joints (R15): R/L shoulders, RE/LE elbows, RW wrist (casting hand), W waist, N neck, Root (whole body; may also
-- move it down for a crouch), RH/LH hips, RK/LK knees.
-- Angles in degrees: S(x, y, z) = turn y around the vertical first, then x, then z.
--   shoulder x+ raises the arm forward (90 = pointing ahead, 180 = straight up), y+ swings it to the left,
--   z+ lifts the right arm out sideways (left arm: z-); elbow x+ bends it; wrist x+ tips the hand down;
--   waist x- bends forward, y+ turns the chest to the left; hip x+ lifts the thigh forward; knee x- bends it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local CastPoint = require(Shared.Modules.CastPoint)

local CastPose = {}

local rad = math.rad
local function S(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(0, rad(y or 0), 0) * CFrame.Angles(rad(x), 0, rad(z or 0))
end
local function Down(d: number, x: number?, y: number?, z: number?): CFrame -- whole body lowered by d studs
	return CFrame.new(0, -d, 0) * S(x or 0, y, z)
end

-- crouch helper: hips forward, knees back, body lowered so the feet stay on the floor (about)
local function crouch(amount: number, j)
	j.Root = Down(amount * 0.75, 0, if j.Root then nil else 0)
	j.RH = S(amount * 55)
	j.LH = S(amount * 55)
	j.RK = S(-amount * 100)
	j.LK = S(-amount * 100)
	return j
end
-- lunge: front (left) leg forward and bent, back leg stretched
local function lunge(amount: number, j)
	j.Root = Down(amount * 0.45)
	j.LH = S(amount * 50)
	j.LK = S(-amount * 60)
	j.RH = S(-amount * 18)
	j.RK = S(-amount * 15)
	return j
end

local POSES = {
	-- Punch (W-054, left click): a straight right. Fist drawn back to the ribs, chest coiled to the right, left
	-- hand up guarding; then the fist snaps straight out at shoulder height as the chest turns into it and the
	-- weight drops onto the front leg; the left fist pulls back to the chin. Fast in, short hold, back to rest.
	Punch = {
		charge = {
			{ 0, {} },
			{
				1,
				{
					R = S(25, -10, 12),
					RE = S(115),
					W = S(2, -24),
					L = S(70, 25, -10),
					LE = S(110),
					N = S(0, 14),
					RH = S(-6),
					LH = S(14),
					LK = S(-12),
				},
			},
		},
		release = {
			{
				0.06,
				lunge(0.7, {
					R = S(92, 14, 2),
					RE = S(-2),
					W = S(-8, 26),
					L = S(55, 30, -12),
					LE = S(125),
					N = S(-3, -14),
				}),
			},
			{
				0.16,
				lunge(0.75, {
					R = S(88, 12, 2),
					RE = S(4),
					W = S(-9, 24),
					L = S(55, 30, -12),
					LE = S(125),
					N = S(-3, -12),
				}),
			},
			{ 0.42, {} },
		},
	},
	-- Arcane Bolt: a fast throw. Wand drawn back past the ear, chest coiled to the right, left hand aiming;
	-- then the arm whips through, the chest turns, the left hand snaps back to the hip
	Bolt = {
		charge = {
			{ 0, {} },
			{
				0.55,
				{
					R = S(150, -35, 20),
					RE = S(85),
					RW = S(-35),
					W = S(4, -28),
					L = S(75, -5),
					LE = S(15),
					N = S(0, 18),
					RH = S(-8),
					LH = S(18),
					LK = S(-15),
				},
			},
			{
				1,
				{
					R = S(158, -40, 22),
					RE = S(100),
					RW = S(-45),
					W = S(6, -34),
					L = S(80, -8),
					LE = S(10),
					N = S(0, 22),
					RH = S(-10),
					LH = S(20),
					LK = S(-18),
				},
			},
		},
		release = {
			{
				0.05,
				lunge(0.8, {
					R = S(92, 12, 4),
					RE = S(-5),
					RW = S(25),
					W = S(-10, 18),
					L = S(-25, 0, -18),
					LE = S(40),
					N = S(-4, -10),
				}),
			},
			{
				0.12,
				lunge(0.9, {
					R = S(86, 15, 4),
					RE = S(0),
					RW = S(18),
					W = S(-12, 22),
					L = S(-30, 0, -20),
					LE = S(45),
					N = S(-4, -12),
				}),
			},
			{
				0.32,
				lunge(0.5, { R = S(80, 8, 4), RE = S(8), RW = S(10), W = S(-6, 10), L = S(-10, 0, -12), LE = S(25) }),
			},
			{ 0.6, {} },
		},
	},
	-- Ice Shards: a sideways fan throw. Wand swung across the body to the left, then slashed out to the right
	-- so the shards fan out
	Shards = {
		charge = {
			{ 0, {} },
			{
				1,
				{
					R = S(85, 70, 0),
					RE = S(70),
					RW = S(-25),
					W = S(0, 32),
					L = S(30, 0, -30),
					N = S(0, -10),
					RH = S(10),
					RK = S(-15),
				},
			},
		},
		release = {
			{
				0.06,
				{
					R = S(88, -55, 0),
					RE = S(0),
					RW = S(15),
					W = S(-6, -26),
					L = S(20, 0, -45),
					N = S(0, 10),
					LH = S(15),
					LK = S(-15),
				},
			},
			{
				0.14,
				{
					R = S(84, -65, 2),
					RE = S(0),
					RW = S(20),
					W = S(-8, -30),
					L = S(15, 0, -50),
					N = S(0, 12),
					LH = S(15),
					LK = S(-15),
				},
			},
			{ 0.4, { R = S(70, -30, 2), RE = S(10), W = S(-4, -12), L = S(10, 0, -25) } },
			{ 0.65, {} },
		},
	},
	-- Arcane Orb: both hands cupped around the orb as it grows in front of the chest (turning it a little),
	-- then both arms shove it forward with a step
	Orb = {
		charge = {
			{ 0, {} },
			{ 0.35, crouch(0.25, { R = S(55, 45, 0), RE = S(70), L = S(55, -45, 0), LE = S(70), W = S(6, 8) }) },
			{ 0.7, crouch(0.35, { R = S(65, 38, 0), RE = S(80), L = S(50, -50, 0), LE = S(65), W = S(8, -8) }) },
			{
				1,
				crouch(0.4, { R = S(60, 42, 0), RE = S(85), L = S(60, -42, 0), LE = S(85), W = S(10, -4), N = S(-6) }),
			},
		},
		release = {
			{
				0.06,
				lunge(0.9, { R = S(95, 12, 0), RE = S(-5), RW = S(10), L = S(95, -12, 0), LE = S(-5), W = S(-14) }),
			},
			{ 0.16, lunge(1, { R = S(92, 10, 0), RE = S(0), L = S(92, -10, 0), LE = S(0), W = S(-16) }) },
			{ 0.42, lunge(0.6, { R = S(80, 10, 0), RE = S(10), L = S(80, -10, 0), LE = S(10), W = S(-8) }) },
			{ 0.75, {} },
		},
	},
	-- Arcane Hook: the wand twirled overhead like a lasso, thrown forward, then a hard yank back with the
	-- weight thrown onto the back foot
	Hook = {
		charge = {
			{ 0, {} },
			{ 0.33, { R = S(165, 0, 30), RE = S(40), RW = S(-30), W = S(4, -15), L = S(40, 0, -25) } },
			{ 0.66, { R = S(160, -30, 10), RE = S(50), RW = S(-40), W = S(6, -22), L = S(45, 0, -25) } },
			{
				1,
				{
					R = S(150, -40, 25),
					RE = S(70),
					RW = S(-45),
					W = S(6, -28),
					L = S(50, 0, -25),
					LH = S(15),
					LK = S(-12),
				},
			},
		},
		release = {
			{ 0.05, lunge(0.7, { R = S(95, 10, 4), RE = S(-5), RW = S(25), W = S(-10, 15), L = S(-15, 0, -20) }) },
			{ 0.25, lunge(0.6, { R = S(90, 8, 4), RE = S(0), RW = S(18), W = S(-8, 12), L = S(-15, 0, -20) }) },
			{
				0.32,
				{
					R = S(40, -10, 25),
					RE = S(95),
					RW = S(-25),
					W = S(14, -18),
					L = S(25, 0, -15),
					Root = Down(0.2),
					RH = S(35),
					RK = S(-40),
					LH = S(-15),
				},
			},
			{
				0.55,
				{
					R = S(35, -10, 25),
					RE = S(90),
					W = S(10, -15),
					L = S(20, 0, -15),
					Root = Down(0.15),
					RH = S(25),
					RK = S(-30),
				},
			},
			{ 0.85, {} },
		},
	},
	-- Wind Gust: both hands coiled at the right hip with the chest wound up, then both palms (and the wand)
	-- thrust forward in a deep lunge
	Gust = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(0.4, {
					R = S(30, -40, 10),
					RE = S(80),
					RW = S(-20),
					L = S(45, -60, 0),
					LE = S(75),
					W = S(10, -38),
					N = S(0, 25),
				}),
			},
		},
		release = {
			{
				0.05,
				lunge(1, {
					R = S(92, 12, 0),
					RE = S(-5),
					RW = S(10),
					L = S(92, -12, 0),
					LE = S(-5),
					W = S(-14, 10),
					N = S(-6),
				}),
			},
			{
				0.14,
				lunge(1.1, { R = S(90, 14, 0), RE = S(0), L = S(90, -14, 0), LE = S(0), W = S(-16, 12), N = S(-6) }),
			},
			{ 0.4, lunge(0.6, { R = S(78, 10, 0), RE = S(12), L = S(78, -10, 0), LE = S(12), W = S(-8, 6) }) },
			{ 0.7, {} },
		},
	},
	-- Splash: crouched low with both arms swung down and back (scooping the water), then heaved up and forward
	Splash = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(0.7, { R = S(-35, 0, 15), RE = S(20), L = S(-35, 0, -15), LE = S(20), W = S(-22), N = S(12) }),
			},
		},
		release = {
			{
				0.07,
				lunge(
					0.8,
					{ R = S(120, 10, 0), RE = S(10), RW = S(-10), L = S(120, -10, 0), LE = S(10), W = S(6), N = S(-4) }
				),
			},
			{ 0.16, lunge(0.8, { R = S(128, 12, 0), RE = S(5), L = S(128, -12, 0), LE = S(5), W = S(8) }) },
			{ 0.45, lunge(0.4, { R = S(95, 8, 0), RE = S(10), L = S(95, -8, 0), LE = S(10), W = S(0) }) },
			{ 0.75, {} },
		},
	},
	-- Force Slam: arms (and wand) raised high in both hands, back arched, legs tucked during the hop; then the
	-- whole body smashes down into a deep crouch, arms driven into the ground
	Slam = {
		charge = {
			{ 0, {} },
			{
				0.4,
				{
					R = S(165, 25, -8),
					RE = S(25),
					L = S(165, -25, 8),
					LE = S(25),
					W = S(14),
					N = S(10),
					RH = S(40),
					RK = S(-70),
					LH = S(40),
					LK = S(-70),
				},
			},
			{
				1,
				{
					R = S(175, 30, -10),
					RE = S(35),
					RW = S(-20),
					L = S(175, -30, 10),
					LE = S(35),
					W = S(18),
					N = S(14),
					RH = S(55),
					RK = S(-90),
					LH = S(55),
					LK = S(-90),
				},
			},
		},
		release = {
			{
				0.05,
				crouch(
					1,
					{ R = S(30, 25, -10), RE = S(5), RW = S(30), L = S(30, -25, 10), LE = S(5), W = S(-35), N = S(-10) }
				),
			},
			{
				0.12,
				crouch(
					1.1,
					{ R = S(22, 25, -10), RE = S(0), RW = S(35), L = S(22, -25, 10), LE = S(0), W = S(-40), N = S(-12) }
				),
			},
			{
				0.45,
				crouch(0.9, { R = S(25, 20, -10), RE = S(5), L = S(25, -20, 10), LE = S(5), W = S(-32), N = S(-8) }),
			},
			{ 0.9, {} },
		},
	},
	-- Flame Burst: the wand drawn back to the shoulder with the left hand cupping the fire, then thrust
	-- forward, the left hand bracing under the wrist, leaning into the stream until it stops
	Stream = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(0.3, {
					R = S(70, -30, 30),
					RE = S(95),
					RW = S(-25),
					L = S(65, -45, 0),
					LE = S(85),
					W = S(6, -24),
					N = S(0, 14),
				}),
			},
		},
		release = {
			{
				0.06,
				lunge(0.8, { R = S(96, 6, 4), RE = S(0), RW = S(8), L = S(80, -25, 0), LE = S(45), W = S(-12, 8) }),
			},
			{
				"hold",
				lunge(0.9, { R = S(93, 6, 6), RE = S(5), RW = S(6), L = S(78, -24, 0), LE = S(45), W = S(-14, 6) }),
			},
			{ 0.25, lunge(0.4, { R = S(80, 4, 6), RE = S(12), L = S(55, -15, 0), LE = S(35), W = S(-6, 4) }) },
			{ 0.55, {} },
		},
	},
	-- Rock Pillar: the wand raised high while the left hand points at the spot; then stabbed down at it with
	-- the body dropping onto one knee
	Pillar = {
		charge = {
			{ 0, {} },
			{
				1,
				{
					R = S(170, -10, 12),
					RE = S(20),
					RW = S(-30),
					L = S(80, -10, 0),
					LE = S(5),
					W = S(12, -10),
					N = S(-8),
					RH = S(10),
				},
			},
		},
		release = {
			{
				0.06,
				{
					R = S(40, 5, 6),
					RE = S(0),
					RW = S(45),
					L = S(20, 0, -25),
					W = S(-28, 5),
					N = S(-14),
					Root = Down(0.7),
					LH = S(70),
					LK = S(-90),
					RH = S(-10),
					RK = S(-95),
				},
			},
			{
				0.14,
				{
					R = S(32, 5, 6),
					RE = S(0),
					RW = S(50),
					L = S(15, 0, -30),
					W = S(-32, 5),
					N = S(-16),
					Root = Down(0.8),
					LH = S(75),
					LK = S(-95),
					RH = S(-12),
					RK = S(-100),
				},
			},
			{
				0.55,
				{
					R = S(38, 5, 6),
					RE = S(5),
					RW = S(35),
					L = S(15, 0, -25),
					W = S(-26, 4),
					Root = Down(0.6),
					LH = S(60),
					LK = S(-80),
					RH = S(-8),
					RK = S(-80),
				},
			},
			{ 0.9, {} },
		},
	},
	-- Arcane Wall: crouched with both arms crossed low, then swept up and apart as the wall rises
	Wall = {
		charge = {
			{ 0, {} },
			{ 1, crouch(0.6, { R = S(25, 45, 0), RE = S(40), L = S(25, -45, 0), LE = S(40), W = S(-18), N = S(10) }) },
		},
		release = {
			{
				0.07,
				{ R = S(140, -25, 10), RE = S(5), RW = S(-15), L = S(140, 25, -10), LE = S(5), W = S(10), N = S(-6) },
			},
			{ 0.16, { R = S(148, -30, 12), RE = S(0), L = S(148, 30, -12), LE = S(0), W = S(12), N = S(-8) } },
			{ 0.5, { R = S(130, -25, 10), RE = S(10), L = S(130, 25, -10), LE = S(10), W = S(6) } },
			{ 0.8, {} },
		},
	},
	-- Zap: the wand held straight up to the sky drawing the lightning, the other arm flung out for balance;
	-- then chopped down to point at the target
	Zap = {
		charge = {
			{ 0, {} },
			{
				1,
				{
					R = S(178, 0, 5),
					RE = S(5),
					RW = S(-20),
					L = S(10, 0, -70),
					LE = S(20),
					W = S(10, -8),
					N = S(18),
					LH = S(15),
					LK = S(-15),
				},
			},
		},
		release = {
			{
				0.04,
				lunge(0.6, {
					R = S(88, 5, 4),
					RE = S(0),
					RW = S(20),
					L = S(-30, 0, -40),
					LE = S(30),
					W = S(-12, 14),
					N = S(-6),
				}),
			},
			{
				0.1,
				lunge(0.7, {
					R = S(82, 6, 4),
					RE = S(0),
					RW = S(26),
					L = S(-35, 0, -42),
					LE = S(35),
					W = S(-14, 16),
					N = S(-6),
				}),
			},
			{ 0.35, lunge(0.4, { R = S(80, 4, 4), RE = S(8), L = S(-15, 0, -25), LE = S(20), W = S(-6, 8) }) },
			{ 0.6, {} },
		},
	},
	-- Arcane Beam: the wand gripped in both hands at the chest while the ball grows, then thrust out and braced
	-- against the push while the beam fires (shoulders and waist rock with the recoil)
	Beam = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(0.35, {
					R = S(60, 30, 0),
					RE = S(95),
					RW = S(-15),
					L = S(60, -35, 0),
					LE = S(95),
					W = S(10),
					N = S(-4),
					RH = S(-15),
				}),
			},
		},
		release = {
			{ 0.06, lunge(0.9, { R = S(93, 10, 0), RE = S(5), RW = S(8), L = S(90, -22, 0), LE = S(20), W = S(-12) }) },
			{
				"hold",
				lunge(
					1,
					{ R = S(90, 10, 0), RE = S(12), RW = S(6), L = S(88, -22, 0), LE = S(25), W = S(-8), N = S(-4) }
				),
			},
			{ 0.25, lunge(0.4, { R = S(70, 8, 0), RE = S(20), L = S(60, -15, 0), LE = S(25), W = S(-4) }) },
			{ 0.5, {} },
		},
	},
	-- Arcane Dash: a sprinter's crouch, then the body thrown flat forward with the arms swept back
	Dash = {
		charge = {
			{ 0, {} },
			{ 1, crouch(0.6, { R = S(40, 0, 10), RE = S(60), L = S(-30, 0, -10), LE = S(30), W = S(-28), N = S(16) }) },
		},
		release = {
			{
				0.05,
				{
					R = S(-45, 0, 18),
					RE = S(10),
					L = S(-45, 0, -18),
					LE = S(10),
					W = S(-35),
					N = S(25),
					Root = Down(0.3, -8),
					RH = S(-20),
					LH = S(45),
					LK = S(-50),
				},
			},
			{
				0.3,
				{
					R = S(-40, 0, 18),
					RE = S(10),
					L = S(-40, 0, -18),
					LE = S(10),
					W = S(-30),
					N = S(22),
					Root = Down(0.3, -6),
					RH = S(-15),
					LH = S(40),
					LK = S(-45),
				},
			},
			{ 0.55, {} },
		},
	},
	-- Block (no charge: a timed deflect, W-032): both palms thrust forward
	Block = {
		charge = { { 0, {} } },
		release = {
			{ 0.05, lunge(0.6, { R = S(60, 30, 0), RE = S(50), L = S(60, -35, 0), LE = S(50), W = S(6) }) },
			{ 0.12, lunge(0.8, { R = S(92, 12, 0), RE = S(0), L = S(92, -12, 0), LE = S(0), W = S(-10) }) },
			{ 0.42, lunge(0.6, { R = S(88, 12, 0), RE = S(5), L = S(88, -12, 0), LE = S(5), W = S(-8) }) },
			{ 0.65, {} },
		},
	},
	-- ===== each combo wall moves differently (W-038) =====
	-- Fire Wall: the wand sweeps low across the ground from left to right, laying the line of fire
	FireWall = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(
					0.4,
					{ R = S(40, 60, 0), RE = S(25), RW = S(15), L = S(30, -20, -20), W = S(-20, 40), N = S(12) }
				),
			},
		},
		release = {
			{
				0.07,
				crouch(
					0.35,
					{ R = S(45, -50, 20), RE = S(5), RW = S(20), L = S(-20, 0, -30), W = S(-15, -35), N = S(10) }
				),
			},
			{
				0.2,
				crouch(
					0.3,
					{ R = S(50, -70, 25), RE = S(0), RW = S(15), L = S(-25, 0, -35), W = S(-12, -45), N = S(8) }
				),
			},
			{ 0.55, { R = S(55, -55, 20), RE = S(10), L = S(-10, 0, -25), W = S(-6, -25) } },
			{ 0.85, {} },
		},
	},
	-- Ice Wall: crouched with both palms on the ground, then rises lifting them as the ice grows
	IceWall = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(
					0.9,
					{ R = S(55, 10, 0), RE = S(10), RW = S(-20), L = S(55, -10, 0), LE = S(10), W = S(-35), N = S(15) }
				),
			},
		},
		release = {
			{
				0.1,
				crouch(0.4, { R = S(105, -10, 5), RE = S(15), L = S(105, 10, -5), LE = S(15), W = S(-5), N = S(0) }),
			},
			{
				0.28,
				{ R = S(135, -12, 6), RE = S(5), RW = S(-25), L = S(135, 12, -6), LE = S(5), W = S(8), N = S(-6) },
			},
			{ 0.6, { R = S(115, -10, 5), RE = S(15), L = S(115, 10, -5), LE = S(15), W = S(4) } },
			{ 0.9, {} },
		},
	},
	-- Stone Wall: the right knee comes up high, a stomp, then both fists heave the rock up out of the ground
	StoneWall = {
		charge = {
			{ 0, {} },
			{
				0.6,
				{ R = S(20, 0, 25), RE = S(70), L = S(20, 0, -25), LE = S(70), W = S(-8), RH = S(80), RK = S(-75) },
			},
			{
				1,
				{
					Root = Down(0.1),
					R = S(15, 0, 30),
					RE = S(80),
					L = S(15, 0, -30),
					LE = S(80),
					W = S(-10),
					RH = S(95),
					RK = S(-85),
				},
			},
		},
		release = {
			{
				0.05,
				crouch(0.6, { R = S(-10, 0, 25), RE = S(90), L = S(-10, 0, -25), LE = S(90), W = S(-20), N = S(10) }),
			},
			{ 0.16, { R = S(160, -15, 10), RE = S(30), L = S(160, 15, -10), LE = S(30), W = S(10), N = S(-8) } },
			{ 0.5, { R = S(145, -15, 10), RE = S(35), L = S(145, 15, -10), LE = S(35), W = S(6) } },
			{ 0.85, {} },
		},
	},
	-- Rock Pillar (Phase C): the left hand points at the spot while the right knee comes up and the right palm
	-- presses down low; a hard stomp, then the right palm sweeps up as the pillar shoots up
	RockPillar = {
		charge = {
			{ 0, {} },
			{
				0.6,
				{
					R = S(25, 0, 20),
					RE = S(40),
					RW = S(-60),
					L = S(80, -10, 0),
					LE = S(5),
					W = S(-6),
					RH = S(75),
					RK = S(-70),
				},
			},
			{
				1,
				{
					Root = Down(0.1),
					R = S(15, 0, 25),
					RE = S(45),
					RW = S(-70),
					L = S(85, -10, 0),
					LE = S(0),
					W = S(-10),
					N = S(4),
					RH = S(95),
					RK = S(-85),
				},
			},
		},
		release = {
			{
				0.05,
				crouch(
					0.6,
					{ R = S(-5, 0, 25), RE = S(30), RW = S(-60), L = S(70, -10, 0), LE = S(5), W = S(-18), N = S(10) }
				),
			},
			{
				0.16,
				{ R = S(150, -10, 12), RE = S(20), RW = S(-20), L = S(60, -10, 0), LE = S(10), W = S(8), N = S(-8) },
			},
			{ 0.5, { R = S(135, -10, 10), RE = S(30), L = S(55, -10, 0), LE = S(15), W = S(5) } },
			{ 0.85, {} },
		},
	},
	-- Wind Wall: arms crossed tight at the chest, then flung apart, palms out, throwing the air up
	WindWall = {
		charge = {
			{ 0, {} },
			{ 1, crouch(0.3, { R = S(80, 70, 0), RE = S(60), L = S(80, -70, 0), LE = S(60), W = S(-12), N = S(8) }) },
		},
		release = {
			{
				0.06,
				{ R = S(95, -60, 30), RE = S(5), RW = S(-30), L = S(95, 60, -30), LE = S(5), W = S(6), N = S(-6) },
			},
			{
				0.18,
				{ R = S(100, -72, 36), RE = S(0), RW = S(-35), L = S(100, 72, -36), LE = S(0), W = S(8), N = S(-8) },
			},
			{ 0.5, { R = S(85, -55, 25), RE = S(10), L = S(85, 55, -25), LE = S(10), W = S(4) } },
			{ 0.85, {} },
		},
	},
	-- Waterfall: both arms reach high, leaning back, then pull down hard as if dragging the water down
	Waterfall = {
		charge = {
			{ 0, {} },
			{
				1,
				{
					R = S(175, -10, 15),
					RE = S(10),
					RW = S(-15),
					L = S(175, 10, -15),
					LE = S(10),
					W = S(12),
					N = S(-14),
				},
			},
		},
		release = {
			{
				0.08,
				crouch(
					0.35,
					{ R = S(70, -15, 10), RE = S(20), RW = S(20), L = S(70, 15, -10), LE = S(20), W = S(-15), N = S(8) }
				),
			},
			{
				0.22,
				crouch(0.4, { R = S(55, -15, 10), RE = S(15), L = S(55, 15, -10), LE = S(15), W = S(-18), N = S(10) }),
			},
			{ 0.6, { R = S(60, -12, 8), RE = S(20), L = S(60, 12, -8), LE = S(20), W = S(-8) } },
			{ 0.9, {} },
		},
	},
	-- ===== each combo slam moves differently (W-038) =====
	-- Flame Ring (no wand, Source "Ground"): the open right hand whirls the fire round overhead during the hop,
	-- then the wizard drops into a deep crouch and punches it down into the ground in front (the ring of fire
	-- erupts from there), the left arm flung out behind for balance
	FlameRing = {
		charge = {
			{ 0, {} },
			{
				0.5,
				{
					R = S(170, 40, -20),
					RE = S(30),
					RW = S(-25),
					L = S(40, -20, 25),
					LE = S(40),
					W = S(8, 25),
					N = S(-8),
				},
			},
			{
				1,
				{
					R = S(170, -40, 20),
					RE = S(30),
					RW = S(-25),
					L = S(40, -20, 25),
					LE = S(40),
					W = S(8, -20),
					N = S(-8),
				},
			},
		},
		release = {
			{
				0.06,
				crouch(1, { R = S(48, 12, 6), RE = S(0), RW = S(30), L = S(25, 0, -70), LE = S(20), W = S(-38, 12) }),
			},
			{
				0.2,
				crouch(
					1.05,
					{ R = S(42, 10, 6), RE = S(5), RW = S(35), L = S(22, 0, -65), LE = S(25), W = S(-40, 10) }
				),
			},
			{
				0.55,
				crouch(0.5, { R = S(40, 6, 6), RE = S(20), RW = S(10), L = S(18, 0, -40), LE = S(15), W = S(-15, 4) }),
			},
			{ 0.9, {} },
		},
	},
	-- Frost Nova (no wand): during the hop both arms sweep out wide and draw the cold wind in, then come
	-- together high overhead; on the release the wizard drops into a deep wide squat and slams both palms flat
	-- on the ground in front (the crystals burst out from there), head up
	FrostNova = {
		charge = {
			{ 0, {} },
			{
				0.4,
				{
					R = S(70, -5, 75),
					RE = S(25),
					RW = S(-20),
					L = S(70, 5, -75),
					LE = S(25),
					W = S(10),
					N = S(10),
					RH = S(40),
					RK = S(-70),
					LH = S(40),
					LK = S(-70),
				},
			},
			{
				1,
				{
					R = S(172, 22, -6),
					RE = S(30),
					RW = S(-25),
					L = S(172, -22, 6),
					LE = S(30),
					W = S(16),
					N = S(14),
					RH = S(55),
					RK = S(-90),
					LH = S(55),
					LK = S(-90),
				},
			},
		},
		release = {
			{
				0.05,
				{
					Root = Down(1.6),
					R = S(38, 18, -6),
					RE = S(0),
					RW = S(-70),
					L = S(38, -18, 6),
					LE = S(0),
					W = S(-46),
					N = S(18),
					RH = S(85, -18),
					RK = S(-112),
					LH = S(85, 18),
					LK = S(-112),
				},
			},
			{
				0.12,
				{
					Root = Down(1.75),
					R = S(32, 18, -6),
					RE = S(0),
					RW = S(-75),
					L = S(32, -18, 6),
					LE = S(0),
					W = S(-50),
					N = S(20),
					RH = S(90, -18),
					RK = S(-118),
					LH = S(90, 18),
					LK = S(-118),
				},
			},
			{
				0.55,
				{
					Root = Down(1.5),
					R = S(36, 16, -6),
					RE = S(8),
					RW = S(-60),
					L = S(36, -16, 6),
					LE = S(8),
					W = S(-42),
					N = S(16),
					RH = S(80, -15),
					RK = S(-105),
					LH = S(80, 15),
					LK = S(-105),
				},
			},
			{ 0.95, {} },
		},
	},
	-- Cyclone Slam: the body wound far round to one side, arms wrapped, then it unwinds in a spin and the
	-- arms fly out wide and flat
	CycloneSlam = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(0.45, {
					Root = Down(0.35, 0, 60),
					R = S(70, 80, 0),
					RE = S(50),
					L = S(60, 30, 0),
					LE = S(70),
					W = S(-10, 40),
					N = S(0, -40),
				}),
			},
		},
		release = {
			{
				0.06,
				crouch(0.3, {
					Root = Down(0.2, 0, -50),
					R = S(90, -20, 80),
					RE = S(0),
					L = S(90, 20, -80),
					LE = S(0),
					W = S(4, -40),
					N = S(0, 20),
				}),
			},
			{
				0.2,
				{
					Root = Down(0, 0, -90),
					R = S(90, -10, 85),
					RE = S(0),
					L = S(90, 10, -85),
					LE = S(0),
					W = S(6, -30),
					N = S(-6, 15),
				},
			},
			{
				0.55,
				{
					Root = Down(0, 0, -40),
					R = S(70, -10, 60),
					RE = S(10),
					L = S(70, 10, -60),
					LE = S(10),
					W = S(2, -10),
				},
			},
			{ 0.9, {} },
		},
	},
	-- Earthquake: a wide squat with both fists raised beside the head, then a deep bow, both fists
	-- hammered down onto the ground in front
	Earthquake = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(0.55, {
					R = S(150, 20, 15),
					RE = S(90),
					L = S(150, -20, -15),
					LE = S(90),
					W = S(10),
					N = S(-10),
					RH = S(40, 0, 25),
					LH = S(40, 0, -25),
				}),
			},
		},
		release = {
			{
				0.07,
				crouch(1, { R = S(40, 10, 0), RE = S(10), L = S(40, -10, 0), LE = S(10), W = S(-55), N = S(-15) }),
			},
			{
				0.16,
				crouch(1.05, { R = S(30, 10, 0), RE = S(5), L = S(30, -10, 0), LE = S(5), W = S(-60), N = S(-18) }),
			},
			{
				0.55,
				crouch(0.8, { R = S(35, 10, 0), RE = S(10), L = S(35, -10, 0), LE = S(10), W = S(-45), N = S(-10) }),
			},
			{ 0.95, {} },
		},
	},
	-- Wave Slam: the water heaved up over the right shoulder, the body twisted back, then hurled down
	-- across the body to the left with a big forward lunge
	WaveSlam = {
		charge = {
			{ 0, {} },
			{
				1,
				{
					R = S(160, 30, 30),
					RE = S(40),
					RW = S(-20),
					L = S(150, 40, 10),
					LE = S(50),
					W = S(15, 35),
					N = S(-12, -15),
				},
			},
		},
		release = {
			{
				0.07,
				lunge(0.9, {
					R = S(40, -40, 0),
					RE = S(10),
					RW = S(25),
					L = S(30, -30, -10),
					LE = S(15),
					W = S(-30, -35),
					N = S(10),
				}),
			},
			{
				0.2,
				lunge(1, {
					R = S(20, -50, 0),
					RE = S(5),
					RW = S(30),
					L = S(15, -35, -10),
					LE = S(10),
					W = S(-38, -40),
					N = S(12),
				}),
			},
			{ 0.55, lunge(0.6, { R = S(35, -35, 0), RE = S(15), L = S(30, -25, -5), LE = S(15), W = S(-20, -20) }) },
			{ 0.9, {} },
		},
	},
	-- ===== each combo bolt moves differently (W-038) =====
	-- Fireball (no wand, "a flaming ball from the hands"): the open right palm, turned up, draws back beside the
	-- shoulder while the fireball grows in it, chest coiled to the right, left arm aiming at the target; then the
	-- arm hurls it forward in a lunge, the left hand snapping back to the hip
	Fireball = {
		charge = {
			{ 0, {} },
			{
				0.5,
				{
					R = S(30, -15, 8),
					RE = S(80),
					RW = S(0, -60),
					W = S(3, -18),
					L = S(60, -5),
					LE = S(20),
					N = S(0, 12),
					LH = S(10),
				},
			},
			{
				1,
				{
					R = S(17, -32, 15),
					RE = S(97),
					RW = S(0, -70),
					W = S(5, -32),
					L = S(82, -5),
					LE = S(12),
					N = S(0, 22),
					RH = S(-10),
					LH = S(20),
					LK = S(-18),
				},
			},
		},
		release = {
			{
				0.05,
				lunge(0.85, {
					R = S(92, 12, 4),
					RE = S(-5),
					RW = S(-15),
					W = S(-10, 18),
					L = S(-25, 0, -18),
					LE = S(40),
					N = S(-4, -10),
				}),
			},
			{
				0.13,
				lunge(0.95, {
					R = S(86, 16, 4),
					RE = S(0),
					RW = S(-5),
					W = S(-13, 24),
					L = S(-30, 0, -20),
					LE = S(45),
					N = S(-4, -12),
				}),
			},
			{
				0.36,
				lunge(0.5, { R = S(78, 10, 4), RE = S(10), RW = S(5), W = S(-6, 10), L = S(-10, 0, -12), LE = S(25) }),
			},
			{ 0.65, {} },
		},
	},
	-- Air Blast: the right palm (its Source) pulled back to the chest, body side-on, then a sharp open-palm shove
	AirBlast = {
		charge = {
			{ 0, {} },
			{
				1,
				{
					L = S(30, 0, -30),
					LE = S(40),
					R = S(60, -50, 0),
					RE = S(120),
					W = S(0, -45),
					N = S(0, 40),
					RH = S(-10),
					LH = S(20),
					LK = S(-20),
				},
			},
		},
		release = {
			{
				0.05,
				lunge(0.7, {
					L = S(10, 0, -40),
					LE = S(30),
					R = S(90, 5, 0),
					RE = S(0),
					RW = S(-60),
					W = S(-6, 25),
					N = S(0, -20),
				}),
			},
			{
				0.14,
				lunge(0.8, { L = S(5, 0, -45), LE = S(30), R = S(92, 5, 0), RE = S(0), W = S(-8, 30), N = S(0, -24) }),
			},
			{ 0.45, lunge(0.4, { L = S(15, 0, -30), LE = S(30), R = S(80, 5, 0), RE = S(15), W = S(-4, 15) }) },
			{ 0.75, {} },
		},
	},
	-- Stone Bullet: crouched low, the wand hand scooping near the ground, then a flat side-arm fling
	StoneBullet = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(0.7, {
					R = S(-20, 40, 35),
					RE = S(30),
					RW = S(-30),
					L = S(40, 0, -20),
					LE = S(30),
					W = S(-25, 35),
					N = S(10, -30),
				}),
			},
		},
		release = {
			{
				0.06,
				lunge(0.6, {
					R = S(80, -30, 60),
					RE = S(10),
					RW = S(30),
					L = S(0, 0, -35),
					LE = S(20),
					W = S(-8, -35),
					N = S(-4, 25),
				}),
			},
			{
				0.16,
				lunge(0.7, {
					R = S(80, -55, 50),
					RE = S(5),
					RW = S(25),
					L = S(-10, 0, -40),
					LE = S(20),
					W = S(-10, -45),
					N = S(-4, 30),
				}),
			},
			{ 0.5, lunge(0.4, { R = S(65, -40, 35), RE = S(15), L = S(0, 0, -30), LE = S(20), W = S(-5, -25) }) },
			{ 0.8, {} },
		},
	},
	-- Water Bullet: the wand held level at the eye, the left hand steadying it, aiming; then a quick flick
	-- and the recoil snaps the arm up
	WaterBullet = {
		charge = {
			{ 0, {} },
			{
				1,
				{
					R = S(92, 15, 0),
					RE = S(20),
					RW = S(0),
					L = S(85, -35, 0),
					LE = S(55),
					W = S(-4, 25),
					N = S(-6, -20),
					RH = S(-8),
					LH = S(15),
					LK = S(-15),
				},
			},
		},
		release = {
			{
				0.04,
				{
					R = S(110, 15, 0),
					RE = S(25),
					RW = S(-25),
					L = S(85, -35, 0),
					LE = S(55),
					W = S(2, 25),
					N = S(-2, -20),
					RH = S(-8),
					LH = S(15),
					LK = S(-15),
				},
			},
			{
				0.25,
				{
					R = S(96, 15, 0),
					RE = S(20),
					L = S(80, -30, 0),
					LE = S(55),
					W = S(-2, 25),
					N = S(-4, -20),
					RH = S(-8),
					LH = S(15),
					LK = S(-15),
				},
			},
			{ 0.6, {} },
		},
	},
	-- Bubble: the wand raised in front of the face as if blowing through it, then both hands open and
	-- push gently forward, sending the bubble off
	Bubble = {
		charge = {
			{ 0, {} },
			{ 1, { R = S(115, 25, 0), RE = S(95), RW = S(-10), L = S(70, -30, 0), LE = S(80), W = S(-4), N = S(-12) } },
		},
		release = {
			{
				0.15,
				{
					R = S(95, 15, 10),
					RE = S(20),
					RW = S(-40),
					L = S(95, -15, -10),
					LE = S(20),
					LW = S(-40),
					W = S(-6),
					N = S(-4),
				},
			},
			{
				0.45,
				{ R = S(90, 20, 15), RE = S(25), RW = S(-35), L = S(90, -20, -15), LE = S(25), LW = S(-35), W = S(-4) },
			},
			{ 0.85, {} },
		},
	},
	-- Ice Spear: a javelin throw: the wand drawn far back at shoulder height, the left arm pointing at the
	-- target, leaning back; then a long step and the arm whips through
	IceSpear = {
		charge = {
			{ 0, {} },
			{
				1,
				{
					Root = Down(0.2),
					R = S(95, -85, 0),
					RE = S(10),
					RW = S(-10),
					L = S(95, 10, 0),
					LE = S(0),
					W = S(12, -55),
					N = S(0, 50),
					RH = S(-15),
					RK = S(-25),
					LH = S(30),
					LK = S(-10),
				},
			},
		},
		release = {
			{
				0.05,
				lunge(1, {
					R = S(110, 10, 0),
					RE = S(5),
					RW = S(25),
					L = S(-20, 0, -30),
					LE = S(30),
					W = S(-15, 25),
					N = S(-4, -20),
				}),
			},
			{
				0.14,
				lunge(1.1, {
					R = S(95, 25, 0),
					RE = S(0),
					RW = S(30),
					L = S(-30, 0, -35),
					LE = S(35),
					W = S(-20, 32),
					N = S(-4, -24),
				}),
			},
			{ 0.5, lunge(0.6, { R = S(80, 15, 0), RE = S(10), L = S(-10, 0, -25), LE = S(25), W = S(-10, 18) }) },
			{ 0.85, {} },
		},
	},
	-- ===== each combo hook moves differently (W-038) =====
	-- Fire Whip: the arm raised high behind the head, then cracked down hard to waist height and flicked back
	FireWhip = {
		charge = {
			{ 0, {} },
			{
				1,
				{
					R = S(175, -20, 20),
					RE = S(80),
					RW = S(-50),
					L = S(50, 0, -25),
					LE = S(30),
					W = S(12, -20),
					N = S(-8, 15),
					LH = S(15),
					LK = S(-12),
				},
			},
		},
		release = {
			{
				0.05,
				lunge(0.6, {
					R = S(110, 5, 5),
					RE = S(0),
					RW = S(10),
					L = S(20, 0, -30),
					LE = S(20),
					W = S(-12, 10),
					N = S(-5, -8),
				}),
			},
			{
				0.12,
				lunge(0.8, {
					R = S(55, 5, 5),
					RE = S(0),
					RW = S(40),
					L = S(15, 0, -35),
					LE = S(20),
					W = S(-18, 15),
					N = S(-6, -10),
				}),
			},
			{
				0.35,
				lunge(
					0.5,
					{ R = S(70, -10, 15), RE = S(60), RW = S(-20), L = S(20, 0, -25), LE = S(25), W = S(-6, 5) }
				),
			},
			{ 0.75, {} },
		},
	},
	-- Water Whip: both arms swept low to the left, body wound round, then a long flowing sweep across to
	-- the right at chest height
	WaterWhip = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(0.35, {
					R = S(40, 70, 0),
					RE = S(30),
					RW = S(-20),
					L = S(30, 40, -10),
					LE = S(40),
					W = S(-8, 50),
					N = S(0, -40),
				}),
			},
		},
		release = {
			{
				0.07,
				{
					R = S(90, 20, 0),
					RE = S(10),
					RW = S(10),
					L = S(60, 0, -20),
					LE = S(30),
					W = S(-4, 10),
					N = S(0, -10),
				},
			},
			{
				0.2,
				{
					R = S(90, -60, 10),
					RE = S(5),
					RW = S(25),
					L = S(50, -20, -30),
					LE = S(30),
					W = S(-6, -40),
					N = S(0, 20),
				},
			},
			{ 0.5, { R = S(80, -45, 10), RE = S(20), L = S(40, -10, -25), LE = S(35), W = S(-4, -25), N = S(0, 12) } },
			{ 0.85, {} },
		},
	},
	-- Ice Chain: the wand drawn back at the hip, the left hand out in front, then a straight thrust and a
	-- hard two-handed yank back to the chest
	IceChain = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(0.3, {
					R = S(-25, 0, 15),
					RE = S(70),
					RW = S(-10),
					L = S(80, -10, 0),
					LE = S(20),
					W = S(-4, -25),
					N = S(0, 20),
				}),
			},
		},
		release = {
			{
				0.05,
				lunge(0.8, {
					R = S(92, 5, 0),
					RE = S(0),
					RW = S(15),
					L = S(40, 0, -25),
					LE = S(30),
					W = S(-10, 15),
					N = S(-4, -10),
				}),
			},
			{ 0.22, lunge(0.6, { R = S(90, 5, 0), RE = S(5), L = S(40, 0, -25), LE = S(30), W = S(-8, 12) }) },
			{
				0.32,
				{
					Root = Down(0.25),
					R = S(60, 20, 0),
					RE = S(100),
					L = S(65, -20, 0),
					LE = S(100),
					W = S(10, -5),
					N = S(4),
				},
			},
			{ 0.8, {} },
		},
	},
	-- Gale Lasso: the wand swung round in a wide flat circle at the hip, then tossed forward and up from
	-- below, and yanked back
	GaleLasso = {
		charge = {
			{ 0, {} },
			{ 0.33, { R = S(60, 70, 40), RE = S(20), RW = S(-20), L = S(30, 0, -30), W = S(0, 25) } },
			{ 0.66, { R = S(70, -60, 40), RE = S(20), RW = S(-20), L = S(30, 0, -30), W = S(0, -20) } },
			{
				1,
				{ R = S(40, 0, 60), RE = S(25), RW = S(-30), L = S(30, 0, -30), W = S(2, -5), LH = S(15), LK = S(-12) },
			},
		},
		release = {
			{
				0.05,
				lunge(0.6, {
					R = S(120, 10, 0),
					RE = S(0),
					RW = S(-20),
					L = S(-10, 0, -25),
					LE = S(20),
					W = S(-4, 8),
					N = S(-8),
				}),
			},
			{ 0.25, lunge(0.5, { R = S(110, 10, 0), RE = S(5), L = S(-10, 0, -25), LE = S(20), W = S(-4, 8) }) },
			{
				0.33,
				{ Root = Down(0.2), R = S(40, 0, 25), RE = S(90), RW = S(-25), L = S(20, 0, -15), W = S(14, -15) },
			},
			{ 0.8, {} },
		},
	},
	-- Stone Fist: fists up in a guard, the right fist drawn back by the ear, then a big straight punch with
	-- the whole body, and pulled back to the guard
	StoneFist = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(0.3, {
					R = S(60, -20, 40),
					RE = S(130),
					RW = S(-10),
					L = S(75, -15, 0),
					LE = S(110),
					W = S(-4, -35),
					N = S(0, 30),
				}),
			},
		},
		release = {
			{
				0.05,
				lunge(1, {
					R = S(92, 15, 0),
					RE = S(0),
					RW = S(0),
					L = S(55, 10, -10),
					LE = S(120),
					W = S(-12, 30),
					N = S(-4, -20),
				}),
			},
			{ 0.25, lunge(0.8, { R = S(90, 12, 0), RE = S(5), L = S(55, 10, -10), LE = S(120), W = S(-10, 25) }) },
			{ 0.4, crouch(0.3, { R = S(70, -10, 30), RE = S(120), L = S(75, -15, 0), LE = S(110), W = S(-4, -10) }) },
			{ 0.85, {} },
		},
	},
	-- ===== each combo orb moves differently (W-038) =====
	-- Blaze Orb: a heavy ball heaved up over the head with both hands, knees bent under the weight, then
	-- thrown forward overhead like a boulder
	BlazeOrb = {
		charge = {
			{ 0, {} },
			{ 0.4, crouch(0.5, { R = S(60, 30, 0), RE = S(60), L = S(60, -30, 0), LE = S(60), W = S(12) }) },
			{
				1,
				crouch(0.35, { R = S(170, 15, 0), RE = S(50), L = S(170, -15, 0), LE = S(50), W = S(-10), N = S(-12) }),
			},
		},
		release = {
			{
				0.08,
				lunge(0.8, { R = S(120, 10, 0), RE = S(10), L = S(120, -10, 0), LE = S(10), W = S(-6), N = S(-6) }),
			},
			{ 0.18, lunge(1, { R = S(80, 10, 0), RE = S(0), L = S(80, -10, 0), LE = S(0), W = S(18), N = S(4) }) },
			{ 0.45, crouch(0.3, { R = S(60, 10, 0), RE = S(15), L = S(60, -10, 0), LE = S(15), W = S(12) }) },
			{ 0.85, {} },
		},
	},
	-- Frost Orb: the orb held on the wand hand up by the shoulder, the left arm pointing the way, then
	-- pushed out one-handed like a shot put
	FrostOrb = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(0.3, {
					R = S(40, -50, 50),
					RE = S(120),
					RW = S(-40),
					L = S(85, -20, 0),
					LE = S(10),
					W = S(-4, -40),
					N = S(0, 35),
				}),
			},
		},
		release = {
			{
				0.06,
				lunge(0.8, {
					R = S(100, 10, 0),
					RE = S(-5),
					RW = S(-30),
					L = S(30, 0, -30),
					LE = S(30),
					W = S(-8, 25),
					N = S(-4, -15),
				}),
			},
			{
				0.2,
				lunge(0.9, { R = S(95, 8, 0), RE = S(0), RW = S(-30), L = S(20, 0, -35), LE = S(30), W = S(-8, 30) }),
			},
			{ 0.5, { R = S(70, 5, 10), RE = S(20), L = S(25, 0, -25), LE = S(25), W = S(-4, 10) } },
			{ 0.85, {} },
		},
	},
	-- Wind Orb: both hands stirring the air low beside the hip, then a low two-handed underhand sweep that
	-- sets the tornado down in front
	WindOrb = {
		charge = {
			{ 0, {} },
			{ 0.33, crouch(0.4, { R = S(30, 40, 30), RE = S(40), L = S(30, 10, -10), LE = S(60), W = S(10, 30) }) },
			{ 0.66, crouch(0.45, { R = S(10, -10, 45), RE = S(30), L = S(20, 40, -25), LE = S(50), W = S(12, 40) }) },
			{
				1,
				crouch(
					0.5,
					{ R = S(20, 30, 35), RE = S(35), L = S(25, 20, -20), LE = S(55), W = S(14, 45), N = S(0, -20) }
				),
			},
		},
		release = {
			{
				0.08,
				crouch(0.6, { R = S(60, 5, 10), RE = S(5), RW = S(30), L = S(60, -5, -10), LE = S(5), W = S(20, 0) }),
			},
			{ 0.25, lunge(0.6, { R = S(75, 10, 0), RE = S(5), RW = S(25), L = S(75, -10, 0), LE = S(5), W = S(10) }) },
			{ 0.8, {} },
		},
	},
	-- ===== the Late-stage Commons get their own poses (W-038) =====
	-- Shadow Cloud: hunched over, the darkness gathered low in the cupped left hand by the hip, then lobbed
	-- with a long underarm-to-overhead throw toward the spot
	ShadowCloud = {
		charge = {
			{ 0, {} },
			{
				0.5,
				crouch(
					0.45,
					{ R = S(20, 30, 20), RE = S(50), L = S(25, 30, -10), LE = S(80), W = S(18, 25), N = S(-12, 15) }
				),
			},
			{
				1,
				crouch(0.55, {
					R = S(-30, 10, 25),
					RE = S(40),
					RW = S(-20),
					L = S(15, 40, -10),
					LE = S(90),
					W = S(22, 35),
					N = S(-15, 20),
				}),
			},
		},
		release = {
			{
				0.08,
				lunge(0.6, {
					R = S(150, -10, 10),
					RE = S(10),
					RW = S(30),
					L = S(40, 0, -30),
					LE = S(30),
					W = S(-10, -10),
					N = S(-10, -5),
				}),
			},
			{
				0.2,
				lunge(
					0.7,
					{ R = S(120, -10, 10), RE = S(15), RW = S(40), L = S(30, 0, -30), LE = S(30), W = S(-6, -15) }
				),
			},
			{ 0.5, { R = S(90, -5, 10), RE = S(25), L = S(25, 0, -25), LE = S(30), W = S(-2, -8) } },
			{ 0.9, {} },
		},
	},
	-- ===== Phase E, the Shadow row (each its own pose, W-038) =====
	-- Shadow Bolt: the right hand cocked across the chest to the left shoulder, then a backhand flick out to the
	-- right (the dart leaves the back of the swing), the chest turning with it
	ShadowBolt = {
		charge = {
			{ 0, {} },
			{
				1,
				{
					R = S(70, 60, 0),
					RE = S(105),
					RW = S(25),
					L = S(25, 0, -15),
					LE = S(30),
					W = S(0, 28),
					N = S(0, -15),
				},
			},
		},
		release = {
			{ 0.05, { R = S(88, -30, 15), RE = S(8), RW = S(-35), L = S(35, 0, -25), LE = S(25), W = S(-6, -22) } },
			{ 0.25, { R = S(80, -25, 15), RE = S(15), RW = S(-25), L = S(30, 0, -20), LE = S(25), W = S(-4, -15) } },
			{ 0.6, {} },
		},
	},
	-- Shadow Burst: both arms drawn up overhead in a crouch, then both palms slapped down at the ground,
	-- bent low over them
	ShadowBurst = {
		charge = {
			{ 0, {} },
			{ 1, crouch(0.5, { R = S(150, 0, 20), RE = S(30), L = S(150, 0, -20), LE = S(30), W = S(8), N = S(-10) }) },
		},
		release = {
			{
				0.06,
				crouch(
					0.9,
					{ R = S(40, 0, 15), RE = S(5), RW = S(45), L = S(40, 0, -15), LE = S(5), W = S(-35), N = S(15) }
				),
			},
			{
				0.3,
				crouch(0.8, { R = S(45, 0, 15), RE = S(10), RW = S(35), L = S(45, 0, -15), LE = S(10), W = S(-28) }),
			},
			{ 0.75, {} },
		},
	},
	-- Void Beam: the hands brought together at the right hip, one cupped over the other, then both thrust
	-- straight out and held while the beam runs
	VoidBeam = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(0.4, { R = S(10, 40, 0), RE = S(90), RW = S(-15), L = S(15, 45, 0), LE = S(95), W = S(0, 30) }),
			},
		},
		release = {
			{
				0.06,
				lunge(1, { R = S(90, 12, 0), RE = S(5), RW = S(-10), L = S(88, 26, 0), LE = S(12), W = S(-12, -5) }),
			},
			{
				"hold",
				lunge(1.05, { R = S(88, 12, 0), RE = S(8), RW = S(-8), L = S(86, 26, 0), LE = S(15), W = S(-10, -4) }),
			},
			{ 0.25, lunge(0.4, { R = S(60, 10, 0), RE = S(25), L = S(55, 20, 0), LE = S(35), W = S(-3) }) },
			{ 0.5, {} },
		},
	},
	-- Dark Orb: the right hand raised overhead palm up with the sphere on it, the left hand steadying under it,
	-- looking up at it, then heaved forward
	DarkOrb = {
		charge = {
			{ 0, {} },
			{
				1,
				{ R = S(160, 0, 15), RE = S(35), RW = S(-40), L = S(120, 20, -10), LE = S(60), W = S(12), N = S(-15) },
			},
		},
		release = {
			{
				0.07,
				lunge(0.8, { R = S(100, 0, 10), RE = S(10), RW = S(10), L = S(40, 0, -25), LE = S(30), W = S(-15) }),
			},
			{ 0.3, lunge(0.6, { R = S(90, 0, 10), RE = S(15), L = S(35, 0, -25), LE = S(30), W = S(-10) }) },
			{ 0.7, {} },
		},
	},
	-- Shadow Veil: both arms swept low and wide in a crouch, then lifted high and wide as if raising a sheet
	ShadowVeil = {
		charge = {
			{ 0, {} },
			{ 1, crouch(0.6, { R = S(20, 0, 40), RE = S(10), L = S(20, 0, -40), LE = S(10), W = S(-15), N = S(10) }) },
		},
		release = {
			{
				0.07,
				{
					Root = Down(-0.1),
					R = S(140, -20, 30),
					RE = S(10),
					L = S(140, 20, -30),
					LE = S(10),
					W = S(10),
					N = S(-10),
				},
			},
			{ 0.35, { R = S(125, -15, 25), RE = S(15), L = S(125, 15, -25), LE = S(15), W = S(6), N = S(-6) } },
			{ 0.8, {} },
		},
	},
	-- Nightfall: the right arm raised high with the fingers spread, the left hand at the chest, then the right
	-- hand snaps up and closes as the night is called down
	Nightfall = {
		charge = {
			{ 0, {} },
			{ 1, { R = S(150, 0, 30), RE = S(25), RW = S(-20), L = S(70, 50, 0), LE = S(110), W = S(8), N = S(-15) } },
		},
		release = {
			{
				0.05,
				{ R = S(172, 0, 10), RE = S(0), RW = S(-50), L = S(65, 50, 0), LE = S(115), W = S(14), N = S(-22) },
			},
			{
				0.35,
				{ R = S(150, 0, 15), RE = S(15), RW = S(-30), L = S(55, 40, 0), LE = S(100), W = S(10), N = S(-15) },
			},
			{ 0.8, {} },
		},
	},
	-- Shadow Grab: the right arm drawn back low with the fingers spread, the chest turned away, then thrust
	-- straight out, held, and yanked back toward the chest
	ShadowGrab = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(
					0.3,
					{ R = S(-25, 0, 20), RE = S(40), RW = S(-30), L = S(40, -20, -10), LE = S(60), W = S(0, -30) }
				),
			},
		},
		release = {
			{
				0.05,
				lunge(0.9, { R = S(92, 5, 0), RE = S(0), RW = S(-35), L = S(20, 0, -30), LE = S(40), W = S(-15, 15) }),
			},
			{
				0.35,
				lunge(0.8, { R = S(90, 5, 0), RE = S(5), RW = S(-30), L = S(20, 0, -30), LE = S(40), W = S(-12, 12) }),
			},
			{ 0.55, { R = S(60, 0, 10), RE = S(75), RW = S(10), L = S(25, 0, -25), LE = S(35), W = S(5, -10) } },
			{ 0.9, {} },
		},
	},
	-- Shadow Step: crouched low with the arms crossed in front of the chest, then the arms flung back as the
	-- body drops into the shadow
	ShadowStep = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(0.7, { R = S(90, -60, 0), RE = S(120), L = S(90, 60, 0), LE = S(120), W = S(-20), N = S(10) }),
			},
		},
		release = {
			{
				0.05,
				crouch(0.8, { R = S(-40, 0, 20), RE = S(10), L = S(-40, 0, -20), LE = S(10), W = S(-30), N = S(15) }),
			},
			{ 0.3, crouch(0.5, { R = S(-25, 0, 15), RE = S(15), L = S(-25, 0, -15), LE = S(15), W = S(-18) }) },
			{ 0.7, {} },
		},
	},
	-- Flash: arms crossed in front of the face, crouched as the light builds, then flung wide open, chest
	-- out and head back as it goes off
	Flash = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(0.55, { R = S(100, -55, 0), RE = S(110), L = S(100, 55, 0), LE = S(110), W = S(20), N = S(15) }),
			},
		},
		release = {
			{
				0.06,
				{
					Root = Down(-0.15),
					R = S(110, 70, 30),
					RE = S(0),
					RW = S(-30),
					L = S(110, -70, -30),
					LE = S(0),
					W = S(-18),
					N = S(-20),
				},
			},
			{
				0.35,
				{ R = S(105, 65, 25), RE = S(5), RW = S(-25), L = S(105, -65, -25), LE = S(5), W = S(-14), N = S(-15) },
			},
			{ 0.85, {} },
		},
	},
	-- Arcane Rain: the wand raised to the sky and turned in a circle to call the storm, the other palm up,
	-- then brought down hard to point at the spot
	ArcaneRain = {
		charge = {
			{ 0, {} },
			{
				0.33,
				{
					R = S(175, 20, 10),
					RE = S(10),
					RW = S(-20),
					L = S(40, 0, -45),
					LE = S(30),
					LW = S(40),
					W = S(-8),
					N = S(-30),
				},
			},
			{
				0.66,
				{
					R = S(170, -20, 25),
					RE = S(15),
					RW = S(-20),
					L = S(40, 0, -45),
					LE = S(30),
					LW = S(40),
					W = S(-10),
					N = S(-32),
				},
			},
			{
				1,
				{
					R = S(178, 5, 0),
					RE = S(5),
					RW = S(-25),
					L = S(45, 0, -45),
					LE = S(35),
					LW = S(40),
					W = S(-10),
					N = S(-35),
				},
			},
		},
		release = {
			{
				0.08,
				lunge(
					0.5,
					{ R = S(75, 10, 0), RE = S(0), RW = S(25), L = S(20, 0, -35), LE = S(20), W = S(8, 8), N = S(8) }
				),
			},
			{
				0.3,
				lunge(
					0.4,
					{ R = S(70, 10, 0), RE = S(0), RW = S(20), L = S(20, 0, -35), LE = S(20), W = S(6, 6), N = S(6) }
				),
			},
			{ 0.8, {} },
		},
	},
	-- Boulder Roll: a deep crouch with both hands down by the ground, heaving the boulder up out of the earth,
	-- then both arms shove it forward with the body thrown in behind them
	BoulderRoll = {
		charge = {
			{ 0, {} },
			{
				0.45,
				crouch(0.85, { R = S(35, 25, 0), RE = S(40), L = S(35, -25, 0), LE = S(40), W = S(28), N = S(-10) }),
			},
			{
				1,
				crouch(0.55, { R = S(125, 20, 0), RE = S(55), L = S(125, -20, 0), LE = S(55), W = S(-8), N = S(-14) }),
			},
		},
		release = {
			{
				0.07,
				lunge(0.9, { R = S(95, 15, 0), RE = S(10), L = S(95, -15, 0), LE = S(10), W = S(14), N = S(2) }),
			},
			{ 0.2, lunge(1, { R = S(88, 12, 0), RE = S(0), L = S(88, -12, 0), LE = S(0), W = S(22), N = S(6) }) },
			{ 0.5, crouch(0.35, { R = S(55, 10, 0), RE = S(20), L = S(55, -10, 0), LE = S(20), W = S(12) }) },
			{ 0.9, {} },
		},
	},
	-- Lightning Beam: the wand arm locked straight out, the free hand clamped on the wrist to hold it steady,
	-- leaning back against the kick of the current
	LightningBeam = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(0.4, {
					R = S(150, 25, 0),
					RE = S(40),
					RW = S(-20),
					L = S(70, 30, 0),
					LE = S(70),
					W = S(-10),
					N = S(-10),
				}),
			},
		},
		release = {
			{ 0.05, lunge(1, { R = S(90, 8, 0), RE = S(0), RW = S(0), L = S(80, 45, 0), LE = S(55), W = S(-14) }) },
			{
				"hold",
				crouch(
					0.3,
					{ R = S(90, 8, 0), RE = S(2), RW = S(-2), L = S(78, 45, 0), LE = S(58), W = S(10), N = S(-4) }
				),
			},
			{ 0.25, crouch(0.2, { R = S(60, 10, 0), RE = S(25), L = S(50, 20, 0), LE = S(40), W = S(4) }) },
			{ 0.5, {} },
		},
	},
	-- Ball Lightning: both hands cupped at the chest gathering the crackling ball, then shoved out with both palms
	BallLightning = {
		charge = {
			{ 0, {} },
			{ 0.5, crouch(0.4, { R = S(50, 40, 0), RE = S(95), L = S(50, -40, 0), LE = S(95), W = S(10), N = S(-8) }) },
			{ 1, crouch(0.5, { R = S(65, 30, 0), RE = S(85), L = S(65, -30, 0), LE = S(85), W = S(14), N = S(-14) }) },
		},
		release = {
			{ 0.08, lunge(0.9, { R = S(95, 15, 0), RE = S(5), L = S(95, -15, 0), LE = S(5), W = S(-10), N = S(-4) }) },
			{ 0.2, lunge(1, { R = S(90, 12, 0), RE = S(10), L = S(90, -12, 0), LE = S(10), W = S(-6) }) },
			{ 0.45, crouch(0.25, { R = S(55, 10, 0), RE = S(25), L = S(55, -10, 0), LE = S(25), W = S(8) }) },
			{ 0.85, {} },
		},
	},
	-- Shock Whip: the wand swung back high behind the head, then cracked down overhead and yanked back
	ShockWhip = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(0.3, {
					R = S(185, -10, 30),
					RE = S(70),
					RW = S(-40),
					L = S(70, 0, -20),
					LE = S(35),
					W = S(18, -25),
					N = S(-10, 15),
				}),
			},
		},
		release = {
			{
				0.05,
				lunge(0.9, { R = S(95, 5, 0), RE = S(5), RW = S(25), L = S(25, 0, -35), LE = S(25), W = S(-12, 10) }),
			},
			{ 0.2, lunge(0.6, { R = S(70, 5, 0), RE = S(20), RW = S(10), L = S(30, 0, -30), LE = S(30), W = S(-6) }) },
			{
				0.45,
				crouch(0.3, { R = S(60, 5, 0), RE = S(60), RW = S(-10), L = S(35, 0, -25), LE = S(30), W = S(8) }),
			},
			{ 0.85, {} },
		},
	},
	-- Flame Beam: braced like holding a flamethrower, both hands on the wand thrust forward, leaning into it
	FlameBeam = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(0.45, {
					R = S(55, 20, 0),
					RE = S(80),
					RW = S(-10),
					L = S(55, 40, 0),
					LE = S(85),
					W = S(12),
					N = S(-6),
				}),
			},
		},
		release = {
			{ 0.06, lunge(1.15, { R = S(88, 12, 0), RE = S(8), RW = S(6), L = S(84, 32, 0), LE = S(38), W = S(-18) }) },
			{
				"hold",
				lunge(
					1.2,
					{ R = S(86, 12, 0), RE = S(12), RW = S(4), L = S(82, 30, 0), LE = S(42), W = S(-16), N = S(-6) }
				),
			},
			{ 0.25, lunge(0.4, { R = S(65, 10, 0), RE = S(25), L = S(55, 20, 0), LE = S(40), W = S(-4) }) },
			{ 0.5, {} },
		},
	},
	-- Freeze Ray: side-on and steady, wand arm locked straight out, the other hand gripping its wrist
	FreezeRay = {
		charge = {
			{ 0, {} },
			{
				1,
				{
					Root = Down(0.2, 0, 25),
					R = S(70, -25, 0),
					RE = S(45),
					RW = S(-10),
					L = S(70, 20, 0),
					LE = S(80),
					W = S(4),
					N = S(0, -20, 0),
					RH = S(10),
					LH = S(10),
					RK = S(-20),
					LK = S(-20),
				},
			},
		},
		release = {
			{
				0.05,
				{
					Root = Down(0.3, 0, 40),
					R = S(90, -38, 0),
					RE = S(0),
					RW = S(0),
					L = S(86, 28, 0),
					LE = S(55),
					W = S(-4),
					N = S(0, -34, 0),
					RH = S(18),
					LH = S(-12),
					RK = S(-30),
					LK = S(-14),
				},
			},
			{
				"hold",
				{
					Root = Down(0.3, 0, 40),
					R = S(90, -38, 0),
					RE = S(2),
					RW = S(0),
					L = S(86, 28, 0),
					LE = S(55),
					W = S(-3),
					N = S(0, -34, 0),
					RH = S(18),
					LH = S(-12),
					RK = S(-30),
					LK = S(-14),
				},
			},
			{ 0.25, { Root = Down(0.1, 0, 15), R = S(60, -15, 0), RE = S(25), L = S(50, 10, 0), LE = S(50) } },
			{ 0.5, {} },
		},
	},
	-- Jet Stream: the wand drawn back low by the hip while the chest coils and the free hand gathers the air; then
	-- both hands shove out palm-first, feet planted wide, the body leaning back into the blast it is holding
	JetStream = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(0.3, {
					R = S(25, -20, 25),
					RE = S(70),
					RW = S(-25),
					L = S(70, -10, 0),
					LE = S(60),
					W = S(6, -30),
					N = S(0, 20),
				}),
			},
		},
		release = {
			{
				0.06,
				{
					Root = Down(0.35),
					R = S(98, 14, 0),
					RE = S(0),
					RW = S(-14),
					L = S(96, -20, 0),
					LE = S(5),
					W = S(12, 8),
					N = S(4),
					RH = S(-6, 0, 18),
					LH = S(-6, 0, -18),
					RK = S(-20),
					LK = S(-20),
				},
			},
			{
				"hold",
				{
					Root = Down(0.4),
					R = S(94, 12, 0),
					RE = S(6),
					RW = S(-10),
					L = S(92, -18, 0),
					LE = S(10),
					W = S(9, 4),
					N = S(6),
					RH = S(-4, 0, 20),
					LH = S(-4, 0, -20),
					RK = S(-25),
					LK = S(-25),
				},
			},
			{ 0.25, { R = S(70, 8, 0), RE = S(20), L = S(60, -12, 0), LE = S(30), W = S(4) } },
			{ 0.5, {} },
		},
	},
	-- Water Jet: both hands brought together at the chest as the water gathers, then thrust out and angled down
	-- like aiming a fire hose, back leg braced, chest leaning into the push; a small kick back as it fires
	WaterJet = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(0.25, {
					R = S(55, 35, 0),
					RE = S(110),
					RW = S(10),
					L = S(55, -40, 0),
					LE = S(110),
					W = S(5),
					N = S(-6),
					RH = S(-10),
				}),
			},
		},
		release = {
			{
				0.05,
				lunge(0.7, {
					R = S(72, 20, 0),
					RE = S(10),
					RW = S(12),
					L = S(72, -32, 0),
					LE = S(20),
					W = S(6),
					N = S(-8),
				}),
			},
			{
				"hold",
				lunge(1, {
					R = S(66, 18, 0),
					RE = S(14),
					RW = S(16),
					L = S(68, -30, 0),
					LE = S(24),
					W = S(-12),
					N = S(-10),
				}),
			},
			{ 0.25, lunge(0.4, { R = S(55, 10, 0), RE = S(25), L = S(50, -15, 0), LE = S(30), W = S(-4) }) },
			{ 0.5, {} },
		},
	},
	-- Spike Line: a deep crouch with the wand swept low across the body to the left, close to the ground; then it
	-- rakes across and points down the line at the ground ahead, the free arm thrown back for balance
	SpikeLine = {
		charge = {
			{ 0, {} },
			{
				0.6,
				crouch(0.55, {
					R = S(40, 55, 0),
					RE = S(40),
					RW = S(35),
					L = S(30, -10, -30),
					LE = S(30),
					W = S(-18, 32),
					N = S(-10, -10),
				}),
			},
			{
				1,
				crouch(0.65, {
					R = S(30, 65, 0),
					RE = S(35),
					RW = S(40),
					L = S(35, -10, -35),
					LE = S(30),
					W = S(-22, 38),
					N = S(-12, -14),
				}),
			},
		},
		release = {
			{
				0.06,
				crouch(0.55, {
					R = S(62, -18, 0),
					RE = S(4),
					RW = S(22),
					L = S(15, 10, -55),
					LE = S(20),
					W = S(-20, -18),
					N = S(-8, 10),
				}),
			},
			{
				"hold",
				crouch(0.5, {
					R = S(68, -8, 0),
					RE = S(6),
					RW = S(18),
					L = S(12, 10, -50),
					LE = S(25),
					W = S(-16, -10),
					N = S(-10, 6),
				}),
			},
			{ 0.25, crouch(0.2, { R = S(55, 0, 0), RE = S(20), L = S(20, 0, -25), LE = S(25), W = S(-6) }) },
			{ 0.5, {} },
		},
	},
	-- Burrow: a deep crouch with the wand raised, then a head-first dive into the ground, both arms reaching
	-- down ahead with the wand pointing at the earth (the body vanishes into the hole a moment later)
	Burrow = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(0.6, {
					R = S(150, 10, 0),
					RE = S(30),
					RW = S(-15),
					L = S(60, -20, 0),
					LE = S(40),
					W = S(-10),
					N = S(-10),
				}),
			},
		},
		release = {
			{
				0.06,
				{
					Root = Down(1.3),
					R = S(135, 8, 0),
					RE = S(5),
					RW = S(-25),
					L = S(125, -8, 0),
					LE = S(10),
					W = S(-55),
					N = S(-25),
					RH = S(75),
					RK = S(-110),
					LH = S(10),
					LK = S(-40),
				},
			},
			{
				0.5,
				{
					Root = Down(1.6),
					R = S(140, 6, 0),
					RE = S(5),
					RW = S(-25),
					L = S(132, -6, 0),
					LE = S(8),
					W = S(-62),
					N = S(-30),
					RH = S(80),
					RK = S(-115),
					LH = S(5),
					LK = S(-30),
				},
			},
			{ 0.9, {} },
		},
	},
	-- Gale Dash: a quick crouch, then the body hurled into a hard forward dive, wand arm thrust straight ahead,
	-- free arm and legs streaming back behind like a coat blown back in the wind
	GaleDash = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(0.55, { R = S(30, 0, 12), RE = S(70), L = S(-35, 0, -12), LE = S(25), W = S(-22), N = S(14) }),
			},
		},
		release = {
			{
				0.05,
				{
					Root = Down(0.45, -16),
					W = S(-45),
					N = S(36),
					R = S(100, 6, 0),
					RE = S(0),
					RW = S(-10),
					L = S(-60, 0, -24),
					LE = S(15),
					RH = S(-32),
					RK = S(-35),
					LH = S(18),
					LK = S(-75),
				},
			},
			{
				0.3,
				{
					Root = Down(0.4, -13),
					W = S(-40),
					N = S(32),
					R = S(96, 6, 0),
					RE = S(4),
					RW = S(-8),
					L = S(-55, 0, -26),
					LE = S(20),
					RH = S(-28),
					RK = S(-30),
					LH = S(15),
					LK = S(-70),
				},
			},
			{ 0.55, {} },
		},
	},
	-- Wave Ride: a dip as the water gathers, then a surfer's stance on the wave: side-on, knees bent deep,
	-- arms out for balance (wand hand leading), head turned to look where it is going
	WaveRide = {
		charge = {
			{ 0, {} },
			{ 1, crouch(0.45, { R = S(20, 0, 30), RE = S(40), L = S(20, 0, -30), LE = S(40), W = S(-12), N = S(8) }) },
		},
		release = {
			{
				0.06,
				{
					Root = Down(0.9, -4, 65),
					W = S(-10, 8),
					N = S(4, -62),
					R = S(25, 0, 75),
					RE = S(20),
					RW = S(-10),
					L = S(10, 0, -80),
					LE = S(25),
					RH = S(45, 0, 14),
					RK = S(-75),
					LH = S(40, 0, -16),
					LK = S(-70),
				},
			},
			{
				0.3,
				{
					Root = Down(0.85, -6, 65),
					W = S(-12, 10),
					N = S(6, -60),
					R = S(30, 0, 68),
					RE = S(25),
					RW = S(-8),
					L = S(5, 0, -72),
					LE = S(30),
					RH = S(42, 0, 14),
					RK = S(-70),
					LH = S(38, 0, -16),
					LK = S(-66),
				},
			},
			{ 0.55, {} },
		},
	},
	-- Blaze Dash: a sprinter's start, then flung forward low like a comet, the wand arm swept far back and
	-- trailing flame, the free arm punched forward, front knee driving up
	-- Thunderbolt: the wand hand drawn up and back over the shoulder gathering the charge, the free arm aimed at
	-- the target, chest coiled away; then a hard throwing snap, wand arm straight at the target, a lunge, and the
	-- free arm thrown back
	Thunderbolt = {
		charge = {
			{ 0, {} },
			{
				1,
				{
					R = S(150, 0, 40),
					RE = S(60),
					RW = S(-25),
					L = S(85, -15, 0),
					LE = S(10),
					W = S(6, -28),
					N = S(4, 22),
					RH = S(-10),
					LH = S(20),
					LK = S(-25),
				},
			},
		},
		release = {
			{
				0.05,
				lunge(0.75, {
					R = S(92, 8, 6),
					RE = S(-4),
					RW = S(18),
					L = S(-35, 0, -35),
					LE = S(35),
					W = S(-16, 22),
					N = S(-8, -14),
				}),
			},
			{
				0.16,
				lunge(0.65, {
					R = S(86, 6, 6),
					RE = S(4),
					RW = S(12),
					L = S(-28, 0, -32),
					LE = S(40),
					W = S(-12, 18),
					N = S(-6, -10),
				}),
			},
			{ 0.45, {} },
		},
	},
	-- Lightning Dash: a tight spring-loaded crouch, arms tucked in; then the body flung out low and stretched
	-- like a spearhead, wand arm pointing straight ahead, free arm and legs streaming back
	LightningDash = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(0.8, { R = S(30, 0, 10), RE = S(100), L = S(30, 0, -10), LE = S(100), W = S(-30), N = S(20) }),
			},
		},
		release = {
			{
				0.04,
				{
					R = S(150, 0, 4),
					RE = S(-2),
					RW = S(10),
					L = S(-60, 0, -20),
					LE = S(10),
					W = S(-50),
					N = S(42),
					Root = Down(0.7, -12),
					RH = S(-35),
					RK = S(-10),
					LH = S(30),
					LK = S(-40),
				},
			},
			{
				0.2,
				{
					R = S(140, 0, 6),
					RE = S(4),
					RW = S(8),
					L = S(-52, 0, -22),
					LE = S(15),
					W = S(-44),
					N = S(36),
					Root = Down(0.6, -10),
					RH = S(-28),
					RK = S(-15),
					LH = S(26),
					LK = S(-45),
				},
			},
			{ 0.45, {} },
		},
	},
	BlazeDash = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(
					0.7,
					{ R = S(-20, 0, 25), RE = S(40), L = S(60, -20, 0), LE = S(70), W = S(-32, 10), N = S(18) }
				),
			},
		},
		release = {
			{
				0.05,
				{
					R = S(-70, 0, 30),
					RE = S(5),
					RW = S(-20),
					L = S(70, -10, 0),
					LE = S(35),
					W = S(-42, -12),
					N = S(30),
					Root = Down(0.55, -10),
					RH = S(-28),
					RK = S(-20),
					LH = S(70),
					LK = S(-85),
				},
			},
			{
				0.28,
				{
					R = S(-62, 0, 26),
					RE = S(10),
					RW = S(-15),
					L = S(60, -10, 0),
					LE = S(40),
					W = S(-36, -10),
					N = S(26),
					Root = Down(0.5, -8),
					RH = S(-22),
					RK = S(-25),
					LH = S(60),
					LK = S(-75),
				},
			},
			{ 0.55, {} },
		},
	},
	-- Ice Slide: drops into a low skating slide, front knee deep, back leg trailing straight behind, both arms out
	-- wide for balance, chest low and turned a little side-on
	IceSlide = {
		charge = {
			{ 0, {} },
			{ 1, crouch(0.6, { R = S(30, 0, 40), RE = S(30), L = S(30, 0, -40), LE = S(30), W = S(-20), N = S(10) }) },
		},
		release = {
			{
				0.06,
				{
					R = S(20, 0, 75),
					RE = S(15),
					L = S(30, 0, -70),
					LE = S(20),
					W = S(-30, 18),
					N = S(18, -12),
					Root = Down(1.1, -6, -14),
					LH = S(95),
					LK = S(-115),
					RH = S(-40, 0, 8),
					RK = S(-8),
				},
			},
			{
				0.3,
				{
					R = S(15, 0, 70),
					RE = S(20),
					L = S(25, 0, -66),
					LE = S(25),
					W = S(-26, 16),
					N = S(15, -10),
					Root = Down(1.05, -5, -12),
					LH = S(90),
					LK = S(-110),
					RH = S(-36, 0, 8),
					RK = S(-10),
				},
			},
			{ 0.6, {} },
		},
	},
	-- Thunder Slam (Source "RightFist", no wand): the right fist cocked high over the head while the caster hops,
	-- elbow bent like a hammer about to fall, chest coiled to the right and arched back, eyes on the crackling fist,
	-- legs tucked under; then the fist hammered straight down into the ground as the pillar lands: dropped onto
	-- the left knee, chest folded over the fist and turned into the punch, wrist straight so the fist lines up with
	-- the forearm, the free arm flung back and out, the head ducked from the flash
	ThunderSlam = {
		charge = {
			{ 0, {} },
			{
				0.3,
				{
					R = S(140, 10, 15),
					RE = S(75),
					RW = S(0),
					L = S(30, 0, -35),
					LE = S(25),
					W = S(8, -12),
					N = S(-15),
					RH = S(20),
					RK = S(-35),
					LH = S(10),
					LK = S(-25),
				},
			},
			{
				1,
				{
					Root = CFrame.new(0, 0.2, 0),
					R = S(168, 5, 10),
					RE = S(45),
					RW = S(0),
					L = S(35, 0, -50),
					LE = S(20),
					W = S(14, -18),
					N = S(-24, -6),
					RH = S(32),
					RK = S(-55),
					LH = S(16),
					LK = S(-38),
				},
			},
		},
		release = {
			{
				0.06,
				{
					Root = Down(1.5),
					R = S(38, 10, 0),
					RE = S(0),
					RW = S(0),
					L = S(65, 0, -95),
					LE = S(5),
					W = S(-44, 14),
					N = S(22),
					RH = S(85),
					RK = S(-85),
					LH = S(-8),
					LK = S(-120),
				},
			},
			{
				0.45,
				{
					Root = Down(1.4),
					R = S(40, 10, 0),
					RE = S(4),
					RW = S(0),
					L = S(62, 0, -90),
					LE = S(10),
					W = S(-38, 12),
					N = S(14),
					RH = S(82),
					RK = S(-82),
					LH = S(-8),
					LK = S(-118),
				},
			},
			{ 0.9, {} },
		},
	},
	-- Electric Fence: hunched low with both hands spread over the ground, wand and palm crackling; then both arms
	-- wrenched up and apart as if hauling the posts out of the ground, chest thrown open
	ElectricFence = {
		charge = {
			{ 0, {} },
			{
				1,
				crouch(0.75, {
					R = S(35, 60, 20),
					RE = S(25),
					RW = S(25),
					L = S(35, -60, -20),
					LE = S(25),
					W = S(-28),
					N = S(18),
				}),
			},
		},
		release = {
			{
				0.06,
				{
					R = S(120, -10, 45),
					RE = S(15),
					RW = S(-20),
					L = S(120, 10, -45),
					LE = S(15),
					W = S(14),
					N = S(-10),
				},
			},
			{ 0.16, { R = S(128, -12, 52), RE = S(8), L = S(128, 12, -52), LE = S(8), W = S(16), N = S(-12) } },
			{ 0.55, { R = S(110, -10, 40), RE = S(18), L = S(110, 10, -40), LE = S(18), W = S(8) } },
			{ 0.85, {} },
		},
	},
	-- ===== Phase E: the Rain column (Element + Rain). Each calls its own sky down. =====
	-- Meteor Shower: the fireball held low by the right hip, chest coiled, then hurled straight up underarm, the
	-- body leaning back and the head following it into the sky
	MeteorShower = {
		charge = {
			{ 0, {} },
			{
				0.5,
				crouch(0.25, {
					R = S(-15, 0, 22),
					RE = S(35),
					RW = S(-30),
					W = S(4, -26),
					L = S(55, -10, -10),
					LE = S(20),
					N = S(0, 15),
				}),
			},
			{
				1,
				crouch(0.35, {
					R = S(-25, 0, 26),
					RE = S(45),
					RW = S(-40),
					W = S(6, -32),
					L = S(60, -12, -12),
					LE = S(15),
					N = S(-5, 18),
				}),
			},
		},
		release = {
			{
				0.06,
				{ R = S(176, 5, 8), RE = S(4), RW = S(-15), W = S(14, 14), L = S(25, 0, -40), LE = S(25), N = S(-38) },
			},
			{
				0.35,
				{ R = S(170, 5, 10), RE = S(8), RW = S(-10), W = S(10, 10), L = S(25, 0, -38), LE = S(25), N = S(-32) },
			},
			{ 0.85, {} },
		},
	},
	-- Hailstorm: the right palm raised flat to the sky, tipped back (the cold gathers on it), the left hand
	-- braced low; then the palm snaps forward and down at the spot
	Hailstorm = {
		charge = {
			{ 0, {} },
			{
				0.4,
				{ R = S(158, 0, 22), RE = S(22), RW = S(-75), L = S(25, 0, -30), LE = S(20), W = S(4), N = S(-25) },
			},
			{ 1, { R = S(170, -5, 18), RE = S(14), RW = S(-85), L = S(28, 0, -32), LE = S(22), W = S(6), N = S(-30) } },
		},
		release = {
			{
				0.06,
				lunge(
					0.45,
					{ R = S(82, 8, 5), RE = S(2), RW = S(30), L = S(10, 0, -30), LE = S(25), W = S(-10, 8), N = S(4) }
				),
			},
			{
				0.3,
				lunge(
					0.4,
					{ R = S(78, 8, 5), RE = S(6), RW = S(24), L = S(10, 0, -30), LE = S(25), W = S(-8, 6), N = S(4) }
				),
			},
			{ 0.8, {} },
		},
	},
	-- Lightning Strikes: the open hand thrust up into the storm, the left arm braced out wide, chin up; then the
	-- hand chops down hard at the spot with a lunge
	LightningStrikes = {
		charge = {
			{ 0, {} },
			{
				0.4,
				{ R = S(172, -5, 8), RE = S(8), RW = S(-10), W = S(6, -10), L = S(45, 0, -60), LE = S(10), N = S(-32) },
			},
			{
				1,
				{ R = S(180, -5, 4), RE = S(2), RW = S(-15), W = S(8, -14), L = S(50, 0, -64), LE = S(8), N = S(-38) },
			},
		},
		release = {
			{
				0.05,
				lunge(0.75, {
					R = S(58, 15, 0),
					RE = S(0),
					RW = S(35),
					W = S(-18, 15),
					L = S(-20, 0, -32),
					LE = S(30),
					N = S(6),
				}),
			},
			{
				0.3,
				lunge(0.65, {
					R = S(62, 12, 0),
					RE = S(4),
					RW = S(28),
					W = S(-14, 12),
					L = S(-18, 0, -30),
					LE = S(30),
					N = S(4),
				}),
			},
			{ 0.85, {} },
		},
	},
	-- Downdraft: both arms raised overhead, palms up, gathering the air; then both palms slammed down in front
	-- in a deep crouch, pressing the sky onto the ground
	Downdraft = {
		charge = {
			{ 0, {} },
			{
				0.45,
				{
					R = S(165, 10, 15),
					L = S(165, -10, -15),
					RE = S(28),
					LE = S(28),
					RW = S(-55),
					LW = S(-55),
					W = S(5),
					N = S(-25),
				},
			},
			{
				1,
				{
					R = S(175, 8, 12),
					L = S(175, -8, -12),
					RE = S(20),
					LE = S(20),
					RW = S(-65),
					LW = S(-65),
					W = S(8),
					N = S(-30),
				},
			},
		},
		release = {
			{
				0.07,
				crouch(0.65, {
					R = S(50, 18, 8),
					L = S(50, -18, -8),
					RE = S(8),
					LE = S(8),
					RW = S(-60),
					LW = S(-60),
					W = S(-24),
					N = S(12),
				}),
			},
			{
				0.35,
				crouch(0.55, {
					R = S(55, 15, 8),
					L = S(55, -15, -8),
					RE = S(12),
					LE = S(12),
					RW = S(-55),
					LW = S(-55),
					W = S(-20),
					N = S(10),
				}),
			},
			{ 0.9, {} },
		},
	},
	-- Rockfall: the right fist raised high and cocked, the left arm thrown out for balance; then the fist is
	-- hammered straight down with the whole body dropping into a crouch
	Rockfall = {
		charge = {
			{ 0, {} },
			{ 0.45, { R = S(160, -10, 25), RE = S(55), W = S(6, -18), L = S(65, 0, -40), LE = S(15), N = S(-22) } },
			{ 1, { R = S(172, -12, 28), RE = S(70), W = S(10, -22), L = S(70, 0, -45), LE = S(10), N = S(-28) } },
		},
		release = {
			{
				0.06,
				crouch(
					0.55,
					{ R = S(38, 15, 6), RE = S(8), W = S(-26, 16), L = S(-12, 0, -38), LE = S(30), N = S(12) }
				),
			},
			{
				0.32,
				crouch(
					0.5,
					{ R = S(42, 14, 6), RE = S(12), W = S(-22, 14), L = S(-10, 0, -36), LE = S(30), N = S(10) }
				),
			},
			{ 0.9, {} },
		},
	},
	-- Downpour: both arms spread wide and raised to the cloud, head back, gathering the water; then both arms
	-- sweep down and out, palms down, bringing the rain with them
	Downpour = {
		charge = {
			{ 0, {} },
			{ 0.45, { R = S(150, -20, 45), L = S(150, 20, -45), RE = S(15), LE = S(15), W = S(6), N = S(-28) } },
			{ 1, { R = S(165, -12, 35), L = S(165, 12, -35), RE = S(10), LE = S(10), W = S(9), N = S(-34) } },
		},
		release = {
			{
				0.07,
				crouch(0.3, {
					R = S(68, -30, 42),
					L = S(68, 30, -42),
					RE = S(4),
					LE = S(4),
					RW = S(25),
					LW = S(25),
					W = S(-12),
					N = S(2),
				}),
			},
			{ 0.35, crouch(0.25, { R = S(62, -28, 45), L = S(62, 28, -45), RE = S(8), LE = S(8), W = S(-9) }) },
			{ 0.85, {} },
		},
	},
}
-- Light (Phase E 2026-12-10). Light Arrow (no wand): the right arm held straight out as the bow arm, body turned
-- side-on, the left hand drawing the string back to the chin; on the release the left hand flies back open
POSES.LightArrow = {
	charge = {
		{ 0, {} },
		{
			0.35,
			{ R = S(88, 0, 4), RE = S(4), RW = S(-8), L = S(80, 25, -5), LE = S(70), W = S(0, 22), N = S(0, -18) },
		},
		{
			1,
			{ R = S(90, 0, 4), RE = S(0), RW = S(-10), L = S(88, 40, -10), LE = S(125), W = S(2, 28), N = S(0, -24) },
		},
	},
	release = {
		{
			0.05,
			{ R = S(92, 0, 4), RE = S(0), RW = S(-5), L = S(70, 10, -45), LE = S(20), W = S(0, 30), N = S(0, -26) },
		},
		{
			0.3,
			{ R = S(88, 0, 4), RE = S(5), RW = S(0), L = S(55, 5, -40), LE = S(25), W = S(0, 24), N = S(0, -20) },
		},
		{ 0.7, {} },
	},
}
-- Radiant Slam (no wand): during the hop both hands lift a small sun high overhead, head tipped back; on the
-- release the wizard drops into a deep crouch and drives both palms down into the ground in front
POSES.RadiantSlam = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{
				R = S(160, -15, 25),
				L = S(160, 15, -25),
				RE = S(30),
				LE = S(30),
				RW = S(-30),
				LW = S(-30),
				W = S(8),
				N = S(-30),
			},
		},
		{
			1,
			{
				R = S(174, -8, 12),
				L = S(174, 8, -12),
				RE = S(22),
				LE = S(22),
				RW = S(-35),
				LW = S(-35),
				W = S(10),
				N = S(-36),
			},
		},
	},
	release = {
		{
			0.06,
			crouch(1.05, {
				R = S(55, -12, 16),
				L = S(55, 12, -16),
				RE = S(8),
				LE = S(8),
				RW = S(45),
				LW = S(45),
				W = S(-38),
				N = S(-4),
			}),
		},
		{
			0.3,
			crouch(
				0.9,
				{ R = S(50, -10, 18), L = S(50, 10, -18), RE = S(12), LE = S(12), RW = S(40), LW = S(40), W = S(-34) }
			),
		},
		{ 0.85, {} },
	},
}
-- Starfall (no wand): the right hand raised open to the sky, fingers spread, the left hand low and open; on
-- the release the raised hand sweeps forward and down at the spot, calling the stars
POSES.Starfall = {
	charge = {
		{ 0, {} },
		{ 0.5, { R = S(150, 0, 20), RE = S(20), RW = S(-50), L = S(22, 0, -28), LE = S(22), W = S(4), N = S(-24) } },
		{ 1, { R = S(168, -4, 14), RE = S(8), RW = S(-65), L = S(25, 0, -32), LE = S(25), W = S(6), N = S(-32) } },
	},
	release = {
		{ 0.07, { R = S(118, 0, 10), RE = S(5), RW = S(25), L = S(25, 0, -35), LE = S(25), W = S(-6), N = S(-8) } },
		{ 0.35, { R = S(112, 0, 10), RE = S(10), RW = S(20), L = S(22, 0, -32), LE = S(22), W = S(-4), N = S(-6) } },
		{ 0.85, {} },
	},
}
-- ===== Rare: Earth / Water / Shadow / Light Reactions (Phase E wave 2; picked by each spell's Config Pose) =====
-- Mud (both hands): crouched low, both hands reach down and scoop the mud off the floor, then hug the heavy ball
-- to the chest leaning back; on the release both arms heave it forward and down in a deep lunge
POSES.Mud = {
	charge = {
		{ 0, {} },
		{
			0.45,
			crouch(0.95, {
				R = S(25, 0, 12),
				RE = S(35),
				RW = S(30),
				L = S(25, 0, -12),
				LE = S(35),
				LW = S(30),
				W = S(-38),
				N = S(14),
			}),
		},
		{
			1,
			crouch(0.55, {
				R = S(55, -30, 8),
				RE = S(105),
				RW = S(-20),
				L = S(55, 30, -8),
				LE = S(105),
				LW = S(-20),
				W = S(12),
				N = S(-6),
			}),
		},
	},
	release = {
		{
			0.07,
			lunge(0.95, {
				R = S(105, 14, 0),
				RE = S(5),
				RW = S(25),
				L = S(105, -14, 0),
				LE = S(5),
				LW = S(25),
				W = S(-22),
				N = S(-6),
			}),
		},
		{
			0.35,
			lunge(
				0.7,
				{ R = S(90, 12, 0), RE = S(12), RW = S(20), L = S(90, -12, 0), LE = S(12), LW = S(20), W = S(-16) }
			),
		},
		{ 0.8, {} },
	},
}
-- Sinkhole (ground): the right hand rises high, fingers clawed, the left low; on the release the wizard drops
-- into a deep crouch and slams the right palm flat on the floor, then the fingers clutch as if dragging it down
POSES.Sinkhole = {
	charge = {
		{ 0, {} },
		{ 1, { R = S(150, 0, 25), RE = S(45), RW = S(-45), L = S(35, 0, -35), LE = S(30), W = S(8), N = S(-12) } },
	},
	release = {
		{
			0.06,
			crouch(
				1.05,
				{ R = S(45, -12, 10), RE = S(5), RW = S(60), L = S(20, 0, -50), LE = S(25), W = S(-42), N = S(6) }
			),
		},
		{
			0.32,
			crouch(
				0.95,
				{ R = S(40, -12, 10), RE = S(28), RW = S(85), L = S(22, 0, -48), LE = S(25), W = S(-38), N = S(4) }
			),
		},
		{ 0.9, {} },
	},
}
-- Crystal (ground): crouched, both palms low at the sides turned up, lifting; on the release the wizard springs up
-- and throws both arms up and out as the crystals burst from the ground
POSES.Crystal = {
	charge = {
		{ 0, {} },
		{
			1,
			crouch(0.65, {
				R = S(18, 0, 32),
				RE = S(35),
				RW = S(-60),
				L = S(18, 0, -32),
				LE = S(35),
				LW = S(-60),
				W = S(-12),
				N = S(8),
			}),
		},
	},
	release = {
		{
			0.06,
			{
				Root = Down(-0.15),
				R = S(150, -20, 38),
				RE = S(8),
				RW = S(-25),
				L = S(150, 20, -38),
				LE = S(8),
				LW = S(-25),
				W = S(10),
				N = S(-16),
			},
		},
		{
			0.4,
			{
				R = S(138, -18, 34),
				RE = S(15),
				RW = S(-20),
				L = S(138, 18, -34),
				LE = S(15),
				LW = S(-20),
				W = S(6),
				N = S(-10),
			},
		},
		{ 0.9, {} },
	},
}
-- Ink (right palm): the right hand drawn back low with the glob on the open palm, the left hand forward, chest
-- turned away; on the release an overhand throw in a lunge, the hand following through down and across
POSES.Ink = {
	charge = {
		{ 0, {} },
		{
			1,
			{
				R = S(-25, 0, 28),
				RE = S(60),
				RW = S(-50),
				L = S(70, -10, -10),
				LE = S(15),
				W = S(0, -32),
				N = S(0, 22),
			},
		},
	},
	release = {
		{
			0.07,
			lunge(0.85, {
				R = S(125, 10, 5),
				RE = S(10),
				RW = S(30),
				L = S(30, 0, -30),
				LE = S(40),
				W = S(-15, 22),
				N = S(0, -10),
			}),
		},
		{
			0.3,
			lunge(0.6, { R = S(75, 10, 5), RE = S(22), RW = S(40), L = S(28, 0, -30), LE = S(35), W = S(-10, 15) }),
		},
		{ 0.75, {} },
	},
}
-- Healing Spring (ground): kneeling low, both palms held flat over the floor; on the release the arms open up and
-- out, palms up, as the spring rises (calm, not a strike)
POSES.HealingSpring = {
	charge = {
		{ 0, {} },
		{
			1,
			crouch(1.0, {
				R = S(45, -10, 10),
				RE = S(22),
				RW = S(50),
				L = S(45, 10, -10),
				LE = S(22),
				LW = S(50),
				W = S(-30),
				N = S(10),
			}),
		},
	},
	release = {
		{
			0.08,
			crouch(0.5, {
				R = S(110, -30, 40),
				RE = S(25),
				RW = S(-30),
				L = S(110, 30, -40),
				LE = S(25),
				LW = S(-30),
				W = S(5),
				N = S(-12),
			}),
		},
		{
			0.5,
			crouch(0.35, {
				R = S(100, -28, 38),
				RE = S(28),
				RW = S(-25),
				L = S(100, 28, -38),
				LE = S(28),
				LW = S(-25),
				W = S(3),
				N = S(-8),
			}),
		},
		{ 1.0, {} },
	},
}
-- Eclipse (both hands): both hands raised high overhead holding a dark sun between them, head tipped back; on the
-- release both arms drive forward and down at the spot in a lunge
POSES.Eclipse = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{
				R = S(150, -20, 10),
				RE = S(50),
				RW = S(-20),
				L = S(150, 20, -10),
				LE = S(50),
				LW = S(-20),
				W = S(12),
				N = S(-28),
			},
		},
		{
			1,
			{
				Root = Down(-0.05),
				R = S(170, -25, 5),
				RE = S(55),
				RW = S(-25),
				L = S(170, 25, -5),
				LE = S(55),
				LW = S(-25),
				W = S(16),
				N = S(-36),
			},
		},
	},
	release = {
		{
			0.07,
			lunge(0.75, {
				R = S(95, -15, 5),
				RE = S(5),
				RW = S(20),
				L = S(95, 15, -5),
				LE = S(5),
				LW = S(20),
				W = S(-22),
				N = S(-6),
			}),
		},
		{
			0.45,
			lunge(
				0.55,
				{ R = S(88, -12, 5), RE = S(10), RW = S(15), L = S(88, 12, -5), LE = S(10), LW = S(15), W = S(-15) }
			),
		},
		{ 1.0, {} },
	},
}
-- ===== Rare: Frost Reactions (Phase E wave 2) =====
-- Crystal Shock (right palm): the open palm held up in front of the chest, a quartz cluster growing on it, the
-- left hand gripping the right wrist against the current, head bent to it; then a low sidearm fling at the spot
POSES.CrystalShock = {
	charge = {
		{ 0, {} },
		{
			0.4,
			{ R = S(62, 25, 10), RE = S(85), RW = S(-55), L = S(55, -45, -5), LE = S(95), W = S(4, 12), N = S(18) },
		},
		{
			1,
			{
				R = S(58, 30, 18),
				RE = S(95),
				RW = S(-62),
				L = S(52, -50, -5),
				LE = S(100),
				W = S(6, 22),
				N = S(22, 10),
			},
		},
	},
	release = {
		{
			0.05,
			lunge(
				0.55,
				{ R = S(78, -18, 22), RE = S(5), RW = S(25), L = S(20, 0, -40), LE = S(30), W = S(-12, -20), N = S(2) }
			),
		},
		{
			0.3,
			lunge(0.45, { R = S(72, -15, 20), RE = S(10), RW = S(18), L = S(18, 0, -38), LE = S(30), W = S(-8, -16) }),
		},
		{ 0.8, {} },
	},
}
-- Blizzard (both hands): the arms sweep up wide and the hands whirl the storm round overhead, chest arched back;
-- on the release both arms are flung forward and down at the spot with a lunge
POSES.Blizzard = {
	charge = {
		{ 0, {} },
		{
			0.35,
			{
				R = S(120, -10, 55),
				RE = S(25),
				RW = S(-20),
				L = S(120, 10, -55),
				LE = S(25),
				LW = S(-20),
				W = S(8, 10),
				N = S(-20),
			},
		},
		{
			0.7,
			{
				R = S(165, -20, 15),
				RE = S(45),
				RW = S(-25),
				L = S(165, 20, -15),
				LE = S(45),
				LW = S(-25),
				W = S(12, -10),
				N = S(-32),
			},
		},
		{
			1,
			{
				R = S(172, -15, 10),
				RE = S(40),
				RW = S(-25),
				L = S(172, 15, -10),
				LE = S(40),
				LW = S(-25),
				W = S(14, 6),
				N = S(-34),
			},
		},
	},
	release = {
		{
			0.06,
			lunge(0.7, {
				R = S(92, -12, 8),
				RE = S(4),
				RW = S(25),
				L = S(92, 12, -8),
				LE = S(4),
				LW = S(25),
				W = S(-24),
				N = S(-4),
			}),
		},
		{
			0.4,
			lunge(
				0.55,
				{ R = S(85, -10, 8), RE = S(10), RW = S(18), L = S(85, 10, -8), LE = S(10), LW = S(18), W = S(-16) }
			),
		},
		{ 0.95, {} },
	},
}
-- Glacier (ground): the wizard drops into a deep squat and slams both palms flat on the ground in front (frost
-- spreads from them), head up at the spot; on the release both arms heave up high as the body springs up, chest
-- thrown back (the ice answers at the spot)
POSES.Glacier = {
	charge = {
		{ 0, {} },
		{
			0.4,
			crouch(0.9, {
				R = S(40, 15, -5),
				RE = S(10),
				RW = S(-60),
				L = S(40, -15, 5),
				LE = S(10),
				LW = S(-60),
				W = S(-40),
				N = S(25),
			}),
		},
		{
			1,
			crouch(1.05, {
				R = S(32, 18, -6),
				RE = S(0),
				RW = S(-75),
				L = S(32, -18, 6),
				LE = S(0),
				LW = S(-75),
				W = S(-46),
				N = S(30),
			}),
		},
	},
	release = {
		{
			0.06,
			{
				R = S(160, -10, 20),
				RE = S(15),
				RW = S(-30),
				L = S(160, 10, -20),
				LE = S(15),
				LW = S(-30),
				W = S(14),
				N = S(-14),
			},
		},
		{
			0.4,
			{
				R = S(150, -8, 22),
				RE = S(20),
				RW = S(-25),
				L = S(150, 8, -22),
				LE = S(20),
				LW = S(-25),
				W = S(10),
				N = S(-10),
			},
		},
		{ 0.95, {} },
	},
}
-- Freeze (both hands, pose "FreezeBlock"): the hands cupped round a ball of water in front of the chest, elbows
-- out, the body coiled down a little; on the release both arms thrust straight out at the target with a lunge
POSES.FreezeBlock = {
	charge = {
		{ 0, {} },
		{
			0.45,
			crouch(0.3, {
				R = S(60, 40, 25),
				RE = S(75),
				RW = S(-10),
				L = S(60, -40, -25),
				LE = S(75),
				LW = S(-10),
				W = S(-6),
				N = S(8),
			}),
		},
		{
			1,
			crouch(0.4, {
				R = S(55, 48, 30),
				RE = S(85),
				RW = S(-12),
				L = S(55, -48, -30),
				LE = S(85),
				LW = S(-12),
				W = S(-8),
				N = S(10),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(0.65, {
				R = S(92, 8, 0),
				RE = S(0),
				RW = S(-35),
				L = S(92, -8, 0),
				LE = S(0),
				LW = S(-35),
				W = S(-14),
				N = S(-2),
			}),
		},
		{
			0.35,
			lunge(
				0.5,
				{ R = S(88, 6, 0), RE = S(8), RW = S(-28), L = S(88, -6, 0), LE = S(8), LW = S(-28), W = S(-10) }
			),
		},
		{ 0.85, {} },
	},
}
-- Frostbite (both hands): the hands cupped together at the mouth, head bowed into them, shoulders hunched (the cold
-- breath gathers); on the release the body leans in and both hands open out forward and low as the breath is blown
POSES.Frostbite = {
	charge = {
		{ 0, {} },
		{
			0.45,
			{
				R = S(95, 45, 0),
				RE = S(115),
				RW = S(-15),
				L = S(95, -45, 0),
				LE = S(115),
				LW = S(-15),
				W = S(-6),
				N = S(22),
			},
		},
		{
			1,
			{
				R = S(100, 50, 0),
				RE = S(125),
				RW = S(-20),
				L = S(100, -50, 0),
				LE = S(125),
				LW = S(-20),
				W = S(-10),
				N = S(28),
			},
		},
	},
	release = {
		{
			0.06,
			lunge(0.5, {
				R = S(70, -10, 22),
				RE = S(10),
				RW = S(-40),
				L = S(70, 10, -22),
				LE = S(10),
				LW = S(-40),
				W = S(-20),
				N = S(-6),
			}),
		},
		{
			0.45,
			lunge(
				0.4,
				{ R = S(62, -8, 22), RE = S(15), RW = S(-30), L = S(62, 8, -22), LE = S(15), LW = S(-30), W = S(-14) }
			),
		},
		{ 0.95, {} },
	},
}
-- Prism (right palm): the palm turned up at shoulder height, a crystal growing on it, the left hand open beside it
-- shading it, eyes on it; on the release the arm snaps straight out and the fingers flick the crystal forward
POSES.Prism = {
	charge = {
		{ 0, {} },
		{
			0.4,
			{
				R = S(70, 15, 25),
				RE = S(70),
				RW = S(-60),
				L = S(60, -30, -10),
				LE = S(70),
				LW = S(-20),
				W = S(2, 10),
				N = S(14),
			},
		},
		{
			1,
			{
				R = S(75, 20, 30),
				RE = S(80),
				RW = S(-68),
				L = S(62, -35, -10),
				LE = S(75),
				LW = S(-25),
				W = S(4, 16),
				N = S(18, 8),
			},
		},
	},
	release = {
		{ 0.05, { R = S(95, -4, 6), RE = S(0), RW = S(-25), L = S(25, 0, -35), LE = S(30), W = S(-4, -10), N = S(0) } },
		{ 0.12, { R = S(92, -4, 6), RE = S(2), RW = S(15), L = S(25, 0, -35), LE = S(30), W = S(-4, -10) } },
		{ 0.5, { R = S(88, -2, 6), RE = S(6), RW = S(8), L = S(22, 0, -32), LE = S(28), W = S(-2, -6) } },
		{ 0.9, {} },
	},
}
-- ===== Rare: Fire Reactions (Phase E wave 2; Config Pose = the spell id) =====
-- Steam (both hands): palms facing each other in front of the chest, fire in one, frost in the other, knees soft;
-- on the release both arms thrust forward and up, hurling the steam knot
POSES.Steam = {
	charge = {
		{ 0, {} },
		{
			0.4,
			crouch(0.2, {
				R = S(70, 30),
				RE = S(70),
				RW = S(0, -40),
				L = S(70, -30),
				LE = S(70),
				LW = S(0, 40),
				W = S(4),
				N = S(10),
			}),
		},
		{
			1,
			crouch(0.3, {
				R = S(78, 34),
				RE = S(62),
				RW = S(0, -50),
				L = S(78, -34),
				LE = S(62),
				LW = S(0, 50),
				W = S(8, -6),
				N = S(14),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(
				0.8,
				{ R = S(108, 8), RE = S(0), RW = S(-20), L = S(108, -8), LE = S(0), LW = S(-20), W = S(-12), N = S(-6) }
			),
		},
		{
			0.15,
			lunge(0.85, { R = S(104, 6), RE = S(4), RW = S(-14), L = S(104, -6), LE = S(4), LW = S(-14), W = S(-14) }),
		},
		{ 0.5, lunge(0.4, { R = S(80, 4), RE = S(15), L = S(80, -4), LE = S(15), W = S(-6) }) },
		{ 0.9, {} },
	},
}
-- Plasma (right palm): the ball held low by the hip, arm drawn back and down, chest wound away, left hand aiming;
-- then a rising underarm-to-straight throw, the palm opening at the target
POSES.Plasma = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{
				R = S(-10, -10, 22),
				RE = S(55),
				RW = S(-35),
				W = S(4, -24),
				L = S(70, -8),
				LE = S(20),
				N = S(0, 16),
				LH = S(12),
			},
		},
		{
			1,
			lunge(
				0.3,
				{ R = S(-22, -14, 26), RE = S(62), RW = S(-45), W = S(6, -36), L = S(82, -6), LE = S(12), N = S(0, 24) }
			),
		},
	},
	release = {
		{
			0.05,
			lunge(0.85, {
				R = S(96, 10, 4),
				RE = S(-4),
				RW = S(-20),
				W = S(-10, 20),
				L = S(-20, 0, -18),
				LE = S(40),
				N = S(-4, -10),
			}),
		},
		{
			0.13,
			lunge(0.95, {
				R = S(90, 14, 4),
				RE = S(0),
				RW = S(-8),
				W = S(-13, 24),
				L = S(-26, 0, -20),
				LE = S(45),
				N = S(-4, -12),
			}),
		},
		{ 0.38, lunge(0.5, { R = S(76, 8, 4), RE = S(12), RW = S(4), W = S(-6, 10), L = S(-10, 0, -12), LE = S(25) }) },
		{ 0.7, {} },
	},
}
-- Firestorm (ground, all round): the wizard winds far to one side, arms low and wide, crouched, as the fire whirl
-- wraps them; on the release the body unwinds and both arms fling straight out to the sides, palms out
POSES.Firestorm = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.35, { R = S(20, 0, 45), RE = S(30), L = S(20, 0, -45), LE = S(30), W = S(6, -30), N = S(0, 20) }),
		},
		{
			1,
			crouch(
				0.5,
				{ R = S(25, 10, 55), RE = S(40), L = S(25, -10, -55), LE = S(40), W = S(10, -48), N = S(4, 30) }
			),
		},
	},
	release = {
		{
			0.05,
			{
				Root = Down(-0.1),
				R = S(0, 0, 88),
				RE = S(0),
				RW = S(0, 0, -20),
				L = S(0, 0, -88),
				LE = S(0),
				LW = S(0, 0, 20),
				W = S(-4, 28),
				N = S(-8, -14),
			},
		},
		{ 0.18, { R = S(4, 0, 84), RE = S(4), L = S(4, 0, -84), LE = S(4), W = S(-4, 34), N = S(-6, -16) } },
		{ 0.55, { R = S(6, 0, 50), RE = S(10), L = S(6, 0, -50), LE = S(10), W = S(0, 12) } },
		{ 0.9, {} },
	},
}
-- Lava (both hands): a deep crouch, both hands cupped low beside the right hip as the molten rock wells up between
-- them; on the release a full-body heave, both arms swinging up and forward to lob the glob high
POSES.Lava = {
	charge = {
		{ 0, {} },
		{
			0.45,
			crouch(0.45, {
				R = S(15, 20, 15),
				RE = S(60),
				RW = S(-30),
				L = S(28, 40, -5),
				LE = S(75),
				LW = S(-30),
				W = S(14, -24),
				N = S(14),
			}),
		},
		{
			1,
			crouch(0.65, {
				R = S(10, 24, 20),
				RE = S(70),
				RW = S(-40),
				L = S(25, 46, -5),
				LE = S(85),
				LW = S(-40),
				W = S(20, -32),
				N = S(18),
			}),
		},
	},
	release = {
		{
			0.05,
			{
				Root = Down(-0.15),
				R = S(140, 8),
				RE = S(10),
				RW = S(-30),
				L = S(140, -8),
				LE = S(10),
				LW = S(-30),
				W = S(-14, 8),
				N = S(-16),
			},
		},
		{
			0.16,
			{
				R = S(132, 6),
				RE = S(14),
				RW = S(-20),
				L = S(132, -6),
				LE = S(14),
				LW = S(-20),
				W = S(-12, 8),
				N = S(-12),
			},
		},
		{ 0.5, { R = S(90, 4), RE = S(20), L = S(90, -4), LE = S(20), W = S(-4) } },
		{ 0.9, {} },
	},
}
-- Geyser (ground, at the target): the right palm held flat and low, face down, drawing heat and water up out of the
-- ground, the left hand open at the side; on the release both hands snap up overhead, palms up, calling it out
POSES.Geyser = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(
				0.3,
				{ R = S(55, 10, 10), RE = S(20), RW = S(40), L = S(20, 0, -30), LE = S(25), W = S(8, 8), N = S(14) }
			),
		},
		{
			1,
			crouch(
				0.45,
				{ R = S(48, 8, 12), RE = S(25), RW = S(55), L = S(22, 0, -36), LE = S(30), W = S(12, 10), N = S(18) }
			),
		},
	},
	release = {
		{
			0.05,
			{
				Root = Down(-0.12),
				R = S(160, 0, 18),
				RE = S(10),
				RW = S(-50),
				L = S(160, 0, -18),
				LE = S(10),
				LW = S(-50),
				W = S(-8),
				N = S(-14),
			},
		},
		{
			0.18,
			{
				R = S(155, 0, 20),
				RE = S(14),
				RW = S(-45),
				L = S(155, 0, -20),
				LE = S(14),
				LW = S(-45),
				W = S(-6),
				N = S(-12),
			},
		},
		{ 0.6, { R = S(100, 0, 15), RE = S(20), L = S(100, 0, -15), LE = S(20), W = S(-2) } },
		{ 1, {} },
	},
}
-- Dark Flame (right palm, a stream): the palm drawn back by the shoulder, chest coiled, left hand forward; on the
-- release the right arm drives straight out and the left hand grips the right forearm, bracing it while the
-- black fire pours ("hold"), weight forward
POSES.DarkFlame = {
	charge = {
		{ 0, {} },
		{
			1,
			crouch(0.3, {
				R = S(60, -25, 35),
				RE = S(105),
				RW = S(-30),
				L = S(70, -40),
				LE = S(80),
				W = S(6, -28),
				N = S(0, 16),
			}),
		},
	},
	release = {
		{ 0.06, lunge(0.85, { R = S(94, 6, 4), RE = S(0), RW = S(-20), L = S(82, 38), LE = S(70), W = S(-12, 10) }) },
		{ "hold", lunge(0.95, { R = S(92, 6, 6), RE = S(4), RW = S(-16), L = S(80, 40), LE = S(74), W = S(-14, 8) }) },
		{ 0.25, lunge(0.4, { R = S(78, 4, 6), RE = S(14), L = S(50, 15), LE = S(40), W = S(-6, 4) }) },
		{ 0.6, {} },
	},
}
-- Solar Flare (chest, all round): the wizard curls in, arms crossed over the chest round the little sun, head down;
-- on the release the arms fling open wide and up, chest out, head thrown back as the sun bursts
POSES.SolarFlare = {
	charge = {
		{ 0, {} },
		{ 0.5, crouch(0.45, { R = S(85, 50), RE = S(110), L = S(85, -50), LE = S(110), W = S(16), N = S(18) }) },
		{ 1, crouch(0.65, { R = S(88, 62), RE = S(125), L = S(88, -62), LE = S(125), W = S(22), N = S(24) }) },
	},
	release = {
		{
			0.05,
			{
				Root = Down(-0.2),
				R = S(125, -35, 55),
				RE = S(0),
				RW = S(-30),
				L = S(125, 35, -55),
				LE = S(0),
				LW = S(-30),
				W = S(-20),
				N = S(-24),
			},
		},
		{
			0.2,
			{
				R = S(120, -32, 52),
				RE = S(4),
				RW = S(-25),
				L = S(120, 32, -52),
				LE = S(4),
				LW = S(-25),
				W = S(-18),
				N = S(-20),
			},
		},
		{ 0.65, { R = S(60, -10, 30), RE = S(10), L = S(60, 10, -30), LE = S(10), W = S(-4) } },
		{ 1.05, {} },
	},
}
-- ===== Rare: Techniques 8-14 (Phase E wave 2, cast in Arcane; Config Pose = the spell id) =====
-- Fissure (Source Ground): the right fist raised high over the head, body coiling down into a crouch; then the fist
-- is driven into the floor in front, the body folded over it, and the crack runs from there
POSES.Fissure = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.4, { R = S(170, 10, 10), RE = S(40), L = S(40, 0, -30), LE = S(30), W = S(10, -15), N = S(5) }),
		},
		{
			1,
			crouch(0.6, { R = S(180, 15, 5), RE = S(55), L = S(50, 0, -35), LE = S(40), W = S(14, -20), N = S(8) }),
		},
	},
	release = {
		{
			0.05,
			crouch(1.1, { R = S(55, 0, 5), RE = S(0), L = S(20, 0, -40), LE = S(20), W = S(-45, 10), N = S(-15) }),
		},
		{
			0.15,
			crouch(1.15, { R = S(52, 0, 5), RE = S(0), L = S(18, 0, -40), LE = S(20), W = S(-48, 12), N = S(-16) }),
		},
		{ 0.5, crouch(0.9, { R = S(50, 0, 5), RE = S(5), L = S(20, 0, -35), LE = S(20), W = S(-38), N = S(-10) }) },
		{ 0.95, {} },
	},
}
-- Bounce Bomb (Source RightHand): an underhand bowl. The bomb hand swings back low past the hip, chest turned away,
-- left arm forward for balance, weight on the front leg; then the arm swings through and up, letting go low
POSES.BounceBomb = {
	charge = {
		{ 0, {} },
		{
			0.5,
			lunge(0.4, {
				R = S(-30, 0, 15),
				RE = S(20),
				RW = S(-20),
				L = S(45, 0, -20),
				LE = S(20),
				W = S(-10, -25),
				N = S(0, 15),
			}),
		},
		{
			1,
			lunge(0.6, {
				R = S(-50, 0, 18),
				RE = S(15),
				RW = S(-30),
				L = S(60, 0, -25),
				LE = S(25),
				W = S(-15, -35),
				N = S(0, 22),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(
				0.7,
				{ R = S(70, 0, 8), RE = S(10), RW = S(20), L = S(10, 0, -30), LE = S(20), W = S(-10, 15), N = S(0, -5) }
			),
		},
		{ 0.15, lunge(0.6, { R = S(95, 0, 8), RE = S(5), RW = S(25), L = S(0, 0, -30), LE = S(15), W = S(-6, 20) }) },
		{ 0.5, lunge(0.3, { R = S(80, 0, 8), RE = S(10), L = S(10, 0, -25), LE = S(15), W = S(-3, 10) }) },
		{ 0.95, {} },
	},
}
-- Fortress (Source Ground): a low crouch with both palms pressed down and out over the floor; then the body rises
-- up onto its toes as both arms sweep up and out, palms up, lifting the walls out of the ground
POSES.Fortress = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(
				0.6,
				{ R = S(40, 0, 45), RE = S(20), RW = S(30), L = S(40, 0, -45), LE = S(20), W = S(-15), N = S(-5) }
			),
		},
		{
			1,
			crouch(
				0.9,
				{ R = S(30, 0, 55), RE = S(15), RW = S(40), L = S(30, 0, -55), LE = S(15), W = S(-22), N = S(-8) }
			),
		},
	},
	release = {
		{
			0.05,
			{
				Root = Down(-0.2),
				R = S(140, 0, 70),
				RE = S(10),
				RW = S(-30),
				L = S(140, 0, -70),
				LE = S(10),
				W = S(8),
				N = S(10),
			},
		},
		{
			0.15,
			{
				Root = Down(-0.25),
				R = S(150, 0, 75),
				RE = S(8),
				RW = S(-35),
				L = S(150, 0, -75),
				LE = S(8),
				W = S(10),
				N = S(12),
			},
		},
		{ 0.6, { R = S(120, 0, 65), RE = S(15), L = S(120, 0, -65), LE = S(15), W = S(4) } },
		{ 1.0, {} },
	},
}
-- Leap Slam (Source Ground): a deep crouch with both arms swung back (a diver's start); in the air the arms throw up
-- over the head and the legs tuck, both fists come together overhead, and on landing (0.75 s, Config LeapTime)
-- they hammer down into a deep crouch
POSES.LeapSlam = {
	charge = {
		{ 0, {} },
		{ 0.6, crouch(0.8, { R = S(-40, 0, 15), RE = S(20), L = S(-40, 0, -15), LE = S(20), W = S(-30), N = S(15) }) },
		{ 1, crouch(1.0, { R = S(-55, 0, 18), RE = S(15), L = S(-55, 0, -18), LE = S(15), W = S(-38), N = S(20) }) },
	},
	release = {
		{
			0.05,
			{
				R = S(170, 0, -10),
				RE = S(10),
				L = S(170, 0, 10),
				LE = S(10),
				W = S(10),
				N = S(10),
				RH = S(30),
				RK = S(-60),
				LH = S(10),
				LK = S(-30),
			},
		},
		{
			0.35,
			{
				R = S(175, 20, -10),
				RE = S(40),
				L = S(175, -20, 10),
				LE = S(40),
				W = S(18),
				N = S(12),
				RH = S(80),
				RK = S(-110),
				LH = S(80),
				LK = S(-110),
			},
		},
		{
			0.7,
			{
				R = S(170, 25, -10),
				RE = S(30),
				RW = S(-20),
				L = S(170, -25, 10),
				LE = S(30),
				W = S(20),
				N = S(14),
				RH = S(40),
				RK = S(-50),
				LH = S(40),
				LK = S(-50),
			},
		},
		{ 0.8, crouch(1.1, { R = S(30, 25, -10), RE = S(5), L = S(30, -25, 10), LE = S(5), W = S(-38), N = S(-12) }) },
		{ 1.25, crouch(0.8, { R = S(25, 20, -10), L = S(25, -20, 10), W = S(-30) }) },
		{ 1.7, {} },
	},
}
-- Crush (Source BothHands): both arms reach out wide, palms open, as if gathering everyone in; on the release the
-- fists yank back to the chest (the pull, 0.45 s, Config Pull.Time), rise over the head and hammer the ground
POSES.Crush = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{
				Root = Down(0.2),
				R = S(85, -15, 40),
				RE = S(10),
				RW = S(-10),
				L = S(85, 15, -40),
				LE = S(10),
				W = S(-6),
				N = S(-3),
			},
		},
		{
			1,
			lunge(
				0.3,
				{ R = S(90, -25, 45), RE = S(5), RW = S(-15), L = S(90, 25, -45), LE = S(5), W = S(-10), N = S(-5) }
			),
		},
	},
	release = {
		{ 0.05, lunge(0.4, { R = S(70, 20, 10), RE = S(110), L = S(70, -20, -10), LE = S(110), W = S(8), N = S(3) }) },
		{ 0.4, lunge(0.3, { R = S(165, 20, -5), RE = S(40), L = S(165, -20, 5), LE = S(40), W = S(14), N = S(10) }) },
		{
			0.5,
			crouch(
				1.1,
				{ R = S(30, 20, -10), RE = S(5), RW = S(30), L = S(30, -20, 10), LE = S(5), W = S(-38), N = S(-12) }
			),
		},
		{ 0.85, crouch(0.8, { R = S(25, 15, -10), L = S(25, -15, 10), W = S(-30) }) },
		{ 1.3, {} },
	},
}
-- Ram (Source Feet): a sprinter's crouch, the chest turned side-on with the right shoulder leading,
-- both forearms tucked in front of the chest; the body charges shoulder-first (0.4 s, Config DashTime), then plants
-- both fists down into the end slam
POSES.Ram = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(
				0.5,
				{ R = S(30, 0, 20), RE = S(60), L = S(-20, 0, -15), LE = S(50), W = S(-25, 35), N = S(5, -30) }
			),
		},
		{
			1,
			crouch(
				0.7,
				{ R = S(35, 0, 25), RE = S(70), L = S(-30, 0, -15), LE = S(60), W = S(-32, 45), N = S(8, -38) }
			),
		},
	},
	release = {
		{
			0.05,
			lunge(
				0.7,
				{ R = S(40, 0, 30), RE = S(80), L = S(-35, 0, -15), LE = S(70), W = S(-35, 50), N = S(10, -40) }
			),
		},
		{
			0.4,
			lunge(
				0.6,
				{ R = S(40, 0, 30), RE = S(80), L = S(-35, 0, -15), LE = S(70), W = S(-35, 48), N = S(10, -40) }
			),
		},
		{
			0.5,
			crouch(
				1,
				{ R = S(60, 0, 10), RE = S(10), RW = S(20), L = S(60, 0, -10), LE = S(10), W = S(-35), N = S(-10) }
			),
		},
		{ 0.85, crouch(0.7, { R = S(50, 0, 10), L = S(50, 0, -10), W = S(-25) }) },
		{ 1.25, {} },
	},
}
-- Laser Orb (Source RightHand): the right palm turned up at chest height while the crystal grows in it, the left
-- hand cupped under; then the palm pushes forward and up, sending the orb out
POSES.LaserOrb = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{ R = S(60, 0, 25), RE = S(70), RW = S(-40), L = S(30, 0, -20), LE = S(40), W = S(4, -15), N = S(0, 8) },
		},
		{
			1,
			{ R = S(70, 0, 20), RE = S(80), RW = S(-55), L = S(40, 0, -25), LE = S(50), W = S(6, -20), N = S(0, 12) },
		},
	},
	release = {
		{
			0.05,
			lunge(
				0.3,
				{ R = S(95, 0, 5), RE = S(5), RW = S(-60), L = S(25, 0, -30), LE = S(25), W = S(-6, 15), N = S(0, -6) }
			),
		},
		{ 0.15, lunge(0.3, { R = S(98, 0, 5), RE = S(0), RW = S(-65), L = S(20, 0, -30), LE = S(20), W = S(-6, 18) }) },
		{ 0.5, { R = S(85, 0, 8), RE = S(10), RW = S(-40), L = S(20, 0, -25), LE = S(15), W = S(-3, 8) } },
		{ 0.95, {} },
	},
}

-- ===== Rare: Techniques 1-7 (Phase E wave 2; picked by each spell's Config Pose) =====
-- Mortar (Source BothHands): a heavy two-handed heave. Both hands cupped low at the belly while the shell condenses,
-- then raised behind the head, back arched; the arms throw it up and forward, up onto the toes, then settle
POSES.Mortar = {
	charge = {
		{ 0, {} },
		{
			0.45,
			crouch(0.5, { R = S(20, 25, 10), RE = S(70), L = S(20, -25, -10), LE = S(70), W = S(-15), N = S(-10) }),
		},
		{
			1,
			crouch(0.3, { R = S(150, 15, 5), RE = S(60), L = S(150, -15, -5), LE = S(60), W = S(12), N = S(10) }),
		},
	},
	release = {
		{
			0.05,
			{
				R = S(130, 15, 0),
				RE = S(10),
				L = S(130, -15, 0),
				LE = S(10),
				W = S(-12),
				N = S(-5),
				RH = S(-5),
				LH = S(-5),
			},
		},
		{ 0.2, { R = S(110, 12), RE = S(15), L = S(110, -12), LE = S(15), W = S(-8) } },
		{ 0.55, { R = S(60, 8), RE = S(20), L = S(60, -8), LE = S(20), W = S(-3) } },
		{ 0.95, {} },
	},
}
-- Rapid Fire (Source BothHands; owner 2026-12-10: no gun, out of the hands): both hands cocked back at the ribs,
-- palms forward, a slight crouch while the energy builds in them; then the arms pump: one straight palm thrust per
-- bolt (right, left, right...; timed from Config Burst), the other hand snapping back to the ribs, the chest
-- twisting with each strike and the head staying on the target
local function rapidThrust(right: boolean)
	local out = { S(90, if right then 12 else -12, 0), S(4), S(-55) }
	local back = { S(25, 0, if right then -15 else 15), S(115), S(-40) }
	local r = if right then out else back
	local l = if right then back else out
	return lunge(0.3, {
		R = r[1],
		RE = r[2],
		RW = r[3],
		L = l[1],
		LE = l[2],
		LW = l[3],
		W = S(-6, if right then 16 else -16),
		N = S(0, if right then -10 else 10),
	})
end
POSES.RapidFire = (function()
	local cocked = crouch(0.15, {
		R = S(30, 0, 18),
		RE = S(115),
		RW = S(-50),
		L = S(30, 0, -18),
		LE = S(115),
		LW = S(-50),
		W = S(4),
	})
	local spell = Config.Spells.List.RapidFire
	local burst = spell and spell.Burst or { Count = 8, Gap = 0.09 }
	local release = {}
	for i = 1, burst.Count do
		table.insert(release, { 0.05 + (i - 1) * burst.Gap, rapidThrust(i % 2 == 1) })
	end
	local last = 0.05 + (burst.Count - 1) * burst.Gap
	table.insert(
		release,
		{ last + 0.2, lunge(0.15, { R = S(60, 0, 10), RE = S(30), L = S(60, 0, -10), LE = S(30), W = S(-2) }) }
	)
	table.insert(release, { last + 0.5, {} })
	return {
		charge = {
			{ 0, {} },
			{ 0.6, cocked },
			{ 1, cocked },
		},
		release = release,
	}
end)()
-- Cluster Bomb (Source RightHand): the right palm turned up at the chest, the left hand cupped over it while the
-- bomblets gather; then a two-step push throw, the palm driving forward and up, the left hand pulled back
POSES.ClusterBomb = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{ R = S(55, 0, 20), RE = S(85), RW = S(-45), L = S(55, 10, -15), LE = S(100), W = S(4, -10), N = S(-8) },
		},
		{
			1,
			{
				R = S(60, -10, 20),
				RE = S(95),
				RW = S(-55),
				L = S(60, 15, -15),
				LE = S(105),
				W = S(6, -22),
				N = S(-5, 10),
			},
		},
	},
	release = {
		{
			0.05,
			lunge(
				0.45,
				{ R = S(100, 0, 5), RE = S(5), RW = S(-50), L = S(25, 0, -35), LE = S(30), W = S(-8, 18), N = S(0, -6) }
			),
		},
		{
			0.18,
			lunge(0.4, { R = S(105, 0, 5), RE = S(0), RW = S(-55), L = S(15, 0, -35), LE = S(20), W = S(-8, 20) }),
		},
		{ 0.55, { R = S(80, 0, 8), RE = S(15), RW = S(-30), L = S(20, 0, -25), LE = S(15), W = S(-3, 8) } },
		{ 0.95, {} },
	},
}
-- Turret (Source Ground): a crouch with the right palm planted on the floor, head down, while the tower's rune opens
-- ahead; then the palm sweeps up from the floor (raising the tower) and the body rises, the hand held out to it
POSES.Turret = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(
				0.5,
				{ R = S(40, 0, 10), RE = S(10), RW = S(30), L = S(20, 0, -25), LE = S(20), W = S(-30), N = S(-15) }
			),
		},
		{
			1,
			crouch(
				0.8,
				{ R = S(25, 0, 8), RE = S(5), RW = S(60), L = S(15, 0, -30), LE = S(30), W = S(-40), N = S(-10) }
			),
		},
	},
	release = {
		{
			0.05,
			crouch(
				0.6,
				{ R = S(60, 0, 10), RE = S(20), RW = S(-30), L = S(30, 0, -35), LE = S(20), W = S(-20), N = S(-5) }
			),
		},
		{
			0.25,
			crouch(0.2, { R = S(100, 0, 10), RE = S(30), RW = S(-40), L = S(20, 0, -30), LE = S(20), W = S(-5) }),
		},
		{ 0.7, { R = S(75, 0, 10), RE = S(25), RW = S(-25), L = S(15, 0, -20), LE = S(15) } },
		{ 1.05, {} },
	},
}
-- Volley (Source RightHand): a javelin thrower aiming high: the arm drawn back and up past the ear, the left arm
-- pointing up at the sky, the head tipped back; then the arm whips through upward, letting the darts go high
POSES.Volley = {
	charge = {
		{ 0, {} },
		{
			0.55,
			lunge(0.3, {
				R = S(155, -30, 30),
				RE = S(45),
				RW = S(-30),
				W = S(8, -30),
				L = S(120, 5, -10),
				LE = S(10),
				N = S(-15, 15),
			}),
		},
		{
			1,
			lunge(0.45, {
				R = S(165, -35, 35),
				RE = S(55),
				RW = S(-35),
				W = S(10, -38),
				L = S(130, 8, -10),
				LE = S(5),
				N = S(-20, 20),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(0.6, {
				R = S(140, 10, 10),
				RE = S(5),
				RW = S(20),
				W = S(-5, 20),
				L = S(30, 0, -30),
				LE = S(20),
				N = S(-12, -5),
			}),
		},
		{
			0.2,
			lunge(0.55, { R = S(130, 12, 10), RE = S(8), RW = S(25), W = S(-6, 22), L = S(20, 0, -30), N = S(-10) }),
		},
		{ 0.6, { R = S(80, 0, 10), RE = S(15), W = S(-2, 8), L = S(20, 0, -20), LE = S(15) } },
		{ 1.0, {} },
	},
}
-- Harpoon (Source RightHand): a spear thrower: the arm cocked back high over the shoulder, the chest turned away,
-- the left arm pointing at the target; a flat, hard throw with the whole body; then both hands haul back on the
-- cable while the catch is reeled in
POSES.Harpoon = {
	charge = {
		{ 0, {} },
		{
			0.6,
			lunge(0.4, {
				R = S(165, -20, 35),
				RE = S(70),
				RW = S(-20),
				W = S(5, -40),
				L = S(90, 15, -5),
				LE = S(5),
				N = S(0, 25),
			}),
		},
		{
			1,
			lunge(0.55, {
				R = S(170, -25, 40),
				RE = S(80),
				RW = S(-25),
				W = S(8, -48),
				L = S(92, 18, -5),
				LE = S(0),
				N = S(0, 30),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(0.75, {
				R = S(95, 10, 5),
				RE = S(0),
				RW = S(10),
				W = S(-12, 25),
				L = S(20, 0, -40),
				LE = S(30),
				N = S(0, -10),
			}),
		},
		{ 0.15, lunge(0.7, { R = S(88, 15, 5), RE = S(5), RW = S(5), W = S(-14, 28), L = S(10, 0, -40), LE = S(25) }) },
		{
			0.6,
			lunge(
				0.35,
				{ R = S(75, 5, 10), RE = S(55), RW = S(-10), W = S(4, 12), L = S(70, 35, 0), LE = S(70), N = S(0, 5) }
			),
		},
		{ 1.1, {} },
	},
}
-- Comet (Source Feet): a deep crouch, fists drawn back at the hips, head down; then the body launches flat forward
-- like a thrown spear, arms swept back along the sides, legs trailing; it lands in a low crouch with arms out
POSES.Comet = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.7, { R = S(-30, 0, 10), RE = S(60), L = S(-30, 0, -10), LE = S(60), W = S(-25), N = S(-15) }),
		},
		{
			1,
			crouch(0.9, { R = S(-45, 0, 12), RE = S(70), L = S(-45, 0, -12), LE = S(70), W = S(-35), N = S(15) }),
		},
	},
	release = {
		{
			0.05,
			{
				Root = S(-35),
				R = S(-60, 0, 15),
				RE = S(5),
				L = S(-60, 0, -15),
				LE = S(5),
				W = S(-10),
				N = S(25),
				RH = S(-15),
				LH = S(10),
				RK = S(-30),
				LK = S(-10),
			},
		},
		{
			0.33,
			{
				Root = S(-38),
				R = S(-65, 0, 18),
				RE = S(5),
				L = S(-65, 0, -18),
				LE = S(5),
				W = S(-10),
				N = S(28),
				RH = S(-18),
				LH = S(12),
				RK = S(-35),
				LK = S(-12),
			},
		},
		{ 0.5, crouch(0.5, { R = S(35, 0, 35), RE = S(20), L = S(35, 0, -35), LE = S(20), W = S(-18), N = S(-5) }) },
		{ 0.9, {} },
	},
}

-- ===== Rare Techniques 22-28 (Phase E wave 2) =====
-- Rolling Orb (Source Chest): hunched, arms crossed over the chest while the orb's frame closes round the body,
-- then tucked into a ball for the roll (0.55 s, Config DashTime) and opening out at the end
POSES.RollingOrb = {
	charge = {
		{ 0, {} },
		{ 0.5, crouch(0.3, { R = S(75, 40, 0), RE = S(80), L = S(75, -40, 0), LE = S(80), W = S(-15), N = S(-5) }) },
		{ 1, crouch(0.45, { R = S(80, 50, 0), RE = S(95), L = S(80, -50, 0), LE = S(95), W = S(-22), N = S(-8) }) },
	},
	release = {
		{
			0.05,
			crouch(0.8, { R = S(60, 40, 0), RE = S(115), L = S(60, -40, 0), LE = S(115), W = S(-38), N = S(-18) }),
		},
		{
			0.55,
			crouch(0.8, { R = S(60, 40, 0), RE = S(115), L = S(60, -40, 0), LE = S(115), W = S(-36), N = S(-16) }),
		},
		{ 0.75, crouch(0.35, { R = S(50, 0, 40), RE = S(30), L = S(50, 0, -40), LE = S(30), W = S(-10) }) },
		{ 1.05, {} },
	},
}
-- Cage (Source RightHand): the right arm rises overhead, palm up, the head tipped back; the fist thrusts up on the
-- release and holds there while the walls hang, then yanks down as they fall (~0.8 s, Config Warning)
POSES.Cage = {
	charge = {
		{ 0, {} },
		{ 0.5, { R = S(130, 0, 15), RE = S(30), RW = S(-30), L = S(25, 0, -20), LE = S(20), W = S(6), N = S(10) } },
		{ 1, { R = S(155, 0, 10), RE = S(25), RW = S(-40), L = S(20, 0, -25), LE = S(25), W = S(10), N = S(16) } },
	},
	release = {
		{ 0.05, { R = S(178, 0, 5), RE = S(0), RW = S(0), L = S(15, 0, -30), LE = S(20), W = S(12), N = S(20) } },
		{ 0.7, { R = S(176, 0, 5), RE = S(5), L = S(15, 0, -30), LE = S(20), W = S(10), N = S(18) } },
		{ 0.85, crouch(0.4, { R = S(55, 0, 20), RE = S(70), L = S(20, 0, -30), LE = S(30), W = S(-18), N = S(-6) }) },
		{ 1.3, {} },
	},
}
-- Pin (Source RightHand): the right arm draws back, the left hand pressed flat toward the floor; the hook is thrown
-- (lunge), then the right hand yanks back to the hip while the left palm slams down and the wall bursts up
POSES.Pin = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{ R = S(35, -15, 35), RE = S(60), RW = S(-10), L = S(35, 0, -20), LE = S(20), LW = S(30), W = S(4, -20) },
		},
		{
			1,
			{ R = S(30, -20, 45), RE = S(75), RW = S(-15), L = S(40, 0, -20), LE = S(15), LW = S(40), W = S(6, -28) },
		},
	},
	release = {
		{ 0.05, lunge(0.4, { R = S(95, 0, 5), RE = S(0), RW = S(-20), L = S(25, 0, -30), LE = S(20), W = S(-8, 20) }) },
		{ 0.22, lunge(0.4, { R = S(95, 0, 5), RE = S(5), RW = S(-20), L = S(30, 0, -25), LE = S(15), W = S(-8, 18) }) },
		{
			0.32,
			crouch(
				0.45,
				{ R = S(35, 0, 30), RE = S(95), L = S(45, 0, -10), LE = S(5), LW = S(50), W = S(-18), N = S(-5) }
			),
		},
		{ 0.7, crouch(0.35, { R = S(30, 0, 30), RE = S(90), L = S(40, 0, -10), LE = S(5), LW = S(45), W = S(-14) }) },
		{ 1.05, {} },
	},
}
-- Bulldozer (Source Ground): a low wide stance, both palms toward the floor; then both palms shove forward like
-- pushing the wall away, and hold while it drives
POSES.Bulldozer = {
	charge = {
		{ 0, {} },
		{ 0.5, crouch(0.4, { R = S(40, 0, 25), RE = S(25), RW = S(40), L = S(40, 0, -25), LE = S(25), W = S(-20) }) },
		{ 1, crouch(0.6, { R = S(35, 0, 30), RE = S(30), RW = S(50), L = S(35, 0, -30), LE = S(30), W = S(-28) }) },
	},
	release = {
		{
			0.05,
			lunge(
				0.6,
				{ R = S(88, 0, 12), RE = S(0), RW = S(-60), L = S(88, 0, -12), LE = S(0), W = S(-10), N = S(-4) }
			),
		},
		{ 0.5, lunge(0.5, { R = S(85, 0, 12), RE = S(5), RW = S(-55), L = S(85, 0, -12), LE = S(5), W = S(-8) }) },
		{ 0.95, {} },
	},
}
-- Sky Lift (Source RightHand): the right arm reaches forward and up, fingers hooked; on the release the hand
-- closes, then hauls up overhead as the claw lifts (~0.7 s, Config Warning), the head following it up
POSES.SkyLift = {
	charge = {
		{ 0, {} },
		{ 0.5, { R = S(100, 0, 12), RE = S(35), RW = S(25), L = S(30, 0, -25), LE = S(30), W = S(4), N = S(6) } },
		{ 1, { R = S(115, 0, 10), RE = S(25), RW = S(35), L = S(25, 0, -25), LE = S(30), W = S(6), N = S(10) } },
	},
	release = {
		{ 0.05, lunge(0.25, { R = S(105, 0, 8), RE = S(10), RW = S(45), L = S(20, 0, -30), LE = S(25), W = S(-6) }) },
		{ 0.6, { R = S(130, 0, 10), RE = S(55), RW = S(30), L = S(20, 0, -30), LE = S(25), W = S(4), N = S(10) } },
		{ 0.85, { R = S(175, 0, 5), RE = S(35), RW = S(20), L = S(15, 0, -30), LE = S(20), W = S(12), N = S(22) } },
		{ 1.5, {} },
	},
}
-- Bomber Run (Source Feet): a sprinter's crouch with the right hand raised high behind (calling the sky rune), then
-- a low run (0.5 s, Config DashTime) with the hand still up
POSES.BomberRun = {
	charge = {
		{ 0, {} },
		{ 0.5, crouch(0.4, { R = S(140, 0, 30), RE = S(25), L = S(-20, 0, -15), LE = S(50), W = S(-20), N = S(5) }) },
		{ 1, crouch(0.6, { R = S(155, 0, 30), RE = S(15), L = S(-30, 0, -15), LE = S(60), W = S(-28), N = S(8) }) },
	},
	release = {
		{ 0.05, lunge(0.6, { R = S(160, 0, 25), RE = S(10), L = S(-40, 0, -15), LE = S(70), W = S(-30), N = S(10) }) },
		{ 0.5, lunge(0.55, { R = S(158, 0, 25), RE = S(10), L = S(-40, 0, -15), LE = S(70), W = S(-28), N = S(10) }) },
		{ 0.75, lunge(0.25, { R = S(60, 0, 25), RE = S(20), L = S(10, 0, -15), LE = S(30), W = S(-10) }) },
		{ 1.05, {} },
	},
}
-- Grapple (Source RightHand): the right arm draws back with the claw on the palm; a throw (lunge), then the arm
-- stays out straight toward the claw while the body leans into the pull
POSES.Grapple = {
	charge = {
		{ 0, {} },
		{ 0.5, { R = S(25, 0, 45), RE = S(80), RW = S(-10), L = S(40, 0, -20), LE = S(30), W = S(0, -25) } },
		{
			1,
			{ R = S(20, 0, 55), RE = S(95), RW = S(-15), L = S(45, 0, -20), LE = S(30), W = S(2, -32), N = S(0, 10) },
		},
	},
	release = {
		{
			0.05,
			lunge(0.35, { R = S(100, 0, 0), RE = S(0), RW = S(-10), L = S(10, 0, -35), LE = S(20), W = S(-10, 15) }),
		},
		{
			0.3,
			lunge(0.5, { R = S(105, 0, 0), RE = S(8), L = S(-20, 0, -40), LE = S(25), W = S(-25, 10), N = S(5) }),
		},
		{ 0.9, lunge(0.45, { R = S(100, 0, 0), RE = S(10), L = S(-15, 0, -40), LE = S(25), W = S(-20, 8) }) },
		{ 1.2, {} },
	},
}

-- ===== Rare: Techniques 15-21 (Phase E wave 2) =====
-- Laser Gate (Source Ground): crouched, both palms pressed down toward the floor in front (the energy gathers at
-- the feet); on the release both hands sweep up and apart, raising the two pylons out of the ground
POSES.LaserGate = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.4, { R = S(45, -10, 10), RE = S(30), RW = S(40), L = S(45, 10, -10), LE = S(30), W = S(-15) }),
		},
		{
			1,
			crouch(
				0.7,
				{ R = S(35, -15, 15), RE = S(20), RW = S(55), L = S(35, 15, -15), LE = S(20), W = S(-28), N = S(-10) }
			),
		},
	},
	release = {
		{
			0.05,
			crouch(
				0.3,
				{ R = S(75, 25, 45), RE = S(10), RW = S(-20), L = S(75, -25, -45), LE = S(10), W = S(6), N = S(4) }
			),
		},
		{ 0.3, { R = S(80, 25, 50), RE = S(15), RW = S(-25), L = S(80, -25, -50), LE = S(15), W = S(8), N = S(5) } },
		{ 0.75, {} },
	},
}
-- Sky Beam (Source RightHand): the right palm raised straight to the sky, the left hand at the hip, chest up; on the
-- release the arm sweeps down and points at the spot, and holds there while the beam is steered (BeamTime)
POSES.SkyBeam = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{ R = S(150, 0, 10), RE = S(15), RW = S(-30), L = S(-10, 0, -25), LE = S(30), W = S(10, -10), N = S(12) },
		},
		{ 1, { R = S(172, 0, 5), RE = S(5), RW = S(-45), L = S(-15, 0, -30), LE = S(40), W = S(14, -12), N = S(18) } },
	},
	release = {
		{
			0.05,
			lunge(
				0.3,
				{ R = S(115, 0, 5), RE = S(0), RW = S(-10), L = S(-10, 0, -30), LE = S(35), W = S(-6), N = S(-4) }
			),
		},
		{
			"hold",
			lunge(
				0.3,
				{ R = S(105, 0, 5), RE = S(5), RW = S(-5), L = S(15, 0, -35), LE = S(40), W = S(-4), N = S(-6) }
			),
		},
		{ 0.3, { R = S(80, 0, 10), RE = S(15), L = S(10, 0, -25), LE = S(30), W = S(-2) } },
		{ 0.6, {} },
	},
}
-- Tractor Beam (Source BothHands): both hands drawn back to the chest; on the release both palms shoot forward and
-- stay out while it holds, the body leaning back as if hauling a rope; then the hands yank in to the chest
POSES.TractorBeam = {
	charge = {
		{ 0, {} },
		{
			1,
			crouch(
				0.3,
				{ R = S(55, 30, 0), RE = S(100), RW = S(-20), L = S(55, -30, 0), LE = S(100), W = S(8), N = S(-3) }
			),
		},
	},
	release = {
		{ 0.05, lunge(0.6, { R = S(92, 12, 0), RE = S(5), RW = S(-25), L = S(90, -12, 0), LE = S(5), W = S(-10) }) },
		{
			"hold",
			crouch(
				0.35,
				{ R = S(85, 15, 0), RE = S(35), RW = S(-30), L = S(83, -15, 0), LE = S(35), W = S(14), N = S(6) }
			),
		},
		{ 0.15, crouch(0.25, { R = S(60, 25, 0), RE = S(110), L = S(60, -25, 0), LE = S(110), W = S(16), N = S(6) }) },
		{ 0.55, {} },
	},
}
-- Lance (Source RightHand): a fencer's crouch, the right arm drawn back at the hip with the spear head growing from
-- the palm; on the release the arm thrusts straight ahead and the body lunges flat into the dash (DashTime), then
-- straightens
POSES.Lance = {
	charge = {
		{ 0, {} },
		{
			1,
			crouch(0.55, {
				R = S(-25, 0, 15),
				RE = S(80),
				RW = S(-20),
				L = S(50, -20, -15),
				LE = S(20),
				W = S(-15, 30),
				N = S(0, -25),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(1, {
				R = S(90, -5, 0),
				RE = S(0),
				RW = S(0),
				L = S(-30, 0, -20),
				LE = S(15),
				W = S(-28, -10),
				N = S(15, 5),
			}),
		},
		{
			0.35,
			lunge(1, {
				R = S(90, -5, 0),
				RE = S(0),
				RW = S(0),
				L = S(-35, 0, -25),
				LE = S(15),
				W = S(-30, -10),
				N = S(15, 5),
			}),
		},
		{ 0.6, lunge(0.4, { R = S(60, 0, 10), RE = S(20), L = S(-10, 0, -20), LE = S(20), W = S(-10) }) },
		{ 0.95, {} },
	},
}
-- Dome (Source Chest): the arms crossed in front of the chest, curled in, head down; on the release the arms fling
-- wide and up and the chest opens, throwing the bubble out round the body
POSES.Dome = {
	charge = {
		{ 0, {} },
		{
			1,
			crouch(
				0.45,
				{ R = S(70, 45, 0), RE = S(120), RW = S(10), L = S(70, -45, 0), LE = S(120), W = S(-18), N = S(-14) }
			),
		},
	},
	release = {
		{
			0.05,
			{ R = S(110, -20, 70), RE = S(10), RW = S(-20), L = S(110, 20, -70), LE = S(10), W = S(12), N = S(10) },
		},
		{
			0.35,
			{ R = S(100, -20, 65), RE = S(15), RW = S(-15), L = S(100, 20, -65), LE = S(15), W = S(10), N = S(8) },
		},
		{ 0.8, {} },
	},
}
-- Giant Drop (Source BothHands): both arms raised high over the head, leaning back, the orb's charge between the
-- hands; on the release the arms hammer down and forward and the body drops into a crouch, as if pulling the orb
-- out of the sky
POSES.GiantDrop = {
	charge = {
		{ 0, {} },
		{ 0.5, { R = S(150, 15, 15), RE = S(20), L = S(150, -15, -15), LE = S(20), W = S(10), N = S(12) } },
		{ 1, { R = S(170, 20, 10), RE = S(25), RW = S(-20), L = S(170, -20, -10), LE = S(25), W = S(16), N = S(20) } },
	},
	release = {
		{
			0.05,
			crouch(
				0.6,
				{ R = S(70, 15, 5), RE = S(10), RW = S(20), L = S(70, -15, -5), LE = S(10), W = S(-30), N = S(-8) }
			),
		},
		{ 0.4, crouch(0.5, { R = S(60, 15, 5), RE = S(15), L = S(60, -15, -5), LE = S(15), W = S(-26), N = S(-5) }) },
		{ 0.9, {} },
	},
}
-- Vortex (Source RightHand): the right palm held out to the side, wrist turning as the spiral whirls over it, the
-- left hand guarding; on the release the palm pushes forward and the wrist twists, throwing the orb out
POSES.Vortex = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{ R = S(70, -30, 30), RE = S(50), RW = S(-50), L = S(40, 0, -20), LE = S(60), W = S(4, -20), N = S(0, 10) },
		},
		{
			1,
			{ R = S(75, -35, 35), RE = S(60), RW = S(-60), L = S(45, 0, -25), LE = S(70), W = S(6, -26), N = S(0, 14) },
		},
	},
	release = {
		{
			0.05,
			lunge(0.4, {
				R = S(92, 5, 0),
				RE = S(5),
				RW = S(-50, 40),
				L = S(30, 0, -25),
				LE = S(40),
				W = S(-6, 14),
				N = S(0, -6),
			}),
		},
		{
			0.2,
			lunge(0.35, { R = S(95, 5, 0), RE = S(5), RW = S(-55, 70), L = S(25, 0, -25), LE = S(35), W = S(-6, 16) }),
		},
		{ 0.6, { R = S(80, 0, 8), RE = S(15), RW = S(-30), L = S(20, 0, -20), LE = S(20), W = S(-2, 6) } },
		{ 1, {} },
	},
}

-- ===== Rare: Lightning / Wind Reactions (Phase E wave 2; picked by each spell's Config Pose) =====

-- Storm: both hands rise to summon the cloud, then are flung up overhead (the cloud forms above)
POSES.Storm = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{ R = S(110, -20, 25), RE = S(40), RW = S(-40), L = S(110, 20, -25), LE = S(40), W = S(8), N = S(-10) },
		},
		{ 1, { R = S(125, -25, 30), RE = S(45), RW = S(-50), L = S(125, 25, -30), LE = S(45), W = S(12), N = S(-16) } },
	},
	release = {
		{
			0.05,
			{ R = S(172, -10, 15), RE = S(5), RW = S(-20), L = S(172, 10, -15), LE = S(5), W = S(14), N = S(-22) },
		},
		{
			0.35,
			{ R = S(165, -10, 15), RE = S(10), RW = S(-20), L = S(165, 10, -15), LE = S(10), W = S(12), N = S(-18) },
		},
		{ 0.75, { R = S(70, 0, 15), RE = S(25), L = S(70, 0, -15), LE = S(25), W = S(4) } },
		{ 1.1, {} },
	},
}

-- Magnet: both hands held apart in front of the chest, fingers clawed, pulling inward; then a two-handed throw
POSES.Magnet = {
	charge = {
		{ 0, {} },
		{ 0.5, { R = S(80, -18, 10), RE = S(45), RW = S(30), L = S(80, 18, -10), LE = S(45), W = S(6, 0), N = S(-4) } },
		{ 1, { R = S(85, -10, 8), RE = S(60), RW = S(40), L = S(85, 10, -8), LE = S(60), W = S(10, 0), N = S(-6) } },
	},
	release = {
		{
			0.05,
			lunge(
				0.4,
				{ R = S(100, 12, 0), RE = S(5), RW = S(-20), L = S(100, -12, 0), LE = S(5), W = S(-10), N = S(4) }
			),
		},
		{ 0.25, lunge(0.3, { R = S(95, 10, 0), RE = S(10), L = S(95, -10, 0), LE = S(10), W = S(-8) }) },
		{ 0.65, { R = S(50, 0, 10), RE = S(25), L = S(50, 0, -10), LE = S(25), W = S(-2) } },
		{ 1, {} },
	},
}

-- Chain Shock: the right palm held up and back, fingers spread, the left arm out for balance; then a snap forward
POSES.ChainShock = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{ R = S(70, -40, 40), RE = S(70), RW = S(-55), L = S(35, 0, -45), LE = S(20), W = S(4, -22), N = S(0, 12) },
		},
		{
			1,
			{ R = S(75, -48, 45), RE = S(80), RW = S(-65), L = S(40, 0, -50), LE = S(20), W = S(6, -28), N = S(0, 16) },
		},
	},
	release = {
		{
			0.05,
			lunge(
				0.4,
				{ R = S(94, 6, 0), RE = S(4), RW = S(-60), L = S(25, 0, -40), LE = S(30), W = S(-6, 14), N = S(0, -6) }
			),
		},
		{
			0.22,
			lunge(0.35, { R = S(92, 6, 0), RE = S(6), RW = S(-55), L = S(25, 0, -35), LE = S(30), W = S(-5, 12) }),
		},
		{ 0.6, { R = S(60, 0, 10), RE = S(20), RW = S(-20), L = S(15, 0, -20), LE = S(15), W = S(-2, 4) } },
		{ 1, {} },
	},
}

-- Black Thunder: the right arm raised high, palm up, the left hand low and clawed; then the hand drives down
POSES.BlackThunder = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{ R = S(150, -5, 15), RE = S(30), RW = S(-40), L = S(20, 0, -30), LE = S(55), W = S(8, -10), N = S(-12) },
		},
		{
			1,
			{ R = S(168, -5, 12), RE = S(20), RW = S(-50), L = S(25, 0, -35), LE = S(65), W = S(12, -14), N = S(-18) },
		},
	},
	release = {
		{
			0.06,
			crouch(
				0.35,
				{ R = S(55, 10, 5), RE = S(8), RW = S(35), L = S(15, 0, -40), LE = S(40), W = S(-20, 6), N = S(8) }
			),
		},
		{
			0.3,
			crouch(0.3, { R = S(50, 10, 5), RE = S(10), RW = S(35), L = S(15, 0, -40), LE = S(40), W = S(-18, 6) }),
		},
		{ 0.75, { R = S(30, 0, 10), RE = S(20), L = S(10, 0, -20), LE = S(20), W = S(-4) } },
		{ 1.1, {} },
	},
}

-- Laser: side-on, the right arm straight at the target, two fingers pointing, the left hand steadying the wrist
POSES.Laser = {
	charge = {
		{ 0, {} },
		{
			0.4,
			{ R = S(88, 12, 0), RE = S(10), RW = S(-5), L = S(80, -35, 0), LE = S(70), W = S(0, -30), N = S(0, 26) },
		},
		{ 1, { R = S(90, 14, 0), RE = S(0), RW = S(0), L = S(84, -40, 0), LE = S(80), W = S(0, -36), N = S(0, 32) } },
	},
	release = {
		{
			0.04,
			{ R = S(97, 14, 0), RE = S(8), RW = S(-12), L = S(86, -40, 0), LE = S(82), W = S(4, -32), N = S(0, 30) },
		},
		{
			0.3,
			{ R = S(92, 14, 0), RE = S(4), RW = S(-4), L = S(84, -40, 0), LE = S(80), W = S(2, -34), N = S(0, 30) },
		},
		{ 0.7, { R = S(50, 0, 8), RE = S(20), L = S(30, 0, -10), LE = S(30), W = S(0, -10), N = S(0, 8) } },
		{ 1, {} },
	},
}

-- Sandstorm: a wide stance, both hands low and circling each other in front of the hips; then swept out wide
POSES.Sandstorm = {
	charge = {
		{ 0, {} },
		{ 0.35, crouch(0.25, { R = S(45, 30, 10), RE = S(50), L = S(30, -10, -10), LE = S(40), W = S(-8, 14) }) },
		{ 0.7, crouch(0.3, { R = S(30, 10, 10), RE = S(40), L = S(45, -30, -10), LE = S(50), W = S(-8, -14) }) },
		{ 1, crouch(0.32, { R = S(45, 30, 12), RE = S(55), L = S(40, -25, -12), LE = S(55), W = S(-10, 10) }) },
	},
	release = {
		{
			0.05,
			lunge(
				0.45,
				{ R = S(80, -50, 40), RE = S(5), RW = S(-20), L = S(80, 50, -40), LE = S(5), W = S(-8), N = S(4) }
			),
		},
		{ 0.3, lunge(0.4, { R = S(75, -55, 40), RE = S(10), L = S(75, 55, -40), LE = S(10), W = S(-6) }) },
		{ 0.7, { R = S(40, -10, 20), RE = S(20), L = S(40, 10, -20), LE = S(20), W = S(-2) } },
		{ 1, {} },
	},
}

-- Hurricane: both arms circling each other in front of the chest, the body twisting with them; then thrust down
POSES.Hurricane = {
	charge = {
		{ 0, {} },
		{
			0.35,
			{ R = S(85, 35, 10), RE = S(75), RW = S(-20), L = S(60, -15, -10), LE = S(80), W = S(2, 22), N = S(0, -8) },
		},
		{
			0.7,
			{ R = S(60, 15, 10), RE = S(80), RW = S(-20), L = S(85, -35, -10), LE = S(75), W = S(2, -22), N = S(0, 8) },
		},
		{
			1,
			{ R = S(80, 30, 12), RE = S(85), RW = S(-25), L = S(80, -30, -12), LE = S(85), W = S(4, 14), N = S(0, -4) },
		},
	},
	release = {
		{
			0.05,
			lunge(
				0.4,
				{ R = S(62, 12, 5), RE = S(5), RW = S(20), L = S(62, -12, -5), LE = S(5), W = S(-16), N = S(6) }
			),
		},
		{ 0.3, lunge(0.35, { R = S(60, 12, 5), RE = S(8), RW = S(20), L = S(60, -12, -5), LE = S(8), W = S(-14) }) },
		{ 0.7, { R = S(35, 0, 10), RE = S(20), L = S(35, 0, -10), LE = S(20), W = S(-4) } },
		{ 1.05, {} },
	},
}

-- Smoke: a crouch, the right fist drawn up by the ear, the left hand low; then the fist slams down to the ground
POSES.Smoke = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.3, { R = S(120, -20, 30), RE = S(105), RW = S(0), L = S(15, 0, -30), LE = S(30), W = S(4, -12) }),
		},
		{
			1,
			crouch(0.38, { R = S(135, -20, 32), RE = S(115), RW = S(0), L = S(15, 0, -35), LE = S(35), W = S(6, -16) }),
		},
	},
	release = {
		{
			0.05,
			crouch(
				0.75,
				{ R = S(35, 10, 5), RE = S(10), RW = S(0), L = S(10, 0, -40), LE = S(30), W = S(-32, 6), N = S(10) }
			),
		},
		{ 0.35, crouch(0.7, { R = S(35, 10, 5), RE = S(10), L = S(10, 0, -40), LE = S(30), W = S(-30, 6) }) },
		{ 0.8, crouch(0.2, { R = S(20, 0, 10), RE = S(20), L = S(10, 0, -20), LE = S(20), W = S(-6) }) },
		{ 1.15, {} },
	},
}

-- Aurora: the arms cross over the chest gathering light; then flung wide, chest out, head up (the aura unfurls)
POSES.Aurora = {
	charge = {
		{ 0, {} },
		{ 0.5, { R = S(70, 45, 0), RE = S(100), RW = S(10), L = S(70, -45, 0), LE = S(100), W = S(-8), N = S(8) } },
		{ 1, { R = S(78, 55, 0), RE = S(115), RW = S(15), L = S(78, -55, 0), LE = S(115), W = S(-12), N = S(12) } },
	},
	release = {
		{
			0.05,
			{ R = S(100, -60, 45), RE = S(5), RW = S(-25), L = S(100, 60, -45), LE = S(5), W = S(12), N = S(-14) },
		},
		{ 0.4, { R = S(95, -55, 42), RE = S(8), RW = S(-20), L = S(95, 55, -42), LE = S(8), W = S(10), N = S(-10) } },
		{ 0.8, { R = S(40, -10, 20), RE = S(20), L = S(40, 10, -20), LE = S(20), W = S(2) } },
		{ 1.15, {} },
	},
}

-- ===== Epic pilot: Reaction + Form (group 1) =====
-- Plasma Bolt: a javelin throw. The right arm drawn back past the ear (the spindle along the palm), the left hand
-- pointing at the target, weight back; then the arm whips over and forward, the body following through
POSES.PlasmaBolt = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{
				R = S(150, -30, 30),
				RE = S(70),
				RW = S(-30),
				L = S(85, -10, 0),
				LE = S(10),
				W = S(4, -30),
				N = S(0, 20),
			},
		},
		{
			1,
			{ R = S(160, -40, 35), RE = S(85), RW = S(-35), L = S(90, -15, 0), LE = S(5), W = S(6, -40), N = S(0, 26) },
		},
	},
	release = {
		{
			0.05,
			lunge(0.8, {
				R = S(100, 10, 0),
				RE = S(0),
				RW = S(10),
				L = S(20, 0, -45),
				LE = S(40),
				W = S(-14, 22),
				N = S(0, -8),
			}),
		},
		{ 0.2, lunge(0.6, { R = S(80, 15, 0), RE = S(5), RW = S(15), L = S(20, 0, -40), LE = S(35), W = S(-12, 18) }) },
		{ 0.55, { R = S(40, 0, 10), RE = S(20), L = S(10, 0, -20), LE = S(20), W = S(-2, 4) } },
		{ 0.9, {} },
	},
}

-- Steam Orb: the right palm turned up at shoulder height under the swelling ball, the left hand sweeping in from
-- the side beneath it (the frost fed into the fire); then a heavy two-step shove of the ball forward
POSES.SteamOrb = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(
				0.2,
				{ R = S(70, 20, 15), RE = S(60), RW = S(40), L = S(50, -50, -30), LE = S(70), W = S(6, -12), N = S(-6) }
			),
		},
		{
			1,
			crouch(0.3, {
				R = S(80, 25, 18),
				RE = S(70),
				RW = S(45),
				L = S(65, -10, -15),
				LE = S(80),
				W = S(8, -18),
				N = S(-10),
			}),
		},
	},
	release = {
		{
			0.07,
			lunge(
				0.9,
				{ R = S(95, 10, 0), RE = S(5), RW = S(-10), L = S(85, -15, 0), LE = S(15), W = S(-12, 8), N = S(-4) }
			),
		},
		{ 0.25, lunge(0.8, { R = S(90, 10, 0), RE = S(10), RW = S(-5), L = S(75, -15, 0), LE = S(20), W = S(-8, 6) }) },
		{ 0.6, crouch(0.2, { R = S(50, 5, 5), RE = S(25), L = S(40, -5, 0), LE = S(25), W = S(2) }) },
		{ 1, {} },
	},
}

-- Glacier Slam: both fists raised high over the head, the body rising onto the toes; then a deep crouch, both fists
-- driven down into the ground in front of the feet
POSES.GlacierSlam = {
	charge = {
		{ 0, {} },
		{ 0.5, { R = S(160, 20, 10), RE = S(40), RW = S(0), L = S(160, -20, -10), LE = S(40), W = S(10), N = S(-10) } },
		{ 1, { R = S(172, 25, 8), RE = S(55), RW = S(0), L = S(172, -25, -8), LE = S(55), W = S(14), N = S(-14) } },
	},
	release = {
		{
			0.05,
			crouch(
				0.9,
				{ R = S(20, 25, 0), RE = S(5), RW = S(0), L = S(20, -25, 0), LE = S(5), W = S(-40), N = S(14) }
			),
		},
		{ 0.3, crouch(0.85, { R = S(22, 25, 0), RE = S(8), L = S(22, -25, 0), LE = S(8), W = S(-36), N = S(12) }) },
		{ 0.75, crouch(0.3, { R = S(30, 10, 5), RE = S(20), L = S(30, -10, -5), LE = S(20), W = S(-10) }) },
		{ 1.15, {} },
	},
}

-- Chain Shock Beam: the charged water drawn to the palm at the shoulder; then the right arm thrust straight out,
-- palm open, the left hand braced under the right forearm, feet planted against the pull of the beam
POSES.ChainShockBeam = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.25, {
				R = S(70, -40, 40),
				RE = S(75),
				RW = S(-55),
				L = S(45, 30, 0),
				LE = S(70),
				W = S(4, -20),
				N = S(0, 10),
			}),
		},
		{
			1,
			crouch(0.35, {
				R = S(75, -45, 45),
				RE = S(85),
				RW = S(-65),
				L = S(55, 35, 0),
				LE = S(80),
				W = S(6, -26),
				N = S(0, 14),
			}),
		},
	},
	release = {
		{ 0.05, lunge(1, { R = S(92, 6, 0), RE = S(0), RW = S(-10), L = S(80, 40, 0), LE = S(60), W = S(-12, 8) }) },
		{
			"hold",
			crouch(0.35, { R = S(90, 6, 0), RE = S(2), RW = S(-8), L = S(78, 42, 0), LE = S(62), W = S(8), N = S(-4) }),
		},
		{ 0.25, crouch(0.2, { R = S(60, 8, 0), RE = S(25), L = S(50, 20, 0), LE = S(40), W = S(4) }) },
		{ 0.5, {} },
	},
}

-- Mud Hook: the right arm drawn low and back, palm open under the forming mud hand, the body coiled and crouched;
-- then an underarm sling forward and up, the left arm swinging back; a short pull back as it catches
POSES.MudHook = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.35, {
				R = S(-25, -10, 15),
				RE = S(30),
				RW = S(30),
				L = S(45, 0, -20),
				LE = S(40),
				W = S(-10, -25),
				N = S(0, 15),
			}),
		},
		{
			1,
			crouch(0.45, {
				R = S(-35, -15, 18),
				RE = S(25),
				RW = S(35),
				L = S(55, 0, -25),
				LE = S(35),
				W = S(-14, -32),
				N = S(0, 20),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(0.8, {
				R = S(100, 10, 0),
				RE = S(5),
				RW = S(-15),
				L = S(-20, 0, -30),
				LE = S(20),
				W = S(-8, 20),
				N = S(0, -6),
			}),
		},
		{
			0.2,
			lunge(0.6, { R = S(95, 10, 0), RE = S(10), RW = S(-10), L = S(-15, 0, -25), LE = S(20), W = S(-6, 16) }),
		},
		{
			0.45,
			crouch(
				0.3,
				{ R = S(70, 5, 5), RE = S(60), RW = S(0), L = S(20, 0, -20), LE = S(30), W = S(8, -6), N = S(-6) }
			),
		},
		{ 0.9, {} },
	},
}

-- ===== Epic pilot: Element techniques 2 (picked by each spell's Config Pose) =====

-- Earth Bulldozer (Source Ground): a deep sumo stance, the right foot stamps while both fists drive down toward the
-- floor (the rampart is torn up); on the release both palms heave forward and up like shoving a mountain, the body
-- leaning into it and holding the push while it ploughs
POSES.EarthBulldozer = {
	charge = {
		{ 0, {} },
		{ 0.45, crouch(0.55, { R = S(30, 0, 35), RE = S(45), RW = S(20), L = S(30, 0, -35), LE = S(45), W = S(-22) }) },
		{
			1,
			crouch(
				0.8,
				{ R = S(15, 0, 30), RE = S(20), RW = S(30), L = S(15, 0, -30), LE = S(20), W = S(-32), N = S(-8) }
			),
		},
	},
	release = {
		{
			0.05,
			lunge(
				0.8,
				{ R = S(100, 0, 14), RE = S(0), RW = S(-65), L = S(100, 0, -14), LE = S(0), W = S(-14), N = S(-2) }
			),
		},
		{ 0.6, lunge(0.6, { R = S(95, 0, 14), RE = S(8), RW = S(-60), L = S(95, 0, -14), LE = S(8), W = S(-10) }) },
		{ 1.1, {} },
	},
}
-- Wind Vortex (Source RightHand): the right palm held up beside the body, wrist circling as the wind winds into a
-- ball over it, the left arm swept back for balance; on the release the arm whips round and hurls it like a discus
POSES.WindVortex = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{ R = S(80, -45, 40), RE = S(60), RW = S(-60), L = S(20, 0, -45), LE = S(30), W = S(4, -30), N = S(0, 15) },
		},
		{
			1,
			{
				R = S(85, -55, 45),
				RE = S(70),
				RW = S(-70, 30),
				L = S(15, 0, -55),
				LE = S(25),
				W = S(6, -40),
				N = S(0, 20),
			},
		},
	},
	release = {
		{
			0.05,
			lunge(0.5, { R = S(95, 15, 0), RE = S(5), RW = S(-40, 60), L = S(30, 0, -40), LE = S(35), W = S(-8, 25) }),
		},
		{
			0.25,
			lunge(0.4, { R = S(92, 10, 0), RE = S(10), RW = S(-45, 80), L = S(25, 0, -35), LE = S(30), W = S(-6, 20) }),
		},
		{ 0.65, { R = S(75, 0, 10), RE = S(20), RW = S(-25), L = S(20, 0, -20), LE = S(20), W = S(-2, 6) } },
		{ 1.05, {} },
	},
}
-- Light Dome (Source Chest): the hands drawn together over the chest round the small sun, head bowed; on the
-- release the arms open wide and up like a sunrise, the chest lifted and the head raised, holding a moment
POSES.LightDome = {
	charge = {
		{ 0, {} },
		{
			1,
			crouch(
				0.35,
				{ R = S(75, 40, 0), RE = S(105), RW = S(-20), L = S(75, -40, 0), LE = S(105), W = S(-12), N = S(-16) }
			),
		},
	},
	release = {
		{
			0.05,
			{ R = S(140, -25, 55), RE = S(10), RW = S(-25), L = S(140, 25, -55), LE = S(10), W = S(14), N = S(16) },
		},
		{
			0.45,
			{ R = S(130, -25, 55), RE = S(15), RW = S(-20), L = S(130, 25, -55), LE = S(15), W = S(12), N = S(12) },
		},
		{ 0.95, {} },
	},
}
-- Fire Lance (Source RightHand): a fencer's crouch, the right arm drawn back at the hip with the lance pointing
-- ahead along it, the left hand forward to aim; on the release a full lunge, the right arm thrust straight out,
-- held through the dash
POSES.FireLance = {
	charge = {
		{ 0, {} },
		{
			1,
			crouch(0.6, {
				R = S(-20, 0, 12),
				RE = S(85),
				RW = S(-15),
				L = S(70, -15, -10),
				LE = S(10),
				W = S(-18, 35),
				N = S(0, -30),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(1, {
				R = S(92, -5, 0),
				RE = S(0),
				RW = S(0),
				L = S(-40, 0, -25),
				LE = S(20),
				W = S(-32, -12),
				N = S(18, 5),
			}),
		},
		{
			0.38,
			lunge(1, {
				R = S(92, -5, 0),
				RE = S(0),
				RW = S(0),
				L = S(-45, 0, -25),
				LE = S(20),
				W = S(-32, -12),
				N = S(18, 5),
			}),
		},
		{ 0.65, lunge(0.4, { R = S(60, 0, 10), RE = S(20), L = S(-10, 0, -20), LE = S(20), W = S(-10) }) },
		{ 1, {} },
	},
}
-- Frost Cage (Source RightHand): the right arm rises overhead, palm up, fingers spread (the cold gathering), the
-- left hand low and open; on the release the hand clenches and drives straight down to the floor, dropping the
-- walls, the body sinking into a crouch
POSES.FrostCage = {
	charge = {
		{ 0, {} },
		{ 0.5, { R = S(140, 0, 15), RE = S(25), RW = S(-35), L = S(20, 0, -30), LE = S(30), W = S(8), N = S(12) } },
		{ 1, { R = S(165, 0, 10), RE = S(15), RW = S(-45), L = S(15, 0, -35), LE = S(35), W = S(12), N = S(20) } },
	},
	release = {
		{ 0.05, { R = S(178, 0, 5), RE = S(0), RW = S(0), L = S(15, 0, -35), LE = S(25), W = S(14), N = S(22) } },
		{ 0.7, { R = S(176, 0, 5), RE = S(5), L = S(15, 0, -35), LE = S(25), W = S(12), N = S(20) } },
		{
			0.85,
			crouch(
				0.55,
				{ R = S(40, 0, 15), RE = S(40), RW = S(30), L = S(25, 0, -30), LE = S(30), W = S(-24), N = S(-10) }
			),
		},
		{ 1.35, {} },
	},
}

-- ===== Epic pilot: Element techniques 1 (picked by each spell's Config Pose) =====
-- Fire Mortar (Source BothHands): both hands cupped low and wide at the belly, knees bent, while the molten rock
-- crusts over between them; then a big heave: it is hauled back over the head, back arched, and thrown up and
-- forward with the whole body, up onto the toes, the arms following through
POSES.FireMortar = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.65, { R = S(25, 30, 15), RE = S(75), L = S(25, -30, -15), LE = S(75), W = S(-20), N = S(-12) }),
		},
		{
			1,
			crouch(0.35, { R = S(160, 15, 8), RE = S(70), L = S(160, -15, -8), LE = S(70), W = S(16), N = S(14) }),
		},
	},
	release = {
		{
			0.05,
			{
				R = S(135, 15, 0),
				RE = S(10),
				L = S(135, -15, 0),
				LE = S(10),
				W = S(-14),
				N = S(-6),
				RH = S(-8),
				LH = S(-8),
			},
		},
		{ 0.22, { R = S(115, 12), RE = S(12), L = S(115, -12), LE = S(12), W = S(-10) } },
		{ 0.6, { R = S(60, 8), RE = S(20), L = S(60, -8), LE = S(20), W = S(-4) } },
		{ 1.0, {} },
	},
}
-- Frost Harpoon (Source RightHand): a whaler: the right arm drawn back low and wide with the harpoon on the palm,
-- the body turned away, the left hand pointing at the target; a hard flat throw with the whole body, then both
-- hands haul back on the frozen line, leaning back, for as long as the reel lasts (Config Reel.Time)
POSES.FrostHarpoon = (function()
	local spell = Config.Spells.List.FrostHarpoon
	local reel = spell and spell.Reel and spell.Reel.Time or 2
	local haul = lunge(0.35, {
		R = S(55, 25, 10),
		RE = S(95),
		RW = S(-20),
		L = S(70, -10, -10),
		LE = S(80),
		W = S(14, 10),
		N = S(-4, -5),
	})
	return {
		charge = {
			{ 0, {} },
			{
				0.55,
				lunge(0.45, {
					R = S(120, -35, 55),
					RE = S(60),
					RW = S(-25),
					W = S(6, -45),
					L = S(90, 15, -5),
					LE = S(5),
					N = S(0, 28),
				}),
			},
			{
				1,
				lunge(0.6, {
					R = S(125, -45, 65),
					RE = S(70),
					RW = S(-30),
					W = S(8, -55),
					L = S(92, 18, -5),
					LE = S(0),
					N = S(0, 34),
				}),
			},
		},
		release = {
			{
				0.05,
				lunge(0.8, {
					R = S(95, 12, 5),
					RE = S(0),
					RW = S(10),
					W = S(-12, 28),
					L = S(25, 0, -40),
					LE = S(30),
					N = S(0, -10),
				}),
			},
			{
				0.2,
				lunge(0.7, { R = S(88, 15, 5), RE = S(5), RW = S(5), W = S(-12, 26), L = S(15, 0, -40), LE = S(25) }),
			},
			{ 0.35, haul },
			{ 0.35 + reel * 0.8, haul },
			{ 0.35 + reel + 0.3, {} },
		},
	}
end)()
-- Lightning Cluster Bomb (Source RightHand): the right palm held up at the shoulder, fingers spread, the left hand
-- clawed beside it as the storm grows; then a hard overhand throw, the left arm pulled back for balance
POSES.LightningClusterBomb = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{
				R = S(95, -15, 35),
				RE = S(95),
				RW = S(-50),
				L = S(60, 15, -20),
				LE = S(95),
				W = S(5, -18),
				N = S(0, 10),
			},
		},
		{
			1,
			{
				R = S(115, -25, 40),
				RE = S(100),
				RW = S(-60),
				L = S(65, 20, -20),
				LE = S(100),
				W = S(8, -28),
				N = S(0, 15),
			},
		},
	},
	release = {
		{
			0.05,
			lunge(0.55, {
				R = S(115, 10, 5),
				RE = S(5),
				RW = S(-40),
				L = S(20, 0, -40),
				LE = S(30),
				W = S(-10, 22),
				N = S(0, -8),
			}),
		},
		{
			0.18,
			lunge(0.5, { R = S(105, 10, 5), RE = S(5), RW = S(-45), L = S(15, 0, -40), LE = S(25), W = S(-10, 22) }),
		},
		{ 0.55, { R = S(80, 0, 8), RE = S(15), RW = S(-30), L = S(20, 0, -25), LE = S(15), W = S(-3, 8) } },
		{ 0.95, {} },
	},
}
-- Water Turret (Source Ground): crouched low, both palms pressed down toward the ground ahead while the water wells
-- up there; on the release both palms sweep up from the floor, raising the spire, the body rising with them
POSES.WaterTurret = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(
				0.6,
				{ R = S(45, -10, 10), RE = S(15), RW = S(40), L = S(45, 10, -10), LE = S(15), LW = S(40), W = S(-30) }
			),
		},
		{
			1,
			crouch(0.85, {
				R = S(35, -10, 8),
				RE = S(5),
				RW = S(60),
				L = S(35, 10, -8),
				LE = S(5),
				LW = S(60),
				W = S(-40),
				N = S(-12),
			}),
		},
	},
	release = {
		{
			0.05,
			crouch(
				0.6,
				{ R = S(70, -10, 10), RE = S(20), RW = S(-20), L = S(70, 10, -10), LE = S(20), LW = S(-20), W = S(-20) }
			),
		},
		{
			0.28,
			crouch(
				0.15,
				{ R = S(120, -5, 10), RE = S(25), RW = S(-40), L = S(120, 5, -10), LE = S(25), W = S(-2), N = S(8) }
			),
		},
		{ 0.75, { R = S(80, 0, 10), RE = S(25), L = S(80, 0, -10), LE = S(25) } },
		{ 1.1, {} },
	},
}
-- Shadow Rapid Fire (Source BothHands): both hands cocked at the hips, palms forward, crouched while the darkness
-- gathers; then fast alternating palm thrusts, one per bolt (timed from Config Burst), and after the Finisher pause
-- a short pull back and both palms driven forward together for the big void bolt
local function shadowThrust(right: boolean)
	local out = { S(88, if right then 14 else -14, 0), S(4), S(-60) }
	local back = { S(15, 0, if right then -12 else 12), S(110), S(-45) }
	local r = if right then out else back
	local l = if right then back else out
	return lunge(0.35, {
		R = r[1],
		RE = r[2],
		RW = r[3],
		L = l[1],
		LE = l[2],
		LW = l[3],
		W = S(-8, if right then 18 else -18),
		N = S(0, if right then -10 else 10),
	})
end
POSES.ShadowRapidFire = (function()
	local cocked = crouch(0.3, {
		R = S(15, 0, 20),
		RE = S(110),
		RW = S(-55),
		L = S(15, 0, -20),
		LE = S(110),
		LW = S(-55),
		W = S(6),
		N = S(-4),
	})
	local spell = Config.Spells.List.ShadowRapidFire
	local burst = spell and spell.Burst or { Count = 9, Gap = 0.08 }
	local fin = burst.Finisher
	local count = if fin then burst.Count - 1 else burst.Count
	local release = {}
	for i = 1, count do
		table.insert(release, { 0.05 + (i - 1) * burst.Gap, shadowThrust(i % 2 == 1) })
	end
	local last = 0.05 + (count - 1) * burst.Gap
	if fin then
		local at = last + burst.Gap + (fin.Pause or 0)
		table.insert(release, { at - 0.1, cocked })
		table.insert(release, {
			at,
			lunge(0.75, {
				R = S(92, 10, 0),
				RE = S(0),
				RW = S(-65),
				L = S(92, -10, 0),
				LE = S(0),
				LW = S(-65),
				W = S(-14),
				N = S(-4),
			}),
		})
		last = at
	end
	table.insert(
		release,
		{ last + 0.25, lunge(0.2, { R = S(60, 0, 10), RE = S(30), L = S(60, 0, -10), LE = S(30), W = S(-3) }) }
	)
	table.insert(release, { last + 0.55, {} })
	return {
		charge = {
			{ 0, {} },
			{ 0.6, cocked },
			{ 1, cocked },
		},
		release = release,
	}
end)()

-- ===== Epic pilot: Reaction areas / moves =====

-- Lava Wall (Source Ground): a deep crouch, both palms pressed down toward the cracking ground; on the release
-- both arms heave up and forward together as if lifting the slab of rock out of the floor
POSES.LavaWall = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.55, { R = S(40, 15, 10), RE = S(20), RW = S(-60), L = S(40, -15, -10), LE = S(20), W = S(-22) }),
		},
		{
			1,
			crouch(
				0.75,
				{ R = S(30, 15, 10), RE = S(15), RW = S(-70), L = S(30, -15, -10), LE = S(15), W = S(-30), N = S(-8) }
			),
		},
	},
	release = {
		{
			0.06,
			crouch(
				0.25,
				{ R = S(130, 10, 10), RE = S(15), RW = S(-30), L = S(130, -10, -10), LE = S(15), W = S(10), N = S(-6) }
			),
		},
		{ 0.35, { R = S(120, 10, 10), RE = S(20), RW = S(-25), L = S(120, -10, -10), LE = S(20), W = S(8) } },
		{ 0.75, { R = S(50, 0, 10), RE = S(25), L = S(50, 0, -10), LE = S(25), W = S(2) } },
		{ 1.1, {} },
	},
}

-- Storm Rain (Source BothHands): both hands raised high, palms up, circling (the storm gathering); on the release
-- both arms fling straight up at the sky, then sweep down and out over the aimed spot
POSES.StormRain = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{ R = S(130, -15, 30), RE = S(30), RW = S(-50), L = S(130, 15, -30), LE = S(30), W = S(10), N = S(-14) },
		},
		{ 1, { R = S(145, -20, 35), RE = S(35), RW = S(-60), L = S(145, 20, -35), LE = S(35), W = S(14), N = S(-20) } },
	},
	release = {
		{
			0.05,
			{ R = S(178, -5, 10), RE = S(0), RW = S(-15), L = S(178, 5, -10), LE = S(0), W = S(16), N = S(-26) },
		},
		{ 0.3, { R = S(170, -5, 12), RE = S(5), RW = S(-15), L = S(170, 5, -12), LE = S(5), W = S(14), N = S(-22) } },
		{ 0.6, lunge(0.3, { R = S(95, 0, 35), RE = S(10), L = S(95, 0, -35), LE = S(10), W = S(-6), N = S(4) }) },
		{ 1, {} },
	},
}

-- Sandstorm Dash (Source Feet): a low sprinter's crouch, the chest forward, the right hand trailing back low and the
-- left hand forward; on the release a lunge forward into the dash, both arms swept back
POSES.SandstormDash = {
	charge = {
		{ 0, {} },
		{ 0.5, crouch(0.4, { R = S(-30, 0, 15), RE = S(20), L = S(50, 0, -10), LE = S(40), W = S(-20), N = S(10) }) },
		{ 1, crouch(0.55, { R = S(-40, 0, 18), RE = S(15), L = S(60, 0, -10), LE = S(45), W = S(-28), N = S(16) }) },
	},
	release = {
		{ 0.05, lunge(0.8, { R = S(-55, 0, 20), RE = S(10), L = S(-45, 0, -20), LE = S(10), W = S(-30), N = S(20) }) },
		{ 0.3, lunge(0.6, { R = S(-50, 0, 20), RE = S(10), L = S(-40, 0, -20), LE = S(10), W = S(-26), N = S(18) }) },
		{ 0.6, { R = S(10, 0, 10), RE = S(20), L = S(10, 0, -10), LE = S(20), W = S(-6) } },
		{ 0.9, {} },
	},
}

-- Eclipse Bolt (Source RightHand): the right hand drawn back low at the hip, palm up under the small dark sun, the
-- left hand reaching forward at the target; on the release the right palm is thrust straight out, the left pulled back
POSES.EclipseBolt = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.15, {
				R = S(-10, 0, 20),
				RE = S(80),
				RW = S(40),
				L = S(80, -10, 0),
				LE = S(15),
				W = S(4, -25),
				N = S(0, 18),
			}),
		},
		{
			1,
			crouch(0.2, {
				R = S(-15, 0, 22),
				RE = S(95),
				RW = S(45),
				L = S(85, -15, 0),
				LE = S(10),
				W = S(6, -35),
				N = S(0, 24),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(0.7, {
				R = S(95, 10, 0),
				RE = S(0),
				RW = S(-20),
				L = S(30, 0, -40),
				LE = S(50),
				W = S(-10, 22),
				N = S(0, -8),
			}),
		},
		{
			0.25,
			lunge(0.55, { R = S(88, 10, 0), RE = S(5), RW = S(-15), L = S(25, 0, -35), LE = S(45), W = S(-8, 16) }),
		},
		{ 0.6, { R = S(40, 0, 10), RE = S(20), L = S(10, 0, -20), LE = S(20), W = S(-2, 4) } },
		{ 0.9, {} },
	},
}

-- Crystal Slam (Source Ground): both fists raised high over the head together on the hop; then a deep crouch, both
-- fists driven down into the ground at the feet
POSES.CrystalSlam = {
	charge = {
		{ 0, {} },
		{ 0.5, { R = S(165, 10, 5), RE = S(50), RW = S(0), L = S(165, -10, -5), LE = S(50), W = S(12), N = S(-12) } },
		{ 1, { R = S(175, 12, 3), RE = S(65), RW = S(0), L = S(175, -12, -3), LE = S(65), W = S(16), N = S(-16) } },
	},
	release = {
		{
			0.05,
			crouch(
				0.95,
				{ R = S(10, 10, 0), RE = S(0), RW = S(0), L = S(10, -10, 0), LE = S(0), W = S(-45), N = S(16) }
			),
		},
		{ 0.35, crouch(0.9, { R = S(12, 10, 0), RE = S(5), L = S(12, -10, 0), LE = S(5), W = S(-40), N = S(14) }) },
		{ 0.8, crouch(0.3, { R = S(30, 5, 5), RE = S(20), L = S(30, -5, -5), LE = S(20), W = S(-10) }) },
		{ 1.2, {} },
	},
}

-- ===== Epic wave 1: Lava (picked by each spell's Config Pose) =====

-- Lava Bolt (Source RightHand): the right arm cocked back at the shoulder, palm up under the swelling glob, the left
-- hand forward to aim, weight back; then a hard overarm throw, the body following through
POSES.LavaBolt = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{ R = S(110, -35, 30), RE = S(80), RW = S(30), L = S(80, 10, 0), LE = S(15), W = S(4, -30), N = S(0, 20) },
		},
		{
			1,
			{ R = S(120, -45, 35), RE = S(95), RW = S(35), L = S(85, 15, 0), LE = S(10), W = S(6, -38), N = S(0, 26) },
		},
	},
	release = {
		{
			0.05,
			lunge(0.8, {
				R = S(95, 10, 0),
				RE = S(0),
				RW = S(-10),
				L = S(20, 0, -40),
				LE = S(35),
				W = S(-12, 20),
				N = S(0, -8),
			}),
		},
		{ 0.2, lunge(0.6, { R = S(80, 12, 0), RE = S(8), RW = S(-5), L = S(20, 0, -35), LE = S(30), W = S(-10, 16) }) },
		{ 0.55, { R = S(40, 0, 10), RE = S(20), L = S(10, 0, -20), LE = S(20), W = S(-2, 4) } },
		{ 0.9, {} },
	},
}

-- Lava Orb (Source BothHands): both hands low and wide, palms up under the gathering boulder, the body sinking as if
-- lifting something heavy; then a heavy two-handed heave of the boulder forward and up
POSES.LavaOrb = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(
				0.4,
				{ R = S(40, 30, 25), RE = S(50), RW = S(40), L = S(40, -30, -25), LE = S(50), W = S(-10), N = S(-6) }
			),
		},
		{
			1,
			crouch(
				0.55,
				{ R = S(50, 25, 22), RE = S(60), RW = S(45), L = S(50, -25, -22), LE = S(60), W = S(-14), N = S(-10) }
			),
		},
	},
	release = {
		{
			0.07,
			lunge(
				0.9,
				{ R = S(110, 10, 5), RE = S(5), RW = S(-15), L = S(110, -10, -5), LE = S(5), W = S(-10), N = S(-4) }
			),
		},
		{
			0.25,
			lunge(0.8, { R = S(100, 10, 5), RE = S(10), RW = S(-10), L = S(100, -10, -5), LE = S(10), W = S(-8) }),
		},
		{ 0.6, crouch(0.2, { R = S(50, 5, 5), RE = S(25), L = S(50, -5, -5), LE = S(25), W = S(2) }) },
		{ 1, {} },
	},
}

-- Lava Slam (Source Ground): both fists raised high over the head, the body rising onto the toes; then a deep crouch,
-- both fists driven down into the ground in front of the feet
POSES.LavaSlam = {
	charge = {
		{ 0, {} },
		{ 0.5, { R = S(155, 25, 10), RE = S(45), RW = S(0), L = S(155, -25, -10), LE = S(45), W = S(10), N = S(-10) } },
		{ 1, { R = S(170, 30, 8), RE = S(60), RW = S(0), L = S(170, -30, -8), LE = S(60), W = S(14), N = S(-14) } },
	},
	release = {
		{ 0.05, crouch(0.95, { R = S(15, 20, 0), RE = S(5), L = S(15, -20, 0), LE = S(5), W = S(-42), N = S(16) }) },
		{ 0.3, crouch(0.85, { R = S(18, 20, 0), RE = S(8), L = S(18, -20, 0), LE = S(8), W = S(-38), N = S(12) }) },
		{ 0.75, crouch(0.3, { R = S(30, 10, 5), RE = S(20), L = S(30, -10, -5), LE = S(20), W = S(-10) }) },
		{ 1.15, {} },
	},
}

-- Lava Beam (Source BothHands): both hands brought together at the chest round the gathering magma, the body leaning
-- back; then both arms thrust straight out, palms forward, feet braced against the stream, held while it pours
POSES.LavaBeam = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(
				0.25,
				{ R = S(60, 35, 10), RE = S(80), RW = S(-30), L = S(60, -35, -10), LE = S(80), W = S(8), N = S(-6) }
			),
		},
		{
			1,
			crouch(
				0.35,
				{ R = S(65, 40, 12), RE = S(95), RW = S(-40), L = S(65, -40, -12), LE = S(95), W = S(12), N = S(-8) }
			),
		},
	},
	release = {
		{ 0.05, lunge(1, { R = S(90, 12, 0), RE = S(0), RW = S(-15), L = S(90, -12, 0), LE = S(0), W = S(-10) }) },
		{
			"hold",
			crouch(
				0.35,
				{ R = S(88, 12, 0), RE = S(4), RW = S(-12), L = S(88, -12, 0), LE = S(4), W = S(6), N = S(-4) }
			),
		},
		{ 0.25, crouch(0.2, { R = S(55, 8, 0), RE = S(25), L = S(55, -8, 0), LE = S(25), W = S(4) }) },
		{ 0.5, {} },
	},
}

-- Lava Hook (Source RightHand): the right arm drawn back low, palm open and up under the forming claw, the body
-- coiled; then a whipping sidearm throw forward, and a short haul back as it catches
POSES.LavaHook = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.3, {
				R = S(10, -20, 40),
				RE = S(45),
				RW = S(20),
				L = S(50, 0, -20),
				LE = S(35),
				W = S(-6, -28),
				N = S(0, 15),
			}),
		},
		{
			1,
			crouch(0.4, {
				R = S(5, -30, 50),
				RE = S(50),
				RW = S(25),
				L = S(60, 0, -25),
				LE = S(30),
				W = S(-8, -36),
				N = S(0, 20),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(0.8, {
				R = S(95, 15, -10),
				RE = S(5),
				RW = S(-15),
				L = S(-15, 0, -30),
				LE = S(20),
				W = S(-8, 24),
				N = S(0, -6),
			}),
		},
		{
			0.2,
			lunge(0.6, { R = S(90, 12, -5), RE = S(10), RW = S(-10), L = S(-10, 0, -25), LE = S(20), W = S(-6, 18) }),
		},
		{
			0.45,
			crouch(
				0.3,
				{ R = S(70, 5, 5), RE = S(70), RW = S(0), L = S(20, 0, -20), LE = S(30), W = S(8, -6), N = S(-6) }
			),
		},
		{ 0.9, {} },
	},
}

-- Lava Dash (Source Feet): a low sprinter's crouch, the right hand touching the splitting ground, the left arm forward;
-- then a lunge forward into the surge, both arms swept back
POSES.LavaDash = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(
				0.5,
				{ R = S(20, 0, 15), RE = S(15), RW = S(-40), L = S(50, 0, -10), LE = S(40), W = S(-24), N = S(10) }
			),
		},
		{
			1,
			crouch(
				0.7,
				{ R = S(10, 0, 18), RE = S(10), RW = S(-55), L = S(60, 0, -10), LE = S(45), W = S(-32), N = S(16) }
			),
		},
	},
	release = {
		{ 0.05, lunge(0.8, { R = S(-55, 0, 20), RE = S(10), L = S(-45, 0, -20), LE = S(10), W = S(-30), N = S(20) }) },
		{ 0.3, lunge(0.6, { R = S(-45, 0, 18), RE = S(12), L = S(-40, 0, -18), LE = S(12), W = S(-24), N = S(16) }) },
		{ 0.6, crouch(0.2, { R = S(10, 0, 10), RE = S(20), L = S(10, 0, -10), LE = S(20), W = S(-6) }) },
		{ 0.9, {} },
	},
}

-- ===== Epic wave 1: Steam (picked by each spell's Config Pose) =====

-- Steam Bolt (Source RightHand): the right palm cupped at the hip, the left hand pressed over it like a lid while the
-- pressure builds; on the release the right palm is thrust straight out, the left pulled back
POSES.SteamBolt = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.25, {
				R = S(20, 10, 20),
				RE = S(80),
				RW = S(30),
				L = S(40, -40, -10),
				LE = S(90),
				W = S(6, -20),
				N = S(0, 10),
			}),
		},
		{
			1,
			crouch(0.35, {
				R = S(15, 10, 22),
				RE = S(90),
				RW = S(35),
				L = S(45, -45, -10),
				LE = S(95),
				W = S(8, -26),
				N = S(0, 14),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(
				0.9,
				{ R = S(95, 8, 0), RE = S(0), RW = S(-15), L = S(20, 0, -30), LE = S(30), W = S(-12, 14), N = S(0, -6) }
			),
		},
		{ 0.25, lunge(0.6, { R = S(90, 8, 0), RE = S(8), RW = S(-10), L = S(15, 0, -25), LE = S(30), W = S(-8, 10) }) },
		{ 0.55, crouch(0.2, { R = S(45, 5, 5), RE = S(25), L = S(10, 0, -15), LE = S(25), W = S(2) }) },
		{ 0.9, {} },
	},
}

-- Steam Slam (Source Ground): a hop with the right fist raised high and the left palm held down over the hissing
-- ground; then a deep crouch, the right fist driven into the floor
POSES.SteamSlam = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{ R = S(160, 15, 10), RE = S(40), L = S(40, -20, -30), LE = S(20), LW = S(-60), W = S(10), N = S(-10) },
		},
		{ 1, { R = S(175, 18, 8), RE = S(55), L = S(45, -25, -35), LE = S(15), LW = S(-70), W = S(14), N = S(-14) } },
	},
	release = {
		{
			0.05,
			crouch(
				0.9,
				{ R = S(15, 15, 0), RE = S(0), L = S(30, -30, -35), LE = S(10), LW = S(-70), W = S(-40), N = S(14) }
			),
		},
		{ 0.3, crouch(0.85, { R = S(18, 15, 0), RE = S(5), L = S(30, -30, -30), LE = S(12), W = S(-36), N = S(12) }) },
		{ 0.75, crouch(0.3, { R = S(30, 5, 5), RE = S(20), L = S(30, -5, -5), LE = S(20), W = S(-10) }) },
		{ 1.15, {} },
	},
}

-- Steam Beam (Source BothHands): palms facing each other in front of the chest, fire in the right, frost in the
-- left; then both palms pushed straight out together and braced while the jet roars
POSES.SteamBeam = {
	charge = {
		{ 0, {} },
		{
			0.4,
			crouch(0.2, {
				R = S(70, 30),
				RE = S(70),
				RW = S(0, -40),
				L = S(70, -30),
				LE = S(70),
				LW = S(0, 40),
				W = S(4),
				N = S(10),
			}),
		},
		{
			1,
			crouch(0.3, {
				R = S(78, 34),
				RE = S(62),
				RW = S(0, -50),
				L = S(78, -34),
				LE = S(62),
				LW = S(0, 50),
				W = S(8, -6),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(
				1,
				{ R = S(90, 12, 0), RE = S(0), RW = S(-20), L = S(90, -12, 0), LE = S(0), LW = S(-20), W = S(-10) }
			),
		},
		{
			"hold",
			crouch(0.35, {
				R = S(88, 12, 0),
				RE = S(4),
				RW = S(-18),
				L = S(88, -12, 0),
				LE = S(4),
				LW = S(-18),
				W = S(6),
				N = S(-4),
			}),
		},
		{ 0.25, crouch(0.2, { R = S(55, 8, 0), RE = S(25), L = S(55, -8, 0), LE = S(25), W = S(4) }) },
		{ 0.5, {} },
	},
}

-- Steam Wall (Source Ground): a crouch, both palms pushed down at the cracking ground; on the release both arms are
-- flung up and apart as the vents blast
POSES.SteamWall = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.5, { R = S(40, 15, 10), RE = S(20), RW = S(-60), L = S(40, -15, -10), LE = S(20), W = S(-20) }),
		},
		{
			1,
			crouch(
				0.7,
				{ R = S(30, 15, 10), RE = S(15), RW = S(-70), L = S(30, -15, -10), LE = S(15), W = S(-28), N = S(-8) }
			),
		},
	},
	release = {
		{
			0.06,
			crouch(
				0.2,
				{ R = S(140, 20, 30), RE = S(10), RW = S(-20), L = S(140, -20, -30), LE = S(10), W = S(10), N = S(-8) }
			),
		},
		{ 0.35, { R = S(130, 20, 28), RE = S(15), RW = S(-20), L = S(130, -20, -28), LE = S(15), W = S(8) } },
		{ 0.75, { R = S(50, 0, 10), RE = S(25), L = S(50, 0, -10), LE = S(25), W = S(2) } },
		{ 1.1, {} },
	},
}

-- Steam Rain (Source BothHands): both hands raised high in front, palms up round the swelling steam; on the release
-- both arms fling it straight up at the sky, then sweep down and out over the aimed spot
POSES.SteamRain = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{
				R = S(115, -10, 20),
				RE = S(40),
				RW = S(-40),
				L = S(115, 10, -20),
				LE = S(40),
				LW = S(-40),
				W = S(8),
				N = S(-10),
			},
		},
		{
			1,
			{
				R = S(125, -12, 22),
				RE = S(45),
				RW = S(-50),
				L = S(125, 12, -22),
				LE = S(45),
				LW = S(-50),
				W = S(10),
				N = S(-14),
			},
		},
	},
	release = {
		{
			0.05,
			{ R = S(178, -5, 10), RE = S(0), RW = S(-15), L = S(178, 5, -10), LE = S(0), W = S(16), N = S(-24) },
		},
		{ 0.3, { R = S(170, -5, 12), RE = S(5), RW = S(-15), L = S(170, 5, -12), LE = S(5), W = S(14), N = S(-20) } },
		{ 0.6, lunge(0.3, { R = S(95, 0, 35), RE = S(10), L = S(95, 0, -35), LE = S(10), W = S(-6), N = S(4) }) },
		{ 1, {} },
	},
}

-- Steam Hook (Source RightHand): the right arm drawn back at the shoulder, palm forward round the knot, the left
-- hand reaching forward feeding frost into it; then the right arm whipped forward, a short pull back as it catches
POSES.SteamHook = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.25, {
				R = S(60, -40, 30),
				RE = S(90),
				RW = S(-30),
				L = S(60, 30, -10),
				LE = S(50),
				W = S(4, -25),
				N = S(0, 12),
			}),
		},
		{
			1,
			crouch(0.35, {
				R = S(70, -50, 35),
				RE = S(100),
				RW = S(-35),
				L = S(65, 35, -10),
				LE = S(55),
				W = S(6, -30),
				N = S(0, 16),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(0.8, {
				R = S(100, 10, 0),
				RE = S(5),
				RW = S(-15),
				L = S(-15, 0, -25),
				LE = S(20),
				W = S(-8, 18),
				N = S(0, -6),
			}),
		},
		{
			0.2,
			lunge(0.6, { R = S(95, 10, 0), RE = S(10), RW = S(-10), L = S(-10, 0, -25), LE = S(20), W = S(-6, 14) }),
		},
		{
			0.45,
			crouch(
				0.3,
				{ R = S(70, 5, 5), RE = S(60), RW = S(0), L = S(20, 0, -20), LE = S(30), W = S(8, -6), N = S(-6) }
			),
		},
		{ 0.85, {} },
	},
}

-- Steam Dash (Source Feet): a low crouch with the weight on the back foot, both palms pushed back and down at the
-- hissing vents; on the release a lunge forward into the dash, both arms swept back
POSES.SteamDash = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.45, {
				R = S(-35, 0, 25),
				RE = S(10),
				RW = S(-50),
				L = S(-35, 0, -25),
				LE = S(10),
				LW = S(-50),
				W = S(-18),
				N = S(10),
			}),
		},
		{
			1,
			crouch(0.6, {
				R = S(-45, 0, 28),
				RE = S(8),
				RW = S(-60),
				L = S(-45, 0, -28),
				LE = S(8),
				LW = S(-60),
				W = S(-26),
				N = S(16),
			}),
		},
	},
	release = {
		{ 0.05, lunge(0.8, { R = S(-55, 0, 20), RE = S(10), L = S(-45, 0, -20), LE = S(10), W = S(-30), N = S(20) }) },
		{ 0.3, lunge(0.6, { R = S(-50, 0, 20), RE = S(10), L = S(-40, 0, -20), LE = S(10), W = S(-26), N = S(18) }) },
		{ 0.6, { R = S(10, 0, 10), RE = S(20), L = S(10, 0, -10), LE = S(20), W = S(-6) } },
		{ 0.9, {} },
	},
}

-- ===== Epic wave 1: Plasma (picked by each spell's Config Pose) =====

-- Plasma Slam (Source Ground): a hop with both fists raised high, a little apart, plasma balls on them; then a deep
-- crouch, both fists driven down into the ground at the feet
POSES.PlasmaSlam = {
	charge = {
		{ 0, {} },
		{ 0.5, { R = S(160, 22, 10), RE = S(45), RW = S(0), L = S(160, -22, -10), LE = S(45), W = S(10), N = S(-12) } },
		{ 1, { R = S(172, 28, 8), RE = S(60), RW = S(0), L = S(172, -28, -8), LE = S(60), W = S(15), N = S(-16) } },
	},
	release = {
		{
			0.05,
			crouch(
				0.95,
				{ R = S(15, 18, 0), RE = S(0), RW = S(0), L = S(15, -18, 0), LE = S(0), W = S(-44), N = S(16) }
			),
		},
		{ 0.35, crouch(0.9, { R = S(18, 18, 0), RE = S(5), L = S(18, -18, 0), LE = S(5), W = S(-40), N = S(14) }) },
		{ 0.8, crouch(0.3, { R = S(30, 8, 5), RE = S(20), L = S(30, -8, -5), LE = S(20), W = S(-10) }) },
		{ 1.2, {} },
	},
}

-- Plasma Beam (Source RightHand): the plasma ball drawn in at the right shoulder, the left hand ready at the wrist;
-- then the right arm thrust straight out, palm forward, the left hand gripping the right wrist, feet braced
POSES.PlasmaBeam = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.25, { R = S(70, -35, 35), RE = S(80), RW = S(-50), L = S(55, 35, 0), LE = S(85), W = S(4, -18) }),
		},
		{
			1,
			crouch(0.35, {
				R = S(78, -40, 40),
				RE = S(90),
				RW = S(-60),
				L = S(62, 40, 0),
				LE = S(90),
				W = S(6, -24),
				N = S(0, 12),
			}),
		},
	},
	release = {
		{ 0.05, lunge(1, { R = S(92, 6, 0), RE = S(0), RW = S(-12), L = S(86, 48, 0), LE = S(72), W = S(-12, 8) }) },
		{
			"hold",
			crouch(0.4, { R = S(90, 6, 0), RE = S(2), RW = S(-10), L = S(84, 50, 0), LE = S(74), W = S(8), N = S(-4) }),
		},
		{ 0.25, crouch(0.2, { R = S(60, 8, 0), RE = S(25), L = S(50, 20, 0), LE = S(40), W = S(4) }) },
		{ 0.5, {} },
	},
}

-- Plasma Orb (Source BothHands): both palms facing each other in front of the chest, pulled apart as the ball
-- swells between them; then a heavy two-handed shove forward
POSES.PlasmaOrb = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(
				0.2,
				{ R = S(70, 30, 15), RE = S(60), RW = S(10), L = S(70, -30, -15), LE = S(60), W = S(6), N = S(-6) }
			),
		},
		{
			1,
			crouch(0.3, {
				R = S(78, 42, 18),
				RE = S(50),
				RW = S(15),
				L = S(78, -42, -18),
				LE = S(50),
				W = S(8),
				N = S(-8),
			}),
		},
	},
	release = {
		{
			0.07,
			lunge(
				0.9,
				{ R = S(95, 12, 0), RE = S(5), RW = S(-15), L = S(95, -12, 0), LE = S(5), W = S(-12), N = S(-4) }
			),
		},
		{ 0.25, lunge(0.8, { R = S(90, 12, 0), RE = S(10), L = S(90, -12, 0), LE = S(10), W = S(-8) }) },
		{ 0.6, crouch(0.2, { R = S(50, 5, 5), RE = S(25), L = S(50, -5, -5), LE = S(25), W = S(2) }) },
		{ 1, {} },
	},
}

-- Plasma Wall (Source Ground): a wide crouch, both palms pressed down toward the splitting seam; then both arms
-- flung up and apart, palms up, as the wall of plasma bursts up
POSES.PlasmaWall = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.5, { R = S(45, 25, 15), RE = S(20), RW = S(-60), L = S(45, -25, -15), LE = S(20), W = S(-20) }),
		},
		{
			1,
			crouch(
				0.7,
				{ R = S(35, 28, 15), RE = S(15), RW = S(-70), L = S(35, -28, -15), LE = S(15), W = S(-28), N = S(-8) }
			),
		},
	},
	release = {
		{
			0.06,
			crouch(
				0.2,
				{ R = S(140, 10, 35), RE = S(10), RW = S(-30), L = S(140, -10, -35), LE = S(10), W = S(10), N = S(-8) }
			),
		},
		{ 0.35, { R = S(130, 10, 30), RE = S(15), RW = S(-25), L = S(130, -10, -30), LE = S(15), W = S(8) } },
		{ 0.75, { R = S(50, 0, 10), RE = S(25), L = S(50, 0, -10), LE = S(25), W = S(2) } },
		{ 1.1, {} },
	},
}

-- Plasma Rain (Source BothHands): both hands raised over the head, palms up round the swelling ball; then both
-- arms flung straight up at the sky, then swept down and out over the aimed spot
POSES.PlasmaRain = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{ R = S(140, -10, 25), RE = S(40), RW = S(-50), L = S(140, 10, -25), LE = S(40), W = S(10), N = S(-16) },
		},
		{ 1, { R = S(155, -12, 28), RE = S(45), RW = S(-60), L = S(155, 12, -28), LE = S(45), W = S(14), N = S(-22) } },
	},
	release = {
		{
			0.05,
			{ R = S(178, -4, 8), RE = S(0), RW = S(-15), L = S(178, 4, -8), LE = S(0), W = S(16), N = S(-26) },
		},
		{ 0.3, { R = S(170, -4, 10), RE = S(5), RW = S(-15), L = S(170, 4, -10), LE = S(5), W = S(14), N = S(-22) } },
		{ 0.6, lunge(0.3, { R = S(95, 0, 30), RE = S(10), L = S(95, 0, -30), LE = S(10), W = S(-6), N = S(4) }) },
		{ 1, {} },
	},
}

-- Plasma Hook (Source RightHand): the right arm drawn back at the shoulder, fingers hooked like a claw round the
-- plasma ball, the left hand forward at the target; then the arm whips forward, and a short pull back as it catches
POSES.PlasmaHook = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.2, {
				R = S(70, -55, 35),
				RE = S(95),
				RW = S(-35),
				L = S(70, 5, 0),
				LE = S(15),
				W = S(4, -25),
				N = S(0, 15),
			}),
		},
		{
			1,
			crouch(0.3, {
				R = S(75, -65, 40),
				RE = S(105),
				RW = S(-40),
				L = S(78, 5, 0),
				LE = S(10),
				W = S(6, -32),
				N = S(0, 20),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(0.8, { R = S(98, 10, 0), RE = S(0), RW = S(-10), L = S(20, 0, -35), LE = S(35), W = S(-10, 20) }),
		},
		{ 0.2, lunge(0.6, { R = S(95, 10, 0), RE = S(5), RW = S(-10), L = S(20, 0, -30), LE = S(30), W = S(-8, 16) }) },
		{
			0.45,
			crouch(
				0.3,
				{ R = S(70, 5, 5), RE = S(65), RW = S(0), L = S(25, 0, -20), LE = S(30), W = S(8, -6), N = S(-6) }
			),
		},
		{ 0.9, {} },
	},
}

-- Plasma Dash (Source Feet): a low sprinter's crouch, both hands drawn back low at the hips with a plasma ball on
-- each; on the release a lunge forward into the dash, both arms swept back
POSES.PlasmaDash = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.4, { R = S(-30, 0, 20), RE = S(30), L = S(-30, 0, -20), LE = S(30), W = S(-22), N = S(12) }),
		},
		{ 1, crouch(0.55, { R = S(-40, 0, 24), RE = S(35), L = S(-40, 0, -24), LE = S(35), W = S(-30), N = S(18) }) },
	},
	release = {
		{ 0.05, lunge(0.8, { R = S(-55, 0, 20), RE = S(10), L = S(-55, 0, -20), LE = S(10), W = S(-30), N = S(20) }) },
		{ 0.3, lunge(0.6, { R = S(-50, 0, 20), RE = S(10), L = S(-50, 0, -20), LE = S(10), W = S(-26), N = S(18) }) },
		{ 0.6, { R = S(10, 0, 10), RE = S(20), L = S(10, 0, -10), LE = S(20), W = S(-6) } },
		{ 0.9, {} },
	},
}

-- ===== Epic wave 1: Firestorm (picked by each spell's Config Pose) =====
-- Firestorm Bolt (Source RightHand): the right hand circling at the shoulder as the fire whirl spins up on the
-- palm, the left forearm up as a guard; on the release a side-arm hurl, the body unwinding behind it
POSES.FirestormBolt = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{ R = S(110, -40, 45), RE = S(60), RW = S(-30), L = S(70, 20, 0), LE = S(80), W = S(4, -32), N = S(0, 20) },
		},
		{
			1,
			{ R = S(120, -50, 50), RE = S(70), RW = S(-35), L = S(75, 25, 0), LE = S(85), W = S(6, -42), N = S(0, 26) },
		},
	},
	release = {
		{
			0.05,
			lunge(0.8, {
				R = S(95, 15, 0),
				RE = S(0),
				RW = S(10),
				L = S(25, 0, -40),
				LE = S(40),
				W = S(-12, 26),
				N = S(0, -10),
			}),
		},
		{ 0.2, lunge(0.6, { R = S(80, 20, 0), RE = S(5), RW = S(15), L = S(20, 0, -40), LE = S(35), W = S(-10, 20) }) },
		{ 0.55, { R = S(40, 0, 10), RE = S(20), L = S(10, 0, -20), LE = S(20), W = S(-2, 4) } },
		{ 0.9, {} },
	},
}

-- Firestorm Slam (Source Ground): both fists raised high over the head where the fire wind gathers, up on the toes;
-- then a deep crouch with both fists hammered down beside the feet
POSES.FirestormSlam = {
	charge = {
		{ 0, {} },
		{ 0.5, { R = S(165, 15, 15), RE = S(35), L = S(165, -15, -15), LE = S(35), W = S(10, 10), N = S(-12) } },
		{ 1, { R = S(175, 20, 10), RE = S(50), L = S(175, -20, -10), LE = S(50), W = S(14, 16), N = S(-16) } },
	},
	release = {
		{
			0.05,
			crouch(0.95, { R = S(15, 20, 10), RE = S(5), L = S(15, -20, -10), LE = S(5), W = S(-42), N = S(16) }),
		},
		{ 0.3, crouch(0.85, { R = S(18, 20, 12), RE = S(8), L = S(18, -20, -12), LE = S(8), W = S(-38), N = S(12) }) },
		{ 0.75, crouch(0.3, { R = S(30, 10, 10), RE = S(20), L = S(30, -10, -10), LE = S(20), W = S(-10) }) },
		{ 1.15, {} },
	},
}

-- Firestorm Beam (Source RightHand): the right palm drawn back by the shoulder over the spinning whirl, the left
-- hand forward; then the right arm thrust straight out, palm open, left hand gripping the right wrist, feet braced
POSES.FirestormBeam = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.25, { R = S(60, -50, 35), RE = S(80), RW = S(-50), L = S(70, 10, 0), LE = S(20), W = S(4, -24) }),
		},
		{
			1,
			crouch(0.35, { R = S(65, -55, 40), RE = S(90), RW = S(-60), L = S(75, 15, 0), LE = S(15), W = S(6, -30) }),
		},
	},
	release = {
		{ 0.05, lunge(1, { R = S(92, 4, 0), RE = S(0), RW = S(-10), L = S(82, 35, 0), LE = S(55), W = S(-12, 6) }) },
		{
			"hold",
			crouch(0.4, { R = S(90, 4, 0), RE = S(2), RW = S(-8), L = S(80, 38, 0), LE = S(58), W = S(8), N = S(-4) }),
		},
		{ 0.25, crouch(0.2, { R = S(60, 8, 0), RE = S(25), L = S(50, 20, 0), LE = S(40), W = S(4) }) },
		{ 0.5, {} },
	},
}

-- Firestorm Wall (Source Ground): arms swept low and wide, crouched, as the seam glows; then both arms hurled up and
-- forward, palms out, as the wall of fire whirls shoots up
POSES.FirestormWall = {
	charge = {
		{ 0, {} },
		{ 0.5, crouch(0.45, { R = S(25, 10, 50), RE = S(25), L = S(25, -10, -50), LE = S(25), W = S(-16) }) },
		{ 1, crouch(0.65, { R = S(20, 15, 60), RE = S(20), L = S(20, -15, -60), LE = S(20), W = S(-24), N = S(-6) }) },
	},
	release = {
		{
			0.06,
			lunge(
				0.4,
				{ R = S(125, 10, 15), RE = S(10), RW = S(-40), L = S(125, -10, -15), LE = S(10), LW = S(-40), W = S(8) }
			),
		},
		{
			0.35,
			{ R = S(115, 10, 15), RE = S(15), RW = S(-35), L = S(115, -10, -15), LE = S(15), LW = S(-35), W = S(6) },
		},
		{ 0.75, { R = S(50, 0, 10), RE = S(25), L = S(50, 0, -10), LE = S(25), W = S(2) } },
		{ 1.1, {} },
	},
}

-- Firestorm Rain (Source BothHands): both hands raised over the head and circling round each other as the fire whirl
-- spins between them; on the release both arms fling it straight up, then sweep down and out over the circle
POSES.FirestormRain = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{
				R = S(140, -20, 25),
				RE = S(45),
				RW = S(-40),
				L = S(150, 20, -30),
				LE = S(35),
				W = S(10, -10),
				N = S(-14),
			},
		},
		{
			1,
			{
				R = S(150, -25, 30),
				RE = S(40),
				RW = S(-50),
				L = S(155, 25, -35),
				LE = S(40),
				W = S(14, 10),
				N = S(-20),
			},
		},
	},
	release = {
		{ 0.05, { R = S(178, -5, 8), RE = S(0), RW = S(-15), L = S(178, 5, -8), LE = S(0), W = S(16), N = S(-26) } },
		{ 0.3, { R = S(170, -5, 12), RE = S(5), RW = S(-15), L = S(170, 5, -12), LE = S(5), W = S(14), N = S(-22) } },
		{ 0.6, lunge(0.3, { R = S(100, 0, 40), RE = S(10), L = S(100, 0, -40), LE = S(10), W = S(-6), N = S(4) }) },
		{ 1, {} },
	},
}

-- Firestorm Hook (Source RightHand): the right hand whirling the lasso high over the shoulder, the left arm out for
-- balance; then the arm whips forward and down to throw it, and a short pull back as it catches
POSES.FirestormHook = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{
				R = S(150, -30, 35),
				RE = S(50),
				RW = S(-20),
				L = S(40, 0, -45),
				LE = S(20),
				W = S(4, -24),
				N = S(0, 16),
			},
		},
		{
			1,
			{
				R = S(165, -10, 25),
				RE = S(45),
				RW = S(-25),
				L = S(45, 0, -50),
				LE = S(20),
				W = S(6, -32),
				N = S(0, 22),
			},
		},
	},
	release = {
		{
			0.05,
			lunge(
				0.8,
				{ R = S(85, 10, 0), RE = S(5), RW = S(10), L = S(20, 0, -40), LE = S(30), W = S(-14, 20), N = S(0, -6) }
			),
		},
		{ 0.25, crouch(0.3, { R = S(60, 5, 10), RE = S(45), L = S(25, 0, -35), LE = S(30), W = S(6, 6) }) },
		{ 0.6, { R = S(30, 0, 10), RE = S(25), L = S(10, 0, -20), LE = S(20), W = S(0) } },
		{ 0.95, {} },
	},
}

-- Firestorm Dash (Source Feet): a low lunge, chest forward, both arms swung back as the flames whirl round the legs;
-- on the release a drive forward into the dash, arms thrown back wide
POSES.FirestormDash = {
	charge = {
		{ 0, {} },
		{ 0.5, crouch(0.45, { R = S(-35, 0, 25), RE = S(20), L = S(-35, 0, -25), LE = S(20), W = S(-22), N = S(12) }) },
		{ 1, crouch(0.6, { R = S(-45, 0, 30), RE = S(15), L = S(-45, 0, -30), LE = S(15), W = S(-30), N = S(18) }) },
	},
	release = {
		{ 0.05, lunge(0.85, { R = S(-60, 0, 35), RE = S(10), L = S(-55, 0, -35), LE = S(10), W = S(-32), N = S(22) }) },
		{ 0.3, lunge(0.6, { R = S(-50, 0, 30), RE = S(10), L = S(-45, 0, -30), LE = S(10), W = S(-26), N = S(18) }) },
		{ 0.6, { R = S(10, 0, 10), RE = S(20), L = S(10, 0, -10), LE = S(20), W = S(-6) } },
		{ 0.9, {} },
	},
}

-- ===== Epic wave 2: Solar Flare (picked by each spell's Config Pose) =====

-- Solar Flare Bolt (Source RightHand): the right palm drawn back by the ear round a small sun, the left hand forward
-- aiming; then the arm whips through, the chest turns, the left hand snaps back to the hip
POSES.SolarFlareBolt = {
	charge = {
		{ 0, {} },
		{
			0.55,
			{ R = S(145, -30, 22), RE = S(80), RW = S(-30), W = S(4, -26), L = S(75, -5), LE = S(15), N = S(0, 16) },
		},
		{
			1,
			lunge(
				0.3,
				{ R = S(155, -35, 22), RE = S(90), RW = S(-35), W = S(6, -32), L = S(80, -5), LE = S(10), N = S(0, 20) }
			),
		},
	},
	release = {
		{
			0.05,
			lunge(0.9, {
				R = S(95, 10, 0),
				RE = S(0),
				RW = S(-15),
				W = S(-10, 18),
				L = S(-15, 0, -25),
				LE = S(30),
				N = S(0, -6),
			}),
		},
		{
			0.25,
			lunge(0.6, { R = S(90, 8, 0), RE = S(8), RW = S(-10), W = S(-6, 12), L = S(-10, 0, -22), LE = S(30) }),
		},
		{ 0.55, crouch(0.15, { R = S(40, 5, 5), RE = S(25), L = S(10, 0, -15), LE = S(25), W = S(2) }) },
		{ 0.9, {} },
	},
}

-- Solar Flare Slam (Source Ground): a hop with both fists raised high together over the head round the swelling sun;
-- then a deep crouch, both fists driven down to the ground at the feet
POSES.SolarFlareSlam = {
	charge = {
		{ 0, {} },
		{ 0.5, { R = S(165, 12, 8), RE = S(35), RW = S(0), L = S(165, -12, -8), LE = S(35), W = S(12), N = S(-14) } },
		{ 1, { R = S(178, 15, 5), RE = S(45), RW = S(0), L = S(178, -15, -5), LE = S(45), W = S(16), N = S(-20) } },
	},
	release = {
		{ 0.05, crouch(0.95, { R = S(20, 10, 0), RE = S(0), L = S(20, -10, 0), LE = S(0), W = S(-42), N = S(16) }) },
		{ 0.3, crouch(0.85, { R = S(22, 10, 0), RE = S(5), L = S(22, -10, 0), LE = S(5), W = S(-38), N = S(14) }) },
		{ 0.75, crouch(0.3, { R = S(30, 5, 5), RE = S(20), L = S(30, -5, -5), LE = S(20), W = S(-10) }) },
		{ 1.15, {} },
	},
}

-- Solar Flare Beam (Source BothHands): both palms cupped together in front of the chest round the sun; then thrust
-- straight out together and braced while the sunlight pours
POSES.SolarFlareBeam = {
	charge = {
		{ 0, {} },
		{
			0.4,
			crouch(0.2, {
				R = S(60, 28),
				RE = S(85),
				RW = S(0, -30),
				L = S(60, -28),
				LE = S(85),
				LW = S(0, 30),
				W = S(6),
				N = S(8),
			}),
		},
		{
			1,
			crouch(
				0.3,
				{ R = S(66, 32), RE = S(80), RW = S(0, -40), L = S(66, -32), LE = S(80), LW = S(0, 40), W = S(10, -4) }
			),
		},
	},
	release = {
		{
			0.05,
			lunge(
				1,
				{ R = S(92, 10, 0), RE = S(0), RW = S(-25), L = S(92, -10, 0), LE = S(0), LW = S(-25), W = S(-10) }
			),
		},
		{
			"hold",
			crouch(0.35, {
				R = S(90, 10, 0),
				RE = S(4),
				RW = S(-22),
				L = S(90, -10, 0),
				LE = S(4),
				LW = S(-22),
				W = S(6),
				N = S(-4),
			}),
		},
		{ 0.25, crouch(0.2, { R = S(55, 8, 0), RE = S(25), L = S(55, -8, 0), LE = S(25), W = S(4) }) },
		{ 0.5, {} },
	},
}

-- Solar Flare Orb (Source BothHands): both palms facing each other at the chest, pulled apart as the sun swells; then
-- a heavy two-handed heave forward
POSES.SolarFlareOrb = {
	charge = {
		{ 0, {} },
		{
			0.4,
			crouch(
				0.2,
				{ R = S(70, 40), RE = S(60), RW = S(0, -50), L = S(70, -40), LE = S(60), LW = S(0, 50), W = S(6) }
			),
		},
		{
			1,
			crouch(0.35, {
				R = S(75, 55),
				RE = S(50),
				RW = S(0, -60),
				L = S(75, -55),
				LE = S(50),
				LW = S(0, 60),
				W = S(14),
				N = S(6),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(
				1,
				{ R = S(100, 15, 0), RE = S(0), RW = S(-20), L = S(100, -15, 0), LE = S(0), LW = S(-20), W = S(-14) }
			),
		},
		{ 0.3, lunge(0.7, { R = S(95, 12, 0), RE = S(8), L = S(95, -12, 0), LE = S(8), W = S(-10) }) },
		{ 0.65, crouch(0.2, { R = S(45, 8, 0), RE = S(25), L = S(45, -8, 0), LE = S(25), W = S(2) }) },
		{ 1, {} },
	},
}

-- Solar Flare Wall (Source Ground): a wide crouch, both palms pressed down at the glowing seam; then both arms flung
-- up and apart as the sun-fire roars up
POSES.SolarFlareWall = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(
				0.5,
				{ R = S(40, 18, 12), RE = S(20), RW = S(-60), L = S(40, -18, -12), LE = S(20), LW = S(-60), W = S(-20) }
			),
		},
		{
			1,
			crouch(0.7, {
				R = S(30, 18, 12),
				RE = S(15),
				RW = S(-70),
				L = S(30, -18, -12),
				LE = S(15),
				LW = S(-70),
				W = S(-28),
				N = S(-8),
			}),
		},
	},
	release = {
		{
			0.06,
			crouch(
				0.2,
				{ R = S(145, 20, 32), RE = S(10), RW = S(-20), L = S(145, -20, -32), LE = S(10), W = S(10), N = S(-10) }
			),
		},
		{ 0.35, { R = S(135, 20, 30), RE = S(15), RW = S(-20), L = S(135, -20, -30), LE = S(15), W = S(8) } },
		{ 0.75, { R = S(50, 0, 10), RE = S(25), L = S(50, 0, -10), LE = S(25), W = S(2) } },
		{ 1.1, {} },
	},
}

-- Solar Flare Rain (Source BothHands): both hands raised high in front, palms up round the swelling sun; then both arms
-- fling it straight up at the sky and sweep down and out over the aimed spot
POSES.SolarFlareRain = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{
				R = S(120, -8, 18),
				RE = S(40),
				RW = S(-40),
				L = S(120, 8, -18),
				LE = S(40),
				LW = S(-40),
				W = S(8),
				N = S(-12),
			},
		},
		{
			1,
			{
				R = S(135, -10, 20),
				RE = S(45),
				RW = S(-50),
				L = S(135, 10, -20),
				LE = S(45),
				LW = S(-50),
				W = S(10),
				N = S(-16),
			},
		},
	},
	release = {
		{ 0.05, { R = S(178, -5, 10), RE = S(0), RW = S(-15), L = S(178, 5, -10), LE = S(0), W = S(16), N = S(-26) } },
		{ 0.3, { R = S(170, -5, 12), RE = S(5), RW = S(-15), L = S(170, 5, -12), LE = S(5), W = S(14), N = S(-20) } },
		{ 0.6, lunge(0.3, { R = S(95, 0, 35), RE = S(10), L = S(95, 0, -35), LE = S(10), W = S(-6), N = S(4) }) },
		{ 1, {} },
	},
}

-- Solar Flare Hook (Source RightHand): the right arm drawn back at the shoulder, fingers hooked like a claw round the
-- small sun, the left hand forward; then the right arm whipped forward and a short pull back as it catches
POSES.SolarFlareHook = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.25, {
				R = S(60, -40, 30),
				RE = S(95),
				RW = S(-40),
				L = S(60, 30, -10),
				LE = S(45),
				W = S(4, -25),
				N = S(0, 12),
			}),
		},
		{
			1,
			crouch(0.35, {
				R = S(70, -50, 35),
				RE = S(105),
				RW = S(-45),
				L = S(65, 35, -10),
				LE = S(50),
				W = S(6, -30),
				N = S(0, 16),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(0.8, {
				R = S(100, 10, 0),
				RE = S(5),
				RW = S(-25),
				L = S(-15, 0, -25),
				LE = S(20),
				W = S(-8, 18),
				N = S(0, -6),
			}),
		},
		{
			0.2,
			lunge(0.6, { R = S(95, 10, 0), RE = S(10), RW = S(-20), L = S(-10, 0, -25), LE = S(20), W = S(-6, 14) }),
		},
		{
			0.45,
			crouch(
				0.3,
				{ R = S(70, 5, 5), RE = S(65), RW = S(-10), L = S(20, 0, -20), LE = S(30), W = S(8, -6), N = S(-6) }
			),
		},
		{ 0.85, {} },
	},
}

-- Solar Flare Dash (Source Feet): a low sprinter's crouch, both hands drawn back low at the hips with a small sun on
-- each; then a lunge forward into the dash, both arms swept back
POSES.SolarFlareDash = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.45, {
				R = S(-30, 0, 22),
				RE = S(30),
				RW = S(-30),
				L = S(-30, 0, -22),
				LE = S(30),
				LW = S(-30),
				W = S(-18),
				N = S(10),
			}),
		},
		{
			1,
			crouch(0.6, {
				R = S(-40, 0, 25),
				RE = S(35),
				RW = S(-35),
				L = S(-40, 0, -25),
				LE = S(35),
				LW = S(-35),
				W = S(-26),
				N = S(16),
			}),
		},
	},
	release = {
		{ 0.05, lunge(0.8, { R = S(-55, 0, 20), RE = S(10), L = S(-45, 0, -20), LE = S(10), W = S(-30), N = S(20) }) },
		{ 0.3, lunge(0.6, { R = S(-50, 0, 20), RE = S(10), L = S(-40, 0, -20), LE = S(10), W = S(-26), N = S(18) }) },
		{ 0.6, { R = S(10, 0, 10), RE = S(20), L = S(10, 0, -10), LE = S(20), W = S(-6) } },
		{ 0.9, {} },
	},
}

-- ===== Epic wave 2: Crystal Shock (picked by each spell's Config Pose) =====

-- Crystal Shock Bolt (Source RightHand): the right palm turned up at the chest, the left hand cupped over it while
-- the quartz point grows; then the right arm thrown straight out, palm first
POSES.CrystalShockBolt = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{ R = S(45, 25, 15), RE = S(95), RW = S(-60), L = S(55, -35, -5), LE = S(100), W = S(5, -14), N = S(14) },
		},
		{
			1,
			{
				R = S(40, 28, 18),
				RE = S(105),
				RW = S(-65),
				L = S(52, -40, -5),
				LE = S(105),
				W = S(7, -22),
				N = S(18, 6),
			},
		},
	},
	release = {
		{
			0.05,
			lunge(
				0.85,
				{ R = S(92, 6, 0), RE = S(0), RW = S(-20), L = S(20, 0, -35), LE = S(30), W = S(-12, 16), N = S(0, -6) }
			),
		},
		{ 0.25, lunge(0.6, { R = S(88, 6, 0), RE = S(8), RW = S(-12), L = S(15, 0, -28), LE = S(30), W = S(-8, 10) }) },
		{ 0.55, crouch(0.2, { R = S(45, 5, 5), RE = S(25), L = S(10, 0, -15), LE = S(25), W = S(2) }) },
		{ 0.9, {} },
	},
}

-- Crystal Shock Slam (Source Ground): a hop with both fists raised high over the head; then a deep crouch, both
-- fists driven down into the floor together
POSES.CrystalShockSlam = {
	charge = {
		{ 0, {} },
		{ 0.5, { R = S(160, 10, 15), RE = S(45), L = S(160, -10, -15), LE = S(45), W = S(10), N = S(-12) } },
		{ 1, { R = S(175, 12, 12), RE = S(55), L = S(175, -12, -12), LE = S(55), W = S(14), N = S(-16) } },
	},
	release = {
		{ 0.05, crouch(0.95, { R = S(20, 10, 5), RE = S(0), L = S(20, -10, -5), LE = S(0), W = S(-42), N = S(16) }) },
		{ 0.3, crouch(0.85, { R = S(22, 10, 5), RE = S(5), L = S(22, -10, -5), LE = S(5), W = S(-38), N = S(14) }) },
		{ 0.75, crouch(0.3, { R = S(30, 5, 5), RE = S(20), L = S(30, -5, -5), LE = S(20), W = S(-10) }) },
		{ 1.15, {} },
	},
}

-- Crystal Shock Beam (Source RightHand): the right arm drawn back, palm open at the shoulder, the left hand on the
-- right forearm; then the right arm thrust straight out, the left hand still bracing it
POSES.CrystalShockBeam = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.2, {
				R = S(60, -20, 40),
				RE = S(100),
				RW = S(-50),
				L = S(70, -45, -10),
				LE = S(90),
				W = S(6, -20),
				N = S(0, 10),
			}),
		},
		{
			1,
			crouch(0.3, {
				R = S(55, -25, 45),
				RE = S(110),
				RW = S(-55),
				L = S(72, -50, -10),
				LE = S(95),
				W = S(8, -28),
				N = S(0, 14),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(
				0.7,
				{ R = S(92, 4, 0), RE = S(0), RW = S(-25), L = S(80, -30, -5), LE = S(55), W = S(-8, 14), N = S(0, -6) }
			),
		},
		{ 0.4, lunge(0.6, { R = S(90, 4, 0), RE = S(5), RW = S(-22), L = S(78, -28, -5), LE = S(55), W = S(-6, 12) }) },
		{ 0.85, crouch(0.2, { R = S(45, 5, 5), RE = S(25), L = S(30, -10, -10), LE = S(30), W = S(2) }) },
		{ 1.2, {} },
	},
}

-- Crystal Shock Orb (Source BothHands): both palms facing each other at the chest, then drawn back to the right
-- side as the geode swells; then both palms shoved forward together
POSES.CrystalShockOrb = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(
				0.2,
				{ R = S(65, 35, 20), RE = S(65), RW = S(10), L = S(70, -25, -15), LE = S(70), W = S(6, -16), N = S(-6) }
			),
		},
		{
			1,
			crouch(0.35, {
				R = S(60, 45, 25),
				RE = S(70),
				RW = S(15),
				L = S(72, -15, -10),
				LE = S(80),
				W = S(8, -30),
				N = S(-8, 10),
			}),
		},
	},
	release = {
		{
			0.07,
			lunge(
				0.9,
				{ R = S(95, 12, 0), RE = S(5), RW = S(-15), L = S(95, -12, 0), LE = S(5), W = S(-12, 10), N = S(-4) }
			),
		},
		{ 0.25, lunge(0.8, { R = S(90, 12, 0), RE = S(10), L = S(90, -12, 0), LE = S(10), W = S(-8, 6) }) },
		{ 0.6, crouch(0.2, { R = S(50, 5, 5), RE = S(25), L = S(50, -5, -5), LE = S(25), W = S(2) }) },
		{ 1, {} },
	},
}

-- Crystal Shock Wall (Source Ground): a crouch, both palms pushed down at the ground; then both arms flung up as
-- the crystals erupt
POSES.CrystalShockWall = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.6, {
				R = S(40, 20, 10),
				RE = S(30),
				RW = S(60),
				L = S(40, -20, -10),
				LE = S(30),
				LW = S(60),
				W = S(-25),
				N = S(12),
			}),
		},
		{
			1,
			crouch(0.8, {
				R = S(30, 20, 12),
				RE = S(25),
				RW = S(70),
				L = S(30, -20, -12),
				LE = S(25),
				LW = S(70),
				W = S(-32),
				N = S(16),
			}),
		},
	},
	release = {
		{
			0.05,
			{
				R = S(150, 10, 25),
				RE = S(15),
				RW = S(-20),
				L = S(150, -10, -25),
				LE = S(15),
				LW = S(-20),
				W = S(10),
				N = S(-12),
			},
		},
		{ 0.35, { R = S(140, 10, 25), RE = S(20), L = S(140, -10, -25), LE = S(20), W = S(8), N = S(-8) } },
		{ 0.75, crouch(0.2, { R = S(40, 5, 10), RE = S(20), L = S(40, -5, -10), LE = S(20), W = S(0) }) },
		{ 1.1, {} },
	},
}

-- Crystal Shock Rain (Source BothHands): both palms together at the chest as the geode grows; then both arms thrust
-- straight up to the sky, and brought down and out toward the spot
POSES.CrystalShockRain = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{
				R = S(70, 35, 15),
				RE = S(80),
				RW = S(10),
				L = S(70, -35, -15),
				LE = S(80),
				LW = S(10),
				W = S(6),
				N = S(-4),
			},
		},
		{
			1,
			crouch(0.2, {
				R = S(75, 40, 15),
				RE = S(85),
				RW = S(15),
				L = S(75, -40, -15),
				LE = S(85),
				LW = S(15),
				W = S(8),
				N = S(-8),
			}),
		},
	},
	release = {
		{ 0.05, { R = S(178, -5, 8), RE = S(0), RW = S(-15), L = S(178, 5, -8), LE = S(0), W = S(16), N = S(-24) } },
		{ 0.3, { R = S(170, -5, 10), RE = S(5), RW = S(-15), L = S(170, 5, -10), LE = S(5), W = S(14), N = S(-20) } },
		{ 0.6, lunge(0.3, { R = S(95, 0, 35), RE = S(10), L = S(95, 0, -35), LE = S(10), W = S(-6), N = S(4) }) },
		{ 1, {} },
	},
}

-- Crystal Shock Hook (Source RightHand): the right arm drawn back at the shoulder, palm forward, the left arm out
-- for balance; then the arm whipped forward to throw the claw, and a short pull back as it catches
POSES.CrystalShockHook = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{ R = S(95, -35, 50), RE = S(80), RW = S(-30), L = S(45, 0, -40), LE = S(20), W = S(4, -22), N = S(0, 14) },
		},
		{
			1,
			{
				R = S(100, -40, 55),
				RE = S(90),
				RW = S(-35),
				L = S(50, 0, -45),
				LE = S(20),
				W = S(6, -30),
				N = S(0, 20),
			},
		},
	},
	release = {
		{
			0.05,
			lunge(
				0.8,
				{ R = S(90, 8, 0), RE = S(5), RW = S(-10), L = S(20, 0, -40), LE = S(30), W = S(-14, 18), N = S(0, -6) }
			),
		},
		{ 0.25, crouch(0.3, { R = S(65, 5, 10), RE = S(45), L = S(25, 0, -35), LE = S(30), W = S(6, 6) }) },
		{ 0.6, { R = S(30, 0, 10), RE = S(25), L = S(10, 0, -20), LE = S(20), W = S(0) } },
		{ 0.95, {} },
	},
}

-- Crystal Shock Dash (Source Feet): a low lunge, chest forward, the right hand dragged back low along the ground
-- and the left arm forward; then a drive forward into the dash, both arms swept back
POSES.CrystalShockDash = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(
				0.5,
				{ R = S(-30, 0, 30), RE = S(15), RW = S(40), L = S(40, 0, -20), LE = S(40), W = S(-20, 10), N = S(12) }
			),
		},
		{
			1,
			crouch(
				0.65,
				{ R = S(-40, 0, 35), RE = S(10), RW = S(50), L = S(45, 0, -25), LE = S(45), W = S(-28, 14), N = S(18) }
			),
		},
	},
	release = {
		{ 0.05, lunge(0.85, { R = S(-60, 0, 35), RE = S(10), L = S(-50, 0, -35), LE = S(10), W = S(-32), N = S(22) }) },
		{ 0.3, lunge(0.6, { R = S(-50, 0, 30), RE = S(10), L = S(-45, 0, -30), LE = S(10), W = S(-26), N = S(18) }) },
		{ 0.6, { R = S(10, 0, 10), RE = S(20), L = S(10, 0, -10), LE = S(20), W = S(-6) } },
		{ 0.9, {} },
	},
}

-- ===== Epic wave 2: Dark Flame (picked by each spell's Config Pose) =====

-- Dark Flame Bolt (Source RightHand): the right hand drawn back low by the hip, palm up, as the black fire catches,
-- the left hand forward for aim; then a fast sidearm throw across the body
POSES.DarkFlameBolt = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{ R = S(-15, -10, 30), RE = S(55), RW = S(-25), L = S(65, 20, 0), LE = S(30), W = S(2, -28), N = S(0, 18) },
		},
		{
			1,
			{ R = S(-25, -15, 35), RE = S(65), RW = S(-30), L = S(70, 25, 0), LE = S(25), W = S(4, -36), N = S(0, 24) },
		},
	},
	release = {
		{
			0.05,
			lunge(0.75, {
				R = S(88, 20, 0),
				RE = S(0),
				RW = S(5),
				L = S(20, 0, -40),
				LE = S(40),
				W = S(-10, 28),
				N = S(0, -10),
			}),
		},
		{ 0.22, lunge(0.55, { R = S(75, 25, 0), RE = S(8), L = S(18, 0, -40), LE = S(35), W = S(-8, 22) }) },
		{ 0.55, { R = S(35, 0, 10), RE = S(20), L = S(10, 0, -20), LE = S(20), W = S(-2, 4) } },
		{ 0.9, {} },
	},
}

-- Dark Flame Slam (Source Ground): both fists raised over the head, burning, up on the toes; then a deep crouch with
-- both fists driven into the floor in front of the feet
POSES.DarkFlameSlam = {
	charge = {
		{ 0, {} },
		{ 0.5, { R = S(160, 10, 20), RE = S(45), L = S(160, -10, -20), LE = S(45), W = S(8, 0), N = S(-10) } },
		{ 1, { R = S(170, 15, 15), RE = S(60), L = S(170, -15, -15), LE = S(60), W = S(12, 0), N = S(-14) } },
	},
	release = {
		{
			0.05,
			crouch(1, { R = S(40, 15, 5), RE = S(0), L = S(40, -15, -5), LE = S(0), W = S(-48), N = S(20) }),
		},
		{ 0.35, crouch(0.9, { R = S(42, 15, 8), RE = S(5), L = S(42, -15, -8), LE = S(5), W = S(-44), N = S(16) }) },
		{ 0.8, crouch(0.3, { R = S(30, 10, 10), RE = S(20), L = S(30, -10, -10), LE = S(20), W = S(-10) }) },
		{ 1.2, {} },
	},
}

-- Dark Flame Beam (Source BothHands): both palms cupped together by the right hip, the body coiled away from the
-- aim; then both arms thrust straight out together, palms open, feet braced, held while the beam pours
POSES.DarkFlameBeam = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.25, { R = S(15, -25, 25), RE = S(75), RW = S(-30), L = S(35, -55, 0), LE = S(85), W = S(2, -36) }),
		},
		{
			1,
			crouch(0.35, { R = S(10, -30, 30), RE = S(85), RW = S(-35), L = S(30, -60, 0), LE = S(95), W = S(4, -44) }),
		},
	},
	release = {
		{
			0.05,
			lunge(
				1,
				{ R = S(90, 12, 0), RE = S(0), RW = S(-20), L = S(90, -12, 0), LE = S(0), LW = S(-20), W = S(-10, 4) }
			),
		},
		{
			"hold",
			lunge(
				0.8,
				{ R = S(88, 12, 0), RE = S(4), RW = S(-18), L = S(88, -12, 0), LE = S(4), LW = S(-18), W = S(-6) }
			),
		},
		{ 0.25, crouch(0.2, { R = S(55, 8, 0), RE = S(25), L = S(55, -8, 0), LE = S(25), W = S(2) }) },
		{ 0.5, {} },
	},
}

-- Dark Flame Orb (Source BothHands): both hands held apart at the chest, cupping a growing ball, leaning back
-- under its weight; then both arms shove it forward with a step
POSES.DarkFlameOrb = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{
				R = S(55, -15, 30),
				RE = S(70),
				RW = S(-20),
				L = S(55, 15, -30),
				LE = S(70),
				LW = S(-20),
				W = S(10),
				N = S(-6),
			},
		},
		{
			1,
			{
				R = S(60, -20, 38),
				RE = S(75),
				RW = S(-25),
				L = S(60, 20, -38),
				LE = S(75),
				LW = S(-25),
				W = S(14),
				N = S(-8),
			},
		},
	},
	release = {
		{
			0.06,
			lunge(
				0.9,
				{ R = S(95, 14, 0), RE = S(5), RW = S(-25), L = S(95, -14, 0), LE = S(5), LW = S(-25), W = S(-14) }
			),
		},
		{ 0.3, lunge(0.6, { R = S(85, 12, 5), RE = S(12), L = S(85, -12, -5), LE = S(12), W = S(-10) }) },
		{ 0.65, { R = S(40, 0, 10), RE = S(25), L = S(40, 0, -10), LE = S(25), W = S(-2) } },
		{ 1, {} },
	},
}

-- Dark Flame Wall (Source Ground): crouched, both palms pressed down toward the floor as the seam splits open; then
-- both arms thrown up and forward, palms out, as the curtain of black fire roars up
POSES.DarkFlameWall = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(
				0.5,
				{ R = S(45, 5, 15), RE = S(15), RW = S(45), L = S(45, -5, -15), LE = S(15), LW = S(45), W = S(-24) }
			),
		},
		{
			1,
			crouch(0.7, {
				R = S(40, 5, 18),
				RE = S(10),
				RW = S(55),
				L = S(40, -5, -18),
				LE = S(10),
				LW = S(55),
				W = S(-32),
				N = S(8),
			}),
		},
	},
	release = {
		{
			0.06,
			lunge(
				0.35,
				{ R = S(135, 8, 12), RE = S(8), RW = S(-45), L = S(135, -8, -12), LE = S(8), LW = S(-45), W = S(10) }
			),
		},
		{
			0.35,
			{ R = S(120, 8, 12), RE = S(15), RW = S(-35), L = S(120, -8, -12), LE = S(15), LW = S(-35), W = S(6) },
		},
		{ 0.75, { R = S(50, 0, 10), RE = S(25), L = S(50, 0, -10), LE = S(25), W = S(2) } },
		{ 1.1, {} },
	},
}

-- Dark Flame Rain (Source BothHands): both hands raised high together over the head, palms touching round the
-- black fire; then flung apart and up, and swept down and out over the circle
POSES.DarkFlameRain = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{
				R = S(160, -15, -10),
				RE = S(40),
				RW = S(-20),
				L = S(160, 15, 10),
				LE = S(40),
				LW = S(-20),
				W = S(10),
				N = S(-16),
			},
		},
		{
			1,
			{
				R = S(170, -20, -12),
				RE = S(45),
				RW = S(-25),
				L = S(170, 20, 12),
				LE = S(45),
				LW = S(-25),
				W = S(14),
				N = S(-22),
			},
		},
	},
	release = {
		{ 0.05, { R = S(175, -5, 25), RE = S(0), RW = S(-10), L = S(175, 5, -25), LE = S(0), W = S(16), N = S(-26) } },
		{ 0.3, { R = S(165, -5, 30), RE = S(5), L = S(165, 5, -30), LE = S(5), W = S(14), N = S(-20) } },
		{ 0.6, lunge(0.3, { R = S(95, 0, 45), RE = S(10), L = S(95, 0, -45), LE = S(10), W = S(-6), N = S(4) }) },
		{ 1, {} },
	},
}

-- Dark Flame Hook (Source RightHand): the right hand drawn back high over the shoulder like a spear-thrower, the
-- left arm pointing at the target; then the arm whips forward to throw, and a short pull back as it catches
POSES.DarkFlameHook = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{ R = S(140, -40, 40), RE = S(70), RW = S(-25), L = S(85, 25, 0), LE = S(10), W = S(4, -28), N = S(0, 18) },
		},
		{
			1,
			{ R = S(150, -45, 45), RE = S(80), RW = S(-30), L = S(90, 30, 0), LE = S(5), W = S(6, -36), N = S(0, 24) },
		},
	},
	release = {
		{
			0.05,
			lunge(
				0.8,
				{ R = S(88, 8, 0), RE = S(0), RW = S(10), L = S(25, 0, -40), LE = S(30), W = S(-14, 22), N = S(0, -6) }
			),
		},
		{ 0.25, crouch(0.3, { R = S(65, 5, 10), RE = S(50), L = S(25, 0, -35), LE = S(30), W = S(6, 6) }) },
		{ 0.6, { R = S(30, 0, 10), RE = S(25), L = S(10, 0, -20), LE = S(20), W = S(0) } },
		{ 0.95, {} },
	},
}

-- Dark Flame Dash (Source Feet): a low sprinter's crouch, the right hand touching the floor, the left arm back;
-- on the release a drive forward into the dash, chest low, both arms thrown back
POSES.DarkFlameDash = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(
				0.6,
				{ R = S(55, 0, 5), RE = S(10), RW = S(30), L = S(-30, 0, -20), LE = S(20), W = S(-30), N = S(14) }
			),
		},
		{
			1,
			crouch(
				0.8,
				{ R = S(65, 0, 5), RE = S(5), RW = S(40), L = S(-40, 0, -25), LE = S(15), W = S(-38), N = S(20) }
			),
		},
	},
	release = {
		{ 0.05, lunge(0.9, { R = S(-55, 0, 30), RE = S(10), L = S(-55, 0, -30), LE = S(10), W = S(-34), N = S(22) }) },
		{ 0.3, lunge(0.6, { R = S(-45, 0, 28), RE = S(10), L = S(-45, 0, -28), LE = S(10), W = S(-26), N = S(18) }) },
		{ 0.6, { R = S(10, 0, 10), RE = S(20), L = S(10, 0, -10), LE = S(20), W = S(-6) } },
		{ 0.9, {} },
	},
}

-- ===== Epic wave 2: Geyser (picked by each spell's Config Pose) =====

-- Geyser Bolt (Source RightHand): the right palm held low and cupped, drawing water up off the floor, the left hand
-- held over it; on the release the right palm is thrust straight out, the left pulled back
POSES.GeyserBolt = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.3, { R = S(30, 10, 18), RE = S(60), RW = S(35), L = S(40, -40, -10), LE = S(80), W = S(6, -18) }),
		},
		{
			1,
			crouch(0.4, {
				R = S(25, 10, 20),
				RE = S(70),
				RW = S(40),
				L = S(45, -45, -10),
				LE = S(90),
				W = S(8, -24),
				N = S(0, 12),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(
				0.9,
				{ R = S(95, 8, 0), RE = S(0), RW = S(-15), L = S(20, 0, -30), LE = S(30), W = S(-12, 14), N = S(0, -6) }
			),
		},
		{ 0.25, lunge(0.6, { R = S(90, 8, 0), RE = S(8), RW = S(-10), L = S(15, 0, -25), LE = S(30), W = S(-8, 10) }) },
		{ 0.55, crouch(0.2, { R = S(45, 5, 5), RE = S(25), L = S(10, 0, -15), LE = S(25), W = S(2) }) },
		{ 0.9, {} },
	},
}

-- Geyser Slam (Source Ground): a hop with both palms raised high over the head, the ground boiling under the feet;
-- then a deep crouch, both palms slapped flat down onto the floor
POSES.GeyserSlam = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{ R = S(160, 22, 10), RE = S(40), RW = S(-30), L = S(160, -22, -10), LE = S(40), LW = S(-30), W = S(10) },
		},
		{
			1,
			{
				R = S(172, 26, 8),
				RE = S(50),
				RW = S(-40),
				L = S(172, -26, -8),
				LE = S(50),
				LW = S(-40),
				W = S(14),
				N = S(-14),
			},
		},
	},
	release = {
		{
			0.05,
			crouch(0.95, {
				R = S(20, 20, 0),
				RE = S(0),
				RW = S(-70),
				L = S(20, -20, 0),
				LE = S(0),
				LW = S(-70),
				W = S(-44),
				N = S(16),
			}),
		},
		{
			0.35,
			crouch(
				0.9,
				{ R = S(22, 20, 0), RE = S(5), RW = S(-65), L = S(22, -20, 0), LE = S(5), LW = S(-65), W = S(-40) }
			),
		},
		{ 0.8, crouch(0.3, { R = S(30, 8, 5), RE = S(20), L = S(30, -8, -5), LE = S(20), W = S(-10) }) },
		{ 1.2, {} },
	},
}

-- Geyser Beam (Source BothHands): palms facing each other in front of the chest round the boiling ball; then both
-- palms pushed straight out together and braced while the jet roars
POSES.GeyserBeam = {
	charge = {
		{ 0, {} },
		{
			0.4,
			crouch(
				0.2,
				{ R = S(70, 30), RE = S(70), RW = S(0, -40), L = S(70, -30), LE = S(70), LW = S(0, 40), W = S(4) }
			),
		},
		{
			1,
			crouch(
				0.3,
				{ R = S(78, 34), RE = S(62), RW = S(0, -50), L = S(78, -34), LE = S(62), LW = S(0, 50), W = S(8, -6) }
			),
		},
	},
	release = {
		{
			0.05,
			lunge(
				1,
				{ R = S(90, 12, 0), RE = S(0), RW = S(-20), L = S(90, -12, 0), LE = S(0), LW = S(-20), W = S(-10) }
			),
		},
		{
			"hold",
			crouch(
				0.4,
				{ R = S(88, 12, 0), RE = S(4), RW = S(-18), L = S(88, -12, 0), LE = S(4), LW = S(-18), W = S(6) }
			),
		},
		{ 0.25, crouch(0.2, { R = S(55, 8, 0), RE = S(25), L = S(55, -8, 0), LE = S(25), W = S(4) }) },
		{ 0.5, {} },
	},
}

-- Geyser Orb (Source BothHands): both hands held apart low at the hip under the heavy ball of water, knees bent;
-- on the release both arms heave it forward and up
POSES.GeyserOrb = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.4, {
				R = S(30, 30, 25),
				RE = S(55),
				RW = S(30),
				L = S(30, -30, -25),
				LE = S(55),
				LW = S(30),
				W = S(8, -10),
			}),
		},
		{
			1,
			crouch(0.55, {
				R = S(25, 32, 28),
				RE = S(65),
				RW = S(35),
				L = S(25, -32, -28),
				LE = S(65),
				LW = S(35),
				W = S(12, -14),
				N = S(8),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(
				0.9,
				{ R = S(105, 14, 0), RE = S(5), RW = S(-25), L = S(105, -14, 0), LE = S(5), LW = S(-25), W = S(-14) }
			),
		},
		{ 0.3, lunge(0.6, { R = S(100, 12, 0), RE = S(10), L = S(100, -12, 0), LE = S(10), W = S(-10) }) },
		{ 0.65, crouch(0.2, { R = S(50, 8, 5), RE = S(25), L = S(50, -8, -5), LE = S(25), W = S(2) }) },
		{ 1, {} },
	},
}

-- Geyser Wall (Source Ground): a crouch, both palms pressed down at the boiling ground; on the release both arms are
-- flung up and apart as the vents roar up
POSES.GeyserWall = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.5, { R = S(40, 15, 10), RE = S(20), RW = S(-60), L = S(40, -15, -10), LE = S(20), W = S(-20) }),
		},
		{
			1,
			crouch(
				0.7,
				{ R = S(30, 15, 10), RE = S(15), RW = S(-70), L = S(30, -15, -10), LE = S(15), W = S(-28), N = S(-8) }
			),
		},
	},
	release = {
		{
			0.06,
			crouch(
				0.2,
				{ R = S(140, 20, 30), RE = S(10), RW = S(-20), L = S(140, -20, -30), LE = S(10), W = S(10), N = S(-8) }
			),
		},
		{ 0.35, { R = S(130, 20, 28), RE = S(15), RW = S(-20), L = S(130, -20, -28), LE = S(15), W = S(8) } },
		{ 0.75, { R = S(50, 0, 10), RE = S(25), L = S(50, 0, -10), LE = S(25), W = S(2) } },
		{ 1.1, {} },
	},
}

-- Geyser Rain (Source BothHands): both hands raised high in front, palms up under the boiling ball; on the release
-- both arms fling it straight up, then sweep down and out over the aimed circle
POSES.GeyserRain = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{
				R = S(115, -10, 20),
				RE = S(40),
				RW = S(-40),
				L = S(115, 10, -20),
				LE = S(40),
				LW = S(-40),
				W = S(8),
				N = S(-10),
			},
		},
		{
			1,
			{
				R = S(125, -12, 22),
				RE = S(45),
				RW = S(-50),
				L = S(125, 12, -22),
				LE = S(45),
				LW = S(-50),
				W = S(10),
				N = S(-14),
			},
		},
	},
	release = {
		{ 0.05, { R = S(178, -5, 10), RE = S(0), RW = S(-15), L = S(178, 5, -10), LE = S(0), W = S(16), N = S(-24) } },
		{ 0.3, { R = S(170, -5, 12), RE = S(5), RW = S(-15), L = S(170, 5, -12), LE = S(5), W = S(14), N = S(-20) } },
		{
			0.6,
			lunge(
				0.3,
				{ R = S(95, 0, 35), RE = S(10), RW = S(-50), L = S(95, 0, -35), LE = S(10), LW = S(-50), W = S(-6) }
			),
		},
		{ 1, {} },
	},
}

-- Geyser Hook (Source RightHand): the right arm drawn back at the shoulder, palm forward round the boiling knot, the
-- left hand reaching forward; then the right arm whipped forward, a short pull back as it catches
POSES.GeyserHook = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.25, {
				R = S(60, -40, 30),
				RE = S(90),
				RW = S(-30),
				L = S(60, 30, -10),
				LE = S(50),
				W = S(4, -25),
				N = S(0, 12),
			}),
		},
		{
			1,
			crouch(0.35, {
				R = S(70, -50, 35),
				RE = S(100),
				RW = S(-35),
				L = S(65, 35, -10),
				LE = S(55),
				W = S(6, -30),
				N = S(0, 16),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(0.8, {
				R = S(100, 10, 0),
				RE = S(5),
				RW = S(-15),
				L = S(-15, 0, -25),
				LE = S(20),
				W = S(-8, 18),
				N = S(0, -6),
			}),
		},
		{
			0.2,
			lunge(0.6, { R = S(95, 10, 0), RE = S(10), RW = S(-10), L = S(-10, 0, -25), LE = S(20), W = S(-6, 14) }),
		},
		{
			0.45,
			crouch(
				0.3,
				{ R = S(70, 5, 5), RE = S(60), RW = S(0), L = S(20, 0, -20), LE = S(30), W = S(8, -6), N = S(-6) }
			),
		},
		{ 0.85, {} },
	},
}

-- Geyser Dash (Source Feet): a low crouch with the weight on the back foot, both palms pushed back and down at the
-- boiling ground; on the release a lunge forward into the dash, both arms swept back like riding the jet
POSES.GeyserDash = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.45, {
				R = S(-35, 0, 25),
				RE = S(10),
				RW = S(-50),
				L = S(-35, 0, -25),
				LE = S(10),
				LW = S(-50),
				W = S(-18),
				N = S(10),
			}),
		},
		{
			1,
			crouch(0.6, {
				R = S(-45, 0, 28),
				RE = S(8),
				RW = S(-60),
				L = S(-45, 0, -28),
				LE = S(8),
				LW = S(-60),
				W = S(-26),
				N = S(16),
			}),
		},
	},
	release = {
		{ 0.05, lunge(0.8, { R = S(-55, 0, 25), RE = S(10), L = S(-50, 0, -25), LE = S(10), W = S(-28), N = S(18) }) },
		{ 0.3, lunge(0.6, { R = S(-50, 0, 25), RE = S(10), L = S(-45, 0, -25), LE = S(10), W = S(-24), N = S(16) }) },
		{ 0.6, { R = S(10, 0, 10), RE = S(20), L = S(10, 0, -10), LE = S(20), W = S(-6) } },
		{ 0.9, {} },
	},
}

-- ===== Epic wave 3: Glacier (picked by each spell's Config Pose; Glacier Slam's pose is the pilot's) =====

-- Glacier Bolt (Source RightHand): the right palm drawn back low with a shard of glacier ice forming in it, the
-- left hand held over it; on the release the right palm is thrust straight out, the left pulled back
POSES.GlacierBolt = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.3, { R = S(30, 10, 18), RE = S(60), RW = S(35), L = S(40, -40, -10), LE = S(80), W = S(6, -18) }),
		},
		{
			1,
			crouch(0.4, {
				R = S(25, 10, 20),
				RE = S(70),
				RW = S(40),
				L = S(45, -45, -10),
				LE = S(90),
				W = S(8, -24),
				N = S(0, 12),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(
				0.9,
				{ R = S(95, 8, 0), RE = S(0), RW = S(-15), L = S(20, 0, -30), LE = S(30), W = S(-12, 14), N = S(0, -6) }
			),
		},
		{ 0.25, lunge(0.6, { R = S(90, 8, 0), RE = S(8), RW = S(-10), L = S(15, 0, -25), LE = S(30), W = S(-8, 10) }) },
		{ 0.55, crouch(0.2, { R = S(45, 5, 5), RE = S(25), L = S(10, 0, -15), LE = S(25), W = S(2) }) },
		{ 0.9, {} },
	},
}

-- Glacier Beam (Source BothHands): palms facing each other in front of the chest round the chunk of ice; then both
-- palms pushed straight out together and braced while the ice pours out
POSES.GlacierBeam = {
	charge = {
		{ 0, {} },
		{
			0.4,
			crouch(
				0.2,
				{ R = S(70, 30), RE = S(70), RW = S(0, -40), L = S(70, -30), LE = S(70), LW = S(0, 40), W = S(4) }
			),
		},
		{
			1,
			crouch(
				0.3,
				{ R = S(78, 34), RE = S(62), RW = S(0, -50), L = S(78, -34), LE = S(62), LW = S(0, 50), W = S(8, -6) }
			),
		},
	},
	release = {
		{
			0.05,
			lunge(
				1,
				{ R = S(90, 12, 0), RE = S(0), RW = S(-20), L = S(90, -12, 0), LE = S(0), LW = S(-20), W = S(-10) }
			),
		},
		{
			"hold",
			crouch(
				0.4,
				{ R = S(88, 12, 0), RE = S(4), RW = S(-18), L = S(88, -12, 0), LE = S(4), LW = S(-18), W = S(6) }
			),
		},
		{ 0.25, crouch(0.2, { R = S(55, 8, 0), RE = S(25), L = S(55, -8, 0), LE = S(25), W = S(4) }) },
		{ 0.5, {} },
	},
}

-- Glacier Orb (Source BothHands): both hands held apart low at the hip under the heavy boulder of ice, knees bent;
-- then both arms heave it up and forward
POSES.GlacierOrb = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.4, {
				R = S(30, 30, 25),
				RE = S(55),
				RW = S(30),
				L = S(30, -30, -25),
				LE = S(55),
				LW = S(30),
				W = S(8, -10),
			}),
		},
		{
			1,
			crouch(0.55, {
				R = S(25, 32, 28),
				RE = S(65),
				RW = S(35),
				L = S(25, -32, -28),
				LE = S(65),
				LW = S(35),
				W = S(12, -14),
				N = S(8),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(
				0.9,
				{ R = S(105, 14, 0), RE = S(5), RW = S(-25), L = S(105, -14, 0), LE = S(5), LW = S(-25), W = S(-14) }
			),
		},
		{ 0.3, lunge(0.6, { R = S(100, 12, 0), RE = S(10), L = S(100, -12, 0), LE = S(10), W = S(-10) }) },
		{ 0.65, crouch(0.2, { R = S(50, 8, 5), RE = S(25), L = S(50, -8, -5), LE = S(25), W = S(2) }) },
		{ 1, {} },
	},
}

-- Glacier Wall (Source Ground): a crouch, both palms pressed down on the frosting ground; on the release both arms
-- are heaved up and the rampart of spikes bursts out of the ground
POSES.GlacierWall = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.5, { R = S(40, 15, 10), RE = S(20), RW = S(-60), L = S(40, -15, -10), LE = S(20), W = S(-20) }),
		},
		{
			1,
			crouch(
				0.7,
				{ R = S(30, 15, 10), RE = S(15), RW = S(-70), L = S(30, -15, -10), LE = S(15), W = S(-28), N = S(-8) }
			),
		},
	},
	release = {
		{
			0.06,
			crouch(
				0.2,
				{ R = S(140, 20, 30), RE = S(10), RW = S(-20), L = S(140, -20, -30), LE = S(10), W = S(10), N = S(-8) }
			),
		},
		{ 0.35, { R = S(130, 20, 28), RE = S(15), RW = S(-20), L = S(130, -20, -28), LE = S(15), W = S(8) } },
		{ 0.75, { R = S(50, 0, 10), RE = S(25), L = S(50, 0, -10), LE = S(25), W = S(2) } },
		{ 1.1, {} },
	},
}

-- Glacier Rain (Source BothHands): both hands raised high in front, palms up under the chunk of ice; on the release
-- both arms fling it up into the sky, then sweep down at the circle
POSES.GlacierRain = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{
				R = S(115, -10, 20),
				RE = S(40),
				RW = S(-40),
				L = S(115, 10, -20),
				LE = S(40),
				LW = S(-40),
				W = S(8),
				N = S(-10),
			},
		},
		{
			1,
			{
				R = S(125, -12, 22),
				RE = S(45),
				RW = S(-50),
				L = S(125, 12, -22),
				LE = S(45),
				LW = S(-50),
				W = S(10),
				N = S(-14),
			},
		},
	},
	release = {
		{ 0.05, { R = S(178, -5, 10), RE = S(0), RW = S(-15), L = S(178, 5, -10), LE = S(0), W = S(16), N = S(-24) } },
		{ 0.3, { R = S(170, -5, 12), RE = S(5), RW = S(-15), L = S(170, 5, -12), LE = S(5), W = S(14), N = S(-20) } },
		{
			0.6,
			lunge(
				0.3,
				{ R = S(95, 0, 35), RE = S(10), RW = S(-50), L = S(95, 0, -35), LE = S(10), LW = S(-50), W = S(-6) }
			),
		},
		{ 1, {} },
	},
}

-- Glacier Hook (Source RightHand): the right arm drawn back at the shoulder, palm forward round the ice shard; on
-- the release the arm whips forward and throws the claw
POSES.GlacierHook = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.25, {
				R = S(60, -40, 30),
				RE = S(90),
				RW = S(-30),
				L = S(60, 30, -10),
				LE = S(50),
				W = S(4, -25),
				N = S(0, 12),
			}),
		},
		{
			1,
			crouch(0.35, {
				R = S(70, -50, 35),
				RE = S(100),
				RW = S(-35),
				L = S(65, 35, -10),
				LE = S(55),
				W = S(6, -30),
				N = S(0, 16),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(0.8, {
				R = S(100, 10, 0),
				RE = S(5),
				RW = S(-15),
				L = S(-15, 0, -25),
				LE = S(20),
				W = S(-8, 18),
				N = S(0, -6),
			}),
		},
		{
			0.2,
			lunge(0.6, { R = S(95, 10, 0), RE = S(10), RW = S(-10), L = S(-10, 0, -25), LE = S(20), W = S(-6, 14) }),
		},
		{
			0.45,
			crouch(
				0.3,
				{ R = S(70, 5, 5), RE = S(60), RW = S(0), L = S(20, 0, -20), LE = S(30), W = S(8, -6), N = S(-6) }
			),
		},
		{ 0.85, {} },
	},
}

-- Glacier Dash (Source Feet): a low crouch, weight on the back foot, both palms pushed back and down at the
-- frosting ground; on the release a lunge forward into the skate, both arms swept back
POSES.GlacierDash = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.45, {
				R = S(-35, 0, 25),
				RE = S(10),
				RW = S(-50),
				L = S(-35, 0, -25),
				LE = S(10),
				LW = S(-50),
				W = S(-18),
				N = S(10),
			}),
		},
		{
			1,
			crouch(0.6, {
				R = S(-45, 0, 28),
				RE = S(8),
				RW = S(-60),
				L = S(-45, 0, -28),
				LE = S(8),
				LW = S(-60),
				W = S(-26),
				N = S(16),
			}),
		},
	},
	release = {
		{ 0.05, lunge(0.8, { R = S(-55, 0, 25), RE = S(10), L = S(-50, 0, -25), LE = S(10), W = S(-28), N = S(18) }) },
		{ 0.3, lunge(0.6, { R = S(-50, 0, 25), RE = S(10), L = S(-45, 0, -25), LE = S(10), W = S(-24), N = S(16) }) },
		{ 0.6, { R = S(10, 0, 10), RE = S(20), L = S(10, 0, -10), LE = S(20), W = S(-6) } },
		{ 0.9, {} },
	},
}

-- ===== Epic wave 3: Freeze (picked by each spell's Config Pose) =====
-- Freeze is water turning to ice, so its Epics share the Geyser family's water-drawing poses (the same hand work:
-- drawing water up into the palm, between the palms, over the raised hands, off the floor round the feet). PROPOSAL:
-- own poses later if the owner wants them to differ.
POSES.FreezeBolt = POSES.GeyserBolt -- the right palm cupped low, thrust straight out
POSES.FreezeSlam = POSES.GeyserSlam -- a hop, palms raised, then both palms slapped flat on the floor
POSES.FreezeBeam = POSES.GeyserBeam -- palms facing round the ball, then both pushed out
POSES.FreezeOrb = POSES.GeyserOrb -- both hands low under the heavy ball, heaved forward
POSES.FreezeRain = POSES.GeyserRain -- both hands raised high, flung up, then swept down at the circle
POSES.FreezeHook = POSES.GeyserHook -- the right arm drawn back at the shoulder, whipped forward
POSES.FreezeDash = POSES.GeyserDash -- a low crouch, palms pushed back, then a lunge into the dash

-- ===== Epic wave 3: Frostbite (picked by each spell's Config Pose) =====
-- The Rare (POSES.Frostbite) gathers its cold breath with both hands cupped at the mouth, head bowed, shoulders
-- hunched; the Epics keep that hunched, huddled-against-the-cold feel.

-- Frostbite Bolt (Source RightHand): the right hand raised by the mouth, palm up, head bowed over it; then a straight
-- snapping throw
POSES.FrostbiteBolt = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{ R = S(100, 40, 0), RE = S(120), RW = S(-30), L = S(30, 0, -15), LE = S(40), W = S(-4, -10), N = S(18) },
		},
		{
			1,
			{ R = S(105, 45, 0), RE = S(128), RW = S(-35), L = S(35, 0, -18), LE = S(45), W = S(-8, -14), N = S(24) },
		},
	},
	release = {
		{
			0.05,
			lunge(
				0.8,
				{ R = S(92, 4, 0), RE = S(0), RW = S(-15), L = S(25, 0, -35), LE = S(30), W = S(-14, 14), N = S(-4) }
			),
		},
		{
			0.25,
			lunge(0.55, { R = S(86, 4, 0), RE = S(10), RW = S(-10), L = S(20, 0, -30), LE = S(30), W = S(-8, 8) }),
		},
		{ 0.55, crouch(0.15, { R = S(40, 5, 5), RE = S(25), L = S(10, 0, -15), LE = S(25) }) },
		{ 0.9, {} },
	},
}

-- Frostbite Slam (Source Ground): both fists drawn up to the chest, head bowed, shoulders hunched against the cold,
-- up on the toes; then a deep crouch, both fists driven into the floor
POSES.FrostbiteSlam = {
	charge = {
		{ 0, {} },
		{ 0.45, { R = S(80, 35, 10), RE = S(130), L = S(80, -35, -10), LE = S(130), W = S(-6), N = S(20) } },
		{
			1,
			{
				Root = Down(-0.25),
				R = S(95, 40, 10),
				RE = S(140),
				L = S(95, -40, -10),
				LE = S(140),
				W = S(-8),
				N = S(26),
			},
		},
	},
	release = {
		{
			0.05,
			crouch(0.95, {
				R = S(25, 10, 8),
				RE = S(0),
				RW = S(30),
				L = S(25, -10, -8),
				LE = S(0),
				LW = S(30),
				W = S(-45),
				N = S(18),
			}),
		},
		{ 0.3, crouch(0.85, { R = S(25, 10, 8), RE = S(5), L = S(25, -10, -8), LE = S(5), W = S(-40), N = S(16) }) },
		{ 0.75, crouch(0.3, { R = S(30, 5, 5), RE = S(20), L = S(30, -5, -5), LE = S(20), W = S(-10) }) },
		{ 1.15, {} },
	},
}

-- Frostbite Beam (Source BothHands): the Rare's huddle (both palms cupped at the mouth, head bowed into them); then
-- both arms thrust straight out together and held while the beam pours
POSES.FrostbiteBeam = {
	charge = POSES.Frostbite.charge,
	release = {
		{
			0.05,
			lunge(1, {
				R = S(90, 10, 0),
				RE = S(0),
				RW = S(-15),
				L = S(90, -10, 0),
				LE = S(0),
				LW = S(-15),
				W = S(-12),
				N = S(4),
			}),
		},
		{
			"hold",
			lunge(0.8, {
				R = S(88, 10, 0),
				RE = S(4),
				RW = S(-12),
				L = S(88, -10, 0),
				LE = S(4),
				LW = S(-12),
				W = S(-8),
				N = S(6),
			}),
		},
		{ 0.25, crouch(0.2, { R = S(55, 8, 0), RE = S(25), L = S(55, -8, 0), LE = S(25), W = S(2) }) },
		{ 0.5, {} },
	},
}

-- Frostbite Orb (Source BothHands): both hands held apart at the chest, cupping a growing ball, leaning back; then
-- both arms heave it forward
POSES.FrostbiteOrb = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{
				R = S(70, 30, 30),
				RE = S(70),
				RW = S(-20),
				L = S(70, -30, -30),
				LE = S(70),
				LW = S(-20),
				W = S(10),
				N = S(10),
			},
		},
		{
			1,
			{
				R = S(75, 25, 40),
				RE = S(65),
				RW = S(-25),
				L = S(75, -25, -40),
				LE = S(65),
				LW = S(-25),
				W = S(16),
				N = S(14),
			},
		},
	},
	release = {
		{
			0.06,
			lunge(
				0.9,
				{ R = S(95, 15, 10), RE = S(10), RW = S(-20), L = S(95, -15, -10), LE = S(10), LW = S(-20), W = S(-16) }
			),
		},
		{ 0.3, lunge(0.6, { R = S(85, 12, 10), RE = S(15), L = S(85, -12, -10), LE = S(15), W = S(-10) }) },
		{ 0.6, crouch(0.15, { R = S(40, 5, 5), RE = S(25), L = S(40, -5, -5), LE = S(25) }) },
		{ 0.95, {} },
	},
}

-- Frostbite Wall (Source Ground): a crouch, both palms pressed down at the ground before the feet, head bowed; then
-- both arms swept up as the wall rises
POSES.FrostbiteWall = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.5, {
				R = S(40, 15, 5),
				RE = S(20),
				RW = S(60),
				L = S(40, -15, -5),
				LE = S(20),
				LW = S(60),
				W = S(-25),
				N = S(15),
			}),
		},
		{
			1,
			crouch(0.7, {
				R = S(35, 15, 5),
				RE = S(15),
				RW = S(70),
				L = S(35, -15, -5),
				LE = S(15),
				LW = S(70),
				W = S(-32),
				N = S(18),
			}),
		},
	},
	release = {
		{
			0.08,
			{
				R = S(150, 10, 10),
				RE = S(20),
				RW = S(-30),
				L = S(150, -10, -10),
				LE = S(20),
				LW = S(-30),
				W = S(8),
				N = S(-10),
			},
		},
		{ 0.4, { R = S(140, 8, 10), RE = S(25), L = S(140, -8, -10), LE = S(25), W = S(5), N = S(-6) } },
		{ 0.75, { R = S(40, 5, 5), RE = S(25), L = S(40, -5, -5), LE = S(25) } },
		{ 1.05, {} },
	},
}

-- Frostbite Rain (Source BothHands): both hands cupped together high over the head, face turned up; then flung apart
-- and swept down at the circle
POSES.FrostbiteRain = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{
				R = S(160, 25, 0),
				RE = S(40),
				RW = S(-20),
				L = S(160, -25, 0),
				LE = S(40),
				LW = S(-20),
				W = S(8),
				N = S(-20),
			},
		},
		{
			1,
			{
				R = S(170, 30, 0),
				RE = S(45),
				RW = S(-25),
				L = S(170, -30, 0),
				LE = S(45),
				LW = S(-25),
				W = S(10),
				N = S(-26),
			},
		},
	},
	release = {
		{ 0.06, { R = S(150, 0, 50), RE = S(5), L = S(150, 0, -50), LE = S(5), W = S(4), N = S(-12) } },
		{
			0.3,
			lunge(0.4, {
				R = S(60, 0, 45),
				RE = S(10),
				RW = S(-30),
				L = S(60, 0, -45),
				LE = S(10),
				LW = S(-30),
				W = S(-14),
				N = S(10),
			}),
		},
		{ 0.65, crouch(0.15, { R = S(35, 0, 20), RE = S(20), L = S(35, 0, -20), LE = S(20) }) },
		{ 1, {} },
	},
}

-- Frostbite Hook (Source RightHand): the right hand drawn back by the ear, fingers hooked like a claw, the left arm
-- reaching toward the target; then the right arm whipped forward
POSES.FrostbiteHook = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{
				R = S(120, -30, 50),
				RE = S(110),
				RW = S(40),
				L = S(85, -10, 0),
				LE = S(10),
				W = S(6, -24),
				N = S(6, 10),
			},
		},
		{
			1,
			{ R = S(125, -35, 55), RE = S(120), RW = S(50), L = S(88, -10, 0), LE = S(5), W = S(8, -30), N = S(8, 14) },
		},
	},
	release = {
		{
			0.04,
			lunge(
				0.85,
				{ R = S(95, 6, 0), RE = S(0), RW = S(30), L = S(20, 0, -35), LE = S(35), W = S(-14, 18), N = S(-4) }
			),
		},
		{ 0.25, lunge(0.6, { R = S(88, 6, 0), RE = S(10), RW = S(40), L = S(15, 0, -30), LE = S(35), W = S(-8, 10) }) },
		{ 0.6, crouch(0.15, { R = S(45, 5, 5), RE = S(30), L = S(10, 0, -15), LE = S(25) }) },
		{ 0.95, {} },
	},
}

-- Frostbite Dash (Source Feet): a low lean forward, both arms swept back, head down; then a lunge into the dash
POSES.FrostbiteDash = {
	charge = {
		{ 0, {} },
		{ 0.5, crouch(0.45, { R = S(-35, 0, 15), RE = S(20), L = S(-35, 0, -15), LE = S(20), W = S(-25), N = S(15) }) },
		{ 1, crouch(0.6, { R = S(-45, 0, 18), RE = S(15), L = S(-45, 0, -18), LE = S(15), W = S(-32), N = S(18) }) },
	},
	release = {
		{ 0.05, lunge(0.8, { R = S(-50, 0, 20), RE = S(10), L = S(-50, 0, -20), LE = S(10), W = S(-30), N = S(10) }) },
		{ 0.35, lunge(0.5, { R = S(-30, 0, 15), RE = S(20), L = S(-30, 0, -15), LE = S(20), W = S(-18) }) },
		{ 0.7, crouch(0.15, { R = S(10, 0, 10), RE = S(20), L = S(10, 0, -10), LE = S(20) }) },
		{ 1, {} },
	},
}

CastPose.Poses = POSES

-- which pose a spell uses
-- ===== Epic wave 3: Blizzard (picked by each spell's Config Pose) =====

-- Blizzard Bolt (Source RightHand): the right palm cupped up at the shoulder, the left hand circling over it while
-- the snow knot whirls together; then the right arm flung straight forward, palm first
POSES.BlizzardBolt = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{ R = S(60, -15, 35), RE = S(100), RW = S(-55), L = S(70, -40, -5), LE = S(95), W = S(4, -16), N = S(6) },
		},
		{
			1,
			{
				R = S(58, -20, 40),
				RE = S(110),
				RW = S(-60),
				L = S(80, -45, -5),
				LE = S(90),
				W = S(6, -24),
				N = S(8, 8),
			},
		},
	},
	release = {
		{
			0.05,
			lunge(
				0.85,
				{ R = S(92, 6, 0), RE = S(0), RW = S(-20), L = S(20, 0, -40), LE = S(30), W = S(-12, 18), N = S(0, -6) }
			),
		},
		{ 0.25, lunge(0.6, { R = S(88, 6, 0), RE = S(8), RW = S(-12), L = S(15, 0, -30), LE = S(30), W = S(-8, 10) }) },
		{ 0.55, crouch(0.2, { R = S(45, 5, 5), RE = S(25), L = S(10, 0, -15), LE = S(25), W = S(2) }) },
		{ 0.9, {} },
	},
}

-- Blizzard Slam (Source Ground): a hop with both arms swept up and round overhead, whirling the storm; then a deep
-- crouch, both palms slammed flat on the floor
POSES.BlizzardSlam = {
	charge = {
		{ 0, {} },
		{ 0.4, { R = S(120, -10, 55), RE = S(25), L = S(120, 10, -55), LE = S(25), W = S(8, 12), N = S(-14) } },
		{ 1, { R = S(170, -15, 12), RE = S(40), L = S(170, 15, -12), LE = S(40), W = S(12, -10), N = S(-20) } },
	},
	release = {
		{
			0.05,
			crouch(0.95, {
				R = S(30, 15, 10),
				RE = S(0),
				RW = S(60),
				L = S(30, -15, -10),
				LE = S(0),
				LW = S(60),
				W = S(-42),
				N = S(16),
			}),
		},
		{ 0.3, crouch(0.85, { R = S(30, 15, 10), RE = S(5), L = S(30, -15, -10), LE = S(5), W = S(-38), N = S(14) }) },
		{ 0.75, crouch(0.3, { R = S(30, 5, 5), RE = S(20), L = S(30, -5, -5), LE = S(20), W = S(-10) }) },
		{ 1.15, {} },
	},
}

-- Blizzard Beam (Source RightHand): the right arm drawn back, palm open at the shoulder, the left hand on the right
-- forearm; then the right arm thrust straight out into the gale, the left hand bracing it, leaning into the wind
POSES.BlizzardBeam = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.2, {
				R = S(60, -20, 40),
				RE = S(100),
				RW = S(-50),
				L = S(70, -45, -10),
				LE = S(90),
				W = S(6, -20),
				N = S(0, 10),
			}),
		},
		{
			1,
			crouch(0.3, {
				R = S(55, -25, 45),
				RE = S(110),
				RW = S(-55),
				L = S(72, -50, -10),
				LE = S(95),
				W = S(8, -28),
				N = S(0, 14),
			}),
		},
	},
	release = {
		{
			0.05,
			lunge(0.8, {
				R = S(92, 4, 0),
				RE = S(0),
				RW = S(-25),
				L = S(82, -30, -5),
				LE = S(55),
				W = S(-10, 14),
				N = S(0, -6),
			}),
		},
		{ 0.4, lunge(0.7, { R = S(90, 4, 0), RE = S(5), RW = S(-22), L = S(80, -28, -5), LE = S(55), W = S(-8, 12) }) },
		{ 0.85, crouch(0.2, { R = S(45, 5, 5), RE = S(25), L = S(30, -10, -10), LE = S(30), W = S(2) }) },
		{ 1.2, {} },
	},
}

-- Blizzard Orb (Source BothHands): both palms facing each other at the chest, circling round each other as the storm
-- ball whirls up between them; then both palms shoved forward together
POSES.BlizzardOrb = {
	charge = {
		{ 0, {} },
		{
			0.35,
			crouch(
				0.2,
				{ R = S(80, 30, 20), RE = S(60), RW = S(10), L = S(55, -30, -15), LE = S(80), W = S(6, -10), N = S(-4) }
			),
		},
		{
			0.7,
			crouch(
				0.25,
				{ R = S(55, 30, 20), RE = S(80), RW = S(10), L = S(80, -30, -15), LE = S(60), W = S(6, 10), N = S(-4) }
			),
		},
		{
			1,
			crouch(0.35, {
				R = S(68, 35, 22),
				RE = S(72),
				RW = S(12),
				L = S(68, -35, -22),
				LE = S(72),
				LW = S(12),
				W = S(8, -6),
				N = S(-6),
			}),
		},
	},
	release = {
		{
			0.07,
			lunge(
				0.9,
				{ R = S(95, 12, 0), RE = S(5), RW = S(-15), L = S(95, -12, 0), LE = S(5), W = S(-12, 6), N = S(-4) }
			),
		},
		{ 0.25, lunge(0.8, { R = S(90, 12, 0), RE = S(10), L = S(90, -12, 0), LE = S(10), W = S(-8, 4) }) },
		{ 0.6, crouch(0.2, { R = S(50, 5, 5), RE = S(25), L = S(50, -5, -5), LE = S(25), W = S(2) }) },
		{ 1, {} },
	},
}

-- Blizzard Wall (Source Ground): a crouch, both palms pushed down at the ground; then both arms flung up and out as the
-- gale whips up out of the floor
POSES.BlizzardWall = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(0.6, {
				R = S(40, 20, 10),
				RE = S(30),
				RW = S(60),
				L = S(40, -20, -10),
				LE = S(30),
				LW = S(60),
				W = S(-25),
				N = S(12),
			}),
		},
		{
			1,
			crouch(0.8, {
				R = S(30, 20, 12),
				RE = S(25),
				RW = S(70),
				L = S(30, -20, -12),
				LE = S(25),
				LW = S(70),
				W = S(-32),
				N = S(16),
			}),
		},
	},
	release = {
		{
			0.05,
			{
				R = S(150, 10, 40),
				RE = S(15),
				RW = S(-20),
				L = S(150, -10, -40),
				LE = S(15),
				LW = S(-20),
				W = S(10),
				N = S(-12),
			},
		},
		{ 0.35, { R = S(140, 10, 40), RE = S(20), L = S(140, -10, -40), LE = S(20), W = S(8), N = S(-8) } },
		{ 0.75, crouch(0.2, { R = S(40, 5, 10), RE = S(20), L = S(40, -5, -10), LE = S(20), W = S(0) }) },
		{ 1.1, {} },
	},
}

-- Blizzard Hook (Source RightHand): the right arm drawn back at the shoulder, palm forward, the left hand circling over
-- it; then the arm whipped forward to throw the knot, and a short pull back as it catches
POSES.BlizzardHook = {
	charge = {
		{ 0, {} },
		{
			0.5,
			{
				R = S(95, -35, 50),
				RE = S(80),
				RW = S(-30),
				L = S(70, -30, -10),
				LE = S(70),
				W = S(4, -22),
				N = S(0, 14),
			},
		},
		{
			1,
			{
				R = S(100, -40, 55),
				RE = S(90),
				RW = S(-35),
				L = S(75, -35, -10),
				LE = S(75),
				W = S(6, -30),
				N = S(0, 20),
			},
		},
	},
	release = {
		{
			0.05,
			lunge(
				0.8,
				{ R = S(90, 8, 0), RE = S(5), RW = S(-10), L = S(20, 0, -40), LE = S(30), W = S(-14, 18), N = S(0, -6) }
			),
		},
		{ 0.25, crouch(0.3, { R = S(65, 5, 10), RE = S(45), L = S(25, 0, -35), LE = S(30), W = S(6, 6) }) },
		{ 0.6, { R = S(30, 0, 10), RE = S(25), L = S(10, 0, -20), LE = S(20), W = S(0) } },
		{ 0.95, {} },
	},
}

-- Blizzard Dash (Source Feet): a low crouch, weight on the back foot, both arms swept back like a skier; then a drive
-- forward into the gust, arms trailing behind
POSES.BlizzardDash = {
	charge = {
		{ 0, {} },
		{
			0.5,
			crouch(
				0.5,
				{ R = S(-30, 0, 25), RE = S(15), RW = S(30), L = S(-30, 0, -25), LE = S(15), W = S(-18), N = S(12) }
			),
		},
		{
			1,
			crouch(
				0.65,
				{ R = S(-45, 0, 30), RE = S(10), RW = S(40), L = S(-45, 0, -30), LE = S(10), W = S(-26), N = S(18) }
			),
		},
	},
	release = {
		{ 0.05, lunge(0.85, { R = S(-65, 0, 30), RE = S(10), L = S(-60, 0, -30), LE = S(10), W = S(-32), N = S(22) }) },
		{ 0.3, lunge(0.6, { R = S(-55, 0, 28), RE = S(10), L = S(-50, 0, -28), LE = S(10), W = S(-26), N = S(18) }) },
		{ 0.6, { R = S(10, 0, 10), RE = S(20), L = S(10, 0, -10), LE = S(20), W = S(-6) } },
		{ 0.9, {} },
	},
}

local BY_SPELL = {
	ArcaneBolt = "Bolt",
	IceShards = "Shards",
	ArcaneOrb = "Orb",
	ArcaneHook = "Hook",
	WindGust = "Gust",
	Splash = "Splash",
	ForceSlam = "Slam",
	FlameBurst = "Stream",
	RockPillar = "RockPillar",
	ArcaneWall = "Wall",
	Zap = "Zap",
	ArcaneBeam = "Beam",
	ArcaneDash = "Dash",
	ShadowCloud = "ShadowCloud",
	Flash = "Flash",
	ArcaneRain = "ArcaneRain",
	-- combos use their Form's pose
	AirBlast = "AirBlast",
	CycloneSlam = "CycloneSlam",
	Fireball = "Fireball",
	IceSpear = "IceSpear",
	StoneBullet = "StoneBullet",
	WaterBullet = "WaterBullet",
	FlameRing = "FlameRing",
	FrostNova = "FrostNova",
	FireWall = "FireWall",
	IceWall = "IceWall",
	StoneWall = "StoneWall",
	WindWall = "WindWall",
	Waterfall = "Waterfall",
	Earthquake = "Earthquake",
	WaveSlam = "WaveSlam",
	Bubble = "Bubble",
	FireWhip = "FireWhip",
	IceChain = "IceChain",
	GaleLasso = "GaleLasso",
	StoneFist = "StoneFist",
	WaterWhip = "WaterWhip",
	BlazeOrb = "BlazeOrb",
	FrostOrb = "FrostOrb",
	WindOrb = "WindOrb",
	BoulderRoll = "BoulderRoll",
	FlameBeam = "FlameBeam",
	LightningBeam = "LightningBeam",
	BallLightning = "BallLightning",
	ShockWhip = "ShockWhip",
	FreezeRay = "FreezeRay",
	JetStream = "JetStream",
	WaterJet = "WaterJet",
	SpikeLine = "SpikeLine",
	Burrow = "Burrow",
	GaleDash = "GaleDash",
	WaveRide = "WaveRide",
	BlazeDash = "BlazeDash",
	IceSlide = "IceSlide",
	Thunderbolt = "Thunderbolt",
	LightningDash = "LightningDash",
	ThunderSlam = "ThunderSlam",
	ElectricFence = "ElectricFence",
	MeteorShower = "MeteorShower",
	Hailstorm = "Hailstorm",
	LightningStrikes = "LightningStrikes",
	Downdraft = "Downdraft",
	Rockfall = "Rockfall",
	Downpour = "Downpour",
	-- Light (Phase E): Sunray, Star Orb, Light Barrier, Light Tether and Blink use their Form's pose (Config Pose)
	LightArrow = "LightArrow",
	RadiantSlam = "RadiantSlam",
	Starfall = "Starfall",
	-- Phase E, the Shadow row
	ShadowBolt = "ShadowBolt",
	ShadowBurst = "ShadowBurst",
	VoidBeam = "VoidBeam",
	DarkOrb = "DarkOrb",
	ShadowVeil = "ShadowVeil",
	Nightfall = "Nightfall",
	ShadowGrab = "ShadowGrab",
	ShadowStep = "ShadowStep",
	-- Rare: Frost Reactions (Freeze's pose "FreezeBlock" also comes from its Config Pose)
	CrystalShock = "CrystalShock",
	Blizzard = "Blizzard",
	Glacier = "Glacier",
	Freeze = "FreezeBlock",
	Frostbite = "Frostbite",
	Prism = "Prism",
	Block = "Block",
}

local JOINTS = {
	Root = { "LowerTorso", "Root" },
	W = { "UpperTorso", "Waist" },
	N = { "Head", "Neck" },
	R = { "RightUpperArm", "RightShoulder" },
	L = { "LeftUpperArm", "LeftShoulder" },
	RE = { "RightLowerArm", "RightElbow" },
	LE = { "LeftLowerArm", "LeftElbow" },
	RW = { "RightHand", "RightWrist" },
	LW = { "LeftHand", "LeftWrist" },
	RH = { "RightUpperLeg", "RightHip" },
	LH = { "LeftUpperLeg", "LeftHip" },
	RK = { "RightLowerLeg", "RightKnee" },
	LK = { "LeftLowerLeg", "LeftKnee" },
}

local LEAD = 0.07 -- seconds of the swing that happen before the spell is released

type Key = { t: number, j: { [string]: CFrame }, snap: boolean }
type Active = { keys: { Key }, t0: number, last: { [string]: CFrame } }
local active: { [Model]: Active } = {}
local rest: { [Motor6D]: CFrame } = {}

local function motor(char: Model, joint: string): Motor6D?
	local spec = JOINTS[joint]
	local p = char:FindFirstChild(spec[1])
	return p and p:FindFirstChild(spec[2]) :: Motor6D?
end

local function restOf(m: Motor6D): CFrame
	local r = rest[m]
	if not r then
		r = m.C0
		rest[m] = r
		m.Destroying:Connect(function()
			rest[m] = nil
		end)
	end
	return r
end

-- Lay out a pose's keys on one timeline (seconds from the key press).
local function build(pose, windUp: number, hold: number): { Key }
	-- the swing starts a moment before the release, so the hand points at the target right when the
	-- spell leaves it (the spell comes *out of the hand*)
	local lead = math.min(LEAD, windUp * 0.4)
	local swingFrom = windUp - lead
	local keys: { Key } = {}
	for _, k in ipairs(pose.charge) do
		table.insert(keys, { t = k[1] * swingFrom, j = k[2], snap = false })
	end
	local last = swingFrom
	local holdAdded = 0
	for i, k in ipairs(pose.release) do
		local t
		if k[1] == "hold" then
			holdAdded = hold
			t = keys[#keys].t + hold
		else
			t = swingFrom + lead + k[1] - 0.05 + holdAdded -- the first release key (0.05) lands on the release
		end
		if t <= last then
			t = last + 0.01
		end
		last = t
		table.insert(keys, { t = t, j = k[2], snap = i == 1 })
	end
	return keys
end

local function sample(keys: { Key }, t: number): { [string]: CFrame }?
	if t >= keys[#keys].t then
		return nil
	end
	if t <= keys[1].t then
		return keys[1].j
	end
	for i = 1, #keys - 1 do
		local a, b = keys[i], keys[i + 1]
		if t <= b.t then
			local k = (t - a.t) / math.max(b.t - a.t, 1e-3)
			if b.snap then
				k = 1 - (1 - k) ^ 3 -- the release: all the speed at the start
			else
				k = k * k * (3 - 2 * k)
			end
			local out = {}
			for name in pairs(JOINTS) do
				local ja, jb = a.j[name], b.j[name]
				if ja or jb then
					out[name] = (ja or CFrame.identity):Lerp(jb or CFrame.identity, k)
				end
			end
			return out
		end
	end
	return nil
end

local function apply(char: Model, offsets: { [string]: CFrame }?)
	for name in pairs(JOINTS) do
		local m = motor(char, name)
		if m then
			m.C0 = restOf(m) * ((offsets and offsets[name]) or CFrame.identity)
		end
	end
end

-- A punch (Source "RightFist"): no wrist bend, the fist stays in line with the forearm (the poses tipped a wand).
local function straightWrist(keys: { Key }): { Key }
	local out = {}
	for i, k in ipairs(keys) do
		local j = k.j
		if j.RW then
			j = table.clone(j)
			j.RW = nil
		end
		out[i] = { t = k.t, j = j, snap = k.snap }
	end
	return out
end

-- Play the cast animation of a spell. Starts at the key press (the charge); timing comes from Config.
function CastPose.play(char: Model?, spellId: string, windUpOverride: number?)
	if not char then
		return
	end
	local spell = Config.Spells.List[spellId]
	local name = BY_SPELL[spellId] or (spell and spell.Pose) or (spell and spell.Form)
	local pose = name and POSES[name]
	if not pose or not spell then
		return
	end
	local windUp = windUpOverride or spell.WindUp or 0
	if spell.Form == "Deflect" then
		windUp = 0
	end
	local hold = (spell.StreamTime or spell.BeamTime or 0)
	local keys = build(pose, windUp, hold)
	if CastPoint.sourceOf(spellId) == "RightFist" then
		keys = straightWrist(keys)
	end
	active[char] = { keys = keys, t0 = os.clock(), last = {} }
end

-- A hit cancelled the cast: blend from wherever the body is back to rest in 0.15 s.
function CastPose.cancel(char: Model)
	local a = active[char]
	if not a then
		return
	end
	local now = os.clock() - a.t0
	local from = sample(a.keys, now) or {}
	active[char] = {
		keys = { { t = 0, j = from, snap = false }, { t = 0.15, j = {}, snap = false } },
		t0 = os.clock(),
		last = {},
	}
end

function CastPose.isPlaying(char: Model): boolean
	return active[char] ~= nil
end

function CastPose.start()
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for char, a in pairs(active) do
			if char.Parent == nil then
				active[char] = nil
				continue
			end
			local offsets = sample(a.keys, now - a.t0)
			if char:GetAttribute("Ragdolled") then
				offsets = nil
			end
			apply(char, offsets)
			if not offsets then
				active[char] = nil
			end
		end
	end)
end

return CastPose
