-- Frozen Sky Beam look (Epic batch 6, Frost + Sky Beam = Beam + Frost + Rain; Source "RightHand", pose "SkyBeam").
-- "Call down a freezing beam from the sky and steer it. The ground it touches freezes and slows." Server:
-- Forms/SkyBeam + option Crater (a frozen patch every Crater.Radius*1.2 studs of its path). Look: the Sky Beam in
-- frost colours, frost mist boiling at its foot, a frozen patch with a small ice burst wherever a Crater starts.

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local FrostEpic = require(script.Parent.FrostEpic)
local Kit = require(script.Parent.Kit)
local SkyBeam = require(script.Parent.SkyBeam)

local FrostSkyBeam = {}
FrostSkyBeam.OwnSteps = true

local last: { [string]: Vector3 } = {}
local feet: { [string]: { holder: BasePart, fx: { ParticleEmitter } } } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

FrostSkyBeam.charge = SkyBeam.charge

function FrostSkyBeam.warn(data)
	SkyBeam.warn(data)
	last[key(data)] = nil
end

local function footMist(data, p: Vector3)
	local f = feet[key(data)]
	if not f then
		local lod = Kit.budget.lod(p, Kit.isMine(data.caster))
		local holder = Common.part({ Size = Vector3.new(5, 0.2, 5), Transparency = 1, CFrame = CFrame.new(p) })
		f = {
			holder = holder,
			fx = {
				Common.emitter(
					holder,
					Frost.mist({
						Shape = Enum.ParticleEmitterShape.Box,
						Rate = 30 * lod + 8,
						EmissionDirection = Enum.NormalId.Top,
						Speed = NumberRange.new(2, 5),
						Size = Common.nseq({ { 0, 2 }, { 1, 4.5 } }),
						Lifetime = NumberRange.new(0.5, 0.9),
					})
				),
				Common.emitter(holder, Frost.glitterProps({ Rate = 20 * lod + 5, Speed = NumberRange.new(3, 7) })),
			},
		}
		feet[key(data)] = f
	end
	local ff = f :: { holder: BasePart, fx: { ParticleEmitter } }
	ff.holder.CFrame = CFrame.new(p + Vector3.new(0, 0.4, 0))
end

function FrostSkyBeam.move(data)
	SkyBeam.move(data)
	local el, spell = Common.element(data.spell)
	local p: Vector3? = data.point
	if typeof(p) ~= "Vector3" then
		return
	end
	local spot, n = Frost.groundUnder(p + Vector3.new(0, 2, 0))
	footMist(data, spot)
	local c = spell.Crater
	if not c then
		return
	end
	local prev = last[key(data)]
	if not prev or (Vector3.new(spot.X - prev.X, 0, spot.Z - prev.Z)).Magnitude >= c.Radius * 1.2 then
		last[key(data)] = spot
		FrostEpic.patch(spot, el, c)
		FrostEpic.burst(spot, n, el, 0.6, Kit.budget.new(spot, Kit.isMine(data.caster)))
	end
end

function FrostSkyBeam.stop(data)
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

FrostSkyBeam.hit = FrostEpic.hit

return FrostSkyBeam
