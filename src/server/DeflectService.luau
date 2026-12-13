-- Block as a timed deflect (W-032): pressing F sends a wave of wind flying forward for a short
-- time. The server keeps a list of the waves in flight; flying spells (Bolt) check every frame
-- whether they touched an enemy wave and, if so, are deflected. Spells that hit the body
-- directly (Gust, Slam) are deflected by HitService if they come from the front while the
-- wave is out (the "BlockUntil" attribute).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(script.Parent.Remotes)

local DeflectService = {}

type Wave = { owner: Model, start: Vector3, dir: Vector3, t0: number, ends: number }
local waves: { Wave } = {}

local function now()
	return workspace:GetServerTimeNow()
end

local function block()
	return Config.Spells.List.Block
end

-- Where the middle of a wave is right now.
local function center(w: Wave, t: number): Vector3
	return w.start + w.dir * block().WaveSpeed * (t - w.t0)
end

-- Send a deflect wave out from this character, facing `dir` (flattened). Used by players and
-- training dummies.
function DeflectService.cast(char: Model, root: BasePart, dir: Vector3, spellId: string, seq: number)
	local spell = block()
	local flatDir = Vector3.new(dir.X, 0, dir.Z)
	flatDir = if flatDir.Magnitude > 1e-3 then flatDir.Unit else root.CFrame.LookVector
	local t = now()
	local start = root.Position + Vector3.new(0, 0.5, 0) + flatDir * spell.WaveStart
	table.insert(waves, { owner = char, start = start, dir = flatDir, t0 = t, ends = t + spell.Duration })
	char:SetAttribute("BlockUntil", t + spell.Duration)
	Remotes.SpellFx:FireAllClients("BlockUp", {
		caster = char,
		spell = spellId,
		duration = spell.Duration,
		origin = start,
		dir = flatDir,
		seq = seq,
	})
end

-- Did a flying spell moving from `from` to `to` touch a wave that isn't the caster's own?
-- Returns the wave's owner and the point where they met.
function DeflectService.catch(caster: Model, from: Vector3, to: Vector3): (Model?, Vector3?)
	local t = now()
	local r = block().WaveRadius
	local seg = to - from
	local len = seg.Magnitude
	for i = #waves, 1, -1 do
		local w = waves[i]
		if t > w.ends or w.owner.Parent == nil then
			table.remove(waves, i)
		elseif w.owner ~= caster then
			local c = center(w, t)
			-- closest point on the spell's path this frame to the wave's middle
			local k = if len > 1e-3 then math.clamp((c - from):Dot(seg) / (len * len), 0, 1) else 0
			local p = from + seg * k
			if (p - c).Magnitude <= r then
				return w.owner, p
			end
		end
	end
	-- an enemy Dome (Technique Orb + Wall) the spell flies into from outside
	local owner, at = DeflectService.catchDome(caster, from, to)
	if owner then
		return owner, at
	end
	return nil, nil
end

-- ===== Dome (Rare Technique, Orb + Wall; Wizard Combo Spells §5: "a bubble around you that stops spells for a
-- moment"; W-034: still an attack-slot spell). Forms/Dome.luau raises it. While it stands, every enemy spell that
-- comes at its owner from outside the bubble is stopped on its surface: flying spells and beams here (catch), spells
-- that hit the body directly in HitService.isBlocked (domeBlocks). The bubble moves with its owner.
type Dome = { owner: Model, spellId: string, radius: number, ends: number, healed: number, lastHeal: number }
local domes: { [Model]: Dome } = {}

function DeflectService.addDome(owner: Model, spellId: string, radius: number, duration: number)
	local t = now()
	domes[owner] =
		{ owner = owner, spellId = spellId, radius = radius, ends = t + duration, healed = 0, lastHeal = -99 }
	owner:SetAttribute("DomeUntil", t + duration)
end

-- The owner's standing dome: its centre and radius (nil when there is none).
function DeflectService.domeOf(owner: Model): (Vector3?, number?, string?)
	local d = domes[owner]
	if not d then
		return nil, nil, nil
	end
	local root = owner:FindFirstChild("HumanoidRootPart") :: BasePart?
	if now() > d.ends or owner.Parent == nil or not root then
		domes[owner] = nil
		return nil, nil, nil
	end
	return root.Position, d.radius, d.spellId
end

-- Does a dome stop a spell aimed at its owner from `from`? (only from outside the bubble)
function DeflectService.domeBlocks(victim: Model, from: Vector3): boolean
	local c, r = DeflectService.domeOf(victim)
	return c ~= nil and (from - c).Magnitude > (r :: number) - 0.5
end

-- The first enemy dome the segment a -> b enters from outside, and where it touches the bubble.
function DeflectService.catchDome(caster: Model, a: Vector3, b: Vector3): (Model?, Vector3?)
	for owner in pairs(domes) do
		if owner ~= caster then
			local c, r = DeflectService.domeOf(owner)
			if c and r then
				local f = a - c
				if f.Magnitude > r then
					local d = b - a
					local qa = d:Dot(d)
					local qb = 2 * f:Dot(d)
					local qc = f:Dot(f) - r * r
					local disc = qb * qb - 4 * qa * qc
					if qa > 1e-6 and disc >= 0 then
						local k = (-qb - math.sqrt(disc)) / (2 * qa)
						if k >= 0 and k <= 1 then
							return owner, a + d * k
						end
					end
				end
			end
		end
	end
	return nil, nil
end

-- Tell everyone to draw the deflect burst (or, on a Dome's owner, the spell splashing on the bubble).
function DeflectService.deflected(victim: Model, point: Vector3, from: Vector3, spellId: string)
	local c, r, domeSpell = DeflectService.domeOf(victim)
	if c and r then
		local off = point - c
		if math.abs(off.Magnitude - r) > 1.5 then
			off = from - c
		end
		if off.Magnitude < 1e-3 then
			off = Vector3.yAxis
		end
		-- option StopHeal (Epic Light Dome; Light adds Heal, W-034: small heals only): each spell the dome stops gives
		-- its owner StopHeal.Heal HP, at most once every StopHeal.Every s and StopHeal.Max HP per dome (a beam
		-- pressing on it counts as one stop per Every)
		local cfg = domeSpell and Config.Spells.List[domeSpell]
		local sh = cfg and cfg.StopHeal
		local d = domes[victim]
		local healed = 0
		if sh and d and os.clock() - d.lastHeal >= sh.Every and d.healed < sh.Max then
			d.lastHeal = os.clock()
			local amount = math.min(sh.Heal, sh.Max - d.healed)
			d.healed += amount
			healed = require(script.Parent.StatusService).heal(victim, amount) -- (required here: no load cycle)
		end
		Remotes.SpellFx:FireAllClients("SpellStep", { -- client Fx/Dome.luau stop() (or the spell's own DomeFx)
			fx = cfg and cfg.DomeFx or "Dome",
			step = "stop",
			caster = victim,
			spell = domeSpell,
			point = c + off.Unit * r,
			from = from,
			by = spellId,
			healed = healed,
		})
		return
	end
	Remotes.SpellFx:FireAllClients("Deflected", { victim = victim, point = point, from = from, spell = spellId })
end

return DeflectService
