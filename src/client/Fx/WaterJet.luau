-- Water Jet look (Water + Beam, Source "BothHands"; Phase C reel bar). A high-pressure jet like a fire hose.
--
-- In plain words, phase by phase:
--   charge   (0.45 s, pose: both hands brought together at the chest as the water gathers) water is drawn up off
--            the ground (drops and thin streaks leaping up) into a glossy churning ball between the palms (deep-
--            blue rim, clear glass body, white foam heart), a foam ring spinning round it, the ground going wet.
--   fire     (hands thrust out, angled down) frame one: a white glint at the hands, a glossy fan of water bursting
--            off the nozzle, a thin foam ring snapping out, a kick of spray back over the caster; then the jet: a
--            twisted glossy rope of water (WaterRope stretched along it: deep-blue rim, clear body, white foam
--            core) inside streaked white turbulent skins racing along it, spray and mist peeling off its sides,
--            drops shaken off and falling with gravity.
--   end      where it hits, water explodes off the surface again and again: glossy splash crowns, the splash
--            flipbook, heavy drops, foam rings spreading over a growing puddle on darkening wet ground; a struck
--            body flashes water blue (re-flashed while the jet stays on it); a short cool floor light.
--   stop     the jet thins out and its water collapses, raining down along where it was; a last splash.
-- Interface: charge (Fx/Charge.luau OWN), cast (Fx/Beam.luau Own; timing from Fx/BeamRig.luau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeamRig = require(script.Parent.BeamRig)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Water = require(script.Parent.Water)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local WaterJet = {}

-- ===== charge =====

function WaterJet.charge(data, windUp: number)
	return Water.orb(data, windUp, { r0 = 0.3, r1 = 1.3, wet = 6 })
end

-- ===== the jet =====

local function skin(a0: Attachment, a1: Attachment, width: number, color: Color3, alpha: number, parent: Instance)
	local b = Instance.new("Beam")
	b.Attachment0 = a0
	b.Attachment1 = a1
	b.Width0 = width * 0.7
	b.Width1 = width
	b.FaceCamera = true
	b.LightEmission = 0.15
	b.LightInfluence = 0.75
	b.Segments = 1
	b.Color = ColorSequence.new(color)
	b.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.9),
		NumberSequenceKeypoint.new(0.04, alpha),
		NumberSequenceKeypoint.new(1, alpha),
	})
	b.Texture = Common.Tex.Swoosh
	b.TextureMode = Enum.TextureMode.Wrap
	b.Parent = parent
	return b
end

