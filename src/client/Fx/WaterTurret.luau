-- Water Turret look (Epic pilot, Element + Technique: Water + Turret = Bolt + Wall + Water; Source "Ground", pose
-- "WaterTurret"). "Small tower that shoots bolts at nearby players, in Water. Adds Soaked." Server: Forms/Turret
-- (the tower stands Distance studs ahead for Duration s, shooting a bolt from its eye at the nearest player every
-- Turret.Every s) with the Epic option Collapse: when its time is up the tower crashes down as a wave that knocks
-- back everyone round it. Effects: Knockback + Soaked.
--
-- Its own look (W-038), not Turret recoloured. The owner found the Arcane Turret's tower small: this one is a proper
-- water spire (Blender WaterSpire, about 7.5 studs: a fluted twisting column with a splash skirt at its foot,
-- ribbons of water spiralling up it and a crown of curling water horns round the eye), clear glassy water with a
-- deep-blue rim and white foam inside (Water.body's three layers, kept standing).
-- Charge (Charge.luau OWN -> WaterTurret.charge; pose: crouched, both palms pressed down toward the ground, then
--   swept up): water wells up out of the ground where the tower will stand: a wet patch spreading, a foam ring
--   closing in, bubbling splashes and drops leaping up, mist; a little water runs off the caster's palms.
-- Rise (SpellStep "up"): a geyser bursts out of the ground (GeyserColumn, splash crown, a white glint), the spire
--   surges up out of it in 0.25 s, spray thrown off; then it stands: slowly turning (the ribbons look like water
--   running up it), drips falling off the horns, a mist breathing at its foot, a puddle round it, a foam ring
--   pulsing out now and then, a ball of churning water (the eye) between the horns, its foam glow breathing toward
--   the deep blue.
-- Each shot (SpellStep "shots"): the eye squeezes and spits: a white glint, a ring of spray off the eye, drops;
--   the bolt is a glassy water drop (Droplet) with a white foam core and a pale trail shedding spray.
-- Hits (SpellStep "shotEnd"): a burst of water off the body (splash flipbook, drop meshes), the body flashes water
--   blue; on the ground a small splash crown and a wet sheen.
-- Collapse (SpellStep "down", the Epic part): the spire loses its shape and crashes down: the column sinks fast
--   into a heavy splash crown, a wave of water (SurfWave / foam ring) runs out to the collapse radius, spray and
--   drops everywhere, a puddle left soaking away; bodies the wave hit flash water blue.
-- (Soaked on a body is the shared status look, ElementFx.)

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)
local Water = require(script.Parent.Water)

local WaterTurret = {}

local towers: { [string]: any } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

-- the spot ahead of the caster where the tower will stand (same rule as server Forms/Turret, without walls)
local function spotAhead(char: Model, distance: number): (Vector3?, Vector3)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil, Vector3.yAxis
	end
	local fwd = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	fwd = if fwd.Magnitude > 1e-3 then fwd.Unit else Vector3.zAxis
	local g = Kit.findGround(root.Position + fwd * distance + Vector3.new(0, 3, 0), Vector3.yAxis, 12)
	if g then
		return g.position, g.normal
	end
	return root.Position + fwd * distance - Vector3.new(0, 3, 0), Vector3.yAxis
end

-- ===== charge: water welling up where the tower will stand =====

