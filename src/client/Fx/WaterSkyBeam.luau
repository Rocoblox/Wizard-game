-- Sky Waterfall look (Epic batch 8, Water + Sky Beam = Beam + Water + Rain; Source "RightHand", pose "SkyBeam"). "Call
-- down a waterfall from the sky and steer it. It leaves puddles that keep you soaked." Server: Forms/SkyBeam +
-- option Crater (a puddle every Crater.Radius*1.2 studs of its path). Look: the Sky Beam in Water colours, water
-- crashing and spraying out at its foot, a puddle and a splash wherever a Crater starts.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local SkyBeam = require(script.Parent.SkyBeam)
local Water = require(script.Parent.Water)
local WaterEpic = require(script.Parent.WaterEpic)

local WaterSkyBeam = {}
WaterSkyBeam.OwnSteps = true

local last: { [string]: Vector3 } = {}
local feet: { [string]: { holder: BasePart, fx: { ParticleEmitter } } } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

WaterSkyBeam.charge = SkyBeam.charge

function WaterSkyBeam.warn(data)
	SkyBeam.warn(data)
	last[key(data)] = nil
end

local function footSpray(data, p: Vector3, el)
	local f = feet[key(data)]
	if not f then
		local lod = Kit.budget.lod(p, Kit.isMine(data.caster))
		local holder = Common.part({ Size = Vector3.new(4, 0.2, 4), Transparency = 1, CFrame = CFrame.new(p) })
		f = {
			holder = holder,
			fx = {
				Common.emitter(holder, {
					Texture = Common.Tex.Specs,
					Shape = Enum.ParticleEmitterShape.Box,
					Color = Common.seq(el.Core, el.Secondary),
					LightEmission = 0.3,
					EmissionDirection = Enum.NormalId.Top,
					Size = Common.nseq({ { 0, 0.4 }, { 1, 0.25 } }),
					Speed = NumberRange.new(10, 18),
					SpreadAngle = Vector2.new(60, 60),
					Acceleration = Vector3.new(0, -60, 0),
					Lifetime = NumberRange.new(0.4, 0.7),
					Rate = 60 * lod + 15,
				}),
				Common.emitter(holder, {
					Texture = Common.Tex.Smoke,
					Shape = Enum.ParticleEmitterShape.Box,
					Color = ColorSequence.new(Water.colors(el).mist),
					LightEmission = 0.2,
					Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
					EmissionDirection = Enum.NormalId.Top,
					Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
					Speed = NumberRange.new(2, 5),
					Lifetime = NumberRange.new(0.6, 1),
					Rate = 20 * lod + 6,
				}),
			},
		}
		feet[key(data)] = f
	end
	local ff = f :: { holder: BasePart, fx: { ParticleEmitter } }
	ff.holder.CFrame = CFrame.new(p + Vector3.new(0, 0.4, 0))
end

function WaterSkyBeam.move(data)
	SkyBeam.move(data)
	local el, spell = Common.element(data.spell)
	local p: Vector3? = data.point
	if typeof(p) ~= "Vector3" then
		return
	end
	local spot, n = WaterEpic.ground(p + Vector3.new(0, 1, 0))
	footSpray(data, spot, el)
	local c = spell.Crater
	if not c then
		return
	end
	local prev = last[key(data)]
	if not prev or (Vector3.new(spot.X - prev.X, 0, spot.Z - prev.Z)).Magnitude >= c.Radius * 1.2 then
		last[key(data)] = spot
		WaterEpic.patch(spot, el, c)
		WaterEpic.burst(spot, n, el, 0.6, Kit.budget.new(spot, Kit.isMine(data.caster)))
	end
end

function WaterSkyBeam.stop(data)
	SkyBeam.stop(data)
	last[key(data)] = nil
	local f = feet[key(data)]
	feet[key(data)] = nil
	if f then
		for _, e in ipairs(f.fx) do
			e.Enabled = false
		end
		Common.cleanup(f.holder, 1.2)
	end
end

WaterSkyBeam.hit = WaterEpic.hit

return WaterSkyBeam
