-- Wind Wall look (Wind + Wall, Source "Ground"; Phase C rebuild to the reel look). A standing curtain of wind
-- that slides forward (W-039), blows back anyone who comes near (Repel) and crashes forward at the end (W-040).
-- No solid face at all: it reads through the air it moves.
--
-- In plain words, phase by phase:
--   charge   (Charge.start -> WindWall.charge, arms swept out) a thin pale line is drawn on the floor where the
--            wall will stand (the warning), air streaks rush in along it from both ends and dust trickles up.
--   rise     frame one, full height: a 2-frame star at the foot, a white line flashing along the base, dust
--            bursting up out of the ground along it; then the curtain: wind crescents rising up through it
--            and thinning out, tall curved sheets of air breathing in it (WindWisp stretched to the wall),
--            streaks racing up and gusting sideways, pale air boiling up, dust and grit whipped off
--            the floor (the dark neighbour), leaves lifted. It rears up like a wave as it rises (WallMove).
--   advance  a wave of dust driven ahead and the floor combed into pale streaks in front of it.
--   repel    anyone who comes close is slapped by a gust: storm-teal overlay, crescents wrapping round them.
--   crash    the curtain rears and falls forward: a star, a white ring and layered blades of air flung flat
--            along the ground, a burst of crescents, dust rolling out, leaves, combed streaks, a short floor light,
--            the bodies under it flashing storm teal.

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Modules.Targets)
local WallMove = require(script.Parent.WallMove)
local Wind = require(script.Parent.Wind)

local WindWall = {}

local WHITE = Color3.new(1, 1, 1)
local PLAIN = Enum.Material.SmoothPlastic

-- a thin flat line on the floor (the warning, and the white base flash)
local function floorLine(cf: CFrame, w: number, color: Color3, alpha: number, material: Enum.Material): BasePart
	return Common.part({
		Size = Vector3.new(w, 0.03, 0.12),
		CFrame = cf,
		Color = color,
		Material = material,
		Transparency = alpha,
	})
end

-- ===== charge: the line where the wall will stand =====

