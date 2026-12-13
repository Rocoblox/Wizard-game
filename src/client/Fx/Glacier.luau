-- Glacier look (Rare reaction Frost + Earth, Wizard Combo Spells §4 row 10: "huge ice spikes burst from the ground";
-- Launch + Slow). Source "Ground", pose "Glacier" (both palms slammed on the ground, then heaved up). Server: the
-- Pillar Form (PillarCast -> Glacier.warn, PillarRise -> Glacier.rise through Fx/Earth.luau PillarOwn).
-- Colours: Elements.Glacier (deep glacier blue, pale ice, cold rock dark).
--
--   charge  frost veins spread over the ground from under the caster's palms, stones and ice chips tear off the
--           floor and hang trembling round the hands, cold mist sinks; a cold light grows on the floor.
--   warning a line of small ice shards races along the ground from the caster to the spot (each pops up white and
--           breaks again), the spot's edge is marked by a frost rune, the ground there frosts over, trembles and
--           kicks up dust and pebbles (so it can be dodged).
--   rise    f0 white ground flash, a huge white star, the world dims and kicks (Kit.stage), a cold floor light;
--           f1 the main GLACIER SPIKE (Blender GlacierSpike, ~13 studs) bursts up; f2 five more glacier spikes
--           lean out round it; f3 a ring of smaller spires and shards at the edge. Every piece is solid ice lit from
--           inside (overexposed white, cooling to glacier blue). Rocks are thrown out (real rocks that bounce),
--           dust rolls out low, ice chips and speed streaks fly off the tips, frost mist hides the feet, the ground
--           is gouged and frosted. Struck bodies flash glacier blue.
--   hold    ~2 s: glints on the tips, mist curling off the ice.
--   end     the ice heats to white and pops one by one in the order it rose; a gouge and frost stay, then fade.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local Glacier = {}

local WHITE = Color3.new(1, 1, 1)
local HOLD = 2 -- seconds the glacier stands before it pops

-- ===== charge =====

