-- Frozen Leap look (Epic batch 4, Frost + Leap Slam = Frost + Push + Rain; Source "Ground", pose "LeapSlam"). "Leap
-- high and crash down in a burst of ice that sends a row of ice spikes racing ahead." Server: Forms/LeapSlam +
-- option Spikes (Forms/GlacierSpikes.row from the landing on along the leap's direction). Look: the Leap Slam in
-- frost colours with frost mist streaming off the body in the air; the landing adds a big ice burst; the spikes are
-- the approved Glacier spike row (Fx/GlacierKit.luau).

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local FrostEpic = require(script.Parent.FrostEpic)
local GlacierKit = require(script.Parent.GlacierKit)
local Kit = require(script.Parent.Kit)
local LeapSlam = require(script.Parent.LeapSlam)

local FrostLeapSlam = {}
FrostLeapSlam.OwnSteps = true

FrostLeapSlam.charge = LeapSlam.charge

function FrostLeapSlam.leap(data)
	LeapSlam.leap(data)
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
				Rate = 30 * lod + 8,
				Speed = NumberRange.new(0.5, 2),
				Size = Common.nseq({ { 0, 1.8 }, { 1, 4 } }),
				Lifetime = NumberRange.new(0.5, 0.8),
			})
		),
		Common.emitter(att, Frost.glitterProps({ Rate = 20 * lod + 6, Speed = NumberRange.new(1, 3) })),
	}
	task.delay(data.time or 0.8, function()
		for _, e in ipairs(fx) do
			e.Enabled = false
		end
		task.delay(1.2, function()
			att:Destroy()
		end)
	end)
end

function FrostLeapSlam.slam(data)
	LeapSlam.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	FrostEpic.burst(point, data.normal or Vector3.yAxis, el, 1.6, Kit.budget.new(point, Kit.isMine(data.caster)))
	FrostEpic.flash(data.victims, el)
end

FrostLeapSlam.spikes = GlacierKit.row

FrostLeapSlam.hit = FrostEpic.hit

return FrostLeapSlam
