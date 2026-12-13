-- Shadow Step look (Shadow + Dash, Source "Feet", Phase E 2026-12-10; look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1, Shadow's palette in Fx/Void.luau). The caster sinks into their
-- own shadow and steps out of it further on, then stays unseen for a moment (server: Forms/Dash.luau step(): a
-- teleport forward, "VeiledUntil" set on the caster). Not a run or a slide (the other dashes): nothing travels
-- between the two spots except a thin seam of darkness along the ground.
--
-- In plain words, phase by phase:
--   charge   (pose "ShadowStep": crouched, arms crossed in front of the chest) the shadow under the feet deepens:
--            a small torn ring of void (Blender "VoidRift") opens under them and turns, navy smoke curls up the
--            legs, cold specks are drawn down into the pool.
--   sink     a cold 2-frame star at the feet; the body is left behind as an after-image of navy smoke (a puff from
--            every body part, drifting up and thinning) while the body itself vanishes; the rift at the start
--            closes; a thin seam of darkness opens along the ground from the start to the end spot and fades.
--   emerge   after DashTime: at the end spot a torn ring of void rips open, a cold star, a puff of smoke rising and
--            cold streaks; anyone in the path flashes the cold rim colour.
--   unseen   for Step.Invisible seconds after that the caster is hidden: on other screens fully invisible (body,
--            clothes, accessories, face), on their own screen a faint see-through ghost so they can still play.
--            When it ends a few dark wisps peel off them as they fade back in.
-- The caster's own screen draws the cast before the server's message (prediction), so the end spot is worked out
-- here the same way the server does (Dash.stepTarget: a spherecast that stops short of walls).
--
-- Interface: Fx/Dash.luau's Own (cast) and ShadowStep.charge for Fx/Charge.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Void = require(script.Parent.Void)
local Targets = require(game:GetService("ReplicatedStorage").Shared.Modules.Targets)

local ShadowStep = {}

local COLD = Void.COLD
local GHOST = 0.75 -- how see-through the caster is on their own screen while unseen
local FADE_IN = 0.2 -- seconds to fade back in

local veiled: { [Model]: number } = {} -- caster -> os.clock() when the local veil ends

local function feetOf(root: BasePart, ignore: Instance?): (Vector3, Vector3)
	local g = Kit.findGround(root.Position, Vector3.yAxis, 8, { ignore :: any })
	if g then
		return g.position, g.normal
	end
	return root.Position - Vector3.new(0, 3, 0), Vector3.yAxis
end

-- ===== charge: the shadow under the feet deepens =====

function ShadowStep.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local feet, normal = feetOf(root, char)
	local pool = Void.rift(feet, normal, 2.6, { life = windUp + 0.3, spin = 1.6, grow = { 0.3, 1 } })
	local holder = Common.part({ Size = Vector3.new(2, 0.2, 2), CFrame = CFrame.new(feet), Transparency = 1 })
	Common.cleanup(holder, windUp + 1.5)
	local curl = Common.emitter(
		holder,
		Void.smoke({
			Shape = Enum.ParticleEmitterShape.Box,
			Color = Common.seq(Void.DEEP, Void.MID),
			EmissionDirection = Enum.NormalId.Top,
			Size = Common.nseq({ { 0, 0.8 }, { 1, 1.8 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.4 }, { 1, 1 } }),
			Speed = NumberRange.new(2, 3.5),
			SpreadAngle = Vector2.new(10, 10),
			RotSpeed = NumberRange.new(-90, 90),
			Lifetime = NumberRange.new(0.4, 0.6),
			Rate = 24 * lod,
		})
	)
	local down = Instance.new("Attachment")
	down.Position = Vector3.new(0, 3, 0)
	down.Parent = holder
	local specks = Common.emitter(down, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.6 }, { 1, 1.6 } }),
		Color = Common.seq(COLD),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.07 }, { 1, 0.02 } }),
		Speed = NumberRange.new(9, 12),
		EmissionDirection = Enum.NormalId.Bottom,
		SpreadAngle = Vector2.new(30, 30),
		Lifetime = NumberRange.new(0.22),
		Rate = 20 * lod,
	})
	local done = false
	Kit.every(function()
		if done or not root.Parent then
			return false
		end
		local f = feetOf(root, char)
		holder.CFrame = CFrame.new(f)
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			done = true
			curl.Enabled = false
			specks.Enabled = false
			if pool and cancelled then
				pool:stop()
			end
			if cancelled then
				Common.sound("CastFizzle", feet)
			end
		end,
	}
end

-- ===== the veil: hiding the caster =====

local function setHidden(char: Model, amount: number)
	for _, d in ipairs(char:GetDescendants()) do
		if (d:IsA("BasePart") and d.Name ~= "HumanoidRootPart") or d:IsA("Decal") then
			(d :: any).LocalTransparencyModifier = amount
		end
	end
end

local function veil(char: Model, time: number, mine: boolean)
	local ends = os.clock() + time
	local had = veiled[char]
	veiled[char] = math.max(had or 0, ends)
	if had then
		return -- the running loop picks up the new end
	end
	local full = if mine then GHOST else 1
	Kit.every(function()
		local untilT = veiled[char]
		if not char.Parent or not untilT then
			veiled[char] = nil
			return false
		end
		-- the server's end time too (VeiledUntil), when it has arrived
		local attr = char:GetAttribute("VeiledUntil")
		local left = untilT - os.clock()
		if typeof(attr) == "number" then
			left = math.max(left, attr - workspace:GetServerTimeNow())
		end
		if left <= -FADE_IN then
			setHidden(char, 0)
			veiled[char] = nil
			return false
		end
		local k = if left > 0 then 1 else 1 + left / FADE_IN
		setHidden(char, full * k)
		return true
	end)
