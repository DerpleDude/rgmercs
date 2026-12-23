local mq                     = require('mq')
local Set                    = require('mq.set')
local Comms                  = require("utils.comms")
local Config                 = require('utils.config')
local Core                   = require("utils.core")
local DanNet                 = require('lib.dannet.helpers')
local Events                 = require("utils.events")
local Globals                = require('utils.globals')
local Logger                 = require("utils.logger")
local Math                   = require("utils.math")
local Modules                = require("utils.modules")
local Movement               = require("utils.movement")
local Strings                = require("utils.strings")
local Targeting              = require("utils.targeting")

local Combat                 = { _version = '1.0', _name = "Combat", _author = 'Derple', }
Combat.__index               = Combat
Combat.PullStuckTime         = 0
Combat.StrangerWarnedIDs     = {}
Combat.FallbackCombatHolding = false

--- Returns true if a group or raid peer within assist range reports the in-game combat flag.
---@return boolean
function Combat.PeerInCombat()
    for _, peer in ipairs(mq.TLO.Raid.Members() > 0 and Comms.GetRaidPeers(false) or Comms.GetGroupPeers(false)) do
        if peer.data and peer.data.InCombat then
            if (mq.TLO.Spawn(string.format("pc =%s", peer.name)).Distance3D() or 999) <= Config:GetSetting('AssistRange') then return true end
        end
    end

    return false
end

--- Returns true if a targetable aggressive mob is within assist range and either we or a nearby peer report the in-game combat flag.
---@return boolean
function Combat.FallbackCombatDetected()
    if not Config:GetSetting('FallbackCombatDetection') then return false end
    if (mq.TLO.SpawnCount(string.format("npc radius %d zradius %d targetable playerstate 4", Config:GetSetting('AssistRange'),
            Config:GetSetting('MAScanZRange')))() or 0) == 0 then
        return false
    end

    return (mq.TLO.Me.CombatState() or ""):lower() == "combat" or Combat.PeerInCombat()
end

--- Returns the current live combat state based on XTarget hater count, falling back on nearby aggressive mobs when XTargets are empty.
---@return string "Combat" if there are active haters or fallback combat is detected, "Downtime" otherwise.
function Combat.GetCombatState()
    local hasHaters = Targeting.HasXTHaters()
    local detected = not hasHaters and Combat.FallbackCombatDetected()

    if detected ~= Combat.FallbackCombatHolding then
        Combat.FallbackCombatHolding = detected
        Logger.log_debug("\ayFallbackCombatDetection:\aw %s", detected and "\agNo XTargets, holding combat on a nearby mob." or "\atReleased.")
    end

    return (hasHaters or detected) and "Combat" or "Downtime"
end

--- Returns the cached combat state from the last main loop frame.
---@return string "Combat" or "Downtime" as of the last frame.
function Combat.GetCachedCombatState()
    return Globals.CurrentState
end

--- Returns true once at least thresholdMs has elapsed since the last combat frame.
---@param thresholdMs number Milliseconds to wait after combat before considering it settled.
---@return boolean
function Combat.CombatSettled(thresholdMs)
    return (Globals.GetTimeMS() - Globals.LastCombatTime) >= thresholdMs
end

--- Designates the main assist from the assist list, raid, group, or self as a fallback.
function Combat.SetMainAssist()
    local inRaid = mq.TLO.Raid.Members() > 0
    local inGroup = mq.TLO.Raid.Members() == 0 and mq.TLO.Group()
    local groupMAInRaid = inRaid and Config:GetSetting('RaidAssistTarget') == 4

    if Config:GetSetting('UseAssistList') then
        if #Config:GetSetting('AssistList') > 0 then
            Logger.log_verbose("SetMainAssist: Checking Assist List.")
            for _, name in ipairs(Config:GetSetting('AssistList')) do
                Logger.log_verbose("SetMainAssist: Checking Assist List: %s", name)
                local listAssistSpawn = mq.TLO.Spawn(string.format("PC =%s", name))
                if listAssistSpawn() and not listAssistSpawn.Dead() then
                    local assistName = listAssistSpawn.CleanName()
                    if listAssistSpawn.ID() ~= Core.GetMainAssistId() then
                        Logger.log_info("SetMainAssist: Setting new assist to %s [%d]", assistName, listAssistSpawn.ID())
                        Globals.MainAssist = assistName or ""
                    end
                    return
                end
            end
        end
    elseif inRaid and not groupMAInRaid then
        Logger.log_verbose("SetMainAssist: Checking Raid Assist.")
        local raidAssistSpawn = mq.TLO.Raid.MainAssist(Config:GetSetting('RaidAssistTarget'))
        if raidAssistSpawn() and (raidAssistSpawn.ID() or 0) > 0 and not raidAssistSpawn.Dead() then
            if raidAssistSpawn.ID() ~= Core.GetMainAssistId() then
                Logger.log_info("SetMainAssist: Setting new assist to %s [%d]", raidAssistSpawn.CleanName(), raidAssistSpawn.ID())
                Globals.MainAssist = raidAssistSpawn.CleanName() or ""
            end
            return
        end
    elseif inGroup or groupMAInRaid then
        Logger.log_verbose("SetMainAssist: Checking Group Assist.")
        local groupAssistSpawn = mq.TLO.Group.MainAssist
        if groupAssistSpawn() and (groupAssistSpawn.ID() or 0) > 0 and not groupAssistSpawn.Dead() then
            if groupAssistSpawn.ID() ~= Core.GetMainAssistId() then
                Logger.log_info("SetMainAssist: Setting new assist to %s [%d]", groupAssistSpawn.CleanName(), groupAssistSpawn.ID())
                Globals.MainAssist = groupAssistSpawn.CleanName() or ""
            end
            return
        end
    else
        Combat.SetMAToSelf()
        return
    end

    -- Check to see if we should fall back to ourselves based on our current group/raid/fallback settings.
    -- If we shouldn't, clear the MA so we don't go rogue on our group/raid and mess something up.
    local fallBackCheck = { false, inGroup, inRaid, true, } -- see SelfAssistFallback setting entry
    local fallBack = Config:GetSetting('SelfAssistFallback')
    if fallBackCheck[fallBack] then
        Combat.SetMAToSelf()
    else
        Globals.MainAssist = ""
    end
end

--- Falls back to setting ourselves as the main assist.
function Combat.SetMAToSelf()
    if not Core.IAmMA() then -- only give the log message if we weren't already the MA
        Logger.log_info("SetMainAssist: No valid assists! Falling back to ourselves.")
    end
    Globals.MainAssist = mq.TLO.Me.CleanName() or ""
end

--- Engages the target specified by the given autoTargetId.
---@param autoTargetId number The ID of the target to engage.
function Combat.EngageTarget(autoTargetId)
    if not Config:GetSetting('DoAutoEngage') then return end

    local target = mq.TLO.Target

    if mq.TLO.Me.Feigning() and Config:GetSetting('AutoStandFD') then
        mq.TLO.Me.Stand()
    end

    Logger.log_verbose("\awNOTICE:\ax EngageTarget(%s) Checking for valid Target.", Targeting.GetTargetCleanName())

    if target() and (target.ID() or 0) == autoTargetId and Targeting.GetTargetDistance() <= Config:GetSetting('AssistRange') then
        if (Targeting.GetTargetPctHPs() <= Config:GetSetting('AutoAssistAt') or Core.IAmMA()) and not Targeting.GetTargetDead(target) then
            if not mq.TLO.Me.Combat() then
                Core.SafeCallClassHelper("PreEngage", "PreEngage", target)
            end

            if Config:GetSetting('DoMelee') then
                if mq.TLO.Me.Sitting() then
                    mq.TLO.Me.Stand()
                end

                if Targeting.GetTargetDistance(target) > Targeting.GetTargetMaxRangeTo(target) then
                    Logger.log_verbose("EngageTarget(): Target is too far! %d>%d attempting to nav to it.", target.Distance3D(),
                        target.MaxRangeTo())

                    Movement:NavInCombat(autoTargetId, Targeting.GetTargetMaxRangeTo(target), false, false, true)
                else
                    Logger.log_verbose("EngageTarget(): Target is in range moving to combat")
                    if mq.TLO.Navigation.Active() and Config:GetSetting('DoAutoNav') then
                        Movement:DoNav(false, "stop log=off")
                    end
                    if not mq.TLO.Navigation.Active() and (mq.TLO.Stick.Status():lower() == "off" or (mq.TLO.Stick.StickTarget() or autoTargetId) ~= autoTargetId) then
                        Movement:DoStick(autoTargetId)
                    end
                end

                if not mq.TLO.Me.Combat() then
                    Logger.log_debug("\awNOTICE:\ax Engaging %s in mortal combat.", Targeting.GetTargetCleanName())
                    if Core.IsTanking() then
                        Comms.HandleAnnounce(Comms.FormatChatEvent("Tanking", Targeting.GetTargetCleanName(), "Started"), Config:GetSetting('AnnounceTargetGroup'),
                            Config:GetSetting('AnnounceTarget'), Config:GetSetting('AnnounceToRaidIfInRaid'))
                    end
                    Logger.log_debug("EngageTarget(): Attacking target!")
                    if Core.MyClassIs("ROG") and mq.TLO.Me.AbilityReady("Backstab")() then
                        local maxWait = 2000
                        while maxWait > 0 do
                            if Targeting.GetTargetDistance(target) <= Targeting.GetTargetMaxRangeTo(target) then
                                break
                            end
                            mq.delay(100)
                            Logger.log_verbose("EngageTarget(): Rogue closing distance before opening with backstab.")
                            maxWait = maxWait - 100
                        end
                        if maxWait <= 0 then Logger.log_verbose("EngageTarget(): Rogue did not close distance within two seconds, moving on.") end
                        Core.DoCmd("/doability Backstab")
                    end
                    Core.DoCmd("/attack on")
                else
                    Logger.log_verbose("EngageTarget(): Target already engaged not re-engaging.")
                end
            else
                Logger.log_verbose("\awNOTICE:\ax EngageTarget(%s) DoMelee is false.", Targeting.GetTargetCleanName())

                if not Config:GetSetting('DoMelee') and Config:GetSetting("BellyCastStick") and Globals.Constants.RGCasters:contains(mq.TLO.Me.Class.ShortName()) and target.Body.Name() == "Dragon" and Globals.AutoTargetIsNamed then
                    Logger.log_verbose("\awNOTICE:\ax EngageTarget(%s) Dragon Named detected, sticking for belly cast.", Targeting.GetTargetCleanName())
                    Movement:DoStickCmd("pin 40")
                end

                if Core.MyClassIs("RNG") and not mq.TLO.Me.AutoFire() then
                    Logger.log_verbose("\awNOTICE:\ax EngageTarget(%s) turning autofire on.", Targeting.GetTargetCleanName())
                    Core.DoCmd('/squelch face fast')
                    Core.DoCmd('/autofire on')
                end
            end
        else
            Logger.log_verbose("\awNOTICE:\ax EngageTarget(%s) Target is above Assist HP or Dead.",
                Targeting.GetTargetCleanName())
        end
    else
        Logger.log_super_verbose("\awNOTICE:\ax EngageTarget(%s) Target is not the autotarget or out of range.",
            Targeting.GetTargetCleanName())
    end
