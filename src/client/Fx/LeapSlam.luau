-- Leap Slam look (Rare Technique, Slam + Rain, cast in Arcane, Source "Ground", pose "LeapSlam"; Phase E wave 2).
-- "Jump high and crash down where you aim" (Wizard Combo Spells §5 row 11). Server: Forms/LeapSlam (the arc, the
-- slam). The caster's own computer moves their body along the arc (it owns the body, like a dash); the server
-- moves dummies.
--
-- Charge (Charge.luau OWN -> LeapSlam.charge): a deep crouch, arms swung back; a rune spins under the feet, rings
--   tighten round the legs, sparks are pulled down, the floor glows.
-- Leap (SpellStep "leap"): the floor cracks under the take-off with a star, thin rings and a dust burst; the body
--   streaks up with a blue-white trail and after-images, thin rings spinning round it. Where it will land a
--   rune circle the size of the blast draws itself, a thin edge ring tightens, and a thin shaft of light drops
--   from the sky onto it, brightening as the landing nears (the Rain warning: it can be dodged). Coming down, a
--   cone of force forms under the body.
-- Slam (SpellStep "slam"): the world dims for a beat; a big arcane slam: star, white ground flash, a hex dome of
--   force flattening out, thin shock rings, a gold ring, rising crescents, a column of light shooting up and
--   thinning, six cracks racing out like a star with the ground heaving up along them (Blender FissureLip), a
--   crater, dark rocks and crystal splinters, dust rolling out, bodies the server hit flash blue; embers and
--   crackling arcs for the tail.

local Players = game:GetService("Players")

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)

local LeapSlam = {}

local WHITE = Arcane.WHITE

local leaps: { [string]: { stop: () -> () } } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

-- the arc (same formula as the server, Forms/LeapSlam.pathAt)
local function pathAt(from: Vector3, to: Vector3, height: number, k: number): Vector3
	return from:Lerp(to, k) + Vector3.new(0, 4 * height * k * (1 - k), 0)
end

function LeapSlam.charge(data, windUp: number)
	return TechniqueFx.groundCharge(data, windUp, { sigil = 6, cage = 3, rings = 3, height = 0.4 })
end

-- ===== the leap =====

-- this computer owns its own body: move it along the arc
local function moveOwnBody(root: BasePart, data)
	local att = root:FindFirstChild("RootAttachment") :: Attachment?
	if not att then
		return
	end
	local lv = Instance.new("LinearVelocity")
	lv.Name = "LeapSlamVelocity"
	lv.Attachment0 = att
	lv.MaxForce = 1e6
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.Parent = root
	local flatDir = Vector3.new(data.dir.X, 0, data.dir.Z)
	if flatDir.Magnitude > 0.1 then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + flatDir)
	end
	local time: number = data.time
	local char = root.Parent
	Kit.every(function(dt, t)
		if t >= time or not root.Parent or not char or char:GetAttribute("Ragdolled") then
			lv:Destroy()
			if root.Parent then
				root.AssemblyLinearVelocity = Vector3.new(0, -10, 0)
			end
			return false
		end
		local k = math.clamp(t / time, 0, 1)
		local k2 = math.clamp((t + dt) / time, 0, 1)
		local a = pathAt(data.from, data.to, data.height, k)
		local b = pathAt(data.from, data.to, data.height, k2)
		lv.VectorVelocity = (b - a) / math.max(dt, 1 / 120) + (a - root.Position) * 8
		return true
	end)
end