function WaterTurret.charge(data, windUp: number)
	local char: Model = data.caster
	local el, spell = Common.element(data.spell)
	local spot, n = spotAhead(char, spell.Distance)
	if not spot then
		return nil
	end
	local c = Water.colors(el)
	local budget = Kit.budget.new(spot, Kit.isMine(char, nil))
	local lod = budget.lod
	Water.sheen(spot, n, 3, windUp + 0.6, el)
	Water.foamRing(spot, n, 4.5, 1, windUp, el, 0.3)
	local holder, att = Common.anchor(Mesh.up(spot + n * 0.3, n), windUp + 2)
	holder.Size = Vector3.new(3, 0.2, 3)
	-- bubbling: small splashes and drops leaping up from the patch
	local bubbles = Common.emitter(att, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(c.foam, c.water),
		LightEmission = 0.3,
		Size = Common.nseq({ { 0, 0.25 }, { 1, 0.1 } }),
		Speed = NumberRange.new(5, 10),
		SpreadAngle = Vector2.new(25, 25),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -50, 0),
		Lifetime = NumberRange.new(0.3, 0.5),
		Rate = 0,
	})
	bubbles.Rate = 10 * lod
	local right = char:FindFirstChild("RightHand") :: BasePart?
	local light = Kit.floorLight(spot, el.Light, 9, 1.2, 0.4, { grow = windUp, budget = budget })
	Common.sound("CastCharge", spot)
	local done = false
	local nextPop = 0
	local glinted = false
	Kit.every(function(dt, t)
		if done or not char.Parent then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		bubbles.Rate = (6 + 30 * k) * lod
		nextPop -= dt
		if nextPop <= 0 then
			nextPop = 0.16 - 0.08 * k
			local off = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * (2.6 * (1 - 0.5 * k))
			Water.splash(spot + off + n * 0.4, 1, el, {
				Size = Common.nseq({ { 0, 0.8 + 1.2 * k }, { 1, 1.4 + 1.6 * k } }),
			}, budget)
			if right and lod >= 0.5 and math.random() < 0.4 then
				-- a little water runs off the caster's palm
				Water.dropMeshes(right.Position, 1, el, Vector3.new(0, -1, 0), 4, 0.12)
			end
		end
		if not glinted and k >= 0.8 then
			glinted = true
			Water.glint(spot + n * 0.8, el, 3, 2)
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			bubbles.Enabled = false
			Common.cleanup(holder, 0.8)
			if cancelled then
				Kit.popLight(light, true)
				Water.splash(spot + n * 0.4, 2, el, nil, budget)
				Common.sound("CastFizzle", spot)
			else
				Kit.popLight(light)
			end
		end,
		position = function(): Vector3
			return spot
		end,
	}
end

-- ===== the spire =====

-- three standing copies of the WaterSpire mesh: deep-blue glass rim, clear glass body, white foam core inside
local function spireLayers(el)
	local c = Water.colors(el)
	local rim = Mesh.clone("WaterSpire", {
		Material = Enum.Material.Glass,
		Color = c.deep,
		Transparency = 0.42,
		Reflectance = 0.25,
	})
	if not rim then
		return nil
	end
	local body = Mesh.clone("WaterSpire", {
		Material = Enum.Material.Glass,
		Color = c.water,
		Transparency = 0.2,
		Reflectance = 0.55,
	})
	local foam = Mesh.clone("WaterSpire", {
		Material = Enum.Material.Neon,
		Color = c.foam,
		Transparency = 0.62,
	})
	return { { part = rim, k = 1.04 }, { part = body, k = 1 }, { part = foam, k = 0.88 } }
end

