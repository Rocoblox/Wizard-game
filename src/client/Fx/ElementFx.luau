-- The Element half of a combo spell (W-004: Element + Form). A Form draws the shape (Bolt, Slam...) in the
-- Element's colours; this module adds what makes it *that* element: real flames and smoke on a Fireball,
-- frost mist and ice on an Ice Spear, white swirling air on an Air Blast, a real stone on a Stone Bullet,
-- clear water on a Water Bullet. Arcane adds nothing (the Forms
-- were designed in Arcane). Also draws the lasting status effects on a victim (Burn, Slow, Soaked).

local Common = require(script.Parent.Common)

local ElementFx = {}

local function flip(tex: string, props)
	local base = {
		Texture = tex,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Rotation = NumberRange.new(-30, 30),
		RotSpeed = NumberRange.new(-30, 30),
	}
	for k, v in pairs(props) do
		base[k] = v
	end
	return base
end

local function fireProps(props)
	local p = flip(Common.Tex.FireSim, {
		Color = ColorSequence.new(Color3.new(1, 1, 1)),
		LightEmission = 0.35,
		LightInfluence = 0,
		Brightness = 1.1,
	})
	for k, v in pairs(props) do
		p[k] = v
	end
	return p
end

ElementFx.flip = flip
ElementFx.fireProps = fireProps

