-- Shared pieces for the Fire Epics (batch 3 on) so each spell's module stays short. Not a spell look itself.
--   FireEpic.shotMaker(el, size)   a `make` for TechniqueFx.flyShots: a small fireball (white-hot heart, orange
--                                  skin, a flame tail) that pops in a little fire burst where it stops
--   FireEpic.patch(at, el, c)      a burning patch on the ground for a Crater option's life (c = spell.Crater)
--   FireEpic.onBody(model, time, el, size?)  flames and embers clinging to a body (or the caster) for `time` s;
--                                  returns stop()
--   FireEpic.flash(victims, el)    the fire hit flash on every body the server says was hit
--   FireEpic.hit(point, el, data)  the usual fire body hit (for a module's hit())

local Common = require(script.Parent.Common)
local Flame = require(script.Parent.Flame)
local FR = require(script.Parent.FireReactions)
local Kit = require(script.Parent.Kit)

local FireEpic = {}

local function hot(el)
	return Common.seq(el.Core, el.Secondary, el.Primary)
end

function FireEpic.shotMaker(el, size: number?)
	local r = size or 0.5
	return function(from: Vector3, dir: Vector3, _i: number, budget)
		local core = Common.part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * r * 1.4,
			CFrame = CFrame.lookAt(from, from + dir),
			Color = el.Core,
		})
		Common.part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * r * 2.2,
			CFrame = core.CFrame,
			Color = el.Primary,
			Transparency = 0.45,
			Parent = core,
		})
		local tail = Common.emitter(
			core,
			Flame.fire({
				Color = hot(el),
				Rate = if budget.lod >= 0.5 then 45 else 20,
				Speed = NumberRange.new(0.5, 1.5),
				Size = Common.nseq({ { 0, r * 3 }, { 1, r * 0.6 } }),
				Lifetime = NumberRange.new(0.12, 0.2),
				LightEmission = 0.6,
			})
		)
		local shot = {}
		function shot.place(_self, pos: Vector3, d: Vector3, _dt: number)
			core.CFrame = CFrame.lookAt(pos, pos + d)
			for _, c in ipairs(core:GetChildren()) do
				if c:IsA("BasePart") then
					c.CFrame = core.CFrame
				end
			end
		end
		function shot.stop(_self, pos: Vector3, normal: Vector3, body, outcome, b)
			tail.Enabled = false
			core.Transparency = 1
			for _, c in ipairs(core:GetChildren()) do
				if c:IsA("BasePart") then
					c.Transparency = 1
				end
			end
			Common.cleanup(core, 0.4)
			if outcome == "fizzle" then
				Kit.flipBurst(
					pos,
					"FireBurstHD",
					1,
					FR.burst({ Size = Common.nseq({ { 0, 1 }, { 1, 0.4 } }) }),
					{ budget = b }
				)
				return
			end
			Kit.impact(pos, {
				el = el,
				normal = normal,
				size = 0.4,
				sparks = 8,
				embers = 3,
				smoke = false,
				ring = false,
				victim = body,
				budget = b,
			})
		end
		return shot
	end
end

function FireEpic.patch(at: Vector3, el, c)
	local feet, n = FR.ground(at + Vector3.new(0, 1, 0), 8)
	Kit.groundMark("magma", feet, n, c.Radius * 2, { el = el, coolTime = c.Duration })
	local holder = Common.part({
		Size = Vector3.new(c.Radius * 1.4, 0.2, c.Radius * 1.4),
		Transparency = 1,
		CFrame = CFrame.new(feet + n * 0.3),
	})
	local fire = Common.emitter(
		holder,
		Flame.fire({
			Color = hot(el),
			Rate = 14,
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(2, 4),
			Size = Common.nseq({ { 0, 1.6 }, { 1, 0.3 } }),
			Lifetime = NumberRange.new(0.4, 0.6),
			LightEmission = 0.5,
		})
	)
	task.delay(c.Duration, function()
		fire.Enabled = false
		Common.cleanup(holder, 1)
	end)
end

function FireEpic.onBody(model: Instance?, time: number, el, size: number?): () -> ()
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
			Flame.fire({
				Color = hot(el),
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = 30 * s,
				EmissionDirection = Enum.NormalId.Top,
				Speed = NumberRange.new(3, 6),
				Size = Common.nseq({ { 0, 2.2 * s }, { 1, 0.4 } }),
				Lifetime = NumberRange.new(0.25, 0.4),
				LightEmission = 0.6,
			})
		),
		Common.emitter(att, FR.embers(el, { Rate = 10 * s, Speed = NumberRange.new(3, 7) })),
	}
	local done = false
	local function stop()
		if done then
			return
		end
		done = true
		for _, e in ipairs(fx) do
			e.Enabled = false
		end
		task.delay(1, function()
			att:Destroy()
		end)
	end
	task.delay(time, stop)
	return stop
end

function FireEpic.flash(victims: any, el)
	if type(victims) ~= "table" then
		return
	end
	for _, v in ipairs(victims) do
		if typeof(v) == "Instance" and v:IsA("Model") then
			FR.overlay(v, el.Primary:Lerp(el.Secondary, 0.25))
		end
	end
end

function FireEpic.hit(point: Vector3, el, data)
	FR.overlay(data and data.victim, el.Primary:Lerp(el.Secondary, 0.25))
	Kit.starFlash(point, el.Secondary, 3, 2, { pop = false })
end

return FireEpic