end

--- Clicks the mercenary call-for-assist button.
function Combat.MercAssist()
    mq.TLO.Window("MMGW_ManageWnd").Child("MMGW_CallForAssistButton").LeftMouseUp()
end

--- Returns the mercenary's stance list row for the given stance, or nil if it is not offered.
---@param stance string
---@return integer|nil
function Combat.MercOffersStance(stance)
    return mq.TLO.Window("MMGW_ManageWnd").Child("MMGW_StanceListBox").List("=" .. stance)()
end

--- Returns true if the mercenary should engage the current auto target.
---@return boolean
function Combat.MercEngage()
    local merc = mq.TLO.Me.Mercenary

    if merc() and Targeting.GetTargetID() == Globals.AutoTargetID and Targeting.GetTargetDistance() < Config:GetSetting('AssistRange') then
        if Targeting.GetTargetPctHPs() <= Config:GetSetting('AutoAssistAt') or                         -- Hit Assist HP
            merc.Class.ShortName():lower() == "clr" or                                                 -- Cleric can engage right away
            (merc.Class.ShortName():lower() == "war" and mq.TLO.Group.MainTank.ID() == merc.ID()) then -- Merc is our Main Tank
            return true
        end
    end

    return false
end

--- Returns true if combat actions should be performed this frame.
---@return boolean
function Combat.DoCombatActions()
    if not Movement.LastMove then return false end
    if Globals.AutoTargetID == 0 then return false end
    if not Targeting.HasXTHaters() then return false end

    -- We can't assume our target is our autotargetid for where this sub is used.
    local autoSpawn = mq.TLO.Spawn(Globals.AutoTargetID)
    if autoSpawn() and Targeting.GetTargetDistance(autoSpawn) > Config:GetSetting('AssistRange') then return false end

    return true
end

--- Returns true if the spawn is a valid candidate for MA targeting.
---@param target xtarget The XTarget spawn to validate.
---@return boolean
function Combat.ValidMAXTarget(target)
    local spawnId = target.ID() or 0

    if spawnId <= 0 then
        Logger.log_verbose("ValidateMATarget: Invalid Spawn ID %d", spawnId)
        return false
    end

    if not Targeting.IsXTHater(target) then
        Logger.log_verbose("ValidateMATarget: Spawn ID %d is not a live hater", spawnId)
        return false
    end

    if Targeting.IsTempPet(target) then
        Logger.log_verbose("ValidateMATarget: Spawn ID %d is a temporary pet", spawnId)
        return false
    end

    if Targeting.IsDeniedTarget(target) then
        Logger.log_verbose("ValidateMATarget: Spawn ID %d is session-ignored or deny-listed", spawnId)
        return false
    end

    -- a charm pet (or one a peer is re-charming) is protected unless explicitly forced
    if spawnId ~= Globals.ForceTargetID and spawnId ~= Globals.ForceCombatID and Globals.CharmedPetIDs:contains(spawnId) then
        Logger.log_verbose("ValidateMATarget: Spawn ID %d is a protected charm pet", spawnId)
        return false
    end

    -- believe it or not, target can become invalid between the time we get its ID and now
    if target.ID() <= 0 then
        Logger.log_verbose("ValidateMATarget: Spawn ID %d is no longer valid", spawnId)
        return false
    end

    return true
end

--- Updates a HP-priority bucket if the spawn is a better candidate than what's currently stored.
---@param spawn   MQSpawn               The spawn to evaluate.
---@param bucket  {hp:number,id:number} The bucket to update in place.
---@param prefLow boolean               True to prefer lower HP%, false to prefer higher.
function Combat.UpdateBucket(spawn, bucket, prefLow)
    local pct    = spawn.PctHPs() or (prefLow and 101 or 0)
    local better = (prefLow and pct < bucket.hp) or (not prefLow and pct > bucket.hp)
    if better then
        Logger.log_verbose("MATargetScan \atFound Possible Target: %s :: %d -- Storing for %s HP Check", spawn.CleanName(), spawn.ID(), prefLow and "Lowest" or "Highest")
        bucket.hp = pct
        bucket.id = spawn.ID() or 0
    end
end

--- Selects the spawn into the bucket according to hpPref, or unconditionally if no HP preference is set.
---@param hpPref  {prefLow:boolean,prefHigh:boolean} HP targeting preference flags.
---@param spawn   MQSpawn                            The spawn to evaluate.
---@param bucket  {hp:number,id:number}              The bucket to update in place.
function Combat.PickBestSpawn(hpPref, spawn, bucket)
    if hpPref.prefLow or hpPref.prefHigh then
        Combat.UpdateBucket(spawn, bucket, hpPref.prefLow)
    else
        bucket.id = spawn.ID() or 0
    end
end

--- Returns true if spawn matches the named/trash preference (no preference matches anything).
---@param spawnIsNamed boolean Whether the spawn is considered named.
---@param namedPref    {prefNamed:boolean,prefTrash:boolean} Named targeting preference flags.
---@return boolean True if the spawn is the preferred type.
function Combat.IsPreferredType(spawnIsNamed, namedPref)
    return (not namedPref.prefNamed and not namedPref.prefTrash)
        or (namedPref.prefNamed and spawnIsNamed)
        or (namedPref.prefTrash and not spawnIsNamed)
end

local function skipForStranger(spawn)
    local spawnId = spawn and spawn.ID() or 0
    if Globals.ValidAutoTargetIDs:contains(spawnId) or spawnId == Globals.LastPulledID then return false end
    if not Targeting.IsSpawnNearStranger(spawn) then return false end

    if not Combat.StrangerWarnedIDs[spawnId] then
        Combat.StrangerWarnedIDs[spawnId] = true
        Logger.log_warn("\ayLeaving \at%s\ay alone - a stranger is nearby and Attempt Safe Targeting is enabled.", spawn.CleanName() or "Unknown")
    end

    return true
end

local function processFallbackSpawn(spawn, checkNamed, namedPref, hpPref, primaryTarget, fallbackTarget)
    if not spawn or not spawn() then return end
    if Targeting.IsTempPet(spawn) then return end
    if Targeting.IsDeniedTarget(spawn) then return end
    local fallbackId = spawn.ID() or 0
    if fallbackId ~= Globals.ForceTargetID and fallbackId ~= Globals.ForceCombatID and Globals.CharmedPetIDs:contains(fallbackId) then return end
    if (spawn.CleanName() or ""):find("Guard") then return end
    if Config:GetSetting('AttemptSafeTargeting') and skipForStranger(spawn) then return end
    if Targeting.IsEncounterLocked(spawn) then return end
    local spawnIsNamed = checkNamed and Targeting.IsNamed(spawn) or false

    if Combat.IsPreferredType(spawnIsNamed, namedPref) then
        Logger.log_verbose("MATargetScan FallbackScan Found: %s -- id %d", spawn.CleanName(), spawn.ID())
        Combat.PickBestSpawn(hpPref, spawn, primaryTarget)
        primaryTarget.found = true
    else
        -- preferred type not available: stash as fallback in case it's the only type left
        Logger.log_verbose("MATargetScan FallbackScan found non-preferred target: %s -- id %d", spawn.CleanName(), spawn.ID())
        Combat.PickBestSpawn(hpPref, spawn, fallbackTarget)
    end
end

--- Scans nearby spawns matching search and updates the primaryTarget bucket as a fallback when XTargets yield nothing.
---@param search        string                               Spawn search string passed to NearestSpawn.
---@param checkNamed    boolean                              If true, named status is evaluated for namedPref filtering.
---@param namedPref     {prefNamed:boolean,prefTrash:boolean} Named targeting preference flags.
---@param hpPref        {prefLow:boolean,prefHigh:boolean}   HP targeting preference flags.
---@param primaryTarget {hp:number,id:number,found:boolean}  Primary target bucket, mutated in place.
---@param fallbackTarget {hp:number,id:number,name:string}  Non-preferred-type bucket, mutated in place.
function Combat.FallbackScan(search, checkNamed, namedPref, hpPref, primaryTarget, fallbackTarget)
    local count = mq.TLO.SpawnCount(search)()
    Logger.log_verbose("MATargetScan FallbackScan: %s ===> %d", search, count)
    for i = 1, count do
        processFallbackSpawn(mq.TLO.NearestSpawn(i, search), checkNamed, namedPref, hpPref, primaryTarget, fallbackTarget)
    end