function Glacier.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el = Common.element(data.spell)
	local mine = Kit.isMine(char)
	local budget = Kit.budget.new(root.Position, mine)
	local feet, normal = Frost.groundUnder(root.Position, char)
	local front = Common.castPoint(char, data.spell) or feet
	local t0 = os.clock()

	-- frost veins spreading out from under the palms
	local plate = Common.part({
		Size = Vector3.new(2, 0.05, 2),
		CFrame = Mesh.up(front + normal * 0.05, normal),
		Transparency = 1,
	})
	local veins = Instance.new("Decal")
	veins.Face = Enum.NormalId.Top
	veins.Texture = Common.Tex.CrackAGlow or Common.Tex.CrackA or ""
	veins.Color3 = el.Secondary
	veins.Transparency = 0.3
	veins.Parent = plate
	local sheen = Instance.new("Decal")
	sheen.Face = Enum.NormalId.Top
	sheen.Texture = Common.Tex.Glow
	sheen.Color3 = el.Primary
	sheen.Transparency = 0.6
	sheen.Parent = plate
	Common.tween(plate, windUp, { Size = Vector3.new(10, 0.05, 10) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	Common.cleanup(plate, windUp + 2)

	-- stones and ice chips torn off the floor, hanging round the hands
	local floaters: { BasePart } = {}
	local n = math.max(2, math.floor(6 * budget.lod + 0.5))
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + math.random() * 0.5
		local out = Frost.outDir(normal, a)
		local from = front + out * (1.4 + math.random() * 1.6)
		local isIce = i % 2 == 0
		local p = if isIce
			then Mesh.clone("CrystalShardC", {
				Material = Enum.Material.Neon,
				Color = el.Secondary,
				Transparency = 0.15,
			})
			else Mesh.clone("Rock" .. math.random(1, 4), {
				Material = Enum.Material.Slate,
				Color = el.Dark:Lerp(Color3.fromRGB(90, 96, 104), 0.6),
			})
		if p then
			p.Size = p.Size * (if isIce then 0.3 else 0.16 + math.random() * 0.1)
			p.CFrame = CFrame.new(from) * Mesh.randomTurn()
			p:SetAttribute("Home", from)
			p:SetAttribute("Rise", 1.2 + math.random() * 1.6)
			table.insert(floaters, p)
		end
	end
	local _, att = Common.anchor(CFrame.new(front + normal * 0.3), windUp + 1.5)
	local mist = Common.emitter(
		att,
		Frost.mist({
			LightEmission = 0.2,
			LightInfluence = 0.5,
			Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.6 }, { 1, 1 } }),
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 10),
			Lifetime = NumberRange.new(0.7, 1),
			Rate = 12,
		})
	)
	local light = Kit.floorLight(front, el.Light, 10, 1.8, 0.45, { budget = budget, grow = windUp })
	Common.sound("SlamCharge", root)

	local done = false
	Kit.every(function(_dt, t)
		if done or Common.cancelledSince(char, t0) then
			return false
		end
		local k = math.min(t / windUp, 1)
		for _, p in ipairs(floaters) do
			if p.Parent then
				local home: Vector3 = p:GetAttribute("Home")
				local rise: number = p:GetAttribute("Rise")
				local shake = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 0.12 * k
				p.CFrame = CFrame.new(home + normal * (rise * (1 - (1 - k) ^ 2)) + shake) * p.CFrame.Rotation
			end
		end
		return true
	end)

	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			mist.Enabled = false
			Common.tween(veins, if cancelled then 0.3 else 1.2, { Transparency = 1 })
			Common.tween(sheen, 0.4, { Transparency = 1 })
			if cancelled then
				Kit.popLight(light, true)
				Common.sound("CastFizzle", front)
			else
				Kit.popLight(light)
				Kit.starFlash(front + normal * 0.6, el.Primary, 3, 2, { pop = false })
			end
			-- the floaters drop (cancel) or are hurled down into the ground (release)
			for _, p in ipairs(floaters) do
				local from = p.Position
				local down = if cancelled then 0.45 else 0.12
				Common.tween(
					p,
					down,
					{ CFrame = CFrame.new(from - normal * 2) * p.CFrame.Rotation },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
				Common.tween(p, down, { Transparency = 1 })
				Common.cleanup(p, down + 0.05)
			end
		end,
	}
end

-- ===== warning =====

-- data: caster, spell, point, normal, warning
function Glacier.warn(data)
	local el, spell = Common.element(data.spell)
	local caster: Model? = data.caster
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local warning: number = data.warning or 0.55
	local radius: number = spell.Radius or 6.5
	local mine = Kit.isMine(caster)
	local budget = Kit.budget.new(point, mine)

	-- the ice line racing from the caster to the spot
	local root = caster and caster:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		local start = Frost.groundUnder(root.Position, caster)
		local flat = Vector3.new(point.X - start.X, 0, point.Z - start.Z)
		local len = flat.Magnitude
		if len > 3 then
			local dir = flat.Unit
			local steps = math.clamp(math.floor(len / 2.2), 3, 22)
			local race = warning * 0.55
			for i = 1, steps do
				task.delay(race * (i - 1) / steps, function()
					local p = start + dir * (1.5 + (len - radius - 1.5) * i / steps)
					local g, gn = Frost.groundUnder(p + Vector3.new(0, 4, 0), nil, 10)
					local side = dir:Cross(gn).Unit * (if i % 2 == 0 then 0.35 else -0.35)
					local lean = (gn + dir * 0.6 + side).Unit
					local c = Frost.crystal(
						"CrystalShardC",
						Mesh.along(g + side - gn * 0.2, lean, math.random() * 6),
						1.1 + math.random() * 0.6,
						1.2
					)
					if c then
						Frost.grow(c)
						task.delay(0.22, function()
							Kit.removeInOrder({ c.part }, 0, "ice", { el = el, color = Frost.ICE, core = Frost.EDGE })
						end)
					end
				end)
			end
		end
	end

	-- the spot: a frost rune at the edge, frost spreading, the ground trembling and kicking up dust
	Kit.groundMark("rune", point, normal, radius * 2 + 1, { el = el, life = warning + 0.15 })
	Kit.groundMark("frost", point, normal, radius * 1.6, { el = el, life = warning + HOLD + 1.2 })
	local g = Kit.findGround(point, normal, 6)
	for k = 0, 2 do
		task.delay(warning * (0.25 + 0.25 * k), function()
			Kit.flipBurst(point + normal * 0.5, "DustBurst", 2, {
				Color = ColorSequence.new(Color3.fromRGB(150, 158, 165)),
				Size = Common.nseq({ { 0, 2 }, { 1, 4 } }),
				Speed = NumberRange.new(2, 5),
				SpreadAngle = Vector2.new(60, 60),
				Lifetime = NumberRange.new(0.5, 0.7),
			}, { budget = budget })
			if g then
				Earth.debris(
					point,
					normal,
					2,
					{ look = g, size = { 0.3, 0.6 }, speed = { 2, 6 }, up = { 8, 14 }, rest = 0.4, budget = budget }
				)
			end
		end)
	end
	Common.sound("PillarWarn", point)
	Common.shake(0.12, warning, point, 30)
