-- Downdraft look (Wind + Rain, Source "BothHands", pose "Downdraft"; Phase E 2026-12-10, look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1). Wind is invisible, so it reads through what it carries and
-- bends: pale see-through air, grey dust, leaves. Combo Spells twist: "slams players in the area flat to the
-- ground" (the server throws them DOWN and keeps them flat: Config Knockback Up < 0, Ragdoll).
--
--   charge   air gathers between the raised palms (Gust.charge: swirling ribbons, dust pulled in).
--   release  both palms press down hard; a pale shock cone and a thin needle of air shoot up into the sky.
--   warning  a pale ring marks the area. High above, the sky is wound up: wind ribbons circling and tightening under
--            a thin grey haze. On the ground every column's spot is marked by a thin pressure ring closing in on it,
--            and grit starts to stir there.
--   fall     each column of air (Blender AirColumn: thin ribbons twisting down a tube that flares at the foot) drives
--            down from the sky in a fraction of a second, pale and see-through, streaks of air racing down with it.
--   land     the crush: a short white peak, a pressure cone slammed into the ground, razor rings and grey wind
--            crescents blasting out flat along the floor, dust rolling out low all round, the floor combed flat by
--            streaks, leaves flung out, a dark pressure mark; the column thins away. Bodies inside flash storm teal
--            (the server throws them flat to the ground).
--   end      the wound-up sky unravels, the haze clears, the dust settles.
-- Landing spots and timing come from the server (server/Forms/Rain.luau), shared plumbing in Fx/SkyRain.luau.

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Ground = require(script.Parent.Ground)
local Gust = require(script.Parent.Gust)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local SkyRain = require(script.Parent.SkyRain)
local Wind = require(script.Parent.Wind)

local Downdraft = {}

local HIGH = 26 -- studs above the area where the air is wound up
local HAZE = Color3.fromRGB(170, 180, 186)

-- ===== charge =====

function Downdraft.charge(data, windUp: number)
	local h = Gust.charge(data, windUp)
	if not h then
		return nil
	end
	local el = Common.element(data.spell)
	local inner = h.stop
	function h.stop(cancelled: boolean)
		inner(cancelled)
		if cancelled then
			return
		end
		local char: Model? = data.caster
		local p = char and Common.castPoint(char, data.spell)
		if not p then
			return
		end
		SkyRain.skyCall(char, data.spell, el, Wind.AIR, { height = HIGH + 4, width = 0.15, core = Wind.AIR })
		Wind.cone(p, Vector3.yAxis, { size = 3, time = 0.2, speed = 30 })
		Common.sound("GustCast", p)
	end
	return h
end

-- ===== the cast =====

