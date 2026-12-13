-- Blizzard Dash look (Epic wave 3, Dash + Frost + Wind: "Zip forward, hitting anyone in the path, made of Blizzard";
-- Strong Slow). Server: Forms/Dash.luau ("DashCast", "DashTrail"; Trail with Kind "Snow" and Effect StrongSlow: a
-- lane of driving snow keeps blowing along the path for Trail.Time s and slows heavily whoever stands in it). Epic
-- waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Blizzard's palette and pieces (Fx/BlizzardKit.luau); its own
-- shape: the caster is blown forward inside a gust of driving snow, and the gust keeps blowing down the path after
-- him like a snow squall across a road.
--
-- In plain words, phase by phase:
--   charge   (pose "BlizzardDash": a low crouch, weight on the back foot, both arms swept back) snow swirls in low
--            round the feet, wind ribbons circling, frost on the floor.
--   kick-off a small white star at the feet, a gust of driven snow thrown back, a thin wind ring on the floor.
--   flight   the caster rides the gust: wind ribbons spinning round the body, driven snow streaming back past him,
--            flakes left in the air behind; never a cloud over him.
--   victims  (BodyHit) a body it runs into flashes ice blue with snow bursting off it.
--   stop     a gust of snow blown on forward past him, a short cold floor light.
--   trail    (DashTrail) the lane: driven snow keeps blowing along the path for Trail.Time s, low over the floor,
--            flakes drifting, wind lines combed into the floor and frost along it. Thin: bodies in it show.
--
-- Interface: BlizzardDash.charge(data, windUp) (Fx/Charge.luau OWN), cast(data) / trail(data) (Fx/Dash.luau
-- OWN_NAMES), BlizzardDash.hit(point, el, data) (BodyHit via Fx/init.luau).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Wind = require(script.Parent.Wind)
local BK = require(script.Parent.BlizzardKit)

local BlizzardDash = {}

-- ===== charge =====

function BlizzardDash.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	return BK.groundCharge(data, windUp, {
		center = function()
			if not root.Parent then
				return nil
			end
			local g = Ground.find(root.Position, Vector3.yAxis, 8)
			return if g then g.position else root.Position - Vector3.new(0, 3, 0)
		end,
		radius = 2.6,
		light = 9,
	})
end

-- ===== the dash =====

function BlizzardDash.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir: Vector3 = data.dir
	local look = Ground.find(root.Position, Vector3.yAxis, 6)
	local feet = if look then look.position else root.Position - Vector3.new(0, 3, 0)
	local budget = Kit.budget.new(root.Position, Kit.isMine(char, nil))
	local lod = budget.lod
	local time = spell.DashTime

	-- kick-off: a small star, a gust thrown back, a thin wind ring on the floor
	Kit.starFlash(feet + Vector3.new(0, 0.8, 0), el.Primary, 3.5, 2, { pop = false, streak = false })
	Wind.ring(Mesh.up(feet + Vector3.new(0, 0.2, 0), Vector3.yAxis), 0.8, 5, 0.3, el.Secondary, 0.15)
	BK.gust(feet + Vector3.new(0, 1, 0), (-dir + Vector3.yAxis * 0.2).Unit, el, 1.4, budget)
	Common.sound("DashCast", root)
	Common.sound("GustCast", root)

	-- the flight: snow streaming back past the body, flakes left behind, ribbons spinning round him
	local front = Instance.new("Attachment")
	front.Position = Vector3.new(0, -0.5, -1.5)
	front.CFrame = CFrame.lookAt(front.Position, front.Position + Vector3.new(0, 0, 1)) -- facing back (root space)
	front.Parent = root
	local center = Instance.new("Attachment")
	center.Parent = root
	local list: { ParticleEmitter } = {}
	table.insert(
		list,
		Common.emitter(
			front,
			BK.snow(el, {
				Rate = 110 * math.max(lod, 0.4),
				SpreadAngle = Vector2.new(35, 30),
				Speed = NumberRange.new(40, 60),
				Drag = 1.5,
				Acceleration = Vector3.zero,
				Lifetime = NumberRange.new(0.15, 0.25),
			})
		)
	)
	table.insert(list, Common.emitter(center, BK.flakes(el, { Rate = 50 * lod, Speed = NumberRange.new(1, 3) })))
	budget:take("emitters", #list)
	local swirl = Wind.vortex({ n = 3, color = el.Primary, life = time + 1 })

	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if root.Parent then
			swirl.update(root.Position - Vector3.new(0, 0.5, 0), 2.2, 16, 3.5, math.max(0, (t - time) / 0.1))
		end
		if t > time + 0.05 or not root.Parent then
			conn:Disconnect()
			swirl.stop()
			for _, e in ipairs(list) do
				e.Enabled = false
			end
			Common.cleanup(front, 1)
			Common.cleanup(center, 1.5)
			BlizzardDash.stop(data, root.Position, dir, el, budget)
		end
	end)
