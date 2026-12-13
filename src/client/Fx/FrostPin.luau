-- Ice Wall Slam look (Epic batch 6, Frost + Pin = Frost + Hook + Wall; Source "RightHand", pose "Pin"). "Hook your
-- target with ice and slam them into a wall of ice. The ground there freezes and slows." Server: Forms/Bolt (Pin) +
-- option Crater. Look: the Pin's hook and wall in frost colours, ice crystals frozen along the wall's foot with mist
-- rolling off; the slam adds an ice burst and the frozen patch; the wall shatters into ice.

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local FrostEpic = require(script.Parent.FrostEpic)
local Kit = require(script.Parent.Kit)
local Pin = require(script.Parent.Pin)

local FrostPin = {}
FrostPin.OwnSteps = true

local walls: { [string]: { any } } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

FrostPin.charge = Pin.charge

function FrostPin.wall(data)
	Pin.wall(data)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local foot = cf * CFrame.new(0, -size.Y / 2, 0)
	local list = {}
	local n = math.max(3, math.floor(size.X / 1.6))
	for i = 1, n do
		local x = (i - 0.5) / n * size.X - size.X / 2
		local base = (foot * CFrame.new(x, 0, (math.random() - 0.5) * size.Z)).Position
		local lean = (cf.UpVector + cf.RightVector * (math.random() - 0.5) * 0.5).Unit
		local c =
			Frost.crystal("CrystalShardC", CFrame.lookAt(base, base + cf.LookVector, lean), 2 + math.random() * 2.5)
		if c then
			Frost.grow(c)
			table.insert(list, c)
		end
	end
	local lod = Kit.budget.lod(cf.Position, Kit.isMine(data.caster))
	local holder = Common.part({ Size = Vector3.new(size.X, 0.4, size.Z + 1), Transparency = 1, CFrame = foot })
	local mist = Common.emitter(
		holder,
		Frost.mist({
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = 18 * lod + 4,
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(0.5, 2),
			Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
			Lifetime = NumberRange.new(0.8, 1.2),
		})
	)
	walls[key(data)] = { list = list, holder = holder, mist = mist }
end

function FrostPin.slam(data)
	Pin.slam(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	FrostEpic.burst(point, Vector3.yAxis, el, 1, Kit.budget.new(point, Kit.isMine(data.caster)))
	if data.outcome == "hit" then
		FrostEpic.flash({ data.victim }, el)
	end
	local cf: CFrame? = data.cframe
	if cf and spell and spell.Crater then
		FrostEpic.patch(cf.Position + cf.LookVector * 2, el, spell.Crater)
	end
end

function FrostPin.shatter(data)
	Pin.shatter(data)
	local w = walls[key(data)]
	walls[key(data)] = nil
	if w then
		local el = Common.element(data.spell)
		w.mist.Enabled = false
		Common.cleanup(w.holder, 1.4)
		Frost.popInOrder(w.list, 0.02, el, Kit.budget.new(w.holder.Position, Kit.isMine(data.caster)))
	end
end

FrostPin.hit = FrostEpic.hit

return FrostPin
