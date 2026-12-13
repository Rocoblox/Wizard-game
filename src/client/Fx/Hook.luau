-- Arcane Hook look (Hook alone): a glowing three-pronged hook shoots out on a crackling chain of energy
-- tied to the wand. If it catches someone, the chain stays on them while they are dragged in, then snaps
-- back; if it misses, it whips back to the wand. Drawn for the "Bolt" form (Config Look = "Hook").

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Mesh = require(script.Parent.Mesh)
local ElementFx = require(script.Parent.ElementFx)

local Hook = {}

local function tipOf(entry): Vector3
	local tip = entry.caster and Common.castPoint(entry.caster, entry.spell)
	return tip or entry.origin
end

function Hook.muzzle(origin: Vector3, dir: Vector3, el, _data)
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1)
	Common.starFlash(att, el.Core, 3, 0.1)
	Common.sparks(att, 10, {
		Color = Common.seq(el.Core, el.Secondary),
		Speed = NumberRange.new(15, 30),
		Lifetime = NumberRange.new(0.1, 0.2),
		SpreadAngle = Vector2.new(30, 30),
		EmissionDirection = Enum.NormalId.Front,
	})
	Common.sound("HookCast", origin, el)
end

function Hook.make(origin: Vector3, dir: Vector3, el, data)
	local cf = CFrame.lookAt(origin, origin + dir)
	local head = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.8,
		CFrame = cf,
		Color = el.Core,
	})
	-- three prongs swept back from the tip
	for i = 1, 3 do
		local prong = Common.part({
			Size = Vector3.new(0.16, 0.16, 1.1),
			Color = el.Secondary,
			Parent = head,
		})
		prong.Name = "Prong" .. i
	end
	-- the chain: a thin hot line inside a wider glow, from the wand to the head
	local holder =
		Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(origin), Parent = head })
	holder.Name = "Holder"
	local a0 = Instance.new("Attachment")
	a0.Parent = holder
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, 0, 0.3)
	a1.Parent = head
	local function beam(width: number, color: ColorSequence, transparency: number)
		local b = Instance.new("Beam")
		b.Attachment0 = a0
		b.Attachment1 = a1
		b.Width0 = width
		b.Width1 = width
		b.FaceCamera = true
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Segments = 1
		b.Color = color
		b.Transparency = NumberSequence.new(transparency)
		b.Parent = head
		return b
	end
	beam(0.18, Common.seq(el.Core), 0)
	beam(0.7, Common.seq(el.Secondary, el.Primary), 0.55)
	local center = Instance.new("Attachment")
	center.Parent = head
	Common.emitter(center, {
		Texture = Common.Tex.Specs,
		Rate = 35,
		Color = Common.seq(el.Core, el.Secondary),
		Size = Common.nseq({ { 0, 0.2 }, { 1, 0 } }),
		Speed = NumberRange.new(2, 5),
		Lifetime = NumberRange.new(0.2, 0.35),
		SpreadAngle = Vector2.new(180, 180),
	})
	-- 3D: the real grappling claw (three hooked prongs, shaft and ring) instead of the ball and sticks.
	-- The kit's claws sit at its -Y end, so the mesh's -Y is turned to face the way the hook flies.
	if Mesh.has("HookHead") then
		head.Transparency = 1
		for i = 1, 3 do
			local prong = head:FindFirstChild("Prong" .. i) :: BasePart?
			if prong then
				prong.Transparency = 1
			end
		end
		Mesh.energy("HookHead", {
			follow = function()
				return if head.Parent and not head:GetAttribute("Gone")
					then head.CFrame * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.new(0, 0.4, 0)
					else nil
			end,
			scale = 1.3,
			time = 10,
			hold = 1,
			alpha = { 0, 0 },
			dark = false,
		}, el)
	end
	Common.light(head, el.Light, 8, 1.5)
	local _, spell = Common.element(data.spell)
	head:SetAttribute("Element", spell.Element) -- Hook.step draws the chain in this Element
	return head
end