-- Dress a flying projectile (`part` moves; emitters follow it). k = size (1 = a normal bolt).
function ElementFx.dress(part: BasePart, element: string, el, k: number?)
	local s = k or 1
	if element == "Fire" then
		Common.emitter(
			part,
			fireProps({ -- the ball is a rolling mass of real fire
				Size = Common.nseq({ { 0, 2.2 * s }, { 1, 3.6 * s } }),
				Transparency = Common.nseq({ { 0, 0.15 }, { 0.7, 0.3 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.53, 0.6),
				Speed = NumberRange.new(0, 1),
				SpreadAngle = Vector2.new(180, 180),
				Rate = 40,
				LockedToPart = false,
			})
		)
		Common.emitter(
			part,
			flip(Common.Tex.SmokeSim, { -- soot trailing behind
				Color = Common.seq(el.Dark),
				LightEmission = 0,
				LightInfluence = 0.4,
				Size = Common.nseq({ { 0, 1.5 * s }, { 1, 4 * s } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.45 }, { 1, 1 } }),
				Acceleration = Vector3.new(0, 4, 0),
				Lifetime = NumberRange.new(0.8, 1),
				Rate = 18,
			})
		)
		Common.emitter(part, { -- embers
			Texture = Common.Tex.Square,
			Color = Common.seq(el.Secondary, el.Primary),
			LightEmission = 1,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Squash = Common.nseq({ { 0, 2 }, { 1, 1 } }),
			Size = Common.nseq({ { 0, 0.18 }, { 1, 0 } }),
			Speed = NumberRange.new(3, 8),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, 10, 0),
			Lifetime = NumberRange.new(0.4, 0.8),
			Rate = 40,
		})
		Common.light(part, el.Light, 14 * s, 2.5)
	elseif element == "Frost" then
		Common.emitter(
			part,
			flip(Common.Tex.SmokeSim, { -- cold mist
				Color = Common.seq(el.Secondary),
				LightEmission = 0.2,
				LightInfluence = 0.6,
				Size = Common.nseq({ { 0, 1 * s }, { 1, 3 * s } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.6 }, { 1, 1 } }),
				Acceleration = Vector3.new(0, -2, 0),
				Lifetime = NumberRange.new(0.7, 0.9),
				Rate = 22,
			})
		)
		Common.emitter(part, { -- ice glints
			Texture = Common.Tex.Spark4,
			Color = Common.seq(el.Core),
			LightEmission = 1,
			Size = Common.nseq({ { 0, 0.5 }, { 1, 0 } }),
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 180),
			Lifetime = NumberRange.new(0.3, 0.5),
			Rate = 20,
		})
	elseif element == "Earth" then
		-- a real stone, not a glowing ball: the bolt's glow shell is hidden, the core becomes rough rock
		local shell = part:FindFirstChild("Part") :: BasePart?
		if shell then
			shell.Transparency = 1
		end
		part.Material = Enum.Material.Slate
		part.Color = el.Primary:Lerp(el.Dark, 0.45)
		part.Size = Vector3.one * 1.9 * s
		Common.emitter(
			part,
			flip(Common.Tex.SmokeSim, { -- dust streaming off it
				Color = Common.seq(el.Primary:Lerp(el.Dark, 0.3)),
				LightEmission = 0,
				LightInfluence = 0.8,
				Size = Common.nseq({ { 0, 1 * s }, { 1, 3.2 * s } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.5 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 0.8),
				Rate = 22,
			})
		)
		Common.emitter(part, { -- grit and pebbles shaken off
			Texture = Common.Tex.Rocks,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2,
			FlipbookMode = Enum.ParticleFlipbookMode.Random,
			Color = Common.seq(el.Primary:Lerp(el.Dark, 0.4)),
			LightEmission = 0,
			LightInfluence = 1,
			Size = Common.nseq({ { 0, 0.35 }, { 1, 0.2 } }),
			Speed = NumberRange.new(2, 5),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -60, 0),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-300, 300),
			Lifetime = NumberRange.new(0.4, 0.7),
			Rate = 18,
		})
	elseif element == "Water" then
		-- a ball of clear water: glassy shell, white water inside, spray and drops flying off
		local shell = part:FindFirstChild("Part") :: BasePart?
		if shell then
			shell.Material = Enum.Material.Glass
			shell.Color = el.Secondary:Lerp(el.Core, 0.3)
			shell.Transparency = 0.5
			shell.Reflectance = 0.4
		end
		part.Material = Enum.Material.SmoothPlastic
		part.Color = el.Core:Lerp(el.Secondary, 0.35)
		part.Transparency = 0.35
		Common.emitter(
			part,
			flip(Common.Tex.SprayBurst, { -- spray thrown off the ball
				Color = Common.seq(el.Core:Lerp(el.Secondary, 0.25)),
				LightEmission = 0.15,
				LightInfluence = 0.8,
				Size = Common.nseq({ { 0, 1.6 * s }, { 1, 2.4 * s } }),
				Transparency = Common.nseq({ { 0, 0.1 }, { 0.8, 0.3 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.55, 0.65),
				Speed = NumberRange.new(0, 1),
				Rate = 14,
			})
		)
		Common.emitter(part, { -- drops falling behind it
			Texture = Common.Tex.Specs,
			Color = Common.seq(el.Secondary),
			LightEmission = 0.2,
			Size = Common.nseq({ { 0, 0.2 }, { 1, 0.1 } }),
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -40, 0),
			Lifetime = NumberRange.new(0.4, 0.7),
			Rate = 35,
		})
	elseif element == "Wind" then
		Common.emitter(part, { -- swirls of air wrapping the ball
			Texture = Common.Tex.Swoosh,
			Color = Common.seq(el.Secondary),
			LightEmission = 0.6,
			Size = Common.nseq({ { 0, 2.4 * s }, { 1, 4 * s } }),
			Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-500, 500),
			Lifetime = NumberRange.new(0.25, 0.35),
			Rate = 30,
		})
		Common.emitter(
			part,
			flip(Common.Tex.SmokeSim, { -- pale dust stream
				Color = Common.seq(el.Secondary),
				LightEmission = 0.2,
				LightInfluence = 0.7,
				Size = Common.nseq({ { 0, 1 * s }, { 1, 3.5 * s } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.7 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 0.8),
				Rate = 16,
			})
		)
	end
end

-- The element's burst where a shape lands (a bolt impact, a slam). r = radius-ish size in studs.
function ElementFx.impact(point: Vector3, element: string, el, r: number)
	local _, att = Common.anchor(CFrame.new(point), 3)
	if element == "Fire" then
		Common.burst(
			att,
			math.clamp(math.floor(r / 2), 3, 10),
			fireProps({
				Size = Common.nseq({ { 0, r * 0.5 }, { 1, r * 0.9 } }),
				Transparency = Common.nseq({ { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } }),
				Speed = NumberRange.new(r * 0.5, r * 1.2),
				Drag = 4,
				SpreadAngle = Vector2.new(180, 60),
				Acceleration = Vector3.new(0, 6, 0),
				Lifetime = NumberRange.new(0.55, 0.65),
			})
		)
		Common.burst(
			att,
			4,
			flip(Common.Tex.SmokeSim, {
				Color = Common.seq(el.Dark),
				LightEmission = 0,
				LightInfluence = 0.4,
				Size = Common.nseq({ { 0, r * 0.4 }, { 1, r * 1.1 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.4 }, { 1, 1 } }),
				Speed = NumberRange.new(2, 5),
				Acceleration = Vector3.new(0, 5, 0),
				Lifetime = NumberRange.new(1, 1.3),
			})
		)
	elseif element == "Frost" then
		Common.burst(
			att,
			4,
			flip(Common.Tex.SmokeSim, {
				Color = Common.seq(el.Secondary),
				LightEmission = 0.2,
				LightInfluence = 0.6,
				Size = Common.nseq({ { 0, r * 0.3 }, { 1, r * 0.9 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.45 }, { 1, 1 } }),
				Speed = NumberRange.new(r * 0.5, r),
				Drag = 3,
				SpreadAngle = Vector2.new(180, 30),
				Lifetime = NumberRange.new(0.8, 1),
			})
		)
		Common.sparks(att, 14, {
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 1,
			Speed = NumberRange.new(r * 2, r * 4),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -30, 0),
			Lifetime = NumberRange.new(0.3, 0.5),
		})
	elseif element == "Earth" then
		Common.rocks(att, math.clamp(math.floor(r * 1.5), 8, 24), el.Primary:Lerp(el.Dark, 0.4), {
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(70, 70),
			Speed = NumberRange.new(r * 2, r * 4),
		})
		Common.burst(
			att,
			6,
			flip(Common.Tex.SmokeSim, {
				Color = Common.seq(el.Primary:Lerp(el.Dark, 0.3)),
				LightEmission = 0,
				LightInfluence = 0.8,
				Size = Common.nseq({ { 0, r * 0.4 }, { 1, r * 1.2 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.35 }, { 1, 1 } }),
				Speed = NumberRange.new(r, r * 2),
				Drag = 4,
				SpreadAngle = Vector2.new(180, 30),
				Lifetime = NumberRange.new(0.9, 1.2),
			})
		)
	elseif element == "Water" then
		Common.burst(
			att,
			math.clamp(math.floor(r / 3), 2, 6),
			flip(Common.Tex.SprayBurst, {
				Color = Common.seq(el.Core:Lerp(el.Secondary, 0.25)),
				LightEmission = 0.15,
				LightInfluence = 0.8,
				Size = Common.nseq({ { 0, r * 0.5 }, { 1, r * 0.75 } }),
				Transparency = Common.nseq({ { 0, 0.05 }, { 0.8, 0.2 }, { 1, 1 } }),
				Speed = NumberRange.new(0, r * 0.4),
				SpreadAngle = Vector2.new(60, 60),
				EmissionDirection = Enum.NormalId.Top,
				Lifetime = NumberRange.new(0.6, 0.75),
			})
		)
		Common.burst(
			att,
			4,
			flip(Common.Tex.SmokeSim, { -- mist
				Color = Common.seq(el.Core:Lerp(el.Secondary, 0.4)),
				LightEmission = 0.1,
				LightInfluence = 0.9,
				Size = Common.nseq({ { 0, r * 0.3 }, { 1, r } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.6 }, { 1, 1 } }),
				Speed = NumberRange.new(r * 0.5, r),
				Drag = 3,
				SpreadAngle = Vector2.new(180, 30),
				Lifetime = NumberRange.new(0.9, 1.2),
			})
		)
	elseif element == "Wind" then
		Common.burst(att, 6, {
			Texture = Common.Tex.Swoosh,
			Color = Common.seq(el.Secondary),
			LightEmission = 0.6,
			Size = Common.nseq({ { 0, r * 0.4 }, { 1, r * 1.3 } }),
			Transparency = Common.nseq({ { 0, 0.2 }, { 1, 1 } }),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-400, 400),
			Lifetime = NumberRange.new(0.35, 0.5),
		})
		Common.burst(
			att,
			6,
			flip(Common.Tex.SmokeSim, {
				Color = Common.seq(el.Secondary),
				LightEmission = 0.2,
				LightInfluence = 0.7,
				Size = Common.nseq({ { 0, r * 0.3 }, { 1, r } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.55 }, { 1, 1 } }),
				Speed = NumberRange.new(r * 1.5, r * 2.5),
				Drag = 4,
				SpreadAngle = Vector2.new(180, 15),
				Lifetime = NumberRange.new(0.6, 0.8),
			})
		)
	end