end

-- ===== the rise =====

-- the layout: f1 the main spike, f2 five glacier spikes leaning out, f3 a ring of spires and shards at the edge
local function layout(r: number)
	local spin = math.random() * math.pi * 2
	local waves = {
		{
			{
				mesh = "GlacierSpike",
				a = 0,
				dist = 0,
				elev = math.rad(84),
				len = 13 + math.random() * 1.5,
				wide = 1.15,
			},
		},
		{},
		{},
	}
	for i = 1, 5 do
		local a = spin + i / 5 * math.pi * 2 + (math.random() - 0.5) * 0.4
		table.insert(waves[2], {
			mesh = "GlacierSpike",
			a = a,
			dist = r * (0.3 + math.random() * 0.15),
			elev = math.rad(55 + math.random() * 15),
			len = 6.5 + math.random() * 2.5,
			wide = 0.9,
		})
	end
	for i = 1, 9 do
		local a = spin + (i + 0.5) / 9 * math.pi * 2 + (math.random() - 0.5) * 0.3
		table.insert(waves[3], {
			mesh = if i % 3 == 0 then "CrystalSpireB" else "CrystalShardC",
			a = a,
			dist = r * (0.75 + math.random() * 0.2),
			elev = math.rad(38 + math.random() * 20),
			len = 2.6 + math.random() * 1.6,
			wide = if i % 3 == 0 then 0.9 else 1.3,
		})
	end
	return waves
end

