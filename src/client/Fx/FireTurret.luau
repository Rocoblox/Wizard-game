-- Flame Tower look (Epic batch 3, Fire + Turret = Fire + Strike + Wall; Source "Ground", pose "Turret"). "Raise a
-- tower with a burning eye that shoots fireballs at nearby enemies." Server: Forms/Turret. Effect: Burn. Shape: TOWER.
-- The tower is the Turret look in fire colours (Fx/Turret.luau: the spire rising out of the ground, the glowing eye
-- between its prongs, shattering at the end); on top: the eye burns as a ball of fire with smoke rising off it and
-- flames lick round the tower's foot. Each shot (SpellStep "shots") is a small fireball (FireEpic.shotMaker) with a
-- flash at the eye; each hit ("shotEnd") a little fire burst.

local Common = require(script.Parent.Common)
local FireEpic = require(script.Parent.FireEpic)
local Flame = require(script.Parent.Flame)
local FR = require(script.Parent.FireReactions)
local Kit = require(script.Parent.Kit)
local TechniqueFx = require(script.Parent.TechniqueFx)
local Turret = require(script.Parent.Turret)

local FireTurret = {}
FireTurret.OwnSteps = true

local SOOT = Color3.fromRGB(30, 24, 22)
local towers: { [string]: { BasePart } } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

FireTurret.charge = Turret.charge

function FireTurret.up(data)
	Turret.up(data)
	local el, spell = Common.element(data.spell)
	local base: Vector3 = data.base
	local normal: Vector3 = data.normal or Vector3.yAxis
	local life = (data.duration or spell.Duration) + 0.5
	local eye = base + normal * spell.Turret.Height
	local lod = Kit.budget.lod(base, Kit.isMine(data.caster))
	local eyeHolder = Common.part({ Size = Vector3.one * 1.2, Transparency = 1, CFrame = CFrame.new(eye) })
	Common.emitter(
		eyeHolder,
		Flame.fire({
			Color = Common.seq(el.Core, el.Secondary, el.Primary),
			Shape = Enum.ParticleEmitterShape.Sphere,
			Rate = 30,
			Speed = NumberRange.new(1, 3),
			Size = Common.nseq({ { 0, 2 }, { 1, 0.4 } }),
			Lifetime = NumberRange.new(0.25, 0.4),
			LightEmission = 0.6,
		})
	)
	Common.emitter(
		eyeHolder,
		FR.smoke(SOOT, {
			Rate = 5 * lod + 1,
			Speed = NumberRange.new(2, 4),
			Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
			Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(1, 1.5),
		})
	)
	local footHolder = Common.part({
		Size = Vector3.new(3.5, 0.2, 3.5),
		Transparency = 1,
		CFrame = CFrame.new(base + normal * 0.3),
	})
	Common.emitter(
		footHolder,
		Flame.fire({
			Color = Common.seq(el.Core, el.Secondary, el.Primary),
			Rate = 16 * lod + 4,
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(2, 4),
			Size = Common.nseq({ { 0, 1.6 }, { 1, 0.3 } }),
			Lifetime = NumberRange.new(0.4, 0.6),
			LightEmission = 0.5,
		})
	)
	Common.light(eyeHolder, el.Light, 14, 2)
	Kit.groundMark("magma", base, normal, 7, { el = el, coolTime = life })
	towers[key(data)] = { eyeHolder, footHolder }
	task.delay(life + 1, function()
		FireTurret.down({ caster = data.caster, seq = data.seq, spell = data.spell, quiet = true })
	end)
end

function FireTurret.down(data)
	local list = towers[key(data)]
	towers[key(data)] = nil
	if list then
		for _, p in ipairs(list) do
			for _, e in ipairs(p:GetChildren()) do
				if e:IsA("ParticleEmitter") then
					e.Enabled = false
				end
			end
			Common.cleanup(p, 1.2)
		end
	end
	if not data.quiet then
		Turret.down(data)
	end
end

function FireTurret.shots(data)
	local el, spell = Common.element(data.spell)
	local t = spell.Turret
	if type(data.list) == "table" and data.list[1] then
		Kit.starFlash(data.list[1].from, el.Secondary, 2.5, 2, { pop = false })
		Common.sound("FlameCast", data.list[1].from)
	end
	TechniqueFx.flyShots(
		data,
		{ speed = t.Speed, range = t.Range + 6, radius = 0.45, make = FireEpic.shotMaker(el, 0.5) }
	)
end

function FireTurret.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, el.Primary:Lerp(el.Secondary, 0.25))
end

FireTurret.hit = FireEpic.hit

return FireTurret
