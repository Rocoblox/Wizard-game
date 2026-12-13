-- Full-body clips for the Legendaries (played by LegendAnim). Each clip is built from its spell's Config timing,
-- so the body stays in step with the server when a number changes.
--
-- Seraph's Verdict (owner 2026-12-13: the coolest abilities in the game, "top of the line animations", the sword
-- "properly held and swings properly"). Choreography, times from the key press (Config: WindUp, RiseTime, HoverTime,
-- DiveTime; impact = their sum):
--   summon  a small dip, then the right hand thrusts up to the sky, back arched, head up, the left arm out low; light
--           gathers; the sword forms in the raised fist pointing up; a big sweeping flourish brings it down and out
--   rise    arms spread like wings, the sword held out to the side point-down, legs trailing, toes pointed
--   hover   both hands swing the sword up overhead (the left hand on the grip under the right), the blade hanging
--           down behind the back; the back arches, the legs tuck, coiling hardest just before the dive
--   dive    a whip of an overhead chop: the body pitches forward, the arms snap down through the front
--   land    a superhero landing: right knee down, left foot planted, the sword driven point-first into the ground in
--           both hands, head bowed; a settle, the head lifts, the sword shatters, the angel stands
-- The sword: one blade 7 x 0.9 long; the right hand holds the grip RIGHT_GRIP below the crossguard, the left hand
-- LEFT_GRIP below it. "grip" turns the sword in the fist (degrees): 0 = the blade square to the forearm (a hammer
-- grip, pointing where the knuckles face); - tips the blade toward the fingertips (down the arm line), + toward the
-- elbow.

local LegendClips = {}

local rad = math.rad

local function P(x: number?, y: number?, z: number?, px: number?, py: number?, pz: number?)
	return { x or 0, y or 0, z or 0, px or 0, py or 0, pz or 0 }
end

-- ===== Seraph's Verdict =====

local Seraph = {}
LegendClips.Seraph = Seraph

Seraph.SWORD_SCALE = 0.9
Seraph.RIGHT_GRIP = 0.7 -- studs below the crossguard (scale 1)
Seraph.LEFT_GRIP = 1.4
-- sword +Y (the blade) along the hand's -Z, the edges toward the thumb and the little finger
local BASE = CFrame.Angles(rad(-90), 0, 0) * CFrame.Angles(0, rad(90), 0)

-- the sword's origin (centre of the crossguard) for a right hand at `hand` turning the sword by `grip` degrees
function Seraph.swordFrame(hand: CFrame, grip: number): CFrame
	return hand
		* CFrame.new(0, -0.05, 0)
		* CFrame.Angles(rad(grip), 0, 0)
		* BASE
		* CFrame.new(0, Seraph.RIGHT_GRIP * Seraph.SWORD_SCALE, 0)
end

-- where the left hand holds the grip, and how it is turned (like the right fist)
function Seraph.leftGrip(hand: CFrame, grip: number): (Vector3, CFrame)
	local sword = Seraph.swordFrame(hand, grip)
	local at = sword * CFrame.new(0, -Seraph.LEFT_GRIP * Seraph.SWORD_SCALE, 0)
	local handRot = hand * CFrame.Angles(rad(grip), 0, 0)
	return at.Position, handRot - handRot.Position
end

function Seraph.build(s)
	local W, R, H, D = s.WindUp, s.RiseTime, s.HoverTime, s.DiveTime
	local tr = W -- rise starts
	local th = W + R -- hover starts
	local td = th + H -- dive starts
	local ti = td + D -- impact
	local keys = {
		{ 0, { grip = -90 } },
		-- summon: the dip
		{
			W * 0.16,
			{
				Root = P(0, 0, 0, 0, -0.25),
				W = P(-8, -10),
				N = P(-6),
				R = P(-15, 0, 12),
				RE = P(35),
				L = P(-10, 0, -12),
				LE = P(20),
				RH = P(18),
				RK = P(-30),
				LH = P(12),
				LK = P(-25),
				grip = -90,
			},
		},
		-- the hand thrust up to the sky
		{
			W * 0.4,
			{
				Root = P(0, 0, 0, 0, 0.1),
				W = P(10, 12),
				N = P(28, 5),
				R = P(168, -8, 14),
				RE = P(8),
				RW = P(-15),
				L = P(35, 0, -50),
				LE = P(25),
				LW = P(10),
				RH = P(-4),
				RK = P(-6),
				LH = P(14),
				LK = P(-18),
				grip = -90,
			},
		},
		{
			W * 0.68,
			{
				Root = P(0, 0, 0, 0, 0.15),
				W = P(14, 14),
				N = P(32, 6),
				R = P(174, -6, 12),
				RE = P(4),
				RW = P(-20),
				L = P(40, 0, -58),
				LE = P(20),
				RH = P(-4),
				RK = P(-6),
				LH = P(14),
				LK = P(-18),
				grip = -90,
			},
		},
		-- the sword forms in the raised fist (Fx at 0.85 x WindUp)
		{
			W * 0.86,
			{
				Root = P(0, 0, 0, 0, 0.12),
				W = P(12, 12),
				N = P(24, 4),
				R = P(176, -6, 10),
				RE = P(10),
				RW = P(-5),
				L = P(40, 0, -58),
				LE = P(22),
				RH = P(-4),
				RK = P(-6),
				LH = P(14),
				LK = P(-18),
				grip = -90,
			},
		},
		-- the flourish: the sword sweeps down and out to the right as the feet leave the ground
		{
			tr,
			{
				W = P(4, -18),
				N = P(10, -10),
				R = P(60, -30, 70),
				RE = P(20),
				RW = P(10),
				L = P(20, 10, -60),
				LE = P(30),
				RH = P(10),
				RK = P(-20),
				LH = P(20),
				LK = P(-35),
				grip = -60,
			},
		},
		-- rise: arms spread, the sword out to the side point-down, legs trailing
		{
			tr + 0.22,
			{
				Root = P(6),
				W = P(12),
				N = P(18),
				R = P(15, 0, 72),
				RE = P(12),
				RW = P(5),
				L = P(15, 0, -72),
				LE = P(12),
				RH = P(-8),
				RK = P(-40),
				LH = P(22),
				LK = P(-65),
				grip = -80,
			},
		},
		{
			tr + R * 0.6,
			{
				Root = P(8),
				W = P(16),
				N = P(22),
				R = P(30, 0, 82),
				RE = P(18),
				L = P(30, 0, -82),
				LE = P(18),
				RH = P(-12),
				RK = P(-48),
				LH = P(18),
				LK = P(-75),
				grip = -85,
			},
		},
		-- both hands swing the sword up overhead
		{
			th - 0.15,
			{
				Root = P(8),
				W = P(18),
				N = P(14),
				R = P(125, 0, -45),
				RE = P(45),
				L = P(120, 0, 45),
				LE = P(55),
				RH = P(20),
				RK = P(-50),
				LH = P(30),
				LK = P(-60),
				grip = -40,
				twoHand = 0.4,
				aimX = 0,
				aimY = 0.5,
				aimZ = 0.85,
				aimW = 0.3,
			},
		},
		-- hover: overhead, the blade hanging behind the back
		{
			th,
			{
				Root = P(10),
				W = P(22),
				N = P(6),
				R = P(168, 0, -55),
				RE = P(60),
				L = P(165, 0, 55),
				LE = P(65),
				RH = P(35),
				RK = P(-75),
				LH = P(18),
				LK = P(-40),
				grip = -35, -- blade hanging down behind the back
				twoHand = 1,
				aimX = 0,
				aimY = -0.7,
				aimZ = 0.7,
				aimW = 1,
			},
		},
		{
			th + H * 0.52,
			{
				Root = P(12),
				W = P(26),
				N = P(4),
				R = P(172, 0, -55),
				RE = P(68),
				L = P(170, 0, 55),
				LE = P(72),
				RH = P(42),
				RK = P(-85),
				LH = P(24),
				LK = P(-50),
				grip = -50,
				twoHand = 1,
				aimX = 0,
				aimY = -0.75,
				aimZ = 0.65,
				aimW = 1,
			},
		},
		-- the coil, hardest right before the dive
		{
			td - 0.06,
			{
				Root = P(16, 0, 0, 0, 0.2),
				W = P(32),
				N = P(0),
				R = P(178, 0, -60),
				RE = P(80),
				L = P(175, 0, 60),
				LE = P(85),
				RH = P(55),
				RK = P(-100),
				LH = P(40),
				LK = P(-90),
				grip = -96, -- blade down the back, clear of the head
				twoHand = 1,
				aimX = 0,
				aimY = -0.6,
				aimZ = 0.8,
				aimW = 1,
			},
		},
		-- dive: the chop whips through the front
		{
			td + D * 0.6,
			{
				Root = P(-28),
				W = P(-18),
				N = P(-8),
				R = P(110, 25, -40),
				RE = P(20),
				L = P(105, -25, 40),
				LE = P(25),
				RH = P(-15),
				RK = P(-15),
				LH = P(5),
				LK = P(-20),
				grip = -10,
				twoHand = 1,
				aimX = 0,
				aimY = 0.6,
				aimZ = -0.8,
				aimW = 1,
			},
		},
		-- impact: the superhero landing, the sword driven into the ground
		{
			ti,
			{
				Root = P(-6, 0, 0, 0, -1.1),
				W = P(-20),
				N = P(-12),
				R = P(75, 25, -40),
				RE = P(30),
				RW = P(-75),
				L = P(75, -25, 40),
				LE = P(30),
				RH = P(-12),
				RK = P(-115),
				LH = P(88),
				LK = P(-95),
				grip = -94, -- hands at the chest, wrists bent, the blade straight down into the ground
				twoHand = 1,
				aimX = 0,
				aimY = -1,
				aimZ = -0.12,
				aimW = 1,
			},
		},
		{
			ti + 0.12,
			{
				Root = P(-8, 0, 0, 0, -1.3),
				W = P(-26),
				N = P(-20),
				R = P(73, 25, -40),
				RE = P(32),
				RW = P(-75),
				L = P(73, -25, 40),
				LE = P(32),
				RH = P(-12),
				RK = P(-118),
				LH = P(90),
				LK = P(-100),
				grip = -86,
				twoHand = 1,
				aimX = 0,
				aimY = -1,
				aimZ = -0.12,
				aimW = 1,
			},
		},
		-- hold; the head lifts
		{
			ti + 0.6,
			{
				Root = P(-4, 0, 0, 0, -1.15),
				W = P(-18),
				N = P(8),
				R = P(74, 25, -40),
				RE = P(30),
				RW = P(-74),
				L = P(74, -25, 40),
				LE = P(30),
				RH = P(-12),
				RK = P(-115),
				LH = P(88),
				LK = P(-95),
				grip = -98,
				twoHand = 1,
				aimX = 0,
				aimY = -1,
				aimZ = -0.12,
				aimW = 1,
			},
		},
		-- the sword shatters (Fx at impact + 0.9); the angel rises
		{
			ti + 0.95,
			{
				Root = P(-4, 0, 0, 0, -1.1),
				W = P(-17),
				N = P(8),
				R = P(74, 25, -40),
				RW = P(-74),
				RE = P(30),
				L = P(74, -25, 40),
				LE = P(30),
				RH = P(-12),
				RK = P(-112),
				LH = P(86),
				LK = P(-92),
				grip = -98,
				twoHand = 0.6,
				aimX = 0,
				aimY = -1,
				aimZ = -0.12,
				aimW = 1,
			},
		},
		{
			ti + 1.3,
			{
				Root = P(0, 0, 0, 0, -0.4),
				W = P(-6),
				N = P(2),
				R = P(10, 0, 12),
				RE = P(15),
				L = P(8, 0, -10),
				LE = P(12),
				RH = P(20),
				RK = P(-30),
				LH = P(15),
				LK = P(-25),
				grip = -70,
			},
		},
		{ ti + 1.7, { grip = -70 } },
	}
	return {
		keys = keys,
		length = ti + 1.75,
		blendIn = 0.1,
		blendOut = 0.35,
		defaults = { grip = 0, twoHand = 0, aimW = 0 },
		impact = ti,
		-- hovering: a slow breath and drift while in the air
		add = function(t: number)
			if t < tr or t > td then
				return nil
			end
			local k = math.min((t - tr) / 0.3, 1) * math.min((td - t) / 0.15, 1)
			local a = math.sin((t - tr) * 3.4) * k
			local b = math.sin((t - tr) * 2.1 + 1) * k
			return {
				W = { 1.6 * a, 2 * b },
				N = { -1.2 * a },
				R = { -2 * a },
				L = { -2 * a },
				RH = { 4 * b },
				LH = { -4 * b },
				RK = { -3 * a },
				LK = { 3 * a },
			}
		end,
		twoHand = function(frames, _t, ch)
			if not frames.RightHand then
				return nil
			end
			return Seraph.leftGrip(frames.RightHand, ch("grip"))
		end,
	}