end

-- A fire spell put out by water (Waterfall): a hiss of white steam and a few dying embers.
function ElementFx.steam(point: Vector3)
	local fire = Common.Config.Spells.Elements.Fire
	local _, att = Common.anchor(CFrame.new(point), 2)
	Common.burst(
		att,
		6,
		flip(Common.Tex.SmokeSim, {
			Color = Common.seq(Color3.fromRGB(235, 240, 245)),
			LightEmission = 0.1,
			LightInfluence = 0.8,
			Size = Common.nseq({ { 0, 1.5 }, { 1, 5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.35 }, { 1, 1 } }),
			Speed = NumberRange.new(3, 8),
			SpreadAngle = Vector2.new(60, 60),
			EmissionDirection = Enum.NormalId.Top,
			Acceleration = Vector3.new(0, 4, 0),
			Drag = 2,
			Lifetime = NumberRange.new(0.9, 1.2),
		})
	)
	Common.burst(att, 8, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(fire.Core, fire.Primary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.2 }, { 1, 0 } }),
		Speed = NumberRange.new(4, 10),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -30, 0),
		Lifetime = NumberRange.new(0.3, 0.5),
	})
	Common.sound("CastFizzle", point) -- PLACEHOLDER until a steam hiss is picked
end

-- A small puff of the Element at one point (along a hook's chain, a whip's length...). Returns false for
-- Elements that have none (Arcane, Lightning: they crackle instead).
function ElementFx.puff(point: Vector3, element: string, el): boolean
	if element == "Arcane" or element == "Lightning" then
		return false
	end
	local _, att = Common.anchor(CFrame.new(point), 1.5)
	if element == "Fire" then
		Common.burst(
			att,
			1,
			fireProps({
				Size = Common.nseq({ { 0, 1.2 }, { 1, 2 } }),
				Transparency = Common.nseq({ { 0, 0.15 }, { 0.7, 0.3 }, { 1, 1 } }),
				Speed = NumberRange.new(0.5, 1.5),
				Acceleration = Vector3.new(0, 5, 0),
				Lifetime = NumberRange.new(0.53, 0.6),
			})
		)
	elseif element == "Frost" then
		Common.burst(
			att,
			1,
			flip(Common.Tex.SmokeSim, {
				Color = Common.seq(el.Secondary),
				LightEmission = 0.2,
				LightInfluence = 0.6,
				Size = Common.nseq({ { 0, 0.8 }, { 1, 2 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.55 }, { 1, 1 } }),
				Acceleration = Vector3.new(0, -2, 0),
				Lifetime = NumberRange.new(0.7, 0.8),
			})
		)
		Common.burst(att, 2, {
			Texture = Common.Tex.Spark4,
			Color = Common.seq(el.Core),
			LightEmission = 1,
			Size = Common.nseq({ { 0, 0.4 }, { 1, 0 } }),
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(180, 180),
			Lifetime = NumberRange.new(0.3, 0.5),
		})
	elseif element == "Wind" then
		Common.burst(att, 1, {
			Texture = Common.Tex.Swoosh,
			Color = Common.seq(el.Secondary),
			LightEmission = 0.6,
			Size = Common.nseq({ { 0, 1.2 }, { 1, 2.4 } }),
			Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-500, 500),
			Lifetime = NumberRange.new(0.25, 0.35),
		})
	elseif element == "Earth" then
		Common.burst(
			att,
			1,
			flip(Common.Tex.SmokeSim, {
				Color = Common.seq(el.Primary:Lerp(el.Dark, 0.3)),
				LightEmission = 0,
				LightInfluence = 0.8,
				Size = Common.nseq({ { 0, 0.8 }, { 1, 2.2 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.5 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 0.7),
			})
		)
		Common.rocks(att, 2, el.Primary:Lerp(el.Dark, 0.4), {
			Size = Common.nseq({ { 0, 0.35 }, { 1, 0.2 } }),
			Speed = NumberRange.new(1, 4),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -60, 0),
			Lifetime = NumberRange.new(0.4, 0.6),
		})
	elseif element == "Water" then
		Common.burst(att, 4, {
			Texture = Common.Tex.Specs,
			Color = Common.seq(el.Secondary),
			LightEmission = 0.2,
			Size = Common.nseq({ { 0, 0.2 }, { 1, 0.1 } }),
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -40, 0),
			Lifetime = NumberRange.new(0.4, 0.6),
		})
	end
	return true