local function place(entry, headPos: Vector3, facing: Vector3)
	local head = entry.core
	local cf = CFrame.lookAt(headPos, headPos + facing)
	head.CFrame = cf
	for i = 1, 3 do
		local prong = head:FindFirstChild("Prong" .. i) :: BasePart?
		if prong then
			local a = (i / 3) * math.pi * 2 + (entry.spin or 0)
			prong.CFrame = cf * CFrame.Angles(0, 0, a) * CFrame.new(0, 0.35, 0.25) * CFrame.Angles(math.rad(-35), 0, 0)
		end
	end
	local holder = head:FindFirstChild("Holder") :: BasePart?
	if holder then
		holder.CFrame = CFrame.new(tipOf(entry))
	end
end

function Hook.step(entry, pos: Vector3, dir: Vector3, dt: number)
	entry.origin = entry.origin or pos
	entry.spin = (entry.spin or 0) + dt * 10
	place(entry, pos, dir)
	entry.nextArc = (entry.nextArc or 0) - dt
	if entry.nextArc <= 0 then -- the chain crackles (Arcane), or shows its Element (flames, frost, dust...)
		entry.nextArc = 0.08
		local tip = tipOf(entry)
		local k = 0.2 + math.random() * 0.6
		local p = tip:Lerp(pos, k)
		if ElementFx.puff(p, entry.core:GetAttribute("Element") or "Arcane", entry.el) then
			entry.nextArc = 0.04
			return
		end
		Common.arc(
			p,
			p + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2,
			entry.el.Secondary,
			0.07,
			0.06,
			nil,
			3
		)
	end
end

-- The hook stops: it holds on to whoever it caught while they are pulled in, or whips back.
function Hook.stop(entry, data)
	local spell = Common.Config.Spells.List[data.spell]
	entry.victim = entry.victim or data.victim
	local head = entry.core
	local start = os.clock()
	local hold = spell.Knockback.PushTime + 0.05
	local pos: Vector3 = data.point
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		local tip = tipOf(entry)
		local victim = entry.victim
		local vRoot = victim and victim:FindFirstChild("HumanoidRootPart") :: BasePart?
		if vRoot and t < hold then
			pos = vRoot.Position + (tip - vRoot.Position).Unit * 0.8
		else
			-- whip back to the wand
			local back = if vRoot then t - hold else t
			local k = math.clamp(back / 0.2, 0, 1)
			pos = pos:Lerp(tip, k)
			if k >= 1 then
				conn:Disconnect()
				head:Destroy()
				return
			end
		end
		local facing = (pos - tip)
		place(entry, pos, if facing.Magnitude > 0.1 then facing.Unit else entry.dir)
	end)
	task.delay(hold + 1, function()
		if conn.Connected then
			conn:Disconnect()
			head:Destroy()
		end
	end)
end

function Hook.late(entry, data)
	if data.victim and not entry.victim then
		entry.victim = data.victim
	end
end

function Hook.impact(data, el, _entry)
	if data.fizzle then
		return
	end
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local _, att = Common.anchor(CFrame.lookAt(point, point + normal), 1.5)
	Common.starFlash(att, el.Core, 4, 0.1)
	Common.sharpRing(att, el.Secondary, el.Dark, 0.6, 5, 0.22)
	Common.sparks(att, 16, {
		Color = Common.seq(el.Core, el.Secondary),
		Speed = NumberRange.new(20, 40),
		Lifetime = NumberRange.new(0.15, 0.3),
		SpreadAngle = Vector2.new(70, 70),
		EmissionDirection = Enum.NormalId.Front,
	})
	Common.specks(att, 10, el.Core, el.Dark, { Speed = NumberRange.new(8, 18) })
	for _ = 1, 3 do
		local out = (CFrame.lookAt(point, point + normal) * CFrame.Angles(math.random() - 0.5, math.random() - 0.5, 0)).LookVector
		Common.arc(point, point + out * 3, el.Secondary, 0.1, 0.1, nil, 4)
	end
	Common.sound(if data.victim then "HookGrab" else "HookMiss", point, el)
end

return Hook