end

-- ===== Reaper's Harvest =====
-- Choreography (vault Wizard Legendary Abilities.md "Legendary 2"; times from the key press, Config: WindUp,
-- RiseTime, HoverTime, SweepTime, ReapDelay):
--   summon  hunched, both hands low as smoke and iron pour up; the right hand rises and the scythe hardens in it,
--           held upright out to the side like a staff, head bowed
--   rise    the scythe across the body in both hands, legs dangling
--   hover   the scythe drawn back over the right shoulder, the chest turned away: coiling, hardest before the sweep
--   sweep   a full turn of the whole body (Root, add()), arms straight out to the right, the scythe flat
--   reap    the scythe swung up overhead, then driven point-first into the ground at the centre, a kneel; the head
--           lifts, the scythe crumbles, the demon stands
-- The scythe: origin = where the right hand grips; the shaft runs up +Y; the left hand LEFT_GRIP further up.

local Reaper = {}
LegendClips.Reaper = Reaper

Reaper.SCALE = 0.85
Reaper.LEFT_GRIP = 2.0 -- studs up the shaft from the right hand (scale 1)
Reaper.TURN = 90 -- degrees the scythe is turned about its shaft in the fist (where the blade faces)
-- + the clip's "turn" channel per pose: 180 = the blade faces the way the shaft points out of the fist's thumb side
-- (forward for the staff hold, up-forward overhead, down into the ground at the reap); 270 = the blade leads the
-- flat sweep

function Reaper.scytheFrame(hand: CFrame, grip: number, turn: number?): CFrame
	return hand
		* CFrame.new(0, -0.05, 0)
		* CFrame.Angles(rad(grip), 0, 0)
		* BASE
		* CFrame.Angles(0, rad(Reaper.TURN + (turn or 0)), 0)
end

function Reaper.leftGrip(hand: CFrame, grip: number): (Vector3, CFrame)
	local f = Reaper.scytheFrame(hand, grip)
	local at = f * CFrame.new(0, Reaper.LEFT_GRIP * Reaper.SCALE, 0)
	local handRot = hand * CFrame.Angles(rad(grip), 0, 0)
	return at.Position, handRot - handRot.Position
end

