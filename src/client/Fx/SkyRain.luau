-- Shared plumbing for the Element + Rain spells (Phase E, 2026-12-10): Meteor Shower, Hailstorm, Lightning Strikes,
-- Downdraft, Rockfall, Downpour. Only timing and placing live here; every spell draws its own look in its own
-- module (W-038). The landing spots and timing come from the server (server/Forms/Rain.luau: RainCast), so every
-- screen agrees:
--   warning   for `warning` seconds after the message the area is marked; then the first drop starts falling
--   drop i    starts falling at warning + (i - 1) * gap and lands `fall` seconds later (the server hits then)
--
-- SkyRain.begin(data) -> R   everything a rain look needs (colours, spell, ground, timing, a cast budget)
-- SkyRain.run(R, hooks)      calls hooks.form(i, at, R) during the warning (spread over its first `formShare`),
--                            hooks.fall(i, at, R) when drop i starts falling, hooks.land(i, at, g, R) when it lands
--                            (g = { position, normal, color, material } or a flat stand-in), hooks.finish(R) after the
--                            last landing
-- SkyRain.struck(R, at)      the bodies that drop's hit test would catch (look only: for the hit overlay)
-- SkyRain.edge(R, color, o)  the thin ring at the edge of the area (look rule 10), with a dark twin
-- SkyRain.deck(R, height, props, size)  a flat invisible box in the sky with an emitter on it (clouds, smoke)
-- SkyRain.skyCall(char, spellId, el, color, o)  the release: a thin needle shooting from the Source into the sky
-- SkyRain.slide(part, from, to, time, roll, onStep?)  move a part from -> to in `time` s, speeding up (k * k)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local SkyRain = {}

-- The ground under a point (skips bodies and effects); a flat stand-in when there is none.
function SkyRain.ground(at: Vector3, reach: number?)
	local g = Kit.findGround(at + Vector3.yAxis * 2, Vector3.yAxis, reach or 8)
	if g then
		return g
	end
	return {
		position = at,
		normal = Vector3.yAxis,
		color = Color3.fromRGB(110, 104, 98),
		material = Enum.Material.Slate,
	}
end

