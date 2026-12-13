-- Glacier Dash look (Epic wave 3, Frost + Earth + Dash: "zip forward, hitting anyone in the path, made of Glacier";
-- Launch, Slow). Server: Forms/Dash.luau with option Spikes (Kind "trail", Forms/GlacierSpikes.luau): when he lands, a
-- row of glacier spikes bursts up along the path behind him, chasing him (SpellStep "spikes"). Epic waves brief
-- (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Glacier's palette and pieces (Fx/GlacierKit.luau), its own shape: the
-- caster skates forward on a sheet of ice that freezes under his feet, and the frozen path erupts in his WAKE.
-- Nothing bursts up on the caster: the row stops Spikes.StopShort studs before where he stops.
--
-- In plain words, phase by phase:
--   charge   (pose "GlacierDash": a low crouch, one foot back, the palms pushed down and back) frost creeps out over
--            the ground round the feet, a few stones and ice chips lift off the floor, cold mist sinks off the body.
--   kick-off a star at the feet, ice chips and dust kicked back, frost flashing out over the floor.
--   dash     the ground freezes under his feet as he goes (a frosted strip along the path), ice chips spray back off
--            his feet, a soft white trail and a thin cold mist left hanging (see-through), speed streaks.
--   wake     (the new behaviour) the frosted path trembles and a row of glacier spikes bursts up along it one cluster
--            after another from where he started, chasing him, leaning after him like a wake, rock and dirt thrown
--            up at every foot; whoever is still on the path is launched. It stands ~1 s, then bursts in order.
--   hit      ice chips and frost burst off the body; it flashes glacier blue (once a second).
--
-- Interface: charge(data, windUp) (Fx/Charge.luau OWN), cast(data) (Fx/Dash.luau OWN_NAMES), spikes(data)
-- (SpellStep), hit(point, el, data) (BodyHit via Fx/init.luau).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local GK = require(script.Parent.GlacierKit)

local GlacierDash = {}

-- ===== charge =====

function GlacierDash.charge(data, windUp: number)
	return GK.groundCharge(data, windUp, { radius = 4.5, floaters = 4 })
end

-- ===== the dash =====

function GlacierDash.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir: Vector3 = data.dir
	local feet, normal = Frost.groundUnder(root.Position, char)
	local budget = Kit.budget.new(root.Position, Kit.isMine(char, nil))
	local lod = budget.lod
	local time: number = spell.DashTime

	-- kick-off: a star, chips and dust kicked back, frost flashing out over the floor
	Kit.starFlash(feet + normal * 0.8, el.Core, 3.5, 2, { pop = false, streak = false })
	Frost.groundFlash(feet, normal, 5)
	local _, backAtt = Common.anchor(CFrame.lookAt(feet + normal * 0.6, feet + normal * 1.2 - dir), 2)
	Frost.chips(backAtt, Kit.budget.count(16, lod), {
		SpreadAngle = Vector2.new(25, 15),
		Speed = NumberRange.new(14, 24),
	})
	Kit.flipBurst(feet + normal * 0.4 - dir, "DustBurst", 1, {
		Color = ColorSequence.new(GK.DUST),
		Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
		Speed = NumberRange.new(3, 6),
		Lifetime = NumberRange.new(0.45, 0.6),
	}, { budget = budget })
	Common.sound("DashCast", root)
	Common.sound("ShardCast", root)

	-- the ride: chips spraying back off the feet, a soft white trail, a thin cold mist, speed streaks
	local legs = Instance.new("Attachment")
	legs.Position = Vector3.new(0, -2.4, 0.4)
	legs.CFrame = CFrame.lookAt(legs.Position, legs.Position + Vector3.new(0, 0.3, 1)) -- facing back (root space)
	legs.Parent = root
	local center = Instance.new("Attachment")
	center.Position = Vector3.new(0, -1, 0)
	center.Parent = root
	local list: { ParticleEmitter } = {}
	table.insert(
		list,
		Common.emitter(legs, {
			Texture = Common.Tex.Shard,
			Color = Common.seq(Frost.EDGE, Frost.ICE),
			LightEmission = 0.5,
			LightInfluence = 0.3,
			Rate = 60 * math.max(lod, 0.4),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(25, 12),
			Speed = NumberRange.new(10, 20),
			Acceleration = Vector3.new(0, -30, 0),
			Size = Common.nseq({ { 0, 0.45 }, { 1, 0.1 } }),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-300, 300),
			Lifetime = NumberRange.new(0.35, 0.6),
		})
	)
	table.insert(
		list,
		Common.emitter(
			center,
			Frost.mist({
				Rate = 16,
				LightEmission = 0.2,
				Speed = NumberRange.new(0.5, 1.5),
				Acceleration = Vector3.new(0, -1, 0),
				Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
				Transparency = Common.nseq({ { 0, 0.65 }, { 0.5, 0.8 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.7, 1),
			})
		)
	)
	budget:take("emitters", #list)
	local trailHolder = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(feet) })
	local trail = Frost.trail(trailHolder, 1.6, 0.35, 0.35)
	Frost.streaks(root.Position, 5, { dir = -dir, spread = 15, budget = budget })

	local t0 = os.clock()
	local nextFrost = 0
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if root.Parent then
			local g, gn = Frost.groundUnder(root.Position, char)
			trailHolder.CFrame = Mesh.up(g + gn * 0.3, gn) * CFrame.Angles(0, 0, math.pi / 2)
			if t >= nextFrost then -- the ground freezes under his feet
				nextFrost = t + 0.05
				Kit.groundMark("frost", g, gn, 4, { el = el, life = 2.6, budget = budget })
			end
		end
		if t > time + 0.05 or not root.Parent then
			conn:Disconnect()
			for _, e in ipairs(list) do
				e.Enabled = false
			end
			trail.Enabled = false
			Common.cleanup(trailHolder, 0.6)
			Common.cleanup(legs, 1.5)
			Common.cleanup(center, 1.5)
		end
	end)
end

-- ===== the wake: a row of spikes chasing him (Forms/GlacierSpikes.luau, SpellStep "spikes") =====

function GlacierDash.spikes(data)
	GK.row(data)
end

-- ===== a struck body =====

function GlacierDash.hit(point: Vector3, el, data)
	GK.hit(point, el, data)
end

return GlacierDash