end

--- Evaluates a single XTarget candidate and updates primaryTarget/fallbackTarget buckets.
---@param xtSpawn         xtarget                              The XTarget spawn to evaluate.
---@param radius          number                               Max distance to consider the spawn valid.
---@param namedPref       {prefNamed:boolean,prefTrash:boolean} Named targeting preference flags.
---@param hpPref          {prefLow:boolean,prefHigh:boolean}   HP targeting preference flags.
---@param immediate       boolean                              If true, return the first valid spawn id without bucketing.
---@param primaryTarget   {hp:number,id:number,found:boolean}  Primary target bucket, mutated in place.
---@param fallbackTarget  {hp:number,id:number,name:string}    Named fallback bucket, mutated in place.
---@param aggroScan       boolean                              Cached value of the MAAggroScan setting.
---@param myLevel         number                               Cached value of Me.Level().
---@return number|nil                                          Spawn id to target immediately, or nil to continue scanning.
function Combat.ProcessXTarget(xtSpawn, radius, namedPref, hpPref, immediate, primaryTarget, fallbackTarget, aggroScan, myLevel)
    if not xtSpawn or (xtSpawn.ID() or 0) == 0 then return nil end
    if not Combat.ValidMAXTarget(xtSpawn) then
        Logger.log_verbose("MATargetScan XTarget %s [%d] is not a valid target, skipping.", xtSpawn.CleanName() or "Error", xtSpawn.ID() or 0)
        return nil
    end

    local xtName  = xtSpawn.CleanName() or "Error"
    local spawnId = xtSpawn.ID() or 0

    if (xtSpawn.Distance() or 999) > radius then
        Logger.log_verbose("MATargetScan \ar%s distance[%d] is out of radius: %d", xtName, xtSpawn.Distance() or 0, radius)
        return nil
    end
    if Config:GetSetting('AttemptSafeTargeting') and skipForStranger(xtSpawn) then
        Logger.log_verbose("MATargetScan XTarget %s [%d] Distance: %d - another player is next to it - ignoring it.", xtName, spawnId, xtSpawn.Distance())
        return nil
    end
    if Targeting.IsEncounterLocked(xtSpawn) then
        Logger.log_verbose("MATargetScan XTarget %s [%d] - encounter locked to another player - ignoring it.", xtName, spawnId)
        return nil
    end

    Logger.log_verbose("MATargetScan Found %s [%d] Distance: %d", xtName, spawnId, xtSpawn.Distance() or 0)

    -- Check for lack of aggro and make sure we get the ones we haven't aggro'd. We can only get aggro data from xtargs
    -- Added move check to prevent false positives on the pull from things like bard song aggro. Testing. Algar 3/5/25
    -- Coarse check to determine if a mob is _not_ mezzed. No point in waking a mezzed mob if we don't need to.
    if aggroScan and myLevel >= 20
        and xtSpawn.PctAggro() < 100 and not xtSpawn.Moving() and Core.IsTanking()
        and Globals.Constants.RGNotMezzedAnims:contains(xtSpawn.Animation())
    then
        Logger.log_verbose("MATargetScan \agHave not fully aggro'd %s -- returning %s [%d]", xtName, xtName, spawnId)
        return spawnId
    end

    local spawnIsNamed = Targeting.IsNamed(xtSpawn)
    local wantThisSpawn = Combat.IsPreferredType(spawnIsNamed, namedPref)

    if wantThisSpawn then
        if immediate then
            Logger.log_verbose("\agMATargetScan Returning: \at%d", spawnId)
            return spawnId
        end
        Combat.PickBestSpawn(hpPref, xtSpawn, primaryTarget)
        primaryTarget.found = true
    else
        -- preferred type not available: stash as fallback in case it's the only type left
        Logger.log_verbose("MATargetScan \agFound fallback target: %s (%d)", xtName, spawnId)
        local prevId = fallbackTarget.id
        Combat.PickBestSpawn(hpPref, xtSpawn, fallbackTarget)
        if immediate then fallbackTarget.id = spawnId end
        if fallbackTarget.id ~= prevId then fallbackTarget.name = xtName end
    end
    return nil
end

--- Scans XTargets and nearby spawns to select the best auto target based on current preferences.
---@param radius  number The horizontal radius to scan for targets.
---@param zradius number The vertical radius to scan for targets.
---@return number Spawn id of the chosen target, or 0 if none found.
function Combat.MATargetScan(radius, zradius)
    local aggroSearch    = string.format("npc nopet radius %d zradius %d targetable playerstate 4", radius, zradius)
    local aggroSearchPet = string.format("npcpet radius %d zradius %d targetable playerstate 4", radius, zradius)
    local namedPriority  = Globals.Constants.ScanNamedPriority[Config:GetSetting('ScanNamedPriority')]
    local hpPriority     = Globals.Constants.ScanHPPriority[Config:GetSetting('ScanHPPriority')]
    local namedPref      = { prefNamed = namedPriority == "Named", prefTrash = namedPriority == "Non-Named", }
    local hpPref         = { prefHigh = hpPriority == "Highest HP%", prefLow = hpPriority == "Lowest HP%", }
    local immediate      = not hpPref.prefLow and not hpPref.prefHigh
    local initHp         = hpPref.prefLow and 101 or 0
    local primaryTarget  = { hp = initHp, id = Globals.AutoTargetID or 0, found = false, }
    local fallbackTarget = { hp = initHp, id = 0, name = "None", }
    local aggroScan      = Config:GetSetting("MAAggroScan")
    local myLevel        = mq.TLO.Me.Level() or 0
    local slotCount      = mq.TLO.Me.XTargetSlots() or 0

    for i = 1, slotCount do
        local result = Combat.ProcessXTarget(mq.TLO.Me.XTarget(i), radius, namedPref, hpPref, immediate, primaryTarget, fallbackTarget, aggroScan, myLevel)
        if result then return result end
    end

    if not primaryTarget.found then
        if fallbackTarget.id > 0 then
            Logger.log_verbose("MATargetScan \agNo primary targets found, falling back to: %s -- returning %d", fallbackTarget.name, fallbackTarget.id)
            primaryTarget.id = fallbackTarget.id
        elseif Config:GetSetting('FallbackCombatDetection') then
            -- We didn't find anything to kill yet so spawn search
            Logger.log_verbose("MATargetScan Falling back on Spawn Searching")
            Combat.FallbackScan(aggroSearch, true, namedPref, hpPref, primaryTarget, fallbackTarget)
            if not primaryTarget.found and fallbackTarget.id == 0 then
                Combat.FallbackScan(aggroSearchPet, false, namedPref, hpPref, primaryTarget, fallbackTarget)
            end
            if not primaryTarget.found and fallbackTarget.id > 0 then
                Logger.log_verbose("MATargetScan \agArea scan found only non-preferred type, falling back to: %d", fallbackTarget.id)
                primaryTarget.id = fallbackTarget.id
            end
        end
    end

    Logger.log_verbose("\agMATargetScan Returning: \at%d", primaryTarget.id)
    return primaryTarget.id
end

--- Scans XTargets for a mob that doesn't have full aggro on us and sets Globals.AggroTargetID.
function Combat.TankAggroScan()
    Globals.AggroTargetID = 0

    if Globals.ForceTargetID > 0 and Config:GetSetting('AggroScanRespectFT') then
        Logger.log_verbose("TankAggroScan: Respecting the Forced Target, aborting checks.")
        return
    end

    local slotCount = mq.TLO.Me.XTargetSlots() or 0
    local assistRange = Config:GetSetting('AssistRange')

    for i = 1, slotCount do
        local xtarg = mq.TLO.Me.XTarget(i)
        if Targeting.IsXTHater(xtarg) then
            local xtId = xtarg.ID()
            if xtId ~= Globals.AutoTargetID and not Globals.NoHateTargetIDs:contains(xtId) then
                if xtarg.PctAggro() < 100 and (xtarg.Distance() or 999) <= assistRange and Globals.Constants.RGNotMezzedAnims:contains(xtarg.Animation()) then
                    if Combat.OkToEngagePreValidateId(xtId) then
                        Logger.log_verbose("TankAggroScan: Found Aggro Target: %s (id %d).", xtarg.DisplayName(), xtId)
                        Globals.AggroTargetID = xtId
                        return
                    end
                end
            end
        end
    end
    Logger.log_verbose("TankAggroScan: No Aggro Target found.")
end

--- Returns the current target ID of the group or raid main assist.
---@return number Spawn id of the MA's target, or 0 if none.
function Combat.GetGroupOrRaidAssistTargetId()
    -- maintained so as to not cause a breaking change.
    return Core.GetGroupOrRaidAssistTargetId()
end

