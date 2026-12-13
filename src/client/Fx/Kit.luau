-- The look kit: shared building blocks for the "portfolio reel" look (Docs/VfxReference/VFX_OVERHAUL_PLAN.md,
-- section 1; how to use it: Docs/VfxReference/KIT.md). Everything is drawn only on this computer.
-- Limits and defaults live in Config/Look.luau (Look.Kit).
--
-- Colours: most functions take `el`, an element table from Config.Spells.Elements (Core = white-hot centre,
-- Primary/Secondary = the colour on the rim, Dark = the dark neighbour). Where a function takes a plain Color3
-- it says so.
--
-- Kit.starFlash(at, color, size, frames?, opts?)
--     A 4-point star (plus a thin horizontal lens streak) that is there for 2-3 frames and then CUTS, no fade.
--     Put it on the release / spawn frame of everything. `at` = a Vector3 or an Attachment. If the camera is
--     close, the screen gives a tiny FOV pop (no colour correction).
-- Kit.slash(cf, opts)
--     A thin crescent (mesh SlashThinA/B/C if they exist, else Slash, else WindArc, else a flat Crescent
--     sprite), full size on frame one: white core + coloured rim copy + dark copy behind. It fades by getting
--     THINNER while it sweeps round its own curve. cf: the crescent lies flat in cf's XZ plane (like the Slash
--     mesh in Studio), bulging forward toward cf.LookVector; cf's Y axis is the blade's face normal.
-- Kit.sparks(at, n, opts)
--     Stretched streak sparks (VelocityParallel + Squash, fast, heavy drag, short life), white core to rim colour.
-- Kit.flip(name, props?) -> props table
--     A ParticleEmitter preset for one of our flipbook textures (FireBurstHD, FireLoop, SmokeRoll, ExplosionHD,
--     ElectricSplash, FrostMist, DustBurst, EmberSpecks). Picks the right grid layout; falls back to the older
--     FireSim / SmokeSim / SmokeFlip textures when the new id is not in Config.Vfx.Textures yet.
--     Kit.flipBurst(at, name, count, props?) emits it once.
-- Kit.hitOverlay(model, color, time?)
--     The struck body flashes the attacker's colour (Highlight) for 0.3-0.5 s. Reuses one Highlight per body,
--     keeps at most Look.Kit.MaxHighlights alive (Roblox draws only 31) and destroys them when done.
-- Kit.floorLight(pos, color, range, brightness, time)
--     A short shadowless PointLight just above the ground under an effect (look rule 6). Range and brightness
--     are capped (Look.Kit) so bodies don't wash out; skipped when too many kit lights are alive.
-- Kit.stage(opts) -> handle
--     For finishers: dims and greys the world on this screen (its own ColorCorrectionEffect), FOV kick and a
--     short blur. Several stages at once combine safely; when the last one ends everything is put back exactly.
--     handle:release() ends a held stage, handle:pulse() fires the FOV kick + blur (the release moment).
-- Kit.removeInOrder(list, interval, style, opts?) -> seconds
--     Pops pieces out one at a time in the order they appeared (ice shards, rocks): each goes white for
--     2 frames, then is gone under a small puff ("ice", "stone", "energy", "ember", "mist").
-- Kit.conjure(what, cf, opts?) -> handle / Kit.unconjure(handle, opts?)
--     Fake dissolve for conjured weapons and crystals: a white-then-coloured Neon copy grows in, then swaps to
--     the real mesh. Unconjure: a white flash, then it breaks into embers or shards.
-- Kit.groundMark(kind, pos, normal, size, opts?) -> handle
--     "gouge" (dark Gouge mesh + glowing GougeCracks cooling white -> colour -> dark over ~1.5 s, or glowing
--     cracks when the meshes are missing), "frost", "magma", "rune" (a RuneCircle telegraph; handle:stop()).
-- Kit.budget
--     .lod(pos, mine?) -> 1 / 0.5 / 0.25: how much detail an effect at pos gets on this screen.
--     .count(n, lod)   -> a particle count scaled by that (at least 1).
--     .new(pos, mine?) -> a per-cast budget: b:take("particles" | "emitters" | "lights", n) -> how many you get.
--     Every kit function accepts opts.budget (and uses its lod).
--
-- Added in Phase C (2026-12-10, see KIT.md "New in Phase C"):
-- Kit.every(fn(dt, t) -> keep) / Kit.afterFrames(n, fn)   the shared per-frame loop
-- Kit.findGround(pos, normal?, reach?, ignore?)            ground ray that skips bodies and effect parts
-- Kit.crystalGlow(parts, opts?) -> handle                  white-hot -> colour -> dark emissive cooling
-- Kit.impact(at, opts?) -> budget                          a full painted-glow hit in one call
-- Kit.emitMany(props, jobs, opts?) / Kit.spread(fns, perFrame?)   spread bursts / calls over frames
-- Kit.fade(what, time, opts?)                              fade by thinning, then destroy
-- Kit.popLight(light, cancel?)                             pops a floorLight made with opts.grow
-- Kit.beam(a0, a1, opts?) -> { Beam }                      soft glowing Beam lines
-- Kit.setFlipbooks(on) / Kit.flipbooksOn()                 check a spell with flipbooks off

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Mesh = require(script.Parent.Mesh)
local Ground = require(script.Parent.Ground)

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Look = require(Shared.Config:WaitForChild("Look"))
local K = Look.Kit

local Kit = {}

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

-- ===== small helpers =====

-- A texture id from Config.Vfx.Textures (read at call time, so ids added later work), or nil.
local function tex(name: string): string?
	local id = Config.Vfx.Textures[name]
	if typeof(id) == "string" and id ~= "" then
		return id
	end
	return nil
end

local function camPos(): Vector3?
	local cam = workspace.CurrentCamera
	return cam and cam.CFrame.Position
end

local function posOf(at: any): Vector3
	if typeof(at) == "Vector3" then
		return at
	elseif typeof(at) == "Instance" and at:IsA("Attachment") then
		return at.WorldPosition
	elseif typeof(at) == "Instance" and at:IsA("BasePart") then
		return at.Position
	end
	return Vector3.zero
end

-- Something to hang emitters on: the given Attachment/BasePart, or a new anchor at a Vector3.
local function holder(at: any, life: number, dir: Vector3?): Instance
	if typeof(at) == "Instance" and dir == nil then
		return at
	end
	local p = posOf(at)
	local cf = if dir and dir.Magnitude > 1e-3 then CFrame.lookAt(p, p + dir) else CFrame.new(p)
	local _, att = Common.anchor(cf, life)
	return att
end

local function elColors(opts): (Color3, Color3, Color3)
	local el = opts.el
	local core = opts.core or (el and el.Core) or WHITE
	local rim = opts.color or (el and el.Primary) or WHITE
	local dark = opts.dark or (el and el.Dark) or rim:Lerp(BLACK, 0.8)
	return core, rim, dark
end

local function easeOut(k: number): number
	return 1 - (1 - k) ^ 3
end

-- ===== the cooling curve (cracks, crystals, embers) =====
-- white-hot -> element colour (short) -> a DIM, low-saturation ember -> near-black. It never holds a vivid
-- colour: playtests showed cracks that ended on a saturated red reading like lasers or paint. The end colour is
-- always near-black, whatever `dark` is (el.Dark or a passed ember colour only gives it a faint hue).

local function desaturate(c: Color3, k: number): Color3
	local l = c.R * 0.3 + c.G * 0.59 + c.B * 0.11
	return c:Lerp(Color3.new(l, l, l), k)
end

local function emberOf(color: Color3, dark: Color3): Color3
	return desaturate(color:Lerp(dark, 0.45), 0.45):Lerp(BLACK, 0.6)
end

local function coolEndOf(dark: Color3): Color3
	return desaturate(dark, 0.6):Lerp(BLACK, 0.8)
end

-- k 0..1 over the cooling time: white 0-0.15, colour by 0.15, ember by 0.5, near-black by 1.
local function coolColor(k: number, hot: Color3, color: Color3, dark: Color3): Color3
	if k < 0.15 then
		return hot:Lerp(color, k / 0.15)
	elseif k < 0.5 then
		return color:Lerp(emberOf(color, dark), (k - 0.15) / 0.35)
	end
	return emberOf(color, dark):Lerp(coolEndOf(dark), math.min((k - 0.5) / 0.5, 1))
end

-- One shared per-frame loop for everything the kit animates. A step returns true to keep running.
local anims: { (number, number) -> boolean } = {}
local function animate(fn: (number, number) -> boolean)
	table.insert(anims, fn)
end

-- Run fn after n rendered frames (frame-exact cuts, not seconds).
local function afterFrames(n: number, fn: () -> ())
	local count = 0
	animate(function()
		count += 1
		if count >= n then
			fn()
			return false
		end
		return true
	end)
end

-- ===== the shared update loop (public) =====

-- Run fn(dt, t) every rendered frame until it returns false (t = seconds since it started). All of these share
-- ONE RenderStepped connection, so use this instead of your own Heartbeat/RenderStepped connection per effect.
-- An error inside fn stops only that updater (it is warned once).
function Kit.every(fn: (number, number) -> boolean)
	local t = 0
	animate(function(_now: number, dt: number)
		t += dt
		return fn(dt, t)
	end)
end

-- Run fn after n rendered frames (frame-exact cuts, e.g. a 2-frame flash).
function Kit.afterFrames(n: number, fn: () -> ())
	afterFrames(n, fn)
end

-- ===== ground under a point (skips bodies and effect parts) =====

local CollectionService = game:GetService("CollectionService")
local DUMMY_TAG = "SpellDummy" -- Shared.Modules.Targets.DUMMY_TAG

local function bodyOf(inst: Instance): Model?
	local p: Instance? = inst
	while p and p ~= workspace do
		if p:IsA("Model") and p:FindFirstChildOfClass("Humanoid") then
			return p
		end
		p = p.Parent
	end
	return nil
end

-- Something a ground ray should pass through: a body, an effect part, an invisible or non-solid part.
local function notGround(inst: Instance): Instance?
	if inst == workspace.Terrain then
		return nil
	end
	local body = bodyOf(inst)
	if body then
		return body
	end
	if inst:IsA("BasePart") then
		if
			inst.Transparency >= 0.95
			or not inst.CanCollide
			or inst.Material == Enum.Material.ForceField
			or inst:IsDescendantOf(Common.Folder)
		then
			return inst
		end
	end
	return nil
end

-- Where the ground is under `pos` (looking down along -normal from 2 studs above, `reach` studs). Skips
-- every character and dummy, everything in the SpellFx folder, and invisible / ForceField / non-collidable parts.
-- `ignore`: more instances to skip. Returns { position, normal, color, material } (like Ground.find) or nil.
function Kit.findGround(pos: Vector3, normal: Vector3?, reach: number?, ignore: { Instance }?)
	local n = if normal and normal.Magnitude > 1e-3 then normal.Unit else Vector3.yAxis
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local list: { Instance } = { Common.Folder }
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character then
			table.insert(list, plr.Character)
		end
	end
	for _, d in ipairs(CollectionService:GetTagged(DUMMY_TAG)) do
		table.insert(list, d)
	end
	for _, i in ipairs(ignore or {}) do
		table.insert(list, i)
	end
	params.FilterDescendantsInstances = list
	local origin = pos + n * 2
	local dir = -n * (reach or 6)
	for _ = 1, 6 do
		local hit = workspace:Raycast(origin, dir, params)
		if not hit then
			return nil
		end
		local skip = notGround(hit.Instance)
		if not skip then
			local color, material
			if hit.Instance == workspace.Terrain then
				material = hit.Material
				local ok, c = pcall(function()
					return workspace.Terrain:GetMaterialColor(hit.Material)
				end)
				color = if ok then c else nil
			elseif hit.Instance:IsA("BasePart") then
				local part = hit.Instance :: BasePart
				color, material = part.Color, part.Material
			end
			if material == Enum.Material.Neon or material == Enum.Material.Glass then
				material = Enum.Material.Slate
			end
			return {
				position = hit.Position,
				normal = hit.Normal,
				color = color or Color3.fromRGB(110, 104, 98),
				material = material or Enum.Material.Slate,
			}
		end
		params:AddToFilter(skip)
	end
	return nil
end

-- ===== budget and distance detail =====

Kit.budget = {}

