-- Shared pieces for the Frost Epics (batch 4 on) so each spell's module stays short. Not a spell look itself.
-- Frost's look language comes from Fx/Frost.luau (clear cyan ice, near-white edges, frost mist, glints).
--   FrostEpic.shotMaker(el, size)   a `make` for TechniqueFx.flyShots: a small spinning icicle (white core, cyan
--                                   shell, frost trail) that breaks into ice chips where it stops
--   FrostEpic.patch(at, el, c)      a frozen patch on the ground for a Crater option's life (c = spell.Crater)
--   FrostEpic.burst(at, normal, el, size, budget?)  an ice burst: star, chunks of ice, frost mist, frost on the ground
--   FrostEpic.onBody(model, time, el, size?)  frost mist, flakes and glints clinging to a body for `time` s;
--                                   returns stop()
--   FrostEpic.flash(victims, el)    the ice hit flash on every body the server says was hit
--   FrostEpic.hit(point, el, data)  the usual frost body hit (for a module's hit())

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)

local FrostEpic = {}

function FrostEpic.shotMaker(el, size: number?)
	local r = size or 0.5
	return function(from: Vector3, dir: Vector3, _i: number, budget)
		local core = Common.part({
			Size = Vector3.new(r * 0.7, r * 0.7, r * 2.6),
			CFrame = CFrame.lookAt(from, from + dir),
			Color = Frost.EDGE,
			Material = Enum.Material.Neon,
		})
		Common.part({
			Size = Vector3.new(r * 1.2, r * 1.2, r * 3.2),
			CFrame = core.CFrame,
			Color = Frost.ICE,
			Material = Enum.Material.Glass,
			Transparency = 0.35,
			Parent = core,
		})
		local tr = Frost.trail(core, r * 1.2, 0.18, 0.2)
		local glint = Common.emitter(
			core,
			Frost.glitterProps({ Rate = if budget.lod >= 0.5 then 18 else 8, Lifetime = NumberRange.new(0.2, 0.35) })
		)
		local spin = 0
		local shot = {}
		function shot.place(_self, pos: Vector3, d: Vector3, dt: number)
			spin += dt * 12
			core.CFrame = CFrame.lookAt(pos, pos + d) * CFrame.Angles(0, 0, spin)
			for _, c in ipairs(core:GetChildren()) do
				if c:IsA("BasePart") then
					c.CFrame = core.CFrame
				end
			end
		end
		function shot.stop(_self, pos: Vector3, normal: Vector3, body, outcome, b)
			glint.Enabled = false
			tr.Enabled = false
			core.Transparency = 1
			for _, c in ipairs(core:GetChildren()) do
				if c:IsA("BasePart") then
					c.Transparency = 1
				end
			end
			Common.cleanup(core, 0.4)
			Frost.puff(pos, 1, 1.2, b)
			if outcome == "fizzle" then
				return
			end
			Kit.starFlash(pos, Frost.EDGE, 2.5, 2, { pop = false })
			local _, att = Common.anchor(CFrame.lookAt(pos, pos + normal), 1.2)
			Frost.chips(att, 6)
			if body then
				Kit.hitOverlay(body, el.Primary)
			end
		end
		return shot
	end
end

function FrostEpic.patch(at: Vector3, el, c)
	local feet, n = Frost.groundUnder(at + Vector3.new(0, 1, 0))
	Frost.frostSheet(feet, n, c.Radius * 2.3, c.Duration + 1, el)
	Kit.groundMark("frost", feet, n, c.Radius * 2, { el = el, life = c.Duration + 1 })
	local holder = Common.part({
		Size = Vector3.new(c.Radius * 1.5, 0.2, c.Radius * 1.5),
		Transparency = 1,
		CFrame = CFrame.new(feet + n * 0.3),
	})
	local mist = Common.emitter(
		holder,
		Frost.mist({
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = 8,
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(0.3, 1),
			Size = Common.nseq({ { 0, 2 }, { 1, 4 } }),
			Transparency = Common.nseq({ { 0, 0.6 }, { 0.5, 0.75 }, { 1, 1 } }),
			Lifetime = NumberRange.new(1, 1.5),
		})
	)
	local glint = Common.emitter(
		holder,
		Frost.glitterProps({ Shape = Enum.ParticleEmitterShape.Box, Rate = 10, Speed = NumberRange.new(0.3, 1) })
	)
	task.delay(c.Duration, function()
		mist.Enabled = false
		glint.Enabled = false
		Common.cleanup(holder, 1.6)
	end)
end

function FrostEpic.burst(at: Vector3, normal: Vector3, el, size: number, budget)
	Kit.starFlash(at + normal * 0.5, Frost.EDGE, 4 * size, 3)
	Frost.groundFlash(at, normal, 6 * size)
	Frost.shatter(at + normal * 0.6, normal, math.floor(5 * size + 0.5), 0.8 * size)
	Frost.puff(at + normal, math.floor(3 * size + 0.5), 2.5 * size, budget)
	Frost.streaks(at + normal * 0.5, math.floor(8 * size), { el = el, budget = budget })
	Frost.frostSheet(at, normal, 9 * size, 2.5, el)
end

function FrostEpic.onBody(model: Instance?, time: number, el, size: number?): () -> ()
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return function() end
	end
	local s = size or 1
	local att = Instance.new("Attachment")
	att.Parent = root
	local fx = {
		Common.emitter(
			att,
			Frost.mist({
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = 18 * s,
				Speed = NumberRange.new(0.3, 1.2),
				Size = Common.nseq({ { 0, 1.5 * s }, { 1, 3 * s } }),
				Lifetime = NumberRange.new(0.5, 0.8),
			})
		),
		Common.emitter(att, Frost.glitterProps({ Rate = 14 * s, Speed = NumberRange.new(0.5, 2) })),
	}
	Kit.hitOverlay(model :: Model, el.Primary, time)
	local done = false
	local function stop()
		if done then
			return
		end
		done = true
		for _, e in ipairs(fx) do
			e.Enabled = false
		end
		task.delay(1.2, function()
			att:Destroy()
		end)
	end
	task.delay(time, stop)
	return stop
end

function FrostEpic.flash(victims: any, el)
	if type(victims) ~= "table" then
		return
	end
	for _, v in ipairs(victims) do
		if typeof(v) == "Instance" and v:IsA("Model") then
			Kit.hitOverlay(v, el.Primary)
		end
	end
end

function FrostEpic.hit(point: Vector3, el, data)
	Kit.hitOverlay(data and data.victim, el.Primary)
	Kit.starFlash(point, Frost.EDGE, 3, 2, { pop = false })
end

return FrostEpic