--- Resolves the MA's current target via actors heartbeat, DanNet, group/raid
--- TLO, or target-of-target fallback; also updates ForceCombatID/AutoTargetIsNamed.
---@return number targetId The spawn ID of the MA's current target, or 0.
---@return boolean|nil targetIsNamed True if the MA's target was flagged as named, nil if unknown.
function Combat.GetMainAssistTargetID()
    local assistId = 0
    local heartbeat = Comms.GetPeerHeartbeatByName(Globals.MainAssist)
    local assistTarget
    local assistTargetIsNamed = nil

    Globals.ForceCombatID = 0

    -- if the MA has a force target, use it, and also force combat on this target (don't check aggressiveness on the MA's force target)
    if heartbeat and heartbeat.Data then
        local forceTargId = tonumber(heartbeat.Data.ForceTargetID) or 0
        if forceTargId > 0 then
            Globals.ForceCombatID = forceTargId
            assistId = forceTargId
            assistTarget = mq.TLO.Spawn(forceTargId)
            Logger.log_verbose("\atGetMainAssistTargetID\aw() \ayFindAutoTarget Assist's Forced Target via Actors :: %s (%s). Ignoring mob aggressiveness.",
                assistTarget.CleanName() or "None", forceTargId)
            if heartbeat.Data.TargetIsNamed == nil then
                Globals.AutoTargetIsNamed = Modules:ExecModule("Spawns", "IsNamed", assistTarget) or false
                assistTargetIsNamed = Globals.AutoTargetIsNamed
            else
                Globals.AutoTargetIsNamed = heartbeat.Data.TargetIsNamed
                assistTargetIsNamed = heartbeat.Data.TargetIsNamed
            end
        else
            local paused = heartbeat.Data.State == "Paused"
            local rawTarget = paused and heartbeat.Data.TargetID or heartbeat.Data.AutoTargetID
            local targetID = tonumber(rawTarget) or 0
            if targetID > 0 then
                assistId = targetID
                assistTarget = mq.TLO.Spawn(targetID)
                Logger.log_verbose("\atGetMainAssistTargetID\aw() \ayFindAutoTarget Assist's Target via Actors :: %s (%s)",
                    assistTarget.CleanName() or "None", targetID)
                if heartbeat.Data.TargetIsNamed == nil then
                    Globals.AutoTargetIsNamed = Modules:ExecModule("Spawns", "IsNamed", assistTarget) or false
                    assistTargetIsNamed = Globals.AutoTargetIsNamed
                else
                    Globals.AutoTargetIsNamed = heartbeat.Data.TargetIsNamed
                    assistTargetIsNamed = heartbeat.Data.TargetIsNamed
                end
            end
        end
        -- check if the MA is a dannet peer
    elseif mq.TLO.DanNet(Globals.MainAssist)() then
        local queryResult = DanNet.query(Globals.MainAssist, "Target.ID", 1000)
        if queryResult then
            assistId = tonumber(queryResult) or 0
            assistTarget = mq.TLO.Spawn(queryResult)
            Logger.log_verbose("\atGetMainAssistTargetID\aw() \ayFindAutoTarget Assist's Target via DanNet :: %s (%s)",
                assistTarget.CleanName() or "None", queryResult)
        end
        -- Check for the Group/Raid Assist Target via TLO. Don't do this if we are using assist list, the assumption is we don't *want* to assist the group/raid
    elseif not Config:GetSetting('UseAssistList') then
        assistId = Core.GetGroupOrRaidAssistTargetId()
        assistTarget = mq.TLO.Spawn(assistId)
        Logger.log_verbose("\atGetMainAssistTargetID\aw() \ayFindAutoTarget Assist's Target via Group/Raid TLO :: %s (%s)",
            assistTarget.CleanName() or "None", assistId)
    else
        -- if we cant get a target any other way, just stay on our current one if its valid, rather then constantly retargeting an MA.
        if Core.ValidCombatTarget(Globals.AutoTargetID) then
            assistId = Globals.AutoTargetID
        else
            -- otherwise, manually target the MA to get their target of target. this is a last-ditch fallback. it would be much better to let a mercs toon be the MA.
            -- compromise here is to leave all mercs toons assisting a mercs MA, but the mercs MA setting an outsider to the MA, so we aren't all targeting randomly.
            local assistSpawn = Core.GetMainAssistSpawn()
            if assistSpawn and assistSpawn() then
                Core.SetTarget(assistSpawn.ID(), true)

                assistTarget = mq.TLO.Me.TargetOfTarget
                assistId = assistTarget.ID() or 0
                Logger.log_verbose("\atGetMainAssistTargetID\aw() \ayFindAutoTarget Assist's Target via TargetOfTarget :: %s ",
                    assistTarget.CleanName() or "None")
            end
        end
    end

    return assistId, assistTargetIsNamed
end

