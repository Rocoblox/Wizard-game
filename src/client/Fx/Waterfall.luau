-- Waterfall look (W-038, W-039; rebuilt 2026-12-10 after the owner's review: "water fall needs major work, looks
-- like wall is invisible in parts").
--
-- Why it looked invisible: the earlier fixes had made every solid layer invisible (panels, lip and foam core all
-- Transparency 1, to hide a hard picture-frame outline), so the whole curtain was drawn by 9 thin camera-facing
-- Beams using the "Swoosh" texture, a curved air streak that is mostly empty. Each strand was also 30-75 %
-- see-through, the edge strands started lower and ended higher and every strand faded out over its bottom third:
-- a few faint scribbles with holes between them, an empty bottom and empty corners.
--
-- Now the curtain is a real body of water made of its own seamless textures (Tools/VfxTextures/make_waterfall.py):
--   * a water BOX (width x height x thickness): the WaterfallSheet texture (solid falling water, never see-through
--     more than ~45 %, foam streaks, feathered ragged sides) on its front, back, left and right faces, scrolling
--     down. The box part itself is invisible (a Texture still draws on a Transparency-1 part), so there is no
--     hard outline; the sides of the picture are feathered instead. From the front, the side and behind there is
--     always a full sheet of water: no gaps from any camera angle.
--   * a deeper, darker sheet inside it (depth) and a fast layer of white foam ropes (WaterfallStreaks) in front
--     (shimmer); the three layers scroll at different speeds.
--   * camera-facing strands (Beams with the same sheet texture) spilling from the crest at uneven heights: a
--     ragged, living top and sides, and body when seen edge-on.
--   * the crest: water rolling over the top face toward the front, a thick white churning foam band, spray and mist
--     boiling off it, drips falling.
--   * the foot: thick white foam and spray where it hits the ground (front and back), mist rolling out, drops
--     kicked up, splash crowns and foam ripples spreading over the floor, the ground wet under it.
--   * sun glints sparkling down the face, white water streaks pouring down it.
-- Phases:
--  0. Charge (Fx/Charge.luau OWN, pose "both arms reach high, then pull down"): water wells up out of the ground
--     along the line where the wall will stand (unchanged).
--  1. Rise (0.3 s): it bursts up out of the ground at full width, overshoots and settles, the lip curling forward;
--     a glint, splash crowns and a short cool floor light along the foot.
--  2. Advance (while the server slides it forward, WallMove): it leans into the push, a bow wave of white water
--     is driven ahead of its foot, foam rings spread from the front and the ground is left wet behind it.
--  3. Crash ("WallCrash", now the moment the wall stops): the landing zone is marked; it rears up (a burst of
--     spray off the crest), then the whole curtain pitches forward over its front edge, trailing spray, and lands
--     flat; a big white burst, breaking crests racing on, a sheet of water and foam running over the zone, drops,
--     puddles, every body in the zone flashes water blue.
-- The solid wall and the damage are the server's (Forms/Wall.luau); this only draws it.

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local WallMove = require(script.Parent.WallMove)
local Water = require(script.Parent.Water)

local Waterfall = {}

local RISE = 0.3 -- seconds for the water to burst up to full height (the wall now stands only while it advances)
-- Scroll directions (both checked in Studio 2026-12-10 with a test picture): a growing Texture.OffsetStudsV moves the
-- picture UP a side face, so the water pours with a shrinking offset; a positive Beam TextureSpeed runs from
-- Attachment0 (top) to Attachment1 (bottom).
local POUR = -1
local FLOW = 1
local SHEET = Common.Tex.WaterfallSheet or Common.Tex.Swoosh
local STREAKS = Common.Tex.WaterfallStreaks or Common.Tex.Swoosh

-- live walls, so WallCrash can find the one it belongs to
local live: { [string]: any } = {}

local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end
Waterfall.key = key

local function waterColor(el): Color3
	return el.Secondary:Lerp(el.Core, 0.3)
end

local function foamColor(el): Color3
	return el.Core:Lerp(Color3.new(1, 1, 1), 0.35)
end

local function spray(el, props)
	local p = Kit.flip("WaterSplash", {
		Color = ColorSequence.new(foamColor(el), foamColor(el):Lerp(el.Secondary, 0.5)),
		LightEmission = 0.2,
		LightInfluence = 0.55,
		Rotation = NumberRange.new(-10, 10),
		RotSpeed = NumberRange.new(0),
	})
	for k, v in pairs(props) do
		p[k] = v
	end
	return p
end

local function mist(el, props)
	local p = Kit.flip("FrostMist", {
		Color = ColorSequence.new(el.Core:Lerp(el.Secondary, 0.3)),
		LightEmission = 0.1,
		LightInfluence = 0.7,
	})
	for k, v in pairs(props) do
		p[k] = v
	end
	return p
end

-- a darkened wet patch on the ground (the scorch decal tinted to wet, see-through)
local function wet(pos: Vector3, normal: Vector3, size: number, life: number, el)
	local plate = Ground.scorch(pos, normal, size, life, 0.55)
	local d = plate and plate:FindFirstChildOfClass("Decal")
	if d then
		d.Color3 = Water.colors(el).wet
	end
end

-- streaks of water scrolling down one face of a panel (used by the crash's ground sheet)
local function streaks(panel: BasePart, face: Enum.NormalId, el, transparency: number): Texture
	local tex = Instance.new("Texture")
	tex.Texture = STREAKS
	tex.Face = face
	tex.Color3 = foamColor(el)
	tex.Transparency = transparency
	tex.StudsPerTileU = 3
	tex.StudsPerTileV = 8
	tex.Parent = panel
	return tex
end

-- One face of the curtain: a scrolling water texture with exactly one tile across (so the feathered, ragged
-- sides of the picture are the sides of the water, not a hard edge).
local function face(state, part: BasePart, f: Enum.NormalId, o)
	local tex = Instance.new("Texture")
	tex.Texture = o.tex or SHEET
	tex.Face = f
	tex.Color3 = o.color
	tex.Transparency = o.alpha
	tex.StudsPerTileU = o.u
	tex.StudsPerTileV = o.v
	tex.OffsetStudsV = math.random() * o.v
	tex.Parent = part
	table.insert(state.textures, { tex = tex, speed = o.speed, alpha = o.alpha, across = o.across })
	return tex
end

function Waterfall.up(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local duration: number = data.duration
	local w, h, t = size.X, size.Y, size.Z
	local m = WallMove.new(data)
	local cw = Water.colors(el)
	local life = duration + 2 -- safety: everything goes even if no WallCrash ever comes
	local budget = Kit.budget.new(cf.Position, Kit.isMine(data.caster))
	local lod = budget.lod
	local state = {
		el = el,
		m = m,
		w = w,
		h = h,
		t = t,
		height = 0.3, -- how tall the water stands now (studs)
		curl = 0, -- how far the top leans forward (studs)
		tilt = 0, -- radians pitched forward about the front of its foot (the crash)
		parts = {},
		emitters = {},
		textures = {},
		banks = {},
		crashing = false,
		gone = false,
	}
	live[key(data)] = state
	local function keep(p: BasePart): BasePart
		table.insert(state.parts, p)
		Common.cleanup(p, life)
		return p
	end
	local function emit(parent: Instance, props): ParticleEmitter
		local e = Common.emitter(parent, props)
		table.insert(state.emitters, e)
		return e
	end
	local bright = cw.water:Lerp(cw.foam, 0.3)

	-- 1. the body of water. Each layer is an invisible part whose faces carry the scrolling water texture.
	--    z = offset (in thickness units, + = back), d = depth of the part (thickness units; 0 = a thin sheet)
	state.layers = {}
	local function layer(z: number, d: number): BasePart
		local p = keep(Common.part({
			Size = Vector3.new(w, 0.3, math.max(t * d, 0.05)),
			CFrame = cf,
			Transparency = 1,
		}))
		table.insert(state.layers, { part = p, z = z, d = d })
		return p
	end
	-- the deep core inside the water: darker, slower (depth behind the bright face)
	local core = layer(0.05, 0)
	face(
		state,
		core,
		Enum.NormalId.Front,
		{ color = cw.deep:Lerp(cw.water, 0.35), alpha = 0.2, u = w * 0.97, v = 13, speed = 11 }
	)
	face(
		state,
		core,
		Enum.NormalId.Back,
		{ color = cw.deep:Lerp(cw.water, 0.35), alpha = 0.2, u = w * 0.97, v = 13, speed = 11 }
	)
	-- the water box: front, back and both thin sides
	local box = layer(0, 0.85)
	face(state, box, Enum.NormalId.Front, { color = bright, alpha = 0.08, u = w, v = 9, speed = 16 })
	face(state, box, Enum.NormalId.Back, { color = bright, alpha = 0.12, u = w, v = 10, speed = 15 })
	face(state, box, Enum.NormalId.Left, { color = bright, alpha = 0.1, u = t * 0.85, v = 9, speed = 16 })
	face(state, box, Enum.NormalId.Right, { color = bright, alpha = 0.1, u = t * 0.85, v = 9, speed = 16 })
	-- the top: water rolling over toward the front edge (seen from above or from a jump there is no open lid)
	face(state, box, Enum.NormalId.Top, { color = cw.foam:Lerp(bright, 0.4), alpha = 0.05, u = w, v = 4, speed = 6 })
	-- white foam ropes racing down just in front of (and behind) the face: the shimmer
	local ropes = layer(-0.47, 0)
	face(state, ropes, Enum.NormalId.Front, { tex = STREAKS, color = cw.foam, alpha = 0, u = 3.2, v = 7, speed = 24 })
	local ropesBack = layer(0.47, 0)
	face(
		state,
		ropesBack,
		Enum.NormalId.Back,
		{ tex = STREAKS, color = cw.foam, alpha = 0.15, u = 3.6, v = 8, speed = 22 }
	)
	state.box = box

	-- the volume the particles live in (white water and glints down the face)
	local body = keep(Common.part({ Size = Vector3.new(w, 0.3, t * 0.5), CFrame = cf, Transparency = 1 }))
	state.body = body
	local faceP = keep(Common.part({ Size = Vector3.new(w * 0.9, 0.3, 0.1), CFrame = cf, Transparency = 1 }))
	state.faceP = faceP

	-- the strands spilling over the crest at uneven heights (camera-facing, so they give the water body from any
	-- side and a ragged living top). Same solid sheet texture: no holes in them.
	state.strands = {}
	local NS = 7
	for i = 1, NS do
		local u = (i - 0.5) / NS - 0.5 -- -0.5 .. 0.5 across
		local side = math.abs(u) * 2 -- 0 centre .. 1 edge
		local a = 0.25 + side * 0.2 + math.random() * 0.08
		local top = Instance.new("Attachment")
		top.Parent = body
		local bottom = Instance.new("Attachment")
		bottom.Parent = body
		local b = Instance.new("Beam")
		b.Attachment0 = top
		b.Attachment1 = bottom
		b.FaceCamera = true
		b.Segments = 10
		b.Texture = SHEET
		b.TextureMode = Enum.TextureMode.Wrap
		b.TextureLength = 7 + math.random() * 3
		b.TextureSpeed = FLOW * (1.2 + math.random() * 0.6)
		b.LightEmission = 0.15
		b.LightInfluence = 0.75
		b.Color = if i % 2 == 0 then ColorSequence.new(cw.foam, bright) else ColorSequence.new(bright, cw.water)
		b.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, math.min(a + 0.2, 1)),
			NumberSequenceKeypoint.new(0.06, a),
			NumberSequenceKeypoint.new(0.85, a + 0.05),
			NumberSequenceKeypoint.new(1, 0.9),
		})
		local bw = w / NS * 1.7
		b.Width0 = bw * 0.9
		b.Width1 = bw * 1.1 -- spreads a little as it falls
		b.Enabled = false
		b.Parent = body
		table.insert(state.strands, {
			beam = b,
			top = top,
			bottom = bottom,
			x = u * w * 0.92,
			drop = math.random() * 0.8 - 0.5, -- some spill from above the top: a ragged crest line
			phase = math.random() * 6,
		})
	end
	task.delay(0.03, function()
		for _, S in ipairs(state.strands) do
			S.beam.Enabled = not state.gone
		end
	end)
	emit(body, { -- white water streaks pouring down the face, top to foot
		Texture = Common.Tex.Square,
		Color = Common.seq(foamColor(el), foamColor(el):Lerp(el.Secondary, 0.4)),
		LightEmission = 0.35,
		LightInfluence = 0.5,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, -2.8 }, { 1, -2.8 } }), -- negative = long along the fall (checked in Studio)
		Size = Common.nseq({ { 0, 0.3 }, { 1, 0.4 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.1, 0.2 }, { 0.85, 0.35 }, { 1, 1 } }),
		Speed = NumberRange.new(16, 22),
		EmissionDirection = Enum.NormalId.Bottom,
		SpreadAngle = Vector2.new(1, 1),
		Acceleration = Vector3.new(0, -20, 0),
		Lifetime = NumberRange.new(0.35, 0.5),
		Rate = w * 5 * lod,
	})
	emit(faceP, { -- sun glints sparkling down the wet face (tiny, short, hot)
		Texture = Common.Tex.StarFlash4 or Common.Tex.Spark4 or Common.Tex.Sparkle,
		Color = Common.seq(Color3.new(1, 1, 1), el.Core),
		LightEmission = 1,
		LightInfluence = 0,
		Size = Common.nseq({ { 0, 0.2 }, { 0.3, 0.75 }, { 1, 0 } }),
		Transparency = Common.nseq({ { 0, 0.1 }, { 1, 0.6 } }),
		Speed = NumberRange.new(10, 16),
		EmissionDirection = Enum.NormalId.Bottom,
		SpreadAngle = Vector2.new(0, 0),
		Lifetime = NumberRange.new(0.1, 0.18),
		Rate = w * 2.2 * lod,
	})
	emit(body, { -- a few bright drops glittering inside the sheet
		Texture = Common.Tex.Specs,
		Color = Common.seq(Color3.new(1, 1, 1)),
		LightEmission = 0.7,
		Size = Common.nseq({ { 0, 0.08 }, { 1, 0.16 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.1 }, { 1, 1 } }),
		Speed = NumberRange.new(2.5, 5),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(10, 10),
		Lifetime = NumberRange.new(0.5, 0.9),
		Rate = w * 2 * lod,
	})

	-- 2. the crest at the top: a glossy breaking crest, a churning white foam band, spray and mist boiling off it
	local lip = keep(Common.part({ Size = Vector3.new(w, 1, 1.4), CFrame = cf, Transparency = 1 }))
	state.lip = lip
	-- (no glossy WaterCrest mesh here any more: on the standing curtain it read as a flat glass lid from above;
	-- the crest is the water rolling over the top face, the foam band and the spray)
	do -- the churning foam band along the crest: a soft white rope across the whole width
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(-w / 2 - 0.3, 0, 0)
		a0.Parent = lip
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(w / 2 + 0.3, 0, 0)
		a1.Parent = lip
		local band = Instance.new("Beam")
		band.Attachment0 = a0
		band.Attachment1 = a1
		band.FaceCamera = true
		band.Texture = STREAKS
		band.TextureMode = Enum.TextureMode.Wrap
		band.TextureLength = 3
		band.TextureSpeed = 0.6
		band.Color = ColorSequence.new(cw.foam)
		band.LightEmission = 0.25
		band.LightInfluence = 0.6
		band.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.06, 0.15),
			NumberSequenceKeypoint.new(0.94, 0.15),
			NumberSequenceKeypoint.new(1, 1),
		})
		band.Width0 = 2.4
		band.Width1 = 2.4
		band.Segments = 4
		band.Parent = lip
		local glow = band:Clone() -- a soft body under the ropes so the band is never empty
		glow.Texture = Common.Tex.GlowSoft or Common.Tex.Glow
		glow.TextureMode = Enum.TextureMode.Stretch
		glow.TextureSpeed = 0
		glow.Color = ColorSequence.new(cw.foam:Lerp(cw.water, 0.25))
		glow.Width0 = 3
		glow.Width1 = 3
		glow.Parent = lip
		state.bands = { band, glow }
	end
	state.lipSpray = emit(
		lip,
		spray(el, { -- foam churning over the crest
			Size = Common.nseq({ { 0, 1.4 }, { 1, 2.6 } }),
			Transparency = Common.nseq({ { 0, 0.15 }, { 0.8, 0.45 }, { 1, 1 } }),
			Speed = NumberRange.new(1.5, 4),
			SpreadAngle = Vector2.new(60, 60),
			EmissionDirection = Enum.NormalId.Top,
			Acceleration = Vector3.new(0, -12, 0),
			Lifetime = NumberRange.new(0.55, 0.65),
			Rate = w * 2.5 * lod,
		})
	)
	emit(
		lip,
		mist(el, { -- mist boiling off the crest
			Size = Common.nseq({ { 0, 2 }, { 1, 4.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.55 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(60, 60),
			EmissionDirection = Enum.NormalId.Top,
			Drag = 1,
			Lifetime = NumberRange.new(0.8, 1.1),
			Rate = w * 0.7 * lod,
		})
	)
	emit(lip, { -- drips falling off the crest
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core),
		LightEmission = 0.3,
		LightInfluence = 0.6,
		Size = Common.nseq({ { 0, 0.2 }, { 1, 0.12 } }),
		Speed = NumberRange.new(1, 4),
		SpreadAngle = Vector2.new(40, 40),
		Acceleration = Vector3.new(0, -60, 0),
		Lifetime = NumberRange.new(0.5, 0.8),
		Rate = w * 3 * lod,
	})

	-- 3. the foot: thick white foam and spray, mist rolling out, drops kicked up
	local foot = keep(Common.part({ Size = Vector3.new(w + 0.5, 0.6, t + 1.6), CFrame = cf, Transparency = 1 }))
	state.foot = foot
	emit(
		foot,
		spray(el, {
			Size = Common.nseq({ { 0, 3 }, { 1, 4.8 } }),
			Transparency = Common.nseq({ { 0, 0 }, { 0.8, 0.25 }, { 1, 1 } }),
			Speed = NumberRange.new(2, 6),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(50, 50),
			Acceleration = Vector3.new(0, -18, 0),
			Lifetime = NumberRange.new(0.55, 0.65),
			Rate = w * 4.5 * lod,
		})
	)
	emit(
		foot,
		mist(el, {
			Size = Common.nseq({ { 0, 3.5 }, { 1, 9 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.4 }, { 1, 1 } }),
			Speed = NumberRange.new(3, 6),
			SpreadAngle = Vector2.new(85, 85),
			EmissionDirection = Enum.NormalId.Top,
			Drag = 1.5,
			Lifetime = NumberRange.new(1.2, 1.6),
			Rate = w * 1.6 * lod,
		})
	)
	emit(foot, { -- drops kicked out of the foam
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core),
		LightEmission = 0.3,
		LightInfluence = 0.6,
		Size = Common.nseq({ { 0, 0.18 }, { 1, 0.1 } }),
		Speed = NumberRange.new(6, 12),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(60, 60),
		Acceleration = Vector3.new(0, -60, 0),
		Lifetime = NumberRange.new(0.4, 0.7),
		Rate = w * 3 * lod,
	})
	-- the thick white foam bank where the water hits the ground, in front of and behind the faces
	for _, side in ipairs({ -1, 1 }) do
		local bank = keep(Common.part({ Size = Vector3.new(w, 0.5, 1), CFrame = cf, Transparency = 1 }))
		table.insert(state.banks, { part = bank, z = side * (t / 2 + 0.5) })
		emit(
			bank,
			mist(el, {
				Color = ColorSequence.new(cw.foam, cw.mist),
				LightEmission = 0.25,
				LightInfluence = 0.55,
				Size = Common.nseq({ { 0, 2.6 }, { 1, 5 } }),
				Transparency = Common.nseq({ { 0, 0.6 }, { 0.15, 0.15 }, { 0.7, 0.35 }, { 1, 1 } }),
				Speed = NumberRange.new(1, 3),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(70, 70),
				Drag = 2,
				Lifetime = NumberRange.new(0.7, 1),
				Rate = w * (if side < 0 then 2.4 else 1.4) * lod,
			})
		)
	end

	-- the bow wave: white water driven ahead of the foot while it advances (Front = the way it moves)
	local bow = keep(Common.part({ Size = Vector3.new(w, 0.4, 0.4), CFrame = cf, Transparency = 1 }))
	state.bow = bow
	local bowSpray = emit(
		bow,
		spray(el, {
			Size = Common.nseq({ { 0, 2.2 }, { 1, 3.8 } }),
			Transparency = Common.nseq({ { 0, 0.05 }, { 0.8, 0.35 }, { 1, 1 } }),
			Speed = NumberRange.new(7, 13),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(20, 35),
			Acceleration = Vector3.new(0, -35, 0),
			Lifetime = NumberRange.new(0.5, 0.6),
			Rate = w * 4 * lod,
			Enabled = data.advance ~= nil,
		})
	)

	-- the swell bursting out of the ground as it starts
	local _, sa = Common.anchor(cf * CFrame.new(0, -h / 2 + 0.3, 0), 1.5)
	local sh = sa.Parent :: BasePart
	sh.Size = Vector3.new(w, 0.4, t + 1)
	Common.burst(
		sh,
		math.floor(w * 1.5),
		spray(el, {
			Size = Common.nseq({ { 0, 2 }, { 1, 4 } }),
			Transparency = Common.nseq({ { 0, 0.1 }, { 0.8, 0.35 }, { 1, 1 } }),
			Speed = NumberRange.new(6, 12),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(30, 30),
			Acceleration = Vector3.new(0, -30, 0),
			Lifetime = NumberRange.new(0.55, 0.65),
		})
	)
	local footPos = (cf * CFrame.new(0, -h / 2, 0)).Position
	local across = cf.RightVector
	for i = -1, 1 do
		Water.glint(footPos + across * (w * 0.33 * i) + Vector3.yAxis * 1.2, el, 3.5, 2)
		Water.crown(footPos + across * (w * 0.33 * i), Vector3.yAxis, 4.5, el, { time = 0.55, tall = 1.3 })
	end
	Kit.floorLight(footPos, el.Light, w * 0.8, 1.2, 0.6, { budget = budget })
	Common.sound("SplashCast", cf.Position)
	Common.sound("WallUp", cf.Position)

	-- every frame: place everything on the wall's current frame, at its current height, curl and tilt
	local t0 = os.clock()
	local nextWet, nextCrest, nextRing = 0, 0, 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		if state.gone or not lip.Parent then
			conn:Disconnect()
			return
		end
		local age = os.clock() - t0
		local movingNow = m.moving()
		if not state.crashing then
			local k = math.clamp(age / RISE, 0, 1)
			local e = 1 - (1 - k) ^ 3 -- bursts up fast, then settles
			state.height = 0.3 + (h - 0.3) * e + math.sin(k * math.pi) * h * 0.08 -- overshoots a little
			-- the top curls forward while it bursts up, leans into the push while it advances, then bobs
			local push = if movingNow then 0.7 else 0.35
			state.lean = (state.lean or 0) + (push - (state.lean or 0)) * math.min(dt * 6, 1)
			state.curl = math.sin(k * math.pi) * 1.2 + state.lean * k + math.sin(age * 3) * 0.08
		end
		local hh = state.height
		-- the frame pivots about the front edge of its foot (for the crash), then the bottom-centre; the bottom
		-- sits a little under the floor so the water has no bottom line (the foam covers the rest)
		local base = m.cf() * CFrame.new(0, -h / 2, -t / 2) * CFrame.Angles(-state.tilt, 0, 0) * CFrame.new(0, 0, t / 2)
		local lean = math.atan2(state.curl, math.max(hh, 0.1))
		local sheetCf = base * CFrame.Angles(-lean, 0, 0)
		local tall = hh / math.cos(lean) + 0.4
		for _, L in ipairs(state.layers) do
			L.part.Size = Vector3.new(w, tall, L.part.Size.Z)
			L.part.CFrame = sheetCf * CFrame.new(0, tall / 2 - 0.4, L.z * t)
		end
		body.Size = Vector3.new(w, math.max(hh - 0.6, 0.2), t * 0.5)
		body.CFrame = sheetCf * CFrame.new(0, hh / 2, 0)
		faceP.Size = Vector3.new(w * 0.9, math.max(hh - 1, 0.2), 0.1)
		faceP.CFrame = sheetCf * CFrame.new(0, hh / 2, -t * 0.5)
		for _, S in ipairs(state.strands) do
			local wob = math.sin(age * 2.3 + S.phase) * 0.2
			S.top.Position = Vector3.new(S.x, hh / 2 + 0.1 - S.drop + wob, -0.2)
			S.bottom.Position = Vector3.new(S.x * 1.03, -hh / 2 - 0.2, 0.1)
		end
		lip.CFrame = sheetCf * CFrame.new(0, tall - 0.4, -0.1)
		state.lipCf = sheetCf * CFrame.new(0, tall - 0.6, -0.2)
		-- splash crowns breaking at the foot and foam rings spreading out over the floor, again and again
		nextCrest -= dt
		if nextCrest <= 0 and not state.crashing and age > RISE then
			nextCrest = if lod >= 1 then 0.3 else 0.7
			local fp = (base * CFrame.new((math.random() - 0.5) * w * 0.85, 0, -t / 2 - 0.4)).Position
			Water.crown(fp, Vector3.yAxis, 3 + math.random() * 1.5, el, { time = 0.45, tall = 1.1 })
		end
		nextRing -= dt
		if nextRing <= 0 and not state.crashing and age > RISE * 0.5 and lod >= 0.5 then
			nextRing = if movingNow then 0.18 else 0.35
			for _, z in ipairs({ -t / 2 - 0.8, t / 2 + 0.8 }) do
				local rp = (base * CFrame.new((math.random() - 0.5) * w * 0.8, 0, z)).Position
				local g = Ground.find(rp + Vector3.yAxis * 2, Vector3.yAxis, 5)
				if g then
					Water.foamRing(g.position, g.normal, 1, 3.5 + math.random() * 2, 0.8, el, 0.3)
				end
			end
		end
		foot.CFrame = base * CFrame.new(0, 0.3, 0)
		for _, B in ipairs(state.banks) do
			B.part.CFrame = base * CFrame.new(0, 0.5, B.z)
		end
		bow.CFrame = base * CFrame.new(0, 0.4, -t / 2 - 0.6)
		bowSpray.Enabled = movingNow and not state.crashing
		for _, T in ipairs(state.textures) do
			T.tex.OffsetStudsV += POUR * T.speed * dt -- water pouring down
		end
		-- the ground goes wet where it stands and wherever it advances
		nextWet -= dt
		if nextWet <= 0 and not state.crashing and (movingNow or not state.wetLaid) then
			nextWet = 0.15
			state.wetLaid = not movingNow -- once it stands, one last patch under it
			local at = base.Position
			local g = Ground.find(at + Vector3.new(0, 1, 0), Vector3.yAxis, 4)
			if g then
				wet(g.position, g.normal, math.max(w * 0.75, t + 3), math.max(duration - age, 0.5) + 0.8, el)
			end
		end
		if age > life then
			conn:Disconnect()
		end
	end)

	task.delay(life, function()
		state.gone = true
		live[key(data)] = nil
	end)