function LeapSlam.leap(data)
	local el = Common.element(data.spell)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local time: number = data.time
	local budget = Kit.budget.new(point, Kit.isMine(char))
	local lod = budget.lod
	local player = Players.LocalPlayer
	if root and player and char == player.Character then
		moveOwnBody(root, data)
	end

	-- the take-off
	local from: Vector3 = data.from
	local look0 = Ground.find(from, Vector3.yAxis, 8)
	local feet = if look0 then look0.position else from - Vector3.new(0, 3, 0)
	local up0 = if look0 then look0.normal else Vector3.yAxis
	Kit.starFlash(feet + up0 * 0.8, el.Secondary, 8, 3)
	Common.disc(feet + up0 * 0.06, up0, WHITE, 2, 7, 0.07, 0.05)
	Arcane.shockRings(feet, up0, 6, el, 0.28)
	for i = 1, 4 do
		local a = math.random() * math.pi * 2
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		TechniqueFx.crackLine(
			feet,
			feet + d * (2 + math.random() * 2),
			up0,
			el,
			{ width = 0.14, life = 1.2 + i * 0.05 }
		)
	end
	local dust = if look0 then look0.color:Lerp(Arcane.DUST, 0.6) else Arcane.DUST
	Kit.flipBurst(feet + up0 * 0.5, "DustBurst", 10, {
		Color = ColorSequence.new(dust),
		Speed = NumberRange.new(10, 18),
		Drag = 3,
		Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.4 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.8, 1.2),
	}, { budget = budget })
	if look0 and lod >= 0.5 then
		Mesh.throwRocks(feet, up0, 1.5, look0, 3, 0.7)
	end
	Common.sound("DashCast", feet)

	-- the warning where it lands: rune, an edge ring tightening, a shaft of light from the sky
	local rune = Arcane.sigil(point, normal, r * 1.6, { el = el, life = time + 0.3, spin = 0.9 })
	local edge = Arcane.neon("RingThin", el.Secondary, 0.5)
	local edgeTpl = edge and edge.Size
	local skyTop, skyAtt0 = Common.anchor(CFrame.new(point + Vector3.new(0, 60, 0)), time + 0.5)
	local _, skyAtt1 = Common.anchor(CFrame.new(point + normal * 0.2), time + 0.5)
	local _ = skyTop
	local shaft = Kit.beam(skyAtt0, skyAtt1, {
		el = el,
		width = 0.12,
		halo = 5,
		alpha = 0.3,
		transparency = Common.nseq({ { 0, 1 }, { 0.5, 0.35 }, { 1, 0 } }),
	})
	Common.sound("RainWarn", point)

	-- the body: trail, after-images, rings, the cone of force coming down
	local trail, a0, a1
	if root then
		a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 1.2, 0)
		a0.Parent = root
		a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -1.6, 0)
		a1.Parent = root
		trail = Instance.new("Trail")
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Lifetime = 0.3
		trail.LightEmission = 1
		trail.Color = Common.seq(el.Core, el.Secondary, el.Primary)
		trail.Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } })
		trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.2 } })
		trail.Parent = root
	end
	local done = false
	local cage = root
		and Arcane.gyro({
			count = 2,
			colors = { WHITE, el.Secondary },
			radius = 3,
			alpha = 0.35,
			spin = 7,
			centre = function()
				return if not done and root.Parent then root.Position else nil
			end,
		})
	local cone: BasePart? = nil
	local coneTpl: Vector3? = nil
	local glinted = false
	local function stop()
		if done then
			return
		end
		done = true
		if cage then
			cage.stop()
		end
		if trail then
			trail.Enabled = false
			task.delay(0.35, function()
				trail:Destroy()
				a0:Destroy()
				a1:Destroy()
			end)
		end
		if cone then
			cone:Destroy()
		end
		if edge then
			edge:Destroy()
		end
		Kit.fade(shaft, 0.1)
		if rune then
			rune:stop()
		end
	end
	leaps[key(data)] = { stop = stop }
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		if t > time + 0.8 then
			stop()
			return false
		end
		local k = math.clamp(t / time, 0, 1)
		-- the edge ring tightens from wide to the blast's edge
		if edge and edgeTpl then
			local rad = r * (1.6 - 0.6 * k)
			local s = rad / (edgeTpl.X / 2)
			edge.Size = Vector3.new(edgeTpl.X * s, edgeTpl.Y * 2, edgeTpl.Z * s)
			edge.CFrame = Mesh.up(point + normal * 0.08, normal, t * 0.8)
			edge.Transparency = 0.6 - 0.45 * k
		end
		if root and root.Parent then
			if not glinted and k >= 0.45 then
				glinted = true
				Kit.starFlash(root.Position, el.Secondary, 6, 3, { pop = false })
			end
			-- coming down: a cone of force forms under the body, point down
			if k >= 0.5 then
				if not cone then
					cone = Arcane.neon("PressureCone", el.Secondary, 0.5)
					coneTpl = cone and cone.Size
				end
				if cone and coneTpl then
					local q = (k - 0.5) / 0.5
					local s = (1.2 + 1.8 * q) / (coneTpl.X / 2)
					cone.Size = coneTpl * s
					cone.CFrame = CFrame.new(root.Position - Vector3.new(0, 1.5 + cone.Size.Y * 0.3, 0))
						* CFrame.Angles(math.pi, t * 5, 0)
					cone.Transparency = 0.6 - 0.3 * q
				end
			end
		end
		return true
	end)
	-- after-images on the way up and down
	if root and lod >= 0.5 then
		local n = if lod >= 1 then 6 else 3
		for i = 1, n do
			task.delay(time * (i / (n + 1)), function()
				if done or not char.Parent then
					return
				end
				for _, p in ipairs(char:GetDescendants()) do
					if
						p:IsA("BasePart")
						and p.Name ~= "HumanoidRootPart"
						and p.Transparency < 0.9
						and p.Size.Magnitude < 8
					then
						local ghost = Common.part({
							Size = p.Size * 1.02,
							CFrame = p.CFrame,
							Color = WHITE:Lerp(el.Secondary, 0.4),
							Transparency = 0.5,
						})
						Kit.fade(ghost, 0.25, { thin = "XZ" })
					end
				end
			end)
		end
	end