function Reaper.build(s)
	local W, R, H, Sw, Rd = s.WindUp, s.RiseTime, s.HoverTime, s.SweepTime, s.ReapDelay
	local tr = W
	local th = W + R
	local ts = th + H -- the sweep starts
	local te = ts + Sw -- the sweep ends
	local ti = te + Rd -- the reap
	local keys = {
		{ 0, { grip = -90, turn = 180 } },
		-- summon: hunched, hands low, palms down over the crack the smoke pours from
		{
			W * 0.2,
			{
				Root = P(-6, 0, 0, 0, -0.35),
				W = P(-18),
				N = P(-14),
				R = P(35, 0, 14),
				RE = P(45),
				RW = P(20),
				L = P(35, 0, -14),
				LE = P(45),
				LW = P(20),
				RH = P(22),
				RK = P(-35),
				LH = P(16),
				LK = P(-30),
				grip = -90,
				turn = 180,
			},
		},
		-- the right hand rises with the pouring iron
		{
			W * 0.6,
			{
				Root = P(-2, 0, 0, 0, -0.15),
				W = P(-6, 8),
				N = P(-6),
				R = P(75, -10, 20),
				RE = P(40),
				RW = P(-10),
				L = P(40, 0, -25),
				LE = P(50),
				LW = P(25),
				RH = P(10),
				RK = P(-15),
				LH = P(8),
				LK = P(-15),
				grip = -90,
				turn = 180,
			},
		},
		-- the scythe hardens (Fx at 0.85 x WindUp): held upright out to the side, head bowed, the left hand a claw
		{
			W * 0.9,
			{
				Root = P(0, 0, 0, 0, 0),
				W = P(-10, 6),
				N = P(-16),
				R = P(30, 0, 38),
				RE = P(35),
				L = P(12, 0, -22),
				LE = P(35),
				LW = P(30),
				RH = P(4),
				RK = P(-8),
				LH = P(6),
				LK = P(-10),
				grip = -90,
				turn = 180,
				aimX = 0,
				aimY = 1,
				aimZ = 0,
				aimW = 1,
			},
		},
		-- rise: the scythe across the body in both hands, legs dangling
		{
			tr + R * 0.5,
			{
				Root = P(-6),
				W = P(-4),
				N = P(-4),
				R = P(45, 0, 18),
				RE = P(75),
				L = P(70, 0, -8),
				LE = P(70),
				RH = P(12),
				RK = P(-30),
				LH = P(-4),
				LK = P(-45),
				grip = -60,
				turn = 180,
				twoHand = 1,
				aimX = -0.55,
				aimY = 0.8,
				aimZ = 0.1,
				aimW = 1,
			},
		},
		-- hover: drawn back over the right shoulder
		{
			th + 0.1,
			{
				Root = P(-4, -10),
				W = P(2, -40),
				N = P(-4, 30),
				R = P(65, 0, 50),
				RE = P(60),
				L = P(85, -20, 25),
				LE = P(65),
				RH = P(14),
				RK = P(-32),
				LH = P(-2),
				LK = P(-48),
				grip = -50,
				turn = 270,
				twoHand = 1,
				aimX = 0.6,
				aimY = 0.45,
				aimZ = 0.65,
				aimW = 1,
			},
		},
		{
			th + H * 0.6,
			{
				Root = P(-6, -14),
				W = P(4, -52),
				N = P(-6, 40),
				R = P(62, 0, 55),
				RE = P(62),
				L = P(88, -25, 28),
				LE = P(62),
				RH = P(18),
				RK = P(-36),
				LH = P(0),
				LK = P(-50),
				grip = -50,
				turn = 270,
				twoHand = 1,
				aimX = 0.5,
				aimY = 0.3,
				aimZ = 0.8,
				aimW = 1,
			},
		},
		-- the coil, hardest just before the sweep
		{
			ts - 0.05,
			{
				Root = P(-10, -22),
				W = P(6, -68),
				N = P(-8, 55),
				R = P(58, 0, 60),
				RE = P(58),
				L = P(92, -30, 32),
				LE = P(55),
				RH = P(26),
				RK = P(-45),
				LH = P(4),
				LK = P(-55),
				grip = -50,
				turn = 270,
				twoHand = 1,
				aimX = 0.35,
				aimY = 0.2,
				aimZ = 0.9,
				aimW = 1,
			},
		},
		-- the sweep (the full turn is in add): arms straight out to the right, the scythe flat
		{
			ts + Sw * 0.25,
			{
				Root = P(-10),
				W = P(-4, 15),
				N = P(-6, -10),
				R = P(88, 0, 72),
				RE = P(8),
				L = P(88, -40, 45),
				LE = P(25),
				RH = P(30),
				RK = P(-30),
				LH = P(-10),
				LK = P(-40),
				grip = -80,
				turn = 270,
				twoHand = 1,
				aimX = 1,
				aimY = 0.05,
				aimZ = 0,
				aimW = 1,
			},
		},
		{
			te - 0.04,
			{
				Root = P(-8),
				W = P(-2, 12),
				N = P(-6, -8),
				R = P(88, 0, 72),
				RE = P(8),
				L = P(88, -40, 45),
				LE = P(25),
				RH = P(26),
				RK = P(-30),
				LH = P(-8),
				LK = P(-40),
				grip = -80,
				turn = 270,
				twoHand = 1,
				aimX = 1,
				aimY = 0.1,
				aimZ = 0,
				aimW = 1,
			},
		},
		-- up overhead, the blade behind the head
		{
			te + Rd * 0.45,
			{
				Root = P(10, 0, 0, 0, 0.2),
				W = P(16),
				N = P(14),
				R = P(170, 0, 12),
				RE = P(25),
				L = P(165, 0, -12),
				LE = P(25),
				RH = P(-6),
				RK = P(-15),
				LH = P(20),
				LK = P(-35),
				grip = -40,
				turn = 180,
				twoHand = 1,
				aimX = 0,
				aimY = 0.55,
				aimZ = 0.85,
				aimW = 1,
			},
		},
		-- the reap: driven into the ground, a kneel
		{
			ti,
			{
				Root = P(-14, 0, 0, 0, -1.2),
				W = P(-34),
				N = P(-16),
				R = P(62, 0, 4),
				RE = P(30),
				L = P(58, 0, -4),
				LE = P(35),
				RH = P(-12),
				RK = P(-118),
				LH = P(90),
				LK = P(-100),
				grip = -90,
				turn = 180,
				twoHand = 1,
				aimX = 0,
				aimY = -0.55,
				aimZ = -0.85,
				aimW = 1,
			},
		},
		{
			ti + 0.6,
			{
				Root = P(-8, 0, 0, 0, -1.1),
				W = P(-24),
				N = P(10),
				R = P(62, 0, 4),
				RE = P(30),
				L = P(58, 0, -4),
				LE = P(35),
				RH = P(-12),
				RK = P(-114),
				LH = P(88),
				LK = P(-96),
				grip = -90,
				turn = 180,
				twoHand = 1,
				aimX = 0,
				aimY = -0.55,
				aimZ = -0.85,
				aimW = 1,
			},
		},
		-- the scythe crumbles (Fx at reap + 0.9); the demon stands
		{
			ti + 0.95,
			{
				Root = P(-6, 0, 0, 0, -1.0),
				W = P(-20),
				N = P(10),
				R = P(55, 0, 8),
				RE = P(35),
				L = P(50, 0, -8),
				LE = P(35),
				RH = P(-12),
				RK = P(-108),
				LH = P(84),
				LK = P(-90),
				grip = -90,
				turn = 180,
				twoHand = 0.3,
			},
		},
		{
			ti + 1.3,
			{
				Root = P(0, 0, 0, 0, -0.35),
				W = P(-8),
				N = P(-2),
				R = P(10, 0, 14),
				RE = P(20),
				L = P(8, 0, -12),
				LE = P(18),
				RH = P(18),
				RK = P(-28),
				LH = P(14),
				LK = P(-24),
				grip = -70,
				turn = 180,
			},
		},
		{ ti + 1.7, { grip = -70, turn = 180 } },
	}
	return {
		keys = keys,
		length = ti + 1.75,
		blendIn = 0.1,
		blendOut = 0.35,
		defaults = { grip = 0, twoHand = 0, aimW = 0, turn = 0 },
		impact = ti,
		sweepAt = ts,
		add = function(t: number)
			-- the sweep: a full turn of the whole body (360 = 0, so nothing jumps after it)
			if t >= ts and t <= te then
				local k = (t - ts) / Sw
				k = k * k * (3 - 2 * k)
				return { Root = { 0, 360 * k } }
			end
			-- hovering: a slow menacing sway
			if t < tr or t > ts then
				return nil
			end
			local k = math.min((t - tr) / 0.3, 1) * math.min((ts - t) / 0.15, 1)
			local a = math.sin((t - tr) * 2.6) * k
			return {
				W = { 1.5 * a },
				RH = { 4 * a },
				LH = { -3 * a },
				LK = { 3 * a },
			}
		end,
		twoHand = function(frames, _t, ch)
			if not frames.RightHand then
				return nil
			end
			return Reaper.leftGrip(frames.RightHand, ch("grip"))
		end,
	}
end

-- ===== Legendary batch 1 (W-069) =====
-- Every weapon from here on: origin = where the right hand grips, the long axis +Y, the blade / head toward -Z in
-- the mesh; LegendClips.weaponFrame matches Fx/LegendKit.weaponFrame (turn 180 = blade forward from the thumb).

function LegendClips.weaponFrame(hand: CFrame, grip: number, turn: number?): CFrame
	return hand
		* CFrame.new(0, -0.05, 0)
		* CFrame.Angles(rad(grip), 0, 0)
		* BASE
		* CFrame.Angles(0, rad(90 + (turn or 0)), 0)
end

-- the left hand `along` studs up the weapon from the right hand (negative = below it)
local function leftOn(hand: CFrame, grip: number, along: number): (Vector3, CFrame)
	local f = LegendClips.weaponFrame(hand, grip, 0)
	local handRot = hand * CFrame.Angles(rad(grip), 0, 0)
	return (f * CFrame.new(0, along, 0)).Position, handRot - handRot.Position
end

local function aimed(pose, x: number, y: number, z: number)
	pose.aimX, pose.aimY, pose.aimZ, pose.aimW = x, y, z, 1
	return pose
end

-- ----- Heaven's Lance (A2): the javelin throw -----
-- summon  the right hand thrust to the sky, lightning gathers, the spear forms pointing up; it swings down to a
--         carry at the shoulder
-- aim     a javelin stance: left foot forward, the left arm pointing at the target, the spear drawn back over the
--         right shoulder; the draw deepens toward the throw
-- throw   a whip of the whole body: chest turns through, the arm snaps over the top, the spear leaves the hand
-- follow  the arm sweeps across and down, the back leg comes through; the angel stands
local Lance = {}
LegendClips.Lance = Lance
Lance.SCALE = 1.15

