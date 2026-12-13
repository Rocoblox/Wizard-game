-- Stone Fist look (Earth + Hook, Source RightFist; Phase C reel look, Docs/VfxReference/PHASE_C_BRIEF.md).
--
--   charge   fists up in a guard, the right fist drawn back: stone chips tear off the floor and fly onto the
--            fist, a molten gold glow gathers in it, gold specks are pulled in, the fist trembles.
--   release  a gold star at the fist, a cone of dust, a thin ring snapping out round the punch.
--   flight   a carved stone fist (Blender "CarvedFist": separate blocks for palm, fingers, thumb and wrist) shoots
--            out with molten gold glowing in the seams between its blocks (FistCore), dragging an arm of rough
--            rocks with gold light between them; dust and grit shed along it.
--   grab     a hard star, the seams flare white-hot again, a dust burst, streak sparks, chips fly and bounce,
--            a short floor light, the caught body flashes gold, a heavy short jolt.
--   return   the arm hauls back to the fist, then crumbles: its rocks fall, bounce and sink into the ground, and
--            the fist breaks apart in a puff of dust.
-- Interface: Fx/Bolt.luau's look (muzzle / make / step / stop / impact / late) and Fx/Charge.luau (charge).

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local HookRig = require(script.Parent.HookRig)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local StoneFist = {}

local WHITE = Color3.new(1, 1, 1)
local MAX = 30 -- arm rocks
local SPACING = 1.6
local FIST = 4 -- studs long (reads at the showcase distance, ~25 studs)

type Arm = {
	segs: { BasePart },
	glows: { BasePart },
	fist: BasePart?,
	core: BasePart?,
	heat: any,
	turn: { CFrame },
}
local arms: { [BasePart]: Arm } = setmetatable({}, { __mode = "k" }) :: any

-- ===== charge: stone gathering on the fist =====

function StoneFist.charge(data, windUp: number)
	return Earth.handCharge(data, windUp) -- molten gold gathers in the fist, chips fly onto it
end

-- ===== release =====