end

-- ===== the slam =====

function LeapSlam.slam(data)
	local el = Common.element(data.spell)
	local entry = leaps[key(data)]
	leaps[key(data)] = nil
	if entry then
		entry.stop()
	end
	local center: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local budget = Kit.budget.new(center, Kit.isMine(data.caster))
	local lod = budget.lod

	Kit.stage({ from = center, hold = 0.22, worldOnly = true, tint = el.Light })
	TechniqueFx.slam(center, normal, r, el, {
		budget = budget,
		scale = 1.4,
		dome = true,
		victims = data.victims,
		shake = 0.8,
		crackle = 1.6,
	})
	-- the column of light shooting up and thinning
	local col = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(4, 2.2, 2.2),
		CFrame = CFrame.lookAt(center, center + normal) * CFrame.Angles(0, math.rad(90), 0),
		Color = WHITE,
	})
	local colGlow = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(4, 3.4, 3.4),
		CFrame = col.CFrame,
		Color = el.Secondary,
		Transparency = 0.3,
	})
	local base = CFrame.lookAt(center, center + normal) * CFrame.Angles(0, math.rad(90), 0)
	Kit.every(function(_dt, t)
		local k = t / 0.35
		if k >= 1 then
			col:Destroy()
			colGlow:Destroy()
			return false
		end
		local len = 4 + 26 * (1 - (1 - k) ^ 3)
		local thin = 1 - k
		-- (the cylinder runs along its X axis, turned to the normal: X = up)
		col.Size = Vector3.new(len, 2.2 * thin + 0.05, 2.2 * thin + 0.05)
		col.CFrame = base * CFrame.new(len / 2, 0, 0)
		colGlow.Size = Vector3.new(len * 0.9, 3.4 * thin + 0.1, 3.4 * thin + 0.1)
		colGlow.CFrame = base * CFrame.new(len * 0.45, 0, 0)
		col.Transparency = k ^ 2
		colGlow.Transparency = 0.3 + 0.7 * k
		return true
	end)
	-- six cracks racing out like a star, the ground heaving up along them
	local look = Ground.find(center, normal, 6)
	local spokes = if lod >= 1 then 6 else 4
	for i = 1, spokes do
		local a = (i / spokes) * math.pi * 2 + math.random() * 0.4
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local len = r * (0.8 + math.random() * 0.4)
		task.delay(0.02 * i, function()
			local steps = 3
			local prev = center
			for s = 1, steps do
				local nxt = center + d * (len * s / steps) + Vector3.new(d.Z, 0, -d.X) * (math.random() - 0.5) * 1.2
				local g = Ground.find(nxt, normal, 4)
				nxt = if g then g.position else nxt
				TechniqueFx.crackLine(prev, nxt, normal, el, { width = 0.2, life = 1.8 })
				prev = nxt
			end
			local lip = look
				and Mesh.clone("FissureLip", {
					Material = look.material,
					Color = look.color:Lerp(Arcane.ROCK, 0.3),
				})
			if lip then
				local tpl = lip.Size
				local mid = center + d * len * 0.55
				local sz = Vector3.new(tpl.X * 0.9, tpl.Y * 1.1, len * 0.85)
				local cf = CFrame.lookAt(mid, mid + d, normal)
				lip.Size = sz
				Kit.every(function(_dt, t)
					if not lip.Parent then
						return false
					end
					local q = math.clamp(t / 0.1, 0, 1)
					lip.CFrame = cf * CFrame.new(0, -sz.Y * 0.6 + sz.Y * 0.62 * (1 - (1 - q) ^ 3), 0)
					return q < 1
				end)
				task.delay(1.8, function()
					Kit.fade(lip, 0.5, { thin = "Y", ease = "in" })
				end)
			end
		end)
	end
end

LeapSlam.moveOwnBody = moveOwnBody -- (Element versions, e.g. Fx/FireLeapSlam.luau, move the body the same way)
LeapSlam.pathAt = pathAt

return LeapSlam