-- data: caster, spell, point, normal
function Glacier.rise(data)
	local el, spell = Common.element(data.spell)
	local caster: Model? = data.caster
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = spell.Radius or 6.5
	local mine = Kit.isMine(caster)
	local budget = Kit.budget.new(point, mine)
	local lift = point + normal * 0.05

	-- f0: white flash on the ground, a huge star, the world dims and kicks, a cold floor light
	Frost.groundFlash(point, normal, r * 2.2)
	Kit.starFlash(point + normal * 4, el.Primary, 20, 3)
	Kit.stage({ from = point, hold = 0.25, tint = el.Light, desaturate = 0.15 })
	Kit.floorLight(point, el.Light, r * 2, 2.2, 0.8, { budget = budget })
	Common.sound("PillarRise", point)
	Common.sound("ShardImpact", point)
	Common.shake(0.6, 0.35, point, 60)

	-- struck bodies flash glacier blue (the message has no victim list: the same area the server hits)
	for _, body in ipairs(Targets.all()) do
		local br = body ~= caster and Targets.root(body)
		if br then
			local o = br.Position - point
			if Vector3.new(o.X, 0, o.Z).Magnitude <= r + 1.5 and o.Y > -2 and o.Y < 8 then
				Kit.hitOverlay(body, el.Primary, 0.45)
			end
		end
	end

	-- the ice, frame by frame
	local made = {}
	local tips: { { pos: Vector3, out: Vector3 } } = {}
	local waves = layout(r)
	for w = 1, 3 do
		Kit.afterFrames(w, function()
			for _, s in ipairs(waves[w]) do
				local out = Frost.outDir(normal, s.a)
				local dir = (out * math.cos(s.elev) + normal * math.sin(s.elev)).Unit
				local base = lift + out * s.dist - normal * 0.6
				local c = Frost.crystal(s.mesh, Mesh.along(base, dir, math.random() * 6.28), s.len, s.wide)
				if c then
					Frost.grow(c)
					table.insert(made, c)
					table.insert(tips, { pos = c.tip(), out = out })
				end
			end
			if w == 1 then
				Kit.starFlash(point + normal * 8, Frost.EDGE, 9, 2, { pop = false })
			end
		end)
	end

	-- f2-f4: rocks thrown out, dust rolling, ice chips and speed streaks off the tips, mist at the feet
	Kit.afterFrames(2, function()
		local g = Kit.findGround(point, normal, 6)
		Earth.debris(
			point,
			normal,
			8,
			{ look = g, size = { 0.6, 1.4 }, speed = { 10, 24 }, up = { 20, 38 }, budget = budget }
		)
		Earth.dustRoll(point, normal, r * 1.8, { color = Color3.fromRGB(150, 158, 165), budget = budget })
		Frost.puff(lift + normal * 1, 5, 2.4, budget)
	end)
	Kit.afterFrames(4, function()
		local calls = {}
		for i, tp in ipairs(tips) do
			calls[i] = function()
				Frost.streaks(tp.pos, 4, { dir = (tp.out + normal).Unit, spread = 30, budget = budget })
			end
		end
		Kit.spread(calls, 3)
		local _, att = Common.anchor(Mesh.up(lift + normal * 2, normal), 2)
		Frost.chips(att, budget:take("particles", 30), {
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(75, 75),
			Speed = NumberRange.new(10, 24),
			Size = Common.nseq({ { 0, 0.7 }, { 1, 0.12 } }),
		})
	end)

	-- the ground: a gouge cooling to dark, frost, a frost sheet with its dark stain
	task.delay(0.04, function()
		Kit.groundMark("gouge", point, normal, r * 2, { el = el, coolTime = 1.6, budget = budget })
		Frost.frostSheet(point, normal, r * 3, HOLD + 2.4, el)
	end)

	-- the hold: glints on the tips, cold mist curling off the ice
	local _, mistAtt = Common.anchor(Mesh.up(lift + normal * 3, normal), HOLD + 1.5)
	mistAtt.Parent.Size = Vector3.new(r * 1.2, 5, r * 1.2)
	local curl = Common.emitter(
		mistAtt.Parent,
		Frost.mist({
			LightEmission = 0.3,
			Size = Common.nseq({ { 0, 1.2 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.72 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 1),
			Acceleration = Vector3.new(0, -1.2, 0),
			Lifetime = NumberRange.new(1, 1.4),
			Rate = math.max(budget:take("particles", 20) / HOLD, 1),
		})
	)
	for i = 1, 3 do
		task.delay(0.35 + i * 0.45, function()
			local tp = tips[math.random(1, math.max(#tips, 1))]
			if tp then
				Kit.starFlash(tp.pos, WHITE, 2, 2, { pop = false, streak = false })
			end
		end)
	end

	-- the end: heat up and pop one by one in the order they rose
	task.delay(HOLD, function()
		curl.Enabled = false
		Frost.popInOrder(made, 0.03, el, Kit.budget.new(point, mine))
		Common.sound("WallBreak", point)
	end)
	task.delay(HOLD + 3, function() -- safety
		for _, c in ipairs(made) do
			if c.part.Parent then
				c.part:Destroy()
			end
		end
	end)
end

return Glacier
