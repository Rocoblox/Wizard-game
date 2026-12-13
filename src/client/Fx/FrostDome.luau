-- Ice Dome look (Epic batch 5, Frost + Dome = Frost + Orb + Wall; Source "Chest", pose "Dome"). "Surround yourself
-- with a dome of ice that stops spells. The ground around it freezes and slows anyone close." Server: Forms/Dome +
-- option Crater (follows the caster). Look: the Dome in frost colours with glints sparkling over it, frost mist
-- rolling off its foot and a frozen ring on the ground, all following the caster.

local Common = require(script.Parent.Common)
local Dome = require(script.Parent.Dome)
local Frost = require(script.Parent.Frost)
local FrostEpic = require(script.Parent.FrostEpic)
local Kit = require(script.Parent.Kit)

local FrostDome = {}
FrostDome.OwnSteps = true

local domes: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

FrostDome.charge = Dome.charge
FrostDome.stop = Dome.stop

function FrostDome.up(data)
	Dome.up(data)
	local el = Common.element(data.spell)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local radius: number = data.radius or 7
	local time: number = data.time or 2.5
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local shell = Common.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * radius * 2, Transparency = 1 })
	local foot = Common.part({ Size = Vector3.new(radius * 2.2, 0.2, radius * 2.2), Transparency = 1 })
	local fx = {
		Common.emitter(
			shell,
			Frost.glitterProps({
				Shape = Enum.ParticleEmitterShape.Sphere,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
				Rate = 40 * lod + 10,
				Speed = NumberRange.new(0, 0.5),
			})
		),
		Common.emitter(
			foot,
			Frost.mist({
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = 20 * lod + 6,
				EmissionDirection = Enum.NormalId.Top,
				Speed = NumberRange.new(0.3, 1.2),
				Size = Common.nseq({ { 0, 2 }, { 1, 4.5 } }),
				Transparency = Common.nseq({ { 0, 0.5 }, { 0.6, 0.7 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.8, 1.2),
			})
		),
	}
	local feet0, n0 = Frost.groundUnder(root.Position, char)
	Frost.frostSheet(feet0, n0, radius * 2.6, time + 1, el)
	local done = false
	local function stop()
		if done then
			return
		end
		done = true
		for _, e in ipairs(fx) do
			e.Enabled = false
		end
		Common.cleanup(shell, 1.2)
		Common.cleanup(foot, 1.2)
	end
	domes[key(data)] = stop
	Kit.every(function(_dt, t)
		if done or t > time + 1 or not root.Parent then
			stop()
			return false
		end
		shell.CFrame = CFrame.new(root.Position)
		local feet = Frost.groundUnder(root.Position, char)
		foot.CFrame = CFrame.new(feet + Vector3.new(0, 0.3, 0))
		return true
	end)
end

function FrostDome.down(data)
	Dome.down(data)
	local stop = domes[key(data)]
	domes[key(data)] = nil
	if stop then
		stop()
	end
end

FrostDome.hit = FrostEpic.hit

return FrostDome