function StoneFist.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 2)
	Kit.starFlash(origin, el.Primary, 5, 2)
	Kit.flipBurst(
		att,
		"DustBurst",
		Kit.budget.count(5, lod),
		Earth.dustProps({
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(30, 30),
			Speed = NumberRange.new(8, 16),
			Drag = 5,
			Size = Common.nseq({ { 0, 1.2 }, { 1, 3.2 } }),
			Transparency = Common.nseq({ { 0, 0.5 }, { 0.5, 0.7 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.75),
		}),
		{ lod = lod }
	)
	Mesh.play("RingThin", {
		cf = Mesh.up(origin, dir),
		scale = Vector3.new(0.7, 3, 0.7),
		grow = Vector3.new(2.6, 0.2, 2.6),
		time = 0.16,
		hold = 0,
		color = el.Secondary,
		alpha = { 0, 1 },
	})
	Common.sound("PillarRise", origin)
end

-- ===== flight =====

function StoneFist.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local cf = CFrame.lookAt(origin, origin + dir)
	local head = Common.part({ Size = Vector3.one * 0.4, CFrame = cf, Transparency = 1 })
	local arm: Arm = { segs = {}, glows = {}, turn = {} }
	-- the carved fist and its molten seams (knuckles along the LookVector)
	local mat, col = Earth.rockLook(Earth.ROCK_LOOK)
	local fist = Mesh.clone("CarvedFist", { Material = mat, Color = col, CFrame = cf })
		or Mesh.clone("StoneFist", { Material = mat, Color = col, CFrame = cf })
	if fist then
		fist.Size = fist.Size * (FIST / math.max(fist.Size.X, fist.Size.Y, fist.Size.Z))
		fist.CastShadow = true
		arm.fist = fist
		local core = Mesh.clone("FistCore", { Material = Enum.Material.Neon, Color = WHITE, CFrame = cf })
		if core and fist.Name == "CarvedFist" then
			core.Size = fist.Size
			arm.core = core
			arm.heat = Earth.cool({ core }, el, { follow = fist, time = 3.2, hold = 0.1 })
		elseif core then
			core:Destroy()
		end
	end
	local att = Instance.new("Attachment")
	att.Parent = head
	Common.emitter(
		att,
		Earth.dustProps({ -- dust shed off the fist
			Rate = 18 * math.max(lod, 0.5),
			SpreadAngle = Vector2.new(180, 180),
			Speed = NumberRange.new(0.5, 1.5),
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
			Transparency = Common.nseq({ { 0, 0.6 }, { 0.5, 0.75 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.7),
		})
	)
	-- the arm: rough rocks with a gold glow between every other pair, hidden until needed
	for i = 1, MAX do
		local s = 1.35 + math.random() * 0.45
		local seg = Mesh.clone(
			"Rock" .. math.random(1, 4),
			{ Material = mat, Color = col:Lerp(Color3.new(), math.random() * 0.2) }
		) or Common.part({ Material = mat, Color = col })
		seg.Size = seg.Size * (s / math.max(seg.Size.X, seg.Size.Y, seg.Size.Z))
		seg.Transparency = 1
		seg.CFrame = cf
		table.insert(arm.segs, seg)
		arm.turn[i] = CFrame.Angles(math.random() * 6.3, math.random() * 6.3, math.random() * 6.3)
		if i % 2 == 0 then
			local g = Common.part({
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * 0.75,
				CFrame = cf,
				Color = el.Secondary,
				Transparency = 1,
			})
			table.insert(arm.glows, g)
		end
		if i % 5 == 0 then
			local a = Instance.new("Attachment")
			a.Parent = seg
			Common.emitter(a, { -- grit falling off the arm
				Texture = Common.Tex.Specs,
				Color = Common.seq(Earth.SOIL),
				LightEmission = 0,
				LightInfluence = 1,
				Size = Common.nseq({ { 0, 0.16 }, { 1, 0.12 } }),
				Speed = NumberRange.new(0.5, 2),
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, -40, 0),
				Lifetime = NumberRange.new(0.4, 0.6),
				Rate = 10 * lod,
			})
		end
	end
	arms[head] = arm
	return head
end

local function draw(entry, pos: Vector3, facing: Vector3)
	local head = entry.core
	local cf = CFrame.lookAt(pos, pos + facing)
	head.CFrame = cf
	local arm = arms[head]
	if not arm then
		return
	end
	if arm.fist then
		arm.fist.CFrame = cf
	end
	local frames = HookRig.links(HookRig.tip(entry), pos - facing * FIST * 0.45, SPACING, 0)
	local t = os.clock()
	for i, seg in ipairs(arm.segs) do
		local f = frames[i]
		if f then
			seg.CFrame = f * arm.turn[i]
			seg.Transparency = 0
		else
			seg.Transparency = 1
		end
	end
	for j, g in ipairs(arm.glows) do
		local f = frames[j * 2]
		if f then
			g.CFrame = f
			g.Transparency = 0.1
			g.Color = entry.el.Secondary:Lerp(entry.el.Light, 0.5 + 0.5 * math.sin(t * 20 + j))
		else
			g.Transparency = 1
		end
	end
end

function StoneFist.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	draw(entry, pos, dir)
end

function StoneFist.stop(entry, data)
	HookRig.stop(entry, data, function(pos, facing)
		draw(entry, pos, facing)
	end, function()
		local arm = arms[entry.core]
		arms[entry.core] = nil
		if not arm then
			entry.core:Destroy()
			return
		end
		-- the arm crumbles: its rocks fall, bounce and sink; the glow between them goes out
		local dropped = 0
		for _, seg in ipairs(arm.segs) do
			for _, c in ipairs(seg:GetDescendants()) do
				if c:IsA("ParticleEmitter") then
					c.Enabled = false
				end
			end
			if seg.Transparency < 1 and dropped < 10 and math.random() < 0.7 then
				dropped += 1
				local vel = Vector3.new(math.random() - 0.5, 0.3 + math.random() * 0.5, math.random() - 0.5) * 10
				Earth.drop(seg, vel, { rest = 0.5 + math.random() * 0.5, sink = 0.4 })
			else
				seg:Destroy()
			end
		end
		for _, g in ipairs(arm.glows) do
			g:Destroy()
		end
		-- the fist breaks apart at the hand
		local at = entry.core.Position
		if arm.fist then
			arm.fist:Destroy()
		end
		if arm.core then
			arm.core:Destroy()
		end
		Earth.debris(at, Vector3.yAxis, 4, { size = { 0.5, 0.9 }, up = { 4, 10 }, speed = { 3, 7 }, rest = 0.6 })
		Kit.flipBurst(
			at,
			"DustBurst",
			3,
			Earth.dustProps({
				Size = Common.nseq({ { 0, 1.2 }, { 1, 3.2 } }),
				Speed = NumberRange.new(1, 3),
				Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.7, 1),
			}),
			{ lod = Kit.budget.lod(at) }
		)
		entry.core:Destroy()
	end)
end

function StoneFist.late(entry, data)
	HookRig.late(entry, data)
	if data.victim and not entry.overlaid then
		entry.overlaid = true
		Kit.hitOverlay(data.victim, entry.el.Secondary)
	end
end

-- ===== grab / impact =====

function StoneFist.impact(data, el, entry)
	if data.fizzle then
		return
	end
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	local _, att = Common.anchor(CFrame.lookAt(point, point + normal), 2.5)
	Kit.starFlash(point + normal * 0.5, el.Primary, 7, 3)
	Kit.floorLight(point, el.Light, 10, 1.8, 0.4, { budget = budget })
	local arm = entry and arms[entry.core]
	if arm and arm.heat then
		arm.heat.reheat(2.4) -- the seams flare white-hot again on the punch
	end
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		Kit.hitOverlay(data.victim, el.Secondary)
	end
	Kit.flipBurst(
		att,
		"DustBurst",
		6,
		Earth.dustProps({
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(70, 70),
			Speed = NumberRange.new(6, 12),
			Drag = 3,
			Size = Common.nseq({ { 0, 1.5 }, { 1, 4.2 } }),
			Transparency = Common.nseq({ { 0, 0.3 }, { 0.5, 0.6 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.8, 1.1),
		}),
		{ budget = budget }
	)
	task.delay(0.035, function()
		Kit.sparks(att, 22, {
			el = el,
			dir = normal,
			spread = 70,
			speed = { 35, 70 },
			life = { 0.15, 0.3 },
			gravity = 50,
			budget = budget,
		})
	end)
	task.delay(0.06, function()
		Earth.debris(point, if normal.Y > 0.5 then normal else Vector3.yAxis, 4, {
			size = { 0.35, 0.7 },
			up = { 10, 20 },
			speed = { 6, 12 },
			rest = 0.8,
			budget = budget,
		})
	end)
	Common.shake(0.4, 0.16, point, 35)
	Common.sound("BodyLand", point)
	Common.sound("HookGrab", point)
end

return StoneFist