function Lance.build(s)
	local W, A, F = s.WindUp, s.AimTime, s.FlightTime
	local tt = W + A -- the spear leaves the hand
	local ts = tt + F -- the strike
	local keys = {
		{ 0, { grip = -90 } },
		{
			W * 0.3,
			aimed({
				Root = P(0, 0, 0, 0, 0.1),
				W = P(10, 10),
				N = P(28),
				R = P(172, 0, 8),
				RE = P(6),
				L = P(25, 0, -30),
				LE = P(20),
				RH = P(-4),
				LH = P(6),
				LK = P(-8),
			}, 0, 1, 0),
		},
		{
			W * 0.85,
			aimed({
				Root = P(0, 0, 0, 0, 0.15),
				W = P(12, 6),
				N = P(30),
				R = P(176, 0, 4),
				RE = P(2),
				L = P(40, 0, -55),
				LE = P(10),
				RH = P(-6),
				LH = P(8),
				LK = P(-10),
			}, 0, 1, 0),
		},
		-- down to a carry: the spear level at the shoulder, pointing forward
		{
			W + 0.15,
			aimed({
				Root = P(-2, -8),
				W = P(-2, -12),
				N = P(-2, 10),
				R = P(95, 0, 55),
				RE = P(85),
				L = P(70, 0, -10),
				LE = P(20),
				RH = P(-10),
				RK = P(-12),
				LH = P(18),
				LK = P(-14),
			}, 0, 0.15, -1),
		},
		-- the javelin stance, the left arm pointing at the target
		{
			W + A * 0.45,
			aimed({
				Root = P(-2, -18, 0, 0, -0.2),
				W = P(2, -30),
				N = P(0, 30),
				R = P(115, 0, 72),
				RE = P(85),
				L = P(95, 15, 0),
				LE = P(4),
				RH = P(-18),
				RK = P(-22),
				LH = P(26),
				LK = P(-18),
			}, 0.05, 0.25, -1),
		},
		-- the draw at its deepest
		{
			tt - 0.1,
			aimed({
				Root = P(4, -26, 0, 0, -0.35),
				W = P(8, -52),
				N = P(4, 48),
				R = P(125, 0, 82),
				RE = P(100),
				L = P(98, 22, 0),
				LE = P(2),
				RH = P(-24),
				RK = P(-34),
				LH = P(30),
				LK = P(-26),
			}, 0.05, 0.35, -1),
		},
		-- the throw: the arm over the top, the chest through
		{
			tt,
			aimed({
				Root = P(-10, 10, 0, 0, -0.25),
				W = P(-16, 28),
				N = P(-4, -20),
				R = P(160, 0, 22),
				RE = P(12),
				L = P(40, 0, -35),
				LE = P(30),
				RH = P(-10),
				RK = P(-18),
				LH = P(32),
				LK = P(-30),
			}, 0, 0.2, -1),
		},
		-- follow-through: across and down, the back leg coming through
		{
			tt + 0.18,
			{
				Root = P(-16, 24, 0, 0, -0.35),
				W = P(-26, 36),
				N = P(-8, -26),
				R = P(55, 0, -25),
				RE = P(25),
				L = P(-15, 0, -30),
				LE = P(35),
				RH = P(26),
				RK = P(-35),
				LH = P(20),
				LK = P(-30),
				grip = -60,
			},
		},
		{
			ts + 0.2,
			{
				Root = P(-6, 10, 0, 0, -0.15),
				W = P(-8, 12),
				N = P(4, -10),
				R = P(20, 0, 12),
				RE = P(25),
				L = P(10, 0, -12),
				LE = P(20),
				RH = P(8),
				RK = P(-15),
				LH = P(10),
				LK = P(-14),
				grip = -60,
			},
		},
		{ ts + 0.8, { grip = -60 } },
	}
	return {
		keys = keys,
		length = ts + 0.85,
		blendIn = 0.1,
		blendOut = 0.35,
		defaults = { grip = 0, twoHand = 0, aimW = 0, turn = 180 },
		throwAt = tt,
		strikeAt = ts,
	}
end

-- ----- Cleaver of Ruin (D4): the overhead chop -----
-- summon  hunched over the bubbling magma, the hands rise with it; the axe cools in both hands, held across the body
-- warn    swung up overhead, the back arching, coiling
-- chop    a small leap, then the whole body drives the axe down into the ground at the line's start; a lunge
-- after   held in the ground a moment, wrenched out, the demon stands
local Cleaver = {}
LegendClips.Cleaver = Cleaver
Cleaver.SCALE = 0.85
Cleaver.LEFT = -1.5 -- the left hand below the right on the haft (scale 1)

function Cleaver.build(s)
	local W, Wn, C = s.WindUp, s.WarnTime, s.ChopTime
	local tw = W
	local tc = W + Wn -- the chop starts
	local ti = tc + C -- the axe hits the ground
	local keys = {
		{ 0, { grip = -90 } },
		{
			W * 0.25,
			{
				Root = P(-8, 0, 0, 0, -0.45),
				W = P(-22),
				N = P(-14),
				R = P(38, 0, 12),
				RE = P(50),
				RW = P(20),
				L = P(38, 0, -12),
				LE = P(50),
				LW = P(20),
				RH = P(26),
				RK = P(-42),
				LH = P(20),
				LK = P(-36),
				grip = -90,
			},
		},
		{
			W * 0.85,
			aimed({
				Root = P(-2, 0, 0, 0, -0.15),
				W = P(-6, 10),
				N = P(-8),
				R = P(55, 0, 20),
				RE = P(60),
				L = P(45, 0, -10),
				LE = P(55),
				RH = P(10),
				RK = P(-18),
				LH = P(8),
				LK = P(-16),
				twoHand = 1,
			}, -0.5, 0.75, -0.3),
		},
		-- overhead, the blade behind the head
		{
			tw + Wn * 0.45,
			aimed({
				Root = P(6, 0, 0, 0, 0.05),
				W = P(14),
				N = P(14),
				R = P(165, 0, 14),
				RE = P(35),
				L = P(160, 0, -14),
				LE = P(35),
				RH = P(-4),
				RK = P(-14),
				LH = P(16),
				LK = P(-22),
				twoHand = 1,
			}, 0, 0.45, 0.9),
		},
		-- the coil before the chop
		{
			tc - 0.04,
			aimed({
				Root = P(10, 0, 0, 0, -0.35),
				W = P(20),
				N = P(18),
				R = P(170, 0, 10),
				RE = P(45),
				L = P(165, 0, -10),
				LE = P(45),
				RH = P(20),
				RK = P(-48),
				LH = P(30),
				LK = P(-50),
				twoHand = 1,
			}, 0, 0.3, 1),
		},
		-- the leap
		{
			tc + C * 0.45,
			aimed({
				Root = P(4, 0, 0, 0, 1.1),
				W = P(10),
				N = P(10),
				R = P(175, 0, 8),
				RE = P(25),
				L = P(172, 0, -8),
				LE = P(25),
				RH = P(40),
				RK = P(-70),
				LH = P(30),
				LK = P(-60),
				twoHand = 1,
			}, 0, 0.75, 0.6),
		},
		-- the chop: driven into the ground in front
		{
			ti,
			aimed({
				Root = P(-22, 0, 0, 0, -0.9),
				W = P(-38),
				N = P(-14),
				R = P(68, 0, 4),
				RE = P(12),
				L = P(64, 0, -4),
				LE = P(16),
				RH = P(70),
				RK = P(-80),
				LH = P(-14),
				LK = P(-40),
				twoHand = 1,
			}, 0, -0.65, -0.75),
		},
		{
			ti + 0.6,
			aimed({
				Root = P(-18, 0, 0, 0, -0.8),
				W = P(-30),
				N = P(4),
				R = P(66, 0, 4),
				RE = P(14),
				L = P(62, 0, -4),
				LE = P(18),
				RH = P(66),
				RK = P(-78),
				LH = P(-12),
				LK = P(-38),
				twoHand = 1,
			}, 0, -0.65, -0.75),
		},
		-- wrenched out
		{
			ti + 0.95,
			aimed({
				Root = P(-4, 0, 0, 0, -0.25),
				W = P(-6, 10),
				N = P(-2),
				R = P(50, 0, 22),
				RE = P(55),
				L = P(40, 0, -8),
				LE = P(55),
				RH = P(14),
				RK = P(-22),
				LH = P(6),
				LK = P(-16),
				twoHand = 0.6,
			}, -0.5, 0.75, -0.3),
		},
		{ ti + 1.35, { grip = -80 } },
	}
	return {
		keys = keys,
		length = ti + 1.4,
		blendIn = 0.1,
		blendOut = 0.35,
		defaults = { grip = 0, twoHand = 0, aimW = 0, turn = 180 },
		impact = ti,
		twoHand = function(frames, _t, ch)
			if not frames.RightHand then
				return nil
			end
			return leftOn(frames.RightHand, ch("grip"), Cleaver.LEFT * Cleaver.SCALE)
		end,
	}
end

-- ----- Throne Hammer (A4): the leap and the slam -----
-- summon  the right hand raised to the storm, the hammer forms there; down onto the shoulder
-- crouch  a deep crouch, the hammer drawn back over the shoulder in both hands
-- flight  launched up: legs stretch, then tuck at the top, the hammer raised high overhead, the back arched
-- land    a whip down: the hammer slams the ground in front, a superhero landing; a settle; the angel stands
local Hammer = {}
LegendClips.Hammer = Hammer
Hammer.SCALE = 0.85
Hammer.LEFT = -1.1