-- Smoothed frame time, measured by the shared loop. Most players leave graphics on Automatic, where the saved
-- level reads 0 and says nothing, so a low frame rate counts as low quality too.
local smoothDt = 1 / 60
local function trackFrame(dt: number)
	smoothDt += (math.clamp(dt, 0, 0.25) - smoothDt) * 0.05
end

local function qualityFactor(): number
	local ok, level = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value
	end)
	if ok and typeof(level) == "number" and level > 0 and level <= K.LowQualityLevel then
		return 0.5
	end
	if 1 / smoothDt < (K.LowFps or 0) then
		return 0.5
	end
	return 1
end

-- How much detail an effect at `pos` gets on this screen: 1 (full), LodReduced, or LodMinimal, halved again on
-- low graphics quality or a low frame rate.
-- mine = true for your own casts and effects hitting you: no distance reduction (low quality still halves it).
function Kit.budget.lod(pos: Vector3?, mine: boolean?): number
	local q = qualityFactor()
	if mine then
		return q
	end
	local cp = camPos()
	if not pos or not cp then
		return q
	end
	local d = (pos - cp).Magnitude
	if d <= K.LodNear then
		return q
	elseif d <= K.LodFar then
		return K.LodReduced * q
	end
	return K.LodMinimal * q
end

function Kit.budget.count(n: number, lod: number?): number
	return math.max(1, math.floor(n * (lod or 1) + 0.5))
end

export type Budget = {
	lod: number,
	left: { [string]: number },
	take: (self: Budget, kind: string, n: number) -> number,
}

local function take(self: Budget, kind: string, n: number): number
	local have = self.left[kind] or 0
	local want = if kind == "particles" then math.floor(n * self.lod + 0.5) else n
	local got = math.clamp(want, 0, have)
	self.left[kind] = have - got
	return got
end

-- A budget for one cast: CastParticles / CastEmitters / CastLights, scaled by distance detail.
function Kit.budget.new(pos: Vector3?, mine: boolean?): Budget
	local lod = Kit.budget.lod(pos, mine)
	local b = {
		lod = lod,
		left = {
			particles = math.floor(K.CastParticles * lod),
			-- fewer emitters further away (the first layers a spell asks for are kept: star, core, sparks)
			emitters = if lod >= 1
				then K.CastEmitters
				else math.max(K.LodMinEmitters or 3, math.ceil(K.CastEmitters * lod)),
			lights = if lod <= K.LodMinimal then 0 else K.CastLights,
		},
		take = take,
	}
	return b :: any
end

-- particles granted for a request: from opts.budget if given, else scaled by distance.
local function grant(opts, n: number, pos: Vector3?): number
	local b: Budget? = opts.budget
	if b then
		if b:take("emitters", 1) < 1 then
			return 0
		end
		return b:take("particles", n)
	end
	return Kit.budget.count(n, opts.lod or Kit.budget.lod(pos, opts.mine))
end

-- ===== post effects: world dim, blur, FOV (shared by stage and the star pop) =====

local stages: { any } = {}
local kicks: { any } = {}
local cc: ColorCorrectionEffect? = nil
local blur: BlurEffect? = nil
local fovCam: Camera? = nil
local fovBase: number? = nil
local fovWritten: number? = nil

local function stageStrength(s, now: number): number
	local t = now - s.t0
	if t >= s.maxTime and not s.releasedAt then
		s.releasedAt = now
	end
	if not s.releasedAt and not s.manual and t >= s.attack + s.hold then
		s.releasedAt = now
	end
	local k = if s.attack > 0 then math.clamp(t / s.attack, 0, 1) else 1
	if s.releasedAt then
		local r = if s.release > 0 then (now - s.releasedAt) / s.release else 1
		if r >= 1 then
			return -1 -- finished
		end
		k = math.min(k, 1 - r)
	end
	return math.sin(k * math.pi / 2) -- sine ease
end

local function setFov(offset: number)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	if cam ~= fovCam then
		fovCam, fovBase, fovWritten = cam, nil, nil
	end
	if offset == 0 and fovBase == nil then
		return
	end
	-- someone else changed the FOV since we last wrote it: that is the new base
	if fovBase == nil or (fovWritten ~= nil and math.abs(cam.FieldOfView - fovWritten) > 1e-3) then
		fovBase = cam.FieldOfView
	end
	if offset == 0 then
		cam.FieldOfView = fovBase :: number
		fovBase, fovWritten = nil, nil
		return
	end
	cam.FieldOfView = math.clamp((fovBase :: number) + offset, 1, 120)
	fovWritten = cam.FieldOfView
end

-- World-only dim through the Lighting service: Brightness, Ambient, OutdoorAmbient and the environment light
-- scales only change LIT surfaces (ground, walls, bodies, lit particles). Neon, unlit particles
-- (LightInfluence 0) and Beams ignore them, so the effect stays at full strength while the world goes dark.
-- (Not ExposureCompensation: that scales the whole picture, effects included.) The sky is unlit, so it doesn't
-- darken this way. Saturation and contrast have no world-only control in Roblox: they stay in the
-- ColorCorrection. Values are put back exactly when the last stage ends; if something else (LookLighting, the
-- hub) changes a value meanwhile, that becomes the value to put back.
local Lighting = game:GetService("Lighting")
local WORLD_NUM = { "Brightness", "EnvironmentDiffuseScale", "EnvironmentSpecularScale" }
local WORLD_COL = { "Ambient", "OutdoorAmbient" }
local worldBase: { [string]: any }? = nil
local worldWritten: { [string]: any } = {}

local function differs(a: any, b: any): boolean
	if typeof(a) == "number" and typeof(b) == "number" then
		return math.abs(a - b) > 1e-3
	elseif typeof(a) == "Color3" and typeof(b) == "Color3" then
		return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) > 3e-3
	end
	return a ~= b
end

local function setWorld(amount: number, tint: Color3, tintK: number)
	local L = Lighting :: any
	if amount <= 1e-3 and tintK <= 1e-3 then
		if worldBase then
			for prop, v in pairs(worldBase) do
				-- only put it back if nobody else changed it since we last wrote it
				if not differs(L[prop], worldWritten[prop]) then
					L[prop] = v
				end
			end
			worldBase = nil
			table.clear(worldWritten)
		end
		return
	end
	local base = worldBase or {}
	worldBase = base
	local function baseOf(prop: string): any
		local cur = L[prop]
		if base[prop] == nil or (worldWritten[prop] ~= nil and differs(cur, worldWritten[prop])) then
			base[prop] = cur
		end
		return base[prop]
	end
	local m = 1 - math.clamp(amount, 0, 0.95)
	for _, prop in ipairs(WORLD_NUM) do
		local v = baseOf(prop) * m
		L[prop] = v
		worldWritten[prop] = L[prop]
	end
	local mix = WHITE:Lerp(tint, math.clamp(tintK, 0, 1) * 0.6)
	for _, prop in ipairs(WORLD_COL) do
		local c: Color3 = baseOf(prop)
		L[prop] = Color3.new(c.R * m * mix.R, c.G * m * mix.G, c.B * m * mix.B)
		worldWritten[prop] = L[prop]
	end
end

local function stepPost(now: number)
	if #stages == 0 and #kicks == 0 and not cc and not blur and fovBase == nil and not worldBase then
		return
	end
	-- world dim: the strongest active stage wins for each property
	local bright, sat, con, tintK = 0, 0, 0, 0
	local tint = WHITE
	local world, wTintK = 0, 0
	local wTint = WHITE
	for i = #stages, 1, -1 do
		local s = stages[i]
		local k = stageStrength(s, now)
		if k < 0 then
			table.remove(stages, i)
		else
			bright = math.min(bright, -s.dim * k)
			sat = math.min(sat, -s.desat * k)
			con = math.max(con, s.contrast * k)
			world = math.max(world, s.world * k)
			if s.tint and s.worldTint then
				if k > wTintK then
					wTint, wTintK = s.tint, k
				end
			elseif s.tint and k > tintK then
				tint, tintK = s.tint, k
			end
		end
	end
	setWorld(world, wTint, wTintK)
	-- kicks: FOV punch and blur
	local fov, blurSize = 0, 0
	for i = #kicks, 1, -1 do
		local kk = kicks[i]
		local t = now - kk.t0
		local fovK = if t < 0.04 then t / 0.04 else math.max(0, 1 - (t - 0.04) / kk.fovTime)
		local blurK = math.max(0, 1 - t / kk.blurTime)
		if fovK <= 0 and blurK <= 0 and t > 0.04 then
			table.remove(kicks, i)
		else
			if math.abs(kk.fov * fovK) > math.abs(fov) then
				fov = kk.fov * fovK
			end
			blurSize = math.max(blurSize, kk.blur * blurK)
		end
	end
	local cam = workspace.CurrentCamera
	if #stages > 0 and cam then
		if not cc or cc.Parent ~= cam then
			if cc then
				cc:Destroy()
			end
			local e = Instance.new("ColorCorrectionEffect")
			e.Name = "KitStage"
			e.Parent = cam
			cc = e
		end
		local e = cc :: ColorCorrectionEffect
		e.Brightness = bright
		e.Saturation = sat
		e.Contrast = con
		e.TintColor = WHITE:Lerp(tint, tintK)
	elseif cc then
		cc:Destroy()
		cc = nil
	end
	if blurSize > 0.05 and cam then
		if not blur or blur.Parent ~= cam then
			if blur then
				blur:Destroy()
			end
			local b = Instance.new("BlurEffect")
			b.Name = "KitBlur"
			b.Parent = cam
			blur = b
		end
		(blur :: BlurEffect).Size = blurSize
	elseif blur then
		blur:Destroy()
		blur = nil
	end
	setFov(fov)
end

local function kick(fov: number, fovTime: number, blurSize: number, blurTime: number)
	table.insert(kicks, {
		t0 = os.clock(),
		fov = fov,
		fovTime = math.max(fovTime, 0.01),
		blur = blurSize,
		blurTime = math.max(blurTime, 0.01),
	})
end

RunService.RenderStepped:Connect(function(dt: number)
	trackFrame(dt)
	local now = os.clock()
	local i = 1
	while i <= #anims do
		local ok, keep = pcall(anims[i], now, dt)
		if not ok then
			warn("[Fx.Kit] " .. tostring(keep))
		end
		if ok and keep then
			i += 1
		else
			table.remove(anims, i)
		end
	end
	local ok, err = pcall(stepPost, now)
	if not ok then
		warn("[Fx.Kit] post: " .. tostring(err))
	end
end)

-- ===== Kit.starFlash =====

