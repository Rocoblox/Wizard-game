-- Crystal Shock Dash look (Epic wave 2, Dash + Frost + Lightning: "zip forward, hitting anyone in the path, made of
-- Crystal Shock"; Slow, Shock). Server: Forms/Dash.luau with option Crystals (Forms/ShockCrystals.luau, Shape "trail":
-- shock crystals spring up along the path behind the caster and stand). Epic waves brief
-- (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Crystal Shock's palette and pieces (Fx/CrystalShockKit.luau), its own shape:
-- the caster streaks forward as a bolt of cold current over a line of frost, and the frost behind him bursts into
-- a row of charged quartz.
--
-- In plain words, phase by phase:
--   charge   (pose "CrystalShockDash": a low lunge, the right hand dragged back along the ground) frost veins spread
--            round the feet, little arcs crackling over them faster and faster; current crawls up the arms.
--   kick-off a white + gold star at the feet, a thin electric ring racing over the floor, chips and gold sparks
--            thrown back, a crack.
--   flight   the body is wrapped in current: blue-white arcs snapping round it every frame, a cyan frost streak and
--            a bright current streak behind it, glitter shed, frost marks laid along the ground under it.
--   stop     a spark at the feet, arcs into the ground, chips; then behind him the crystals spring up along the path
--            one after another (the server's Crystals), current running up inside them, until they pop.
--   hit      the body flashes electric blue with current crawling over it (once a second at most), ice chips.
--
-- Interface: charge (Fx/Charge.luau OWN), cast (Fx/Dash.luau Own), crystals / touch (SpellStep), hit (BodyHit).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Shock = require(script.Parent.Shock)
local CSK = require(script.Parent.CrystalShockKit)

local CrystalShockDash = {}

local WHITE = CSK.WHITE
local ARC = CSK.ARC

-- ===== charge: frost veins round the feet =====

function CrystalShockDash.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local g = Ground.find(root.Position, Vector3.yAxis, 8)
	local feet = if g then g.position else root.Position - Vector3.new(0, 3, 0)
	local back = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	back = if back.Magnitude > 1e-3 then -back.Unit else Vector3.zAxis
	local side = back:Cross(Vector3.yAxis)
	return CSK.groundCharge(data, windUp, {
		points = function()
			return {
				feet + back * 1.2 + side * 0.8,
				feet + back * 1.2 - side * 0.8,
				feet + back * 2.4,
				feet + side * 1.4,
				feet - side * 1.4,
			}
		end,
		light = feet + Vector3.new(0, 0.5, 0),
		lightRange = 9,
		vein = 2.6,
	})
end

-- ===== the dash =====

function CrystalShockDash.cast(data)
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

	-- kick-off
	Kit.starFlash(feet + Vector3.new(0, 0.8, 0), WHITE, 2.4, 2, { pop = false, streak = false })
	Kit.starFlash(feet + Vector3.new(0, 0.8, 0), el.Secondary, 4, 2, { pop = false })
	Shock.ring(feet + Vector3.new(0, 0.12, 0), Vector3.yAxis, 0.8, 5, 0.25, { color = el.Secondary })
	Kit.sparks(feet + Vector3.new(0, 0.6, 0), 12, {
		el = el,
		core = WHITE,
		color = el.Secondary,
		dir = (-dir + Vector3.yAxis * 0.4).Unit,
		spread = 40,
		budget = budget,
	})
	local _, kAtt =
		Common.anchor(CFrame.lookAt(feet + Vector3.new(0, 0.5, 0), feet + Vector3.new(0, 0.8, 0) - dir), 1.5)
	Frost.chips(kAtt, budget:take("particles", 12), {
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(40, 30),
		Speed = NumberRange.new(10, 18),
	})
	Kit.groundMark("frost", feet, Vector3.yAxis, 4, { el = el, life = 3, budget = budget })
	Common.sound("DashCast", root)
	Common.sound("ZapStrike", root)

	-- the flight: current wrapped round the body, a frost streak and a current streak behind it
	local center = Instance.new("Attachment")
	center.Parent = root
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 1.2, 0)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -2.2, 0)
	a1.Parent = root
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.FaceCamera = true
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.Lifetime = 0.22
	trail.Color = Common.seq(WHITE, ARC, el.Primary)
	trail.Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } })
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.3 } })
	trail.Parent = root
	local glitter = Common.emitter(
		center,
		Frost.glitterProps({
			Shape = Enum.ParticleEmitterShape.Sphere,
			Rate = 50 * math.max(lod, 0.4),
			Speed = NumberRange.new(0.5, 2),
			Lifetime = NumberRange.new(0.3, 0.5),
		})
	)
	budget:take("emitters", 1)

	local t0 = os.clock()
	local nextArc, nextMark = 0, 0
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local pos = root.Position
		if t >= nextArc then
			nextArc = t + 0.03
			local a = pos + CSK.randomUnit() * 1.4
			local b = pos + CSK.randomUnit() * 1.6 - dir * 1.5
			Common.arc(a, b, WHITE, 0.05, 0.05, nil, 3)
			Common.arc(a, b, ARC, 0.13, 0.05, nil, 3)
		end
		if t >= nextMark then
			nextMark = t + 0.06
			Kit.groundMark("frost", pos - Vector3.new(0, 2.5, 0), Vector3.yAxis, 2.6, { el = el, life = 2.5 })
		end
		if t > time + 0.05 or not root.Parent then
			conn:Disconnect()
			trail.Enabled = false
			glitter.Enabled = false
			Common.cleanup(center, 1.5)
			Common.cleanup(a0, 1)
			Common.cleanup(a1, 1)
			Common.cleanup(trail, 1)
			CrystalShockDash.stop(data, root.Position, dir, el, budget)
		end
	end)
end

-- the stop: a spark at the feet, arcs into the ground, chips
function CrystalShockDash.stop(_data, at: Vector3, _dir: Vector3, el, budget)
	local look = Ground.find(at, Vector3.yAxis, 6)
	local p = if look then look.position else at - Vector3.new(0, 3, 0)
	Shock.spark(p + Vector3.new(0, 1, 0), 2, 2, ARC)
	for _ = 1, 3 do
		Common.arc(at, p + Frost.outDir(Vector3.yAxis, math.random() * 6.28) * 2.5, ARC, 0.1, 0.08, nil, 4)
	end
	local _, att = Common.anchor(CFrame.new(p + Vector3.new(0, 0.5, 0)), 1.5)
	Frost.chips(att, budget:take("particles", 10), { Speed = NumberRange.new(5, 10) })
	Kit.floorLight(p, el.Light, 10, 1, 0.4, { budget = budget })
	Common.sound("BodyLand", at)
end

-- ===== the crystals along the path, a struck body =====

CrystalShockDash.crystals = CSK.field
CrystalShockDash.touch = CSK.touch

function CrystalShockDash.hit(point: Vector3, el, data)
	CSK.hit(point, el, data)
end

return CrystalShockDash