function Hammer.build(s)
	local W, Cr, F = s.WindUp, s.CrouchTime, s.FlightTime
	local tl = W + Cr -- the leap
	local tland = tl + F
	local keys = {
		{ 0, { grip = -90 } },
		{
			W * 0.35,
			aimed({
				Root = P(0, 0, 0, 0, 0.1),
				W = P(10),
				N = P(26),
				R = P(170, 0, 10),
				RE = P(8),
				L = P(30, 0, -35),
				LE = P(20),
				LH = P(4),
				LK = P(-6),
			}, 0, 1, 0),
		},
		{
			W * 0.9,
			aimed({
				Root = P(0, 0, 0, 0, 0.12),
				W = P(12, -6),
				N = P(28),
				R = P(174, 0, 6),
				RE = P(4),
				L = P(40, 0, -50),
				LE = P(12),
				LH = P(6),
				LK = P(-8),
			}, 0, 1, 0),
		},
		-- the crouch: drawn back over the shoulder in both hands
		{
			tl - 0.03,
			aimed({
				Root = P(-14, 0, 0, 0, -1.0),
				W = P(-18, -15),
				N = P(10, 10),
				R = P(120, 0, 45),
				RE = P(95),
				L = P(115, 0, 0),
				LE = P(90),
				RH = P(75),
				RK = P(-100),
				LH = P(70),
				LK = P(-95),
				twoHand = 1,
			}, 0.3, 0.6, 0.75),
		},
		-- launched: stretched out, the hammer high
		{
			tl + F * 0.2,
			aimed({
				Root = P(8),
				W = P(14),
				N = P(16),
				R = P(170, 0, 10),
				RE = P(20),
				L = P(168, 0, -6),
				LE = P(22),
				RH = P(-10),
				RK = P(-12),
				LH = P(-4),
				LK = P(-20),
				twoHand = 1,
			}, 0, 0.6, 0.8),
		},
		-- the top: tucked, arched, coiling for the slam
		{
			tland - 0.12,
			aimed({
				Root = P(14),
				W = P(22),
				N = P(20),
				R = P(172, 0, 8),
				RE = P(35),
				L = P(170, 0, -8),
				LE = P(35),
				RH = P(55),
				RK = P(-90),
				LH = P(45),
				LK = P(-80),
				twoHand = 1,
			}, 0, 0.2, 1),
		},
		-- the slam: a superhero landing, the hammer head into the ground in front
		{
			tland,
			aimed({
				Root = P(-16, 0, 0, 0, -1.25),
				W = P(-36),
				N = P(-16),
				R = P(60, 0, 6),
				RE = P(14),
				L = P(56, 0, -6),
				LE = P(18),
				RH = P(-10),
				RK = P(-118),
				LH = P(88),
				LK = P(-96),
				twoHand = 1,
			}, 0, -0.7, -0.7),
		},
		{
			tland + 0.55,
			aimed({
				Root = P(-10, 0, 0, 0, -1.15),
				W = P(-24),
				N = P(8),
				R = P(60, 0, 6),
				RE = P(16),
				L = P(56, 0, -6),
				LE = P(20),
				RH = P(-10),
				RK = P(-114),
				LH = P(86),
				LK = P(-92),
				twoHand = 1,
			}, 0, -0.7, -0.7),
		},
		{
			tland + 0.9,
			{
				Root = P(-4, 0, 0, 0, -0.4),
				W = P(-8),
				N = P(2),
				R = P(15, 0, 14),
				RE = P(20),
				L = P(10, 0, -12),
				LE = P(18),
				RH = P(20),
				RK = P(-30),
				LH = P(14),
				LK = P(-26),
				grip = -70,
			},
		},
		{ tland + 1.3, { grip = -70 } },
	}
	return {
		keys = keys,
		length = tland + 1.35,
		blendIn = 0.1,
		blendOut = 0.35,
		defaults = { grip = 0, twoHand = 0, aimW = 0, turn = 180 },
		leapAt = tl,
		landAt = tland,
		twoHand = function(frames, _t, ch)
			if not frames.RightHand then
				return nil
			end
			return leftOn(frames.RightHand, ch("grip"), Hammer.LEFT * Hammer.SCALE)
		end,
	}
end

-- ----- Infernal Frenzy (D3): dash and slash -----
-- summon  arms low at the sides, palms up, fire running up them; a blade hardens in each hand
-- mark    a low predator's crouch, both blades swept back
-- dash    leaning hard into each dash, blades trailing; arriving, a slash: right and left in turn
-- end     back at the start, the blades crossed in front, then lowered
local Frenzy = {}
LegendClips.Frenzy = Frenzy
Frenzy.SCALE = 0.8

-- n = the number of dashes to targets (0 = the flourish in place)
function Frenzy.build(s, n: number)
	local W, M, D, Sl, Rt = s.WindUp, s.MarkTime, s.DashTime, s.SlashTime, s.ReturnTime
	local td = W + M
	local step = D + Sl
	local tr = td + math.max(n, 1) * step -- the dash back
	local te = tr + Rt
	local dashPose = {
		Root = P(-32, 0, 0, 0, -0.35),
		W = P(-14),
		N = P(18),
		R = P(-35, 0, 35),
		RE = P(25),
		L = P(-35, 0, -35),
		LE = P(25),
		RH = P(40),
		RK = P(-70),
		LH = P(-25),
		LK = P(-30),
		grip = -40,
		lgrip = -40,
	}
	local slashR = {
		Root = P(-14, 24, 0, 0, -0.45),
		W = P(-12, 38),
		N = P(-4, -30),
		R = P(92, -10, -40),
		RE = P(8),
		L = P(-20, 0, -45),
		LE = P(30),
		RH = P(35),
		RK = P(-45),
		LH = P(-10),
		LK = P(-35),
		grip = -20,
		lgrip = -40,
	}
	local slashL = {
		Root = P(-14, -24, 0, 0, -0.45),
		W = P(-12, -38),
		N = P(-4, 30),
		R = P(-20, 0, 45),
		RE = P(30),
		L = P(92, 10, 40),
		LE = P(8),
		RH = P(-10),
		RK = P(-35),
		LH = P(35),
		LK = P(-45),
		grip = -40,
		lgrip = -20,
	}
	local keys = {
		{ 0, { grip = -90, lgrip = -90 } },
		{
			W * 0.3,
			{
				Root = P(0, 0, 0, 0, -0.1),
				W = P(-6),
				N = P(-10),
				R = P(20, 0, 40),
				RE = P(60),
				RW = P(-30),
				L = P(20, 0, -40),
				LE = P(60),
				LW = P(-30),
				RH = P(4),
				LH = P(4),
				grip = -90,
				lgrip = -90,
			},
		},
		{
			W * 0.85,
			{
				Root = P(0, 0, 0, 0, -0.05),
				W = P(-4),
				N = P(-14),
				R = P(10, 0, 32),
				RE = P(30),
				L = P(10, 0, -32),
				LE = P(30),
				RH = P(4),
				LH = P(4),
				grip = -70,
				lgrip = -70,
			},
		},
		-- the predator's crouch
		{
			W + M * 0.4,
			{
				Root = P(-18, 0, 0, 0, -0.75),
				W = P(-22),
				N = P(16),
				R = P(-25, 0, 42),
				RE = P(30),
				L = P(-25, 0, -42),
				LE = P(30),
				RH = P(55),
				RK = P(-85),
				LH = P(30),
				LK = P(-70),
				grip = -45,
				lgrip = -45,
			},
		},
		{
			td - 0.03,
			{
				Root = P(-22, 0, 0, 0, -0.85),
				W = P(-26),
				N = P(20),
				R = P(-35, 0, 45),
				RE = P(25),
				L = P(-35, 0, -45),
				LE = P(25),
				RH = P(62),
				RK = P(-95),
				LH = P(35),
				LK = P(-78),
				grip = -40,
				lgrip = -40,
			},
		},
	}
	for i = 0, math.max(n, 1) - 1 do
		local t0 = td + i * step
		table.insert(keys, { t0 + D * 0.5, dashPose })
		table.insert(keys, { t0 + D + 0.02, if i % 2 == 0 then slashR else slashL })
		table.insert(keys, { t0 + step - 0.01, if i % 2 == 0 then slashR else slashL })
	end
	table.insert(keys, { tr + Rt * 0.5, dashPose })
	-- back: the blades crossed in front
	table.insert(keys, {
		te,
		{
			Root = P(-6, 0, 0, 0, -0.4),
			W = P(-8),
			N = P(-4),
			R = P(75, 0, -28),
			RE = P(45),
			L = P(75, 0, 28),
			LE = P(45),
			RH = P(24),
			RK = P(-40),
			LH = P(20),
			LK = P(-36),
			grip = -10,
			lgrip = -10,
		},
	})
	table.insert(keys, {
		te + 0.45,
		{
			Root = P(-4, 0, 0, 0, -0.3),
			W = P(-6),
			N = P(-4),
			R = P(70, 0, -26),
			RE = P(48),
			L = P(70, 0, 26),
			LE = P(48),
			RH = P(20),
			RK = P(-34),
			LH = P(16),
			LK = P(-30),
			grip = -10,
			lgrip = -10,
		},
	})
	table.insert(keys, { te + 0.85, { grip = -80, lgrip = -80 } })
	return {
		keys = keys,
		length = te + 0.9,
		blendIn = 0.1,
		blendOut = 0.3,
		defaults = { grip = 0, lgrip = 0, twoHand = 0, aimW = 0, turn = 180, lturn = 180 },
		dashAt = td,
		step = step,
		returnAt = tr,
		endAt = te,
	}
end

-- ===== Legendary batch 2 (W-070) =====

-- ----- Chains of the Abyss (D2): bind and drag -----
-- summon  hunched over the red cracks, arms low, fists clenched as the chains coil up them; drawn up to the chest
-- warn    both chained fists raised high overhead, the back arching, coiling hardest just before the bind
-- bind    both fists slammed down toward the ground (the chains burst up at the circle)
-- drag    hauling back on the chains, then a yank down with the whole body; the demon stands
local Chains = {}
LegendClips.Chains = Chains

