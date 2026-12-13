-- Ice Comet look (Epic batch 4, Frost + Comet = Dash + Frost + Strike; Source "Feet", pose "Comet"). "Fly forward as
-- an ice comet and explode where you stop, leaving a frozen path that slows." Server: Forms/Dash with Comet (the
-- flight hits nobody; Forms/Comet blasts where it ends) + Trail (Kind Snow, Effect Slow: drawn here with
-- Blizzard Dash's snow lane). Look: the Comet in frost colours with frost mist and glints streaming off the body; the end is the Comet
-- blast plus an ice burst.

local BlizzardDash = require(script.Parent.BlizzardDash)
local Comet = require(script.Parent.Comet)
local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local FrostEpic = require(script.Parent.FrostEpic)
local Kit = require(script.Parent.Kit)

local FrostComet = {}
FrostComet.OwnSteps = true

FrostComet.charge = Comet.charge
FrostComet.trail = BlizzardDash.trail -- the frozen path: Blizzard's snow lane (Fx/Dash only draws a module's own trail)

function FrostComet.cast(data)
	Comet.cast(data)
	local _, spell = Common.element(data.spell)
	local char: Model? = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return
	end
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local att = Instance.new("Attachment")
	att.Parent = root
	local fx = {
		Common.emitter(
			att,
			Frost.mist({
				Rate = 40 * lod + 10,
				Speed = NumberRange.new(0.5, 2),
				Size = Common.nseq({ { 0, 2 }, { 1, 4.5 } }),
				Lifetime = NumberRange.new(0.5, 0.8),
			})
		),
		Common.emitter(att, Frost.glitterProps({ Rate = 30 * lod + 8, Speed = NumberRange.new(1, 4) })),
	}
	task.delay((spell.DashTime or 0.4) + 0.15, function()
		for _, e in ipairs(fx) do
			e.Enabled = false
		end
		task.delay(1.2, function()
			att:Destroy()
		end)
	end)
end

function FrostComet.blast(data)
	Comet.blast(data)
	local el = Common.element(data.spell)
	local at: Vector3 = data.ground or data.point
	FrostEpic.burst(at, data.normal or Vector3.yAxis, el, 1.4, Kit.budget.new(at, Kit.isMine(data.caster)))
	FrostEpic.flash(data.victims, el)
end

FrostComet.hit = FrostEpic.hit

return FrostComet