function WaterTurret.up(data)
	local el, spell = Common.element(data.spell)
	local t = spell.Turret
	local basePos: Vector3 = data.base
	local normal: Vector3 = data.normal or Vector3.yAxis
	local facing: Vector3 = data.facing or Vector3.zAxis
	local duration: number = data.duration or spell.Duration
	local budget = Kit.budget.new(basePos, Kit.isMine(data.caster))
	local lod = budget.lod
	local c = Water.colors(el)
	local old = towers[key(data)]
	if old then
		old.remove(false)
	end
	-- the geyser bursting out of the ground
	Water.glint(basePos + normal * 1.5, el, 6, 2)
	if Mesh.has("GeyserColumn") then
		Water.body("GeyserColumn", {
			cf = Mesh.up(basePos + normal * 3, normal),
			scale = Vector3.new(0.9, 0.6, 0.9),
			grow = Vector3.new(1.4, 2.2, 1.4),
			time = 0.4,
			hold = 0.2,
			alpha = { 0, 1 },
		}, el)
	end
	Water.crown(basePos, normal, 6, el, { time = 0.55 })
	Water.splash(basePos + normal * 1.5, 3, el, {
		Size = Common.nseq({ { 0, 3 }, { 1, 5 } }),
	}, budget)
	Water.drops(basePos + normal * 2, 18, el, { Speed = NumberRange.new(14, 26) }, budget)
	Water.foamRing(basePos, normal, 1, 6, 0.45, el)
	Common.sound("SplashCast", basePos)
	Common.sound("WallUp", basePos)
	Common.shake(0.25, 0.2, basePos, 40)
	Water.puddle(basePos, normal, 6, el, duration + 1.5)

	local layers = spireLayers(el)
	local tpl = if layers then layers[1].part.Size else Vector3.new(3.45, 7.55, 3.46)
	local scale = (t.Height + 0.9) / tpl.Y -- the eye sits between the horns at Height
	local height = tpl.Y * scale
	local turn = CFrame.lookAt(Vector3.zero, Vector3.new(facing.X, 0, facing.Z).Unit)
	local fallback: BasePart? = nil
	if not layers then -- no kit: a plain glassy column
		fallback = Common.part({
			Size = Vector3.new(1.4, height, 1.4),
			Color = c.water,
			Material = Enum.Material.Glass,
			Transparency = 0.25,
		})
	end
	local eyeAt = basePos + normal * t.Height
	-- the eye: a ball of churning water (glass, foam core), small
	local eye = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 1.1,
		CFrame = CFrame.new(eyeAt),
		Color = c.water,
		Material = Enum.Material.Glass,
		Transparency = 0.25,
	})
	eye.Reflectance = 0.5
	local eyeCore = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.6,
		CFrame = CFrame.new(eyeAt),
		Color = c.foam,
		Transparency = 0.6,
		Parent = eye,
	})
	local eyeAtt = Instance.new("Attachment")
	eyeAtt.Parent = eye
	local drips = Common.emitter(eyeAtt, { -- drips falling off the crown
		Texture = Common.Tex.Specs,
		Color = Common.seq(c.foam, c.water),
		LightEmission = 0.3,
		Size = Common.nseq({ { 0, 0.18 }, { 1, 0.08 } }),
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(70, 70),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -45, 0),
		Lifetime = NumberRange.new(0.5, 0.8),
		Rate = 16 * lod,
	})
	local footHolder, footAtt = Common.anchor(Mesh.up(basePos + normal * 0.5, normal), duration + 3)
	local mist = if lod >= 0.5
		then Common.emitter(
			footAtt,
			Kit.flip("FrostMist", {
				Color = ColorSequence.new(c.mist),
				LightEmission = 0.1,
				LightInfluence = 0.8,
				Rate = 4,
				Speed = NumberRange.new(1, 2.5),
				SpreadAngle = Vector2.new(80, 10),
				EmissionDirection = Enum.NormalId.Top,
				Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.7 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.9, 1.3),
			})
		)
		else nil

	local tower = { eye = eye, eyeAt = eyeAt, gone = false, budget = budget, squeeze = 0, height = height }
	towers[key(data)] = tower
	local riseTime = 0.25
	local nextRing = 0.8
	Kit.every(function(dt, tt)
		if tower.gone then
			return false
		end
		local k = math.clamp(tt / riseTime, 0, 1)
		local e = 1 - (1 - k) ^ 3
		-- it surges up out of the ground, then turns slowly (the ribbons read as water running up it)
		local lift = -height * (1 - e)
		local spin = CFrame.Angles(0, tt * 0.6, 0)
		local cf = CFrame.new(basePos + normal * (height / 2 + lift)) * turn * spin
		local breathe = 0.5 + 0.5 * math.sin(tt * 2.2)
		if layers then
			for i, l in ipairs(layers) do
				l.part.Size = tpl * scale * l.k
				l.part.CFrame = cf
				if i == 3 then -- the foam glow breathes toward the deep blue, never stays bright
					l.part.Color = c.foam:Lerp(el.Dark, 0.25 + 0.4 * breathe)
					l.part.Transparency = 0.62 + 0.14 * breathe
				end
			end
		end
		if fallback then
			fallback.CFrame = cf
		end
		tower.squeeze = math.max(tower.squeeze - dt * 6, 0)
		local wob = 1 + math.sin(tt * 9) * 0.05 - 0.25 * tower.squeeze
		eye.CFrame = CFrame.new(eyeAt + normal * lift) * CFrame.Angles(tt * 2, tt * 3, 0)
		eye.Size = Vector3.one * 1.1 * wob
		eyeCore.CFrame = eye.CFrame
		eyeCore.Size = Vector3.one * 0.6 * wob
		eyeCore.Color = c.foam:Lerp(el.Dark, 0.2 + 0.35 * breathe)
		nextRing -= dt
		if nextRing <= 0 and k >= 1 then
			nextRing = 1.1
			Water.foamRing(basePos, normal, 1.5, 4, 0.7, el, 0.45)
		end
		if tt > duration + 1.5 then -- "down" never came: clean up anyway
			tower.remove(false)
			return false
		end
		return true
	end)

	function tower.remove(collapse: boolean, victims: { Instance }?)
		if tower.gone then
			return
		end
		tower.gone = true
		if towers[key(data)] == tower then
			towers[key(data)] = nil
		end
		drips.Enabled = false
		if mist then
			mist.Enabled = false
		end
		Common.cleanup(footHolder, 1.5)
		local parts: { BasePart } = {}
		if layers then
			for _, l in ipairs(layers) do
				table.insert(parts, l.part)
			end
		end
		if fallback then
			table.insert(parts, fallback)
		end
		if not collapse then
			for _, p in ipairs(parts) do
				Kit.fade(p, 0.3, { thin = "Y" })
			end
			Kit.fade(eye, 0.2)
			return
		end
		-- the collapse: the spire loses its shape and crashes straight down into its own splash
		local r = (spell.Collapse and spell.Collapse.Radius) or 9
		local fallTime = 0.22
		local startCfs = {}
		for i, p in ipairs(parts) do
			startCfs[i] = { cf = p.CFrame, size = p.Size }
		end
		eye.Transparency = 1
		eyeCore.Transparency = 1
		Common.cleanup(eye, 0.3)
		Water.glint(eyeAt, el, 4, 2)
		Kit.every(function(_dt, tt)
			local k = math.clamp(tt / fallTime, 0, 1)
			local e = k * k
			for i, p in ipairs(parts) do
				local s = startCfs[i]
				local sy = math.max(1 - e, 0.05)
				p.Size = Vector3.new(s.size.X * (1 + 0.6 * e), s.size.Y * sy, s.size.Z * (1 + 0.6 * e))
				p.CFrame = CFrame.new(basePos + normal * (s.size.Y * sy / 2)) * (s.cf - s.cf.Position)
				p.Transparency = math.min(1, p.Transparency + 0.03)
			end
			if k >= 1 then
				for _, p in ipairs(parts) do
					p:Destroy()
				end
				return false
			end
			return true
		end)
		task.delay(fallTime * 0.7, function()
			local b = Kit.budget.new(basePos, Kit.isMine(data.caster))
			Water.crown(basePos, normal, 9, el, { time = 0.6, tall = 1.3 })
			-- the wave running out to the collapse radius
			if Mesh.has("SurfWave") then
				for i = 0, 2 do
					local a = i / 3 * math.pi * 2
					local out = Vector3.new(math.cos(a), 0, math.sin(a))
					Water.body("SurfWave", {
						cf = CFrame.lookAt(basePos + normal * 0.6, basePos + normal * 0.6 + out),
						scale = Vector3.new(1.2, 0.8, 0.8),
						grow = Vector3.new(r * 0.4, 1, 1),
						vel = out * r * 1.6,
						time = 0.5,
						hold = 0.3,
						alpha = { 0, 1 },
					}, el)
				end
			end
			Water.foamRing(basePos, normal, 1.5, r, 0.45, el, 0.05)
			Water.foamRing(basePos, normal, 1, r * 0.7, 0.55, el, 0.3)
			Water.splash(basePos + normal * 1.2, 4, el, { Size = Common.nseq({ { 0, 3.5 }, { 1, 6 } }) }, b)
			Water.drops(basePos + normal * 2, 26, el, { Speed = NumberRange.new(16, 30) }, b)
			Water.dropMeshes(basePos + normal * 1.5, if b.lod >= 0.5 then 8 else 3, el, normal, 26)
			if b.lod >= 0.5 then
				Water.mist(basePos + normal, 4, el, nil, b)
			end
			Water.wetGround(basePos, normal, r * 1.8, 3, el)
			Water.puddle(basePos, normal, r * 1.2, el, 3)
			Common.shake(0.45, 0.3, basePos, 50)
			Common.sound("WallBreak", basePos)
			Common.sound("SlamImpact", basePos)
			if type(victims) == "table" then
				for _, v in ipairs(victims) do
					if typeof(v) == "Instance" and v:IsA("Model") then
						Water.overlay(v, el)
					end
				end
			end
		end)
	end