end

-- The end: it rears up once more and pitches forward into a breaking wave that crashes over the zone in front.
-- data = { caster, spell, seq, cframe, size, fall, reach }
function Waterfall.crash(data, _wallState)
	local state = live[key(data)] -- (our own record; the state Wall.luau passes is its own, not ours)
	local el = if state then state.el else Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local w, h = size.X, size.Y
	local fall: number = data.fall or 0.35
	local reach: number = data.reach or h
	local look = cf.LookVector
	local footCf = cf * CFrame.new(0, -h / 2, 0)

	if state and not state.gone then
		live[key(data)] = nil
		state.crashing = true
		local h0 = state.height
		local c0 = state.curl
		local s0 = os.clock()
		local rear = fall * 0.35
		-- it rears: a burst of white spray thrown up off the crest, and the crest keeps streaming spray as it falls
		if state.lip and state.lip.Parent then
			Common.burst(
				state.lip,
				math.floor(state.w * 1.5),
				spray(el, {
					Size = Common.nseq({ { 0, 2 }, { 1, 4 } }),
					Transparency = Common.nseq({ { 0, 0.05 }, { 0.8, 0.35 }, { 1, 1 } }),
					Speed = NumberRange.new(8, 14),
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(35, 35),
					Acceleration = Vector3.new(0, -30, 0),
					Lifetime = NumberRange.new(0.55, 0.65),
				})
			)
		end
		if state.lipSpray then
			state.lipSpray.Rate = state.w * 7
		end
		local conn
		conn = RunService.RenderStepped:Connect(function()
			local k = os.clock() - s0
			if k < rear then -- rears up taller, the lip curling over further
				local a = k / rear
				state.height = h0 + h * 0.18 * math.sin(a * math.pi * 0.5)
				state.curl = c0 + 1.6 * a
				state.tilt = -0.12 * math.sin(a * math.pi) -- leans back a touch before it goes
			else -- pitches forward, accelerating like something falling
				local a = math.clamp((k - rear) / (fall - rear), 0, 1)
				state.tilt = a * a * math.rad(95)
				state.curl = c0 + 1.6 + a * 2.5
			end
			if k >= fall then
				conn:Disconnect()
				state.gone = true
				for _, e in ipairs(state.emitters) do
					e.Enabled = false
				end
				for _, S in ipairs(state.strands or {}) do
					S.beam.Enabled = false
				end
				for _, b in ipairs(state.bands or {}) do
					b.Enabled = false
				end
				-- the curtain lies flat in the burst now: its water soaks away fast (the parts are invisible; their
				-- textures are the water)
				for _, T in ipairs(state.textures) do
					Common.tween(T.tex, 0.18, { Transparency = 1 })
				end
				for _, p in ipairs(state.parts) do
					Common.tween(p, 0.12, { Transparency = 1 })
					Common.cleanup(p, 1.5)
				end
			end
		end)
	end

	-- the landing zone marked on the ground at once (area attack: telegraph before it lands)
	do
		local mark = footCf + look * math.min(h * 0.7, reach * 0.6)
		local g = Ground.find(mark.Position + Vector3.new(0, 2, 0), Vector3.yAxis, 6)
		if g then
			Mesh.play(if Mesh.has("FoamRing") then "FoamRing" else "ThinRing", {
				cf = CFrame.lookAt(g.position + g.normal * 0.06, g.position + g.normal * 0.06 + look),
				scale = Vector3.new(w / 2.1, 1, reach / 2),
				time = fall + 0.4,
				hold = 0.8,
				color = el.Core,
				material = Enum.Material.SmoothPlastic,
				alpha = { 0.35, 1 },
			})
			Water.wetGround(g.position, g.normal, math.max(w, reach) * 0.9, fall + 3, el)
		end
	end

	-- the crash, when it hits the ground
	task.delay(fall, function()
		local land = footCf + look * math.min(h * 0.7, reach * 0.6)
		local g = Ground.find(land.Position + Vector3.new(0, 2, 0), Vector3.yAxis, 6)
		local landPos = if g then g.position else land.Position
		local zone = CFrame.lookAt(landPos, landPos + look)

		-- a big burst of white water and spray along the line where it lands
		local _, a = Common.anchor(zone * CFrame.new(0, 0.5, 0), 2)
		local holder = a.Parent :: BasePart
		holder.Size = Vector3.new(w, 0.6, 2)
		Common.burst(
			holder,
			math.floor(w * 2),
			spray(el, {
				Size = Common.nseq({ { 0, 2.5 }, { 1, 5.5 } }),
				Transparency = Common.nseq({ { 0, 0.05 }, { 0.8, 0.3 }, { 1, 1 } }),
				Speed = NumberRange.new(12, 22),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(35, 35),
				Acceleration = Vector3.new(0, -40, 0),
				Lifetime = NumberRange.new(0.55, 0.65),
			})
		)
		Common.burst(holder, math.floor(w * 5), {
			Texture = Common.Tex.Specs,
			Color = Common.seq(el.Core),
			LightEmission = 0.3,
			LightInfluence = 0.6,
			Size = Common.nseq({ { 0, 0.25 }, { 1, 0.15 } }),
			Speed = NumberRange.new(14, 28),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(60, 60),
			Acceleration = Vector3.new(0, -70, 0),
			Lifetime = NumberRange.new(0.7, 1.1),
		})
		Common.burst(
			holder,
			math.floor(w * 0.8),
			mist(el, {
				Size = Common.nseq({ { 0, 3 }, { 1, 7 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.5 }, { 1, 1 } }),
				Speed = NumberRange.new(3, 7),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(80, 80),
				Lifetime = NumberRange.new(1.2, 1.6),
			})
		)
		Common.sound("SplashCast", landPos)
		Common.sound("BodyLand", landPos)
		Common.shake(0.4, 0.25, landPos, 40)

		-- the reel beats: a glint, glossy crests pitching forward across the width, crowns along the line
		local budget = Kit.budget.new(landPos, Kit.isMine(data.caster))
		local side = zone.RightVector
		Water.glint(landPos + Vector3.yAxis * 1.5, el, w * 0.5, 2)
		local nCrest = if budget.lod >= 1 then 3 else 2
		for i = 1, nCrest do
			local off = ((i - 0.5) / nCrest - 0.5) * w
			local p0 = landPos + side * off + Vector3.yAxis * 1.4
			Water.body(if Mesh.has("WaterCrest") then "WaterCrest" else "WaveCrest", {
				cf = CFrame.lookAt(p0, p0 + look) * Water.CREST_TURN,
				scale = Vector3.new(w / nCrest / 3 * 1.25, 1.9, 1.4),
				grow = Vector3.new(1.1, 0.4, 1.4),
				vel = look * 22,
				drag = 3,
				gravity = 6,
				time = 0.5,
				hold = 0.35,
				alpha = { 0, 1 },
			}, el)
			Water.crown(landPos + side * off, Vector3.yAxis, 4, el, { time = 0.5, tall = 1.2 })
		end
		Kit.floorLight(landPos, el.Light, w * 0.7, 1.3, 0.45, { budget = budget })
		-- a wide ring of foam thrown out over the floor from where it landed
		Water.foamRing(landPos, if g then g.normal else Vector3.yAxis, w * 0.25, w * 0.75, 0.9, el, 0.1)
		Water.drops(a, 40, el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(60, 60),
			Speed = NumberRange.new(16, 30),
		}, budget)
		-- every body in the zone flashes water blue (the crash message has no victim list)
		for _, body in ipairs(Water.bodiesNear(landPos + look * reach * 0.3, math.max(w * 0.5, reach) + 1, data.caster)) do
			local r = body:FindFirstChild("HumanoidRootPart") :: BasePart?
			if r then
				local rel = zone:PointToObjectSpace(r.Position)
				if math.abs(rel.X) <= w / 2 + 1.5 and rel.Z <= 2 and rel.Z >= -(reach + 2) then
					Water.overlay(body, el)
				end
			end
		end

		-- a sheet of water racing along the ground to the edge of the zone, foam at its front
		local startPos = footCf.Position
		local length = reach + 1
		local sheet = Common.part({
			Size = Vector3.new(0.08, w, 0.5),
			CFrame = CFrame.lookAt(startPos, startPos + look)
				* CFrame.new(0, 0.08, 0)
				* CFrame.Angles(0, 0, math.pi / 2),
			Color = waterColor(el),
			Material = Enum.Material.Glass,
			Transparency = 1, -- (fix 2026-12-10b: a visible block drew a crisp rectangle; the foam front, the
			Reflectance = 0.35, -- crests and the wet sheen carry the look)
		})
		sheet.Shape = Enum.PartType.Block
		local sheetTex = streaks(sheet, Enum.NormalId.Right, el, 1)
		local front = Common.part({ Size = Vector3.new(w, 0.5, 0.6), CFrame = CFrame.new(startPos), Transparency = 1 })
		local frontFoam = Common.emitter(
			front,
			spray(el, {
				Size = Common.nseq({ { 0, 1.5 }, { 1, 3 } }),
				Transparency = Common.nseq({ { 0, 0.1 }, { 0.8, 0.4 }, { 1, 1 } }),
				Speed = NumberRange.new(3, 7),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(40, 40),
				Acceleration = Vector3.new(0, -25, 0),
				Lifetime = NumberRange.new(0.55, 0.65),
				Rate = w * 6,
			})
		)
		local RACE = 0.35
		local r0 = os.clock()
		local rc
		rc = RunService.RenderStepped:Connect(function(dt)
			local k = math.clamp((os.clock() - r0) / RACE, 0, 1)
			local e = 1 - (1 - k) ^ 2
			local len = math.max(length * e, 0.5)
			local base = CFrame.lookAt(startPos, startPos + look) * CFrame.new(0, 0.08, -len / 2)
			sheet.Size = Vector3.new(0.08, w, len)
			sheet.CFrame = base * CFrame.Angles(0, 0, math.pi / 2)
			front.CFrame = CFrame.lookAt(startPos, startPos + look) * CFrame.new(0, 0.3, -len)
			sheetTex.OffsetStudsV -= 10 * dt
			if k >= 1 then
				rc:Disconnect()
				frontFoam.Enabled = false
				Common.tween(sheet, 1, { Transparency = 1 })
				Common.tween(sheetTex, 1, { Transparency = 1 })
			end
		end)
		Common.cleanup(sheet, RACE + 1.2)
		Common.cleanup(front, RACE + 1.2)

		-- the ground left wet over the zone, then it soaks away
		for i = 0, 2 do
			local p = startPos + look * (length * (i + 0.5) / 3)
			local gg = Ground.find(p + Vector3.new(0, 2, 0), Vector3.yAxis, 6)
			if gg then
				wet(gg.position, gg.normal, math.max(w, length / 2.5), 1.6, el)
				if i ~= 1 then
					Water.puddle(gg.position + zone.RightVector * (math.random() - 0.5) * w * 0.5, gg.normal, 4, el, 3)
				end
			end
		end
	end)
