-- Electric Fence look (Lightning + Wall, Source "Ground", pose "ElectricFence": hunched low with both palms spread
-- over the ground, then both arms wrenched up as if hauling the posts out). Phase C pass (2026-12-10).
--
--   charge   both palms crackle and current pours down from them into the floor; on the ground where the fence
--            will stand, a line of flat forks races to and fro (the telegraph, look rule 10), sparks spit up out of
--            it and a gold glint flashes in the middle just before it bursts. Small lights only.
--   up       frame one: a row of gold stars and 3D starbursts along the line, the electric splash, gold streak
--            sparks; dark iron posts with insulator bells burst up out of a glowing crack, live wires between them,
--            and between every pair a sheet of lightning that never holds still (arc webs swapped every few
--            frames, loose arcs post to post and down to the ground). Sparks drip off it, a dark ozone haze rises,
--            one small flickering light. It rears up and slides forward like every wall (WallMove), leaving
--            Lichtenberg burns behind it.
--   crash    it rears and falls forward and the whole charge discharges into the ground in front: a gold star, a
--            big starburst, a jagged ring, a carpet of arcs re-striking, the splash and sparks, bodies on the strip
--            flash storm-yellow, fulgurite trees burnt into the ground cool to dark glass, dark smoke rolls.
-- Meshes: FencePost, ArcWebA/B, FulguriteCrack (vfxkit_lightning2.py), ArcBurst, JaggedRing (vfxkit_c_lightning.py).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local ElementFx = require(script.Parent.ElementFx)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)
local WallMove = require(script.Parent.WallMove)

local ElectricFence = {}

local flip = ElementFx.flip

local IRON = Color3.fromRGB(46, 46, 52)
local POSTS = 5
local POST_TPL = Vector3.new(0.6, 4.2, 0.57) -- FencePost's kit size
local WEB_TPL = { ArcWebA = Vector3.new(2.04, 1.78, 0.15), ArcWebB = Vector3.new(2.02, 1.97, 0.14) }

local WHITE = Color3.new(1, 1, 1)
local ARC = Shock.ARC
local randomUnit = Shock.randomUnit

-- ===== charge: the palms pour current into the floor, a line crackles where the fence will stand =====