end

-- the stop: a gust blown on forward past him, a short cold floor light
function BlizzardDash.stop(_data, at: Vector3, dir: Vector3, el, budget)
	BK.gust(at + dir * 1.5, (dir + Vector3.yAxis * 0.1).Unit, el, 1.3, budget)
	Kit.floorLight(at, el.Light, 10, 0.9, 0.4, { budget = budget })
	Common.sound("BodyLand", at)
end

-- ===== the snow lane (DashTrail) =====

function BlizzardDash.trail(data)
	local el = Common.element(data.spell)
	local a: Vector3, b: Vector3 = data.from, data.to
	local along = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local len = along.Magnitude
	if len < 1 then
		return
	end
	local d = along / len
	local time: number = data.time or 3.5
	local width: number = data.width or 6
	local mid = a:Lerp(b, 0.5)
	local budget = Kit.budget.new(mid, Kit.isMine(data.caster))
	local lod = math.max(budget.lod, 0.4)
	-- the lane: an invisible box low over the path; snow blows along it down the path, flakes drift in it
	local lane = Common.part({
		Size = Vector3.new(width * 0.9, 2.5, len),
		CFrame = CFrame.lookAt(mid + Vector3.new(0, 1.6, 0), mid + Vector3.new(0, 1.6, 0) + d),
		Transparency = 1,
	})
	Common.cleanup(lane, time + 1.5)
	local streaks = Common.emitter(
		lane,
		BK.snow(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(8, 6),
			Speed = NumberRange.new(24, 36),
			Drag = 0.5,
			Acceleration = Vector3.new(0, -2, 0),
			Lifetime = NumberRange.new(0.3, 0.45),
			Rate = len * 8 * lod,
		})
	)
	local flakes = Common.emitter(
		lane,
		BK.flakes(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = len * 2 * lod,
			Speed = NumberRange.new(1, 4),
		})
	)
	budget:take("emitters", 2)
	-- frost along it
	local marks = math.max(1, math.floor(len / 7))
	for i = 1, marks do
		local p = a:Lerp(b, (i - 0.5) / marks)
		local g = Ground.find(p + Vector3.new(0, 2, 0), Vector3.yAxis, 6)
		if g then
			Kit.groundMark("frost", g.position, g.normal, width * 1.1, { el = el, life = time + 0.5 })
		end
	end
	-- wind lines combed into the floor down the path, and bodies in it flash ice blue
	local untilT = os.clock() + time
	local nextComb = 0
	Kit.every(function(dt)
		if os.clock() > untilT then
			streaks.Enabled = false
			flakes.Enabled = false
			return false
		end
		nextComb -= dt
		if nextComb <= 0 and budget.lod >= 0.5 then
			nextComb = 0.25
			Wind.streaks(a:Lerp(b, math.random()), d, 1, 5, { life = 0.9, spread = width * 0.4 })
			for _, body in ipairs(Wind.victims(mid, len / 2 + width, data.caster, true)) do
				local br = body:FindFirstChild("HumanoidRootPart") :: BasePart?
				if br then
					local k = math.clamp((br.Position - a):Dot(d), 0, len)
					local off = br.Position - (a + d * k)
					if Vector3.new(off.X, 0, off.Z).Magnitude <= width / 2 + 1 then
						BK.overlay(body)
					end
				end
			end
		end
		return true
	end)
end

-- ===== a struck body =====

function BlizzardDash.hit(point: Vector3, el, data)
	BK.hit(point, el, data)
end

return BlizzardDash