--- Finds the best auto target and sets Globals.AutoTargetID, then targets it if DoAutoTarget is enabled.
---@param validateFn function? Optional validator called with a spawn id; return true to accept, false to reject.
function Combat.FindBestAutoTarget(validateFn)
    Logger.log_verbose("FindAutoTarget()")

    -- Handle cases where our autotarget is no longer valid because it isn't a valid spawn or is dead.
    if Globals.AutoTargetID ~= 0 then
        if not Combat.ValidCombatTarget(Globals.AutoTargetID) then
            Logger.log_debug("\ayFindAutoTarget() : Clearing Target (%d) because it is a corpse or no longer valid.", Globals.AutoTargetID)
            Targeting.ClearTarget()
        end
    end

    if Globals.LastPulledID > 0 and not Combat.ValidCombatTarget(Globals.LastPulledID) then
        Globals.LastPulledID = 0
        Combat.PullStuckTime = 0
    end

    local target = mq.TLO.Target
    local assistTargetIsNamed = nil
    local markedHandled = false

    -- FollowMarkTarget: set candidate and route through the common validation below; far/invalid marks get cleared there.
    if Config:GetSetting('FollowMarkTarget') then
        local markNPC = mq.TLO.Me.GroupMarkNPC(1)
        if markNPC and markNPC() and markNPC.ID() > 0 then
            if Globals.AutoTargetID ~= markNPC.ID() then
                Globals.AutoTargetID = markNPC.ID()
                Logger.log_debug("FindAutoTarget(): Following Marked Target: \ag%s\ax [ID: \ag%d\ax]", markNPC.CleanName() or "None", markNPC.ID())
            end
            assistTargetIsNamed = Targeting.IsNamed(markNPC)
            markedHandled = true
        end
    end

    -- Now handle normal situations where we need to choose a target because we don't have one.
    if not markedHandled and Core.IAmMA() then
        Logger.log_verbose("FindAutoTarget() ==> I am MA!")
        if Globals.ForceTargetID ~= 0 then
            local forceSpawn = mq.TLO.Spawn(Globals.ForceTargetID)
            if Combat.ValidCombatTarget(Globals.ForceTargetID) then
                if Globals.AutoTargetID ~= Globals.ForceTargetID then
                    Globals.AutoTargetID = Globals.ForceTargetID
                    Logger.log_debug("FindAutoTarget(): Forced Targeting: \ag%s\ax [ID: \ag%d\ax]", forceSpawn.CleanName() or "None", forceSpawn.ID())
                end
            else
                if mq.TLO.Me.XTarget(1).ID() == Globals.ForceTargetID then
                    Targeting.ResetXTSlot(1)
                end
                Globals.SetForcedTargetId(0)
            end
        else
            local targetValid = (Targeting.TargetIsType("npc", target) or Targeting.TargetIsType("npcpet", target))
                and target.Mezzed.ID() == nil and target.Charmed.ID() == nil
                and Targeting.GetTargetDistance(target) < Config:GetSetting('AssistRange')
                and Targeting.GetTargetDistanceZ(target) < 20
                and Targeting.GetTargetAggressive(target)

            -- We need to handle manual targeting and autotargeting seperately
            if not Config:GetSetting('DoAutoTarget') then
                -- Manual targeting (or pull targeting) let the manual user target any npc or npcpet.
                if Globals.AutoTargetID ~= target.ID() and targetValid then
                    Logger.log_debug("FindAutoTarget(): Targeting: \ag%s\ax [ID: \ag%d\ax]", target.CleanName() or "None", target.ID())
                    Globals.AutoTargetID = target.ID()
                end
            else
                -- If we don't have an AutoTarget and we are using the AutoTarget System:
                -- If we already have a target, we should check to see if we automatically pulled it, or if it is likely that we manually pulled it.)
                -- If not, we need to scan our nearby area and choose a target based on our built in algorithm. We
                -- only need to do this if we don't already have a target. Assume if any mob runs into camp, we shouldn't reprioritize
                -- unless specifically told.

                if Globals.AutoTargetID == 0 then
                    -- Hold this pass for an inbound pull so adds are left to mez and aggro tools; give up if it stops out of range.
                    local holdForPull = Globals.LastPulledID > 0 and Targeting.IsSpawnXTHater(Globals.LastPulledID)

                    if holdForPull then
                        local pulledSpawn = mq.TLO.Spawn(Globals.LastPulledID)
                        if pulledSpawn.Moving() or (pulledSpawn.Distance3D() or 9999) <= Config:GetSetting('AssistRange') then
                            Combat.PullStuckTime = 0
                        else
                            if Combat.PullStuckTime == 0 then Combat.PullStuckTime = Globals.GetTimeMS() end
                            holdForPull = Globals.GetTimeMS() - Combat.PullStuckTime < 10000
                        end
                    end

                    if holdForPull then
                        Logger.log_verbose("It seems that we pulled %s(ID: %d), setting it as the initial AutoTarget.",
                            mq.TLO.Spawn(Globals.LastPulledID).CleanName() or "None", Globals.LastPulledID)
                        Globals.AutoTargetID = Globals.LastPulledID
                    elseif target.ID() > 0 and (target and target.Distance3D() or 0) > Targeting.GetTargetMaxRangeTo(target) and targetValid then
                        Logger.log_verbose("It seems that we manually pulled %s(ID: %d), setting it as the initial AutoTarget.", target.CleanName(), target.ID())
                        Globals.AutoTargetID = target.ID()
                    else
                        -- Set our autotarget to the target MATargetScan chooses.
                        Globals.AutoTargetID = Combat.MATargetScan(Config:GetSetting('AssistRange'),
                            Config:GetSetting('MAScanZRange'))
                        Logger.log_verbose("MATargetScan returned %d -- Setting initial AutoTarget: %s",
                            Globals.AutoTargetID, mq.TLO.Spawn(Globals.AutoTargetID).CleanName() or "None")
                    end
                elseif not Config:GetSetting('StayOnTarget') then -- rescan our auto target unless we are forced to stay on one
                    Globals.AutoTargetID = Combat.MATargetScan(Config:GetSetting('AssistRange'),
                        Config:GetSetting('MAScanZRange'))
                    local autoTarget = mq.TLO.Spawn(Globals.AutoTargetID)
                    Logger.log_verbose(
                        "Re-Targeting: MATargetScan says we need to autotarget %s [%d] -- Current Target: %s [%d]",
                        autoTarget.CleanName() or "None", Globals.AutoTargetID or 0,
                        target() and target.CleanName() or "None", target() and target.ID() or 0)
                end
            end
        end
    elseif not markedHandled then
        local assistId = 0

        -- check if we are currently forcing a target, use it as the assistId to validate if so, clear the ForceTargetID if its dead.
        if Combat.ValidCombatTarget(Globals.ForceTargetID) then
            assistId = Globals.ForceTargetID
            Logger.log_verbose("\ayFindAutoTarget(): Forced target detected (%s).", Globals.ForceTargetID)
        else
            Globals.SetForcedTargetId(0)
        end

        -- If we have a target and are staying on target, use it (unless we have a force target)
        if Config:GetSetting('StayOnTarget') and assistId == 0 and Combat.ValidCombatTarget(Globals.AutoTargetID) then
            assistId = Globals.AutoTargetID
            Logger.log_verbose("\ayFindAutoTarget(): Stay On Target enabled, staying on our original targetid (%s).", Globals.AutoTargetID)
        end

        -- if we aren't forcing or staying on a target, then lets get an autotarget from the MA
        if assistId == 0 then
            -- We're not the main assist so we need to choose our target based on our main assist.
            assistId, assistTargetIsNamed = Combat.GetMainAssistTargetID()
        end

        if assistId > 0 then
            Globals.AutoTargetID = assistId
        end
    end

    -- Common validation: any AutoTargetID set above gets gated through validateFn once here. Failure zeroes and clears caches.
    if Globals.AutoTargetID > 0 and validateFn and not validateFn(Globals.AutoTargetID) then
        Globals.AutoTargetID = 0
        assistTargetIsNamed = false
        Globals.AutoTargetElementalImmunities = {}
        Globals.AutoTargetStatusImmunities = {}
    end

    if Globals.AutoTargetID > 0 then
        if validateFn then
            if Globals.AutoTargetID ~= Globals.ForceTargetID and Globals.AutoTargetID ~= Globals.ForceCombatID then
                Globals.ValidAutoTargetIDs:add(Globals.AutoTargetID)
            end

            -- Only the MA consumes the pull; a non-MA puller still needs LastPulledID to avoid dropping its inbound target.
            if Core.IAmMA() and Globals.AutoTargetID == Globals.LastPulledID then
                Globals.LastPulledID = 0
                Combat.PullStuckTime = 0
            end
        end

        if assistTargetIsNamed ~= nil then
            Globals.AutoTargetIsNamed = assistTargetIsNamed
        else
            Globals.AutoTargetIsNamed = Targeting.IsNamed(mq.TLO.Spawn(Globals.AutoTargetID))
        end

        local cleanName = mq.TLO.Spawn(Globals.AutoTargetID).CleanName() or ""
        local elementalImmunities, statusImmunities = Modules:ExecModule("Spawns", "GetImmuneFlags", cleanName)
        Globals.AutoTargetElementalImmunities = elementalImmunities or {}
        Globals.AutoTargetStatusImmunities = statusImmunities or {}
    end

    Logger.log_verbose("FindAutoTarget(): FoundTargetID(%d) - Named(%s), myTargetId(%d)", Globals.AutoTargetID or 0, Strings.BoolToColorString(Globals.AutoTargetIsNamed),
        mq.TLO.Target.ID())

    if Config:GetSetting('DoAutoTarget') and Globals.AutoTargetID > 0 then
        local autoTargetId = Globals.AutoTargetID
        if mq.TLO.Target.ID() ~= autoTargetId then
            Targeting.SetTarget(autoTargetId)
        end

        -- For Assist Lists, this ensures we correctly and quickly receive health percent to assist in a timely manner
        -- For Emu, this helps correct for emu xtarget bugs
        -- For Force Target, this makes sure a non-aggressive mob is added to our xtargets for tracking
        -- Second dead check because targets were ocasionally dying between the validateFn and this check
        if Config:GetSetting('UseAssistList') or Core.OnEMU() or autoTargetId == Globals.ForceTargetID then
            if mq.TLO.Spawn(autoTargetId)() and not mq.TLO.Spawn(autoTargetId).Dead() and not Targeting.IsSpawnXTHater(autoTargetId) then
                Targeting.AddXTByID(1, Globals.AutoTargetID)
                Logger.log_verbose("FindAutoTarget(): FoundTargetID(%d) not on xt list, adding.", autoTargetId or 0)
            end
        end
    end
end

---@return boolean
function Combat.CombatNavActive()
    return mq.TLO.Navigation.Active() and Globals.CombatNavTargetId > 0 and Globals.CombatNavTargetId == Globals.AutoTargetID
end

--- Validates if it is acceptable to engage with a target based on its ID.
--- This function performs pre-validation checks to determine if engagement is permissible.
---
---@param targetId number The ID of the target to be validated.
---@return boolean Returns true if it is acceptable to engage with the target, false otherwise.
function Combat.OkToEngagePreValidateId(targetId)
    if not Config:GetSetting('DoAutoEngage') then return false end
    local target = mq.TLO.Spawn(targetId)
    local targetName = target.CleanName() or "Unknown"

    if not target() then
        Logger.log_verbose("\ayOkToEngagePrevalidate check - No Target Spawn --> Not Engaging")
        return false
    end

    if target.Dead() then
        Logger.log_verbose("\ayOkToEngagePrevalidate check for %s(ID: %d) - Target Spawn Dead --> Not Engaging", targetName, targetId)
        return false
    end

    if Targeting.IsDeniedTarget(target) then
        Logger.log_verbose("\ayOkToEngagePrevalidate check for %s(ID: %d) - Target is session-ignored or deny-listed --> Not Engaging", targetName, targetId)
        return false
    end

    -- a charm pet (or one a peer is re-charming) is protected unless explicitly forced
    if targetId ~= Globals.ForceTargetID and targetId ~= Globals.ForceCombatID and Globals.CharmedPetIDs:contains(targetId) then
        Logger.log_verbose("\ayOkToEngagePrevalidate check for %s(ID: %d) - Protected charm pet --> Not Engaging", targetName, targetId)
        return false
    end

    local pcCheck = Targeting.TargetIsType("pc", target) or (Targeting.TargetIsType("pet", target) and Targeting.TargetIsType("pc", target.Master))
    local mercCheck = Targeting.TargetIsType("mercenary", target)
    if pcCheck or mercCheck then
        Logger.log_verbose("\ayOkToEngagePrevalidate check for %s(ID: %d) - \aw[\atpcCheckFailed(%s) mercCheckFailed(%s)\aw]\ay", targetName, targetId,
            Strings.BoolToColorString(pcCheck), Strings.BoolToColorString(mercCheck))
        return false
    end

    if Config:GetSetting('AttemptSafeTargeting') and targetId ~= Globals.ForceTargetID and targetId ~= Globals.ForceCombatID
        and skipForStranger(target) then
        Logger.log_verbose("\ayOkToEngagePrevalidate check for %s(ID: %d) - Another Player Is Next To It --> Not Engaging", targetName, targetId)
        return false
    end

    if Targeting.IsEncounterLocked(target) then
        Logger.log_verbose("\ayOkToEngagePrevalidate check for %s(ID: %d) - Encounter Locked To Another Player --> Not Engaging", targetName, targetId)
        return false
    end

    if not Globals.BackOffFlag then
        if Core.IAmMA() then
            if Targeting.GetTargetDistance(target) <= Config:GetSetting('AssistRange') then
                Logger.log_verbose("OkToEngagePrevalidate check for %s(ID: %d) - I am MA, proceeding!", targetName, targetId)
                return true
            end
            Logger.log_verbose("OkToEngagePrevalidate check for %s(ID: %d) - I am MA but target beyond AssistRange.", targetName, targetId)
            return false
        else -- can't check HP yet, as we haven't targeted
            local distanceCheck = Targeting.GetTargetDistance(target) < Config:GetSetting('AssistRange')
            local hostileCheck = Config:GetSetting('TargetNonAggressives') or target.Aggressive()
            local forcedTarget = Globals.ForceTargetID > 0 and target.ID() == Globals.ForceTargetID
            local forcedCombat = Globals.ForceCombatID > 0 and targetId == Globals.ForceCombatID

            Logger.log_verbose("OkToEngagePrevalidate check for %s(ID: %d) - DistanceCheck(%s), HostileCheck(%s), ForcedTarget(%s), ForcedCombat(%s)", targetName, targetId,
                Strings.BoolToColorString(distanceCheck), Strings.BoolToColorString(hostileCheck), Strings.BoolToColorString(forcedTarget), Strings.BoolToColorString(forcedCombat))

            -- in range, and the mob is aggressive, the forced target, or the MA's force target
            return distanceCheck and (hostileCheck or forcedTarget or forcedCombat)
        end
    end

    Logger.log_verbose("\ayOkToEngagePrevalidate check for %s(ID: %d) - Failed with Fall Through!", targetName, targetId)
    return false