function ElectricFence.charge(data, windUp: number)
	local char: Model = data.caster
	local el, spell = Common.element(data.spell)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local t0 = os.clock()
	local done = false
	-- the line on the ground: where the server will stand the fence (Forms/Wall: Distance ahead, Width across)
	local function line(): (Vector3, Vector3, Vector3)
		local lv = root.CFrame.LookVector
		local look = Vector3.new(lv.X, 0, lv.Z)
		look = if look.Magnitude > 1e-3 then look.Unit else Vector3.zAxis
		local c = root.Position + look * spell.Distance
		local g = Ground.find(c + Vector3.yAxis * 2, Vector3.yAxis, 8)
		local p = if g then g.position else c - Vector3.new(0, 3, 0)
		return p, look:Cross(Vector3.yAxis), if g then g.normal else Vector3.yAxis
	end
	local holder, att = Common.anchor(CFrame.new(root.Position), windUp + 2)
	holder.Size = Vector3.new(spell.Width, 0.2, 0.6)
	local spit = Common.emitter(holder, { -- sparks spitting up out of the line
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.8 }, { 1, 1.6 } }),
		Color = Common.seq(WHITE, el.Primary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.14 }, { 1, 0 } }),
		Speed = NumberRange.new(6, 16),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(25, 25),
		Acceleration = Vector3.new(0, -40, 0),
		Lifetime = NumberRange.new(0.2, 0.4),
		Rate = 0,
	})
	local light = if lod > 0.3 then Common.light(holder, el.Light, 8, 0.2) else nil
	Common.sound("ZapCharge", root)
	local nextHand, nextLine, glinted = 0, 0.04, false
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		if not root.Parent then
			return
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local p, across, n = line()
		holder.CFrame = CFrame.fromMatrix(p + n * 0.15, across, n)
		spit.Rate = (20 + 60 * k) * lod
		if light then
			light.Brightness = 0.2 + 0.8 * k * (0.8 + math.random() * 0.4)
		end
		-- current pouring down out of both palms into the floor
		nextHand -= dt
		if nextHand <= 0 then
			nextHand = 0.05
			for _, side in ipairs({ "Right", "Left" }) do
				local hand = char:FindFirstChild(side .. "Hand") or char:FindFirstChild(side .. " Arm")
				if hand and hand:IsA("BasePart") then
					local g = Ground.find(hand.Position, Vector3.yAxis, 6)
					if g then
						local q = g.position + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 2
						Shock.fork(hand.Position, q, 0.14, WHITE, 0, 0.06)
						Shock.fork(hand.Position, q, 0.3, ARC, 0.55, 0.05)
					end
				end
			end
		end
		-- the telegraph: flat forks racing along the line, more of it alive as the charge fills
		nextLine -= dt
		if nextLine <= 0 then
			nextLine = 0.06 - 0.03 * k
			local half = spell.Width / 2 * (0.35 + 0.65 * k)
			local x0 = (math.random() * 2 - 1) * half
			local x1 = math.clamp(x0 + (math.random() - 0.5) * 6, -half, half)
			Shock.bolt(p + across * x0 + n * 0.2, p + across * x1 + n * 0.2, 0.25 + 0.15 * k, 0.08, true)
		end
		if not glinted and k >= 0.75 then
			glinted = true
			Kit.starFlash(p + n * 1.2, el.Primary, 3, 3, { pop = false })
		end
	end)
	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		conn:Disconnect()
		spit.Enabled = false
		if light then
			light.Enabled = false
		end
		Common.cleanup(holder, 0.6)
		if cancelled then
			Kit.flipBurst(att, "SmokeRoll", 3, {
				Color = ColorSequence.new(el.Dark),
				LightEmission = 0,
				LightInfluence = 0.5,
				Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
				Speed = NumberRange.new(1, 3),
				Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.5, 0.8),
			}, { lod = lod })
			Common.sound("CastFizzle", holder.Position)
		end
	end
	return handle
end

