-- Dark Flame Dash look (Epic wave 2, Fire + Shadow + Dash = a Dash made of Dark Flame, Wizard Combo Spells §6; Long
-- Burn). Server: Forms/Dash.luau ("DashCast"; "DashTrail" Kind "DarkFlame" with Effect LongBurn: the path is left
-- burning with black fire, and anyone standing in it catches Long Burn). Colours: Config Elements.DarkFlame; family
-- pieces in Fx/DarkFlameKit.luau. Its own shape (W-038): the caster bursts into black fire and streaks across the
-- floor as a shadow of flame, leaving a line of black fire burning behind.
--
-- In plain words, phase by phase:
--   charge   (pose "DarkFlameDash": a low sprinter's crouch, the right hand touching the floor) the floor under the
--            hand cracks violet and black flames creep up round the legs.
--   kick-off a short violet star at the feet, a sheet of black fire blasted back, a thin violet ring over the floor.
--   flight   the caster is wrapped in black fire on violet streaming back off the whole body (see-through: the
--            caster stays visible), dark after-images flicker behind, violet sparks spray back.
--   stop     the fire falls off the body in a puff of black smoke and a small ring of black flame.
--   trail    (DashTrail) a line of black fire burns along the path for Trail.Time s on violet cracks, thin smoke
--            and embers rising; then it gutters out and the cracks cool to black.
--   hit      black fire licks off the body; it flashes violet (once a second at most).
--
-- Interface: charge(data, windUp) (Fx/Charge.luau OWN), cast(data) / trail(data) (Fx/Dash.luau OWN_NAMES),
-- hit(point, el, data) (BodyHit via Fx/init.luau).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local DK = require(script.Parent.DarkFlameKit)

local DarkFlameDash = {}

-- ===== charge: black flames creeping up round the legs =====

function DarkFlameDash.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el = Common.element(data.spell)
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local feet, n = FR.ground(root.Position, 8)
	DK.mark(feet, n, 4, { el = el, coolTime = windUp + 1.2 })
	local legs = Common.part({
		Size = Vector3.new(2.2, 0.6, 2.2),
		CFrame = Mesh.up(feet + n * 0.3, n),
		Transparency = 1,
	})
	Common.cleanup(legs, windUp + 2)
	local fire = DK.burnOn(legs, el, { size = 1, rate = 6, lod = lod, embers = false, disc = true })
	local light = Kit.floorLight(feet, el.Light, 10, 1.6, 0.35, { grow = windUp })
	Common.sound("CastCharge", root)
	Common.sound("FlameCast", root)
	local done = false
	Kit.every(function(_dt, t)
		if done or not root.Parent then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		legs.CFrame = Mesh.up(root.Position - Vector3.new(0, 2.7, 0), Vector3.yAxis)
		for i = 1, 2 do
			local e = fire.emitters[i]
			if e then
				e.Rate = (6 + 30 * k) * math.max(lod, 0.4)
			end
		end
		fire.scale(1 + k * 0.6)
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			fire.stop()
			Kit.popLight(light, cancelled)
			if cancelled then
				Common.sound("CastFizzle", root.Position)
			end
		end,
	}
end

-- ===== the dash =====

local function afterImage(char: Model, el)
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 0.9 and p.Size.Magnitude < 8 then
			local ghost = Common.part({
				Size = p.Size,
				CFrame = p.CFrame,
				Color = el.Dark,
				Material = Enum.Material.SmoothPlastic,
				Transparency = 0.45,
			})
			Common.tween(ghost, 0.25, { Transparency = 1, Size = p.Size * 1.05 })
			Common.cleanup(ghost, 0.3)
		end
	end
end

function DarkFlameDash.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir: Vector3 = data.dir
	local look = Ground.find(root.Position, Vector3.yAxis, 6)
	local feet = if look then look.position else root.Position - Vector3.new(0, 3, 0)
	local mine = Kit.isMine(char)
	local budget = Kit.budget.new(root.Position, mine)
	local lod = budget.lod
	local time = spell.DashTime or 0.3

	-- kick-off: a short violet star, a sheet of black fire blasted back, a thin ring over the floor
	Kit.starFlash(feet + Vector3.new(0, 0.8, 0), el.Primary, 4, 2, { core = el.Core, pop = false })
	Mesh.play("RingThin", {
		cf = Mesh.up(feet + Vector3.new(0, 0.1, 0), Vector3.yAxis),
		scale = Vector3.new(0.6, 3, 0.6),
		grow = Vector3.new(4, 0.2, 4),
		time = 0.3,
		hold = 0,
		color = el.Primary,
		alpha = { 0.2, 1 },
		dark = el.Dark,
	})
	local _, backAtt =
		Common.anchor(CFrame.lookAt(feet + Vector3.new(0, 0.8, 0), feet + Vector3.new(0, 1.1, 0) - dir), 3)
	DK.flipBurst(
		backAtt,
		DK.FLAME,
		6,
		DK.black(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(45, 20),
			Speed = NumberRange.new(14, 24),
			Drag = 4,
			Size = Common.nseq({ { 0, 1.8 }, { 1, 4 } }),
			Lifetime = NumberRange.new(0.3, 0.45),
		}),
		{ budget = budget }
	)
	DK.flipBurst(
		backAtt,
		DK.FLAME,
		4,
		DK.violet(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(50, 25),
			Speed = NumberRange.new(14, 24),
			Drag = 4,
			Size = Common.nseq({ { 0, 2.2 }, { 1, 4.6 } }),
			Lifetime = NumberRange.new(0.3, 0.45),
		}),
		{ budget = budget }
	)
	if look then
		DK.scorch(look.position, look.normal, 4, el, budget, 2)
	end
	Common.sound("DashCast", root)
	Common.sound("FlameCast", root)

	-- the flight: black fire streaming back off the whole body (see-through)
	local torso = (char:FindFirstChild("UpperTorso") or root) :: BasePart
	local wrap = Common.part({ Size = Vector3.new(2, 4.5, 1.4), CFrame = root.CFrame, Transparency = 1 })
	Common.cleanup(wrap, time + 2)
	local list: { ParticleEmitter } = {}
	table.insert(
		list,
		Common.emitter(
			wrap,
			DK.violet(el, {
				Shape = Enum.ParticleEmitterShape.Box,
				EmissionDirection = Enum.NormalId.Top,
				Rate = 70 * math.max(lod, 0.5),
				Speed = NumberRange.new(1, 3),
				Acceleration = Vector3.new(0, 6, 0),
				Size = Common.nseq({ { 0, 2 }, { 1, 0.5 } }),
				Transparency = Common.nseq({ { 0, 0.3 }, { 0.7, 0.45 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.25, 0.4),
			})
		)
	)
	table.insert(
		list,
		Common.emitter(
			wrap,
			DK.black(el, {
				Shape = Enum.ParticleEmitterShape.Box,
				EmissionDirection = Enum.NormalId.Top,
				Rate = 60 * math.max(lod, 0.5),
				Speed = NumberRange.new(1, 3),
				Acceleration = Vector3.new(0, 6, 0),
				Size = Common.nseq({ { 0, 1.5 }, { 1, 0.4 } }),
				Transparency = Common.nseq({ { 0, 0.25 }, { 0.7, 0.4 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.25, 0.4),
				ZOffset = 0.3,
			})
		)
	)
	table.insert(
		list,
		Common.emitter(
			wrap,
			DK.streaks(Common.seq(el.Core, el.Secondary, el.Primary), {
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = 40 * lod,
				Speed = NumberRange.new(2, 6),
				SpreadAngle = Vector2.new(180, 180),
				Drag = 2,
				Lifetime = NumberRange.new(0.2, 0.35),
			})
		)
	)
	budget:take("emitters", #list)
	local t0 = os.clock()
	local nextGhost, nextScorch = 0, 0
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > time + 0.05 or not root.Parent then
			conn:Disconnect()
			for _, e in ipairs(list) do
				e.Enabled = false
			end
			DarkFlameDash.stop(root.Position, el, mine)
			return
		end
		wrap.CFrame = torso.CFrame * CFrame.new(0, -0.6, 0)
		if t >= nextGhost and lod >= 0.5 then
			nextGhost = t + 0.07
			afterImage(char, el)
		end
		if t >= nextScorch then
			nextScorch = t + 0.06
			local g = Ground.find(root.Position, Vector3.yAxis, 6)
			if g then
				Ground.scorch(g.position, g.normal, 2.4, 1.8, 0.5)
			end
		end
	end)
end

-- the stop: the fire falls off the body
function DarkFlameDash.stop(at: Vector3, el, mine: boolean)
	local look = Ground.find(at, Vector3.yAxis, 6)
	local p = if look then look.position else at - Vector3.new(0, 3, 0)
	local n = if look then look.normal else Vector3.yAxis
	local budget = Kit.budget.new(p, mine)
	DK.burst(p, n, el, budget, { size = 0.6, star = false })
	Common.sound("BodyLand", at)
end

-- ===== the burning line (DashTrail) =====

function DarkFlameDash.trail(data)
	local el = Common.element(data.spell)
	local a: Vector3, b: Vector3 = data.from, data.to
	local time: number = data.time or 3
	local width: number = data.width or 5
	local along = b - a
	local len = along.Magnitude
	if len < 1 then
		return
	end
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new(a:Lerp(b, 0.5), mine)
	local cf = CFrame.lookAt(a:Lerp(b, 0.5) + Vector3.new(0, 0.4, 0), b + Vector3.new(0, 0.4, 0))
	local holder = Common.part({ Size = Vector3.new(width * 0.6, 0.4, len), CFrame = cf, Transparency = 1 })
	Common.cleanup(holder, time + 2)
	local fire = DK.burnOn(holder, el, { size = 1.5, rate = len * 1.5, lod = budget.lod })
	budget:take("emitters", #fire.emitters)
	-- violet cracks along the line, cooling to black at the end
	local marks = math.clamp(math.floor(len / 5), 2, 7)
	for i = 1, marks do
		local p = a:Lerp(b, (i - 0.5) / marks)
		DK.mark(p, Vector3.yAxis, width * 0.8, { el = el, coolTime = time + 0.5, dark = el.Dark })
	end
	Kit.floorLight(a:Lerp(b, 0.5), el.Light, math.min(len * 0.6, 18), 1.1, time, { budget = budget })
	Common.sound("FlameCast", a:Lerp(b, 0.5))
	task.delay(time * 0.8, function()
		fire.scale(0.6)
	end)
	task.delay(time, function()
		fire.stop()
	end)
end

-- ===== a struck body =====

function DarkFlameDash.hit(point: Vector3, el, data)
	DK.hit(point, el, data)
end

return DarkFlameDash