end

-- ===== charge: water welling up out of the ground where the wall will stand =====

function Waterfall.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el, spell = Common.element(data.spell)
	local c = Water.colors(el)
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local flat = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	flat = if flat.Magnitude > 0.05 then flat.Unit else Vector3.new(0, 0, -1)
	local at = root.Position + flat * (spell.Distance or 7)
	local g = Ground.find(at + Vector3.yAxis * 3, Vector3.yAxis, 10)
	local pos = if g then g.position else at - Vector3.new(0, 3, 0)
	local w: number = spell.Width or 14
	-- a flat pad along the line: spurts of drops and foam bubbling up off it
	local pad = Common.part({
		Size = Vector3.new(w, 1.2, 0.2),
		-- Front (-Z) faces up, the long side (X) lies across the cast direction
		CFrame = CFrame.fromMatrix(pos + Vector3.yAxis * 0.15, flat:Cross(Vector3.yAxis).Unit, -flat, -Vector3.yAxis),
		Transparency = 1,
	})
	Common.cleanup(pad, windUp + 1.2)
	local spurt = Common.emitter(pad, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, -2.4 }, { 1, -1.6 } }), -- negative = long along the flight
		Color = Common.seq(c.foam, el.Secondary),
		LightEmission = 0.35,
		LightInfluence = 0.5,
		Size = Common.nseq({ { 0, 0.12 }, { 1, 0.06 } }),
		Rate = 40 * lod,
		Speed = NumberRange.new(5, 11),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(12, 12),
		Acceleration = Vector3.new(0, -40, 0),
		Lifetime = NumberRange.new(0.3, 0.5),
	})
	local foam = Common.emitter(
		pad,
		Kit.flip("FrostMist", {
			Color = ColorSequence.new(c.mist),
			LightEmission = 0.1,
			LightInfluence = 0.7,
			Rate = if lod > 0.3 then 10 else 0,
			Size = Common.nseq({ { 0, 1 }, { 1, 2.6 } }),
			Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
			Speed = NumberRange.new(1, 2.5),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(20, 20),
			Lifetime = NumberRange.new(0.6, 0.8),
		})
	)
	for i = -1, 1 do
		local gg = Ground.find(pos + flat:Cross(Vector3.yAxis) * (w * 0.33 * i) + Vector3.yAxis * 3, Vector3.yAxis, 8)
		if gg then
			Water.wetGround(gg.position, gg.normal, w * 0.42, windUp + 2, el)
		end
	end
	Common.sound("SplashCast", pos)
	local done = false
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			spurt.Enabled = false
			foam.Enabled = false
			if cancelled then
				Common.sound("CastFizzle", pos)
			end
		end,
	}
end

return Waterfall
