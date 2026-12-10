-- Lua 5.1. Pass the pinned TrueshotLodge checkout and redirect stdout to TrainingCatalog.lua.
local root = assert(arg[1], "Expected TrueshotLodge checkout")
local data = {}
for _, file in ipairs({"Abilities", "NPCs", "Families", "Trainers"}) do
    local chunk = assert(loadfile(root .. "/data/" .. file .. ".lua"))
    setfenv(chunk, {})("TrueshotLodge", data)
end

local function keys(t)
    local sorted = {}
    for key in pairs(t) do sorted[#sorted + 1] = key end
    table.sort(sorted)
    return sorted
end

local function encode(v)
    if type(v) == "string" then return string.format("%q", v) end
    if type(v) ~= "table" then return tostring(v) end
    local entries = {}
    for _, k in ipairs(keys(v)) do
        entries[#entries + 1] = "[" .. encode(k) .. "]=" .. encode(v[k])
    end
    return "{" .. table.concat(entries, ", ") .. "}"
end

local teachers = {}
local abilities = data.TameableAbilities
-- Petopia Forever lists two Lava Breath ranks with no confirmed family or source.
abilities["lava-breath"] = {name="Lava Breath", unconfirmed=true, learned_by={}, ranks={
    {rank=1,pet_level=48,training_cost=0}, {rank=2,pet_level=48,training_cost=0}}}

-- Reconcile known dataset anomalies against Forever 1.60.1 rules:
-- Shadow Resistance Rank 4 requires pet level 50 (matching the 20/30/40/50 resistance progression).
abilities["shadow-resistance"].ranks[4].pet_level = 50

local function excludeTeachers(rank, bad)
    if not rank or not rank.npc_ids then return end
    local kept = {}
    for _, id in ipairs(rank.npc_ids) do
        if not bad[id] then kept[#kept + 1] = id end
    end
    rank.npc_ids = kept
end
-- Savannah Patriarch (3241, Lv. 15-16 Barrens) does not teach Cower Rank 4.
excludeTeachers(abilities["cower"].ranks[4], {[3241]=true})
-- Lv. 61 Zul'Gurub mobs cannot be tamed at level 60.
excludeTeachers(abilities["lightning-breath"].ranks[6], {[11359]=true})
excludeTeachers(abilities["dash"].ranks[3], {[15067]=true})
excludeTeachers(abilities["prowl"].ranks[3], {[15067]=true})

local instanceZones = {
    [491]=true, [718]=true, [719]=true, [796]=true, [1337]=true,
    [1477]=true, [1583]=true, [1584]=true, [1977]=true, [2100]=true,
}

print("-- Generated from TrueshotLodge 6d122f6 and the Petopia Forever Lava Breath entry.")
print("-- See TRAINING-LICENSE.txt. Rebuild using tools/import_training.lua.")
print("local _, F = ...\nF.trainingCatalog = {\n  skills = {")
for _, key in ipairs(keys(abilities)) do
    local a = abilities[key]
    local sequential = (a.trainer and a.passive) or false
    print("    [" .. encode(key) .. "] = {name=" .. encode(a.name) .. ", families=" .. encode(a.learned_by) ..
        ", trainer=" .. tostring(a.trainer or false) .. ", passive=" .. tostring(a.passive or false) ..
        ", sequential=" .. tostring(sequential) .. ", unconfirmed=" .. tostring(a.unconfirmed or false) .. ", ranks={")
    for i, rank in ipairs(a.ranks) do
        assert(i == rank.rank)
        for _, npc in ipairs(rank.npc_ids or {}) do
            assert(data.TameableNPCs[npc], "Unknown teacher " .. npc)
            teachers[npc] = true
        end
        print("      " .. encode({spell=rank.spell_id, learn=rank.learn_id, level=rank.pet_level,
            cost=rank.training_cost, price=rank.trainer_cost, teachers=rank.npc_ids}) .. ",")
    end
    print("    }},")
end
print("  },\n  beasts = {")
for _, id in ipairs(keys(teachers)) do
    local n = data.TameableNPCs[id]
    local inst = nil
    for _, z in ipairs(n.zones or {}) do
        if instanceZones[z] then inst = true break end
    end
    print("    [" .. id .. "]=" .. encode({name=n.name,min=n.min,max=n.max,class=n.class,
        zones=n.zones,maps=n.maps,map=n.map,family=n.family,instance=inst}) .. ",")
end
print("  },\n  trainers = {")
for _, id in ipairs(keys(data.TameableTrainers)) do
    local n = data.TameableTrainers[id]
    print("    [" .. id .. "]=" .. encode({name=n.name,side=n.side,map=n.ui_map_id,
        zone=n.zone,x=n.coords[1].x/100,y=n.coords[1].y/100}) .. ",")
end
print("  },\n  families = {")
for _, key in ipairs(keys(data.TameableFamilies)) do
    print("    [" .. data.TameableFamilies[key].id .. "]=" .. encode(key) .. ",")
end
print("  },\n}")