end

-- Bubble (Water + Orb): a big wobbling bubble of water around the trapped body, until the server pops it
-- (TrappedUntil goes back to 0) -> a splash of drops and spray.
local bubbles: { [Model]: BasePart } = setmetatable({}, { __mode = "k" }) :: any
function ElementFx.bubble(victim: Model, effect: string, _time: number)
	local el = Common.Config.Spells.Elements.Water
	local root = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local old = bubbles[victim]
	if effect == "BubblePop" then
		if not old then
			return
		end
		bubbles[victim] = nil
		local at = old.Position
		old:Destroy()
		local _, att = Common.anchor(CFrame.new(at), 1.5)
		Common.burst(att, 30, {
			Texture = Common.Tex.Specs,
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 0.3,
			Size = Common.nseq({ { 0, 0.3 }, { 1, 0.15 } }),
			Speed = NumberRange.new(10, 20),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -50, 0),
			Lifetime = NumberRange.new(0.4, 0.7),
		})
		Common.burst(
			att,
			4,
			flip(Common.Tex.SprayBurst, {
				Color = Common.seq(el.Core:Lerp(el.Secondary, 0.25)),
				LightEmission = 0.15,
				LightInfluence = 0.8,
				Size = Common.nseq({ { 0, 3 }, { 1, 6 } }),
				Transparency = Common.nseq({ { 0, 0.1 }, { 0.8, 0.4 }, { 1, 1 } }),
				Speed = NumberRange.new(2, 5),
				SpreadAngle = Vector2.new(180, 180),
				Lifetime = NumberRange.new(0.55, 0.65),
			})
		)
		return
	end
	if old then
		old:Destroy()
	end
	local ball = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.5,
		CFrame = root.CFrame,
		Color = el.Secondary:Lerp(el.Core, 0.4),
		Material = Enum.Material.Glass,
		Transparency = 0.55,
		Reflectance = 0.45,
	})
	bubbles[victim] = ball
	Common.emitter(ball, { -- glints sliding over the skin
		Texture = Common.Tex.Spark4,
		Color = Common.seq(el.Core),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0 }, { 0.5, 0.5 }, { 1, 0 } }),
		Lifetime = NumberRange.new(0.3, 0.5),
		Rate = 6,
	})
	local t0 = os.clock()
	local conn
	conn = game:GetService("RunService").RenderStepped:Connect(function()
		if bubbles[victim] ~= ball or not ball.Parent or not root.Parent then
			conn:Disconnect()
			return
		end
		local t = os.clock() - t0
		local grow = math.clamp(t / 0.25, 0, 1)
		local d = 7.5 * (1 - (1 - grow) ^ 3)
		ball.Size = Vector3.new(d * (1 + math.sin(t * 7) * 0.04), d * (1 + math.sin(t * 7 + 2) * 0.04), d)
		ball.CFrame = CFrame.new(root.Position + Vector3.new(0, 0.3, 0))
	end)
	Common.cleanup(ball, 8) -- safety