end

-- ===== the cast =====

-- the caster's own screen has no `to` yet: work it out like the server (Forms/Dash.luau stepTarget)
local function guessTo(root: BasePart, dir: Vector3, distance: number): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { Common.Folder }
	for _, m in ipairs(Targets.all()) do
		table.insert(ignore, m)
	end
	params.FilterDescendantsInstances = ignore
	local wall = workspace:Spherecast(root.Position, 1.4, dir * distance, params)
	local reach = if wall then math.max(wall.Distance - 0.5, 0) else distance
	return root.Position + dir * reach
end

local function afterImage(char: Model, budget)
	for _, d in ipairs(char:GetChildren()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			local n = budget:take("particles", 2)
			if n <= 0 then
				break
			end
			local _, att = Common.anchor(d.CFrame, 1.6)
			Common.burst(
				att,
				n,
				Void.smoke({
					Color = Common.seq(Void.MID, Void.EDGE),
					Size = Common.nseq({ { 0, math.max(d.Size.X, d.Size.Y) * 1.1 }, { 1, 2.4 } }),
					Transparency = Common.nseq({ { 0, 0.25 }, { 1, 1 } }),
					Speed = NumberRange.new(0.3, 1),
					SpreadAngle = Vector2.new(180, 180),
					Acceleration = Vector3.new(0, 2.5, 0),
					Lifetime = NumberRange.new(0.6, 0.9),
				})
			)
		end
	end
end

function ShadowStep.cast(data)
	local _, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir: Vector3 = data.dir
	local s = spell.Step or { Distance = 28, Invisible = 1.5 }
	local dashTime: number = spell.DashTime or 0.15
	local mine = Kit.isMine(char, nil)
	local budget = Kit.budget.new(root.Position, mine)
	local from: Vector3 = data.from or root.Position
	local to: Vector3 = data.to or guessTo(root, dir, s.Distance)
	local feet, normal = feetOf(root, char)

	-- sink: a star at the feet, the smoke after-image, the body vanishes, the start rift closes
	Kit.starFlash(feet + normal * 1, COLD, 6, 2)
	afterImage(char, budget)
	veil(char, dashTime + s.Invisible, mine)
	Void.rift(feet, normal, 3.2, { life = 0.45, spin = -2, grow = { 1, 0.3 } })
	Void.stain(feet, normal, 3, 1.5)
	Common.sound("DashCast", feet)

	-- the seam of darkness along the ground from start to end
	local toFeet = feetOf(root, char) + (to - from)
	local g = Kit.findGround(to, Vector3.yAxis, 8, { char })
	if g then
		toFeet = g.position
	end
	local mid = (feet + toFeet) / 2
	local len = (toFeet - feet).Magnitude
	if len > 1 then
		local seam = Common.part({
			Size = Vector3.new(0.5, 0.05, len),
			CFrame = CFrame.lookAt(mid + Vector3.yAxis * 0.06, toFeet + Vector3.yAxis * 0.06),
			Color = Void.DEEP,
			Material = Enum.Material.SmoothPlastic,
			Transparency = 0.25,
		})
		local thread = Common.part({
			Size = Vector3.new(0.08, 0.05, len),
			CFrame = CFrame.lookAt(mid + Vector3.yAxis * 0.09, toFeet + Vector3.yAxis * 0.09),
			Color = COLD,
			Transparency = 0.3,
		})
		task.delay(dashTime + 0.15, function()
			Kit.fade({ seam, thread }, 0.5, { thin = "X" })
		end)
	end

	-- emerge: a rift rips open at the end spot, a star, smoke rising, cold streaks
	task.delay(dashTime, function()
		Void.rift(toFeet, Vector3.yAxis, 3.4, { life = 0.6, spin = 2, grow = { 0.3, 1 } })
		Void.burst(toFeet + Vector3.yAxis * 1.2, { size = 1, normal = Vector3.yAxis, budget = budget })
		Kit.floorLight(toFeet, Void.VIOLET, 10, 1, 0.35, { budget = budget })
		Void.overlayAround((from + to) / 2, (to - from).Magnitude / 2 + (spell.HitRadius or 4), char)
	end)

	-- the end of the veil: a few dark wisps peel off as they fade back in
	task.delay(dashTime + s.Invisible, function()
		local r = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r then
			local _, att = Common.anchor(r.CFrame, 1.5)
			Common.burst(
				att,
				Kit.budget.count(5, budget.lod),
				Void.smoke({
					Color = Common.seq(Void.MID, Void.EDGE),
					Shape = Enum.ParticleEmitterShape.Box,
					Size = Common.nseq({ { 0, 1.2 }, { 1, 2.4 } }),
					Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
					Speed = NumberRange.new(0.5, 1.5),
					SpreadAngle = Vector2.new(180, 180),
					Acceleration = Vector3.new(0, 2, 0),
					Lifetime = NumberRange.new(0.5, 0.8),
				})
			)
		end
	end)
end

return ShadowStep
