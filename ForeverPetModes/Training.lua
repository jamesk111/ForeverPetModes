local _, F = ...
local catalog = F.trainingCatalog
local G = {skills={}, bySpell={}, byBeast={}, known={}, checked={}}
F.training = G

local function plain(v)
    if issecretvalue(v) then return nil end
    return v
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
                (not id and (not entry.itemType or (Enum.SpellBookItemType and entry.itemType == Enum.SpellBookItemType.Spell))) then pet.complete = false end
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
    local previousLesson = G.lessonText
    G.hasLesson, G.lessonText = G.lessonReady(G.pet)
    if F.panel then
        local badge = F.panel.moodIcon
        badge.book:SetShown(G.hasLesson)
        if previousLesson ~= G.lessonText and badge.details:IsShown() then F.showPetCard(badge) end
    end
    if F.refreshTrainingGuide then F.refreshTrainingGuide() end
end

function G.knowledge(rank)
    if rank.learn and G.known[rank.learn] then return true end
    if rank.learn and G.checked[rank.learn] then return false end
end

-- The catalog only contains costs agreed by both references. The old Dash
-- exemption has no per-family confirmation, so omit the disputed price.
local paidDash = {Boar=true, Cat=true, Fox=true, Hyena=true, Tallstrider=true, Wolf=true}
function G.cost(rank, pet)
    if rank.skill.key == "dash" and not (pet and paidDash[pet.family]) then return nil end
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

function G.upgradeCost(rank, pet)
    local have = pet and pet.ranks[rank.skill.key] or 0
    local cost = G.cost(rank, pet)
    if not cost or have >= rank.number then return end
    if have == 0 then return cost end
    local previous = G.cost(rank.skill.ranks[have], pet)
    if previous then return math.max(0, cost - previous) end
end