-- opts: core (Color3, default white), streak (default true), rotation (degrees jitter, default 12),
--       pop (default true), zOffset (default 1: drawn a stud toward the camera so bodies don't hide it).
function Kit.starFlash(at: any, color: Color3, size: number, frames: number?, opts: any?)
	local o = opts or {}
	local n = math.clamp(frames or K.StarFrames, 1, 4)
	local h = holder(at, 1)
	local starTex = tex("Star4") or tex("StarFlash") or Common.Tex.Spark4
	local jitter = o.rotation or 12
	local base = {
		Texture = starTex,
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 2,
		Lifetime = NumberRange.new(1), -- cut by frames below, never reaches its end
		Transparency = NumberSequence.new(0),
		Rotation = NumberRange.new(-jitter, jitter),
		Speed = NumberRange.new(0),
		ZOffset = o.zOffset or 1,
	}
	local emitters: { ParticleEmitter } = {}
	local rim = table.clone(base)
	rim.Color = ColorSequence.new(color)
	rim.Size = NumberSequence.new(size)
	table.insert(emitters, Common.burst(h, 1, rim))
	local core = table.clone(base)
	core.Color = ColorSequence.new(o.core or WHITE)
	core.Size = NumberSequence.new(size * 0.55)
	core.ZOffset = (o.zOffset or 1) + 0.05
	table.insert(emitters, Common.burst(h, 1, core))
	if o.streak ~= false then -- the long horizontal lens line (negative Squash = wide and thin)
		local streak = table.clone(base)
		streak.Texture = Common.Tex.Glow
		streak.Color = ColorSequence.new(WHITE:Lerp(color, 0.35))
		streak.Size = NumberSequence.new(size * 0.7)
		streak.Squash = NumberSequence.new(-2.8)
		streak.Rotation = NumberRange.new(0)
		table.insert(emitters, Common.burst(h, 1, streak))
	end
	afterFrames(n, function()
		for _, e in ipairs(emitters) do
			e:Clear()
			e:Destroy()
		end
	end)
	if o.pop ~= false then
		local cp = camPos()
		if cp and (posOf(at) - cp).Magnitude < K.StarPopRange then
			kick(K.StarPopFov, 0.1, 0, 0.01)
		end
	end
end

-- ===== Kit.slash =====

local SLASH_MESHES = { "SlashThinA", "SlashThinB", "SlashThinC" }
local SLASH_FALLBACK = { "Slash", "WindArc" }

local function pickSlashMesh(variant: string?): string?
	if variant and Mesh.has(variant) then
		return variant
	end
	local have = {}
	for _, name in ipairs(SLASH_MESHES) do
		if Mesh.has(name) then
			table.insert(have, name)
		end
	end
	if #have > 0 then
		return have[math.random(1, #have)]
	end
	for _, name in ipairs(SLASH_FALLBACK) do
		if Mesh.has(name) then
			return name
		end
	end
	return nil
end

-- opts:
--   el / color / core / dark  colours (white core, coloured rim, dark copy)
--   size      studs across the crescent (default 7)
--   time      seconds (default 0.22)
--   hold      part of the life it stays full thickness (default 0.12)
--   sweep     radians it turns round its own curve over its life (default 0.7; negative = other way)
--   pivot     where the curve's centre is, as a part of the width behind the mesh centre (default 0.3)
--   drift     Vector3 studs/s it moves while fading (optional)
--   thinAxis  "Z" (default: squashes the arc toward a thin line) or "X" / "Y" (Y is the mesh's own thickness)
--   darkCopy  false = no dark copy
--   variant   a mesh name to force
-- Returns the white core MeshPart (or nil on the sprite fallback).
function Kit.slash(cf: CFrame, opts: any?): MeshPart?
	local o = opts or {}
	local core, rim, dark = elColors(o)
	local size = o.size or 7
	local life = o.time or 0.22
	local name = pickSlashMesh(o.variant)
	if not name then
		-- no mesh at all: a flat Crescent sprite that squashes thin
		local _, att = Common.anchor(cf, life + 0.1)
		Common.burst(att, 1, {
			Texture = Common.Tex.Crescent,
			Color = Common.seq(core, rim),
			Size = NumberSequence.new(size),
			Squash = Common.nseq({ { 0, 0 }, { 1, 2.5 } }),
			Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } }),
			Lifetime = NumberRange.new(life),
			Rotation = NumberRange.new(0),
		})
		return nil
	end
	local axis = o.thinAxis or "Z"
	local sweep = o.sweep or 0.7
	local hold = o.hold or 0.12
	local pivotBack = (o.pivot or 0.3) * size
	local drift: Vector3 = o.drift or Vector3.zero
	local cp = camPos()
	local away = -cf.LookVector -- the dark copy sits behind, away from the camera
	if cp and (cf.Position - cp).Magnitude > 1e-3 then
		away = (cf.Position - cp).Unit
	end

	local layers = {}
	local function layer(color: Color3, material: Enum.Material, grow: number, a0: number, a1: number, back: number)
		local p = Mesh.clone(name, { Material = material, Color = color, Transparency = a0 })
		if not p then
			return
		end
		local tplSize = p.Size
		local s = size / math.max(tplSize.X, 1e-3)
		local full = Vector3.new(tplSize.X * s * grow, tplSize.Y * s, tplSize.Z * s * grow)
		p.Size = full
		p.CFrame = cf + away * back
		table.insert(layers, { part = p, full = full, a0 = a0, a1 = a1, back = back })
	end
	if o.darkCopy ~= false then
		layer(dark, Enum.Material.SmoothPlastic, 1.12, 0.35, 1, 0.12)
	end
	layer(rim, Enum.Material.Neon, 1.06, 0.3, 1, 0.05)
	layer(core, Enum.Material.Neon, 1, 0, 0.7, 0)
	if #layers == 0 then
		return nil
	end
	local t0 = os.clock()
	animate(function(now: number)
		local t = now - t0
		if t >= life then
			for _, l in ipairs(layers) do
				l.part:Destroy()
			end
			return false
		end
		local k = t / life
		local thin = if k <= hold then 1 else 1 - ((k - hold) / (1 - hold)) ^ 1.6
		thin = math.max(thin, 0.03)
		local turn = sweep * easeOut(k)
		-- turn round the curve's centre (behind the mesh centre), then drift
		local pivot = cf * CFrame.new(0, 0, pivotBack)
		local frame = pivot * CFrame.Angles(0, turn, 0) * CFrame.new(0, 0, -pivotBack) + drift * t
		local fade = if k <= hold then 0 else ((k - hold) / (1 - hold)) ^ 2
		for _, l in ipairs(layers) do
			local f = l.full
			l.part.Size = if axis == "X"
				then Vector3.new(f.X * thin, f.Y, f.Z)
				elseif axis == "Z" then Vector3.new(f.X, f.Y, f.Z * thin)
				else Vector3.new(f.X, f.Y * thin, f.Z)
			l.part.CFrame = frame + away * l.back
			l.part.Transparency = l.a0 + (l.a1 - l.a0) * fade
		end
		return true
	end)
	return layers[#layers].part
end

-- ===== Kit.sparks =====

-- opts:
--   el / color / core  colours (white at birth, rim colour after)
--   dir      Vector3: spray direction (default: all round)
--   spread   degrees (default 35 with dir, 180 without)
--   speed    { min, max } studs/s (default { 45, 90 })
--   life     { min, max } seconds (default { 0.12, 0.3 })
--   drag     (default 9); gravity: studs/s² down (default 0)
--   size     streak width (default 0.22); stretch: Squash at birth (default 2.8, longer = more)
--   budget / lod / mine
function Kit.sparks(at: any, n: number, opts: any?): ParticleEmitter?
	local o = opts or {}
	local pos = posOf(at)
	local count = grant(o, n, pos)
	if count <= 0 then
		return nil
	end
	local core, rim = elColors(o)
	local sp = o.speed or { 45, 90 }
	local lf = o.life or { 0.12, 0.3 }
	local size = o.size or 0.22
	local stretch = o.stretch or 2.8
	local h = holder(at, (lf[2] or 0.3) + 0.3, o.dir)
	local spread = o.spread or (if o.dir then 35 else 180)
	return Common.burst(h, count, {
		Texture = tex("SparkStreak") or Common.Tex.Square,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, core),
			ColorSequenceKeypoint.new(0.3, core:Lerp(rim, 0.6)),
			ColorSequenceKeypoint.new(1, rim),
		}),
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 2,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, stretch }, { 1, stretch * 0.6 } }),
		Size = Common.nseq({ { 0, size }, { 1, 0 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }),
		Speed = NumberRange.new(sp[1], sp[2] or sp[1]),
		Lifetime = NumberRange.new(lf[1], lf[2] or lf[1]),
		Drag = o.drag or 9,
		Acceleration = Vector3.new(0, -(o.gravity or 0), 0),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(spread, spread),
	})
end

-- ===== Kit.flip =====

-- Our flipbook library. layout: the grid the sheet was rendered in (Tools/VfxTextures). If Config.Vfx gets a
-- `TextureLayouts` table (name -> "4x4" / "8x8"), that wins over this one.
-- fallback: the older texture used while the new id is missing (with its own layout).
-- flat: a single-picture texture used when flipbooks are switched off (Kit.setFlipbooks(false)).
-- lit (LightInfluence): dust, smoke and mist are mostly SELF-LIT, so they still read in a dark arena and under
-- the world dim (lit dust disappeared completely there, ThunderSlam, checked in Studio). Their colour is what
-- you see, so give dust a mid grey, not a dark one.
local FLIP = {
	FireBurstHD = { layout = "8x8", mode = "OneShot", light = 0.4, fallback = "FireSim", flat = "Core" },
	FireLoop = { layout = "8x8", mode = "Loop", light = 0.4, fallback = "FireSim", flat = "Core" },
	SmokeRoll = { layout = "8x8", mode = "OneShot", light = 0, lit = 0.2, fallback = "SmokeSim", flat = "Smoke" },
	ExplosionHD = { layout = "8x8", mode = "OneShot", light = 0.5, fallback = "FireSim", flat = "Core" },
	ElectricSplash = { layout = "4x4", mode = "OneShot", light = 1, fallback = "Starburst", flat = "Starburst" },
	FrostMist = { layout = "8x8", mode = "OneShot", light = 0.3, lit = 0.15, fallback = "SmokeSim", flat = "Smoke" },
	DustBurst = { layout = "8x8", mode = "OneShot", light = 0, lit = 0, fallback = "SmokeFlip", flat = "Smoke" },
	EmberSpecks = { layout = "2x2", mode = "Random", light = 1, fallback = "Specs", flat = "Specs" },
}
local flipbooksOn = K.Flipbooks ~= false

-- Switch flipbooks off (true = on) on this screen: Kit.flip then uses single-picture textures, the way an old
-- phone that can't draw flipbooks would see it. Use it to check that a spell still reads without them.
function Kit.setFlipbooks(on: boolean)
	flipbooksOn = on
end

function Kit.flipbooksOn(): boolean
	return flipbooksOn
end
local OLD_LAYOUT = {
	FireSim = "4x4",
	SmokeSim = "4x4",
	SmokeFlip = "4x4",
	FireFlip = "4x4",
	SprayBurst = "4x4",
	Rocks = "2x2",
}
local LAYOUT_ENUM = {
	["2x2"] = Enum.ParticleFlipbookLayout.Grid2x2,
	["4x4"] = Enum.ParticleFlipbookLayout.Grid4x4,
	["8x8"] = Enum.ParticleFlipbookLayout.Grid8x8,
	Grid2x2 = Enum.ParticleFlipbookLayout.Grid2x2,
	Grid4x4 = Enum.ParticleFlipbookLayout.Grid4x4,
	Grid8x8 = Enum.ParticleFlipbookLayout.Grid8x8,
}

local function layoutOf(name: string, default: string?): Enum.ParticleFlipbookLayout
	local over = (Config.Vfx :: any).TextureLayouts
	local v = over and over[name] or default
	if typeof(v) == "EnumItem" then
		return v :: any
	end
	return LAYOUT_ENUM[v or ""] or Enum.ParticleFlipbookLayout.None
end

-- Stretched or velocity-aligned particles (these must not get a random Rotation).
local function isStretched(p): boolean
	local o = p.Orientation
	if o == Enum.ParticleOrientation.VelocityParallel or o == Enum.ParticleOrientation.VelocityPerpendicular then
		return true
	end
	local sq = p.Squash
	if typeof(sq) == "NumberSequence" then
		for _, kp in ipairs(sq.Keypoints) do
			if math.abs(kp.Value) > 0.05 then
				return true
			end
		end
	elseif typeof(sq) == "number" then
		return math.abs(sq) > 0.05
	end
	return false
end

-- Is the new HD texture in Config yet? (false = Kit.flip uses the fallback)
function Kit.hasFlip(name: string): boolean
	return flipbooksOn and tex(name) ~= nil
end

-- A ParticleEmitter property table for flipbook `name`; `props` (emitter properties) override.
-- Use with Common.emitter / Common.burst, or Kit.flipBurst.
function Kit.flip(name: string, props: any?)
	local extra = (Config.Vfx :: any).Flipbooks
	local info = FLIP[name]
		or (extra and extra[name])
		or { layout = "4x4", mode = "OneShot", light = 0, fallback = "SmokeSim" }
	local id = tex(name)
	local layout
	if not flipbooksOn then
		id = tex(info.flat or "") or Common.Tex[info.flat or ""] or Common.Tex.Smoke
		layout = Enum.ParticleFlipbookLayout.None
	elseif id then
		layout = layoutOf(name, info.layout)
	else
		id = tex(info.fallback) or Common.Tex[info.fallback] or Common.Tex.Smoke
		layout = layoutOf(info.fallback, OLD_LAYOUT[info.fallback])
	end
	local mode = Enum.ParticleFlipbookMode[info.mode]
	local base: { [string]: any } = {
		Texture = id,
		FlipbookLayout = layout,
		FlipbookMode = if layout == Enum.ParticleFlipbookLayout.None then nil else mode,
		Color = ColorSequence.new(WHITE),
		LightEmission = info.light,
		LightInfluence = info.lit or 0,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-30, 30),
		Lifetime = NumberRange.new(0.6, 0.9),
		Speed = NumberRange.new(0, 2),
		SpreadAngle = Vector2.new(180, 180),
		Size = Common.nseq({ { 0, 2 }, { 1, 4 } }),
		Transparency = Common.nseq({ { 0, 0.1 }, { 0.7, 0.4 }, { 1, 1 } }),
	}
	if info.mode == "Loop" and layout ~= Enum.ParticleFlipbookLayout.None then
		base.FlipbookFramerate = NumberRange.new(24, 30) -- Roblox max is 30
	end
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	-- a random Rotation breaks stretched (Squash) and velocity-aligned flipbooks: the stretch / the frames turn
	-- away from the direction of travel. Only camera-facing, unstretched ones keep the random turn. (An explicit
	-- Rotation / RotSpeed in props still wins.)
	if isStretched(base) then
		if props == nil or props.Rotation == nil then
			base.Rotation = NumberRange.new(0)
		end
		if props == nil or props.RotSpeed == nil then
			base.RotSpeed = NumberRange.new(0)
		end
	end
	return base