end

--- Determines if it is acceptable to engage a target.
---@param autoTargetId number The ID of the target to check.
---@return boolean Returns true if it is okay to engage the target, false otherwise.
function Combat.OkToEngage(autoTargetId)
    if not Config:GetSetting('DoAutoEngage') then return false end

    if autoTargetId == 0 then
        Logger.log_verbose("\ayOkToEngage check - No Auto Target to Engage --> Not Engaging")
        return false
    end

    local target = mq.TLO.Target
    local targetName = target.CleanName() or "Unknown"
    local targetId = target.ID()


    if not target() then
        Logger.log_verbose("\ayOkToEngage check - No Target to Engage --> Not Engaging")
        return false
    end

    if Targeting.GetTargetID() ~= autoTargetId then
        Logger.log_verbose("\ayOkToEngage check for %s(ID: %d) - Target isn't the Auto Target, can't perform checks--> Not Engaging", targetName, targetId)
        return false
    end

    if target.Dead() then
        Logger.log_verbose("\ayOkToEngage check for %s(ID: %d) - Target Dead --> Not Engaging", targetName, targetId)
        return false
    end

    if Targeting.IsDeniedTarget(target) then
        Logger.log_verbose("\ayOkToEngage check for %s(ID: %d) - Target is session-ignored or deny-listed --> Not Engaging", targetName, targetId)
        return false
    end

    -- a charm pet (or one a peer is re-charming) is protected unless explicitly forced
    if targetId ~= Globals.ForceTargetID and targetId ~= Globals.ForceCombatID and Globals.CharmedPetIDs:contains(targetId) then
        Logger.log_verbose("\ayOkToEngage check for %s(ID: %d) - Protected charm pet --> Not Engaging", targetName, targetId)
        return false
    end

    local pcCheck = Targeting.TargetIsType("pc", target) or (Targeting.TargetIsType("pet", target) and Targeting.TargetIsType("pc", target.Master))
    local mercCheck = Targeting.TargetIsType("mercenary", target)
    if pcCheck or mercCheck then
        Logger.log_verbose("\ayOkToEngage check for %s(ID: %d) - \aw[\atpcCheckFailed(%s) mercCheckFailed(%s)\aw]\ay", targetName, targetId, Strings.BoolToColorString(pcCheck),
            Strings.BoolToColorString(mercCheck))
        return false
    end

    if Config:GetSetting('AttemptSafeTargeting') and targetId ~= Globals.ForceTargetID and targetId ~= Globals.ForceCombatID
        and skipForStranger(target) then
        Logger.log_verbose("\ayOkToEngage check for %s(ID: %d) - Another Player Is Next To It --> Not Engaging", targetName, targetId)
        return false
    end

    if Targeting.IsEncounterLocked(target) then
        Logger.log_verbose("\ayOkToEngage check for %s(ID: %d) - Encounter Locked To Another Player --> Not Engaging", targetName, targetId)
        return false
    end

    -- can only check this on engage check, and not during prevalidate, as .Mezzed is a cached buff
    if target.Mezzed() and target.Mezzed.ID() and not Config:GetSetting('AllowMezBreak') then
        Logger.log_verbose("\ayOkToEngage check for %s(ID: %d) - Target Mezzed and Allow Mez Break disabled --> Not Engaging", targetName, targetId)
        return false
    end

    if not Globals.BackOffFlag then
        if Core.IAmMA() then
            if Targeting.GetTargetDistance() <= Config:GetSetting('AssistRange') then
                Logger.log_verbose("OkToEngage check for %s(ID: %d) - I am MA, proceeding!", targetName, targetId)
                return true
            end
            Logger.log_verbose("OkToEngage check for %s(ID: %d) - I am MA but target beyond AssistRange.", targetName, targetId)
            return false
        else
            local distanceCheck = Targeting.GetTargetDistance() < Config:GetSetting('AssistRange')
            local assistHPCheck = Targeting.GetTargetPctHPs() <= Config:GetSetting('AutoAssistAt')
            local hostileCheck = Config:GetSetting('TargetNonAggressives') or target.Aggressive()
            local forcedTarget = Globals.ForceTargetID > 0 and targetId == Globals.ForceTargetID
            local forcedCombat = Globals.ForceCombatID > 0 and targetId == Globals.ForceCombatID

            Logger.log_verbose("OkToEngage check for %s(ID: %d) - DistanceCheck(%s), AssistHPCheck(%s), HostileCheck(%s), ForcedTarget(%s), ForcedCombat(%s)", targetName, targetId,
                Strings.BoolToColorString(distanceCheck), Strings.BoolToColorString(assistHPCheck), Strings.BoolToColorString(hostileCheck), Strings.BoolToColorString(forcedTarget),
                Strings.BoolToColorString(forcedCombat))

            -- in range, and forced target. if not a forced target, check for assist HP, and make sure its hostile or we have forcecombat set (don't check aggressive on the MA's force target)
            return distanceCheck and (forcedTarget or (assistHPCheck and (hostileCheck or forcedCombat)))
        end
    end

    Logger.log_verbose("\ayOkToEngage check for %s(ID: %d) - Failed with Fall Through!", targetName, targetId)
    return false
end

--- Sends your pet in to attack.
---@param targetId number The ID of the target to attack.
---@param sendSwarm boolean Whether to send a swarm attack or not.
function Combat.PetAttack(targetId, sendSwarm)
    if Globals.BackOffFlag then return end

    local pet = mq.TLO.Me.Pet

    local target = mq.TLO.Spawn(targetId)

    if not target() then return end
    if pet.ID() == 0 then return end

    if Config:GetSetting('DoPetCommands') and (not pet.Combat() or pet.Target.ID() ~= targetId) and (targetId == Globals.ForceTargetID or targetId == Globals.AutoTargetID or Targeting.TargetIsType("npc", target)) then
        -- only back off to redirect a pet already fighting the wrong target; an idle pet (e.g. during a pull) just attacks
        if pet.Combat() then
            Core.DoCmd("/multiline ; /squelch /pet back off ; /timed 1 /squelch /pet attack")
        else
            Core.DoCmd("/squelch /pet attack")
        end
        if sendSwarm then
            Core.DoCmd("/squelch /pet swarm")
        end
        Logger.log_debug("Pet sent to attack target: %s!", target.Name())
    end
end

--- Returns true if the spawn with the given id is a valid, living combat target.
---@param targetId number The spawn id to check.
---@return boolean
function Combat.ValidCombatTarget(targetId)
    -- avoid breaking change
    return Core.ValidCombatTarget(targetId)
end

--- Returns true if camp return logic should run this frame.
---@return boolean
function Combat.ShouldDoCamp()
    return
        (not Targeting.HasXTHaters() and Globals.AutoTargetID == 0) or
        (not Core.IsTanking() and Targeting.GetAutoTargetPctHPs() > Config:GetSetting('AutoAssistAt'))
end

--- Navigates back to camp out of combat if Camp is on and we are outside the camp radius.
---@param tempConfig           table    Camp configuration containing AutoCampX/Y/Z, CampZoneId, etc.
---@param bCalledFromInsideEvent? boolean True if called from within an event handler (skips doevents calls).
function Combat.AutoCampCheck(tempConfig, bCalledFromInsideEvent)
    if not bCalledFromInsideEvent then bCalledFromInsideEvent = false end

    if not Config:GetSetting('ReturnToCamp') then return end

    if tempConfig.DeathCampHold then return end

    if mq.TLO.Me.Casting() and not Core.MyClassIs("brd") then return end

    if Config:GetSetting('ChaseOn') then return end

    if tempConfig.CampZoneId ~= mq.TLO.Zone.ID() or (tempConfig.CampInstanceId or 0) ~= (mq.TLO.Me.Instance() or 0) then return end

    -- let pulling module handle camp decisions while it is enabled.
    if Config:GetSetting('DoPull') then
        -- if we are idle or waiting on a watch its possible we wandered out of camp to loot and need to come back.
        if Modules:ExecModule("Pull", "IsActivelyPulling") then
            return
        end
    end

    local me = mq.TLO.Me

    local distanceToCamp = Math.GetDistance(me.Y(), me.X(), tempConfig.AutoCampY, tempConfig.AutoCampX)

    if distanceToCamp >= Config:GetSetting('CampExceedRadius') and not Config:GetSetting('DoPull') then
        Comms.PrintGroupMessage("I'm over %d units from camp, not returning!", Config:GetSetting('CampExceedRadius'))
        Core.DoCmd("/rgl campoff")
        return
    end

    if not Config:GetSetting('CampLeashDowntime') or not Combat.CombatSettled(1000) then
        if distanceToCamp < Config:GetSetting('AutoCampRadius') then return end
    end

    if distanceToCamp > 5 then
        local navTo = string.format("locyxz %d %d %d", tempConfig.AutoCampY, tempConfig.AutoCampX, tempConfig.AutoCampZ)
        if mq.TLO.Navigation.PathExists(navTo)() then
            Movement:DoNav(false, "%s", navTo)
            mq.delay("2s", function() return mq.TLO.Navigation.Active() and mq.TLO.Navigation.Velocity() > 0 end)
            while mq.TLO.Navigation.Active() and mq.TLO.Navigation.Velocity() > 0 do
                mq.delay(10)
                if not bCalledFromInsideEvent then
                    mq.doevents()
                    Events.DoEvents()
                end
            end
        else
            Movement:MoveToLoc(tempConfig.AutoCampY, tempConfig.AutoCampX)
            while mq.TLO.MoveTo.Moving() and not mq.TLO.MoveTo.Stopped() do
                mq.delay(10)
                if not bCalledFromInsideEvent then
                    mq.doevents()
                    Events.DoEvents()
                end
            end
        end
    end

    if mq.TLO.Navigation.Active() then
        Movement:DoNav(false, "stop")
    end