function Chains.build(s)
	local W, Wn, Dd = s.WindUp, s.WarnTime, s.DragDelay
	local tb = W + Wn -- the bind
	local td = tb + Dd -- the drag
	local slam = {
		Root = P(-18, 0, 0, 0, -1.1),
		W = P(-30),
		N = P(12),
		R = P(45, 0, 14),
		RE = P(10),
		L = P(45, 0, -14),
		LE = P(10),
		RH = P(55),
		RK = P(-95),
		LH = P(25),
		LK = P(-60),
	}
	local keys = {
		{ 0, {} },
		{
			W * 0.3,
			{
				Root = P(-6, 0, 0, 0, -0.35),
				W = P(-18),
				N = P(-12),
				R = P(18, 0, 32),
				RE = P(70),
				L = P(18, 0, -32),
				LE = P(70),
				RH = P(16),
				RK = P(-30),
				LH = P(14),
				LK = P(-26),
			},
		},
		{
			W * 0.95,
			{
				Root = P(2, 0, 0, 0, 0),
				W = P(6),
				N = P(8),
				R = P(62, 0, 42),
				RE = P(125),
				L = P(62, 0, -42),
				LE = P(125),
				RH = P(4),
				RK = P(-10),
				LH = P(6),
				LK = P(-12),
			},
		},
		{
			W + Wn * 0.5,
			{
				Root = P(4, 0, 0, 0, 0.1),
				W = P(10),
				N = P(16),
				R = P(162, 0, 22),
				RE = P(30),
				L = P(162, 0, -22),
				LE = P(30),
				RH = P(-4),
				RK = P(-8),
				LH = P(8),
				LK = P(-14),
			},
		},
		{
			tb - 0.08,
			{
				Root = P(8, 0, 0, 0, 0.25),
				W = P(18),
				N = P(22),
				R = P(176, 0, 14),
				RE = P(14),
				L = P(176, 0, -14),
				LE = P(14),
				RH = P(-8),
				RK = P(-6),
				LH = P(6),
				LK = P(-10),
			},
		},
		{ tb + 0.06, slam },
		{ tb + 0.3, slam },
		-- hauling back on the chains
		{
			tb + 0.6,
			{
				Root = P(-4, 0, 0, 0, -0.4),
				W = P(-6),
				N = P(6),
				R = P(55, 0, 22),
				RE = P(95),
				L = P(55, 0, -22),
				LE = P(95),
				RH = P(26),
				RK = P(-40),
				LH = P(-8),
				LK = P(-20),
			},
		},
		{
			td - 0.12,
			{
				Root = P(10, 0, 0, 0, -0.25),
				W = P(14),
				N = P(4),
				R = P(28, 0, 26),
				RE = P(118),
				L = P(28, 0, -26),
				LE = P(118),
				RH = P(30),
				RK = P(-44),
				LH = P(-14),
				LK = P(-18),
			},
		},
		-- the yank down
		{
			td + 0.05,
			{
				Root = P(-14, 0, 0, 0, -0.7),
				W = P(-22),
				N = P(14),
				R = P(-28, 0, 22),
				RE = P(35),
				L = P(-28, 0, -22),
				LE = P(35),
				RH = P(34),
				RK = P(-58),
				LH = P(22),
				LK = P(-44),
			},
		},
		{
			td + 0.55,
			{
				Root = P(-2, 0, 0, 0, -0.1),
				W = P(-4),
				N = P(2),
				R = P(10, 0, 14),
				RE = P(25),
				L = P(10, 0, -14),
				LE = P(25),
				RH = P(8),
				RK = P(-12),
				LH = P(6),
				LK = P(-10),
			},
		},
		{ td + 1.0, {} },
	}
	return {
		keys = keys,
		length = td + 1.05,
		blendIn = 0.1,
		blendOut = 0.35,
		defaults = { grip = 0, twoHand = 0, aimW = 0, turn = 180 },
		bindAt = tb,
		dragAt = td,
	}
end

-- ----- Dawnbreaker (A3): the volley at the sky -----
-- summon  the left hand raised as light lines gather into the bow; it comes down to the side
-- draw    side-on, the bow raised high at the sky in the left hand, the right hand drawing the string to the cheek;
--         leaning back, deepest just before the loose
-- loose   the right hand flicks back, the bow arm holds, then lowers; the angel stands (free to move from here)
-- The bow is held in the LEFT hand (lgrip / lturn); the string is drawn to the right hand (Fx/Dawnbreaker.luau).
local Dawn = {}
LegendClips.Dawn = Dawn
Dawn.SCALE = 0.9

function Dawn.build(s)
	local W, Dr = s.WindUp, s.DrawTime
	local tl = W + Dr -- the loose
	local drawn = {
		Root = P(2, -55, 0, 0, -0.15),
		W = P(18, -8),
		N = P(36, 50),
		R = P(142, 0, 66),
		RE = P(150),
		L = P(158, 0, -12),
		LE = P(2),
		RH = P(-10),
		RK = P(-14),
		LH = P(18),
		LK = P(-12),
		lgrip = 0,
		draw = 1,
	}
	local keys = {
		{ 0, { lgrip = 0 } },
		{
			W * 0.35,
			{
				W = P(6),
				N = P(16),
				R = P(28, 0, 34),
				RE = P(20),
				L = P(125, 0, -24),
				LE = P(8),
				RH = P(4),
				LH = P(6),
				LK = P(-8),
				lgrip = 0,
			},
		},
		{
			W * 0.95,
			{
				W = P(2),
				N = P(4),
				R = P(18, 0, 18),
				RE = P(25),
				L = P(32, 0, -16),
				LE = P(18),
				lgrip = 0,
			},
		},
		-- nocking: the bow up, the right hand at the string
		{
			W + 0.3,
			{
				Root = P(0, -50, 0, 0, -0.1),
				W = P(12, -6),
				N = P(30, 46),
				R = P(150, 0, 30),
				RE = P(100),
				L = P(152, 0, -10),
				LE = P(4),
				RH = P(-8),
				RK = P(-12),
				LH = P(16),
				LK = P(-10),
				lgrip = 0,
				draw = 0.15,
			},
		},
		{ tl - 0.12, drawn },
		-- the loose
		{
			tl + 0.06,
			{
				Root = P(2, -55, 0, 0, -0.15),
				W = P(20, -10),
				N = P(36, 50),
				R = P(118, 0, 92),
				RE = P(55),
				L = P(160, 0, -12),
				LE = P(2),
				RH = P(-10),
				RK = P(-14),
				LH = P(18),
				LK = P(-12),
				lgrip = 0,
				draw = 0,
			},
		},
		{
			tl + 0.45,
			{
				Root = P(0, -20, 0, 0, -0.05),
				W = P(4),
				N = P(14, 10),
				R = P(22, 0, 22),
				RE = P(30),
				L = P(60, 0, -16),
				LE = P(22),
				RH = P(4),
				LH = P(6),
				LK = P(-6),
				lgrip = 0,
			},
		},
		{ tl + 0.95, { lgrip = 0 } },
	}
	return {
		keys = keys,
		length = tl + 1.0,
		blendIn = 0.1,
		blendOut = 0.35,
		defaults = { grip = 0, lgrip = 0, twoHand = 0, aimW = 0, turn = 180, lturn = 180, draw = 0 },
		looseAt = tl,
	}
end

-- ----- Brimstone Trident (D5): the plunge -----
-- summon  the right hand raised, palm up, lava dripping up into it; the trident hardens there, held upright
-- warn    raised high overhead in both hands, points down; rising onto the toes, arched
-- erupt   driven down into the ground in front with the whole body, a deep crouch; held; pulled out, the demon stands
local Trident = {}
LegendClips.Trident = Trident
Trident.SCALE = 0.85
Trident.LEFT = -1.3

function Trident.build(s)
	local W, Wn = s.WindUp, s.WarnTime
	local te = W + Wn -- the plunge
	local plunge = aimed({
		Root = P(-16, 0, 0, 0, -0.95),
		W = P(-26),
		N = P(10),
		R = P(62, 0, 8),
		RE = P(8),
		L = P(58, 0, -8),
		LE = P(12),
		RH = P(52),
		RK = P(-85),
		LH = P(10),
		LK = P(-42),
		twoHand = 1,
	}, 0, -1, -0.45)
	local keys = {
		{ 0, { grip = -90 } },
		{
			W * 0.3,
			{
				W = P(4),
				N = P(14),
				R = P(100, 0, 28),
				RE = P(60),
				L = P(28, 0, -22),
				LE = P(28),
				RH = P(4),
				LH = P(4),
				LK = P(-8),
				grip = -90,
			},
		},
		{
			W * 0.95,
			aimed({
				W = P(2),
				N = P(4),
				R = P(22, 0, 22),
				RE = P(80),
				L = P(20, 0, -16),
				LE = P(24),
			}, 0, 1, 0),
		},
		{
			W + Wn * 0.45,
			aimed({
				Root = P(4, 0, 0, 0, 0.15),
				W = P(10),
				N = P(16),
				R = P(166, 0, 10),
				RE = P(22),
				L = P(160, 0, -10),
				LE = P(28),
				RH = P(-4),
				LH = P(6),
				LK = P(-10),
				twoHand = 1,
			}, 0, -1, -0.25),
		},
		{
			te - 0.1,
			aimed({
				Root = P(8, 0, 0, 0, 0.35),
				W = P(16),
				N = P(20),
				R = P(172, 0, 8),
				RE = P(16),
				L = P(168, 0, -8),
				LE = P(20),
				RH = P(-8),
				RK = P(-4),
				LH = P(4),
				LK = P(-6),
				twoHand = 1,
			}, 0, -1, -0.2),
		},
		{ te + 0.05, plunge },
		{ te + 0.45, plunge },
		{
			te + 0.85,
			aimed({
				W = P(2),
				N = P(4),
				R = P(24, 0, 22),
				RE = P(78),
				L = P(18, 0, -16),
				LE = P(24),
				RH = P(4),
				LH = P(4),
			}, 0, 1, 0),
		},
		{ te + 1.3, { grip = -80 } },
	}
	return {
		keys = keys,
		length = te + 1.35,
		blendIn = 0.1,
		blendOut = 0.35,
		defaults = { grip = 0, twoHand = 0, aimW = 0, turn = 180 },
		eruptAt = te,
		twoHand = function(frames, _t, ch)
			if not frames.RightHand then
				return nil
			end
			return leftOn(frames.RightHand, ch("grip"), Trident.LEFT * Trident.SCALE)
		end,
	}