local function reviewed(rank, pet)
    return rank.learn and rank.spell and rank.level and G.cost(rank, pet) ~= nil
        and (rank.skill.trainer or (rank.teachers and #rank.teachers > 0))
end

-- A service belongs to the pet for which the open training window reported it.
local function serviceFor(rank, pet)
    local observed = G.servicePet
    if pet ~= G.pet or not G.services or not observed or not observed.complete or not observed.alive then return end
    if observed.sessionID then
        if observed.sessionID ~= pet.sessionID then return end
    elseif not observed.id or observed.id ~= pet.id then
        return
    end
    if observed.id and observed.id ~= pet.id then return end
    return G.services[rank.learn]
end

function G.blockers(rank, pet, displayed)
    if not pet or not pet.complete or not G.compatible(rank.skill, pet.family)
        or (pet.ranks[rank.skill.key] or 0) >= rank.number or not reviewed(rank, pet)
        or serviceFor(rank, pet) == "available" then return "" end
    local notes = {}
    if displayed ~= "level" and pet.level and pet.level < rank.level then notes[#notes+1] = "Pet Lv. " .. rank.level end
    local cost = G.upgradeCost(rank, pet)
    if displayed ~= "points" and cost and cost > 0 and pet.points and pet.points < cost then
        notes[#notes+1] = (cost - pet.points) .. " TP short"
    end
    if not rank.skill.passive and not pet.ranks[rank.skill.key] and pet.activeCount and pet.activeCount >= 4 then
        notes[#notes+1] = pet.activeCount .. " active skills"
    end
    return table.concat(notes, "  ·  ")
end

local function referenceOnly()
    return "unconfirmed", "Reference only"
end

local function knownUpgrade(rank, pet)
    local skill = rank.skill
    if skill.sequential or not pet.level then return end
    for i = #skill.ranks, rank.number + 1, -1 do
        local higher = skill.ranks[i]
        if higher.level and pet.level >= higher.level and G.knowledge(higher) then return i end
    end
end

function G.advice(rank, pet, live)
    local skill = rank.skill
    if skill.unconfirmed then return referenceOnly() end
    if not pet then return "browse", "No pet selected" end
    if not pet.family then return "unknown", "Pet family unknown" end
    if not G.compatible(skill, pet.family) then return "family", "Incompatible family" end
    if not pet.complete then return "unknown", "Pet spellbook incomplete" end
    local have = pet.ranks[skill.key] or 0
    local known = G.knowledge(rank)
    if have >= rank.number then
        if have == rank.number and live and pet.alive and not skill.trainer
            and known == false and reviewed(rank, pet) and not knownUpgrade(rank, pet) then
            return "practice", "Use this pet’s skill to learn rank " .. have
        end
        return "trained", "Pet knows rank " .. have
    end
    -- An exact current offer proves teachability, never a price or a travel route.
    local service = live and serviceFor(rank, pet)
    if service == "available" and pet.alive then return "ready", "Ready to teach in Beast Training" end
    if not reviewed(rank, pet) then return referenceOnly() end
    if not pet.alive and known ~= true then return "unknown", "No living pet observed" end
    if service == "conflict" then return referenceOnly() end
    if service == "unavailable" then return "blocked", "Unavailable in Beast Training" end
    if known == false and skill.trainer then
        if skill.key == "growl" and rank.number <= 2 then return referenceOnly() end
        if #G.sources(rank) == 0 then return "directory", "Pet trainer skill" end
    end
    if not pet.level or pet.level <= 0 then return "unknown", "Pet level unknown" end
    if pet.level < rank.level then return "level", "Pet level " .. rank.level end
    if known == nil then return "unknown", "Hunter knowledge unknown" end
    local cost = G.upgradeCost(rank, pet)
    if cost and cost > 0 and pet.points and pet.points < cost then
        return "points", "Needs " .. (cost - pet.points) .. " more TP"
    end
    if known then return "learned", "Hunter knows this rank" end
    if not cost or (cost > 0 and not pet.points) then return "unknown", "Training points unavailable" end
    if have == 0 and not skill.passive and (not pet.activeCount or pet.activeCount >= 4) then
        return "unknown", pet.activeCount and (pet.activeCount .. " active skills") or "Active skills unknown"
    end
    if skill.trainer then return "trainer", "Trainer offer observed" end
    local higher = knownUpgrade(rank, pet)
    if higher then return "higher", "Hunter already knows rank " .. higher end
    local hunterLevel, lowest = plain(UnitLevel("player")), G.lowestTeacherLevel(rank)
    if not lowest then return referenceOnly() end
    if not hunterLevel or hunterLevel <= 0 then return "unknown", "Hunter level unknown" end
    if lowest > hunterLevel then return "hunterLevel", "Listed teachers start at Lv. " .. lowest end
    return "beast", "Learn from a beast"
end

G.priority = {ready=1, practice=1, beast=2, trainer=2, learned=3, points=3, blocked=3,
    level=4, hunterLevel=4, trained=5, higher=6}

function G.best(skill, pet)
    local best, score, label
    for _, r in ipairs(skill.ranks) do
        local state, hint = G.advice(r, pet, pet ~= nil and pet == G.pet)
        if G.priority[state] then
            local value = G.priority[state] * 100 - r.number
            if state == "level" then
                value = 900 + r.level
                if pet.ranks[skill.key] == r.number - 1 then
                    value, hint = 450, "Next rank at pet level " .. r.level
                end
            end
            if not score or value < score then
                best, score, label = r, value, hint
            end
        end
    end
    return best, score, label
end

function G.lessonReady(pet)
    if not pet or pet ~= G.pet or not pet.complete or not pet.alive then return false end
    for _,skill in ipairs(G.skills) do
        for _,r in ipairs(skill.ranks) do
            if G.known[r.learn] or pet.ranks[skill.key]==r.number or serviceFor(r,pet)=="available" then
                local state = G.advice(r, pet, true)
                if state=="ready" or state=="practice" then
                    local verb = state == "ready" and "Teach " or "Practice "
                    return true, verb .. G.name(skill) .. " " .. r.number
                end
            end
        end
    end
    return false
end

function G.getGoal()
    return G.sessionGoal or G.storage().goal
end

function G.tracks(pet, rank)
    local goal = G.getGoal()
    return goal and pet and goal.key == rank.skill.key and goal.rank == rank.number
        and ((goal.pet and goal.pet == pet.id) or (goal.sessionID and goal.sessionID == pet.sessionID))
end

function G.canTrack(pet, rank)
    if not pet or not (pet.id or pet.sessionID) then return false end
    local state = G.advice(rank, pet, pet == G.pet)
    return state == "beast" or state == "trainer" or state == "ready" or state == "learned"
end

function G.track(pet, rank, source)
    if source and not G.canNavigate(rank, pet, source) then return end
    local db = G.storage()
    if G.tracks(pet, rank) then
        local old = G.getGoal()
        if source and (source.id ~= old.sourceID or source.map ~= old.sourceMap) then
            old.sourceID, old.sourceMap = source.id, source.map
            return
        end
        db.goal, G.sessionGoal = nil, nil
        return
    end
    if not G.canTrack(pet, rank) then return end
    local goal = {key=rank.skill.key, rank=rank.number}
    if source then goal.sourceID, goal.sourceMap = source.id, source.map end
    if pet.id then
        goal.pet, db.goal, G.sessionGoal = pet.id, goal, nil
    elseif pet.sessionID then
        goal.sessionID, goal.snapshot = pet.sessionID, pet
        G.sessionGoal, db.goal = goal, nil
    end
end

function G.trackedPet()
    local db = G.storage()
    if G.sessionGoal then
        if G.pet and G.pet.sessionID == G.sessionGoal.sessionID then return G.pet end
        return G.sessionGoal.snapshot
    end
    if db.goal then
        if G.pet and G.pet.id == db.goal.pet then return G.pet end
        return db.pets[db.goal.pet]
    end
end

function G.trackedSource(rank, pet)
    local goal = G.getGoal()
    if not goal or not goal.sourceID or not G.tracks(pet, rank) then return end
    for _, source in ipairs(G.sources(rank)) do
        if source.id == goal.sourceID and source.map == goal.sourceMap then return source end
    end
    return nil, true
end

local function goalState(goal, pet)
    if not pet then return "unknown", "Waiting for the intended pet" end
    local rank = catalog.skills[goal.key].ranks[goal.rank]
    local state, hint = G.advice(rank, pet, pet == G.pet)
    if (state == "beast" or state == "trainer") and goal.sourceID then
        local source = G.trackedSource(rank, pet)
        if not source or not G.canNavigate(rank, pet, source) then
            return "unknown", "Paused · saved teacher unavailable"
        end
    end
    return state, hint
end

-- Retain paused and completed goals as receipts without redirecting discovery.
function G.goalPet()
    local goal = G.getGoal()
    if goal then
        local intended = G.trackedPet()
        local state = goalState(goal, intended)
        if state == "beast" or state == "trainer" or state == "ready" or state == "learned" then return intended end
    end
    return G.pet
end

function G.goalText()
    local goal = G.getGoal()
    if not goal then return end
    local pet = G.trackedPet()
    local state, hint = goalState(goal, pet)
    if state == "trained" or state == "practice" then return "Complete · " .. pet.name .. " knows this rank" end
    if state == "unconfirmed" then return "Paused · reference only" end
    if state == "directory" then return "Paused · no current trainer offer" end
    if state == "beast" and G.pet then
        if not G.pet.complete then return "Current pet spellbook incomplete" end
        if not G.pet.alive then return "Current pet is dead" end
        if G.pet ~= pet and (G.pet.ranks[goal.key] or 0) == goal.rank then
            return "Use the teacher’s skill until your hunter learns it"
        end
        if G.stableFull then return "Stable full at last visit" end
        return "Stable " .. G.pet.name .. " before taming a teacher"
    end
    return hint
end

function G.discover(npcID, level, mode, selected)
    local out, beast = {}, catalog.beasts[npcID]
    if mode == "Off" or not beast or not level or level < beast.min or level > beast.max then return out end
    local pet = selected or G.goalPet()
    local hunterLevel = plain(UnitLevel("player"))
    for _, r in ipairs(G.byBeast[npcID] or {}) do
        if mode == "All teachable ranks" then
            -- A factual catalog entry does not claim this pet needs the skill.
            out[#out + 1] = r
        elseif pet and hunterLevel and level <= hunterLevel and G.advice(r, pet, pet == G.pet) == "beast" then
            out[#out + 1] = r
        end
    end
    return out
end

local function creatureID(guid)
    if type(guid) == "string" then return tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")) end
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
        if plain(controlled) ~= false then return end
        local id = creatureID(guid)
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
            if F.db.trainingHints == "Useful upgrades" and pet and pet ~= G.pet and not suffix:find(pet.name, 1, true) then
                suffix = suffix .. " · For " .. pet.name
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
    G.services, G.servicePet = nil, nil
    local count, link, info = serviceAPI("GetNumTrainerServices"), serviceAPI("GetTrainerServiceItemLink"),
        serviceAPI("GetTrainerServiceInfo")
    if not count or not info or not link then return end
    local db = G.storage()
    local npc = plain(UnitExists("npc"))
    local petWindow = npc == false or (npc == true and UnitIsUnit and plain(UnitIsUnit("npc", "pet")) == true)
    local pet = petWindow and observePet()
    local guid = npc == true and UnitGUID and plain(UnitGUID("npc"))
    local trainerID = creatureID(guid)
    if not pet and not catalog.trainers[trainerID] then return end
    local observed = {}
    for i = 1,plain(count()) or 0 do
        local name, sub, state = info(i)
        if type(plain(name)) == "table" then
            local t = plain(name)
            state = plain(t.serviceType) or plain(t.category)
        else
            sub, state = plain(sub), plain(state)
            if not state and (sub == "available" or sub == "unavailable" or sub == "used" or sub == "header") then
                state = sub
            end
        end
        local valid = state == "available" or state == "unavailable" or state == "used"
        local ref = valid and plain(link(i))
        local id = type(ref) == "string" and tonumber(ref:match("spell:(%d+)"))
        local r = G.bySpell[id] or G.byLearn[id]
        if r and r.learn and (pet or r.skill.trainer) then
            local prior = observed[r.learn]
            observed[r.learn] = prior and prior ~= state and "conflict" or state
        end
    end
    if pet then
        G.services, G.servicePet = observed, pet
        for learn, state in pairs(observed) do
            if state ~= "conflict" then db.learned[learn], G.checked[learn] = true, true end
        end
    else
        -- Keep trainer offers session-local and withdraw outdated destinations.
        for learn, r in pairs(G.byLearn) do
            local state = observed[learn]
            if state == "used" then db.learned[learn], G.checked[learn] = true, true end
            if state == "available" or (r.offers and r.offers[trainerID]) then
                r.offers = r.offers or {}
                r.offers[trainerID] = state == "available" or nil
                r.sourceCache = nil
            end
        end
    end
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
        "CHAT_MSG_SYSTEM","UI_SCALE_CHANGED","DISPLAY_SIZE_CHANGED","ZONE_CHANGED_NEW_AREA"}) do frame:RegisterEvent(name) end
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
            local text, learned = plain(unit), false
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
                            learned = true
                        end
                        break
                    end
                end
            end
            if not learned then return end
        end
        if event=="UNIT_PET" and unit~="player" or event=="UNIT_LEVEL" and unit~="pet" and unit~="player"
            or event=="UNIT_PET_TRAINING_POINTS" and unit and unit~="player" and unit~="pet" then return end
        if event=="TRAINER_CLOSED" or event=="UNIT_PET" or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED"
            or event=="UNIT_PET_TRAINING_POINTS" or event=="SPELLS_CHANGED" or InCombatLockdown() then
            G.services, G.servicePet = nil, nil
        end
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