function ElectricFence.up(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local duration: number = data.duration
	local w, h, t = size.X, size.Y, size.Z
	local m = WallMove.new(data)
	local life = duration + 6
	local parts: { BasePart } = {}
	local function keep(p: BasePart?, onGround: boolean?): BasePart?
		if p then
			m.add(p, onGround)
			table.insert(parts, p)
			Common.cleanup(p, life)
		end
		return p
	end

	-- the glowing crack it bursts out of
	local bottom = cf * CFrame.new(0, -h / 2, 0)
	local line = keep(
		Common.part({
			Size = Vector3.new(0.3, 0.12, 0.35),
			CFrame = bottom * CFrame.new(0, 0.06, 0),
			Color = el.Core,
			Material = Enum.Material.Neon,
		}),
		true
	) :: BasePart
	Common.tween(line, 0.18, { Size = Vector3.new(w + 1, 0.12, 0.35) }, Enum.EasingStyle.Quad)
	task.delay(0.5, function()
		Common.tween(line, 0.8, { Color = el.Primary, Transparency = 0.5 })
	end)
	for _, x in ipairs({ -w * 0.3, 0, w * 0.3 }) do
		local look = Ground.find((bottom * CFrame.new(x, 0, 0)).Position + Vector3.yAxis, Vector3.yAxis, 4)
		if look then
			Ground.crack(look.position, look.normal, w * 0.4, {
				glow = el.Primary,
				glowCore = el.Core,
				glowTime = 1,
				life = duration,
			})
		end
	end

	-- the posts, and the points between them where the lightning runs
	local postScale = h / POST_TPL.Y
	local posts = {}
	for i = 0, POSTS - 1 do
		local x = -w / 2 + 0.35 + i * (w - 0.7) / (POSTS - 1)
		local p = keep(Mesh.clone("FencePost", {
			Size = Vector3.new(POST_TPL.X * postScale * 0.75, h, POST_TPL.Z * postScale * 0.75),
			CFrame = cf * CFrame.new(x, 0, 0) * CFrame.Angles(0, math.random() * math.pi * 2, 0),
			Color = IRON,
			Material = Enum.Material.Metal,
			Reflectance = 0.05,
		}))
		table.insert(posts, { x = x, part = p })
	end
	-- live glow on every post (playtest: dark iron posts vanished against a dark background once it stood):
	-- a white-hot core rod up the post inside a soft blue-white rod, and a white glowing insulator cap
	local glows: { { part: BasePart, a0: number } } = {}
	local function glowPart(props, a0: number)
		props.Transparency = a0
		local gp = keep(Common.part(props))
		if gp then
			table.insert(glows, { part = gp, a0 = a0 })
		end
	end
	for _, post in ipairs(posts) do
		local vertical = cf * CFrame.new(post.x, 0, 0) * CFrame.Angles(0, 0, math.pi / 2)
		glowPart({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(h * 0.92, 0.12, 0.12),
			CFrame = vertical,
			Color = WHITE,
		}, 0.45)
		glowPart(
			{ Shape = Enum.PartType.Cylinder, Size = Vector3.new(h * 0.95, 0.7, 0.7), CFrame = vertical, Color = ARC },
			0.88
		)
		glowPart({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 0.75,
			CFrame = cf * CFrame.new(post.x, h * 0.45, 0),
			Color = WHITE,
		}, 0.05)
	end
	-- a faint blue-white curtain over the whole face, flickering, so the fence reads as one live thing
	local curtain = keep(Common.part({
		Size = Vector3.new(w - 0.7, h * 0.8, 0.05),
		CFrame = cf * CFrame.new(0, h * 0.05, 0),
		Color = ARC,
		Transparency = 0.9,
	})) :: BasePart
	-- live wires strung post to post (two runs, sagging a little)
	for _, y in ipairs({ h * 0.38, -h * 0.05 }) do
		for i = 1, POSTS - 1 do
			local x0, x1 = posts[i].x, posts[i + 1].x
			keep(Common.part({
				Size = Vector3.new(x1 - x0, 0.14, 0.14),
				CFrame = cf * CFrame.new((x0 + x1) / 2, y - 0.08, 0),
				Color = ARC, -- live wires glow (they were dark metal and could not be seen)
				Material = Enum.Material.Neon,
			}))
		end
	end

	-- the sheets of lightning: per gap, four variants (two webs, each also turned over), core + glow
	local gaps = {}
	for i = 1, POSTS - 1 do
		local x0, x1 = posts[i].x, posts[i + 1].x
		local gw = x1 - x0 - 0.2
		local variants = {}
		for _, name in ipairs({ "ArcWebA", "ArcWebB" }) do
			local tpl = WEB_TPL[name]
			for _, turn in ipairs({ CFrame.identity, CFrame.Angles(0, 0, math.pi) }) do
				local frame = cf * CFrame.new((x0 + x1) / 2, h * 0.1, 0) * turn
				local sz = Vector3.new(gw, h * 0.72 * (tpl.Y / 1.9), tpl.Z * 1.3)
				local core = keep(Mesh.clone(name, {
					Size = sz,
					CFrame = frame,
					Color = el.Core,
					Material = Enum.Material.Neon,
					Transparency = 1,
				}))
				local glow = keep(Mesh.clone(name, {
					Size = sz * Vector3.new(1.01, 1.03, 5),
					CFrame = frame,
					Color = el.Primary,
					Material = Enum.Material.Neon,
					Transparency = 1,
				}))
				if core and glow then
					table.insert(variants, { core = core, glow = glow })
				end
			end
		end
		table.insert(gaps, { x0 = x0, x1 = x1, variants = variants, shown = 0 })
	end

	-- an invisible body for the sparks, haze and light
	local body = keep(Common.part({
		Size = Vector3.new(w, h * 0.8, t),
		CFrame = cf * CFrame.new(0, h * 0.05, 0),
		Transparency = 1,
	})) :: BasePart
	local list = {}
	table.insert(
		list,
		Common.emitter(body, { -- sparks dripping off the wires
			Texture = Common.Tex.Square,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Squash = Common.nseq({ { 0, 2.4 }, { 1, 2 } }),
			Color = Common.seq(el.Core, el.Primary),
			Size = Common.nseq({ { 0, 0.16 }, { 1, 0 } }),
			Speed = NumberRange.new(2, 7),
			SpreadAngle = Vector2.new(60, 60),
			EmissionDirection = Enum.NormalId.Bottom,
			Acceleration = Vector3.new(0, -55, 0),
			Lifetime = NumberRange.new(0.3, 0.6),
			Rate = w * 2.5,
		})
	)
	table.insert(
		list,
		Common.emitter(body, { -- glitter of tiny discharges over the face
			Texture = Common.Tex.Spark4,
			Color = Common.seq(el.Core),
			Size = Common.nseq({ { 0, 0.5 }, { 1, 0 } }),
			Rotation = NumberRange.new(0, 360),
			Lifetime = NumberRange.new(0.05, 0.1),
			Rate = w * 4,
		})
	)
	table.insert(
		list,
		Common.emitter(
			body,
			flip(Common.Tex.SmokeSim, { -- a faint ozone haze rising off it
				Color = Common.seq(el.Secondary, el.Dark),
				LightEmission = 0.2,
				LightInfluence = 0.4,
				Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.82 }, { 1, 1 } }),
				Speed = NumberRange.new(1, 3),
				EmissionDirection = Enum.NormalId.Top,
				Lifetime = NumberRange.new(1.2, 1.6),
				Rate = w * 0.35,
			})
		)
	)
	-- one small flickering light (a wide strong one washed bodies out)
	local light = Common.light(body, el.Light, 10, 0.8)

	-- frame one: a row of gold stars and starbursts along the line, then the splash and gold sparks
	local budget = Kit.budget.new(cf.Position, Kit.isMine(data.caster))
	for _, x in ipairs({ -w * 0.35, 0, w * 0.35 }) do
		local p = (bottom * CFrame.new(x, 0.8, 0)).Position
		Kit.starFlash(p, el.Primary, if x == 0 then 7 else 4.5, 3, { pop = x == 0 })
		Shock.spark(p, 2.4, 2)
	end
	Kit.floorLight(bottom.Position, el.Light, 12, 1.6, 0.35, { budget = budget })
	task.delay(0.035, function()
		Shock.splash(bottom.Position + Vector3.new(0, 1.5, 0), w * 0.45, budget, 3)
	end)
	task.delay(0.06, function()
		Kit.sparks(bottom.Position + Vector3.new(0, 0.5, 0), 36, {
			el = el,
			dir = Vector3.yAxis,
			spread = 60,
			speed = { 30, 60 },
			life = { 0.2, 0.5 },
			gravity = 60,
			budget = budget,
		})
	end)
	Common.sound("WallUp", cf.Position)
	Common.sound("ZapStrike", cf.Position)

	local state = { mover = m }
	local t0 = os.clock()
	local nextSwap, nextArc, nextMark, nextCrackle = 0, 0, 0, 0.3
	local live = true
	local RISE = 0.22
	m.sink = h
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local age = os.clock() - t0
		if not state.crashed then -- bursting up out of the ground
			local k = math.clamp(age / RISE, 0, 1)
			m.sink = h * (1 - k) ^ 2
		end
		-- the lightning sheets: a different web (or none) every few frames
		nextSwap -= dt
		if nextSwap <= 0 then
			nextSwap = 0.04 + math.random() * 0.03
			for _, g in ipairs(gaps) do
				local old = g.variants[g.shown]
				if old then
					old.core.Transparency = 1
					old.glow.Transparency = 1
				end
				g.shown = if live then math.random(1, #g.variants) else 0
				local v = g.variants[g.shown]
				if v then
					v.core.Transparency = 0
					v.glow.Transparency = 0.55
				end
			end
			curtain.Transparency = if live then 0.86 + math.random() * 0.08 else 1
			for _, gl in ipairs(glows) do
				gl.part.Transparency = if live then math.min(1, gl.a0 + math.random() * 0.15) else 1
			end
			light.Brightness = if live then 0.5 + math.random() * 0.7 else light.Brightness
		end
		-- loose arcs jumping post to post, and down to the ground
		nextArc -= dt
		if live and nextArc <= 0 then
			nextArc = 0.05
			local vis = m.vis()
			for _ = 1, 2 do
				local i = math.random(1, POSTS - 1)
				local y0 = (math.random() - 0.4) * h * 0.8
				local y1 = y0 + (math.random() - 0.5) * h * 0.4
				local a = (vis * CFrame.new(posts[i].x, y0, 0)).Position
				local b = (vis * CFrame.new(posts[i + 1].x, y1, 0)).Position
				Shock.bolt(a, b, 0.45, 0.12)
			end
			if math.random() < 0.35 then
				local i = math.random(1, POSTS)
				local a = (vis * CFrame.new(posts[i].x, -h * 0.35, 0)).Position
				local b = (m.cf() * CFrame.new(
					posts[i].x + (math.random() - 0.5) * 3,
					-h / 2,
					(math.random() - 0.5) * 3
				)).Position
				Shock.fork(a, b, 0.3, ARC, 0.2, 0.1)
			end
			if math.random() < 0.3 then -- a spark jumping off an insulator cap
				local i = math.random(1, POSTS)
				local a = (vis * CFrame.new(posts[i].x, h * 0.45, 0)).Position
				Common.arc(a, a + randomUnit() * (1 + math.random() * 1.5), el.Secondary, 0.06, 0.06, nil, 3)
			end
		end
		nextCrackle -= dt
		if live and nextCrackle <= 0 then
			nextCrackle = 0.35 + math.random() * 0.5
			Common.sound("ZapCharge", body)
		end
		-- scorch marks left behind while it moves forward
		nextMark -= dt
		if m.moving() and nextMark <= 0 then
			nextMark = 0.14
			local at = m.cf() * CFrame.new(0, -h / 2, t / 2 + 0.5)
			for _, x in ipairs({ -w * 0.3, w * 0.3 }) do
				local p = (at * CFrame.new(x + (math.random() - 0.5) * 2, 0, 0)).Position
				Shock.burn(p + Vector3.yAxis, Vector3.yAxis, 1.8 + math.random(), el, { cool = 0.5, life = 3 })
			end
		end
		if age > life then
			conn:Disconnect()
		end
	end)

	-- the crash: it rears and falls forward, and discharges everything into the ground it lands on
	function state.crash(d)
		if state.crashed then
			return
		end
		state.crashed = true
		Common.tween(light, 0.2, { Brightness = 1.4 })
		m.crash(d, function()
			live = false
			for _, e in ipairs(list) do
				e.Enabled = false
			end
			local zone, zw, zl = WallMove.zone(d)
			local mid = zone.Position
			local up = zone.UpVector
			local _, att = Common.anchor(CFrame.lookAt(mid + up * 0.3, mid + up * 2), 4)
			local holder = att.Parent :: BasePart
			holder.Size = Vector3.new(zw, 0.4, zl)

			-- frame one: a gold star, a big starburst, a jagged ring, a short floor light
			local crashBudget = Kit.budget.new(mid, Kit.isMine(data.caster))
			Kit.starFlash(mid + up * 1.5, el.Primary, zw * 0.8, 3)
			Shock.spark(mid + up, zw * 0.35, 3)
			Shock.ring(mid + up * 0.1, up, 1, zw * 0.6, 0.3, { dark = el.Dark })
			Kit.floorLight(mid, el.Light, 16, 2.4, 0.6, { budget = crashBudget })
			task.delay(0.035, function()
				Shock.splash(att, zw * 0.5, crashBudget, 3)
			end)
			-- bodies on the strip flash storm-yellow
			for _, v in ipairs(Shock.near(mid, math.max(zw, zl) * 0.6, data.caster)) do
				Shock.hit(v.model, el, { time = 0.45, star = false })
			end

			-- a carpet of arcs over the whole strip, re-striking for a moment
			task.spawn(function()
				for _ = 1, 6 do
					for _ = 1, 5 do
						local a = (zone * CFrame.new((math.random() - 0.5) * zw, 0.2, (math.random() - 0.5) * zl)).Position
						local b = a
							+ (zone.RightVector * (math.random() - 0.5) + zone.LookVector * (math.random() - 0.5)).Unit
								* (3 + math.random() * 5)
						Shock.bolt(a, b, 0.4, 0.1, true)
					end
					task.wait(0.05)
				end
			end)

			-- lightning burnt into the ground: two fulgurite trees, glowing then cooling to dark glass
			for _, x in ipairs({ -zw * 0.25, zw * 0.25 }) do
				local p = (zone * CFrame.new(x, 0, 0)).Position
				local g = Ground.find(p + up, up, 4)
				if g then
					local s = math.min(zw * 0.5, zl) / 3.6
					Mesh.play("FulguriteCrack", {
						cf = Mesh.up(g.position + g.normal * 0.05, g.normal),
						scale = Vector3.new(s * 0.8, 0.2, s * 0.8), -- small, flat, quick (see ThunderSlam)
						time = 1.2,
						hold = 0.12,
						color = el.Primary,
						colorTo = el.Dark,
						alpha = { 0.15, 1 },
					})
					Mesh.play("FulguriteCrack", {
						cf = Mesh.up(g.position + g.normal * 0.03, g.normal),
						scale = Vector3.new(s * 0.8, 0.2, s * 0.8),
						time = 4,
						hold = 0.7,
						material = Enum.Material.Glass,
						color = Color3.fromRGB(45, 42, 50),
						alpha = { 0.1, 1 },
					})
					Ground.crack(
						g.position,
						g.normal,
						zw * 0.35,
						{ glow = el.Primary, glowCore = el.Core, glowTime = 1 }
					)
					Ground.scorch(g.position, g.normal, zw * 0.3, 4)
				end
			end

			-- sparks thrown up off the whole strip, smoke rolling
			Common.burst(holder, math.floor(zw * 4 * crashBudget.lod) + 1, {
				Texture = Common.Tex.Square,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Squash = Common.nseq({ { 0, 2.6 }, { 1, 2 } }),
				Color = Common.seq(el.Core, el.Primary),
				Size = Common.nseq({ { 0, 0.35 }, { 1, 0 } }),
				Speed = NumberRange.new(18, 45),
				SpreadAngle = Vector2.new(60, 60),
				EmissionDirection = Enum.NormalId.Top,
				Acceleration = Vector3.new(0, -50, 0),
				Drag = 3,
				Lifetime = NumberRange.new(0.4, 0.8),
			})
			Common.burst(
				holder,
				math.floor(zw * 1.2),
				flip(Common.Tex.SmokeSim, {
					Color = Common.seq(el.Dark),
					LightEmission = 0,
					LightInfluence = 0.5,
					Size = Common.nseq({ { 0, 3 }, { 1, 7 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.45 }, { 1, 1 } }),
					Speed = NumberRange.new(4, 9),
					EmissionDirection = Enum.NormalId.Top,
					Lifetime = NumberRange.new(1.3, 1.8),
				})
			)
			Common.sound("ZapStrike", mid)
			Common.sound("WallBreak", mid)
			Common.shake(0.45, 0.3, mid, 45)

			-- the fallen fence goes dead: the webs go out, the posts sink and fade
			for _, g in ipairs(gaps) do
				for _, v in ipairs(g.variants) do
					v.core.Transparency = 1
					v.glow.Transparency = 1
				end
			end
			Common.tween(light, 0.5, { Brightness = 0 })
			Common.tween(line, 0.6, { Transparency = 1 })
			task.delay(0.6, function()
				for _, p in ipairs(parts) do
					if p.Parent and p.Transparency < 1 then
						Common.tween(p, 0.8, { Transparency = 1 })
					end
				end
				local s0 = os.clock()
				while os.clock() - s0 < 0.8 do
					m.sink = (os.clock() - s0) / 0.8 * 1.2
					task.wait()
				end
				m.stop()
				for _, p in ipairs(parts) do
					p:Destroy()
				end
			end)
		end)
	end
	return state
end

function ElectricFence.crash(data, state)
	if state and state.crash then
		state.crash(data)
	end
end

return ElectricFence
