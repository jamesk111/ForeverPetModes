local _, F = ...
local catalog = F.trainingCatalog
local G = {skills={}, bySpell={}, byBeast={}, known={}, checked={}}
F.training = G

local function plain(v)
    if not issecretvalue(v) then return v end
end

for key, skill in pairs(catalog.skills) do
    skill.key = key
    G.skills[#G.skills + 1] = skill
    for i, rank in ipairs(skill.ranks) do
        rank.number, rank.skill = i, skill
        if rank.spell then G.bySpell[rank.spell] = rank end
        for _, id in ipairs(rank.teachers or {}) do
            local taught = G.byBeast[id] or {}
            taught[#taught + 1] = rank
            G.byBeast[id] = taught
        end
    end
end
table.sort(G.skills, function(a,b) return a.name < b.name end)
for _, ranks in pairs(G.byBeast) do
    table.sort(ranks, function(a,b)
        if a.skill == b.skill then return a.number > b.number end
        return a.skill.key < b.skill.key
    end)
end

function G.name(skill)
    local spell = skill.ranks[1].spell
    return spell and plain(C_Spell.GetSpellName(spell)) or skill.name
end

function G.compatible(skill, family)
    if not family or skill.unconfirmed then return false end
    if #skill.families == 0 then return true end
    for _, f in ipairs(skill.families) do if f == family then return true end end
    return false
end

function G.storage()
    local db = ForeverPetModesTraining
    if type(db) ~= "table" then db = {} end
    if type(db.learned) ~= "table" then db.learned = {} end
    if type(db.pets) ~= "table" then db.pets = {} end
    if type(db.goal) ~= "table" or type(db.goal.pet) ~= "number" or not catalog.skills[db.goal.key] or
        not catalog.skills[db.goal.key].ranks[db.goal.rank] then db.goal = nil end
    ForeverPetModesTraining = db
    return db
end

local familyByName = {}
for id, name in pairs(catalog.families) do
    familyByName[name] = name
    local localized = C_CreatureInfo and C_CreatureInfo.GetCreatureFamilyInfo and C_CreatureInfo.GetCreatureFamilyInfo(id)
    if localized and localized.name then familyByName[localized.name] = name end
end

local function observePet()
    if plain(UnitExists("pet")) ~= true then return end
    local name, level = F.readPetIdentity()
    if not name then return end
    local family, familyID = UnitCreatureFamily("pet")
    local pet = {name=name, level=level, family=catalog.families[plain(familyID)] or familyByName[plain(family)],
        ranks={}, activeCount=0, alive=plain(UnitIsDeadOrGhost("pet")) == false}
    pet.sessionID = UnitGUID and plain(UnitGUID("pet"))
    local info = C_StableInfo and C_StableInfo.GetStablePetInfo and plain(C_StableInfo.GetStablePetInfo(1))
    if info and plain(info.name) == name and plain(info.familyName) == plain(family) then
        local number = plain(info.petNumber)
        if type(number) == "number" and number > 0 then pet.id = number end
        local displayID = plain(info.displayID)
        if type(displayID) == "number" and displayID > 0 then pet.displayID = displayID end
        local icon = plain(info.icon)
        if type(icon) == "number" and icon > 0 then pet.icon = icon end
    end
    local trainingPoints = (C_PetInfo and C_PetInfo.GetPetTrainingPoints) or GetPetTrainingPoints
    if trainingPoints then
        local total, used = trainingPoints()
        if type(plain(total)) == "number" and type(plain(used)) == "number" then pet.points = total - used end
    end
    local bank = Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Pet
    local count = C_SpellBook.HasPetSpells and plain(C_SpellBook.HasPetSpells())
    if bank and type(count) == "number" and count > 0 and C_SpellBook.GetSpellBookItemInfo then
        pet.complete = true
        for slot = 1, count do
            local entry = plain(C_SpellBook.GetSpellBookItemInfo(slot, bank))
            local id = entry and plain(entry.spellID)
            if not entry or issecretvalue(entry.spellID) or issecretvalue(entry.itemType) or
                (not id and Enum.SpellBookItemType and entry.itemType == Enum.SpellBookItemType.Spell) then pet.complete = false end
            local rank = id and G.bySpell[id]
            if rank then
                local key = rank.skill.key
                if not rank.skill.passive and not pet.ranks[key] then pet.activeCount = pet.activeCount + 1 end
                pet.ranks[key] = math.max(pet.ranks[key] or 0, rank.number)
            end
        end
    end
    return pet
end

function G.refresh(petOnly)
    if InCombatLockdown() or select(2, UnitClass("player")) ~= "HUNTER" then return end
    local db = G.storage()
    if not petOnly then
        for _, skill in ipairs(G.skills) do
            for _, r in ipairs(skill.ranks) do
                if r.learn then
                    local seen = C_SpellBook.IsSpellKnown and plain(C_SpellBook.IsSpellKnown(r.learn))
                    if IsPlayerSpell then
                        local playerKnows = plain(IsPlayerSpell(r.learn))
                        if playerKnows == true or seen == nil then seen = playerKnows end
                    end
                    if seen == true then db.learned[r.learn] = true end
                    G.checked[r.learn] = type(seen) == "boolean"
                end
            end
        end
    end
    G.known = db.learned
    G.pet = observePet()
    if G.pet and G.pet.id then
        local pet = G.pet
        if pet.complete or not db.pets[pet.id] then
            pet.seen = time and time()
            db.pets[pet.id] = pet
        end
        db.lastPet = pet.id
    end
    if F.refreshTrainingGuide then F.refreshTrainingGuide() end
end

function G.knowledge(rank)
    if rank.learn and G.known[rank.learn] then return true end
    if rank.learn and G.checked[rank.learn] then return false end
end

local paidDash = {Boar=true, Cat=true, Fox=true, Hyena=true, Tallstrider=true, Wolf=true}
function G.cost(rank, pet)
    if rank.skill.key == "dash" and pet and pet.family and not paidDash[pet.family] then return 0 end
    return rank.cost
end

function G.lowestTeacherLevel(rank)
    local lowest
    for _, id in ipairs(rank.teachers or {}) do
        local beast = catalog.beasts[id]
        if beast and beast.min and (not lowest or beast.min < lowest) then lowest = beast.min end
    end
    return lowest
end

function G.advice(rank, pet, live)
    local skill = rank.skill
    if skill.unconfirmed then return "unconfirmed", "No confirmed training source" end
    if not pet then return "browse", "Summon a pet to check training" end
    if not pet.family then return "unknown", "Pet family unknown" end
    if not G.compatible(skill, pet.family) then return "family", "Incompatible family" end
    local have = pet.ranks[skill.key] or 0
    if have >= rank.number then
        if have == rank.number and live and pet.alive and not skill.trainer and G.knowledge(rank) == false then
            return "practice", "Use this pet’s skill to learn rank " .. have
        end
        return "trained", "Pet knows rank " .. have
    end
    if not pet.complete then return "unknown", "Pet spellbook incomplete" end
    local known = G.knowledge(rank)
    if known == nil then return "unknown", "Check Beast Training" end
    if not known then
        if not skill.sequential then
            for i = #skill.ranks, rank.number + 1, -1 do
                local higher = skill.ranks[i]
                if pet.level and pet.level >= higher.level and G.knowledge(higher) then
                    return "higher", "Hunter already knows rank " .. i
                end
            end
        elseif rank.number > 1 and G.knowledge(skill.ranks[rank.number - 1]) == false then
            return "prereq", "Requires " .. G.name(skill) .. " " .. (rank.number - 1) .. " first"
        end
        if skill.trainer then
            if skill.key == "growl" and rank.number <= 2 then return "starting", "Check starting Beast Training ranks" end
            return "trainer", "Learn from a pet trainer"
        end
        if rank.teachers and #rank.teachers > 0 then
            local hunterLevel = plain(UnitLevel("player"))
            local lowest = G.lowestTeacherLevel(rank)
            if hunterLevel and hunterLevel > 0 and lowest and lowest > hunterLevel then
                return "hunterLevel", "Needs hunter Lv. " .. lowest .. " to tame"
            end
            return "beast", "Learn from a beast"
        end
        return "unconfirmed", "No confirmed training source"
    end
    if not live then return "return", "Return to " .. pet.name end
    if not pet.alive then return "return", "Revive " .. pet.name end
    if not pet.level or pet.level < rank.level then return "level", "Needs pet level " .. rank.level end
    if skill.sequential and have < rank.number - 1 then return "prereq", "Teach rank " .. (have + 1) .. " first" end
    local cost = G.cost(rank, pet) - (have > 0 and G.cost(skill.ranks[have], pet) or 0)
    if cost > 0 and not pet.points then return "unknown", "Check training points" end
    if cost > 0 and pet.points < cost then return "points", "Needs " .. (cost - pet.points) .. " more TP" end
    if G.services and G.services[rank.learn] == "unavailable" then
        return "slots", "Check requirements in Beast Training"
    end
    if have == 0 and not skill.passive and pet.activeCount >= 4 and
        not (G.services and G.services[rank.learn] == "available") then return "slots", "Check active skill slots" end
    return "ready", "Ready to teach in Beast Training"
end

local priority = {higher=6, ready=1, practice=1, beast=2, trainer=2, starting=2, points=3, slots=3, ["return"]=3,
    level=4, prereq=4, hunterLevel=4, unknown=5, browse=5, trained=6, unconfirmed=7, family=8}
function G.best(skill, pet)
    local best, score, label
    for _, r in ipairs(skill.ranks) do
        local state, hint = G.advice(r, pet, pet ~= nil and pet == G.pet)
        local future = pet and pet.level and r.level > pet.level
        local value = priority[state] * 100 - r.number
        if future and state ~= "trained" and state ~= "practice" then value = 900 + r.level end
        if not score or value < score then
            best, score, label = r, value, hint
            if future and state ~= "practice" then label = "Pet level " .. r.level end
        end
    end
    if pet and pet.level and best and G.advice(best,pet,pet==G.pet)=="trained" then
        local have=pet.ranks[skill.key]
        local nextRank=have and skill.ranks[have+1]
        if nextRank and nextRank.level>pet.level then
            return nextRank, score, "Next rank at pet level "..nextRank.level
        elseif nextRank and G.advice(nextRank, pet, pet == G.pet) == "unconfirmed" then
            return nextRank, priority.unconfirmed * 100 - nextRank.number, "No confirmed training source"
        end
    end
    return best, score, label
end

function G.getGoal()
    return G.sessionGoal or G.storage().goal
end

function G.track(pet, rank)
    local db = G.storage()
    local old = G.getGoal()
    if old and old.key == rank.skill.key and old.rank == rank.number and (old.pet and old.pet == pet.id or old.sessionID and old.sessionID == pet.sessionID) then
        db.goal, G.sessionGoal = nil, nil
        return
    end
    local goal = {key=rank.skill.key, rank=rank.number}
    if pet.id then
        goal.pet, db.goal, G.sessionGoal = pet.id, goal, nil
    elseif pet.sessionID then
        goal.sessionID, goal.snapshot = pet.sessionID, pet
        G.sessionGoal, db.goal = goal, nil
    end
end

function G.goalPet()
    local db = G.storage()
    if G.sessionGoal then
        if G.pet and G.pet.sessionID == G.sessionGoal.sessionID then return G.pet end
        return G.sessionGoal.snapshot
    end
    if db.goal then
        if G.pet and G.pet.id == db.goal.pet then return G.pet end
        return db.pets[db.goal.pet]
    end
    return G.pet or db.pets[db.lastPet]
end

function G.goalText()
    local goal = G.getGoal()
    if not goal then return end
    local rank = catalog.skills[goal.key].ranks[goal.rank]
    local pet = G.goalPet()
    if not pet then return "Waiting for the intended pet" end
    local state, hint = G.advice(rank, pet, pet == G.pet)
    if state == "trained" or state == "practice" then return "Complete · " .. pet.name .. " knows this rank" end
    if (state == "beast" or state == "hunterLevel") and G.pet and G.pet ~= pet then
        if (G.pet.ranks[goal.key] or 0) == goal.rank then
            if not G.pet.alive then return "Revive " .. G.pet.name .. " to learn this rank" end
            return "Use the teacher’s skill until your hunter learns it"
        end
        if G.stableFull then return "Make room at the stable before this trip" end
        return "Stable " .. G.pet.name .. " before taming a teacher"
    end
    if state == "beast" and pet == G.pet and G.stableFull then return "Make room at the stable before this trip" end
    if state == "beast" and pet == G.pet then return "Stable " .. pet.name .. " before taming a teacher" end
    return hint
end

function G.discover(npcID, level, mode)
    local out = {}
    if mode == "Off" then return out end
    local pet = G.goalPet()
    local goal = G.getGoal()
    local hunterLevel = plain(UnitLevel("player"))
    for _, r in ipairs(G.byBeast[npcID] or {}) do
        local tameable = level and hunterLevel and level > 0 and level <= hunterLevel
        local trackedGoal = goal and goal.key == r.skill.key and goal.rank == r.number
        local relevant = pet and pet.complete and G.compatible(r.skill, pet.family) and
            G.knowledge(r) == false and (pet.ranks[r.skill.key] or 0) < r.number and tameable and
            ((pet.level and pet.level >= r.level and G.advice(r, pet, pet == G.pet) == "beast") or trackedGoal)
        if relevant or mode == "All teachable ranks" then out[#out + 1] = r end
    end
    return out
end

function G.installTooltip()
    if G.hooked or not TooltipDataProcessor or not Enum.TooltipDataType then return end
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tip, data)
        if tip ~= GameTooltip or not F.db or F.db.trainingHints == "Off" or InCombatLockdown()
            or select(2, UnitClass("player")) ~= "HUNTER" then return end
        local _, unit = tip:GetUnit()
        if not plain(unit) then return end
        local guid = plain(UnitGUID(unit))
        local controlled = UnitPlayerControlled(unit)
        if type(guid) ~= "string" or issecretvalue(controlled) or controlled then return end
        local id = tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
        if not G.byBeast[id] then return end
        local beastLevel = plain(UnitLevel(unit))
        local hunterLevel = plain(UnitLevel("player"))
        local rows = G.discover(id, beastLevel, F.db.trainingHints)
        for i = 1, math.min(2, #rows) do
            local r = rows[i]
            local pet = G.goalPet()
            local suffix = ""
            if G.knowledge(r) == true then
                suffix = " · Known"
            elseif beastLevel and hunterLevel and (beastLevel <= 0 or beastLevel > hunterLevel) then
                suffix = " · Too high to tame"
            elseif pet and pet.family and not G.compatible(r.skill, pet.family) then
                suffix = " · " .. pet.family .. " cannot learn"
            elseif pet and pet.complete then
                local have = pet.ranks[r.skill.key]
                suffix = have and (" · " .. pet.name .. " has " .. have) or ""
            end
            tip:AddLine("Teaches " .. G.name(r.skill) .. " " .. r.number .. suffix, 0.89, 0.80, 0.55, true)
        end
        if #rows > 2 then tip:AddLine("+" .. (#rows - 2) .. " more in Training", 0.75, 0.72, 0.65) end
    end)
    G.hooked = true
end

local function serviceAPI(name)
    return _G[name] or (C_Trainer and C_Trainer[name])
end

local learnPatterns = {}
for _, text in ipairs({ERR_LEARN_ABILITY_S or false, ERR_LEARN_SPELL_S or false,
    "You have learned a new ability: %s.", "You have learned a new spell: %s."}) do
    if type(text) == "string" and text:find("%s", 1, true) then
        local escaped = text:gsub("%%s", "\0"):gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"):gsub("%z", "(.+)")
        learnPatterns[#learnPatterns + 1] = "^" .. escaped .. "$"
    end
end

local function readTrainingWindow()
    local count, link, info = serviceAPI("GetNumTrainerServices"), serviceAPI("GetTrainerServiceItemLink"),
        serviceAPI("GetTrainerServiceInfo")
    if not count or not info then return end
    local db = G.storage()
    local npcFamily = UnitCreatureFamily and plain(UnitCreatureFamily("npc"))
    local learningPet = plain(UnitExists("pet")) == true and (plain(UnitExists("npc")) ~= true or npcFamily ~= nil)
    local observed = {}
    for i = 1,plain(count()) or 0 do
        local name, sub, state = info(i)
        if type(plain(name)) == "table" then
            local t = plain(name)
            state = plain(t.serviceType or t.category)
        else
            sub, state = plain(sub), plain(state)
            if not state and (sub == "available" or sub == "unavailable" or sub == "used" or sub == "header") then
                state = sub
            end
        end
        local ref = state ~= "header" and link and plain(link(i))
        local id = type(ref) == "string" and tonumber(ref:match("spell:(%d+)"))
        if not id and state ~= "header" and C_TooltipInfo and C_TooltipInfo.GetTrainerService then
            local ok, t = pcall(C_TooltipInfo.GetTrainerService,i)
            if ok and type(plain(t)) == "table" then id = plain(t.id) end
        end
        local r = G.bySpell[id] or G.byLearn[id]
        if r and r.learn and (learningPet or state == "used") then
            db.learned[r.learn] = true
            G.checked[r.learn] = true
            if learningPet then observed[r.learn] = state end
        end
    end
    G.services = observed
end

function G.start()
    if G.events then return end
    local frame = CreateFrame("Frame")
    G.events, G.byLearn = frame, {}
    for _, skill in ipairs(G.skills) do
        for _, rank in ipairs(skill.ranks) do if rank.learn then G.byLearn[rank.learn] = rank end end
    end
    for _, name in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","UNIT_PET","UNIT_LEVEL",
        "PET_UI_UPDATE","PET_STABLE_SHOW","PET_STABLE_UPDATE","SPELLS_CHANGED","TRAINER_SHOW","TRAINER_UPDATE","TRAINER_CLOSED",
        "CHAT_MSG_SYSTEM","UI_SCALE_CHANGED","DISPLAY_SIZE_CHANGED"}) do frame:RegisterEvent(name) end
    local queued, knowledge
    -- Some client builds report new ranks only through SPELLS_CHANGED or system messages.
    for _, optional in ipairs({"LEARNED_SPELL_IN_TAB", "UNIT_PET_TRAINING_POINTS"}) do
        if not C_EventUtils or not C_EventUtils.IsEventValid or C_EventUtils.IsEventValid(optional) then
            frame:RegisterEvent(optional)
        end
    end
    frame:SetScript("OnEvent",function(_,event,unit)
        if select(2,UnitClass("player")) ~= "HUNTER" then return end
        if event=="LEARNED_SPELL_IN_TAB" then
            local rank=G.byLearn[plain(unit)] or G.bySpell[plain(unit)]
            if rank and rank.learn then
                local db = G.storage()
                db.learned[rank.learn] = true
                G.known, G.checked[rank.learn] = db.learned, true
            end
        elseif event=="CHAT_MSG_SYSTEM" then
            local text = plain(unit)
            if type(text) == "string" then
                for _, pattern in ipairs(learnPatterns) do
                    local what = text:match(pattern)
                    if what then
                        local id = tonumber(what:match("spell:(%d+)"))
                        local rank = id and (G.byLearn[id] or G.bySpell[id])
                        if rank and rank.learn then
                            local db = G.storage()
                            db.learned[rank.learn] = true
                            G.known, G.checked[rank.learn] = db.learned, true
                        end
                        break
                    end
                end
            end
            return
        end
        if event=="UNIT_PET" and unit~="player" or event=="UNIT_LEVEL" and unit~="pet" and unit~="player"
            or event=="UNIT_PET_TRAINING_POINTS" and unit and unit~="player" and unit~="pet" then return end
        if event=="TRAINER_CLOSED" or event=="UNIT_PET" then G.services=nil end
        if InCombatLockdown() then return end
        if event=="PET_STABLE_SHOW" or event=="PET_STABLE_UPDATE" then
            local c=C_StableInfo
            if c and c.IsAtStableMaster and plain(c.IsAtStableMaster()) and c.GetNumStablePets and c.GetNumStableSlots then
                local used, limit = plain(c.GetNumStablePets()), plain(c.GetNumStableSlots())
                if type(used)=="number" and type(limit)=="number" then G.stableFull=used>=limit end
            end
        end
        if event=="TRAINER_SHOW" or event=="TRAINER_UPDATE" then readTrainingWindow() end
        if event=="PLAYER_LOGIN" or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" or event=="SPELLS_CHANGED" then knowledge=true end
        if queued then return end
        queued = true
        C_Timer.After(0,function()
            queued=false
            G.refresh(not knowledge)
            knowledge=false
        end)
    end)
    G.installTooltip()
end
