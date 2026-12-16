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

local review = dofile((arg[0]:match("^(.*[/\\])") or "") .. "training_evidence.lua")

local function contains(list, target)
    for _, v in ipairs(list or {}) do if v == target then return true end end
    return false
end

-- Only reviewed links can enter the runtime index. Detect upstream changes
-- to previously reviewed entries rather than silently reusing the decision.
local function reviewedRank(key, rank, evidence)
    local learn, spell, level, cost, ids = unpack(evidence, 1, 5)
    local err = "Recheck " .. key .. " " .. rank.rank
    assert(learn == rank.learn_id and spell == rank.spell_id, err)
    assert(not level or level == rank.pet_level, err)
    assert(not cost or cost == rank.training_cost, err)
    for _, id in ipairs(ids or {}) do
        assert(cost and level and contains(rank.npc_ids, id) and review.beasts[id], err .. " source " .. id)
        teachers[id] = true
    end
    return {spell=spell, learn=learn, level=level, cost=cost, teachers=ids}
end

local instanceZones = {
    [491]=true, [718]=true, [719]=true, [796]=true, [1337]=true,
    [1477]=true, [1583]=true, [1584]=true, [1977]=true, [2100]=true,
}

print("-- Generated from TrueshotLodge 6d122f6 and the reviewed Forever evidence table.")
print("-- See TRAINING-LICENSE.txt. Rebuild using tools/import_training.lua.")
print("local _, F = ...\nF.trainingCatalog = {\n  skills = {")
for _, key in ipairs(keys(abilities)) do
    local a = abilities[key]
    local reviewed = assert(review.skills[key], "Unreviewed skill " .. key)
    local families = {unpack(a.learned_by)}
    table.sort(families)
    assert(table.concat(families, ",") == reviewed.families and a.trainer == reviewed.trainer
        and #a.ranks == #reviewed.ranks, "Recheck eligibility for " .. key)
    local sequential = (a.trainer and a.passive) or false
    print("    [" .. encode(key) .. "] = {name=" .. encode(a.name) .. ", families=" .. encode(a.learned_by) ..
        ", trainer=" .. tostring(a.trainer or false) .. ", passive=" .. tostring(a.passive or false) ..
        ", sequential=" .. tostring(sequential) .. ", unconfirmed=" .. tostring(a.unconfirmed or false) .. ", ranks={")
    for i, rank in ipairs(a.ranks) do
        assert(i == rank.rank)
        print("      " .. encode(reviewedRank(key, rank, reviewed.ranks[i])) .. ",")
    end
    print("    }},")
end
print("  },\n  beasts = {")
for _, id in ipairs(keys(teachers)) do
    local n = data.TameableNPCs[id]
    local name, family, min, max, area, map = unpack(review.beasts[id])
    assert(n.name == name and n.family == family and n.min == min and (n.max or n.min) == max
        and contains(n.zones, area), "Recheck beast " .. id)
    local packed = map and n.maps and n.maps[map]
    assert(not map or packed or map == n.map, "Recheck map for " .. id)
    print("    [" .. id .. "]=" .. encode({name=name,min=min,max=max,class=n.class,
        zones={area},maps=packed and {[map]=packed},map=map,family=family,instance=instanceZones[area]}) .. ",")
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