end

-- ----- Choir of Blades (A6): the floating conductor -----
-- summon  rising (the body is lifted by Fx/ChoirOfBlades.luau), arms opening wide, palms up, head lifted, legs
--         hanging, toes pointed
-- mark    the arms rise into a V as the blade ring turns faster, then draw back to the sides, chest out
-- launch  both arms thrust forward, palms out; then a settle as the angel sinks back down
local Choir = {}
LegendClips.Choir = Choir

function Choir.build(s)
	local W, M = s.WindUp, s.MarkTime
	local tl = W + M -- the launch
	local legs = { RH = P(8), RK = P(-24), LH = P(14), LK = P(-36) }
	local function pose(t)
		for k, v in pairs(legs) do
			t[k] = t[k] or v
		end
		return t
	end
	local keys = {
		{ 0, {} },
		{
			W * 0.35,
			pose({ W = P(8), N = P(18), R = P(72, 0, 80), RE = P(12), L = P(72, 0, -80), LE = P(12) }),
		},
		{
			W + M * 0.4,
			pose({ W = P(12), N = P(24), R = P(142, 0, 38), RE = P(8), L = P(142, 0, -38), LE = P(8) }),
		},
		{
			tl - 0.2,
			pose({ W = P(14), N = P(10), R = P(28, 0, 72), RE = P(35), L = P(28, 0, -72), LE = P(35) }),
		},
		{
			tl + 0.06,
			pose({
				Root = P(-6),
				W = P(-10),
				N = P(-2),
				R = P(96, 0, 14),
				RE = P(0),
				RW = P(-40),
				L = P(96, 0, -14),
				LE = P(0),
				LW = P(-40),
			}),
		},
		{
			tl + 0.4,
			pose({ W = P(-4), N = P(0), R = P(80, 0, 20), RE = P(10), L = P(80, 0, -20), LE = P(10) }),
		},
		{ tl + 1.1, {} },
	}
	return {
		keys = keys,
		length = tl + 1.15,
		blendIn = 0.1,
		blendOut = 0.4,
		defaults = { grip = 0, twoHand = 0, aimW = 0, turn = 180 },
		launchAt = tl,
	}
end

-- ===== Legendary batch 3 (W-071) =====

-- ----- Halo of Judgement (A7): the discus throw -----
-- summon  both hands raised to the sky, calling the halo down over the head; up on the toes
-- warn    the right arm swings back and low, the body coiled away from the aim, the left arm pointing down the line
-- throw   a flat sidearm whip: the body unwinds, the right arm sweeps through to point down the line; held while the
--         halo flies; it comes back and the right hand rises to catch it
local Halo = {}
LegendClips.Halo = Halo

function Halo.build(s)
	local W, Wn = s.WindUp, s.WarnTime
	local tt = W + Wn -- the throw
	local flight = s.OutTime + s.HangTime + s.BackTime
	local thrown = {
		Root = P(-4, 0, 0, 0, -0.2),
		W = P(-8, 34),
		N = P(0, -26),
		R = P(92, 0, 20),
		RE = P(4),
		L = P(30, 0, -60),
		LE = P(30),
		RH = P(-24),
		RK = P(-20),
		LH = P(30),
		LK = P(-40),
	}
	local keys = {
		{ 0, {} },
		{
			W * 0.45,
			{ W = P(10), N = P(22), R = P(168, 0, 18), RE = P(16), L = P(168, 0, -18), LE = P(16), RK = P(-4) },
		},
		{
			W * 0.95,
			{ W = P(12), N = P(26), R = P(172, 0, 26), RE = P(30), L = P(172, 0, -26), LE = P(30) },
		},
		{
			W + Wn * 0.5,
			{
				Root = P(0, 0, 0, 0, -0.35),
				W = P(-4, -55),
				N = P(0, 45),
				R = P(10, 0, 86),
				RE = P(20),
				L = P(84, 0, -8),
				LE = P(6),
				RH = P(26),
				RK = P(-36),
				LH = P(-6),
				LK = P(-18),
			},
		},
		{
			tt - 0.06,
			{
				Root = P(0, 0, 0, 0, -0.45),
				W = P(-6, -70),
				N = P(0, 58),
				R = P(-4, 0, 92),
				RE = P(26),
				L = P(86, 0, -6),
				LE = P(4),
				RH = P(32),
				RK = P(-44),
				LH = P(-8),
				LK = P(-20),
			},
		},
		{ tt + 0.12, thrown },
		{ tt + flight - 0.25, thrown },
		{
			tt + flight + 0.05,
			{ W = P(6), N = P(12), R = P(160, 0, 20), RE = P(24), L = P(40, 0, -40), LE = P(20) },
		},
		{ tt + flight + 0.7, {} },
	}
	return {
		keys = keys,
		length = tt + flight + 0.75,
		blendIn = 0.1,
		blendOut = 0.35,
		defaults = { grip = -90, twoHand = 0, aimW = 0, turn = 180 },
		throwAt = tt,
	}
end

-- ----- Hellfire Lash (D6): the whip -----
-- summon  the right arm raised, whirling the whip overhead; the left fist clenched, shoulders hunched
-- aim     the whip drawn far back behind, the left arm pointing at the target, leaning in
-- crack   the arm snaps forward and down, the whole body behind it
-- yank    a heave back: elbow pulled in, leaning back on the back foot
-- launch  an upward rip of the arm over the head; then the demon stands
local Lash = {}
LegendClips.Lash = Lash

function Lash.build(s)
	local W, A = s.WindUp, s.AimTime
	local tc = W + A -- the crack
	local tl = tc + s.YankTime + s.LaunchDelay -- the launch
	local keys = {
		{ 0, {} },
		{
			W * 0.4,
			{ W = P(-4), N = P(-6), R = P(150, 0, 34), RE = P(30), L = P(30, 0, -26), LE = P(70), RK = P(-10) },
		},
		{
			W * 0.95,
			{ W = P(-6), N = P(-8), R = P(160, 0, 20), RE = P(20), L = P(36, 0, -26), LE = P(70) },
		},
		{
			W + A * 0.35,
			{
				Root = P(0, 0, 0, 0, -0.2),
				W = P(-10, -30),
				N = P(-6, 24),
				R = P(120, 0, 60),
				RE = P(70),
				L = P(88, 0, -4),
				LE = P(4),
				RH = P(24),
				RK = P(-30),
				LH = P(-10),
				LK = P(-14),
			},
		},
		{
			tc - 0.05,
			{
				Root = P(0, 0, 0, 0, -0.3),
				W = P(-6, -42),
				N = P(-4, 34),
				R = P(150, 0, 70),
				RE = P(90),
				L = P(84, 0, -4),
				LE = P(4),
				RH = P(28),
				RK = P(-36),
				LH = P(-10),
				LK = P(-16),
			},
		},
		{
			tc + 0.08,
			{
				Root = P(-10, 0, 0, 0, -0.45),
				W = P(-24, 10),
				N = P(4, -8),
				R = P(64, 0, 10),
				RE = P(4),
				L = P(20, 0, -40),
				LE = P(30),
				RH = P(40),
				RK = P(-46),
				LH = P(-14),
				LK = P(-20),
			},
		},
		{
			tc + s.YankTime * 0.8,
			{
				Root = P(6, 0, 0, 0, -0.35),
				W = P(12, 10),
				N = P(-4),
				R = P(40, 0, 30),
				RE = P(100),
				L = P(10, 0, -30),
				LE = P(40),
				RH = P(-14),
				RK = P(-20),
				LH = P(34),
				LK = P(-44),
			},
		},
		{
			tl + 0.1,
			{
				Root = P(8, 0, 0, 0, 0.1),
				W = P(14, -6),
				N = P(18),
				R = P(176, 0, 14),
				RE = P(6),
				L = P(40, 0, -40),
				LE = P(30),
				RH = P(-4),
				LH = P(6),
			},
		},
		{ tl + 0.5, { W = P(4), N = P(8), R = P(120, 0, 30), RE = P(30), L = P(20, 0, -30), LE = P(30) } },
		{ tl + 1.1, {} },
	}
	return {
		keys = keys,
		length = tl + 1.15,
		blendIn = 0.1,
		blendOut = 0.35,
		defaults = { grip = -90, twoHand = 0, aimW = 0, turn = 180 },
		crackAt = tc,
		launchAt = tl,
	}
end

-- ----- Mercy's Radiance (A8): the sceptre -----
-- summon  the right hand lifts the sceptre upright before the chest, the left hand open beside it
-- warn    both hands raise it high overhead, the body arched, the head up to the light
-- wave    swept down and forward to point at the cone, the left arm thrown out wide; held; then a calm stand
local Mercy = {}
LegendClips.Mercy = Mercy