end

function WaterTurret.down(data)
	local tower = towers[key(data)]
	if tower then
		tower.remove(true, data.victims)
	end
end

-- ===== the shots: glassy water drops =====

local function makeShot(el)
	local c = Water.colors(el)
	return function(from: Vector3, dir: Vector3, _i: number, budget)
		local carrier =
			Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.lookAt(from, from + dir) })
		local drop = Mesh.clone("Droplet", {
			Material = Enum.Material.Glass,
			Color = c.water,
			Transparency = 0.15,
			Reflectance = 0.5,
		})
		local foam =
			Common.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.3, Color = c.foam, Parent = carrier })
		if drop then
			local tpl = drop.Size
			drop.Size = tpl * (1.1 / math.max(tpl.X, tpl.Y, tpl.Z)) * Vector3.new(1, 1.6, 1)
			drop.Parent = carrier
		else
			foam.Size = Vector3.one * 0.55
		end
		for _, spec in ipairs({
			{ 0.3, 0.1, Common.seq(c.foam, c.water), 0 },
			{ 0.9, 0.16, Common.seq(c.water, c.deep), 0.5 },
		}) do
			local a0 = Instance.new("Attachment")
			a0.Position = Vector3.new(0, spec[1] / 2, 0)
			a0.Parent = carrier
			local a1 = Instance.new("Attachment")
			a1.Position = Vector3.new(0, -spec[1] / 2, 0)
			a1.Parent = carrier
			local tr = Instance.new("Trail")
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.Lifetime = spec[2]
			tr.FaceCamera = true
			tr.LightEmission = 0.4
			tr.Color = spec[3]
			tr.Transparency = Common.nseq({ { 0, spec[4] }, { 1, 1 } })
			tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
			tr.Parent = carrier
		end
		local att = Instance.new("Attachment")
		att.Parent = carrier
		if budget.lod >= 0.5 then
			Common.emitter(att, { -- spray shed behind it
				Texture = Common.Tex.Specs,
				Color = Common.seq(c.foam, c.water),
				LightEmission = 0.3,
				Size = Common.nseq({ { 0, 0.14 }, { 1, 0.05 } }),
				Speed = NumberRange.new(0.5, 2),
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, -40, 0),
				Lifetime = NumberRange.new(0.25, 0.4),
				Rate = 30,
			})
		end
		local shot = {}
		function shot.place(_self, pos: Vector3, d: Vector3, _dt: number)
			local cf = CFrame.lookAt(pos, pos + d)
			carrier.CFrame = cf
			foam.CFrame = cf
			if drop then
				-- the Droplet points along its Y: turn it to point forward
				drop.CFrame = cf * CFrame.Angles(-math.pi / 2, 0, 0)
			end
		end
		function shot.stop(_self, point: Vector3, normal: Vector3, victim: Instance?, outcome: string?, b)
			for _, p in ipairs(carrier:GetDescendants()) do
				if p:IsA("BasePart") then
					p.Transparency = 1
				elseif p:IsA("ParticleEmitter") then
					p.Enabled = false
				end
			end
			carrier.CFrame = CFrame.new(point)
			Common.cleanup(carrier, 0.4)
			local n = if normal.Magnitude > 1e-3 then normal.Unit else Vector3.yAxis
			if outcome == "fizzle" then
				Water.drops(point, 4, el, nil, b or budget)
				return
			end
			Water.glint(point + n * 0.3, el, if victim then 2.6 else 1.8, 2)
			Water.splash(point + n * 0.4, if victim then 2 else 1, el, {
				Size = Common.nseq({ { 0, 1.4 }, { 1, 2.4 } }),
			}, b or budget)
			Water.dropMeshes(point, if (b or budget).lod >= 0.5 then 3 else 1, el, n, 12)
			if not victim and n.Y > 0.6 then
				Water.sheen(point, n, 2.2, 1.5, el)
			end
		end
		shot:place(from, dir, 0)
		return shot
	end
end

function WaterTurret.shots(data)
	local el, spell = Common.element(data.spell)
	local t = spell.Turret
	local tower = towers[key(data)]
	if tower and not tower.gone and data.list and data.list[1] then
		-- the eye squeezes and spits
		local s = data.list[1]
		tower.squeeze = 1
		Water.glint(s.from, el, 2.6, 2)
		Water.foamRing(s.from + s.dir * 0.5, s.dir, 0.3, 1.6, 0.14, el, 0.2)
		Water.drops(s.from, 6, el, { Speed = NumberRange.new(6, 12) }, tower.budget)
		Common.sound("BoltCast", s.from)
	end
	TechniqueFx.flyShots(data, { speed = t.Speed, range = t.Range + 6, radius = 0.4, make = makeShot(el) })
end

function WaterTurret.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, nil)
	if data.outcome == "hit" and typeof(data.victim) == "Instance" and data.victim:IsA("Model") then
		Water.overlay(data.victim, el)
	end
end

return WaterTurret