end

--- Navigates back to camp during combat if CampLeashCombat is enabled and we are outside the camp radius.
---@param tempConfig table Camp configuration containing AutoCampX/Y/Z and CampZoneId.
function Combat.CombatCampCheck(tempConfig)
    if not Config:GetSetting('ReturnToCamp') then return end
    if not Config:GetSetting('CampLeashCombat') then return end

    if tempConfig.DeathCampHold then return end

    if mq.TLO.Me.Casting() and not Core.MyClassIs("brd") then return end

    if Config:GetSetting('ChaseOn') then return end

    if tempConfig.CampZoneId ~= mq.TLO.Zone.ID() or (tempConfig.CampInstanceId or 0) ~= (mq.TLO.Me.Instance() or 0) then return end

    -- let pulling module handle camp decisions while it is enabled.
    if Config:GetSetting('DoPull') then
        -- if we are idle or waiting on a watch its possible we wandered out of camp to loot and need to come back.
        if Modules:ExecModule("Pull", "IsActivelyPulling") then
            return
        end
    end

    local me = mq.TLO.Me
    local distanceToCampSq = Math.GetDistanceSquared(me.Y(), me.X(), tempConfig.AutoCampY, tempConfig.AutoCampX)

    if distanceToCampSq < Config:GetSetting('AutoCampRadius') ^ 2 then return end

    local navTo = string.format("locyxz %d %d %d", tempConfig.AutoCampY, tempConfig.AutoCampX, tempConfig.AutoCampZ)
    if mq.TLO.Navigation.PathExists(navTo)() then
        Movement:DoNav(false, "%s", navTo)
        mq.delay("2s", function() return mq.TLO.Navigation.Active() and mq.TLO.Navigation.Velocity() > 0 end)
        while mq.TLO.Navigation.Active() and mq.TLO.Navigation.Velocity() > 0 do
            mq.delay(10)
            mq.doevents()
            Events.DoEvents()
        end
    else
        Movement:MoveToLoc(tempConfig.AutoCampY, tempConfig.AutoCampX)
        while mq.TLO.MoveTo.Moving() and not mq.TLO.MoveTo.Stopped() do
            mq.delay(10)
            mq.doevents()
            Events.DoEvents()
        end
    end

    if mq.TLO.Navigation.Active() then
        Movement:DoNav(false, "stop")
    end
end

--- Finds the group member with the lowest mana percentage.
---@param minMana number The minimum mana percentage to consider.
---@return number The group member with the lowest mana percentage, or nil if no member meets the criteria.
function Combat.FindWorstHurtManaGroupMember(minMana)
    local groupSize = mq.TLO.Group.Members()
    local myMana = mq.TLO.Me.PctMana()
    local worstId = myMana < minMana and mq.TLO.Me.ID() or 0
    local worstPct = myMana < minMana and myMana or minMana

    Logger.log_verbose("\ayChecking for worst HurtMana Group Members. Group Count: %d", groupSize)

    for i = 1, groupSize do
        local healTarget = mq.TLO.Group.Member(i)

        if healTarget and healTarget() and (healTarget.Distance3D() or 999) <= 300 and not (healTarget.Dead() or healTarget.OtherZone() or healTarget.Offline()) then
            if Globals.Constants.RGCasters:contains(healTarget.Class.ShortName()) then
                if healTarget.PctMana() < worstPct then
                    Logger.log_verbose("\aySo far %s is the worst off.", healTarget.DisplayName())
                    worstPct = healTarget.PctMana()
                    worstId = healTarget.ID()
                end
            end
        end
    end

    if worstId > 0 then
        Logger.log_verbose("\agWorst HurtMana group member id is %d", worstId)
        return worstId
    end

    Logger.log_verbose("\agNo one is HurtMana!")
    return 0
end

--- Finds the group member with the lowest health percentage (including ourselves or group pets)
---@param minHPs number The minimum health percentage to consider.
---@return number The group member with the lowest health percentage, or 0 if no member meets the criteria.
function Combat.FindWorstHurtGroupMember(minHPs)
    local groupSize = mq.TLO.Group.Members()
    local myHP = mq.TLO.Me.PctHPs()
    local worstId = myHP < minHPs and mq.TLO.Me.ID() or 0
    local worstPct = myHP < minHPs and myHP or minHPs
    local tankId = 0
    local tankPct = Config:GetSetting('MainHealPoint')

    Logger.log_verbose("\ayChecking for worst Hurt Group Members. Group Count: %d", groupSize)

    for i = 1, groupSize do
        local healTarget = mq.TLO.Group.Member(i)

        if healTarget and healTarget() then
            if (healTarget.Distance3D() or 999) <= 300 and not (healTarget.Dead() or healTarget.OtherZone() or healTarget.Offline()) then
                -- Heal the aggro holder if they are in our group and below the mainheal point, no other checks needed
                if Targeting.TargetIsType("NPC", mq.TLO.Target) and mq.TLO.Me.TargetOfTarget.ID() == healTarget.ID() and Targeting.BigHealsNeeded(healTarget) then
                    Logger.log_verbose("\agSomeone with aggro is hurt, prioritizing id %d", healTarget.ID())
                    return healTarget.ID()
                end

                -- Prioritize any tanks in the group that are under mainhealpoint, otherwise, treat them as normal group members
                if Targeting.TargetIsTanking(healTarget) and (healTarget.PctHPs() or 101) < tankPct then
                    tankPct = (healTarget.PctHPs() or tankPct)
                    tankId = (healTarget.PctHPs() and healTarget.ID() or tankId)
                elseif (healTarget.PctHPs() or 101) < worstPct then
                    Logger.log_verbose("\aySo far %s is the worst off.", healTarget.DisplayName())
                    -- this looks weird but it guards against a possible yield between the if above and this line where the healtarget might have died.
                    worstPct = (healTarget.PctHPs() or worstPct)
                    worstId = (healTarget.PctHPs() and healTarget.ID() or worstId)
                end
            end

            -- Pet heals gate on the pet's own range; a live pet implies the owner is in-zone even if out of heal range
            if Config:GetSetting('DoPetHeals') and (healTarget.Pet.ID() or 0) > 0 then
                local petHP = healTarget.Pet.PctHPs() or 101
                if petHP > 0 and petHP < worstPct and petHP < Config:GetSetting('PetHealPoint') and (healTarget.Pet.Distance3D() or 999) <= 300 then
                    Logger.log_verbose("\aySo far %s's pet %s is the worst off.", healTarget.DisplayName(), healTarget.Pet.DisplayName())
                    worstPct = (healTarget.Pet.PctHPs() or worstPct)
                    worstId = (healTarget.Pet.PctHPs() and healTarget.Pet.ID() or worstId)
                end
            end
        end
    end

    if tankId > 0 then
        Logger.log_verbose("\agTank is hurt, prioritizing tank id %d", tankId)
        return tankId
    end

    if worstId > 0 then
        Logger.log_verbose("\agWorst hurt group member id is %d", worstId)
        return worstId
    end

    Logger.log_verbose("\agNo one is hurt!")
    return 0
end

--- True if any group member's pet is in heal range and below the given HP%.
---@param minHPs number Pet HP% threshold.
---@return boolean
function Combat.AnyHurtGroupPet(minHPs)
    for i = 1, mq.TLO.Group.Members() do
        local member = mq.TLO.Group.Member(i)
        if member and member() and (member.Pet.ID() or 0) > 0 then
            local pet = member.Pet
            local petHP = pet.PctHPs() or 101
            if petHP > 0 and petHP < minHPs and (pet.Distance3D() or 999) <= 300 then
                return true
            end
        end
    end
    return false
end

--- Finds the entity with the worst health condition that meets the minimum HP requirement.
---@param minHPs number The minimum HP threshold to consider.
---@return number The spawn id with the worst health condition that meets the criteria.
function Combat.FindWorstHurtXT(minHPs)
    local slotCount = mq.TLO.Me.XTargetSlots() or 0
    local worstId = 0
    local worstPct = minHPs

    Logger.log_verbose("\ayChecking for worst Hurt XTargs. XT Slot Count: %d", slotCount)

    for i = 1, slotCount do
        local healTarget = mq.TLO.Me.XTarget(i)

        if healTarget and healTarget() and Targeting.TargetIsType("pc", healTarget) and (healTarget.Distance3D() or 0) < 300 then
            local playerHP = healTarget.PctHPs() or 101
            if not healTarget.Dead() and playerHP < worstPct then
                Logger.log_verbose("\aySo far %s is the worst off.", healTarget.DisplayName() or "Error")
                worstPct = playerHP
                worstId = healTarget.ID()
            end
        end
    end

    if worstId > 0 then
        Logger.log_verbose("\agWorst hurt xtarget id is %d", worstId)
    else
        Logger.log_verbose("\agNo one is hurt!")
    end

    return worstId
