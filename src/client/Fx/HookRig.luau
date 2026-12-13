-- Shared movement for the combo hooks (not their look): where the wand tip is, the shape of a rope or chain
-- between the tip and the head, and what the head does after it stops (holds on to whoever it caught while
-- they are pulled in, then whips back to the wand). Each hook module draws its own chain and head.

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)

local HookRig = {}

function HookRig.tip(entry): Vector3
	local tip = entry.caster and Common.castPoint(entry.caster, entry.spell)
	return tip or entry.origin
end

-- Two directions across the line a -> b (sideways and up), for waves and twists.
local function across(a: Vector3, b: Vector3): (Vector3, Vector3)
	local d = b - a
	local fwd = if d.Magnitude > 1e-3 then d.Unit else Vector3.zAxis
	local side = fwd:Cross(Vector3.yAxis)
	if side.Magnitude < 1e-3 then
		side = Vector3.xAxis
	end
	side = side.Unit
	return side, side:Cross(fwd).Unit
end

-- n + 1 points of a rope from a to b. amp = how far it swings out (0 at both ends), waves = how many half
-- waves fit along it, phase moves the waves along, twist > 0 makes it corkscrew (both sideways and up).
function HookRig.rope(a: Vector3, b: Vector3, n: number, amp: number, waves: number, phase: number, twist: number?)
	local side, up = across(a, b)
	local pts = table.create(n + 1)
	for i = 0, n do
		local k = i / n
		local env = math.sin(k * math.pi) * amp
		local w = k * math.pi * waves + phase
		pts[i + 1] = a:Lerp(b, k) + side * math.sin(w) * env + up * math.cos(w) * env * (twist or 0.3)
	end
	return pts
end

-- Frames for links laid along a -> b every `spacing` studs (chains, stone segments); a slight sag.
function HookRig.links(a: Vector3, b: Vector3, spacing: number, sag: number): { CFrame }
	local d = b - a
	local n = math.max(math.floor(d.Magnitude / spacing), 1)
	local out = table.create(n)
	for i = 1, n do
		local k = (i - 0.5) / n
		local p = a:Lerp(b, k) - Vector3.new(0, math.sin(k * math.pi) * sag, 0)
		table.insert(out, CFrame.lookAt(p, p + d))
	end
	return out
end

-- After the hook stops. draw(pos, facing) every frame; finish() once it is back at the wand.
function HookRig.stop(entry, data, draw: (Vector3, Vector3) -> (), finish: () -> ())
	local spell = Common.Config.Spells.List[data.spell]
	entry.victim = entry.victim or data.victim
	local start = os.clock()
	local hold = spell.Knockback.PushTime + 0.05
	local pos: Vector3 = data.point
	local ended = false
	local conn
	local function done()
		if not ended then
			ended = true
			conn:Disconnect()
			finish()
		end
	end
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		local tip = HookRig.tip(entry)
		local victim = entry.victim
		local vRoot = victim and victim:FindFirstChild("HumanoidRootPart") :: BasePart?
		if vRoot and t < hold then
			pos = vRoot.Position + (tip - vRoot.Position).Unit * 0.8
		else
			local back = if vRoot then t - hold else t
			local k = math.clamp(back / 0.2, 0, 1)
			pos = pos:Lerp(tip, k)
			if k >= 1 then
				done()
				return
			end
		end
		local facing = pos - tip
		draw(pos, if facing.Magnitude > 0.1 then facing.Unit else entry.dir)
	end)
	task.delay(hold + 1, done)
end

function HookRig.late(entry, data)
	if data.victim and not entry.victim then
		entry.victim = data.victim
	end
end

return HookRig