end

-- A lasting status on a victim's body for `time` seconds (server: StatusService).
function ElementFx.status(victim: Model, effect: string, time: number)
	if effect == "Bubble" or effect == "BubblePop" then
		require(script.Parent.Bubble).trap(victim, effect, time) -- Phase C look (Fx/Bubble.luau)
		return
	end
	if effect == "Shock" then -- Lightning: arcs crawling over the body for a split second (Fx/Shock.luau)
		require(script.Parent.Shock).apply(victim, time)
		return
	end
	if effect == "Freeze" then -- frozen in a block of ice with an icon over the head (Fx/Freeze.luau)
		require(script.Parent.Freeze).apply(victim, time)
		return
	end
	if effect == "Dazzle" then -- Flash: a glint at the eyes; the victim's own screen whites out (client/ShadowVision)
		require(script.Parent.Dazzle).apply(victim, time)
		return
	end
	if effect == "Blind" then -- Shadow: smoke over the eyes; the victim's own screen darkens (client/ShadowVision)
		require(script.Parent.Void).blind(victim, time)
		return
	end
	if effect == "Heal" then -- Light: a soft warm glow on the caster who healed (Fx/Heal.luau)
		require(script.Parent.Heal).apply(victim, time)
		return
	end
	-- Rare Fire Reactions (Phase E wave 2): Burn variants with their own look, refreshed instead of stacked
	if effect == "LongBurn" then -- Dark Flame: black-violet fire for the whole long burn (Fx/DarkFlame.luau)
		require(script.Parent.DarkFlame).status(victim, time)
		return
	end
	if effect == "StrongBurn" then -- Lava: fierce flames and molten drips (Fx/Lava.luau)
		require(script.Parent.Lava).status(victim, time)
		return
	end
	if effect == "Root" then -- Rare (Sinkhole...): stone plates gripping the feet (Fx/Root.luau)
		require(script.Parent.Root).apply(victim, time)
		return
	end
	if effect == "StrongSlow" then -- Rare (Mud): the legs caked in mud, heavy drips (Fx/Mud.luau)
		require(script.Parent.Mud).status(victim, time)
		return
	end
	-- Rare Lightning / Wind Reactions: Pull (Magnet, Hurricane...: dragged toward a point, Fx/Pull.luau) and Speed
	-- (Aurora: ribbons of light round the body while it runs faster, Fx/Aurora.luau)
	if effect == "Pull" then
		require(script.Parent.Pull).apply(victim, time)
		return
	end
	if effect == "Speed" then
		require(script.Parent.Aurora).status(victim, time)
		return
	end
	local torso = victim:FindFirstChild("UpperTorso") or victim:FindFirstChild("HumanoidRootPart")
	if not torso or time <= 0 then
		return
	end
	local Config = Common.Config.Spells.Elements
	local list = {}
	if effect == "Burn" then
		-- refreshed, not stacked: Steam and other lingering spells re-apply Burn every second, and each call used to add
		-- a new set of flames to the body (review 2026-12-10). Same helper as Lava / Dark Flame.
		require(script.Parent.FireReactions).lasting("Burn", victim, time, function(body)
			local flames = {}
			local el = Config.Fire
			table.insert(
				flames,
				Common.emitter(
					body,
					fireProps({
						Size = Common.nseq({ { 0, 1 }, { 1, 2.2 } }),
						Transparency = Common.nseq({ { 0, 0.2 }, { 0.7, 0.35 }, { 1, 1 } }),
						Speed = NumberRange.new(1, 2),
						Acceleration = Vector3.new(0, 6, 0),
						Lifetime = NumberRange.new(0.53, 0.6),
						Rate = 10,
						EmissionDirection = Enum.NormalId.Top,
					})
				)
			)
			table.insert(
				flames,
				Common.emitter(
					body,
					flip(Common.Tex.SmokeSim, {
						Color = Common.seq(el.Dark),
						LightEmission = 0,
						LightInfluence = 0.4,
						Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
						Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.55 }, { 1, 1 } }),
						Speed = NumberRange.new(2, 3),
						EmissionDirection = Enum.NormalId.Top,
						Lifetime = NumberRange.new(0.9, 1.1),
						Rate = 4,
					})
				)
			)
			return flames
		end)
		return
	end
	if effect == "Slow" then
		local el = Config.Frost
		table.insert(
			list,
			Common.emitter(
				torso,
				flip(Common.Tex.SmokeSim, { -- cold mist sinking off the body
					Color = Common.seq(el.Secondary),
					LightEmission = 0.2,
					LightInfluence = 0.6,
					Size = Common.nseq({ { 0, 1 }, { 1, 2.5 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.6 }, { 1, 1 } }),
					Acceleration = Vector3.new(0, -3, 0),
					Lifetime = NumberRange.new(0.8, 1),
					Rate = 6,
				})
			)
		)
		table.insert(
			list,
			Common.emitter(torso, {
				Texture = Common.Tex.Spark4,
				Color = Common.seq(el.Core),
				LightEmission = 1,
				Size = Common.nseq({ { 0, 0 }, { 0.5, 0.4 }, { 1, 0 } }),
				Speed = NumberRange.new(0.5, 1),
				SpreadAngle = Vector2.new(180, 180),
				Lifetime = NumberRange.new(0.4, 0.6),
				Rate = 8,
			})
		)
	elseif effect == "Soaked" then
		local el = Config.Water
		table.insert(
			list,
			Common.emitter(torso, { -- drips
				Texture = Common.Tex.Specs,
				Color = Common.seq(el.Secondary),
				LightEmission = 0.3,
				Size = Common.nseq({ { 0, 0.18 }, { 1, 0.1 } }),
				Speed = NumberRange.new(0, 1),
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, -30, 0),
				Lifetime = NumberRange.new(0.4, 0.6),
				Rate = 14,
			})
		)
	end
	task.delay(time, function()
		for _, e in ipairs(list) do
			e.Enabled = false
			Common.cleanup(e, 1.5)
		end
	end)
end

return ElementFx