end

--- Finds the entity with the worst health condition that meets the minimum HP requirement.
---@param minHPs number The minimum HP threshold to consider.
---@return number The spawn id with the worst health condition that meets the criteria.
function Combat.FindWorstHurtHealList(minHPs)
    local worstId = 0
    local worstPct = minHPs
    local myX, myY, myZ = mq.TLO.Me.X(), mq.TLO.Me.Y(), mq.TLO.Me.Z()

    Logger.log_verbose("\ayChecking for worst Hurt from Heal List.")
    for _, name in ipairs(Config:GetSetting('HealList') or {}) do
        local hpPct, id = nil, nil
        local data = Comms.GetPeerHeartbeatByName(name).Data

        if data and data.HPs and data.ZoneId == Globals.CurZoneId and data.InstanceId == Globals.CurInstanceId then
            -- RGMercs peer in our zone/instance: evaluate from the heartbeat (no spawn lookup, squared distance, no sqrt)
            local dx, dy, dz = (data.X or 0) - myX, (data.Y or 0) - myY, (data.Z or 0) - myZ
            if data.HPs > 0 and (dx * dx + dy * dy + dz * dz) < 90000 then
                hpPct = data.HPs
                id = data.ID
            end
        else
            -- Non-RGMercs heal target (e.g. another player's tank): fall back to a spawn lookup
            local healTarget = mq.TLO.Spawn(string.format("PC =%s", name))
            if healTarget and healTarget() and (healTarget.Distance3D() or 0) < 300 and not healTarget.Dead() then
                hpPct = healTarget.PctHPs() or 101
                id = healTarget.ID()
            end
        end

        if hpPct and id and hpPct < worstPct then
            Logger.log_verbose("\aySo far heal-list id %d is the worst off.", id)
            worstId = id
            worstPct = hpPct
        end
    end

    if worstId > 0 then
        Logger.log_verbose("\agWorst hurt on heal list id is %d", worstId)
    else
        Logger.log_verbose("\agNo one is hurt!")
    end

    return worstId
end

--- Finds the entity with the worst mana condition that meets the minimum Mana requirement.
---@param minMana number The minimum Mana threshold to consider.
---@return number The spawn id with the worst mana condition that meets the criteria.
function Combat.FindWorstHurtManaHealList(minMana)
    local worstId = 0
    local worstPct = minMana

    Logger.log_verbose("\ayChecking for worst Hurt Mana from Heal List.")
    for _, name in ipairs(Config:GetSetting('HealList') or {}) do
        local heartbeat = Comms.GetPeerHeartbeatByName(name)

        if heartbeat and heartbeat.Data and heartbeat.Data.Mana then
            local healTarget = mq.TLO.Spawn(string.format("PC =%s", name))
            if healTarget and healTarget() and (healTarget.Distance3D() or 0) < 300 and not healTarget.Dead() then
                local manaPct = tonumber(heartbeat.Data.Mana) or 101
                if manaPct < worstPct then
                    Logger.log_verbose("\aySo far %s is the worst off mana.", healTarget.DisplayName() or "Error")
                    worstId = healTarget.ID()
                    worstPct = manaPct
                end
            end
        end
    end

    if worstId > 0 then
        Logger.log_verbose("\agWorst hurt mana on heal list id is %d", worstId)
    else
        Logger.log_verbose("\agNo one is hurt mana!")
    end

    return worstId
end

--- Returns the spawn id of the group member or heal list target with the lowest mana below minMana.
---@param minMana number The minimum mana percentage threshold; only targets below this qualify.
---@return number Spawn id of the worst-off target, or 0 if none qualify.
function Combat.FindWorstHurtMana(minMana)
    local worstId = Combat.FindWorstHurtManaGroupMember(minMana)
    if worstId == 0 and Config:GetSetting('UseHealList') then
        worstId = Combat.FindWorstHurtManaHealList(minMana)
    end
    return worstId or 0
end

--- Returns true if the XTarget entry is a hostile mob in range of our AE damage.
---@param xtarg xtarget The XTarget entry to test.
---@return boolean
function Combat.IsAEDamageTarget(xtarg)
    return (xtarg.Distance3D() or 999) <= 80 and (xtarg.DistanceZ() or 999) <= 50 and Targeting.IsAEHater(xtarg)
end

--- Returns true if hitting the NPC with an AE would add a mob that isn't already in our fight.
---@param spawn MQSpawn The nearby NPC to test.
---@param fightingIDs table Set of spawn IDs that are already in our fight.
---@return boolean
function Combat.IsNeutralToAE(spawn, fightingIDs)
    return not fightingIDs:contains(spawn.ID()) and not spawn.Dead() and not Targeting.IsTempPet(spawn)
end

--- Returns the nearest NPC in AE range that isn't already in our fight.
---@param radius number Distance to search around us.
---@param fightingIDs table Set of spawn IDs that are already in our fight.
---@return MQSpawn|nil
function Combat.FindNeutralInAERange(radius, fightingIDs)
    local search = string.format("npc radius %d zradius 50", radius)
    local i = 1
    local spawn = mq.TLO.NearestSpawn(i, search)

    while (spawn.ID() or 0) > 0 do
        if Combat.IsNeutralToAE(spawn, fightingIDs) then return spawn end
        i = i + 1
        spawn = mq.TLO.NearestSpawn(i, search)
    end

    return nil
end

--- Returns true if AE taunt conditions are met (enough haters in range, optionally safe to taunt).
---@param printDebug boolean If true, logs verbose information about each candidate.
---@return boolean
function Combat.AETauntCheck(printDebug)
    if Globals.NoHateTargetIDs:contains(Globals.AutoTargetID) then return false end

    local minHaters = Config:GetSetting('AETauntCnt')
    -- no sense walking the list if we dont have enough xtargs to begin with
    if (mq.TLO.Me.XTarget() or 0) < minHaters then return false end

    local safeTaunt = Config:GetSetting('SafeAETaunt')
    local logHaters = printDebug and Logger.get_log_level() >= 5
    local seenHaters = Set.new({})
    local fightingIDs = Set.new({ Globals.AutoTargetID, })
    local haterCount = 0
    local tauntCount = 0
    local me = mq.TLO.Me
    local slotCount = me.XTargetSlots() or 0

    for i = 1, slotCount do
        local xtarg = me.XTarget(i)
        if (xtarg.Distance3D() or 999) <= 50 and Targeting.IsAEHater(xtarg) then
            local xtargID = xtarg.ID()
            if safeTaunt and not Globals.NoHateTargetIDs:contains(xtargID) and Targeting.IsFightingUs(xtarg) then fightingIDs:add(xtargID) end
            if not seenHaters:contains(xtargID) and not Globals.NoHateTargetIDs:contains(xtargID) then
                seenHaters:add(xtargID)
                haterCount = haterCount + 1
                if xtarg.PctAggro() < 100 and Globals.Constants.RGNotMezzedAnims:contains(xtarg.Animation()) then
                    tauntCount = tauntCount + 1
                    if logHaters then
                        Logger.log_verbose("AETauntCheck(): XT(%d) Counting %s(%d) as a hater eligible to AE Taunt.", i, xtarg.CleanName() or "None", xtargID)
                    end
                end
                if not safeTaunt and tauntCount > 0 and haterCount >= minHaters then return true end
            end
        end
    end

    if haterCount < minHaters or tauntCount == 0 then return false end

    -- SafeAETaunt only: every nearby NPC must already be in our fight, and one we were told not to taunt still blocks
    local neutral = Combat.FindNeutralInAERange(50, fightingIDs)
    if neutral and logHaters then
        Logger.log_verbose("AETauntCheck(): %s(%d) is in range and not a taunt target, blocking AE taunts.", neutral.CleanName() or "None", neutral.ID() or 0)
    end

    return not neutral
end

--- Returns true if AE damage conditions are met (enough haters in range, optionally all mobs are haters).
---@param printDebug boolean?  If true, logs verbose information when blocked by SafeAEDamage.
---@param minCount   number?  Minimum hater count required; defaults to the AETargetCnt setting.
---@return boolean
function Combat.AETargetCheck(printDebug, minCount)
    if not minCount then minCount = Config:GetSetting('AETargetCnt') end

    local me = mq.TLO.Me
    -- no sense walking the list if we dont have enough xtargs to begin with
    if (me.XTarget() or 0) < minCount then return false end

    local maxCount = Config:GetSetting('MaxAETargetCnt')
    local safeDamage = Config:GetSetting('SafeAEDamage')
    local seenHaters = Set.new({})
    local fightingIDs = Set.new({ Globals.AutoTargetID, })
    local haterCount = 0
    for i = 1, me.XTargetSlots() or 0 do
        local xtarg = me.XTarget(i)
        if Combat.IsAEDamageTarget(xtarg) then
            local xtargID = xtarg.ID()
            if safeDamage and Targeting.IsFightingUs(xtarg) then fightingIDs:add(xtargID) end
            if not seenHaters:contains(xtargID) then
                seenHaters:add(xtargID)
                haterCount = haterCount + 1
                if haterCount > maxCount then return false end
            end
        end
    end

    if haterCount < minCount then return false end

    if safeDamage then
        local neutral = Combat.FindNeutralInAERange(80, fightingIDs)
        if neutral then
            if printDebug then
                Logger.log_verbose("AETargetCheck(): %s(%d) is in range and not a hater, blocking AE damage actions.", neutral.CleanName() or "None", neutral.ID() or 0)
            end
            return false
        end
    end

    return true
end

return Combat
