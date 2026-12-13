-- Root look (the Rare "Root" status, Wizard Combo Spells §2: "feet stuck, can still cast"; server
-- StatusService rootFeet, SpellFx "Status" "Root" -> ElementFx.status -> Root.apply). Phase E Rare, owned by the
-- Earth / Water / Shadow / Light Reactions group (first used by Sinkhole); any spell that roots reuses it.
--
-- In plain words: the ground grabs the feet. On frame one a small dark star at each foot and broken stone plates
-- (kit rocks, in the colour of the ground under the body) snap up round both ankles, leaning in like jaws; a
-- glow in the element colour sits in the cracks between them (Sinkhole: cold violet), grit trickles off, and a
-- dark stain lies under the feet. When the root ends the plates crumble away one by one (Kit.removeInOrder).
-- If the body is moved away meanwhile (a knock-back), the plates crumble at once.
--
-- Root.apply(victim, time, el?)   el: an element palette for the glow (default Config Elements.Sinkhole).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local Root = {}

local ROCKS = { "Rock1", "Rock2", "Rock3", "Rock4" }
local active: { [Model]: { untilT: number } } = setmetatable({}, { __mode = "k" }) :: any

-- stone plates leaning in round one foot; returns the parts
local function jaws(foot: Vector3, look, n: number): { BasePart }
	local out = {}
	local col = (look and look.color or Color3.fromRGB(90, 84, 78)):Lerp(Color3.fromRGB(30, 26, 26), 0.35)
	local mat = if look and look.material == Enum.Material.Grass then Enum.Material.Ground else Enum.Material.Slate
	local turn = math.random() * math.pi * 2
	for i = 1, n do
		local a = turn + (i / n) * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local size = Vector3.new(0.55, 1.1, 0.3) * (0.85 + math.random() * 0.35)
		local p = Mesh.clone(ROCKS[math.random(1, #ROCKS)], { Material = mat, Color = col })
			or Common.part({ Material = mat, Color = col })
		p.Size = size
		-- standing at the foot's edge, tipped in over the ankle
		local base = foot + dir * 0.55
		local stand = CFrame.lookAt(base, base - dir) * CFrame.Angles(math.rad(-25 - math.random() * 15), 0, 0)
		local up = stand * CFrame.new(0, size.Y * 0.35, 0)
		local down = stand * CFrame.new(0, -size.Y, 0)
		p.CFrame = down
		task.delay(0.01 * i, function()
			if p.Parent then
				Common.tween(p, 0.06, { CFrame = up }, Enum.EasingStyle.Back)
			end
		end)
		table.insert(out, p)
	end
	return out
end

function Root.apply(victim: Model, time: number, el: any?)
	local root = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or time <= 0 then
		return
	end
	local now = os.clock()
	local a = active[victim]
	if a then -- already held: just hold a little longer
		a.untilT = math.max(a.untilT, now + time)
		return
	end
	a = { untilT = now + time }
	active[victim] = a
	local e = el or Common.Config.Spells.Elements.Sinkhole
	local budget = Kit.budget.new(root.Position, Kit.isMine(nil, victim))
	local look = Ground.find(root.Position, Vector3.yAxis, 6)
	local floor = if look then look.position else root.Position - Vector3.new(0, 3, 0)
	local plates: { BasePart } = {}
	for _, name in ipairs({ "LeftFoot", "RightFoot" }) do
		local f = victim:FindFirstChild(name) :: BasePart?
		local at = if f and f:IsA("BasePart") then Vector3.new(f.Position.X, floor.Y, f.Position.Z) else floor
		Kit.starFlash(at + Vector3.yAxis * 0.4, e.Primary, 2.2, 2, { pop = false, streak = false })
		for _, p in ipairs(jaws(at, look, if budget.lod >= 0.5 then 4 else 3)) do
			table.insert(plates, p)
		end
	end
	-- the glow in the cracks under the feet, grit trickling, a dark stain
	local holder, att = Common.anchor(CFrame.lookAt(floor + Vector3.yAxis * 0.1, floor + Vector3.yAxis), time + 2)
	holder.Size = Vector3.new(2.5, 0.2, 2.5)
	local emitters: { ParticleEmitter } = {}
	if budget:take("emitters", 2) >= 2 then
		table.insert(
			emitters,
			Common.emitter(att, {
				Texture = Common.Tex.Glow,
				Color = Common.seq(e.Primary),
				Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
				EmissionDirection = Enum.NormalId.Front,
				Speed = NumberRange.new(0.01),
				Size = NumberSequence.new(3.2),
				Transparency = Common.nseq({ { 0, 0.55 }, { 1, 0.85 } }),
				Lifetime = NumberRange.new(0.12, 0.16),
				Rate = 24,
				LockedToPart = true,
			})
		)
		table.insert(
			emitters,
			Common.emitter(holder, {
				Texture = Common.Tex.Specs,
				Color = Common.seq(e.Dark:Lerp(Color3.fromRGB(120, 110, 100), 0.5)),
				LightEmission = 0,
				LightInfluence = 0.6,
				Size = Common.nseq({ { 0, 0.18 }, { 1, 0.1 } }),
				Speed = NumberRange.new(0.5, 2),
				SpreadAngle = Vector2.new(40, 40),
				EmissionDirection = Enum.NormalId.Top,
				Acceleration = Vector3.new(0, -30, 0),
				Lifetime = NumberRange.new(0.3, 0.5),
				Rate = 12 * budget.lod,
			})
		)
	end
	local stain = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.04, 3.4, 3.4),
		CFrame = CFrame.lookAt(floor + Vector3.yAxis * 0.03, floor + Vector3.yAxis) * CFrame.Angles(0, math.rad(90), 0),
		Color = e.Dark,
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.3,
	})
	Common.sound("PillarWarn", floor)
	local start = root.Position
	Kit.every(function()
		local moved = not root.Parent or (root.Position - start).Magnitude > 3
		if os.clock() < a.untilT and not moved then
			return true
		end
		active[victim] = nil
		for _, em in ipairs(emitters) do
			em.Enabled = false
		end
		Kit.removeInOrder(plates, 0.03, "stone", { el = e, budget = budget })
		Kit.fade(stain, 0.6)
		Common.cleanup(holder, 1)
		return false
	end)
end

return Root