function Mercy.build(s)
	local W, Wn = s.WindUp, s.WarnTime
	local tw = W + Wn -- the wave
	local swept = {
		Root = P(-6, 0, 0, 0, -0.15),
		W = P(-12),
		N = P(-4),
		R = P(92, 0, 4),
		RE = P(0),
		L = P(40, 0, -80),
		LE = P(10),
		RH = P(-20),
		RK = P(-10),
		LH = P(26),
		LK = P(-30),
	}
	local keys = {
		{ 0, {} },
		{ W * 0.5, { W = P(4), N = P(8), R = P(52, 0, 10), RE = P(70), L = P(40, 0, -30), LE = P(50) } },
		{ W * 0.95, { W = P(6), N = P(12), R = P(70, 0, 8), RE = P(60), L = P(50, 0, -40), LE = P(30) } },
		{
			W + Wn * 0.55,
			{ W = P(14), N = P(28), R = P(170, 0, 6), RE = P(10), L = P(150, 0, -40), LE = P(14), RK = P(-4) },
		},
		{
			tw - 0.08,
			{ W = P(16), N = P(30), R = P(176, 0, 4), RE = P(6), L = P(160, 0, -36), LE = P(10) },
		},
		{ tw + 0.1, swept },
		{ tw + 0.6, swept },
		{ tw + 1.2, {} },
	}
	return {
		keys = keys,
		length = tw + 1.25,
		blendIn = 0.1,
		blendOut = 0.4,
		defaults = { grip = -90, twoHand = 0, aimW = 0, turn = 180 },
		waveAt = tw,
	}
end

-- ----- Pact of Embers (D7): the dagger throw -----
-- summon  the dagger forms low in the right hand, the left hand raised to the burning half-mask
-- throw   drawn back over the shoulder, then a snap throw down the aim, the body following through
local Pact = {}
LegendClips.Pact = Pact

function Pact.build(s)
	local W = s.WindUp
	local keys = {
		{ 0, {} },
		{ W * 0.35, { W = P(-6), N = P(-10), R = P(20, 0, 20), RE = P(40), L = P(110, 0, -10), LE = P(120) } },
		{
			W * 0.85,
			{
				Root = P(0, 0, 0, 0, -0.15),
				W = P(4, -34),
				N = P(-4, 28),
				R = P(160, 0, 50),
				RE = P(100),
				L = P(80, 0, -10),
				LE = P(10),
				RH = P(20),
				RK = P(-26),
				LH = P(-8),
			},
		},
		{
			W + 0.08,
			{
				Root = P(-8, 0, 0, 0, -0.3),
				W = P(-22, 24),
				N = P(4, -20),
				R = P(76, 0, 4),
				RE = P(2),
				L = P(20, 0, -40),
				LE = P(30),
				RH = P(36),
				RK = P(-40),
				LH = P(-14),
				LK = P(-20),
			},
		},
		{ W + 0.35, { W = P(-8, 10), N = P(0, -8), R = P(50, 0, 20), RE = P(20), L = P(20, 0, -30), LE = P(30) } },
		{ W + 0.8, {} },
	}
	return {
		keys = keys,
		length = W + 0.85,
		blendIn = 0.1,
		blendOut = 0.3,
		defaults = { grip = -90, twoHand = 0, aimW = 0, turn = 180 },
		throwAt = W,
	}
end

-- ----- Aegis Sanctum (A5): plant the shield, raise the sword -----
-- summon  the shield forms on the left arm (held up in front), the short sword low in the right hand
-- plant   a deep wide stance: the shield driven down in front, the sword thrust straight up to the sky; the dome rises
-- hold    braced, breathing hard, the head up to the dome (a slow brace sway)
-- burst   the sword and the shield flung wide, the chest open to the sky, then the angel straightens
local Aegis = {}
LegendClips.Aegis = Aegis

function Aegis.build(s)
	local W, R, H = s.WindUp, s.RiseTime, s.HoldTime
	local tp = W -- the plant
	local tb = W + R + H -- the burst
	local braced = {
		Root = P(-4, 0, 0, 0, -0.55),
		W = P(-6, 8),
		N = P(16, -6),
		R = P(172, 0, 12),
		RE = P(6),
		L = P(58, 0, -14),
		LE = P(64),
		RH = P(34, 0, 14),
		RK = P(-48),
		LH = P(-6, 0, -16),
		LK = P(-34),
	}
	local keys = {
		{ 0, {} },
		{
			W * 0.4,
			{ W = P(4, 16), N = P(6, -10), R = P(-10, 0, 24), RE = P(30), L = P(70, 0, -10), LE = P(90), RK = P(-8) },
		},
		{
			W * 0.85,
			{
				Root = P(0, 0, 0, 0, 0.1),
				W = P(10, 20),
				N = P(14, -12),
				R = P(-24, 0, 30),
				RE = P(40),
				L = P(96, 0, -6),
				LE = P(70),
				RH = P(-6),
				LH = P(24),
				LK = P(-30),
			},
		},
		{ tp + 0.08, braced },
		{ tp + 0.25, { Root = P(-8, 0, 0, 0, -0.7), RK = P(-60), LK = P(-44), N = P(10, -6) } },
		{ tp + R, braced },
		{ tb - 0.12, braced },
		{
			tb + 0.1,
			{
				Root = P(6, 0, 0, 0, -0.1),
				W = P(14),
				N = P(26),
				R = P(150, 0, 62),
				RE = P(4),
				L = P(120, 0, -70),
				LE = P(10),
				RH = P(4, 0, 8),
				RK = P(-6),
				LH = P(-4, 0, -8),
				LK = P(-6),
			},
		},
		{ tb + 0.55, { W = P(6), N = P(8), R = P(60, 0, 30), RE = P(20), L = P(50, 0, -30), LE = P(30) } },
		{ tb + 1.0, {} },
	}
	return {
		keys = keys,
		length = tb + 1.05,
		blendIn = 0.12,
		blendOut = 0.35,
		defaults = { grip = -90, twoHand = 0, aimW = 0, turn = 180 },
		add = function(t: number)
			if t < tp + R or t > tb then
				return nil
			end
			local k = math.min((t - tp - R) / 0.3, 1) * math.min((tb - t) / 0.2, 1)
			local a = math.sin((t - tp) * 3) * k
			return { W = { 2 * a, 3 * a }, N = { -2 * a }, Root = { 0, 0, 0, 0, 0.05 * a } }
		end,
		plantAt = tp,
		burstAt = tb,
	}
end

-- ----- Warlord's Flail (D8): the walking whirl -----
-- summon  the flail forms in both hands low in front, the brute hunched, roaring
-- whirl   the right arm raised over the head swinging the flail round and round (the hand circling with the ball),
--         the chest turning with each turn, the left fist clenched in front; the legs keep walking (free)
-- slam    both arms bring the flail overhead and down into the ground in front
local Flail = {}
LegendClips.Flail = Flail

function Flail.build(s)
	local W, Wh, Sp, Sl = s.WindUp, s.WhirlTime, s.SpinTime, s.SlamTime
	local tw = W -- the whirl starts
	local ts = W + Wh -- the slam starts
	local whirl = {
		W = P(2),
		N = P(4),
		R = P(160, 0, 30),
		RE = P(24),
		L = P(70, 0, -24),
		LE = P(100),
	}
	local keys = {
		{ 0, {} },
		{
			W * 0.5,
			{ Root = P(-10), W = P(-18), N = P(20), R = P(30, 0, 10), RE = P(60), L = P(36, 0, -10), LE = P(70) },
		},
		{ W * 0.9, { W = P(-6), N = P(26), R = P(120, 0, 30), RE = P(30), L = P(60, 0, -30), LE = P(90) } },
		{ tw + 0.15, whirl },
		{ ts - 0.05, whirl },
		{ ts + Sl * 0.45, { W = P(14), N = P(10), R = P(176, 0, 6), RE = P(14), L = P(170, 0, -6), LE = P(14) } },
		{
			ts + Sl,
			{
				Root = P(-14, 0, 0, 0, -0.3),
				W = P(-30),
				N = P(-6),
				R = P(60, 0, 4),
				RE = P(4),
				L = P(56, 0, -4),
				LE = P(6),
			},
		},
		{ ts + Sl + 0.4, { W = P(-14), R = P(40, 0, 10), RE = P(20), L = P(36, 0, -10), LE = P(20) } },
		{ ts + Sl + 0.8, {} },
	}
	return {
		keys = keys,
		length = ts + Sl + 0.85,
		blendIn = 0.12,
		blendOut = 0.3,
		defaults = { grip = -90, twoHand = 0, aimW = 0, turn = 180 },
		free = { RH = true, RK = true, RA = true, LH = true, LK = true, LA = true },
		-- the whirl: the hand circles over the head with the ball, the chest turning after it
		add = function(t: number)
			if t < tw or t > ts then
				return nil
			end
			local k = math.min((t - tw) / 0.25, 1) * math.min((ts - t) / 0.15, 1)
			local a = (t - tw) / Sp * 2 * math.pi
			return {
				R = { 14 * math.sin(a) * k, 0, 18 * math.cos(a) * k },
				W = { 0, 16 * math.sin(a) * k },
				N = { 0, -8 * math.sin(a) * k },
			}
		end,
		whirlAt = tw,
		slamAt = ts,
	}
end

return LegendClips