function Downdraft.cast(data)
	local R = SkyRain.begin(data)
	local el = R.el
	local drop = R.spell.DropRadius
	Common.sound("RainWarn", R.point)
	local edge = SkyRain.edge(R, Wind.AIR, { alpha = 0.35 })
	local sky = R.base + Vector3.new(0, HIGH, 0)

	-- the wound-up sky: wind ribbons circling and tightening under a thin grey haze
	local vortex = Wind.vortex({ n = if R.lod >= 0.5 then 7 else 4, life = R.total + 1 })
	local haze = SkyRain.deck(R, HIGH + 2, {
		Texture = Common.Tex.SmokeSim,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = Common.seq(HAZE, el.Dark),
		LightEmission = 0,
		LightInfluence = 0.3,
		Size = Common.nseq({ { 0, R.r * 0.8 }, { 1, R.r * 1.4 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.55 }, { 0.8, 0.65 }, { 1, 1 } }),
		Speed = NumberRange.new(0.5, 1.5),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(60, 90), -- the whole sheet turns one way, wound up
		Lifetime = NumberRange.new(1.3, 1.7),
		Rate = if R.lod >= 0.5 then 10 else 5,
	}, 2.2)
	local spinning = true
	Kit.every(function(_dt, t)
		if not spinning then
			vortex.stop()
			return false
		end
		local k = math.clamp(t / R.warning, 0, 1)
		vortex.update(sky, R.r * (1.3 - 0.5 * k), 3 + 4 * k, 3, 0)
		return true
	end)

	local columns = {}
	SkyRain.run(R, {
		formShare = 0.6,
		form = function(i: number, at: Vector3)
			local g = SkyRain.ground(at, 6)
			local hitAt = R.warning + (i - 1) * R.gap + R.fall - (i - 1) / #R.drops * R.warning * 0.6
			-- a thin pressure ring closing in on the spot, grit stirring
			Wind.ring(
				Mesh.up(g.position + g.normal * 0.1, g.normal),
				drop * 1.8,
				drop * 0.9,
				math.max(hitAt, 0.2),
				Wind.AIR,
				0.45
			)
			if R.lod >= 0.5 then
				local _, att =
					Common.anchor(CFrame.lookAt(g.position + g.normal * 0.2, g.position + g.normal * 2), hitAt + 0.3)
				local grit = Common.emitter(att, {
					Texture = Common.Tex.Specs,
					Color = ColorSequence.new(Wind.dustColor(g.position)),
					LightInfluence = 0.6,
					Size = Common.nseq({ { 0, 0.15 }, { 1, 0.05 } }),
					Speed = NumberRange.new(2, 4),
					SpreadAngle = Vector2.new(80, 80),
					EmissionDirection = Enum.NormalId.Front,
					Acceleration = Vector3.new(0, -8, 0),
					Lifetime = NumberRange.new(0.4, 0.7),
					Rate = 18,
				})
				task.delay(math.max(hitAt - 0.05, 0), function()
					grit.Enabled = false
				end)
			end
		end,
		fall = function(i: number, at: Vector3)
			local g = SkyRain.ground(at, 6)
			local foot = g.position
			local top = Vector3.new(foot.X, sky.Y, foot.Z)
			local col = Mesh.clone("AirColumn", {
				Material = Enum.Material.SmoothPlastic,
				Color = Wind.AIR,
				Transparency = 0.5,
			})
			local entry = { part = col, base = col and col.Size }
			columns[i] = entry
			-- streaks of air racing down with the foot
			local mover = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(top) })
			Common.cleanup(mover, R.fall + 0.5)
			local att = Instance.new("Attachment")
			att.Parent = mover
			local streaks = Common.emitter(att, {
				Texture = Common.Tex.Square,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Squash = Common.nseq({ { 0, 3 }, { 1, 2 } }),
				Color = ColorSequence.new(Wind.AIR),
				LightEmission = 0.6,
				Size = Common.nseq({ { 0, 0.12 }, { 1, 0 } }),
				Speed = NumberRange.new(40, 70),
				EmissionDirection = Enum.NormalId.Bottom,
				SpreadAngle = Vector2.new(12, 12),
				Lifetime = NumberRange.new(0.08, 0.14),
				Rate = 120 * R.lod,
				Shape = Enum.ParticleEmitterShape.Sphere,
			})
			Kit.every(function(_dt, t)
				local k = math.clamp(t / math.max(R.fall, 1e-3), 0, 1)
				local y = top.Y + (foot.Y - top.Y) * k * k
				local len = math.max(top.Y - y, 0.5)
				mover.CFrame = CFrame.new(Vector3.new(foot.X, y, foot.Z))
				if col and entry.base then
					local w = drop * 2 / entry.base.X
					col.Size = Vector3.new(entry.base.X * w, len, entry.base.Z * w)
					col.CFrame = CFrame.new(Vector3.new(foot.X, y + len / 2, foot.Z)) * CFrame.Angles(0, -t * 9, 0)
				end
				if k >= 1 then
					streaks.Enabled = false
					return false
				end
				return true
			end)
		end,
		land = function(i: number, at: Vector3, g)
			local db = SkyRain.dropBudget(R, at)
			local gp, gn = g.position, g.normal
			local dust = Wind.dustColor(gp)
			Common.sound("GustCast", gp)
			if i % 2 == 1 then
				Common.sound("SlamImpact", gp)
			end
			Common.shake(if R.mine then 0.35 else 0.18, 0.22, gp, 40)
			Wind.peak(gp + gn * 1.2, 5, 2, if i == 1 then R.budget else nil)
			Wind.cone(gp + gn * 2.5, -gn, { size = drop * 1.6, time = 0.18, white = true })
			-- the blast spreading flat along the floor
			local cf = Mesh.up(gp + gn * 0.15, gn)
			Wind.ring(cf, drop * 0.4, drop * 2.6, 0.32, Wind.AIR, 0.15)
			Wind.ring(cf, drop * 0.35, drop * 2.2, 0.4, dust, 0.4, Enum.Material.SmoothPlastic)
			Wind.crescentRing(gp + gn * 0.5, gn, if db.lod >= 0.5 then 6 else 3, drop * 0.9, {
				size = drop * 1.4,
				time = 0.3,
				sweep = 0.8,
				alternate = true,
				budget = db,
				minor = true,
			})
			Earth.dustRoll(gp, gn, drop * 2.2, { color = dust, jets = if db.lod >= 0.5 then 10 else 5, budget = db })
			for k = 1, 4 do
				local a = k / 4 * math.pi * 2 + math.random() * 0.6
				local d = Vector3.new(math.cos(a), 0, math.sin(a))
				Wind.streaks(gp + d * drop * 0.4, d, 2, drop * 1.2, { life = 1.2, spread = 1.5, budget = db })
				if k <= 2 then
					Wind.leaves(gp + gn * 0.3, d * 26, 2, { up = 6, budget = db })
				end
			end
			Ground.scorch(gp, gn, drop * 1.6, 1.4, 0.55)
			for _, v in ipairs(SkyRain.struck(R, at)) do
				local root = v:FindFirstChild("HumanoidRootPart") :: BasePart?
				Wind.hitBody(v, if root then root.Position - gp else nil, db)
			end
			local entry = columns[i]
			if entry and entry.part and entry.part.Parent then
				Kit.fade(entry.part, 0.25, { thin = "XZ" })
			end
		end,
		finish = function()
			edge.stop()
			haze.Enabled = false
			spinning = false
			Wind.ring(
				Mesh.up(R.base + Vector3.new(0, HIGH, 0), Vector3.yAxis),
				R.r * 0.6,
				R.r * 1.8,
				0.4,
				Wind.AIR,
				0.4
			)
		end,
	})
	-- safety
	task.delay(R.total + 3, function()
		spinning = false
		for _, e in pairs(columns) do
			if e.part and e.part.Parent then
				e.part:Destroy()
			end
		end
	end)
end

return Downdraft