function SkyRain.begin(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local g = SkyRain.ground(point, 10)
	local drops: { Vector3 } = data.drops
	local R = {
		data = data,
		el = el,
		spell = spell,
		caster = data.caster,
		point = point,
		base = g.position,
		up = g.normal,
		look = g,
		r = spell.Radius,
		warning = data.warning :: number,
		drops = drops,
		gap = data.gap :: number,
		fall = data.fall :: number,
		mine = Kit.isMine(data.caster),
	}
	R.rainTime = #drops * R.gap + R.fall
	R.total = R.warning + R.rainTime
	R.budget = Kit.budget.new(point, R.mine) -- the cast's own budget (its one light, its sky layers)
	R.lod = R.budget.lod
	return R
end

-- A small budget for one landing (each drop is its own little hit; counts are kept modest per drop).
function SkyRain.dropBudget(R, at: Vector3)
	return Kit.budget.new(at, R.mine)
end

function SkyRain.run(R, hooks)
	local share = hooks.formShare or 0.5
	if hooks.form then
		for i, at in ipairs(R.drops) do
			task.delay((i - 1) / #R.drops * R.warning * share, hooks.form, i, at, R)
		end
	end
	for i, at in ipairs(R.drops) do
		local start = R.warning + (i - 1) * R.gap
		if hooks.fall then
			task.delay(start, hooks.fall, i, at, R)
		end
		if hooks.land then
			task.delay(start + R.fall, function()
				hooks.land(i, at, SkyRain.ground(at, 6), R)
			end)
		end
	end
	if hooks.finish then
		task.delay(R.total + 0.1, hooks.finish, R)
	end
end

-- Bodies the server's test for this drop would catch (same numbers as server/Forms/Rain.luau). Never the caster.
function SkyRain.struck(R, at: Vector3): { Model }
	local out = {}
	for _, victim in ipairs(Targets.all()) do
		local vr = victim ~= R.caster and Targets.root(victim)
		if vr then
			local o = vr.Position - at
			if Vector3.new(o.X, 0, o.Z).Magnitude <= R.spell.DropRadius and o.Y > -2 and o.Y < 7 then
				table.insert(out, victim)
			end
		end
	end
	return out
end

-- The thin ring round the area: full size on frame one (a 2-frame white flash), a faint flicker while it waits,
-- a dark twin just outside it so it reads on bright floors. o: life (default R.total + 0.2), alpha (0.2),
-- pulse (flicker amount, 0.06). Returns { stop() } (thins out and goes).
function SkyRain.edge(R, color: Color3, o: any?)
	o = o or {}
	local life = o.life or (R.total + 0.2)
	local parts = {}
	local function ring(c: Color3, radius: number, a: number, mat: Enum.Material?)
		local p = Mesh.clone("RingThin", { Material = mat or Enum.Material.Neon, Color = c, Transparency = a })
		if p then
			local s = radius / (p.Size.X / 2)
			p.Size = Vector3.new(p.Size.X * s, p.Size.Y * 2.5, p.Size.Z * s)
			p.CFrame = Mesh.up(R.base + R.up * 0.08, R.up)
			table.insert(parts, { part = p, a = a })
		end
		return p
	end
	local a0 = o.alpha or 0.2
	local main = ring(color, R.r, a0)
	ring(Color3.new(0, 0, 0):Lerp(R.el.Dark, 0.5), R.r * 1.04, 0.45, Enum.Material.SmoothPlastic)
	if main then
		main.Color = Color3.new(1, 1, 1)
		Kit.afterFrames(2, function()
			if main.Parent then
				main.Color = color
			end
		end)
	end
	local stopped = false
	Kit.every(function(_dt, t)
		if stopped or t > life then
			return false
		end
		for _, it in ipairs(parts) do
			if it.part.Parent then
				it.part.Transparency = it.a + math.sin(t * 17 + it.a * 10) * (o.pulse or 0.06)
			end
		end
		return true
	end)
	local handle = {}
	function handle.stop()
		if stopped then
			return
		end
		stopped = true
		local list = {}
		for _, it in ipairs(parts) do
			table.insert(list, it.part)
		end
		Kit.fade(list, 0.35)
	end
	task.delay(life, handle.stop)
	return handle
end

-- A flat invisible box `height` studs over the area (r * `size` across, default 2.4), with an emitter on it (Box
-- shape: particles come from the whole area). Returns the emitter and the box; the box is gone after the rain.
function SkyRain.deck(R, height: number, props, size: number?, life: number?)
	local s = R.r * (size or 2.4)
	local box = Common.part({
		Size = Vector3.new(s, 2, s),
		CFrame = CFrame.new(R.base + Vector3.new(0, height, 0)),
		Transparency = 1,
	})
	Common.cleanup(box, life or (R.total + 4))
	props.Shape = Enum.ParticleEmitterShape.Box
	local e = Common.emitter(box, props)
	return e, box
end

-- The release: a thin bright needle from the caster's Source straight up into the sky, with a 2-frame star.
-- o: height (studs above the hand, default 34), width (0.25), time (0.3), core (Color3, default el.Core).
function SkyRain.skyCall(char: Model?, spellId: string, el, color: Color3, o: any?)
	o = o or {}
	if not char then
		return
	end
	local p = Common.castPoint(char, spellId)
	if not p then
		return
	end
	local h = o.height or 34
	local time = o.time or 0.3
	Kit.starFlash(p, color, 4, 2)
	local core = Mesh.clone("LanceShaft", { Material = Enum.Material.Neon, Color = o.core or el.Core })
	local rim = Mesh.clone("LanceShaft", { Material = Enum.Material.Neon, Color = color, Transparency = 0.5 })
	local w = o.width or 0.25
	if not core or not rim then
		Common.arc(p, p + Vector3.new(0, h, 0), color, w, time)
		return
	end
	Kit.every(function(_dt, t)
		local k = t / time
		if k >= 1 then
			core:Destroy()
			rim:Destroy()
			return false
		end
		local reach = math.min(t / 0.06, 1) -- shoots up in about 4 frames
		local len = h * reach
		local thin = if k < 0.3 then 1 else math.max(1 - (k - 0.3) / 0.7, 0.03)
		local cf = Mesh.along(p + Vector3.new(0, len / 2, 0), Vector3.yAxis)
		core.Size = Vector3.new(w * thin, len, w * thin)
		core.CFrame = cf
		rim.Size = Vector3.new(w * 3 * thin, len, w * 3 * thin)
		rim.CFrame = cf
		return true
	end)
end

-- Move a part from -> to in `time` seconds, speeding up (gravity-like k * k), its +Y pointing back up the path
-- (so a mesh whose nose is at -Y leads). onStep(pos, k) each frame; the part is left at `to`.
function SkyRain.slide(part: BasePart, from: Vector3, to: Vector3, time: number, roll: number?, onStep: any?)
	local d = to - from
	local dir = if d.Magnitude > 1e-3 then d.Unit else -Vector3.yAxis
	local spin = roll or 0
	Kit.every(function(_dt, t)
		if not part.Parent then
			return false
		end
		local k = math.clamp(t / math.max(time, 1e-3), 0, 1)
		local pos = from:Lerp(to, k * k)
		part.CFrame = Mesh.along(pos, -dir, spin * t)
		if onStep then
			onStep(pos, k)
		end
		return k < 1
	end)
	return dir
end

return SkyRain