function WindWall.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local _el, spell = Common.element(data.spell)
	local look = Wind.flat(if data.aim then data.aim - root.Position else root.CFrame.LookVector)
	local center = root.Position + look * spell.Distance
	local g = Kit.findGround(center, Vector3.yAxis, 12)
	local floor = if g then g.position else center - Vector3.new(0, 3, 0)
	local base = CFrame.lookAt(floor + Vector3.new(0, 0.04, 0), floor + Vector3.new(0, 0.04, 0) + look)
	local w = spell.Width
	local line = floorLine(base, 0.5, Wind.AIR, 0.3, Enum.Material.Neon)
	local dc = Wind.dustColor(floor)
	local holder = Common.anchor(base * CFrame.new(0, 0.2, 0), windUp + 2)
	holder.Size = Vector3.new(w, 0.2, 0.5)
	local dust = Common.emitter(
		holder,
		Kit.flip("DustBurst", {
			Color = ColorSequence.new(dc),
			LightEmission = 0,
			LightInfluence = 0,
			Rate = 12,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(10, 10),
			Speed = NumberRange.new(2, 4),
			Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.6 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.7),
		})
	)
	-- air streaks rushing in along the line from both ends
	for _, side in ipairs({ -1, 1 }) do
		local from = (base * CFrame.new(side * (w / 2 + 3), 1, 0)).Position
		local _, a = Common.anchor(CFrame.lookAt(from, base.Position + Vector3.new(0, 1, 0)), windUp + 1)
		Common.emitter(a, {
			Texture = Common.Tex.Swoosh,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Rate = 22,
			Color = Common.seq(WHITE, Wind.AIR),
			LightEmission = 0.4,
			LightInfluence = 0.4,
			Size = Common.nseq({ { 0, 2 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
			Speed = NumberRange.new(28, 40),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(8, 20),
			Lifetime = NumberRange.new(0.16, 0.22),
		})
	end
	local t0 = os.clock()
	local done = false
	local conn = RunService.RenderStepped:Connect(function()
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		line.Size = Vector3.new(0.5 + (w - 0.5) * (1 - (1 - k) ^ 2), 0.03, 0.12)
	end)
	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		conn:Disconnect()
		dust.Enabled = false
		Common.tween(line, 0.15, { Transparency = 1 })
		Common.cleanup(line, 0.2)
		Common.cleanup(holder, 0.8)
		if cancelled then
			Common.sound("CastFizzle", floor)
		end
	end
	return handle
end

-- ===== rise =====

function WindWall.up(data)
	local el, spell = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local duration: number = data.duration
	local w, h, t = size.X, size.Y, size.Z
	local m = WallMove.new(data)
	local budget = Kit.budget.new(cf.Position, Kit.isMine(data.caster, nil))
	local lod = budget.lod
	local bottom = cf * CFrame.new(0, -h / 2, 0)
	local dc = Wind.dustColor(bottom.Position)

	-- frame 1: a star at the foot, a white line flashing along the base, dust bursting up along it
	Kit.starFlash(bottom.Position + Vector3.new(0, 1, 0), el.Primary, 6, 2)
	local flashLine = floorLine(bottom * CFrame.new(0, 0.05, 0), w, WHITE, 0, Enum.Material.Neon)
	Kit.afterFrames(3, function()
		Common.tween(flashLine, 0.2, { Transparency = 1, Size = Vector3.new(w, 0.03, 0.02) })
		Common.cleanup(flashLine, 0.25)
	end)
	Kit.floorLight(bottom.Position, el.Light, 12, 1.1, 0.35, { budget = budget })
	local _, burst = Common.anchor(bottom * CFrame.new(0, 0.3, 0) * CFrame.Angles(math.pi / 2, 0, 0), 2)
	local burstPart = burst.Parent :: BasePart
	burstPart.Size = Vector3.new(w, t, 0.2)
	Wind.dust(burstPart, 8, dc, {
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(15, 15),
		Speed = NumberRange.new(8, 14),
		Size = Common.nseq({ { 0, 2 }, { 1, 6 } }),
		Lifetime = NumberRange.new(0.8, 1.2),
	}, { budget = budget })
	Wind.leaves(bottom.Position + Vector3.new(0, 1, 0), Vector3.new(0, 14, 0), if lod >= 1 then 6 else 2, {
		spread = 0.6,
		scatter = w * 0.4,
		time = 1.2,
	})

	-- the curtain (its particles ride along with the wall)
	local body = m.add(Common.part({ Size = Vector3.new(w, h * 0.9, t), CFrame = cf, Transparency = 1 }))
	local foot = m.add(
		Common.part({
			Size = Vector3.new(w, 0.4, t + 1),
			CFrame = cf * CFrame.new(0, -h / 2 + 0.3, 0),
			Transparency = 1,
		}),
		true
	)
	Common.cleanup(body, duration + 6)
	Common.cleanup(foot, duration + 6)
	local list = {}
	table.insert(
		list,
		Common.emitter(body, { -- streaks racing up
			Texture = Common.Tex.Swoosh,
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 0.45,
			LightInfluence = 0.3,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Size = Common.nseq({ { 0, 2.5 }, { 1, 4.5 } }),
			Transparency = Common.nseq({ { 0, 0.3 }, { 0.6, 0.5 }, { 1, 1 } }),
			Speed = NumberRange.new(h * 1.6, h * 2.2),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(4, 4),
			Lifetime = NumberRange.new(0.18, 0.28),
			Rate = w * 3 * math.max(lod, 0.5),
		})
	)
	table.insert(
		list,
		Common.emitter(body, { -- and gusting sideways through it
			Texture = Common.Tex.Swoosh,
			Color = Common.seq(el.Secondary),
			LightEmission = 0.35,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Size = Common.nseq({ { 0, 2 }, { 1, 3.5 } }),
			Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
			Speed = NumberRange.new(25, 40),
			EmissionDirection = Enum.NormalId.Right,
			SpreadAngle = Vector2.new(10, 10),
			Lifetime = NumberRange.new(0.2, 0.3),
			Rate = w * 1,
		})
	)
	table.insert(
		list,
		Common.emitter(
			body,
			Kit.flip("SmokeRoll", { -- pale air boiling up
				Color = ColorSequence.new(Wind.AIR),
				LightEmission = 0.15,
				LightInfluence = 0.6,
				Size = Common.nseq({ { 0, 3 }, { 1, 6 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.55 }, { 1, 1 } }),
				Speed = NumberRange.new(h * 0.8, h * 1.2),
				EmissionDirection = Enum.NormalId.Top,
				Lifetime = NumberRange.new(0.6, 0.8),
				Rate = w * 0.9 * math.max(lod, 0.5),
			})
		)
	)
	table.insert(
		list,
		Common.emitter(
			foot,
			Kit.flip("DustBurst", { -- dust whipped off the ground (the dark neighbour)
				Color = ColorSequence.new(dc, dc:Lerp(el.Dark, 0.35)),
				LightEmission = 0,
				LightInfluence = 0,
				Size = Common.nseq({ { 0, 2.5 }, { 1, 6 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.35 }, { 1, 1 } }),
				Speed = NumberRange.new(8, 14),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(25, 25),
				Lifetime = NumberRange.new(0.6, 0.9),
				Rate = w * 1.3,
			})
		)
	)
	table.insert(
		list,
		Common.emitter(foot, { -- grit spun up
			Texture = Common.Tex.Specs,
			Color = ColorSequence.new(dc:Lerp(el.Dark, 0.5)),
			LightEmission = 0,
			LightInfluence = 0.6,
			Size = Common.nseq({ { 0, 0.2 }, { 1, 0.12 } }),
			Speed = NumberRange.new(10, 18),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(20, 20),
			Lifetime = NumberRange.new(0.4, 0.7),
			Rate = w * 1.5 * lod,
		})
	)
	Common.sound("GustCast", cf.Position)

	-- 3D: the curtain itself, tall curved sheets of air (WindWisp stretched to the wall's size), bulging and
	-- breathing: a grey dust skin, a pale sheet bulging forward and a fainter one bulging back
	local sheets = {}
	if Mesh.has("WindWisp") then
		for i, spec in ipairs({
			{ el.Dark:Lerp(Wind.DUST, 0.45), 0.6, 0, 1.08 },
			{ Wind.AIR, 0.35, 0, 1 },
			{ Wind.AIR, 0.55, math.pi, 0.94 },
		}) do
			local p = Mesh.clone("WindWisp", { Material = PLAIN, Color = spec[1], Transparency = spec[2] })
			if p then
				sheets[i] = { part = p, a0 = spec[2], turn = spec[3], scale = spec[4], phase = i * 1.7 }
			end
		end
	end

	local state = { mover = m }
	local t0 = os.clock()
	local nextRise, nextMark, nextRepel = 0, 0, 0
	local lastRepel: { [Model]: number } = {}
	local every = spell.EffectEvery or 0.4
	local reach = size + Vector3.new((spell.TouchRange or 1.5) * 2, 2, (spell.TouchRange or 1.5) * 2)
	Wind.animate(function(now: number, dt: number)
		local age = now - t0
		if state.crashed or age > duration + 3 then
			for _, c in pairs(sheets) do
				Common.tween(c.part, 0.2, { Transparency = 1 })
				Common.cleanup(c.part, 0.25)
			end
			return false
		end
		local vis = m.vis()
		-- the sheets breathe and sway (fading in over the first frames, out at the end)
		local life = math.clamp(math.min(age / 0.1, (duration - age) / 0.3), 0, 1)
		for _, c in pairs(sheets) do
			local depth = math.max(t, 1.2) * (1.6 + 0.5 * math.sin(age * 5 + c.phase)) * c.scale
			c.part.Size = Vector3.new(w * c.scale, h * (0.95 + 0.05 * math.sin(age * 3 + c.phase)), depth)
			c.part.CFrame = vis
				* CFrame.Angles(0, c.turn, 0)
				* CFrame.new(0, 0, -depth * 0.1)
				* CFrame.Angles(0.04 * math.sin(age * 4 + c.phase), 0, 0)
			c.part.Transparency = c.a0 + (1 - c.a0) * (1 - life)
		end
		-- grey crescents of air curling up through the curtain (lying across it, so they read as gusts, not loops)
		nextRise -= dt
		if nextRise <= 0 and age < duration then
			nextRise = if lod >= 1 then 0.12 else 0.25
			local x = (math.random() - 0.5) * w * 0.85
			local y = -h / 2 + math.random() * h * 0.6
			local side = if math.random() < 0.5 then 1 else -1
			local at = vis * CFrame.new(x, y, -side * t * 0.4)
			local cfc = CFrame.lookAt(at.Position, at.Position - vis.LookVector * side, vis.UpVector)
			Wind.crescent(cfc, {
				size = 4 + math.random() * 3,
				time = 0.4,
				hold = 0.2,
				sweep = (math.random() - 0.5) * 2,
				drift = vis.UpVector * h * 1.4,
				drag = 1.5,
				alpha = 0.45,
				dark = true,
			})
		end
		-- while it advances: a wave of dust driven ahead, the floor combed in front
		nextMark -= dt
		if m.moving() and nextMark <= 0 then
			nextMark = 0.12
			local front = m.cf() * CFrame.new(0, -h / 2 + 0.6, -t / 2 - 0.5)
			local _, a = Common.anchor(front, 1.2)
			local hd = a.Parent :: BasePart
			hd.Size = Vector3.new(w, 0.6, 0.4)
			Wind.dust(hd, 4, dc, {
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(25, 10),
				Speed = NumberRange.new(14, 22),
				Size = Common.nseq({ { 0, 1.5 }, { 1, 4.5 } }),
				Lifetime = NumberRange.new(0.6, 0.9),
			})
			Wind.streaks(front.Position, m.cf().LookVector, 3, 3, { spread = w * 0.45, life = 1 })
		end
		-- the repel: a gust slaps anyone close (the server pushes them; this draws it)
		nextRepel -= dt
		if nextRepel <= 0 and age < duration then
			nextRepel = 0.1
			local c = m.cf()
			for _, v in ipairs(Targets.all()) do
				local vr = v ~= data.caster and Targets.root(v)
				if vr and now - (lastRepel[v] or -99) >= every then
					local p = c:PointToObjectSpace(vr.Position)
					if
						math.abs(p.X) <= reach.X / 2
						and math.abs(p.Y) <= reach.Y / 2
						and math.abs(p.Z) <= reach.Z / 2
					then
						lastRepel[v] = now
						local away = c.LookVector * (if p.Z >= 0 then -1 else 1)
						Wind.hitBody(v, away, nil)
					end
				end
			end
		end
		return true
	end)

	-- the crash: the curtain rears and falls forward, a downburst slamming flat onto the ground in front
	function state.crash(d)
		if state.crashed then
			return
		end
		state.crashed = true
		Common.sound("GustCast", m.cf().Position)
		m.crash(d, function()
			for _, e in ipairs(list) do
				e.Enabled = false
			end
			local zone, zw, zl = WallMove.zone(d)
			local g = Kit.findGround(zone.Position + Vector3.new(0, 2, 0), Vector3.yAxis, 6)
			local up = if g then g.normal else Vector3.yAxis
			local at = if g then g.position + up * 0.15 else zone.Position
			local fwd = zone.LookVector
			local b2 = Kit.budget.new(at, Kit.isMine(data.caster, nil))
			-- frame 1: star, white ring flat on the ground, floor light
			Kit.starFlash(at + up * 1.2, el.Primary, 9, 3)
			Wind.ring(Mesh.up(at, up, 0), 1.5, zw * 0.6, 0.28, WHITE, 0.05, Enum.Material.Neon, 1.4)
			Kit.floorLight(at, el.Light, 14, 1.3, 0.45, { budget = b2 })
			-- +35 ms: layered blades of air flung flat along the ground, forward and out to the sides
			task.delay(0.035, function()
				local base = CFrame.lookAt(at + up * 0.8, at + up * 0.8 + fwd)
				for i = -2, 2 do
					Wind.blades(base * CFrame.Angles(0, i * 0.45, 0) * CFrame.new(i * zw * 0.12, 0, 0), {
						size = 7,
						time = 0.32,
						speed = 50,
						drag = 3,
						alpha = 0.15 + math.abs(i) * 0.08,
					})
				end
				Kit.sparks(at + up, 30, {
					color = Wind.AIR,
					dir = fwd + up * 0.4,
					spread = 70,
					speed = { 40, 75 },
					life = { 0.12, 0.28 },
					size = 0.16,
					budget = b2,
				})
			end)
			-- +70 ms: a burst of crescents, dust rolling out flat, leaves, the floor combed forward
			task.delay(0.07, function()
				Wind.crescentRing(at + up * 1.5, up, if b2.lod >= 1 then 6 else 3, zw * 0.3, {
					size = 6,
					time = 0.45,
					sweep = 1.2,
					alternate = true,
					alpha = 0.35,
					drift = up * 5,
					budget = b2,
				})
			end)
			local _, a = Common.anchor(zone * CFrame.new(0, 0.5, 0), 2)
			local hd = a.Parent :: BasePart
			hd.Size = Vector3.new(zw, 0.5, zl)
			Wind.dust(hd, math.floor(zw * 1.2), dc, {
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(180, 10),
				Speed = NumberRange.new(18, 30),
				Drag = 4,
				Size = Common.nseq({ { 0, 2 }, { 1, 7 } }),
				Lifetime = NumberRange.new(1, 1.4),
			}, { budget = b2 })
			if b2:take("emitters", 1) > 0 then
				Wind.grit(
					hd,
					math.floor(zw * 2),
					dc,
					{ EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(75, 75) }
				)
			end
			Wind.leaves(
				at + up,
				fwd * 16,
				if b2.lod >= 1 then 6 else 2,
				{ spread = 0.9, up = 6, time = 1.2, scatter = zw * 0.3 }
			)
			Wind.streaks(
				at - fwd * zl * 0.3,
				fwd,
				if b2.lod >= 1 then 8 else 4,
				zl * 0.8,
				{ spread = zw * 0.45, life = 1.4 }
			)
			-- the bodies under it flash storm teal
			for _, v in ipairs(Targets.all()) do
				local vr = v ~= data.caster and Targets.root(v)
				if vr then
					local p = zone:PointToObjectSpace(vr.Position)
					if math.abs(p.X) <= zw / 2 + 1 and math.abs(p.Z) <= zl / 2 + 1 and p.Y < 8 then
						Wind.hitBody(v, fwd, b2)
					end
				end
			end
			Common.shake(0.35, 0.3, at, 40)
			Common.sound("GustCast", at)
		end)
	end
	return state
end

function WindWall.crash(data, state)
	if state and state.crash then
		state.crash(data)
	end
end

return WindWall