end

-- Emit `count` particles of flipbook `name` once at `at` (Vector3 / Attachment). opts.budget / opts.lod apply.
function Kit.flipBurst(at: any, name: string, count: number, props: any?, opts: any?): ParticleEmitter?
	local o = opts or {}
	local n = grant(o, count, posOf(at))
	if n <= 0 then
		return nil
	end
	local p = Kit.flip(name, props)
	local life = (p.Lifetime :: NumberRange).Max
	return Common.burst(holder(at, life + 0.3), n, p)
end

-- ===== spreading work over frames (so a big impact doesn't spike one frame) =====

-- Emit one emitter preset at many places, spread over frames: each frame, each of `lanes` emitters moves to the
-- next place and emits there. (Roblox emits a frame's particles at the emitter's last position, so one emitter
-- can only emit at one place per frame anyway.)
-- props: emitter properties (e.g. from Kit.flip). jobs: { { at = Vector3 | CFrame, n = count } }.
-- opts: lanes (emitters, default 3), budget / lod / mine. The budget pays `lanes` emitters and every job's
-- particles (scaled by lod; jobs left without particles are skipped).
-- Returns the number of frames it takes.
function Kit.emitMany(props: any, jobs: { any }, opts: any?): number
	local o = opts or {}
	if #jobs == 0 then
		return 0
	end
	local b: Budget? = o.budget
	local lanes = math.min(o.lanes or 3, #jobs)
	if b then
		lanes = b:take("emitters", lanes)
	end
	if lanes <= 0 then
		return 0
	end
	local todo = {}
	for _, job in ipairs(jobs) do
		local at = job.at
		local cf = if typeof(at) == "CFrame" then at else CFrame.new(posOf(at))
		local count
		if b then
			count = b:take("particles", job.n or 1)
		else
			count = Kit.budget.count(job.n or 1, o.lod or Kit.budget.lod(cf.Position, o.mine))
		end
		if count > 0 then
			table.insert(todo, { cf = cf, n = count })
		end
	end
	if #todo == 0 then
		return 0
	end
	local frames = math.ceil(#todo / lanes)
	local life = ((props.Lifetime :: NumberRange?) or NumberRange.new(1)).Max + frames / 30 + 0.5
	local parts, emitters = {}, {}
	for i = 1, lanes do
		local part, att = Common.anchor(todo[math.min(i, #todo)].cf, life)
		parts[i] = part
		emitters[i] = Common.emitter(att, props)
	end
	local k = 0
	animate(function()
		for i, e in ipairs(emitters) do
			k += 1
			local job = todo[k]
			if not job then
				return false
			end
			parts[i].CFrame = job.cf
			e:Emit(job.n)
		end
		return k < #todo
	end)
	return frames
end

-- Run a list of functions `perFrame` at a time, one batch per rendered frame (the first batch right now).
-- Use it to spread a big impact's many Kit calls (sparks at 12 places, 8 slashes...) over a few frames.
function Kit.spread(fns: { () -> () }, perFrame: number?)
	local per = math.max(1, perFrame or 2)
	local i = 0
	local function batch(): boolean
		for _ = 1, per do
			i += 1
			local fn = fns[i]
			if not fn then
				return false
			end
			local ok, err = pcall(fn)
			if not ok then
				warn("[Fx.Kit] spread: " .. tostring(err))
			end
		end
		return i < #fns
	end
	if batch() then
		animate(batch)
	end
end

-- ===== Kit.fade: fade by thinning, on the shared loop =====

-- Fade things out over `time` seconds and destroy them (one shared loop, no tweens):
--   BasePart   gets thinner along opts.thin ("X" | "Y" | "Z" | "XZ"; default none) and more transparent
--   Beam       Width0 / Width1 shrink to nothing (thinning) and it fades
--   Decal / Texture / ImageLabel / ImageButton   fade
--   PointLight / SpotLight / SurfaceLight        Brightness goes to 0
--   ParticleEmitter / Trail   stop emitting; destroyed once their particles have lived out
-- what: one instance or a list. opts: thin ("YZ" too, for cylinders), delay (seconds before it starts), destroy (default true),
--       ease ("out" default: fast then slow | "in" | "linear").
function Kit.fade(what: any, time: number, opts: any?)
	local o = opts or {}
	local list = if typeof(what) == "table" then what else { what }
	local items = {}
	for _, inst in ipairs(list) do
		if typeof(inst) == "Instance" and inst.Parent then
			local it: { [string]: any } = { inst = inst }
			if inst:IsA("BasePart") then
				it.size, it.a = inst.Size, inst.Transparency
			elseif inst:IsA("Beam") then
				it.w0, it.w1, it.tr = inst.Width0, inst.Width1, inst.Transparency
			elseif inst:IsA("Decal") then
				it.a = inst.Transparency
			elseif inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
				it.a = (inst :: any).ImageTransparency
			elseif inst:IsA("Light") then
				it.b = (inst :: any).Brightness
			end
			table.insert(items, it)
		end
	end
	if #items == 0 then
		return
	end
	local dur = math.max(time, 0.01)
	local function start()
		local maxLife = 0
		for _, it in ipairs(items) do
			local inst = it.inst
			if inst:IsA("ParticleEmitter") then
				inst.Enabled = false
				maxLife = math.max(maxLife, inst.Lifetime.Max)
			elseif inst:IsA("Trail") then
				inst.Enabled = false
				maxLife = math.max(maxLife, inst.Lifetime)
			end
		end
		local t0 = os.clock()
		animate(function(now: number)
			local k = math.min((now - t0) / dur, 1)
			local e = if o.ease == "in" then k * k elseif o.ease == "linear" then k else 1 - (1 - k) ^ 2
			for _, it in ipairs(items) do
				local inst = it.inst
				if inst.Parent then
					if it.size then
						local sz: Vector3 = it.size
						local th = math.max(1 - e, 0.03)
						local thin = o.thin
						if thin == "X" then
							sz = Vector3.new(sz.X * th, sz.Y, sz.Z)
						elseif thin == "Y" then
							sz = Vector3.new(sz.X, sz.Y * th, sz.Z)
						elseif thin == "Z" then
							sz = Vector3.new(sz.X, sz.Y, sz.Z * th)
						elseif thin == "XZ" then
							sz = Vector3.new(sz.X * th, sz.Y, sz.Z * th)
						elseif thin == "YZ" then -- a cylinder's round section (its length is X)
							sz = Vector3.new(sz.X, sz.Y * th, sz.Z * th)
						end
						if thin then
							(inst :: BasePart).Size = sz
						end
						(inst :: BasePart).Transparency = it.a + (1 - it.a) * e
					elseif it.w0 then
						local bm = inst :: Beam
						bm.Width0 = it.w0 * (1 - e)
						bm.Width1 = it.w1 * (1 - e)
						if k >= 1 then
							bm.Transparency = NumberSequence.new(1)
						end
					elseif it.b then
						(inst :: any).Brightness = it.b * (1 - e)
					elseif it.a and inst:IsA("Decal") then
						inst.Transparency = it.a + (1 - it.a) * e
					elseif it.a then
						(inst :: any).ImageTransparency = it.a + (1 - it.a) * e
					end
				end
			end
			if k >= 1 then
				if o.destroy ~= false then
					for _, it in ipairs(items) do
						local inst = it.inst
						if inst:IsA("ParticleEmitter") or inst:IsA("Trail") then
							Common.cleanup(inst, maxLife + 0.05)
						else
							inst:Destroy()
						end
					end
				end
				return false
			end
			return true
		end)
	end
	if o.delay and o.delay > 0 then
		task.delay(o.delay, start)
	else
		start()
	end
end

-- ===== Kit.hitOverlay =====

type Overlay = { h: Highlight, model: Model, t0: number, time: number }
local overlays: { Overlay } = {}

local function dropOverlay(i: number)
	local ov = overlays[i]
	table.remove(overlays, i)
	if ov.h then
		ov.h:Destroy()
	end
end

-- color: the attacker's energy colour (Color3). time: seconds (default Look.Kit.HitOverlayTime).
function Kit.hitOverlay(model: Model?, color: Color3, time: number?): Highlight?
	if not model or not model.Parent then
		return nil
	end
	local cp = camPos()
	if cp and (model:GetPivot().Position - cp).Magnitude > K.HighlightMaxDistance then
		return nil
	end
	local life = time or K.HitOverlayTime
	-- reuse this body's overlay if it has one
	for i, ov in ipairs(overlays) do
		if ov.model == model then
			table.remove(overlays, i)
			ov.h:Destroy()
			break
		end
	end
	while #overlays >= K.MaxHighlights do
		dropOverlay(1) -- the oldest
	end
	local h = Instance.new("Highlight")
	h.Name = "KitHit"
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.FillColor = color
	h.OutlineColor = WHITE:Lerp(color, 0.25)
	h.FillTransparency = 0.15
	h.OutlineTransparency = 0
	h.Parent = model
	local ov: Overlay = { h = h, model = model, t0 = os.clock(), time = life }
	table.insert(overlays, ov)
	animate(function(now: number)
		if h.Parent == nil then
			local i = table.find(overlays, ov)
			if i then
				table.remove(overlays, i)
			end
			return false
		end
		local k = (now - ov.t0) / ov.time
		if k >= 1 then
			local i = table.find(overlays, ov)
			if i then
				dropOverlay(i)
			else
				h:Destroy()
			end
			return false
		end
		-- solid for the first third, then fades (and the fill goes before the outline)
		local f = if k < 0.35 then 0 else (k - 0.35) / 0.65
		h.FillTransparency = 0.15 + 0.85 * f
		h.OutlineTransparency = f * f
		return true
	end)
	return h
end

-- ===== Kit.floorLight =====

local liveLights = 0
local growing: { [PointLight]: { request: string? } } = {}

-- Grow mode: ramps up to growTo × brightness over `grow` seconds (the charge), then pops to full brightness and
-- range on the release frame and fades over `time`. It pops by itself when `grow` ends, or earlier with
-- Kit.popLight(light).
local function growLight(at: Vector3, color: Color3, maxRange: number, maxBright: number, time: number, o): PointLight
	local grow = o.grow :: number
	local level = math.clamp(o.growTo or 0.45, 0, 1)
	local part = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(at) })
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = maxRange * 0.55
	l.Brightness = 0
	l.Shadows = false
	l.Parent = part
	liveLights += 1
	local st: { request: string? } = { request = nil }
	growing[l] = st
	local t0 = os.clock()
	local popAt: number? = nil
	local fadeFrom, fadeTime = maxBright, time
	local function finish()
		growing[l] = nil
		liveLights -= 1
		part:Destroy()
	end
	animate(function(now: number)
		if not l.Parent then
			finish()
			return false
		end
		local t = now - t0
		if not popAt then
			if st.request == "cancel" then
				popAt, fadeFrom, fadeTime = now, l.Brightness, 0.12
			elseif st.request == "pop" or t >= grow then
				popAt = now
				l.Brightness = maxBright -- full on the release frame
				l.Range = maxRange
				return true
			else
				local k = math.clamp(t / grow, 0, 1)
				l.Brightness = maxBright * level * k ^ 1.5
				l.Range = maxRange * (0.55 + 0.25 * k)
				return true
			end
		end
		local k = math.clamp((now - (popAt :: number)) / math.max(fadeTime, 0.01), 0, 1)
		l.Brightness = fadeFrom * (1 - k) ^ 2
		if k >= 1 then
			finish()
			return false
		end
		return true
	end)
	return l
end

-- A shadowless PointLight just above the ground under pos: full brightness on frame one, then fades over
-- `time`. opts: budget / lod / mine, reach (how far down to look for ground, default 12), height,
-- grow (seconds: grow mode for a charge, see growLight above), growTo (part of the brightness reached while
-- growing, default 0.45).
function Kit.floorLight(
	pos: Vector3,
	color: Color3,
	range: number,
	brightness: number,
	time: number,
	opts: any?
): PointLight?
	local o = opts or {}
	if o.budget then
		if (o.budget :: Budget):take("lights", 1) < 1 then
			return nil
		end
	elseif (o.lod or Kit.budget.lod(pos, o.mine)) <= K.LodMinimal then
		return nil
	end
	if liveLights >= K.MaxLights then
		return nil
	end
	local g = Kit.findGround(pos, Vector3.yAxis, o.reach or 12)
	local at = if g then g.position + g.normal * (o.height or K.LightHeight) else pos
	local maxRange = math.min(range, K.LightMaxRange)
	local maxBright = math.min(brightness, K.LightMaxBrightness)
	if o.grow and o.grow > 0 then
		return growLight(at, color, maxRange, maxBright, time, o)
	end
	local part = Common.anchor(CFrame.new(at), time + 0.1)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = maxRange
	l.Brightness = maxBright
	l.Shadows = false
	l.Parent = part
	liveLights += 1
	Common.tween(l, time, { Brightness = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	task.delay(time + 0.05, function()
		liveLights -= 1
	end)
	return l
end

-- Pop a grow-mode floor light now (the release frame), instead of waiting for its grow time to end.
-- cancel = true: the cast was cancelled, so it just fades out fast without the pop.
function Kit.popLight(light: PointLight?, cancel: boolean?)
	local st = light and growing[light]
	if st then
		st.request = if cancel then "cancel" else "pop"
	end
end

-- ===== Kit.stage =====

export type Stage = { release: (self: Stage) -> (), pulse: (self: Stage, fov: number?, blur: number?) -> () }

-- opts (defaults from Look.Kit.Stage):
--   dim, desaturate, contrast   how much darker / greyer / harder the world gets (0 = none)
--   tint      Color3 the world is tinted toward (optional, e.g. a cold blue for frost)
--   attack    seconds to dim;  hold: seconds it stays dim before coming back (default 0.3)
--   release   seconds to come back
--   manual    true: stays dim until handle:release() (the charge of a finisher); always ends after MaxTime
--   fov / fovTime, blur / blurTime   the release kick (handle:pulse(), or at the start when not manual)
--   pulse     false: no kick at the start even when not manual
--   from, range   only staged on this screen if the camera is within range of `from`
--   world     0..1: how much darker the LIT world gets through the Lighting service (default 0 = off). This
--             darkens ground, walls and bodies but not Neon, unlit particles or Beams, so the effect itself
--             keeps its full strength (see setWorld above for why the sky and saturation can't do this).
--   worldOnly true: the dim and the tint go through Lighting only (world = Look.Kit.Stage.WorldDim unless
--             given, ColorCorrection brightness 0, tint applied to the world's ambient light); desaturate and
--             contrast still use the ColorCorrection (Roblox has no world-only control for them)
function Kit.stage(opts: any?): Stage
	local o = opts or {}
	local d = K.Stage
	local handle = {}
	local cp = camPos()
	local range = o.range or d.Range
	if o.from and cp and (o.from - cp).Magnitude > range then
		function handle.release() end
		function handle.pulse() end
		return handle :: any
	end
	local worldOnly = o.worldOnly == true
	local s = {
		t0 = os.clock(),
		dim = if worldOnly then 0 else (o.dim or d.Dim),
		world = math.clamp(o.world or (if worldOnly then (d.WorldDim or 0.45) else 0), 0, 0.95),
		worldTint = worldOnly,
		desat = o.desaturate or d.Desaturate,
		contrast = o.contrast or d.Contrast,
		tint = o.tint,
		attack = o.attack or d.Attack,
		hold = o.hold or 0.3,
		release = o.release or d.Release,
		manual = o.manual == true,
		maxTime = math.min(o.maxTime or d.MaxTime, d.MaxTime),
		releasedAt = nil :: number?,
	}
	table.insert(stages, s)
	function handle.release(_self)
		if not s.releasedAt then
			s.releasedAt = os.clock()
		end
	end
	function handle.pulse(_self, fov: number?, blurSize: number?)
		kick(fov or o.fov or d.Fov, o.fovTime or d.FovTime, blurSize or o.blur or d.Blur, o.blurTime or d.BlurTime)
	end
	if not s.manual and o.pulse ~= false then
		handle.pulse(handle)
	end
	return handle :: any
end

-- ===== Kit.removeInOrder =====

local PUFF = {
	ice = function(p: Vector3, s: number, opts)
		Kit.flipBurst(p, "FrostMist", 3, {
			Color = ColorSequence.new(opts.core or WHITE),
			Size = Common.nseq({ { 0, s * 0.5 }, { 1, s * 1.2 } }),
			Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.4, 0.6),
			Speed = NumberRange.new(1, 3),
		}, opts)
		local _, att = Common.anchor(CFrame.new(p), 1)
		Common.shards(att, grant(opts, 5, p), opts.color or WHITE, {
			Size = Common.nseq({ { 0, 0.5 * math.min(s, 3) }, { 1, 0 } }),
			SpreadAngle = Vector2.new(180, 180),
			Speed = NumberRange.new(12, 24),
			Acceleration = Vector3.new(0, -30, 0),
			Lifetime = NumberRange.new(0.25, 0.4),
		})
	end,
	stone = function(p: Vector3, s: number, opts)
		Kit.flipBurst(p, "DustBurst", 2, {
			Color = ColorSequence.new(opts.dark or Color3.fromRGB(120, 112, 104)),
			Size = Common.nseq({ { 0, s * 0.5 }, { 1, s * 1.3 } }),
			Lifetime = NumberRange.new(0.5, 0.8),
		}, opts)
		local _, att = Common.anchor(CFrame.new(p), 1.5)
		Common.rocks(att, grant(opts, 4, p), opts.dark or Color3.fromRGB(110, 104, 98), {
			Size = Common.nseq({ { 0, 0.4 * math.min(s, 3) }, { 1, 0.2 } }),
			SpreadAngle = Vector2.new(180, 180),
			Speed = NumberRange.new(8, 16),
		})
	end,
	energy = function(p: Vector3, _s: number, opts)
		Kit.sparks(p, 8, opts)
	end,
	ember = function(p: Vector3, s: number, opts)
		local _, att = Common.anchor(CFrame.new(p), 1.5)
		Common.burst(att, grant(opts, 8, p), {
			Texture = Common.Tex.Specs,
			Color = Common.seq(opts.core or WHITE, opts.color or Color3.fromRGB(255, 150, 60)),
			Size = Common.nseq({ { 0, 0.2 }, { 1, 0 } }),
			Speed = NumberRange.new(3, 6 + s),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, 6, 0),
			Drag = 2,
			Lifetime = NumberRange.new(0.5, 1),
		})
	end,
	mist = function(p: Vector3, s: number, opts)
		Kit.flipBurst(p, "FrostMist", 3, {
			Color = ColorSequence.new(opts.core or WHITE),
			Size = Common.nseq({ { 0, s * 0.6 }, { 1, s * 1.4 } }),
			Lifetime = NumberRange.new(0.5, 0.8),
		}, opts)
	end,
}

local function boundsOf(obj: Instance): (CFrame?, Vector3?)
	if obj:IsA("BasePart") then
		return obj.CFrame, obj.Size
	elseif obj:IsA("Model") then
		local cf, size = obj:GetBoundingBox()
		return cf, size
	end
	return nil, nil
end

-- A white Neon copy of a part shown for `frames` frames (the "goes white before it pops" beat).
local function whiteBlink(part: BasePart, frames: number, grow: number)
	local f = part:Clone()
	f:ClearAllChildren()
	f.Anchored = true
	f.CanCollide = false
	f.CanQuery = false
	f.CanTouch = false
	f.CastShadow = false
	f.Material = Enum.Material.Neon
	f.Color = WHITE
	f.Transparency = 0
	f.Size = part.Size * grow
	f.CFrame = part.CFrame
	if f:IsA("MeshPart") then
		pcall(function()
			(f :: MeshPart).TextureID = ""
		end)
	end
	f.Parent = Common.Folder
	afterFrames(frames, function()
		f:Destroy()
	end)
end

-- list: parts / models in the order they appeared. interval: seconds between pops (frost reel: 20-70 ms).
-- style: "ice" | "stone" | "energy" | "ember" | "mist". opts: el / color / core / dark, budget, flash (default
-- true), delay (seconds before the first pop). Returns the seconds until the last piece is gone.
function Kit.removeInOrder(list: { Instance }, interval: number, style: string?, opts: any?): number
	local o = table.clone(opts or {})
	local core, rim, dark = elColors(o)
	o.core, o.color, o.dark = core, rim, dark
	local puff = PUFF[style or "mist"] or PUFF.mist
	local start = o.delay or 0
	for i, obj in ipairs(list) do
		task.delay(start + (i - 1) * interval, function()
			if not obj.Parent then
				return
			end
			local cf, size = boundsOf(obj)
			if not cf or not size then
				obj:Destroy()
				return
			end
			local s = math.max(size.X, size.Y, size.Z)
			if o.flash ~= false then
				if obj:IsA("BasePart") then
					whiteBlink(obj, 2, 1.12)
				else
					Kit.starFlash(cf.Position, rim, s * 0.8, 2, { streak = false, pop = false })
				end
			end
			obj:Destroy()
			puff(cf.Position, s, o)
		end)
	end
	return start + math.max(#list - 1, 0) * interval + 0.05
end

-- ===== Kit.conjure / Kit.unconjure =====

export type Conjured = {
	model: Model,
	alive: boolean,
	follow: (() -> CFrame?)?,
	opts: any,
}

local STRIP = {
	"SurfaceAppearance",
	"Decal",
	"Texture",
	"ParticleEmitter",
	"Beam",
	"Trail",
	"PointLight",
	"SpotLight",
	"SurfaceLight",
	"Sound",
	"Highlight",
	"BaseScript",
}

local function setupParts(m: Model)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
		end
	end
end

-- A Neon copy of a model in one colour (no textures, lights or effects).
local function neonCopy(m: Model, color: Color3): Model
	local g = m:Clone()
	for _, d in ipairs(g:GetDescendants()) do
		local strip = false
		for _, cls in ipairs(STRIP) do
			if d:IsA(cls) then
				strip = true
				break
			end
		end
		if strip then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Material = Enum.Material.Neon
			d.Color = color
			if d.Transparency < 1 then
				d.Transparency = 0
			end
			if d:IsA("MeshPart") then
				pcall(function()
					(d :: MeshPart).TextureID = ""
				end)
			end
		end
	end
	g.Name = m.Name .. "_Neon"
	return g
end

-- Hide / show a model's parts and pictures, remembering the original transparencies.
local function hide(m: Model): { [Instance]: number }
	local saved = {}
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") or d:IsA("Decal") then
			saved[d] = (d :: any).Transparency;
			(d :: any).Transparency = 1
		end
	end
	return saved
end

local function show(saved: { [Instance]: number })
	for d, t in pairs(saved) do
		if d.Parent then
			(d :: any).Transparency = t
		end
	end
end

local function toModel(what: any, scale: number?): Model?
	local m: Model
	if typeof(what) == "string" then
		local p = Mesh.clone(what, {})
		if not p then
			return nil
		end
		m = Instance.new("Model")
		p.Parent = m
		m.PrimaryPart = p
	elseif typeof(what) == "Instance" and what:IsA("BasePart") then
		m = Instance.new("Model")
		local p = what:Clone()
		p.Parent = m
		m.PrimaryPart = p
	elseif typeof(what) == "Instance" and what:IsA("Model") then
		m = what:Clone()
	else
		return nil
	end
	setupParts(m)
	if scale and scale ~= 1 then
		m:ScaleTo(m:GetScale() * scale)
	end
	return m
end

-- what: a VfxMeshes name, a BasePart or a Model (copied, not moved). cf: where it sits (its pivot).
-- opts: el / color (the Neon copy cools from white to this), scale, time (grow-in, default 0.12),
--       follow (function() -> CFrame?: stays on a moving hand; nil ends it), flash (default true: star flash),
--       sparks (number, default 0).
-- Returns a handle for Kit.unconjure (handle.model is the real model), or nil if the mesh is missing.
function Kit.conjure(what: any, cf: CFrame, opts: any?): Conjured?
	local o = opts or {}
	local m = toModel(what, o.scale)
	if not m then
		return nil
	end
	local _, rim = elColors(o)
	local where = if o.follow then (o.follow() or cf) else cf
	m:PivotTo(where)
	local ghost = neonCopy(m, WHITE)
	local saved = hide(m)
	m.Parent = Common.Folder
	ghost.Parent = Common.Folder
	local handle: Conjured = { model = m, alive = true, follow = o.follow, opts = o }
	local grow = o.time or 0.12
	local fade = 0.15
	local baseScale = ghost:GetScale()
	local ghostParts = {}
	for _, d in ipairs(ghost:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 1 then
			table.insert(ghostParts, d)
		end
	end
	if o.flash ~= false then
		local _, size = m:GetBoundingBox()
		Kit.starFlash(where.Position, rim, math.max(size.X, size.Y, size.Z) * 1.4)
	end
	if o.sparks and o.sparks > 0 then
		Kit.sparks(where.Position, o.sparks, o)
	end
	local t0 = os.clock()
	local swapped = false
	animate(function(now: number)
		if not handle.alive or not m.Parent then
			ghost:Destroy()
			return false
		end
		local t = now - t0
		local frame = if handle.follow then handle.follow() else nil
		if handle.follow and not frame then
			Kit.unconjure(handle)
			ghost:Destroy()
			return false
		end
		if frame then
			m:PivotTo(frame)
		end
		if t < grow then
			local k = t / grow
			ghost:ScaleTo(baseScale * (0.6 + 0.43 * easeOut(k)))
			local c = if k < 0.3 then WHITE else WHITE:Lerp(rim, (k - 0.3) / 0.7)
			for _, p in ipairs(ghostParts) do
				p.Color = c
			end
		else
			if not swapped then
				swapped = true
				show(saved)
			end
			local k = (t - grow) / fade
			if k >= 1 then
				ghost:Destroy()
				-- keep following after the ghost is gone
				if handle.follow then
					animate(function()
						if not handle.alive or not m.Parent then
							return false
						end
						local f = handle.follow and handle.follow()
						if not f then
							Kit.unconjure(handle)
							return false
						end
						m:PivotTo(f)
						return true
					end)
				end
				return false
			end
			ghost:ScaleTo(baseScale * (1.03 + 0.05 * k))
			for _, p in ipairs(ghostParts) do
				p.Transparency = k
			end
		end
		ghost:PivotTo(frame or m:GetPivot())
		return true
	end)
	return handle
end

-- opts: style "ember" (default) | "ice" | "stone" | "energy" | "mist"; el / color; flash (default true).
function Kit.unconjure(handle: Conjured?, opts: any?)
	if not handle or not handle.alive then
		return
	end
	handle.alive = false
	local m = handle.model
	if not m.Parent then
		return
	end
	local o = table.clone(handle.opts or {})
	for k, v in pairs(opts or {}) do
		o[k] = v
	end
	local core, rim, dark = elColors(o)
	o.core, o.color, o.dark = core, rim, dark
	local puff = PUFF[o.style or "ember"] or PUFF.ember
	local parts = {}
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 1 then
			table.insert(parts, d)
		end
	end
	if o.flash ~= false then
		for _, p in ipairs(parts) do
			whiteBlink(p, 2, 1.06)
		end
	end
	-- break into pieces: one puff per part (at most 6, biggest parts first)
	table.sort(parts, function(a, b)
		return a.Size.Magnitude > b.Size.Magnitude
	end)
	for i = 1, math.min(#parts, 6) do
		local p = parts[i]
		puff(p.Position, math.max(p.Size.X, p.Size.Y, p.Size.Z), o)
	end
	m:Destroy()
end

-- ===== Kit.beam: glowing lines drawn with Beams =====

-- A glowing line between two Attachments (crisp at any length, cheap). Returns its Beams, core first: pass them
-- to Kit.fade to thin them out, or destroy the attachments' part.
-- opts:
--   el / color / core   colours (white core, coloured rim)
--   width      the core's width in studs (default 0.2)
--   soft       nil / "layers" (default): a soft edge faked with stacked beams: white core, the rim colour twice
--                as wide, a faint halo `halo` times as wide (no texture needed, reads with any graphics)
--              "glow": the GlowSoft texture (Config.Vfx.Textures) stretched along the beam: bright in the middle,
--                soft at the edges AND both ends. For short glows, lens streaks and sword glints, not long lines.
--              "none": only the solid white core and the rim copy
--   halo       halo width multiplier (default 4);  alpha: base transparency (default 0)
--   transparency  a NumberSequence along the length (overrides alpha on every layer, layers stay relative)
--   faceCamera (default true), segments (default 1; raise for curves), curve0 / curve1 (CurveSize0/1),
--   taper      Width1 = Width0 × taper (default 1);  brightness (Beam.Brightness, default 1)
--   parent     where the Beams go (default a0's parent)
function Kit.beam(a0: Attachment, a1: Attachment, opts: any?): { Beam }
	local o = opts or {}
	local core, rim = elColors(o)
	local w = o.width or 0.2
	local alpha = o.alpha or 0
	local parent = o.parent or a0.Parent
	local beams: { Beam } = {}
	local function make(width: number, color: Color3, extra: number, texture: string?, z: number)
		local b = Instance.new("Beam")
		b.Attachment0 = a0
		b.Attachment1 = a1
		b.FaceCamera = o.faceCamera ~= false
		b.Width0 = width
		b.Width1 = width * (o.taper or 1)
		b.Segments = o.segments or 1
		b.CurveSize0 = o.curve0 or 0
		b.CurveSize1 = o.curve1 or 0
		b.LightEmission = 1
		b.LightInfluence = 0
		pcall(function()
			(b :: any).Brightness = o.brightness or 1
		end)
		b.Color = ColorSequence.new(color)
		if o.transparency then
			local keys = {}
			for _, kp in ipairs((o.transparency :: NumberSequence).Keypoints) do
				table.insert(keys, NumberSequenceKeypoint.new(kp.Time, math.clamp(kp.Value + extra, 0, 1)))
			end
			b.Transparency = NumberSequence.new(keys)
		else
			b.Transparency = NumberSequence.new(math.clamp(alpha + extra, 0, 1))
		end
		b.ZOffset = z
		if texture then
			b.Texture = texture
			b.TextureMode = Enum.TextureMode.Stretch
			b.TextureLength = 1
		end
		b.Parent = parent
		table.insert(beams, b)
	end
	if o.soft == "glow" then
		local glow = tex("GlowSoft") or Common.Tex.Glow
		make(w * 2, core, 0, glow, 0.02)
		make(w * (o.halo or 4), rim, 0.15, glow, 0)
	else
		make(w, core, 0, nil, 0.02)
		make(w * 2, rim, 0.35, nil, 0.01)
		if o.soft ~= "none" then
			make(w * (o.halo or 4), rim, 0.78, nil, 0)
		end
	end
	return beams
end

-- One hair-thin glowing Beam between two points in a part's own space (helper for the rune fallback).
local function lineBeam(holderPart: BasePart, a: Vector3, b: Vector3, width: number, color: Color3, alpha: number): Beam
	local p0 = Instance.new("Attachment")
	p0.Position = a
	p0.Parent = holderPart
	local p1 = Instance.new("Attachment")
	p1.Position = b
	p1.Parent = holderPart
	local bm = Instance.new("Beam")
	bm.Attachment0 = p0
	bm.Attachment1 = p1
	bm.FaceCamera = true
	bm.Width0 = width
	bm.Width1 = width
	bm.Segments = 1
	bm.LightEmission = 1
	bm.LightInfluence = 0
	bm.Color = ColorSequence.new(color)
	bm.Transparency = NumberSequence.new(alpha)
	bm.Parent = holderPart
	return bm
end

-- A circle of `n` beam segments lying in a part's XZ plane.
local function beamCircle(
	holderPart: BasePart,
	radius: number,
	n: number,
	width: number,
	color: Color3,
	alpha: number,
	out: { Beam }
)
	for i = 0, n - 1 do
		local a, b = i / n * math.pi * 2, (i + 1) / n * math.pi * 2
		table.insert(
			out,
			lineBeam(
				holderPart,
				Vector3.new(math.cos(a) * radius, 0, math.sin(a) * radius),
				Vector3.new(math.cos(b) * radius, 0, math.sin(b) * radius),
				width,
				color,
				alpha
			)
		)
	end
end

-- ===== Kit.groundMark =====

export type Mark = { stop: (self: Mark) -> () }

-- A frame on the ground: Y = normal, Z (look) along `dir` when given, else a random turn.
local function groundFrame(pos: Vector3, normal: Vector3, dir: Vector3?): CFrame
	local n = normal.Unit
	local fwd = dir and (dir - n * dir:Dot(n))
	if not fwd or fwd.Magnitude < 1e-3 then
		local a = math.random() * math.pi * 2
		local ref = if math.abs(n.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
		local r = ref:Cross(n).Unit
		local b = n:Cross(r)
		fwd = r * math.cos(a) + b * math.sin(a)
	end
	local look = (fwd :: Vector3).Unit
	local right = look:Cross(n)
	return CFrame.fromMatrix(pos, right, n, -look)
end

-- Neon colour cooling (coolColor: white -> colour -> dim ember -> near-black) over `time`, on every given part,
-- while the parts get thinner: they sink flat (Y, the raised crack lines) and turn more transparent.
local function cool(parts: { BasePart }, hot: Color3, color: Color3, dark: Color3, time: number)
	local t0 = os.clock()
	local sizes, alphas = {}, {}
	for i, p in ipairs(parts) do
		sizes[i], alphas[i] = p.Size, p.Transparency
	end
	animate(function(now: number)
		local k = math.min((now - t0) / math.max(time, 0.01), 1)
		local c = coolColor(k, hot, color, dark)
		local thin = if k < 0.15 then 0 else (k - 0.15) / 0.85
		for i, p in ipairs(parts) do
			if p.Parent then
				p.Color = c
				local s = sizes[i]
				p.Size = Vector3.new(s.X, s.Y * (1 - 0.7 * thin), s.Z)
				p.Transparency = alphas[i] + (1 - alphas[i]) * 0.55 * thin
			end
		end
		return k < 1
	end)
end

local function fadeLater(parts: { BasePart }, after: number, fadeTime: number)
	task.delay(after, function()
		for _, p in ipairs(parts) do
			if p.Parent then
				Common.tween(p, fadeTime, { Transparency = 1 }, Enum.EasingStyle.Sine)
			end
		end
	end)
	for _, p in ipairs(parts) do
		Common.cleanup(p, after + fadeTime + 0.1)
	end
end

-- Dark cracks (Ground.crack) plus their hot glow, cooling white -> colour -> dim ember -> near-black (coolColor) over coolTime,
-- then the glow fades away (the dark cracks stay for `life`). Ground.crack's own glow only fades, never darkens.
local function coolingCracks(
	look,
	size: number,
	hot: Color3,
	color: Color3,
	dark: Color3,
	coolTime: number,
	life: number,
	tint: Color3?
)
	local variant = if math.random() < 0.5 then "A" else "B"
	local plate = Ground.crack(look.position, look.normal, size, { life = life, variant = variant, tint = tint })
	local glowTex = Common.Tex["Crack" .. variant .. "Glow"]
	if not plate or not glowTex then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.LightInfluence = 0
	gui.Brightness = 4
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.Adornee = plate
	gui.Parent = plate
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Image = glowTex
	img.ImageColor3 = hot
	img.Parent = gui
	local fadeOut = 0.4
	local t0 = os.clock()
	animate(function(now: number)
		if not gui.Parent then
			return false
		end
		local t = now - t0
		local k = math.min(t / math.max(coolTime, 0.01), 1)
		img.ImageColor3 = coolColor(k, hot, color, dark)
		gui.Brightness = 4 - 3.4 * k -- (the glow itself dims as it cools, not just its colour)
		local thin = if k < 0.15 then 0 else (k - 0.15) / 0.85
		img.ImageTransparency = 0.5 * thin -- thinning: the glowing lines fade toward the dark cracks under them
		if t > coolTime then
			local f = math.min((t - coolTime) / fadeOut, 1)
			img.ImageTransparency = 0.5 + 0.5 * f
			if f >= 1 then
				gui:Destroy()
				return false
			end
		end
		return true
	end)
end

local MARK = {}

-- opts: el / color / dark, dir (Vector3: the gouge runs along it), life, coolTime (default 1.5)
function MARK.gouge(look, size: number, o): Mark
	local _, rim, dark = elColors(o)
	local life = o.life or Config.Vfx.Ground.MarkTime
	local fadeTime = Config.Vfx.Ground.FadeTime
	local coolTime = o.coolTime or 1.5
	if Mesh.has("Gouge") then
		local cf = groundFrame(look.position + look.normal * 0.02, look.normal, o.dir)
		local made = {}
		local g = Mesh.clone("Gouge", { Material = Enum.Material.SmoothPlastic, CFrame = cf })
		if g then
			g.Size *= size / math.max(g.Size.Z, 1e-3)
			g.Color = look.color:Lerp(BLACK, 0.6)
			table.insert(made, g)
		end
		local cracks = Mesh.clone("GougeCracks", { Material = Enum.Material.Neon, CFrame = cf, Color = WHITE })
		if cracks then
			cracks.Size *= size / math.max(cracks.Size.Z, 1e-3)
			table.insert(made, cracks)
			cool({ cracks }, WHITE, rim, dark, coolTime)
			fadeLater({ cracks }, coolTime, 0.4)
		end
		fadeLater(made, life, fadeTime)
		Ground.scorch(look.position, look.normal, size * 0.8, life, 0.35)
	else
		coolingCracks(look, size, WHITE, rim, dark, coolTime, life)
		Ground.scorch(look.position, look.normal, size * 0.7, life, 0.3)
	end
	return { stop = function() end } :: any
end

function MARK.frost(look, size: number, o): Mark
	local core, rim, dark = elColors(o)
	local life = o.life or Config.Vfx.Ground.MarkTime
	if o.coolDark then -- opt-in: the glow cools on to the dark colour instead of just fading
		coolingCracks(look, size, core, rim, dark, o.coolTime or 1.2, life, rim:Lerp(WHITE, 0.4))
	else
		Ground.crack(look.position, look.normal, size, {
			tint = rim:Lerp(WHITE, 0.4),
			glow = rim,
			glowCore = core,
			glowTime = o.coolTime or 1.2,
			life = life,
		})
	end
	-- frost mist lying flat on the ground, spilling outward
	local _, att = Common.anchor(CFrame.lookAt(look.position, look.position + look.normal), 2)
	Kit.flipBurst(att, "FrostMist", 6, {
		Color = ColorSequence.new(core),
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(85, 85),
		Speed = NumberRange.new(size * 0.4, size * 0.8),
		Drag = 4,
		Size = Common.nseq({ { 0, size * 0.25 }, { 1, size * 0.5 } }),
		Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.8, 1.2),
	}, o)
	return { stop = function() end } :: any
end

function MARK.magma(look, size: number, o): Mark
	local life = o.life or Config.Vfx.Ground.MarkTime
	local hot = o.core or Color3.fromRGB(255, 240, 190)
	local color = o.color or (o.el and o.el.Primary) or Color3.fromRGB(255, 110, 30)
	local dark = o.dark or (o.el and o.el.Dark) or color:Lerp(BLACK, 0.8)
	Ground.scorch(look.position, look.normal, size * 1.1, life, 0.1)
	coolingCracks(look, size, hot, color, dark, o.coolTime or 1.6, life)
	local _, att = Common.anchor(CFrame.lookAt(look.position, look.position + look.normal), 2.5)
	Common.burst(att, grant(o, 14, look.position), { -- embers rising off the hot ground
		Texture = Common.Tex.Specs,
		Color = Common.seq(hot, color),
		Size = Common.nseq({ { 0, 0.2 }, { 1, 0 } }),
		Speed = NumberRange.new(3, 9),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(50, 50),
		Acceleration = Vector3.new(0, 5, 0),
		Lifetime = NumberRange.new(0.8, 1.6),
		Shape = Enum.ParticleEmitterShape.Disc,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	})
	return { stop = function() end } :: any
end

-- The telegraph circle for area attacks (look rule 10). Fades in fast (0.1 s), turns slowly, stays until
-- handle:stop() or opts.life, then thins out. opts: el / color, life (default 1.5), spin (radians/s, 0.6).
function MARK.rune(look, size: number, o): Mark
	local _, rim = elColors(o)
	local life = o.life or 1.5
	local spin = o.spin or 0.6
	local cf0 = groundFrame(look.position + look.normal * 0.06, look.normal, nil)
	local runeTex = tex("RuneCircle")
	local parts: { BasePart } = {}
	local runeBeams: { Beam } = {}
	local beamWidths: { [Beam]: number } = {}
	local image: ImageLabel? = nil
	if runeTex then
		local p = Common.part({ Size = Vector3.new(size, 0.05, size), CFrame = cf0, Transparency = 1 })
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Top
		gui.LightInfluence = 0
		gui.Brightness = 2
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = math.clamp(512 / size, 4, 50)
		gui.Adornee = p
		gui.Parent = p
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(1, 1)
		img.Image = runeTex
		img.ImageColor3 = rim
		img.ImageTransparency = 1
		img.Parent = gui
		Common.tween(img, 0.1, { ImageTransparency = 0 })
		image = img
		table.insert(parts, p)
	else
		-- no rune texture: a rune drawn with hair-thin Beams (crisp at any size, unlike a scaled ring mesh):
		-- a bright outer circle, a fainter inner one, ticks between them and two crossed triangles inside
		local p = Common.part({ Size = Vector3.one * 0.2, CFrame = cf0, Transparency = 1 })
		table.insert(parts, p)
		local r = size / 2
		local w = math.clamp(size * 0.012, 0.08, 0.3)
		local segs = math.clamp(math.floor(size * 1.2), 24, 48)
		beamCircle(p, r, segs, w, WHITE:Lerp(rim, 0.5), 0.1, runeBeams)
		beamCircle(p, r * 0.86, segs, w * 0.6, rim, 0.4, runeBeams)
		for i = 0, 11 do -- ticks between the circles, every other one long
			local a = i / 12 * math.pi * 2
			local d = Vector3.new(math.cos(a), 0, math.sin(a))
			local inner = if i % 2 == 0 then 0.76 else 0.86
			table.insert(runeBeams, lineBeam(p, d * r * inner, d * r, w * 0.6, rim, 0.35))
		end
		for tri = 0, 1 do -- two crossed triangles on the inner circle
			for i = 0, 2 do
				local a = (i / 3 + tri / 6) * math.pi * 2
				local b = ((i + 1) / 3 + tri / 6) * math.pi * 2
				local ri = r * 0.7
				table.insert(
					runeBeams,
					lineBeam(
						p,
						Vector3.new(math.cos(a) * ri, 0, math.sin(a) * ri),
						Vector3.new(math.cos(b) * ri, 0, math.sin(b) * ri),
						w * 0.5,
						rim,
						0.5
					)
				)
			end
		end
		for _, bm in ipairs(runeBeams) do
			beamWidths[bm] = bm.Width0
		end
	end
	local t0 = os.clock()
	local stopping: number? = nil
	local handle = {}
	function handle.stop(_self)
		if not stopping then
			stopping = os.clock()
		end
	end
	local sizes = {}
	for i, p in ipairs(parts) do
		sizes[i] = p.Size
	end
	animate(function(now: number)
		local t = now - t0
		if not stopping and t >= life then
			stopping = now
		end
		local out = if stopping then (now - stopping) / 0.18 else 0
		if out >= 1 then
			for _, p in ipairs(parts) do
				p:Destroy()
			end
			return false
		end
		local cf = cf0 * CFrame.Angles(0, t * spin, 0)
		for i, p in ipairs(parts) do
			p.CFrame = cf
			if out > 0 then -- the exit: rings get thinner (flatter) and fade, the picture fades
				local s = sizes[i]
				p.Size = Vector3.new(s.X * (1 + 0.08 * out), s.Y * (1 - out * 0.9), s.Z * (1 + 0.08 * out))
				if p:IsA("MeshPart") then
					p.Transparency = math.max(p.Transparency, out)
				end
			end
		end
		if image and out > 0 then
			image.ImageTransparency = out
		end
		if out > 0 then -- the beam rune's exit: every line thins out
			for bm, w0 in pairs(beamWidths) do
				bm.Width0 = w0 * (1 - out)
				bm.Width1 = bm.Width0
			end
		end
		return true
	end)
	return handle :: any
end

-- kind: "gouge" | "frost" | "magma" | "rune". pos: near the ground (it finds the floor under it).
-- size: studs across. opts: el / color / core / dark, dir, life, coolTime, budget. Returns a handle with
-- :stop() (only the rune uses it), or nil if there is no ground under pos.
function Kit.groundMark(kind: string, pos: Vector3, normal: Vector3?, size: number, opts: any?): Mark?
	local o = opts or {}
	local look = Kit.findGround(pos, normal or Vector3.yAxis, o.reach or 8)
	if not look then
		return nil
	end
	local fn = MARK[kind]
	if not fn then
		warn("[Fx.Kit] unknown ground mark: " .. tostring(kind))
		return nil
	end
	return fn(look, size, o)
end

-- ===== Kit.crystalGlow =====

export type Glow = {
	heat: (self: Glow, time: number?) -> (),
	cool: (self: Glow, time: number?) -> (),
	stop: (self: Glow) -> (),
}

local function collectParts(what: any, out: { BasePart })
	if typeof(what) == "table" then
		for _, w in ipairs(what) do
			collectParts(w, out)
		end
	elseif typeof(what) == "Instance" then
		if what:IsA("BasePart") then
			table.insert(out, what) -- (not its children: a Neon shell parented to it is the caller's own layer)
		elseif what:IsA("Model") then
			for _, d in ipairs(what:GetDescendants()) do
				if d:IsA("BasePart") then
					table.insert(out, d)
				end
			end
		end
	end
end

-- The emissive cooling of FrostNova's crystals / ThunderSlam's cracks, reusable: white-hot on frame one, cools to
-- the element colour, and (with coolTime) on to dark. parts: a BasePart, a Model or a list of them.
-- Parts with a SurfaceAppearance glow through its emissive (EmissiveStrength / EmissiveTint; the mask is the
-- texture's own colour map, so its bright edges glow most). Parts without one get their Color animated instead
-- (give those Neon material yourself).
-- opts: el / core / color / dark   colours (white-hot -> color -> dark)
--       hot       EmissiveStrength at the flash (default 7: overexposed white)
--       hold      EmissiveStrength once it has cooled to the colour (default 1.6)
--       flash     seconds it stays fully white first (default 0.05)
--       toColor   seconds from white to the colour (default 0.22)
--       coolTime  seconds from the colour on to dark (default nil: stays at the colour until :cool())
--       endStrength  EmissiveStrength when dark (default 0)
--       mask      false = don't set EmissiveMaskContent (the whole surface glows evenly)
-- handle:heat(time?)  ramps back up to white-hot (the exit beat just before a crystal pops; default 0.15 s)
-- handle:cool(time?)  cools to dark now (default 1 s);  handle:stop()  freezes it where it is
function Kit.crystalGlow(parts: any, opts: any?): Glow
	local o = opts or {}
	local core, rim, dark = elColors(o)
	local hot = o.hot or 7
	local holdS = o.hold or 1.6
	local endS = o.endStrength or 0
	local list: { BasePart } = {}
	collectParts(parts, list)
	local targets = {}
	for _, p in ipairs(list) do
		local sa = p:FindFirstChildOfClass("SurfaceAppearance")
		local ok = false
		if sa then
			ok = pcall(function()
				local l = sa :: any
				if o.mask ~= false and l.ColorMap ~= "" then
					l.EmissiveMaskContent = Content.fromUri(l.ColorMap)
				end
				l.EmissiveStrength = hot
				l.EmissiveTint = WHITE
			end)
		end
		table.insert(targets, { part = p, look = if ok then sa else nil })
	end
	local curS, curC = hot, WHITE
	local function apply(s: number, c: Color3)
		for _, t in ipairs(targets) do
			if t.part.Parent then
				if t.look then
					local ok = pcall(function()
						local l = t.look :: any
						l.EmissiveStrength = s
						l.EmissiveTint = c
					end)
					if not ok then
						t.look = nil
					end
				else
					t.part.Color = c
				end
			end
		end
	end
	type Seg = { dur: number, s1: number, c1: Color3, easeIn: boolean? }
	local queue: { Seg } = {}
	local seg: Seg? = nil
	local segT0, s0, c0 = 0, curS, curC
	local running, stopped = false, false
	local function run()
		if running or stopped then
			return
		end
		running = true
		animate(function(now: number)
			if stopped then
				running = false
				return false
			end
			if not seg then
				seg = table.remove(queue, 1)
				if not seg then
					running = false
					return false
				end
				segT0, s0, c0 = now, curS, curC
			end
			local sg = seg :: Seg
			local k = if sg.dur > 0 then math.min((now - segT0) / sg.dur, 1) else 1
			local e = if sg.easeIn then k * k else 1 - (1 - k) ^ 2
			curS = s0 + (sg.s1 - s0) * e
			curC = c0:Lerp(sg.c1, e)
			apply(curS, curC)
			if k >= 1 then
				seg = nil
			end
			for _, t in ipairs(targets) do
				if t.part.Parent then
					return true
				end
			end
			running = false
			return false
		end)
	end
	table.insert(queue, { dur = o.flash or 0.05, s1 = hot, c1 = WHITE })
	table.insert(queue, { dur = o.toColor or 0.22, s1 = holdS, c1 = rim })
	-- cooling on: colour -> dim ember -> near-black (never holds a vivid colour, see coolColor)
	local function pushCool(t: number)
		table.insert(queue, { dur = t * 0.4, s1 = holdS * 0.35, c1 = emberOf(rim, dark) })
		table.insert(queue, { dur = t * 0.6, s1 = endS, c1 = coolEndOf(dark) })
	end
	if o.coolTime then
		pushCool(o.coolTime)
	end
	apply(curS, curC) -- frame one: white-hot
	run()
	local handle = {}
	function handle.heat(_self, time: number?)
		table.clear(queue)
		seg = nil
		table.insert(queue, { dur = time or 0.15, s1 = hot * 0.7, c1 = core:Lerp(WHITE, 0.5), easeIn = true })
		run()
	end
	function handle.cool(_self, time: number?)
		table.clear(queue)
		seg = nil
		pushCool(time or 1)
		run()
	end
	function handle.stop(_self)
		stopped = true
	end
	return handle :: any
end

-- ===== Kit.impact =====

-- default burst flipbook per element (others get none: star, painted glow, sparks and ring still read)
local IMPACT_FLIP = {
	Fire = "FireBurstHD",
	Frost = "FrostMist",
	Lightning = "ElectricSplash",
	Earth = "DustBurst",
}
local OWN_COLOURS = { FireBurstHD = true, FireLoop = true, ExplosionHD = true } -- sheets that carry their own colours
local DUST = Color3.fromRGB(150, 140, 125)

local function elementName(el): string?
	if not el then
		return nil
	end
	for name, e in pairs(Config.Spells.Elements) do
		if e == el then
			return name
		end
	end
	return nil
end

-- The burst's emitter settings per flipbook (taken from the approved Fireball / ThunderSlam / FrostNova hits).
local function impactFlipProps(name: string, s: number, core: Color3, rim: Color3): (number, { [string]: any })
	if name == "ElectricSplash" then
		return 3,
			{
				Color = Common.seq(WHITE, rim),
				Size = Common.nseq({ { 0, 6 * s }, { 1, 9 * s } }),
				Lifetime = NumberRange.new(0.1, 0.14),
				Speed = NumberRange.new(0),
				Brightness = 3,
				ZOffset = 1,
			}
	elseif name == "FrostMist" then
		return 6,
			{
				Color = ColorSequence.new(core),
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(80, 80),
				Speed = NumberRange.new(4 * s, 10 * s),
				Drag = 4,
				Size = Common.nseq({ { 0, 3 * s }, { 1, 7 * s } }),
				Transparency = Common.nseq({ { 0, 0.2 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 0.9),
			}
	elseif name == "DustBurst" then
		return 8,
			{
				Color = ColorSequence.new(rim:Lerp(DUST, 0.65)),
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(85, 85),
				Speed = NumberRange.new(6 * s, 14 * s),
				Drag = 4,
				Size = Common.nseq({ { 0, 3 * s }, { 1, 7 * s } }),
				Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.8, 1.2),
			}
	end
	-- fire-like (and any other sheet): full size on frame one, rolling outward over the half-sphere
	return 10,
		{
			Color = if OWN_COLOURS[name]
				then ColorSequence.new(WHITE, WHITE:Lerp(rim, 0.3)) -- own colours: tint near white (orange on orange goes muddy)
				else Common.seq(core, rim),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(90, 90),
			Speed = NumberRange.new(5 * s, 14 * s),
			Drag = 6,
			Acceleration = Vector3.new(0, 5, 0),
			Size = Common.nseq({ { 0, 6 * s }, { 0.4, 9 * s }, { 1, 11 * s } }),
			Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 0.8),
			LightEmission = 0.55,
			Brightness = 1.5,
			ZOffset = 0.5,
		}
end

-- One call for a good painted-glow hit, built from the approved Fireball / ThunderSlam hits:
--   frame 1   star flash, painted glow mass (white-hot -> colour in 0.25 s), flipbook burst, floor light,
--             hit overlay, ground mark
--   +35 ms    streak sparks along the normal
--   +60 ms    a thin shock ring racing over the surface (fades by thinning)
--   +150 ms   embers drifting up        +200 ms  the dark smoke neighbour rising (lod >= 0.5)
-- at: the hit point on the surface. opts:
--   el (colours) / color / core / dark;  normal (default up);  size (1 = a Fireball hit; scales everything)
--   lift      studs the blast sits off the surface (default 1.3 * size)
--   flip      flipbook name for the burst (default by element: Fire FireBurstHD, Frost FrostMist, Lightning
--             ElectricSplash, Earth DustBurst, others none); false = none.  flipCount, flipProps (override)
--   glow      false = no painted glow mass;  sparks: count (default 40, 0 = none);  sparkOpts (override)
--   ring      false = no shock ring;  embers: count (default 16, 0 = none);  smoke: false = no dark smoke
--   light     false = no floor light;  lightRange (14 * size), lightBrightness (2.2), lightTime (0.55)
--   mark      ground mark kind ("gouge" | "magma" | "frost" | ...), markSize (6.5 * size), markOpts; dir
--   victim    a body for Kit.hitOverlay (overlayColor, default the rim colour)
--   sound     a Config.Sounds name;  shake: strength (0.3 for a Fireball)
--   budget / mine   (a new per-cast budget is made when none is given)
-- Returns the budget it used (so you can add your own layers from what is left).
function Kit.impact(at: Vector3, opts: any?): Budget
	local o = opts or {}
	local core, rim, dark = elColors(o)
	local el = o.el
	local s = o.size or 1
	local n = if o.normal and o.normal.Magnitude > 1e-3 then o.normal.Unit else Vector3.yAxis
	local budget: Budget = o.budget or Kit.budget.new(at, o.mine)
	local bo = { budget = budget }
	local center = at + n * (o.lift or 1.3 * s)
	local _, att = Common.anchor(CFrame.lookAt(center, center + n), 3)

	-- frame 1: the peak
	Kit.starFlash(center, rim, 11 * s, 3, { pop = o.pop })
	if o.glow ~= false then
		local g = grant(bo, 2, at)
		if g > 0 then
			Common.burst(att, g, {
				Texture = Common.Tex.Glow,
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, core),
					ColorSequenceKeypoint.new(0.25, core:Lerp(rim, 0.5)),
					ColorSequenceKeypoint.new(0.6, rim),
					ColorSequenceKeypoint.new(1, rim:Lerp(dark, 0.55)),
				}),
				Brightness = 1.5,
				Size = Common.nseq({ { 0, 8 * s }, { 1, 11 * s } }),
				Transparency = Common.nseq({ { 0, 0.15 }, { 0.5, 0.5 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.25),
				ZOffset = 0.5,
			})
		end
	end
	local flipName = if o.flip == false then nil else (o.flip or IMPACT_FLIP[elementName(el) or ""])
	if flipName then
		local count, props = impactFlipProps(flipName, s, core, rim)
		for k, v in pairs(o.flipProps or {}) do
			props[k] = v
		end
		Kit.flipBurst(att, flipName, o.flipCount or count, props, bo)
	end
	if o.light ~= false then
		Kit.floorLight(
			at,
			(el and el.Light) or rim,
			o.lightRange or 14 * s,
			o.lightBrightness or 2.2,
			o.lightTime or 0.55,
			bo
		)
	end
	if o.victim then
		Kit.hitOverlay(o.victim, o.overlayColor or rim)
	end
	if o.mark then
		local mo = { el = el, color = o.color, core = o.core, dark = o.dark, dir = o.dir, budget = budget }
		for k, v in pairs(o.markOpts or {}) do
			mo[k] = v
		end
		Kit.groundMark(o.mark, at, n, o.markSize or 6.5 * s, mo)
	end
	if o.sound then
		Common.sound(o.sound, at)
	end
	if o.shake then
		Common.shake(o.shake, 0.22, at, 35)
	end

	-- +35 ms: streak sparks spray out of the blast
	local sparks = o.sparks or 40
	if sparks > 0 then
		task.delay(0.035, function()
			local so = {
				el = el,
				color = o.color,
				core = o.core,
				dir = n,
				spread = 80,
				speed = { 45 * math.sqrt(s), 95 * math.sqrt(s) },
				life = { 0.18, 0.4 },
				gravity = 50,
				size = 0.26,
				budget = budget,
			}
			for k, v in pairs(o.sparkOpts or {}) do
				so[k] = v
			end
			Kit.sparks(center, sparks, so)
		end)
	end
	-- +60 ms: a thin shock ring races over the surface
	if o.ring ~= false and Mesh.has("RingThin") then
		task.delay(0.06, function()
			Mesh.play("RingThin", {
				cf = Mesh.up(at + n * 0.15, n),
				scale = Vector3.new(1.5 * s, 4, 1.5 * s),
				grow = Vector3.new(5.5, 0.15, 5.5),
				time = 0.3,
				hold = 0.1,
				color = (el and el.Secondary) or rim,
				alpha = { 0, 1 },
			})
		end)
	end
	-- +150 ms: embers drifting up
	local embers = o.embers or 16
	if embers > 0 and budget.lod >= 0.5 then
		task.delay(0.15, function()
			local p = Kit.flip("EmberSpecks", {
				Color = Common.seq(core, (el and el.Secondary) or rim, rim),
				LightEmission = 1,
				Brightness = 2,
				Size = Common.nseq({ { 0, 0.18 }, { 0.6, 0.1 }, { 1, 0 } }),
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(60, 60),
				Speed = NumberRange.new(3, 9),
				Drag = 1,
				Acceleration = Vector3.new(0, 3, 0),
				Lifetime = NumberRange.new(0.8, 1.6),
			})
			if not Kit.hasFlip("EmberSpecks") then -- the fallback (Specs) is a single dot: no grid
				p.FlipbookLayout = Enum.ParticleFlipbookLayout.None
				p.FlipbookMode = nil
			end
			local k = grant(bo, embers, at)
			if k > 0 then
				Common.burst(att, k, p)
			end
		end)
	end
	-- +200 ms: the dark smoke neighbour rises behind it (it must not cover the hot core)
	if o.smoke ~= false and budget.lod >= 0.5 then
		task.delay(0.2, function()
			Kit.flipBurst(at + n * 2.5 * s, "SmokeRoll", 6, {
				Color = Common.seq(dark, dark:Lerp(Color3.fromRGB(70, 66, 64), 0.5)),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(28, 28),
				Speed = NumberRange.new(4 * s, 10 * s),
				Drag = 1.2,
				Acceleration = Vector3.new(0, 4, 0),
				Size = Common.nseq({ { 0, 3 * s }, { 1, 8 * s } }),
				Transparency = Common.nseq({ { 0, 0.7 }, { 0.25, 0.35 }, { 0.6, 0.5 }, { 1, 1 } }),
				Lifetime = NumberRange.new(1.2, 1.8),
				ZOffset = -1.5,
			}, bo)
		end)
	end
	return budget
end

-- ===== misc =====

-- Is this effect yours (or aimed at you)? Use for budget `mine`.
function Kit.isMine(caster: Instance?, victim: Instance?): boolean
	local me = Players.LocalPlayer.Character
	return me ~= nil and (caster == me or victim == me)
end

return Kit