local function splashProps(el, props)
	local c = Water.colors(el)
	local p = Kit.flip("WaterSplash", {
		Color = ColorSequence.new(c.foam, c.foam:Lerp(el.Secondary, 0.5)),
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

local function mistProps(el, props)
	local p = Kit.flip("FrostMist", {
		Color = ColorSequence.new(Water.colors(el).mist),
		LightEmission = 0.1,
		LightInfluence = 0.7,
	})
	for k, v in pairs(props) do
		p[k] = v
	end
	return p
end

function WaterJet.cast(data)
	local el = Common.element(data.spell)
	local c = Water.colors(el)
	local dir: Vector3 = data.dir
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local budget = Kit.budget.new(root.Position, Kit.isMine(char))
	local lod = budget.lod

	local startPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1 })
	local endPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1 })
	local a0 = Instance.new("Attachment")
	a0.Parent = startPart
	local a1 = Instance.new("Attachment")
	a1.Parent = endPart
	local endAtt = Instance.new("Attachment")
	endAtt.Parent = endPart
	local tunnel = Common.part({ Size = Vector3.one, Transparency = 1 }) -- a box along the jet, sheds spray
	local rope: { { part: BasePart, w: number } } = {}
	local skins: { Beam } = {}
	local emitters: { ParticleEmitter } = {}
	local nextCrown, nextWet, nextRipple, nextOverlay = 0, 0, 0, 0
	local puddleAt: Vector3? = nil

	local function ropePiece(color: Color3, material: Enum.Material, alpha: number, reflect: number, w: number)
		local p = Mesh.clone("WaterRope", {
			Color = color,
			Material = material,
			Transparency = alpha,
			Reflectance = reflect,
		})
		if not p then
			p = Common.part({
				Shape = Enum.PartType.Cylinder,
				Color = color,
				Material = material,
				Transparency = alpha,
				Reflectance = reflect,
			})
			p:SetAttribute("Cyl", true)
		end
		table.insert(rope, { part = p, w = w })
	end

	BeamRig.run(data, {
		start = function(s, e, n, _hit)
			-- frame one: glint, a glossy fan off the nozzle, a foam ring snapping out, a kick of spray back
			Water.glint(s, el, 4, 2)
			Water.body(if Mesh.has("WaterFan") then "WaterFan" else "SplashCrown", {
				cf = Mesh.along(s + dir * 0.5, dir, math.random() * 6),
				scale = Vector3.new(1, 1.2, 1),
				grow = Vector3.new(1.6, 1.7, 1.6),
				time = 0.25,
				hold = 0.2,
				alpha = { 0, 1 },
			}, el)
			Mesh.play("RingThin", {
				cf = Mesh.up(s + dir * 1.2, dir),
				scale = Vector3.new(0.7, 3, 0.7),
				grow = Vector3.new(3, 0.2, 3),
				time = 0.2,
				hold = 0,
				color = c.foam,
				material = Enum.Material.SmoothPlastic,
				alpha = { 0.1, 1 },
			})
			local _, ka = Common.anchor(CFrame.lookAt(s, s - dir + Vector3.yAxis * 0.4), 1.5)
			Water.drops(ka, 20, el, {
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(50, 50),
				Speed = NumberRange.new(6, 14),
			}, budget)
			Kit.floorLight(e + n * 0.5, el.Light, 10, 1.1, (data.beamTime or 1.5) + 0.3, { budget = budget })
			Common.sound("BeamFire", root)
			Common.sound("SplashCast", s)
			Common.shake(0.3, 0.25, s, 28)

			-- the jet: a glossy twisted rope (rim, body, foam core) inside streaked skins
			ropePiece(c.deep, Enum.Material.Glass, 0.5, 0.25, 1.45)
			ropePiece(c.water, Enum.Material.Glass, 0.2, 0.5, 1.25)
			ropePiece(c.foam, Enum.Material.Neon, 0.5, 0, 0.75)
			table.insert(skins, skin(a0, a1, 2.6, c.deep:Lerp(c.water, 0.6), 0.65, startPart))
			table.insert(skins, skin(a0, a1, 1.9, c.foam, 0.35, startPart))
			table.insert(skins, skin(a0, a1, 1.1, Color3.new(1, 1, 1), 0.4, startPart))
			for i, b in ipairs(skins) do
				b.TextureLength = 3 + i * 1.5
				b.TextureSpeed = 9 + i * 4
			end
			table.insert(
				emitters,
				Common.emitter(
					tunnel,
					splashProps(el, { -- spray peeling off the sides
						Rate = 18 * lod,
						Size = Common.nseq({ { 0, 1.2 }, { 1, 2.2 } }),
						Transparency = Common.nseq({ { 0, 0.3 }, { 0.8, 0.5 }, { 1, 1 } }),
						Speed = NumberRange.new(1, 4),
						SpreadAngle = Vector2.new(180, 180),
						Lifetime = NumberRange.new(0.5, 0.6),
					})
				)
			)
			if lod > 0.3 then
				table.insert(
					emitters,
					Common.emitter(
						tunnel,
						mistProps(el, { -- fine mist drifting off it
							Rate = 10,
							Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
							Transparency = Common.nseq({ { 0, 0.65 }, { 1, 1 } }),
							Speed = NumberRange.new(1, 3),
							SpreadAngle = Vector2.new(180, 180),
							Lifetime = NumberRange.new(0.8, 1.1),
						})
					)
				)
			end
			table.insert(
				emitters,
				Common.emitter(tunnel, { -- drops shaken off the jet, falling (thin streaks)
					Texture = Common.Tex.Square,
					Orientation = Enum.ParticleOrientation.VelocityParallel,
					Squash = Common.nseq({ { 0, 2.4 }, { 1, 1.6 } }),
					Rate = 90 * lod,
					Color = Common.seq(c.foam, el.Secondary),
					LightEmission = 0.35,
					LightInfluence = 0.5,
					Size = Common.nseq({ { 0, 0.1 }, { 1, 0.05 } }),
					Speed = NumberRange.new(12, 26),
					Acceleration = Vector3.new(0, -70, 0),
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(14, 14),
					Lifetime = NumberRange.new(0.4, 0.7),
				})
			)
			table.insert(
				emitters,
				Common.emitter(
					endAtt,
					splashProps(el, { -- water exploding off what it hits
						Rate = 16,
						Size = Common.nseq({ { 0, 4.5 }, { 1, 6 } }),
						Transparency = Common.nseq({ { 0, 0.05 }, { 0.75, 0.2 }, { 1, 1 } }),
						Speed = NumberRange.new(1, 4),
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(25, 25),
						Lifetime = NumberRange.new(0.55, 0.65),
					})
				)
			)
			table.insert(
				emitters,
				Common.emitter(endAtt, { -- heavy drops thrown off the splash
					Texture = Common.Tex.Square,
					Orientation = Enum.ParticleOrientation.VelocityParallel,
					Squash = Common.nseq({ { 0, 2.4 }, { 1, 1.8 } }),
					Rate = 100 * lod,
					Color = Common.seq(c.foam, el.Secondary),
					LightEmission = 0.35,
					LightInfluence = 0.5,
					Size = Common.nseq({ { 0, 0.14 }, { 1, 0.07 } }),
					Speed = NumberRange.new(20, 38),
					Acceleration = Vector3.new(0, -80, 0),
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(75, 75),
					Lifetime = NumberRange.new(0.45, 0.8),
				})
			)
			if lod > 0.3 then
				table.insert(
					emitters,
					Common.emitter(
						endAtt,
						mistProps(el, { -- white foam and mist billowing round it
							Rate = 8,
							Color = ColorSequence.new(c.foam),
							Size = Common.nseq({ { 0, 2.5 }, { 1, 6 } }),
							Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
							Speed = NumberRange.new(3, 6),
							SpreadAngle = Vector2.new(90, 90),
							EmissionDirection = Enum.NormalId.Front,
							Lifetime = NumberRange.new(0.9, 1.2),
						})
					)
				)
			end
		end,

		step = function(dt, t, s, e, n, hit)
			local len = (e - s).Magnitude
			local d = (e - s).Unit
			startPart.CFrame = CFrame.lookAt(s, e)
			endPart.CFrame = CFrame.lookAt(e, e + n)
			tunnel.CFrame = CFrame.lookAt(s + d * len * 0.5, e)
			tunnel.Size = Vector3.new(1.4, 1.4, math.max(len - 1, 0.5))
			local wob = 1 + math.sin(t * 47) * 0.07 + math.sin(t * 19) * 0.05
			for i, r in ipairs(rope) do
				local w = r.w * (if i == 3 then 1 / wob else wob)
				if r.part:GetAttribute("Cyl") then
					r.part.Size = Vector3.new(len, w, w)
					r.part.CFrame = CFrame.lookAt(s + d * len * 0.5, e) * CFrame.Angles(0, math.pi / 2, 0)
				else
					r.part.Size = Vector3.new(w, len, w)
					r.part.CFrame = BeamRig.along(s, e, t * (7 + i * 2)) -- twisting along its length
				end
			end
			for i, b in ipairs(skins) do
				local w = ({ 2.6, 1.9, 1.1 })[i] * (1 + math.sin(t * 31 + i * 2) * 0.1)
				b.Width0, b.Width1 = w * 0.65, w * 1.15
			end
			if hit then
				nextCrown -= dt
				if nextCrown <= 0 then -- the splash crown bursting off the surface again and again
					nextCrown = if lod >= 1 then 0.16 else 0.32
					Water.crown(e, n, 3.5 + math.random(), el, { time = 0.35, tall = 1.2 })
				end
				nextRipple -= dt
				if nextRipple <= 0 and n.Y > 0.6 then -- foam rings spreading over the wet ground
					nextRipple = 0.22
					Water.foamRing(e, n, 1, 4.5, 0.5, el, 0.3)
				end
				nextOverlay -= dt
				local body = Targets.fromPart(hit.Instance)
				if body and body ~= char and nextOverlay <= 0 then -- re-flash while the jet stays on them
					nextOverlay = 0.4
					Water.overlay(body, el, 0.35)
				end
			end
			nextWet -= dt
			if nextWet <= 0 then -- the ground under the jet and round the splash gets soaked dark
				nextWet = 0.14
				local p = if hit and n.Y > 0.6 then e else s + d * (len * (0.3 + math.random() * 0.7))
				local g = Ground.find(p, Vector3.yAxis, 9)
				if g then
					Water.wetGround(g.position, g.normal, 3 + math.random() * 2.5, 2.5, el)
					if hit and n.Y > 0.6 then
						puddleAt = g.position
					end
				end
			end
		end,

		stop = function(s, e, n, fired)
			for _, em in ipairs(emitters) do
				em.Enabled = false
			end
			if fired then
				-- the jet breaks up: its water collapses and rains down along where it was, a last splash
				local holder = Common.anchor(tunnel.CFrame, 1.5)
				holder.Size = tunnel.Size
				local nDrops = budget:take("particles", 40)
				if nDrops > 0 then
					Common.burst(holder, nDrops, {
						Texture = Common.Tex.Square,
						Orientation = Enum.ParticleOrientation.VelocityParallel,
						Squash = Common.nseq({ { 0, 2.4 }, { 1, 1.6 } }),
						Color = Common.seq(c.foam, el.Secondary),
						LightEmission = 0.35,
						LightInfluence = 0.5,
						Size = Common.nseq({ { 0, 0.12 }, { 1, 0.06 } }),
						Speed = NumberRange.new(2, 8),
						Acceleration = Vector3.new(0, -70, 0),
						SpreadAngle = Vector2.new(180, 180),
						Lifetime = NumberRange.new(0.5, 0.9),
					})
				end
				local _, fa = Common.anchor(CFrame.lookAt(e, e + n), 1.5)
				Water.splash(fa, 1, el, {
					EmissionDirection = Enum.NormalId.Front,
					Size = NumberSequence.new(5),
				})
				if puddleAt then
					local g = Ground.find(puddleAt + Vector3.yAxis, Vector3.yAxis, 4)
					if g then
						Water.puddle(g.position, g.normal, 5, el, 3)
					end
				end
				Water.drops(s, 10, el, { SpreadAngle = Vector2.new(180, 180), Speed = NumberRange.new(2, 6) })
			end
			for _, b in ipairs(skins) do
				Common.tween(b, 0.15, { Width0 = 0, Width1 = 0 })
			end
			for _, r in ipairs(rope) do -- the rope thins out (look rule 3)
				local p = r.part
				local thin = if p:GetAttribute("Cyl") then Vector3.new(1, 0.1, 0.1) else Vector3.new(0.1, 1, 0.1)
				Common.tween(p, 0.15, { Transparency = 1, Size = p.Size * thin })
				Common.cleanup(p, 0.25)
			end
			for _, p in ipairs({ startPart, endPart, tunnel }) do
				Common.cleanup(p, 0.9)
			end
		end,
	})
end

return WaterJet
