-- Firebomb Run look (Epic batch 2, Fire + Bomber Run = Dash + Fire + Rain; Source "Feet", pose "BomberRun"). "Dash
-- forward while firebombs fall behind you. Each one explodes and leaves a small fire." Server: Forms/Dash with Bombs
-- (Forms/BomberRun) and Crater (each bomb's fire). Effect: Burn. Shape word: BOMBS.
-- The dash is the approved Blaze Dash; each bomb (SpellStep "drop"): its spot glows, a small molten shell (Fire
-- Mortar) streaks down trailing fire, then a fire pop and the little burning crater (Fire Mortar's crater).

local Common = require(script.Parent.Common)
local FR = require(script.Parent.FireReactions)
local BlazeDash = require(script.Parent.BlazeDash)
local FireMortar = require(script.Parent.FireMortar)
local Kit = require(script.Parent.Kit)

local FireBomberRun = {}
FireBomberRun.OwnSteps = true

FireBomberRun.charge = BlazeDash.charge
FireBomberRun.cast = BlazeDash.cast

function FireBomberRun.drop(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local dir: Vector3 = data.dir or Vector3.zAxis
	local fall: number = data.fall or 0.35
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local r = (spell.Bombs and spell.Bombs.Radius) or 4
	Kit.groundMark(
		"rune",
		point,
		Vector3.yAxis,
		r * 1.5,
		{ el = el, color = el.Primary, core = el.Secondary, life = fall + 0.1 }
	)
	local from = point + Vector3.new(0, 16, 0) - dir * 3
	local shell = FireMortar.makeShell(from, el, 0.55)
	local holder = Common.anchor(CFrame.new(from), fall + 1.5)
	local fire = Common.emitter(
		holder,
		FR.flame({
			Color = Common.seq(el.Core, el.Secondary, el.Primary),
			Rate = 40,
			Speed = NumberRange.new(1, 2),
			Size = Common.nseq({ { 0, 1.4 }, { 1, 0.3 } }),
			Lifetime = NumberRange.new(0.15, 0.25),
		})
	)
	Kit.every(function(_dt, t)
		local k = math.clamp(t / fall, 0, 1)
		local pos = from:Lerp(point + Vector3.new(0, 0.5, 0), k * k)
		shell.place(CFrame.new(pos) * CFrame.Angles(t * 8, t * 5, 0))
		holder.CFrame = CFrame.new(pos)
		if k >= 1 then
			shell.heart:Destroy()
			fire.Enabled = false
			Kit.impact(point, {
				el = el,
				size = 0.75,
				budget = budget,
				sparks = 16,
				embers = 6,
				smoke = budget.lod >= 0.5,
				shake = 0.1,
				sound = if (data.i or 1) % 2 == 1 then "OrbImpact" else nil,
			})
			FireMortar.crater(point, Vector3.yAxis, el, spell, budget)
			return false
		end
		return true
	end)
end

function FireBomberRun.hit(point: Vector3, el, data)
	FR.overlay(data and data.victim, el.Primary:Lerp(el.Secondary, 0.25))
	Kit.starFlash(point, el.Secondary, 3, 2, { pop = false })
end

return FireBomberRun
