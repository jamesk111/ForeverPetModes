return function(F,test,frames)
    local G, c = F.training,F.trainingCatalog
    local function hunterPet(id)
        return {name="Ash",id=id,family="Wolf",level=32,alive=true,complete=true,
            ranks={["furious-howl"]=1},points=22,activeCount=2}
    end
    local howl=c.skills["furious-howl"]
    local rank=howl.ranks[2]
    test("training covers the whole baseline and every source resolves to valid map data",function()
        local skills,ranks,beasts,trainers,unknown=0,0,0,0,0
        local seen={}
        for key,skill in pairs(c.skills) do
            skills=skills+1
            for i,r in ipairs(skill.ranks) do
                ranks=ranks+1
                assert(r.skill==skill and r.number==i and (not r.level or r.level>0) and (not r.cost or r.cost>=0))
                if r.spell then assert(not seen[r.spell]) seen[r.spell]=true end
                if not r.teachers and not skill.trainer then unknown=unknown+1 end
                for _,id in ipairs(r.teachers or {}) do assert(c.beasts[id] and G.byBeast[id]) end
            end
        end
        for id,n in pairs(c.beasts) do
            beasts=beasts+1
            for map,packed in pairs(n.maps or {}) do
                assert(map>0 and #packed>0 and #packed%3==0)
                for i=1,#packed,3 do
                    local x,y=G.point(packed,i)
                    assert(x>=0 and y>=0 and x<=1 and y<=1)
                end
            end
        end
        for _,npc in pairs(c.trainers) do
            trainers=trainers+1
            assert(npc.map>0 and npc.x>=0 and npc.x<=1 and npc.y>=0 and npc.y<=1)
        end
        assert(skills==32 and ranks==155 and beasts==356 and trainers==18 and unknown==21)
        assert(c.skills["shadow-resistance"].ranks[4].level==nil and c.skills["natural-armor"].sequential)
        assert(not c.beasts[3241] and not c.beasts[11359] and not c.beasts[15067] and c.beasts[3653].instance)
    end)
    test("pet and hunter knowledge produce independent training instructions",function()
        local p=hunterPet(71)
        G.known,G.checked={},{}
        assert(G.advice(rank,p,true)=="unknown")
        G.checked[rank.learn]=true
        assert(G.advice(rank,p,true)=="beast")
        G.known[rank.learn]=true
        p.points=4
        assert(G.advice(rank,p,true)=="points")
        p.points=5
        assert(G.advice(rank,p,true)=="learned" and G.advice(rank,p,false)=="learned")
        p.alive=false
        assert(G.advice(rank,p,true)=="learned")
        p.alive,p.level=true,12
        assert(G.advice(rank,p,true)=="level")
        p.ranks["furious-howl"]=2
        assert(G.advice(rank,p,true)=="trained")
        p.family="Crab"
        assert(G.advice(rank,p,true)=="family")
        p.complete=false
        assert(G.advice(c.skills.claw.ranks[1],p,true)=="unknown")
        assert(G.advice(c.skills["lava-breath"].ranks[1],p,true)=="unconfirmed")
        p.complete=true
        local growl=c.skills.growl.ranks[3]
        p.level=32
        G.checked[growl.learn]=true
        assert(G.advice(growl,p,true)=="directory" and not G.canTrack(p,growl))
        G.known[growl.learn]=true
        p.level,p.points=40,-3
        assert(G.advice(growl,p,true)=="learned")
        assert(G.cost(c.skills.dash.ranks[2],p)==nil)
        local armor=c.skills["natural-armor"]
        G.known,G.checked={},{}
        for _,r in ipairs(armor.ranks) do G.checked[r.learn]=true end
        p.level,p.points=50,500
        assert(G.searchRank(armor,"",p)==armor.ranks[1] and not G.canTrack(p,armor.ranks[1]))
        assert(G.advice(armor.ranks[4],p,true)=="directory" and not G.best(armor,p))
        local mine3=c.skills.mine.ranks[3]
        local bird={name="Talon",id=72,family="Bird of Prey",level=30,alive=true,complete=true,ranks={mine=2},points=20,activeCount=1}
        G.checked[mine3.learn]=true
        assert(G.advice(mine3,bird,true)=="hunterLevel")
        local oldLevel=UnitLevel
        UnitLevel=function() return 60 end
        assert(G.advice(mine3,bird,true)=="beast")
        UnitLevel=oldLevel
        local lt4=G.sources(c.skills["lightning-breath"].ranks[4])
        assert(#lt4==2 and lt4[1].min and lt4[2].min)
    end)
    test("a tracked trip survives pet swaps and reload without mixing two same-name pets",function()
        ForeverPetModesTraining=nil
        local p=hunterPet(73)
        G.pet=p
        local db=G.storage()
        db.pets[p.id]=p
        G.known,G.checked=db.learned,{[rank.learn]=true}
        G.track(p,rank)
        assert(G.goalText():find("Stable Ash"))
        G.pet=hunterPet(74)
        G.pet.ranks["furious-howl"]=2
        assert(G.goalPet()==p and G.goalText():find("teacher"))
        db.learned[rank.learn]=true
        assert(G.goalText()=="Hunter knows this rank")
        G.pet=p
        assert(G.goalText()=="Hunter knows this rank")
        p.ranks["furious-howl"]=2
        assert(G.goalText():find("Complete"))
        G.track(p,rank)
        assert(not G.getGoal())
        local intended=hunterPet(80)
        db.pets[intended.id]=intended
        db.learned[rank.learn]=nil
        G.track(intended,rank)
        G.pet={name="Bruiser",id=82,family="Bear",level=32,alive=true,complete=true,ranks={},points=10,activeCount=1}
        assert(G.goalText()=="Stable Bruiser before taming a teacher")
        G.pet=intended
        local oldCombat=InCombatLockdown
        InCombatLockdown=function() return true end
        G.events.scripts.OnEvent(G.events,"CHAT_MSG_SYSTEM","You have learned a new ability: |Hspell:"..rank.learn.."|h[Furious Howl]|h.")
        InCombatLockdown=oldCombat
        assert(G.knowledge(rank)==true)
        G.track(intended,rank)
    end)
    test("completed trips release discovery without losing the receipt or destination",function()
        ForeverPetModesTraining=nil
        local db=G.storage()
        local p=hunterPet(310)
        local bear={name="Bear",family="Bear",id=311,alive=true,complete=true,points=25,level=35,activeCount=2,ranks={claw=4}}
        db.pets[bear.id],G.pet=bear,p
        G.known,G.checked=db.learned,{[rank.learn]=true}
        local r=c.skills.claw.ranks[5]
        G.checked[r.learn]=true
        local oldLevel=UnitLevel
        UnitLevel=function() return 35 end
        local _,_,_,source=G.searchRank(c.skills.claw,"vile sting",bear)
        G.track(bear,r,source)
        assert(G.goalPet()==bear and G.getGoal().sourceID==source.id)
        ForeverPetModesTraining=F.copy(db)
        G.known=G.storage().learned
        assert(G.trackedSource(r,G.goalPet()).name=="Vile Sting")
        G.known[r.learn],G.goalPet().ranks.claw=true,5
        assert(G.goalText():find("Complete") and G.goalPet()==p)
        assert(G.discover(3825,27,"Useful upgrades")[1]==rank)
        G.track(bear,r)
        UnitLevel=oldLevel
        assert(not G.getGoal())
    end)
    test("the local trip planner combines only useful ranks and updates after learning",function()
        local p=hunterPet(313)
        local bite=c.skills.bite.ranks[4]
        G.pet,G.known,G.checked=p,{},{[rank.learn]=true,[bite.learn]=true}
        local _,_,_,source=G.searchRank(howl,"ghostpaw alpha",p)
        local trips=G.zoneTrips(p,source.map,"ghostpaw alpha")
        assert(#trips==1 and trips[1].source.id==3825 and #trips[1].upgrades==2)
        assert(#G.alsoTeaches(source,rank,p)==1)
        G.known[bite.learn]=true
        assert(#G.alsoTeaches(source,rank,p)==0)
        G.known[rank.learn]=true
        assert(#G.zoneTrips(p,source.map,"ghostpaw alpha")==0)
        assert(#G.zoneTrips(p,nil,"")==0)
        G.known={}
        p.family="Crab"
        assert(#G.zoneTrips(p,source.map,"ghostpaw alpha")==0)
    end)
    test("the current training window takes priority over inferred passive order and costs",function()
        local p=hunterPet(312)
        p.points=200
        local armor=c.skills["natural-armor"]
        G.pet,G.known,G.checked=p,{},{}
        for i=1,5 do G.known[armor.ranks[i].learn]=true end
        G.services,G.servicePet={[armor.ranks[5].learn]="available"},p
        assert(G.best(armor,p)==armor.ranks[5] and G.advice(armor.ranks[5],p,true)=="ready")
        G.services=nil
        assert(G.advice(armor.ranks[5],p,true)=="learned")
        p.points,p.activeCount=0,4
        local warning=G.blockers(c.skills.bite.ranks[4],p)
        assert(warning:find("10 TP") and warning:find("4 active skills"))
    end)
    test("a pet can teach its hunter, and its next level unlock stays visible",function()
        G.known,G.checked={},{}
        local pet=hunterPet(81)
        pet.level=20
        G.pet=pet
        G.checked[howl.ranks[1].learn]=true
        assert(G.advice(howl.ranks[1],pet,true)=="practice")
        local ready,label=G.lessonReady(pet)
        assert(ready and label:find("Practice "))
        assert(G.advice(howl.ranks[1],pet,false)=="trained")
        G.known[howl.ranks[1].learn]=true
        local suggested,_,hint=G.best(howl,pet)
        assert(suggested==howl.ranks[2] and hint:find("Next rank at pet level"))
        local ursius={name="Ursius",id=99,family="Bear",level=56,alive=true,complete=true,ranks={swipe=5},points=0,activeCount=1}
        G.pet=ursius
        local swipe5=c.skills.swipe.ranks[5]
        G.checked[swipe5.learn]=true
        local bestSwipe,_,swipeHint=G.best(c.skills.swipe,ursius)
        assert(bestSwipe==swipe5 and swipeHint:find("Use this pet"))
    end)
    test("discovery hides known, too-high, incompatible and uncertain upgrades",function()
        local p=hunterPet(23)
        G.pet=p
        G.known,G.checked={},{[rank.learn]=true}
        local id=rank.teachers[1]
        local function shows(mode,level)
            for _,r in ipairs(G.discover(id,level or 26,mode)) do if r==rank then return true end end
        end
        assert(shows("Useful upgrades"))
        assert(not shows("Useful upgrades",99) and not shows("Off"))
        G.known[rank.learn]=true
        assert(not shows("Useful upgrades") and shows("All teachable ranks"))
        G.known[rank.learn]=nil
        p.family="Bear"
        assert(not shows("Useful upgrades"))
        p.family,p.complete="Wolf",false
        assert(not shows("Useful upgrades"))
        p.complete=true
        p.level=10
        G.track(p,rank)
        assert(not G.getGoal() and not shows("Useful upgrades"))
        local lines,postCall={},nil
        local tip=GameTooltip
        local oldAdd,oldGetUnit=tip.AddLine,tip.GetUnit
        local oldProc,oldType,oldHooked=TooltipDataProcessor,Enum.TooltipDataType,G.hooked
        Enum.TooltipDataType={Unit=1}
        TooltipDataProcessor={AddTooltipPostCall=function(kind,fn) assert(kind==1) postCall=fn end}
        G.hooked=false
        G.installTooltip()
        assert(G.hooked and postCall)
        tip.AddLine=function(_,line) lines[#lines+1]=line end
        tip.GetUnit=function() return "target","target" end
        local oldGUID,oldCtrl,oldLvl,oldMode=UnitGUID,UnitPlayerControlled,UnitLevel,F.db.trainingHints
        UnitGUID=function() return "Creature-0-0-0-0-"..id.."-0" end
        UnitPlayerControlled=function() return false end
        UnitLevel=function(u) return u=="player" and 32 or 26 end
        F.db.trainingHints="All teachable ranks"
        G.known[rank.learn]=true
        postCall(tip)
        assert(table.concat(lines,"\n"):find("Known",1,true))
        lines={}
        G.known[rank.learn]=nil
        p.family="Bear"
        postCall(tip)
        assert(table.concat(lines,"\n"):find("Bear cannot learn",1,true))
        lines={}
        UnitLevel=function(u) return u=="player" and 20 or 26 end
        postCall(tip)
        assert(table.concat(lines,"\n"):find("Too high to tame",1,true))
        tip.AddLine,tip.GetUnit,UnitGUID,UnitPlayerControlled,UnitLevel,F.db.trainingHints=oldAdd,oldGetUnit,oldGUID,oldCtrl,oldLvl,oldMode
        TooltipDataProcessor,Enum.TooltipDataType,G.hooked=oldProc,oldType,oldHooked
    end)
    test("source search selects the rank taught by the named beast and respects trainer faction",function()
        G.known,G.checked={},{[rank.learn]=true}
        local r,_,_,source=G.searchRank(howl,"ghostpaw alpha",hunterPet(19))
        assert(r.number==2 and source.name=="Ghostpaw Alpha")
        local previous=UnitFactionGroup
        UnitFactionGroup=function() return "Horde" end
        local growl=c.skills.growl.ranks[3]
        assert(#G.sources(growl)==0)
        growl.offers,growl.sourceCache=c.trainers,nil
        local rows=G.sources(growl)
        assert(#rows>0)
        for _,row in ipairs(rows) do assert(row.side~="alliance") end
        growl.offers,growl.sourceCache=nil,nil
        UnitFactionGroup=previous
    end)
    test("live pet scans, trainer observations and partial spellbooks preserve separate histories",function()
        local originalBook,originalStable,originalFamily=C_SpellBook,C_StableInfo,UnitCreatureFamily
        local originalBank=Enum.SpellBookSpellBank
        local originalLink,originalCount,originalInfo=GetTrainerServiceItemLink,GetNumTrainerServices,GetTrainerServiceInfo
        local originalExists=UnitExists
        ForeverPetModesTraining=nil
        Enum.SpellBookSpellBank={Pet=1}
        UnitExists=function(unit) return unit~="npc" end
        UnitCreatureFamily=function() return "Wolf",1 end
        local number, incomplete=37,false
        C_StableInfo={GetStablePetInfo=function() return {name=UnitName("pet"),familyName="Wolf",petNumber=number} end}
        C_SpellBook={HasPetSpells=function() return 2 end,IsSpellKnown=function() return false end,
            GetSpellBookItemInfo=function(i)
                if i==2 and incomplete then return nil end
                return {spellID=i==1 and rank.spell or c.skills.growl.ranks[1].spell}
            end}
        G.refresh()
        assert(G.pet.id==37 and G.pet.complete and G.pet.ranks["furious-howl"]==2 and G.knowledge(rank)==false)
        GetTrainerServiceItemLink=function() return "|Hspell:"..rank.learn.."|h" end
        GetNumTrainerServices=function() return 1 end
        GetTrainerServiceInfo=function() return "Howl","used" end
        G.events.scripts.OnEvent(G.events,"TRAINER_SHOW")
        assert(G.knowledge(rank))
        incomplete=true
        G.refresh()
        assert(not G.pet.complete and G.storage().pets[37].complete)
        number=38
        G.refresh()
        assert(G.pet.id==38 and G.storage().pets[37].id==37 and G.knowledge(rank))
        C_SpellBook,C_StableInfo,UnitCreatureFamily=originalBook,originalStable,originalFamily
        Enum.SpellBookSpellBank,UnitExists=originalBank,originalExists
        GetTrainerServiceItemLink,GetNumTrainerServices,GetTrainerServiceInfo=originalLink,originalCount,originalInfo
        G.services=nil
    end)
    test("map browsing preserves the waypoint and distinguishes a zone from multiple recordings",function()
        local oldMap,oldOpen,oldPoint,oldFrame,oldHook=C_Map,OpenWorldMap,UiMapPoint,WorldMapFrame,hooksecurefunc
        local map,waypoint=0,nil
        local canvas=CreateFrame("Frame")
        canvas.GetHeight=function() return 600 end
        canvas.GetWidth=function() return 800 end
        canvas.GetFrameLevel=function() return 10 end
        WorldMapFrame=CreateFrame("Frame")
        WorldMapFrame.GetCanvas=function() return canvas end
        OpenWorldMap=function(id) map=id end
        local hook
        hooksecurefunc=function(_,_,fn) hook=fn end
        C_Map={SetUserWaypoint=function(point) waypoint=point end}
        UiMapPoint={CreateFromCoordinates=function(id,x,y) return {id,x,y} end}
        local loc=G.sources(rank)[1]
        assert(loc.map and loc.packed)
        G.mapLocation(loc,false)
        assert(map==loc.map and not waypoint and hook)
        local pin
        for _,f in ipairs(frames) do if f.nx and f.ny then pin=f break end end
        assert(pin and pin.scripts.OnEnter and canvas.scripts.OnSizeChanged)
        local oldW,oldH=canvas.GetWidth,canvas.GetHeight
        canvas.GetWidth,canvas.GetHeight=function() return 1600 end,function() return 1200 end
        canvas.scripts.OnSizeChanged(canvas)
        assert(math.abs(pin.lastPoint[4]-pin.nx*1600)<0.01)
        pin.scripts.OnEnter(pin)
        assert(GameTooltip:GetText()==loc.name)
        canvas.GetWidth,canvas.GetHeight=oldW,oldH
        G.mapLocation(loc,true)
        assert(waypoint[1]==loc.map and waypoint[2]>=0 and waypoint[2]<=1)
        G.mapLocation({map=1234},false)
        assert(map==1234 and waypoint[1]==loc.map)
        C_Map,OpenWorldMap,UiMapPoint,WorldMapFrame,hooksecurefunc=oldMap,oldOpen,oldPoint,oldFrame,oldHook
    end)
    test("portrait, slash and settings open the same responsive guide",function()
        local oldW,oldH=UIParent.GetWidth,UIParent.GetHeight
        local width,height=1200,800
        UIParent.GetWidth=function() return width end
        UIParent.GetHeight=function() return height end
        F.panel.moodIcon.details:Show()
        F.panel.moodIcon.scripts.OnClick()
        local w
        for _,f in ipairs(frames) do if f.globalName=="ForeverPetModesTrainingGuide" then w=f end end
        assert(w and w:IsShown() and not F.panel.moodIcon.details:IsShown())
        local oldExists,savedPets,savedLast=UnitExists,G.storage().pets,G.storage().lastPet
        UnitExists=function() return false end
        G.storage().pets={}
        G.storage().lastPet=nil
        w.close.scripts.OnClick()
        F.openTrainingGuide()
        assert(w.all)
        UnitExists,G.storage().pets,G.storage().lastPet=oldExists,savedPets,savedLast
        F.openTrainingGuide()
        assert(not w.all)
        SlashCmdList.FOREVERPETMODES("training")
        assert(w and w:IsShown() and w.library:IsShown() and w.detailPane:IsShown())
        assert(w.list.rows[1].note:GetText()~="" and w.skillName:GetText()~="")
        local beforeArrow=w.skill
        w.search.scripts.OnArrowPressed(w.search,"LEFT")
        assert(w.skill==beforeArrow)
        w.search.scripts.OnArrowPressed(w.search,"DOWN")
        assert(w.skill~=beforeArrow)
        local growl3=c.skills.growl.ranks[3]
        G.known[growl3.learn],G.checked[growl3.learn]=nil,true
        local oldName,oldFam=UnitName,UnitCreatureFamily
        UnitName=function() return "Bear" end
        UnitCreatureFamily=function() return "Bear",4 end
        G.refresh()
        F.refreshTrainingGuide()
        assert(not w.identity:GetText():find("Bear  ·  Bear",1,true))
        UnitName,UnitCreatureFamily=oldName,oldFam
        G.refresh()
        w.skill,w.rank=c.skills.growl,growl3
        F.refreshTrainingGuide()
        assert(not w.cost:GetText():find("4s 40c",1,true) and not w.pin.enabled and not w.map.enabled)
        G.known[growl3.learn]=true
        F.refreshTrainingGuide()
        assert(not w.cost:GetText():find("4s 40c",1,true))
        assert(w.noSource:GetText():find("Already learned by hunter",1,true))
        G.known[growl3.learn]=nil
        local activeBefore=G.pet
        G.pet=hunterPet(566)
        G.storage().learned[rank.learn]=nil
        G.known,G.checked=G.storage().learned,{[rank.learn]=true,[growl3.learn]=true,[c.skills.bite.ranks[4].learn]=true}
        w.every.scripts.OnClick()
        local foundRankNote
        for _,row in ipairs(w.list.rows) do
            if row:IsShown() and row.note:GetText():find("Rank ",1,true) then foundRankNote=true break end
        end
        assert(foundRankNote)
        assert(not w.pin.enabled and not w.map.enabled)
        w.search:SetText("Ghostpaw Alpha")
        w.search.scripts.OnTextChanged()
        assert(w.clearSearch:IsShown())
        local matched
        for _,row in ipairs(w.list.rows) do
            if row:IsShown() and row.item.skill==howl then row.choose() matched=true break end
        end
        assert(matched and w.rank.number==2 and w.source.name=="Ghostpaw Alpha")
        assert(w.sources.rows[1].layoutHeight==25)
        w.clearSearch.scripts.OnClick()
        assert(w.search:GetText()=="" and not w.clearSearch:IsShown())
        width,height=500,475
        F.refreshTrainingGuide()
        assert(w.detailPane:IsShown() and not w.library:IsShown() and w.back:IsShown())
        assert(w.sources.rows[1].layoutHeight==33)
        w.back.scripts.OnClick()
        assert(w.library:IsShown() and not w.detailPane:IsShown())
        w.list.rows[1].choose()
        assert(w.detailPane:IsShown())
        local x=w.track.lastPoint[2]
        assert(x>=w.pin.lastPoint[2]+w.pin.layoutWidth)
        assert(-w.map.lastPoint[3]>=-w.sources.lastPoint[3]+w.sources.layoutHeight)
        local intended=hunterPet(80)
        G.storage().pets[intended.id]=intended
        G.track(intended,rank)
        w.goal.scripts.OnClick()
        for _,screen in ipairs({{360,390},{500,475},{740,495},{1920,1080}}) do
            width,height=unpack(screen)
            F.refreshTrainingGuide()
            assert(w.goal:IsShown() and w.detailPane:IsShown())
            assert(w.layoutHeight*w.scale<=height and w.layoutWidth*w.scale<=width)
            assert(w.heading.lastPoint[2]+w.heading.layoutWidth<w.layoutWidth-14-w.close.layoutWidth-6-w.petSelect.layoutWidth)
            assert(-w.identity.lastPoint[3]>=40)
            assert(w.track.lastPoint[2]>=w.pin.lastPoint[2]+w.pin.layoutWidth)
            assert(-w.map.lastPoint[3]>=-w.sources.lastPoint[3]+w.sources.layoutHeight)
            assert(w.sources.layoutHeight>=60)
            assert(w.library:IsShown()==(width>=740))
        end
        local oldMap,oldOpen,oldPoint,oldFrame,oldHook=C_Map,OpenWorldMap,UiMapPoint,WorldMapFrame,hooksecurefunc
        WorldMapFrame=CreateFrame("Frame")
        WorldMapFrame:Show()
        OpenWorldMap=function() WorldMapFrame:Show() end
        hooksecurefunc=function() end
        C_Map={SetUserWaypoint=function() end}
        UiMapPoint={CreateFromCoordinates=function(id,x,y) return {id,x,y} end}
        w.pin.scripts.OnClick()
        assert(not w:IsShown())
        WorldMapFrame.scripts.OnHide()
        assert(not w:IsShown())
        F.openTrainingGuide()
        w.goal.scripts.OnClick()
        w.map.scripts.OnClick()
        assert(not w:IsShown())
        WorldMapFrame.scripts.OnHide()
        assert(w:IsShown())
        C_Map,OpenWorldMap,UiMapPoint,WorldMapFrame,hooksecurefunc=oldMap,oldOpen,oldPoint,oldFrame,oldHook
        G.track(intended,rank)
        G.pet=activeBefore
        w.search:SetText("no such beast or skill")
        w.search.scripts.OnTextChanged()
        assert(w.empty:IsShown() and not w.detailPane:IsShown())
        w.close.scripts.OnClick()
        assert(not w:IsShown())
        UIParent.GetWidth,UIParent.GetHeight=oldW,oldH
    end)
    test("changing pets resets the recommendation and searched or tracked teachers are visible",function()
        local w
        for _,f in ipairs(frames) do if f.globalName=="ForeverPetModesTrainingGuide" then w=f end end
        local oldW,oldH=UIParent.GetWidth,UIParent.GetHeight
        UIParent.GetWidth=function() return 1200 end
        UIParent.GetHeight=function() return 800 end
        local db=G.storage()
        local p={name="Bear",family="Bear",id=451,alive=true,complete=true,level=35,points=25,ranks={claw=4},activeCount=1}
        local q={name="Cat",family="Cat",id=452,alive=true,complete=true,level=16,points=25,ranks={claw=1},activeCount=1}
        db.pets[p.id],db.pets[q.id],G.pet=p,q,p
        G.checked,G.known={},{}
        for _,r in ipairs(c.skills.claw.ranks) do G.checked[r.learn]=true end
        local oldLevel=UnitLevel
        UnitLevel=function() return 35 end
        G.known[c.skills.claw.ranks[3].learn]=true
        G.known[c.skills.claw.ranks[4].learn]=true
        w:Show()
        w.all,w.petChoice=false,p.id
        w.search:SetText("claw")
        F.refreshTrainingGuide()
        assert(w.rank.number==5)
        G.pet,w.petChoice=q,q.id
        F.refreshTrainingGuide()
        assert(w.rank.number==3 and w.step:GetText():find("Hunter knows") and not w.pin.enabled)
        G.pet,w.petChoice=p,p.id
        w.sources.SetVerticalScroll=function(self,v) self.offset=v end
        w.sources.GetVerticalScroll=function(self) return self.offset or 0 end
        w.search:SetText("Scorpashi Lasher")
        F.refreshTrainingGuide()
        assert(w.source.name=="Scorpashi Lasher")
        local top
        for _,row in ipairs(w.sources.rows) do if row.shown and row.bar.shown then top=-row.lastPoint[3] end end
        assert(top>=w.sources.offset and top+w.sources.rowHeight<=w.sources.offset+w.sources.layoutHeight)
        w.search:SetText("claw")
        F.refreshTrainingGuide()
        for _,row in ipairs(w.sources.rows) do if row.shown and row.title:GetText()=="Vile Sting" then row.choose() end end
        w.track.scripts.OnClick()
        w.goal.scripts.OnClick()
        assert(w.source and w.source.name=="Vile Sting")
        w.sources.rows[1].choose()
        local other=w.source
        assert(w.track.label:GetText()=="Use teacher" and G.getGoal().sourceID~=other.id)
        w.track.scripts.OnClick()
        assert(w.track.label:GetText()=="Stop tracking" and G.getGoal().sourceID==other.id)
        G.getGoal().sourceID=-1
        w.goal.scripts.OnClick()
        assert(not w.source and not w.pin.enabled and not w.map.enabled)
        G.track(p,w.rank)
        UnitLevel=oldLevel
        w:Hide()
        UIParent.GetWidth,UIParent.GetHeight=oldW,oldH
    end)
    test("a local teacher lets the hunter switch useful ranks without losing the beast",function()
        local w
        for _,f in ipairs(frames) do if f.globalName=="ForeverPetModesTrainingGuide" then w=f end end
        local oldMap,oldWidth,oldHeight=C_Map,UIParent.GetWidth,UIParent.GetHeight
        local width,height=1200,800
        UIParent.GetWidth=function() return width end
        UIParent.GetHeight=function() return height end
        local p=hunterPet(473)
        G.pet=p
        local bite=c.skills.bite.ranks[4]
        G.known,G.checked={},{[rank.learn]=true,[bite.learn]=true}
        local _,_,_,src=G.searchRank(howl,"ghostpaw alpha",p)
        C_Map={GetBestMapForUnit=function() return src.map end}
        w.petChoice="active"
        w:Show()
        w.search:SetText("ghostpaw alpha")
        w.nearby.scripts.OnClick()
        assert(w.list.rows[1].title:GetText()=="Ghostpaw Alpha")
        assert(w.where:GetText():find("Also teaches") and w.source.id==3825)
        local first,bonus=w.rank,w.bonusRank
        w.sourceHint.scripts.OnClick()
        assert(w.rank==bonus and w.source.id==3825 and w.bonusRank==first)
        G.known[bonus.learn]=true
        F.refreshTrainingGuide()
        assert(not w.bonusRank and w.rank==first)
        for _,screen in ipairs({{360,390},{600,470},{740,495},{1920,1080}}) do
            width,height=unpack(screen)
            F.refreshTrainingGuide()
            assert(w.source.id==3825 and w.track.lastPoint[2]>w.pin.lastPoint[2]+w.pin.layoutWidth)
            assert(-w.map.lastPoint[3]>=-w.sources.lastPoint[3]+w.sources.layoutHeight)
            assert(w.nearby.lastPoint[2]+w.nearby.layoutWidth<=w.library.layoutWidth)
        end
        G.known[first.learn]=true
        F.refreshTrainingGuide()
        assert(w.empty:IsShown() and not w.detailPane:IsShown())
        w.mine.scripts.OnClick()
        w:Hide()
        C_Map,UIParent.GetWidth,UIParent.GetHeight=oldMap,oldWidth,oldHeight
    end)
    test("disputed costs and levels can never produce advice without an exact live service",function()
        local costs, levels, links = 0,0,0
        for _,s in ipairs(G.skills) do
            for _,r in ipairs(s.ranks) do
                if not s.unconfirmed and not r.cost then costs=costs+1 end
                if not s.unconfirmed and not r.level then levels=levels+1 end
                links=links+#(r.teachers or {})
            end
        end
        assert(costs==11 and levels==1 and links==416)
        local p=hunterPet(77)
        p.family,p.points="Fox",0
        G.pet,G.known,G.checked=p,{},{}
        local dance=c.skills["tricksters-dance"].ranks[1]
        G.checked[dance.learn]=true
        assert(not G.best(dance.skill,p) and not G.canTrack(p,dance))
        assert(not G.upgradeCost(dance,p) and #G.sources(dance)==0)
        G.known[dance.learn]=true
        assert(G.advice(dance,p,true)=="unconfirmed" and not G.lessonReady(p))
        G.services,G.servicePet={[dance.learn]="available"},p
        assert(G.advice(dance,p,true)=="ready" and G.lessonReady(p))
        assert(not G.upgradeCost(dance,p) and #G.destinations(dance,p)==0)
        G.services,G.servicePet=nil,nil
        local resistance=c.skills["shadow-resistance"].ranks[4]
        p.level=42
        G.known[resistance.learn]=true
        assert(G.advice(resistance,p,true)=="unconfirmed")
    end)
    test("no partial or disputed beast can enter search, a tooltip, a goal or a route",function()
        ForeverPetModesTraining=nil
        local p=hunterPet(901)
        p.family,p.ranks="Bear",{claw=4}
        local claw=c.skills.claw.ranks[5]
        local oldLevel=UnitLevel
        UnitLevel=function() return 40 end
        G.pet,G.known,G.checked=p,{},{[claw.learn]=true}
        assert(not G.searchRank(claw.skill,"low plains buzzard",p))
        for _,mode in ipairs({"Useful upgrades","All teachable ranks"}) do
            assert(#G.discover(263343,37,mode)==0)
            assert(#G.discover(5937,nil,mode)==0 and #G.discover(5937,36,mode)==0)
            assert(G.discover(5937,35,mode)[1]==claw)
        end
        assert(#G.zoneTrips(p,2548,"low plains buzzard")==0)
        local _,_,_,source=G.searchRank(claw.skill,"vile sting",p)
        assert(source and G.canNavigate(claw,p,source))
        G.track(p,claw,{id=263343,map=2548})
        assert(not G.getGoal())
        local db=G.storage()
        db.pets[p.id]=p
        db.goal={key="claw",rank=5,pet=p.id,sourceID=263343,sourceMap=2548}
        G.pet=hunterPet(902)
        assert(G.goalPet()==G.pet and G.goalText():find("Paused"))
        assert(not G.trackedSource(claw,p))
        G.track(p,claw,source)
        assert(G.goalPet()==p and G.trackedSource(claw,p)==source)
        UnitLevel=function() return nil end
        assert(#G.destinations(claw,p)==0 and #G.discover(5937,35,"Useful upgrades")==0)
        assert(G.goalPet()==G.pet and not G.canNavigate(claw,p,source))
        UnitLevel=oldLevel
        G.track(p,claw)
    end)
    test("a creature cannot inherit another rank or a second zone by association",function()
        -- Marsh Owl has records on multiple maps, only one matches the reference.
        local mine=c.skills.mine.ranks[3]
        local rows=G.sources(mine)
        assert(#rows==1 and rows[1].map==1416 and rows[1].id==272389)
        local noPath=c.skills.mine.ranks[2]
        local bird=hunterPet(903)
        bird.family,bird.ranks="Bird of Prey",{}
        G.known,G.checked={},{[noPath.learn]=true}
        assert(#G.sources(noPath)==0 and G.advice(noPath,bird,false)=="unconfirmed")
        assert(not G.canTrack(bird,noPath))
        assert(not G.byBeast[263343])
        local wolf=hunterPet(904)
        G.pet=wolf
        G.checked={[rank.learn]=true}
        G.track(wolf,rank)
        wolf.complete=false
        assert(#G.discover(3825,27,"Useful upgrades")==0 and not G.lessonReady(wolf))
        wolf.complete,wolf.level=true,8
        assert(#G.discover(3825,27,"Useful upgrades")==0)
        G.track(wolf,rank)
    end)
    test("only the current readable pet service can override the evidence filter",function()
        local oldBook,oldBank,oldFamily=C_SpellBook,Enum.SpellBookSpellBank,UnitCreatureFamily
        local oldGUID,oldExists,oldStable=UnitGUID,UnitExists,C_StableInfo
        local oldInfo,oldLink,oldCount=GetTrainerServiceInfo,GetTrainerServiceItemLink,GetNumTrainerServices
        local oldFaction=UnitFactionGroup
        local dance=c.skills["tricksters-dance"].ranks[1]
        local growl=c.skills.growl.ranks[3]
        local petID,npc,offer,state,count="Pet-1",false,dance,"available",1
        ForeverPetModesTraining=nil
        C_StableInfo=nil
        UnitExists=function(unit) if unit=="npc" then return npc end return true end
        UnitCreatureFamily=function() return "Fox" end
        UnitGUID=function(unit) return unit=="npc" and "Creature-0-0-0-0-543-0" or petID end
        UnitFactionGroup=function() return "Alliance" end
        Enum.SpellBookSpellBank={Pet=1}
        C_SpellBook={HasPetSpells=function() return 1 end,IsSpellKnown=function() return false end,
            GetSpellBookItemInfo=function() return {spellID=c.skills.growl.ranks[1].spell} end}
        GetNumTrainerServices=function() return count end
        GetTrainerServiceItemLink=function() return offer and ("|Hspell:"..offer.learn.."|h") end
        GetTrainerServiceInfo=function(i) return "Skill",i==2 and "unavailable" or state end
        local function fire(event)
            G.events.scripts.OnEvent(G.events,event)
            G.refresh()
        end
        fire("TRAINER_SHOW")
        assert(G.pet.alive and G.advice(dance,G.pet,true)=="ready" and G.hasLesson and G.lessonText:find("Teach "))
        petID="Pet-2"
        G.refresh()
        assert(not G.hasLesson and G.advice(dance,G.pet,true)=="unconfirmed")
        count=2
        fire("TRAINER_UPDATE")
        assert(not G.hasLesson)
        count,offer=1,nil
        fire("TRAINER_UPDATE")
        assert(not G.hasLesson)
        offer=dance
        fire("TRAINER_UPDATE")
        assert(G.hasLesson)
        fire("TRAINER_CLOSED")
        assert(not G.hasLesson)
        npc,offer=true,growl
        fire("TRAINER_SHOW")
        assert(not G.hasLesson and G.knowledge(growl)==false)
        assert(#G.sources(growl)==1 and G.sources(growl)[1].id==543)
        assert(G.advice(growl,G.pet,true)=="trainer" and G.canTrack(G.pet,growl))
        assert(#G.sources(c.skills.growl.ranks[4])==0)
        state="unavailable"
        fire("TRAINER_UPDATE")
        assert(#G.sources(growl)==0)
        growl.sourceCache,growl.offers=nil,nil
        fire("TRAINER_CLOSED")
        C_SpellBook,Enum.SpellBookSpellBank,UnitCreatureFamily=oldBook,oldBank,oldFamily
        UnitGUID,UnitExists,C_StableInfo=oldGUID,oldExists,oldStable
        GetTrainerServiceInfo,GetTrainerServiceItemLink,GetNumTrainerServices=oldInfo,oldLink,oldCount
        UnitFactionGroup=oldFaction
    end)
    test("reference rows and stale guide clicks cannot replace a goal or waypoint",function()
        local w
        for _,f in ipairs(frames) do if f.globalName=="ForeverPetModesTrainingGuide" then w=f end end
        local oldW,oldH,oldMap,oldOpen,oldPoint=UIParent.GetWidth,UIParent.GetHeight,C_Map,OpenWorldMap,UiMapPoint
        UIParent.GetWidth=function() return 1200 end
        UIParent.GetHeight=function() return 800 end
        local function unexpected() error("Navigation from an ineligible rank") end
        C_Map={SetUserWaypoint=unexpected}
        UiMapPoint={CreateFromCoordinates=unexpected}
        OpenWorldMap=unexpected
        ForeverPetModesTraining=nil
        local p=hunterPet(905)
        local dance=c.skills["tricksters-dance"].ranks[1]
        G.pet,G.known,G.checked=p,{},{[rank.learn]=true,[dance.learn]=true}
        w.petChoice,w.all,w.zone="active",true,false
        w:Show()
        w.search:SetText("Ghostpaw Alpha")
        F.refreshTrainingGuide()
        assert(w.source and w.map.enabled and w.pin.enabled and w.track.enabled)
        G.known[rank.learn]=true
        w.pin.scripts.OnClick()
        w.map.scripts.OnClick()
        w.track.scripts.OnClick()
        assert(not G.getGoal())
        p.family="Fox"
        w.search:SetText("Trickster")
        F.refreshTrainingGuide()
        assert(w.rank==dance and w.step:GetText()=="Reference only")
        assert(not w.cost:GetText():find("TP") and not w.source and not w.bonusRank)
        assert(not w.map.enabled and not w.pin.enabled and not w.track.enabled)
        w.track.scripts.OnClick()
        assert(not G.getGoal())
        local db=G.storage()
        db.pets[p.id]=p
        db.goal={key=dance.skill.key,rank=1,pet=p.id}
        w.goal.scripts.OnClick()
        assert(w.goal.label:GetText():find("Paused") and w.track.label:GetText()=="Stop tracking")
        w.track.scripts.OnClick()
        assert(not G.getGoal())
        w:Hide()
        UIParent.GetWidth,UIParent.GetHeight,C_Map,OpenWorldMap,UiMapPoint=oldW,oldH,oldMap,oldOpen,oldPoint
    end)
    test("every rank without a reviewed route stays inert even with perfect player stats",function()
        local oldLevel=UnitLevel
        UnitLevel=function() return 60 end
        local checked=0
        G.known,G.checked,G.services,G.servicePet={},{},nil,nil
        for _,skill in ipairs(G.skills) do
            for _,r in ipairs(skill.ranks) do
                if not r.level or not r.cost or (not skill.trainer and not r.teachers) then
                    checked=checked+1
                    local p=hunterPet(1200+checked)
                    p.level,p.points,p.family,p.ranks=60,999,skill.families[1] or "Wolf",{}
                    G.pet=p
                    if r.learn then G.checked[r.learn]=true end
                    assert(G.advice(r,p,true)=="unconfirmed" and not G.canTrack(p,r))
                    assert(G.best(skill,p)~=r and #G.destinations(r,p)==0 and #G.sources(r)==0)
                    if r.learn then G.known[r.learn]=true end
                    assert(G.advice(r,p,true)=="unconfirmed" and not G.lessonReady(p))
                    assert(G.best(skill,p)~=r and not G.canTrack(p,r))
                end
            end
        end
        assert(checked==22)
        UnitLevel=oldLevel
    end)
    test("the last pet and an unreadable or dead current pet cannot authorize a new trip",function()
        ForeverPetModesTraining=nil
        local db,p=G.storage(),hunterPet(950)
        db.pets[p.id],db.lastPet=p,p.id
        G.pet,G.known,G.checked=nil,{},{[rank.learn]=true}
        assert(not G.goalPet() and #G.discover(3825,27,"Useful upgrades")==0)
        G.pet=p
        p.alive=false
        assert(not G.canTrack(p,rank) and #G.destinations(rank,p)==0)
        p.alive,p.complete=true,false
        assert(not G.canTrack(p,rank) and #G.destinations(rank,p)==0)
        p.complete=true
        assert(G.canTrack(p,rank) and #G.destinations(rank,p)>0)
    end)
    test("new trips require readable points and room for the skill",function()
        local p=hunterPet(970)
        local bite=c.skills.bite.ranks[4]
        G.pet,G.known,G.checked=p,{},{[bite.learn]=true}
        for _,row in ipairs({{nil,2,"unknown"},{9,2,"points"},{10,4,"unknown"},{10,nil,"unknown"}}) do
            p.points,p.activeCount=row[1],row[2]
            assert(G.advice(bite,p,true)==row[3])
            assert(not G.canTrack(p,bite) and #G.discover(3825,27,"Useful upgrades")==0)
            assert(#G.destinations(bite,p)==0)
        end
        p.points,p.activeCount=10,3
        assert(G.canTrack(p,bite) and G.discover(3825,27,"Useful upgrades")[1]==bite)
        p.ranks.bite,p.activeCount,p.points=3,4,3
        assert(G.canTrack(p,bite) and G.upgradeCost(bite,p)==3)
    end)
    test("map overlay highlights specific NPCs, beast hunting areas, zoom scaling and map switching",function()
        local oldMap,oldOpen,oldPoint,oldFrame,oldHook=C_Map,OpenWorldMap,UiMapPoint,WorldMapFrame,hooksecurefunc
        local canvas=CreateFrame("Frame")
        canvas.GetWidth=function() return 900 end
        canvas.GetHeight=function() return 600 end
        canvas.GetFrameLevel=function() return 10 end
        local mapID,canvasScale,provider,poiQueried=0,1,nil,false
        local mapFrame=CreateFrame("Frame")
        mapFrame.GetCanvas=function() return canvas end
        mapFrame.GetMapID=function() return mapID end
        mapFrame.GetCanvasScale=function() return canvasScale end
        mapFrame.pinFrameLevelsManager={GetValidFrameLevel=function(_,kind)
            if kind=="PIN_FRAME_LEVEL_AREA_POI" then poiQueried=true return 2060 end
            return 0
        end}
        mapFrame.AddDataProvider=function(_,p) provider=p end
        WorldMapFrame=mapFrame
        OpenWorldMap=function(id) mapID=id mapFrame:Show() end
        hooksecurefunc=function() end
        C_Map={CanSetUserWaypointOnMap=function() return true end,SetUserWaypoint=function() end}
        UiMapPoint={CreateFromCoordinates=function(id,x,y) return {id,x,y} end}
        -- 1) Specific NPC / Pet Trainer marker
        local growl=c.skills.growl.ranks[3]
        local oldFaction=UnitFactionGroup
        UnitFactionGroup=function() return "Alliance" end
        growl.offers,growl.sourceCache={[543]=true},nil
        local trainerLoc=G.sources(growl)[1]
        UnitFactionGroup=oldFaction
        growl.offers,growl.sourceCache=nil,nil
        assert(trainerLoc and trainerLoc.x and trainerLoc.y and trainerLoc.side)
        G.mapLocation(trainerLoc,false)
        assert(poiQueried and provider and mapID==trainerLoc.map)
        local npcPin,calloutFrame,shownPins=nil,nil,0
        for _,f in ipairs(frames) do
            if f:IsShown() then
                if f.pinKind and f.nx then
                    shownPins=shownPins+1
                    if f.pinKind=="npc" then npcPin=f end
                elseif type(f.label)=="table" and f.label.GetText and f.edges then
                    calloutFrame=f
                end
            end
        end
        assert(npcPin and shownPins==1 and npcPin.pulse:IsShown())
        assert(math.abs(npcPin.nx-trainerLoc.x)<0.001 and math.abs(npcPin.ny-trainerLoc.y)<0.001)
        assert(calloutFrame and calloutFrame.pillWidth and calloutFrame.label:GetText():find(trainerLoc.name,1,true))
        -- Verify callout sits clear of pin rim without overlapping it (pin radius 14 + pill half-height 10 = 24 < 30).
        local pinY = npcPin.lastPoint[5]
        local calloutY = calloutFrame.lastPoint[5]
        assert(math.abs(calloutY - pinY) >= 28)
        npcPin.scripts.OnEnter(npcPin)
        assert(GameTooltip:GetText()==trainerLoc.name)
        npcPin.scripts.OnClick(npcPin)
        assert(not npcPin:IsShown() and not calloutFrame:IsShown())
        -- 2) Multi-cluster wild beast hunting area + zoom + DataProvider map switch
        local ghostpaw
        for _,id in ipairs(c.skills["furious-howl"].ranks[2].teachers) do
            if c.beasts[id].name=="Ghostpaw Alpha" then
                for m,p in pairs(c.beasts[id].maps) do
                    ghostpaw={id=id,name="Ghostpaw Alpha",map=m,zone="Darkshore",packed=p,min=29,max=30,class="Wolf"}
                end
            end
        end
        assert(ghostpaw and ghostpaw.packed)
        G.mapLocation(ghostpaw,false)
        assert(mapID==ghostpaw.map)
        local clusterCount,dotCount,sampleCluster=0,0,nil
        for _,f in ipairs(frames) do
            if f:IsShown() then
                if f.pinKind=="cluster" then
                    clusterCount=clusterCount+1
                    sampleCluster=sampleCluster or f
                elseif f.pinKind=="dot" then
                    dotCount=dotCount+1
                end
            end
        end
        -- Spawn dots are non-clickable textures so right-click map zoom-out still works; cluster pins capped at <= 4.
        assert(clusterCount>=2 and clusterCount<=4 and dotCount==0 and sampleCluster)
        assert(calloutFrame:IsShown() and calloutFrame.label:GetText():find("Ghostpaw Alpha",1,true))
        -- Verify zoom scaling updates pins cleanly while preserving world-space coordinate proportion
        canvasScale=2
        provider:OnCanvasScaleChanged()
        assert(sampleCluster.scale and sampleCluster.scale<1)
        assert(math.abs(sampleCluster.lastPoint[4]-(sampleCluster.nx*900)/sampleCluster.scale)<0.01)
        -- Switching away from ghostpaw.map hides overlay; switching back restores it
        mapID=9999
        provider:OnMapChanged()
        assert(not sampleCluster:IsShown() and not calloutFrame:IsShown())
        mapID=ghostpaw.map
        provider:OnMapChanged()
        assert(sampleCluster:IsShown() and calloutFrame:IsShown())
        -- Closing WorldMapFrame hides everything
        mapFrame.scripts.OnHide()
        assert(not sampleCluster:IsShown() and not calloutFrame:IsShown())
        -- 3) Edge clamping keeps wide callout inside map bounds even near left edge
        canvasScale=1
        G.mapLocation({map=1440,name="Extremely Long Edge Trainer Name",zone="Darkshore",x=0.02,y=0.92,side="alliance"},false)
        assert(calloutFrame:IsShown() and calloutFrame.lastPoint[4] >= calloutFrame.pillWidth * 0.5)
        assert(calloutFrame.lastPoint[5] > -0.92 * 600)
        mapFrame.scripts.OnHide()
        -- 4) Zone-only beast displays notice pill cleanly at bottom and clears on hide
        G.mapLocation({map=1234,name="Ta'shkal",zone="Unconfirmed"},false)
        local noticeFrame
        for _,f in ipairs(frames) do
            if f:IsShown() and type(f.label)=="table" and f.label.GetText then
                local text=f.label:GetText()
                if type(text)=="string" and text:find("Ta'shkal",1,true) then
                    noticeFrame=f
                end
            end
        end
        assert(noticeFrame and noticeFrame:IsShown() and noticeFrame.lastPoint[5] < -500)
        mapFrame.scripts.OnHide()
        assert(not noticeFrame:IsShown())
        C_Map,OpenWorldMap,UiMapPoint,WorldMapFrame,hooksecurefunc=oldMap,oldOpen,oldPoint,oldFrame,oldHook
    end)
end
