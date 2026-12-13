-- Quake Beam look (Epic batch 7, Earth + Sky Beam = Beam + Earth + Rain; Source "RightHand", pose "SkyBeam"). "Call
-- down a shaking beam from the sky and steer it. The ground under it cracks and throws people up." Server:
-- Forms/SkyBeam (Effect Launch on each tick). Look: the Sky Beam in Earth colours, dust boiling at its foot and
-- grit spraying up; every few studs of its path a crack, a small rock burst and stone spikes.

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local EarthEpic = require(script.Parent.EarthEpic)
local Kit = require(script.Parent.Kit)
local SkyBeam = require(script.Parent.SkyBeam)

local EarthSkyBeam = {}
EarthSkyBeam.OwnSteps = true

local last: { [string]: Vector3 } = {}
local feet: { [string]: { holder: BasePart, fx: { ParticleEmitter } } } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

EarthSkyBeam.charge = SkyBeam.charge

function EarthSkyBeam.warn(data)
	SkyBeam.warn(data)
	last[key(data)] = nil
end

local function footDust(data, p: Vector3)
	local f = feet[key(data)]
	if not f then
		local lod = Kit.budget.lod(p, Kit.isMine(data.caster))
		local holder = Common.part({ Size = Vector3.new(5, 0.2, 5), Transparency = 1, CFrame = CFrame.new(p) })
		f = {
			holder = holder,
			fx = {
				Common.emitter(
					holder,
					Earth.dustProps({
						Shape = Enum.ParticleEmitterShape.Box,
						Rate = 28 * lod + 8,
						EmissionDirection = Enum.NormalId.Top,
						Speed = NumberRange.new(2, 6),
						Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
						Lifetime = NumberRange.new(0.6, 1),
					})
				),
				Common.emitter(holder, {
					Texture = Common.Tex.Specs,
					Color = Common.seq(Earth.SOIL, Earth.ROCK),
					LightEmission = 0,
					LightInfluence = 1,
					Size = Common.nseq({ { 0, 0.35 }, { 1, 0.25 } }),
					Speed = NumberRange.new(10, 18),
					SpreadAngle = Vector2.new(35, 35),
					EmissionDirection = Enum.NormalId.Top,
					Acceleration = Vector3.new(0, -70, 0),
					Lifetime = NumberRange.new(0.4, 0.7),
					Rate = 30 * lod + 6,
				}),
			},
		}
		feet[key(data)] = f
	end
	local ff = f :: { holder: BasePart, fx: { ParticleEmitter } }
	ff.holder.CFrame = CFrame.new(p + Vector3.new(0, 0.4, 0))
end

function EarthSkyBeam.move(data)
	SkyBeam.move(data)
	local el = Common.element(data.spell)
	local p: Vector3? = data.point
	if typeof(p) ~= "Vector3" then
		return
	end
	local g = Earth.ground(p + Vector3.new(0, 2, 0), 12)
	local spot: Vector3 = if g then g.position else p
	local n: Vector3 = if g then g.normal else Vector3.yAxis
	footDust(data, spot)
	local prev = last[key(data)]
	if not prev or (Vector3.new(spot.X - prev.X, 0, spot.Z - prev.Z)).Magnitude >= 5 then
		last[key(data)] = spot
		local budget = Kit.budget.new(spot, Kit.isMine(data.caster))
		EarthEpic.burst(spot, n, el, 0.6, budget)
		EarthEpic.spikes(spot, n, Vector3.zAxis, 3, 1, el, budget, 1)
	end
end

function EarthSkyBeam.stop(data)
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

EarthSkyBeam.hit = EarthEpic.hit

return EarthSkyBeam
