-- Moves a wall's drawing along with the server's wall while it advances (W-039: Forms/Wall.luau "advance",
-- same formula), and gives every wall the "rearing wave" motion:
--   rise   it surges up out of the ground leaning back, whips a little forward at the top like a wave's
--          lip as it advances, then settles upright (lean timeline below)
--   crash  at the end (server "WallCrash") it rears up a touch more, then topples forward about its bottom
--          front edge and slams flat onto the ground in front, landing exactly when the server does the hit
-- A wall look registers its parts with add() (see there); they then lean, advance and fall with the wall.

local RunService = game:GetService("RunService")

local WallMove = {}

export type Mover = {
	add: (BasePart, boolean?, boolean?) -> BasePart,
	cf: () -> CFrame,
	vis: () -> CFrame,
	dist: () -> number,
	moving: () -> boolean,
	crash: (data: any, onLand: (() -> ())?) -> (),
	stop: () -> (),
	drop: (BasePart) -> (),
	look: Vector3,
	lean: number,
	lift: number,
	sink: number,
	crashing: boolean,
}

local REAR_START = 0.5 -- radians leaned back as it first surges out of the ground
local LIP = -0.14 -- leaned forward a little as its top curls over at the end of the surge
local SURGE = 0.28 -- seconds of the surge

-- The lean while it rises: back -> forward lip -> upright.
local function riseLean(age: number, settle: number): number
	if age < SURGE then
		local k = age / SURGE
		k = 1 - (1 - k) ^ 2
		return REAR_START + (LIP - REAR_START) * k
	end
	local k = math.clamp((age - SURGE) / math.max(settle - SURGE, 0.2), 0, 1)
	k = k * k * (3 - 2 * k)
	return LIP * (1 - k)
end

function WallMove.new(data): Mover
	local cf: CFrame = data.cframe
	local a = data.advance
	local size: Vector3 = data.size or Vector3.new(1, 1, 1)
	local h, t = size.Y, size.Z
	local look = cf.LookVector
	local t0 = os.clock()
	local parts: { [BasePart]: CFrame } = {}
	local flat: { [BasePart]: CFrame } = {}
	local m = {} :: any
	m.look = look
	m.lean = REAR_START
	m.lift = 0
	m.sink = 0 -- a look may set this after the crash to sink what lies on the ground
	m.crashing = false
	local base: CFrame? = nil -- set at the crash: the server's final wall frame
	local pivotFront = false
	local settle = if a then math.max(a.Time, 0.6) else 0.6
	function m.dist(): number
		return if a then a.Speed * math.min(os.clock() - t0, a.Time) else 0
	end
	function m.cf(): CFrame
		return base or (cf + look * m.dist())
	end
	function m.moving(): boolean
		return a ~= nil and os.clock() - t0 < a.Time
	end
	-- the drawn frame: the wall's centre turned by `lean` about its bottom (centre line while rising,
	-- front edge while falling; the front is the side it advances toward, local -Z)
	function m.vis(): CFrame
		local c = m.cf()
		local pz = if pivotFront then -t / 2 else 0
		local piv = c * CFrame.new(0, -h / 2, pz)
		return piv * CFrame.new(0, m.lift - m.sink, 0) * CFrame.Angles(m.lean, 0, 0) * CFrame.new(0, h / 2, -pz)
	end
	-- Register a part. By default it was placed relative to the upright wall (m.cf(), e.g. data.cframe right
	-- at the cast) and from now on it leans and falls with the drawn wall. onGround: it stays on the ground
	-- (follows the advance only). drawn: it was placed relative to the drawn, leaning frame m.vis().
	function m.add(p: BasePart, onGround: boolean?, drawn: boolean?): BasePart
		if onGround then
			flat[p] = m.cf():ToObjectSpace(p.CFrame)
		elseif drawn then
			parts[p] = m.vis():ToObjectSpace(p.CFrame)
		else
			parts[p] = m.cf():ToObjectSpace(p.CFrame)
		end
		return p
	end
	-- stop moving a part (it was let go, e.g. a chunk breaking off)
	function m.drop(p: BasePart)
		parts[p] = nil
		flat[p] = nil
	end

	local crashT0: number? = nil
	local fall = 0.35
	local landed: (() -> ())? = nil
	local conn
	function m.stop()
		if conn then
			conn:Disconnect()
		end
	end
	-- the crash: rear up a touch more (first quarter of the fall time), then topple forward and land
	function m.crash(d, onLand: (() -> ())?)
		if m.crashing then
			return
		end
		m.crashing = true
		base = if d and d.cframe then d.cframe else m.cf()
		-- re-anchor the parts to the new pivot without a jump: same drawn frame before and after
		local before = m.vis()
		pivotFront = true
		m.lean = 0
		m.lift = 0
		local after = m.vis()
		local fix = after:ToObjectSpace(before)
		for p, off in pairs(parts) do
			parts[p] = fix * off
		end
		fall = math.max(if d and d.fall then d.fall else 0.35, 0.15)
		landed = onLand
		crashT0 = os.clock()
	end

	conn = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if crashT0 then
			local k = (now - crashT0) / fall
			if k < 0.25 then -- rears up a little
				local r = k / 0.25
				m.lean = 0.22 * math.sin(r * math.pi / 2)
				m.lift = 0.5 * r
			else -- and falls, faster and faster, until it lies flat on the ground in front
				local r = math.clamp((k - 0.25) / 0.75, 0, 1)
				m.lean = 0.22 + (-math.pi / 2 - 0.22) * (r * r)
				m.lift = 0.5 * (1 - r)
			end
			if k >= 1 and landed then
				local f = landed
				landed = nil
				task.spawn(f)
			end
		elseif base == nil then
			m.lean = riseLean(now - t0, settle)
		end
		local v = m.vis()
		local c = m.cf()
		local any = false
		for p, off in pairs(parts) do
			if p.Parent then
				p.CFrame = v * off
				any = true
			else
				parts[p] = nil
			end
		end
		for p, off in pairs(flat) do
			if p.Parent then
				p.CFrame = c * off
				any = true
			else
				flat[p] = nil
			end
		end
		-- done: everything is gone (or a long time passed with nothing to move)
		if (not any and now - t0 > 1) or now - t0 > (data.duration or 10) + 6 then
			conn:Disconnect()
		end
	end)
	return m
end

-- The strip of ground the wall crashes onto (server "WallCrash"): its centre frame on the ground (Y = up,
-- -Z = forward, the way the wall fell), its width and its length.
function WallMove.zone(d): (CFrame, number, number)
	local size: Vector3 = d.size
	local reach: number = d.reach or size.Y
	local c: CFrame = d.cframe
	return c * CFrame.new(0, -size.Y / 2, -(size.Z / 2 + reach / 2)), size.X, reach
end

-- A wall's crash data made up on this computer (when the server's "WallCrash" never came): same shape.
function WallMove.fallback(data, m: Mover)
	return {
		caster = data.caster,
		spell = data.spell,
		seq = data.seq,
		cframe = m.cf(),
		size = data.size,
		fall = 0.35,
		reach = data.size.Y,
		fallback = true,
	}
end

return WallMove
