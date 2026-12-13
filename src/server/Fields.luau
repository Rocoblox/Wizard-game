-- Walls you can walk through that change spells flying through them (Wizard Combo Spells §"special twists"):
--   Wind Wall  bends an enemy projectile aside ("Bend", degrees)
--   Waterfall  puts out Fire projectiles ("Douse")
-- Forms/Wall.luau registers them; Forms/Bolt.luau asks every frame whether a projectile crosses one.

local Fields = {}

type Field = { part: BasePart, caster: Model, spell: any }
local list: { Field } = {}

function Fields.add(part: BasePart, caster: Model, spell)
	table.insert(list, { part = part, caster = caster, spell = spell })
end

-- The first field (not the caster's own) that the segment a -> b enters, and where. Ignores `skip`
-- (fields this projectile already went through).
function Fields.cross(a: Vector3, b: Vector3, caster: Model, skip: { [BasePart]: boolean }): (Field?, Vector3?)
	for i = #list, 1, -1 do
		local f = list[i]
		if f.part.Parent == nil then
			table.remove(list, i)
		elseif f.caster ~= caster and not skip[f.part] then
			-- slab test in the wall's own space
			local cf, half = f.part.CFrame, f.part.Size / 2
			local p0, p1 = cf:PointToObjectSpace(a), cf:PointToObjectSpace(b)
			local d = p1 - p0
			local t0, t1 = 0, 1
			local inside = true
			for _, axis in ipairs({ "X", "Y", "Z" }) do
				local s, e, h = (p0 :: any)[axis], (d :: any)[axis], (half :: any)[axis]
				if math.abs(e) < 1e-6 then
					if math.abs(s) > h then
						inside = false
						break
					end
				else
					local ta, tb = (-h - s) / e, (h - s) / e
					if ta > tb then
						ta, tb = tb, ta
					end
					t0, t1 = math.max(t0, ta), math.min(t1, tb)
					if t0 > t1 then
						inside = false
						break
					end
				end
			end
			if inside then
				return f, a:Lerp(b, t0)
			end
		end
	end
	return nil, nil
end

return Fields
