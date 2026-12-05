local mq        = require('mq')
local Casting   = require("utils.casting")
local Combat    = require("utils.combat")
local Config    = require('utils.config')
local Core      = require("utils.core")
local Globals   = require('utils.globals')
local Logger    = require("utils.logger")
local Movement  = require("utils.movement")
local Targeting = require("utils.targeting")

return {
    _version              = "2.3 - EQ Might",
    _author               = "Algar",
    ['ModeChecks']        = {
        IsHealing = function() return Config:GetSetting('DoHealSpell') end,
        IsRezing = function() return Core.GetResolvedActionMapItem('RezStaff') ~= nil and (Config:GetSetting('DoBattleRez') or not Targeting.HasXTHaters()) end,
        IsCuring = function()
            return Config:GetSetting('DoCures') and
                (Casting.CanUseAA("Radiant Cure") or Core.GetResolvedActionMapItem('CurePoison') ~= nil or Core.GetResolvedActionMapItem('CureDisease') ~= nil)
        end,
    },
    ['Rez']               = {
        ['Combat']   = {
            { type = "Item", name = "RezStaff", },
        },
        ['Downtime'] = {
            { type = "Item", name = "RezStaff", },
        },
    },
    ['Cure']              = {
        ['DetDispel'] = {
            { type = "AA", name = "Radiant Cure", },
        },
        ['Poison'] = {
            { type = "Spell", name = "CurePoison", },
        },
        ['Disease'] = {
            { type = "Spell", name = "CureDisease", },
        },
    },
    ['Modes']             = {
        'DPS',
    },
    ['PetPosition']       = {
        SummonAA   = function() return Casting.CanUseAA("Summon Companion") and "Summon Companion" end,
        RelocateAA = function() return Casting.CanUseAA("Companion's Relocation") and "Companion's Relocation" end,
    },
    ['Themes']            = {
        ['DPS'] = {
            { element = ImGuiCol.TitleBgActive,    color = { r = 0.12, g = 0.32, b = 0.08, a = 0.8, }, },
            { element = ImGuiCol.TableHeaderBg,    color = { r = 0.12, g = 0.32, b = 0.08, a = 0.8, }, },
            { element = ImGuiCol.Tab,              color = { r = 0.05, g = 0.13, b = 0.03, a = 0.8, }, },
            { element = ImGuiCol.TabSelected,      color = { r = 0.12, g = 0.32, b = 0.08, a = 0.8, }, },
            { element = ImGuiCol.TabHovered,       color = { r = 0.12, g = 0.32, b = 0.08, a = 1.0, }, },
            { element = ImGuiCol.Header,           color = { r = 0.05, g = 0.13, b = 0.03, a = 0.8, }, },
            { element = ImGuiCol.HeaderActive,     color = { r = 0.12, g = 0.32, b = 0.08, a = 0.8, }, },
            { element = ImGuiCol.HeaderHovered,    color = { r = 0.12, g = 0.32, b = 0.08, a = 1.0, }, },
            { element = ImGuiCol.FrameBgHovered,   color = { r = 0.12, g = 0.32, b = 0.08, a = 0.7, }, },
            { element = ImGuiCol.Button,           color = { r = 0.08, g = 0.21, b = 0.05, a = 0.8, }, },
            { element = ImGuiCol.ButtonActive,     color = { r = 0.12, g = 0.32, b = 0.08, a = 0.8, }, },
            { element = ImGuiCol.ButtonHovered,    color = { r = 0.12, g = 0.32, b = 0.08, a = 1.0, }, },
            { element = ImGuiCol.TextSelectedBg,   color = { r = 0.12, g = 0.32, b = 0.08, a = 0.1, }, },
            { element = ImGuiCol.FrameBg,          color = { r = 0.05, g = 0.13, b = 0.03, a = 0.8, }, },
            { element = ImGuiCol.SliderGrab,       color = { r = 0.70, g = 0.48, b = 0.12, a = 0.8, }, },
            { element = ImGuiCol.SliderGrabActive, color = { r = 0.70, g = 0.48, b = 0.12, a = 0.9, }, },
            { element = ImGuiCol.FrameBgActive,    color = { r = 0.12, g = 0.32, b = 0.08, a = 1.0, }, },
        },
    },
    ['ItemSets']          = {
        ['RezStaff'] = {
            "Legendary Fabled Staff of Forbidden Rites",
            "Fabled Staff of Forbidden Rites",
            "Legendary Staff of Forbidden Rites",
        },
        ['Epic'] = {
            "Aurora, the Heartwood Blade",
            "Heartwood Blade",
        },
        ['OoW_Chest'] = {
            "Sunrider's Vest",
            "Bladewhipser Chain Vest of Journeys",
        },
        ['NatureSpirit'] = {
            "Artifact of Greater Nature Spirit",
            "Artifact of Nature Spirit",
        },
    },
    ['AbilitySets']       = {
        ['PredatorBuff'] = {                  -- Groupv2 Atk Buff
            "Snarl of the Predator",          -- Level 71
            "Howl of the Predator",           -- Level 69
            "Spirit of the Predator",         -- Level 64
            "Call of the Predator",           -- Level 60
            "Mark of the Predator",           -- Level 56
        },
        ['StrengthHPBuff'] = {                -- Groupv2 HP Type 2, Atk
            "Strength of the Forest Stalker", -- Level 71
            "Strength of the Hunter",         -- Level 67
            "Strength of Tunare",             -- Level 62
            "Strength of Nature",             -- Level 51 - Single Target
        },
        ['SkinBuff'] = {                      -- ST HP Type 1, small regen
            "Obsidian Skin",                  -- Level 72
            "Onyx Skin",                      -- Level 70
            "Natureskin",                     -- Level 65
            "Skin like Nature",               -- Level 59
            "Skin like Diamond",              -- Level 54
            "Skin like Steel",                -- Level 38
            "Skin like Rock",                 -- Level 21
            "Skin like Wood",                 -- Level 7
        },
        ['EyeBuff'] = {                       -- Self Archery Buff
            "Eyes of the Owl",                -- Level 72
            "Eagle Eye",                      -- Level 58
            "Falcon Eye",                     -- Level 52
            "Hawk Eye",                       -- Level 11
        },
        ['FireNukeT1'] = {                    -- ST Fire DD, Timer 1, 30s Recast
            "Volcanic Ash",                   -- Level 71
            "Hearth Embers",                  -- Level 69
            "Sylvan Burn",                    -- Level 65
            "Call of Flame",                  -- Level 49
            "Flaming Arrow",                  -- Level 29
        },
        ['ColdNukeT2'] = {                    -- ST Cold DD, Timer 2, 30s Recast
            "Icefall Chill",                  -- Level 71
            "Frost Wind",                     -- Level 68
            "Icewind",                        -- Level 52
        },
        ['ColdNukeT3'] = {                    -- ST Cold DD, Timer 3, 30s Recast
            "Ancient: North Wind",            -- Level 70
            "Frozen Wind",                    -- Level 63
        },
        ['FireNukeT4'] = {                    -- ST Fire DD, Timer 4, 30s Recast
            "Scorched Earth",                 -- Level 70
            "Ancient: Burning Chaos",         -- Level 65
            "Brushfire",                      -- Level 64
            "Burning Arrow",                  -- Level 39
        },
        ['Heartshot'] = {
            "Heartshot", -- Level 72
        },
        ['SummerNuke'] = {
            "Summer's Dew", -- Level 72
        },
        ['Hunt'] = {
            "Consumed by the Hunt", -- Level 72
        },
        ['CurePoison'] = {
            "Eradicate Poison", -- Level 72
        },
        ['CureDisease'] = {
            "Eradicate Disease", -- Level 72
        },
        ['EndRegen'] = {         -- Timer 12
            "Fresh Wind",        -- Level 67 EQM Custom
        },
        ['DDProc'] = {
            "Thundering Blades", -- Level 72
            "Call of Lightning", -- Level 70
            "Cry of Thunder",    -- Level 65
            "Call of Ice",       -- Level 58
            "Call of Fire",      -- Level 55
            "Call of Sky",       -- Level 36
        },
        -- ['SummonedProc'] = {
        --     "Nature's Denial", -- Level 69
        --     "Nature's Rebuke", -- Level 64
        -- },
        ['SelfBuff'] = {
            -- "Protection of the Minohten", -- Level 72 - double attack drops to 4 (Ward of the Hunter has 15)
            "Ward of the Hunter",     -- Level 70
            "Protection of the Wild", -- Level 65
            "Warder's Protection",    -- Level 60
            "Nature's Precision",     -- Level 37 - Self ATK Buff, filler
            "Firefist",               -- Level 17 - Self ATK Buff, filler
        },
        ['ArrowHail'] = {             -- DirAE multihit archery attack
            "Hail of Arrows",         -- Level 68
        },
        ['Dispel'] = {
            "Nature's Entropy", -- Level 70
            "Nature's Balance", -- Level 69
            "Annul Magic",      -- Level 61
            "Nullify Magic",    -- Level 58
            "Cancel Magic",     -- Level 30
        },
        ['RegenBuff'] = {
            "Hunter's Vigor",        -- Level 68
            "Regrowth",              -- Level 64
            "Chloroplast",           -- Level 55
        },
        ['CoatDS'] = {               -- Self DS
            "Briarcoat",             -- Level 68
            "Bladecoat",             -- Level 63
            "Thorncoat",             -- Level 60
            "Spikecoat",             -- Level 42
            "Bramblecoat",           -- Level 34
            "Barbcoat",              -- Level 30
            "Thistlecoat",           -- Level 13
        },
        ['GuardBuff'] = {            -- ST AC DS Buff
            "Guard of the Earth",    -- Level 67
            "Call of the Rathe",     -- Level 62
            "Call of Earth",         -- Level 50
            "Riftwind's Protection", -- Level 29
        },
        ['HealSpell'] = {
            "Sunderock Springwater", -- Level 70
            "Sylvan Water",          -- Level 67
            "Sylvan Light",          -- Level 65
            "Chloroblast",           -- Level 62
            "Greater Healing",       -- Level 57
            "Healing",               -- Level 38
            "Light Healing",         -- Level 21
            "Minor Healing",         -- Level 8
            "Salve",                 -- Level 1
        },
        ['SwarmDot'] = {
            "Cloud of Wasps", -- Level 70 EQM Custom
            "Locust Swarm",   -- Level 67
            "Drifting Death", -- Level 62
            "Fire Swarm",     -- Level 55
            "Drones of Doom", -- Level 54
            "Swarm of Pain",  -- Level 40
            "Stinging Swarm", -- Level 25
        },
        ['Trueshot'] = {
            "Trueshot Discipline", -- Level 55
        },
        ['ShieldDS'] = {           -- ST Slot 1 DS
            "Shield of Needles",   -- Level 70
            "Shield of Briar",     -- Level 66
            "Shield of Thorns",    -- Level 62
            "Shield of Spikes",    -- Level 58
            "Shield of Brambles",  -- Level 43
            "Shield of Thistles",  -- Level 24
        },
        ['NatureProc'] = {         -- ST Hade reduction defensive proc buff
            "Nature Veil",         -- Level 66
        },
        -- ['DDStunProcBuff'] = {
        --     "Sylvan Call", -- Level 65
        -- },
        -- ['MaskBuff'] = { -- no stack with eyes of the hawk
        --     "Mask of the Stalker", -- Level 65
        -- },
        ['MoveBuff'] = {
            "Spirit of Eagle", -- Level 65
        },
        -- ['SelfWolfBuff'] = {
        --     "Feral Form",        -- Level 64
        --     "Greater Wolf Form", -- Level 56
        --     "Wolf Form",         -- Level 48
        -- },
        ['ColdResistBuff'] = {
            "Circle of Summer", -- Level 63
        },
        ['FireResistBuff'] = {
            "Circle of Winter", -- Level 61
        },
        ['SnareSpell'] = {
            "Earthen Shackles", -- Level 69
            "Earthen Embrace",  -- Level 61
            "Ensnare",          -- Level 51
            "Tangle",           -- Level 51
            "Snare",            -- Level 6
            "Tangling Weeds",   -- Level 5
        },
        ['WeaponShield'] = {
            "Weapon Shield Discipline", -- Level 60
        },
        ['JoltSpell'] = {
            "Cinder Jolt", -- Level 55
            "Jolt",        -- Level 50
        },
        ['WrathDisc'] = {
            "Warder's Wrath", -- Level 69
        },
        ['KickDisc'] = {      -- 2-hit kick attack
            "Jolting Kicks",  -- Level 71
        },
        ['Skals'] = {
            "Skal's Stance Discipline", -- Level 61 EQM Custom
        },
        ['Quickshot'] = {               -- 2-hit kick attack
            "QuickShot Discipline",     -- Level 61
        },
        ['PetSpell'] = {
            "Nature Walker's Behest", -- Level 67
            "Wanderer's Behest",      -- Level 55 EQM Custom
        },
        ['Minionskin'] = {            --EQM Custom: HP/Regen/mitigation (May need to block druid HP buff line on pet)
            "Major Minionskin",       -- Level 66 EQM Custom
            "Greater Minionskin",     -- Level 56 EQM Custom
            "Minionskin",             -- Level 43 EQM Custom
        },
        -- ['JoltProcBuff'] = {
        --     "Jolting Blades", -- Level 54
        -- },
        -- ['ResistDisc'] = {
        --     "Resistant Discipline", -- Level 51
        -- },
        -- TODO: Potameid Salve (small heal, cure)
    },
    ['AASets']            = {
        ['Spire'] = {
            "Fundament: Third Spire of the Pathfinders",
            "Fundament: Second Spire of the Pathfinders",
            "Fundament: First Spire of the Pathfinders",
        },
    },
    ['HealRotationOrder'] = {
        { -- configured as a backup healer, will not cast in the mainpoint
            name = 'BigHealPoint',
            state = 1,
            steps = 1,
            doFullRotation = true,
            load_cond = function() return Config:GetSetting('DoHealSpell') end,
            cond = function(self, target) return Targeting.BigHealsNeeded(target) end,
        },
    },
    ['Charm']             = {
        ['Assist'] = {
            { name = "Taunt", type = "Ability", },
        },
    },
    ['HealRotations']     = {
        ['BigHealPoint'] = {
            {
                name = "HealSpell",
                type = "Spell",
            },
        },
    },
    ['RotationOrder']     = {
        {
            name = 'Downtime',
            targetId = function(self) return { mq.TLO.Me.ID(), } end,
            cond = function(self, combat_state)
                return combat_state == "Downtime" and Casting.OkayToBuff() and Casting.AmIBuffable()
            end,
        },
        {
            name = 'PetSummon',
            targetId = function(self) return { mq.TLO.Me.ID(), } end,
            load_cond = function(self) return Core.OnEMU() end,
            cond = function(self, combat_state)
                if mq.TLO.Me.Pet.ID() ~= 0 then return false end
                return combat_state == "Downtime" and Core.CombatActionsCheck() and Casting.OkayToPetBuff() and Casting.AmIBuffable()
            end,
        },
        { --Pet Buffs if we have one, timer because we don't need to constantly check this
            name = 'PetBuff',
            timer = 10,
            targetId = function(self) return mq.TLO.Me.Pet.ID() > 0 and { mq.TLO.Me.Pet.ID(), } or {} end,
            cond = function(self, combat_state)
                return combat_state == "Downtime" and Core.CombatActionsCheck() and mq.TLO.Me.Pet.ID() > 0 and Casting.OkayToPetBuff()
            end,
        },
        {
            name = 'GroupBuff',
            state = 1,
            steps = 1,
            targetId = function(self) return Casting.GetBuffableIDs() end,
            cond = function(self, combat_state)
                return combat_state == "Downtime" and Casting.OkayToBuff()
            end,
        },
        {
            name = 'Ranged Positioning',
            state = 1,
            steps = 1,
            targetId = function(self) return Targeting.CheckForAutoTargetID() end,
            cond = function(self, combat_state)
                return combat_state == "Combat" and not Config:GetSetting('DoMelee')
            end,
        },
        {
            name = 'Emergency(Health)',
            state = 1,
            steps = 1,
            doFullRotation = true,
            targetId = function(self) return Targeting.CheckForAutoTargetID() end,
            cond = function(self, combat_state)
                return Targeting.HasXTHaters() and not mq.TLO.Me.Feigning() and Core.AtEmergencyHP()
            end,
        },
        {
            name = 'Emergency(Aggro)',
            state = 1,
            steps = 1,
            doFullRotation = true,
            targetId = function(self) return Targeting.CheckForAutoTargetID() end,
            cond = function(self, combat_state)
                return Targeting.IHaveAggro(100) and (Core.AtEmergencyHP() or Globals.AutoTargetIsNamed)
            end,
        },
        {
            name = 'Aggro Management',
            state = 1,
            steps = 1,
            doFullRotation = true,
            targetId = function(self) return Targeting.CheckForAutoTargetID() end,
            cond = function(self, combat_state)
                return combat_state == "Combat" and mq.TLO.Me.PctAggro() > Config:GetSetting('JoltAggro') and Casting.OkayToCombatEscape()
            end,
        },
        { --Keep things from running
            name = 'Snare',
            state = 1,
            steps = 1,
            load_cond = function() return Config:GetSetting('DoSnare') end,
            targetId = function(self) return Targeting.CheckForAutoTargetID() end,
            cond = function(self, combat_state)
                return combat_state == "Combat" and Core.CombatActionsCheck() and not Globals.AutoTargetIsNamed and
                    Targeting.HasXTHatersMax(Config:GetSetting('SnareCount'))
            end,
        },
        {
            name = 'Burn',
            state = 1,
            steps = 4,
            targetId = function(self) return Targeting.CheckForAutoTargetID() end,
            cond = function(self, combat_state)
                return combat_state == "Combat" and Casting.BurnCheck() and Core.CombatActionsCheck()
            end,
        },
        {
            name = 'Combat',
            state = 1,
            steps = 1,
            doFullRotation = true,
            targetId = function(self) return Targeting.CheckForAutoTargetID() end,
            cond = function(self, combat_state)
                return combat_state == "Combat" and Core.CombatActionsCheck()
            end,
        },
        {
            name = 'Weaves',
            state = 1,
            steps = 1,
            targetId = function(self) return Targeting.CheckForAutoTargetID() end,
            cond = function(self, combat_state)
                return combat_state == "Combat" and Targeting.AggroCheckOkay() and Core.CombatActionsCheck()
            end,
        },
    },
    ['Helpers']           = {
        --- Skips casting the group HP, AC and attack buffs on ourselves while our self buff blocks them.
        ---@return boolean True if the self buff blocks them.
        SelfBuffBlocks = function()
            local selfBuff = Core.GetResolvedActionMapItem('SelfBuff')
            if not (selfBuff and selfBuff()) then return false end
            return selfBuff.HasSPA(148)() and Casting.IHaveBuff(selfBuff)
        end,
        --- Keeps us at bow range with line of sight on the auto target, by stick or by reacting to range messages.
        ---@param reason string? "cantsee", "toofar" or "tooclose".
        ---@return boolean False if we are meleeing or have no auto target.
        rangedNav = function(reason)
            if Config:GetSetting('DoMelee') then return false end
            if (Globals.AutoTargetID or 0) == 0 then return false end

            local bowRange = Config:GetSetting('BowRange')

            if reason then
                Logger.log_verbose("rangedNav: reason=%s dist=%d bowRange=%d stick=%s LoS=%s", reason,
                    Targeting.GetTargetDistance(), bowRange, Config:GetSetting('UseRangedStick'), mq.TLO.Target.LineOfSight())
            end

            if not mq.TLO.Me.Moving() then
                Core.DoCmd('/squelch /face fast')
            end

            if not mq.TLO.Me.AutoFire() then
                Core.DoCmd('/autofire on')
            end

            -- No line of sight: sweep laterally around the target for a spot with a real (game) clear shot.
            if reason == "cantsee" then
                if not Movement:NavAroundCircle(mq.TLO.Target, bowRange) then
                    -- Nav can't path (off the mesh): stick toward the target to walk back onto it.
                    Logger.log_warn("Ranged nav: no navigable line-of-sight spot (off mesh?), falling back to a stick.")
                    Movement:DoStickCmd("%d id %d moveback uw", bowRange, Globals.AutoTargetID)
                    if not Config:GetSetting('UseRangedStick') then
                        -- Loose holds nothing: run the stick only until we regain line of sight, then drop it.
                        mq.delay(100, function() return mq.TLO.Stick.Active() end)
                        mq.delay(3000, function() return mq.TLO.Target.ID() == 0 or mq.TLO.Target.LineOfSight() end)
                        Movement:DoStickCmd("off")
                        Movement:ClearLastStickTimer()
                    end
                end
                return true
            end

            if Config:GetSetting('UseRangedStick') then -- Use Ranged Stick: hold bow range with a stick.
                if reason == "toofar" or Targeting.GetTargetDistance() > bowRange + 10 then
                    if not mq.TLO.Navigation.Active() then
                        Movement:DoNav(true, "id %d distance=%d lineofsight=on", Globals.AutoTargetID, bowRange)
                        Core.DoCmd('/squelch /face fast')
                    end
                elseif (mq.TLO.Stick.StickTarget() or 0) ~= Globals.AutoTargetID or (mq.TLO.Stick.Status() or "off"):lower() == "off" then
                    Core.DoCmd('/squelch /face fast')
                    local stickDist = Config:GetSetting('StickDistance') or ""
                    if stickDist == "" then stickDist = tostring(bowRange) end
                    local stickArgs = Config:GetSetting('StickArgs') or ""
                    if stickArgs == "" then stickArgs = "moveback uw" end
                    Movement:DoStickCmd("%s id %d %s", stickDist, Globals.AutoTargetID, stickArgs)
                end
            else -- Loose: react to the game's own range messages, one-shot, no held position.
                if reason == "toofar" then
                    Movement:DoNav(true, "id %d distance=%d lineofsight=on", Globals.AutoTargetID, bowRange)
                    Core.DoCmd('/squelch /face fast')
                elseif reason == "tooclose" then
                    Core.DoCmd('/squelch /face fast')
                    Movement:DoStickCmd("%d moveback uw", bowRange)
                    mq.delay(100, function() return mq.TLO.Stick.Active() end)
                    mq.delay(500, function() return not mq.TLO.Me.Moving() end)
                    Movement:DoStickCmd("off")
                    Movement:ClearLastStickTimer()
                end
            end
            return true
        end,
    },
    ['Rotations']         = {
        ['Ranged Positioning'] = {
            {
                name = "Ranged Nav",
                type = "CustomFunc",
                custom_func = function(self)
                    return Core.SafeCallFunc("Ranger Ranged Nav", self.Helpers.rangedNav)
                end,
            },
        },
        ['Burn']               = {
            {
                name = "Auspice of the Hunter",
                type = "AA",
                pre_activate = function(self)
                    if Casting.AAReady("Mass Group Buff") and Globals.AutoTargetIsNamed then
                        Casting.UseAA("Mass Group Buff", Globals.AutoTargetID)
                    end
                end,
            },
            { -- Use the selected spire, fall back to the AA set if we don't have it.
                name_func = function(self)
                    local chosen = "Fundament: " .. Globals.Constants.SpireChoices[Config:GetSetting('SpireChoice')] .. " Spire of the Pathfinders"
                    return Casting.CanUseAA(chosen) and chosen or "Spire"
                end,
                type = "AA",
                load_cond = function() return Config:GetSetting('SpireChoice') ~= 4 end,
            },
            {
                name = "Group Guardian of the Forest",
                type = "AA",
                cond = function(self, aaName, target)
                    return not mq.TLO.Me.Buff("Guardian of the Forest")()
                end,
            },
            {
                name = "Guardian of the Forest",
                type = "AA",
                cond = function(self, aaName, target)
                    return not mq.TLO.Me.Buff("Guardian of the Forest")()
                end,
            },
            { -- tuned on laz to be ranged exclusive
                name = "Outrider's Accuracy",
                type = "AA",
                cond = function(self, aaName, target)
                    return not Config:GetSetting('DoMelee')
                end,
            },
            {
                name = "Outrider's Attack",
                type = "AA",
            },
            { -- increases melee proc chance, but hate reduction applies to all spells
                name = "Imbued Ferocity",
                type = "AA",
                cond = function(self, aaName, target)
                    return Config:GetSetting('DoMelee') or mq.TLO.Me.PctAggro() >= 60
                end,
            },
            {
                name = "Pack Hunt",
                type = "AA",
            },
            {
                name = "OoW_Chest",
                type = "Item",
            },
            {
                name = "Trueshot",
                type = "Disc",
                cond = function(self, aaName, target)
                    return not Config:GetSetting('DoMelee') and Casting.NoDiscActive()
                end,
            },
            {
                name = "WrathDisc",
                type = "Disc",
                cond = function(self, aaName, target)
                    return Config:GetSetting('DoMelee') and Casting.NoDiscActive()
                end,
            },
            {
                name_func = function(self) return Config:GetSetting('ArrowBuffChoice') == 1 and "Scout's Mastery of Fire" or "Scout's Mastery of Ice" end,
                type = "AA",
            },
            {
                name_func = function(self) return Config:GetSetting('ArrowBuffChoice') == 1 and "Flaming Arrows" or "Frost Arrows" end,
                type = "AA",
                cond = function(self, aaName, target)
                    return Casting.SelfBuffAACheck(aaName)
                end,
            },
            {
                name = "Forceful Rejuvenation",
                type = "AA",
            },
        },
        ['Snare']              = {
            {
                name = "Entrap",
                type = "AA",
                load_cond = function() return Casting.CanUseAA("Entrap") end,
                cond = function(self, aaName, target)
                    return Casting.DetAACheck(aaName) and Targeting.MobHasLowHP(target) and not Casting.SnareImmuneTarget(target)
                end,
            },
            {
                name = "SnareSpell",
                type = "Spell",
                load_cond = function() return not Casting.CanUseAA("Entrap") end,
                cond = function(self, spell, target)
                    return Casting.DetSpellCheck(spell) and Targeting.MobHasLowHP(target) and not Casting.SnareImmuneTarget(target)
                end,
            },
        },
        ['Emergency(Health)']  = {
            {
                name = "Eternal Recovery",
                type = "AA",
            },
        },
        ['Emergency(Aggro)']   = {
            {
                name = "Cover Tracks",
                type = "AA",
                load_cond = function(self) return Config:GetSetting('DoCoverTracks') and Casting.CanUseAA("Cover Tracks") end,
                cond = function(self, aaName)
                    return Casting.OkayToCombatEscape()
                end,
            },
            {
                name = "Protection of the Spirit Wolf",
                type = "AA",
            },
            {
                name = "Outrider's Evasion",
                type = "AA",
                cond = function(self, aaName, target)
                    local weaponShield = Core.GetResolvedActionMapItem('WeaponShield')
                    return not (weaponShield and mq.TLO.Me.ActiveDisc.Name() == weaponShield.RankName())
                end,
            },
            {
                name = "WeaponShield",
                type = "Disc",
                cond = function(self, discName, target)
                    return not Casting.IHaveBuff(Casting.GetAASpell("Outrider's Evasion").ID()) and Casting.NoDiscActive()
                end,
            },
            {
                name = "Skals",
                type = "Disc",
                cond = function(self, discSpell, target)
                    return Casting.NoDiscActive()
                end,
            },
        },
        ['Aggro Management']   = {
            {
                name = "JoltSpell",
                type = "Spell",
                load_cond = function(self) return Config:GetSetting('DoJoltSpell') end,
            },
        },
        ['Combat']             = {
            {
                name = "EndRegen",
                type = "Disc",
                cond = function(self, discSpell)
                    return mq.TLO.Me.PctEndurance() < 15
                end,
            },
            {
                name = "Epic",
                type = "Item",
                cond = function(self, itemName)
                    if not Config:GetSetting('DoMelee') or Config:GetSetting('UseEpic') == 1 then return false end
                    return (Config:GetSetting('UseEpic') == 3 or (Config:GetSetting('UseEpic') == 2 and Casting.BurnCheck()))
                end,
            },
            {
                name = "SwarmDot",
                type = "Spell",
                load_cond = function() return Config:GetSetting('DoSwarmDot') end,
                cond = function(self, spell, target)
                    if Config:GetSetting('DotNamedOnly') and not Globals.AutoTargetIsNamed then return false end
                    return Casting.DotSpellCheck(spell) and Casting.HaveManaToDot()
                end,
            },
            {
                name = "Heartshot",
                type = "Spell",
                cond = function(self, spell, target)
                    return Casting.OkayToNuke()
                end,
            },
            {
                name = "FireNukeT4",
                type = "Spell",
                cond = function(self, spell, target)
                    return Casting.OkayToNuke()
                end,
            },
            {
                name = "FireNukeT1",
                type = "Spell",
                cond = function(self, spell, target)
                    return Casting.OkayToNuke()
                end,
            },
            {
                name = "ColdNukeT3",
                type = "Spell",
                cond = function(self, spell, target)
                    return Casting.OkayToNuke()
                end,
            },
            {
                name = "ColdNukeT2",
                type = "Spell",
                cond = function(self, spell, target)
                    return Casting.OkayToNuke()
                end,
            },
            {
                name = "SummerNuke",
                type = "Spell",
                cond = function(self, spell, target)
                    return Casting.OkayToNuke()
                end,
            },
            {
                name = "ArrowHail",
                type = "Spell",
                cond = function(self, spell, target)
                    if not Config:GetSetting('DoAEDamage') then return false end
                    return Casting.OkayToNuke() and Combat.AETargetCheck(true)
                end,
            },
            {
                name = "Quickshot",
                type = "Disc",
                cond = function(self, aaName, target)
                    return not Config:GetSetting('DoMelee') and Casting.NoDiscActive() and Targeting.AggroCheckOkay()
                end,
            },
            {
                name = "NatureSpirit",
                type = "Item",
                load_cond = function(self) return Config:GetSetting("UseDonorPet") and Core.GetResolvedActionMapItem('NatureSpirit') end,
                cond = function(self, spell) return mq.TLO.Me.Pet.ID() == 0 end,
                post_activate = function(self, spell, success)
                    if success and mq.TLO.Me.Pet.ID() > 0 then
                        mq.delay(50) -- slight delay to prevent chat bug with command issue
                        self:SetPetHold()
                    end
                end,
            },
        },
        ['Weaves']             = {
            {
                name = "KickDisc",
                type = "Disc",
                cond = function(self, discName, target)
                    return mq.TLO.Me.PctEndurance() >= Config:GetSetting("ManaToNuke")
                end,
            },
            {
                name = "Kick",
                type = "Ability",
            },
        },
        ['GroupBuff']          = {
            {
                name = "PredatorBuff",
                type = "Spell",
                cond = function(self, spell, target)
                    return Casting.GroupBuffCheck(spell, target) and not (Targeting.TargetIsMyself(target) and self.Helpers.SelfBuffBlocks())
                end,
            },
            {
                name = "StrengthHPBuff",
                type = "Spell",
                cond = function(self, spell, target)
                    if not Config:GetSetting('DoStrengthBuff') then return false end
                    return Casting.GroupBuffCheck(spell, target) and not (Targeting.TargetIsMyself(target) and self.Helpers.SelfBuffBlocks())
                end,
            },
            {
                name = "GuardBuff",
                type = "Spell",
                cond = function(self, spell, target)
                    return Casting.GroupBuffCheck(spell, target) and not (Targeting.TargetIsMyself(target) and self.Helpers.SelfBuffBlocks())
                end,
            },
            {
                name = "RegenBuff",
                type = "Spell",
                cond = function(self, spell, target)
                    if not Config:GetSetting('DoRegenBuff') then return false end
                    return Casting.GroupBuffCheck(spell, target)
                end,
            },
            {
                name = "ShieldDS",
                type = "Spell",
                cond = function(self, spell, target)
                    if not Config:GetSetting('DoShieldDS') then return false end
                    return Casting.GroupBuffCheck(spell, target)
                end,
            },
            {
                name = "Spirit of Eagle",
                type = "AA",
                load_cond = function() return Config:GetSetting('DoMoveBuffs') and Casting.CanUseAA("Spirit of Eagle") end,
                active_cond = function(self, aaName)
                    return Casting.IHaveBuff(Casting.GetAASpell(aaName))
                end,
                cond = function(self, aaName, target)
                    if Config.TempSettings.NoLevZone then return false end
                    return Casting.GroupBuffAACheck(aaName, target)
                end,
            },
            {
                name = "MoveBuff",
                type = "Spell",
                load_cond = function() return Config:GetSetting('DoMoveBuffs') and not Casting.CanUseAA("Spirit of Eagle") end,
                active_cond = function(self, spell) return Casting.IHaveBuff(spell) end,
                cond = function(self, spell, target)
                    if Config.TempSettings.NoLevZone then return false end
                    return Casting.GroupBuffCheck(spell, target)
                end,
            },
            {
                name = "ColdResistBuff",
                type = "Spell",
                cond = function(self, spell, target)
                    if not Config:GetSetting('DoColdResist') then return false end
                    return Casting.GroupBuffCheck(spell, target)
                end,
            },
            {
                name = "FireResistBuff",
                type = "Spell",
                cond = function(self, spell, target)
                    if not Config:GetSetting('DoFireResist') then return false end
                    return Casting.GroupBuffCheck(spell, target)
                end,
            },
        },
        ['Downtime']           = {
            {
                name = "SelfBuff",
                type = "Spell",
                cond = function(self, spell, target)
                    return Casting.SelfBuffCheck(spell)
                end,
            },
            {
                name = "EyeBuff",
                type = "Spell",
                cond = function(self, spell, target)
                    return Casting.SelfBuffCheck(spell)
                end,
            },
            {
                name = "SkinBuff",
                type = "Spell",
                cond = function(self, spell, target)
                    return Casting.SelfBuffCheck(spell)
                end,
            },
            {
                name = "CoatDS",
                type = "Spell",
                cond = function(self, spell, target)
                    return Casting.SelfBuffCheck(spell)
                end,
            },
            {
                name = "DDProc",
                type = "Spell",
                cond = function(self, spell, target)
                    return Casting.SelfBuffCheck(spell)
                end,
            },
            {
                name = "NatureProc",
                type = "Spell",
                cond = function(self, spell, target)
                    return Casting.SelfBuffCheck(spell)
                end,
            },
            {
                name = "Hunt",
                type = "Spell",
                active_cond = function(self, spell) return Casting.IHaveBuff(spell) end,
                cond = function(self, spell)
                    return Casting.SelfBuffCheck(spell)
                end,
            },
            {
                name_func = function(self) return Config:GetSetting('ArrowBuffChoice') == 1 and "Flaming Arrows" or "Frost Arrows" end,
                type = "AA",
                cond = function(self, aaName, target)
                    return Casting.SelfBuffAACheck(aaName)
                end,
            },
        },
        ['PetSummon']          = {
            {
                name = "NatureSpirit",
                type = "Item",
                load_cond = function(self) return Config:GetSetting("UseDonorPet") and Core.GetResolvedActionMapItem('NatureSpirit') end,
                active_cond = function(self, _) return mq.TLO.Me.Pet.ID() > 0 end,
                post_activate = function(self, spell, success)
                    if success and mq.TLO.Me.Pet.ID() > 0 then
                        mq.delay(50) -- slight delay to prevent chat bug with command issue
                        self:SetPetHold()
                    end
                end,
            },
            {
                name = "PetSpell",
                type = "Spell",
                load_cond = function(self) return not Config:GetSetting("UseDonorPet") or not Core.GetResolvedActionMapItem('NatureSpirit') end,
                active_cond = function(self, _) return mq.TLO.Me.Pet.ID() > 0 end,
                post_activate = function(self, spell, success)
                    if success and mq.TLO.Me.Pet.ID() > 0 then
                        mq.delay(50) -- slight delay to prevent chat bug with command issue
                        self:SetPetHold()
                    end
                end,
            },
        },
        ['PetBuff']            = {
            {
                name = "Minionskin",
                type = "Spell",
                cond = function(self, spell)
                    return Casting.PetBuffCheck(spell)
                end,
            },
        },
    },
    ['SpellList']         = { -- New style spell list, gemless, priority-based. Will use the first set whose conditions are met.
        {
            name = "Default Mode",
            -- cond = function(self) return true end, --Code kept here for illustration, if there is no condition to check, this line is not required
            spells = {
                { name = "HealSpell",   cond = function(self) return Config:GetSetting('DoHealSpell') end, },
                { name = "SnareSpell",  cond = function(self) return Config:GetSetting('DoSnare') and not Casting.CanUseAA('Entrap') end, },
                { name = "SwarmDot",    cond = function(self) return Config:GetSetting('DoSwarmDot') end, },
                { name = "FireNukeT1", },
                { name = "FireNukeT4", },
                { name = "ColdNukeT2", },
                { name = "ColdNukeT3", },
                { name = "Heartshot", },
                { name = "SummerNuke", },
                { name = "ArrowHail", },
                { name = "JoltSpell",   cond = function(self) return Config:GetSetting('DoJoltSpell') end, },
                { name = "CurePoison",  cond = function(self) return Config:GetSetting('KeepPoisonMemmed') end, },
                { name = "CureDisease", cond = function(self) return Config:GetSetting('KeepDiseaseMemmed') end, },
                { name = "MoveBuff",    cond = function(self) return Config:GetSetting('DoMoveBuffs') end, },
            },
        },
    },
    ['DefaultConfig']     = { --TODO: Condense pet proc options into a combo box and update entry conditions appropriately
        ['Mode']            = {
            DisplayName = "Mode",
            Category = "Combat",
            Tooltip = "Select the Combat Mode for this Toon",
            Type = "Custom",
            RequiresLoadoutChange = true,
            Default = 1,
            Min = 1,
            Max = 1,
            FAQ = "What is the difference between the modes?",
            Answer = "Rangers currently only have one Mode. This may change in the future.",
        },

        --Archery
        ['BowRange']        = {
            DisplayName = "Bow Range",
            Group = "Combat",
            Header = "Positioning",
            Category = "Archery",
            Index = 101,
            Tooltip = "The preferred distance to reposition to if we are too close/far or have no LoS (also the default range for ranged stick).",
            Default = 15,
            Min = 10,
            Max = 300,
            FAQ = "Why is my ranger rubber-banding, charging back and forth or changing heading constantly?",
            Answer = "Some terrain blocks LoS while MQ reports that the ranger has LoS.\n" ..
                "While we will attempt to solve this issue, manual intervention or setting adjustment may be required (Bow Range, Ranged Stick, etc).",
        },
        ['UseRangedStick']  = {
            DisplayName = "Use Ranged Stick",
            Group = "Combat",
            Header = "Positioning",
            Category = "Archery",
            Index = 102,
            Tooltip = "Disabled - autofire from present position, moving only if needed (too close/far, no LoS).\n" ..
                "Enabled - use stick while autofiring.",
            Default = false,
            Warning = function()
                if not Config:GetSetting('UseRangedStick') then return false, "" end
                local bowRange = Config:GetSetting('BowRange')
                if Config:GetSetting('ChaseOn') then
                    if Config:GetSetting('ChaseDistance') < bowRange then
                        return true, "Warning: Chase Distance is below Bow Range - chase may fight the ranged stick hold."
                    end
                elseif Config:GetSetting('ReturnToCamp') and Config:GetSetting('CampLeashCombat') and Config:GetSetting('AutoCampRadius') < bowRange then
                    return true, "Warning: Camp Radius is below Bow Range - Leash to Camp (Combat) may fight the ranged stick hold."
                end
                return false, ""
            end,
            FAQ = "Why is my ranger rubber-banding, charging back and forth or changing heading constantly?",
            Answer = "Turn off Use Ranged Stick (the default), so the ranger only repositions when a shot is actually refused instead of holding position.",
        },

        --Buffs
        ['ArrowBuffChoice'] = {
            DisplayName = "Arrow Element:",
            Group = "Abilities",
            Header = "Buffs",
            Category = "Self",
            Index = 101,
            Tooltip = "Choose which element you would like to focus on with Arrow buffs and Scout's Mastery",
            Type = "Combo",
            ComboOptions = { 'Fire', 'Cold', },
            Default = 1,
            Min = 1,
            Max = 2,
        },
        ['SpireChoice']     = {
            DisplayName = "Spire Choice:",
            Group = "Abilities",
            Header = "Buffs",
            Category = "Self",
            Index = 102,
            Tooltip = "Choose which Fundament you would like to use during burns:\n" ..
                "First Spire: Instant Spell Damage and Proc Buff to Self.\n" ..
                "Second Spire: Melee and Archery Skill Damage Buff to Self.\n" ..
                "Third Spire: Group Melee Mitigation and Crit Damage Buff.",
            Type = "Combo",
            ComboOptions = Globals.Constants.SpireChoices,
            RequiresLoadoutChange = true,
            Default = 2,
            Min = 1,
            Max = #Globals.Constants.SpireChoices,
        },
        ['DoMoveBuffs']     = {
            DisplayName = "Do Spirit of Eagle",
            Group = "Abilities",
            Header = "Buffs",
            Category = "Group",
            Index = 101,
            Tooltip = "Cast Movement Spells/AA.",
            Default = false,
            RequiresLoadoutChange = true,
            FAQ = "Why am I spamming movement buffs?",
            Answer = "Some move spells freely overwrite those of other classes, so if multiple movebuffs are being used, a buff loop may occur.\n" ..
                "Simply turn off movement buffs for the undesired class in their class options.",
        },
        ['DoRegenBuff']     = {
            DisplayName = "Do Regen Buff",
            Group = "Abilities",
            Header = "Buffs",
            Category = "Group",
            Index = 102,
            Tooltip = "Use your ST Regen Buff Line.",
            Default = false,
        },
        ['DoStrengthBuff']  = {
            DisplayName = " Do Strength HP Buff",
            Group = "Abilities",
            Header = "Buffs",
            Category = "Group",
            Index = 103,
            Tooltip = "Use your Strength of ... HP buff line.",
            Default = true,
        },
        ['DoShieldDS']      = {
            DisplayName = "Do Shield DS",
            Group = "Abilities",
            Header = "Buffs",
            Category = "Group",
            Index = 104,
            Tooltip = "Use your Shield DS line of spells.",
            Default = true,
        },
        ['DoColdResist']    = {
            DisplayName = "Do Cold Resist",
            Group = "Abilities",
            Header = "Buffs",
            Category = "Group",
            Index = 105,
            Tooltip = "Use your group cold resist buff.",
            Default = false,
            FAQ = "Why am I not using my single-target resist buff?",
            Answer = "By default, we will use the group versions you select. Config customization is required if you wish to use the single-target version.",
        },
        ['DoFireResist']    = {
            DisplayName = "Do Fire Resist",
            Group = "Abilities",
            Header = "Buffs",
            Category = "Group",
            Index = 106,
            Tooltip = "Use your group cold resist buff.",
            Default = false,
        },


        --Combat
        ['DoSwarmDot']        = {
            DisplayName = "Swarm Dot",
            Group = "Abilities",
            Header = "Damage",
            Category = "Over Time",
            Index = 101,
            Tooltip = "Use your Swarm line of dots (magic damage, 54s duration).",
            Default = true,
            RequiresLoadoutChange = true,
        },
        ['DotNamedOnly']      = {
            DisplayName = "Only Dot Named",
            Group = "Abilities",
            Header = "Damage",
            Category = "Over Time",
            Index = 102,
            Tooltip = "Any selected dot above will only be used on a named mob.",
            Default = true,
        },
        ['UseEpic']           = {
            DisplayName = "Epic Use:",
            Group = "Items",
            Header = "Clickies",
            Category = "Class Config Clickies",
            Index = 101,
            Tooltip = "Use Epic 1-Never 2-Burns 3-Always",
            Type = "Combo",
            ComboOptions = { 'Never', 'Burns Only', 'All Combat', },
            Default = 3,
            Min = 1,
            Max = 3,
        },

        --Utility
        ['DoHealSpell']       = {
            DisplayName = "Do Heals",
            Group = "Abilities",
            Header = "Recovery",
            Category = "General Healing",
            Index = 101,
            Tooltip = "Mem and cast your Salve spell.",
            Default = true,
            RequiresLoadoutChange = true,
        },
        ['KeepPoisonMemmed']  = {
            DisplayName = "Mem Cure Poison",
            Group = "Abilities",
            Header = "Recovery",
            Category = "Curing",
            Index = 101,
            Tooltip = "Memorize cure poison spell when possible (depending on other selected options). \n" ..
                "Please note that we will still memorize a cure out-of-combat if needed, and AA will always be used if available.",
            RequiresLoadoutChange = true,
            Default = false,
            ConfigType = "Advanced",
        },
        ['KeepDiseaseMemmed'] = {
            DisplayName = "Mem Cure Disease",
            Group = "Abilities",
            Header = "Recovery",
            Category = "Curing",
            Index = 102,
            Tooltip = "Memorize cure disease spell when possible (depending on other selected options). \n" ..
                "Please note that we will still memorize a cure out-of-combat if needed, and AA will always be used if available.",
            RequiresLoadoutChange = true,
            Default = false,
            ConfigType = "Advanced",
        },
        ['JoltAggro']         = {
            DisplayName = "Aggro Shed %",
            Group = "Abilities",
            Header = "Utility",
            Category = "Hate Reduction",
            Index = 101,
            Tooltip = "Begin using hate reduction abilities above this aggro percentage.",
            Default = 90,
            Min = 1,
            Max = 100,
        },
        ['DoJoltSpell']       = {
            DisplayName = "Use Jolt Spell",
            Group = "Abilities",
            Header = "Utility",
            Category = "Hate Reduction",
            Index = 102,
            Tooltip = "Use your Jolt spell when your aggro is high.",
            Default = true,
            RequiresLoadoutChange = true,
        },
        ['DoCoverTracks']     = {
            DisplayName = "Use Cover Tracks",
            Group = "Abilities",
            Header = "Utility",
            Category = "Emergency",
            Index = 101,
            Tooltip = "Use Cover Tracks to escape combat in an emergency.",
            Default = true,
            RequiresLoadoutChange = true,
        },
        ['DoSnare']           = {
            DisplayName = "Use Snares",
            Group = "Abilities",
            Header = "Debuffs",
            Category = "Snare",
            Index = 101,
            Tooltip = "Use Snare(Snare Dot used until AA is available).",
            Default = false,
            RequiresLoadoutChange = true,
        },
        ['SnareCount']        = {
            DisplayName = "Snare Max Mob Count",
            Group = "Abilities",
            Header = "Debuffs",
            Category = "Snare",
            Index = 102,
            Tooltip = "Only use snare if there are [x] or fewer mobs on aggro. Helpful for AoE groups.",
            Default = 3,
            Min = 1,
            Max = 99,
        },
        ['HealPriority']      = {
            DisplayName = "Healing Priority",
            Group = "Abilities",
            Header = "Recovery",
            Category = "Healing Thresholds",
            Index = 101,
            Type = "Combo",
            ComboOptions = { 'Ignore', 'Big Heal Point', },
            Default = 2,
            Min = 1,
            Max = 2,
            Tooltip = "When to yield offensive rotations for healing:\n1 - Ignore (never)\n2 - Big Heal Point",
            ConfigType = "Advanced",
        },
        ['UseDonorPet']       = {
            DisplayName = "Summon Nature Spirit",
            Group = "Abilities",
            Header = "Pet",
            Category = "Pet Summoning",
            Index = 101,
            Tooltip = "Use your Artifact of Nature Spirit to summon the donor mammoth pet.",
            RequiresLoadoutChange = true, -- this is a load condition
            Default = true,
        },
    },
}
