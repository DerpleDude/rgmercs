local mq        = require('mq')
local Casting   = require("utils.casting")
local Config    = require('utils.config')
local Core      = require("utils.core")
local Globals   = require('utils.globals')
local Targeting = require("utils.targeting")

return {
    _version          = "2.5 - EQ Might",
    _author           = "Algar, Derple",
    ['ModeChecks']    = {
        IsRezing = function() return Core.GetResolvedActionMapItem('RezStaff') ~= nil and (Config:GetSetting('DoBattleRez') or not Targeting.HasXTHaters()) end,
        IsCuring = function() return Config:GetSetting('DoCures') and Casting.CanUseAA("Radiant Cure") end,
    },
    ['Rez']           = {
        ['Combat']   = {
            { type = "Item", name = "RezStaff", },
        },
        ['Downtime'] = {
            { type = "Item", name = "RezStaff", },
        },
    },
    ['Cure']          = {
        ['DetDispel'] = {
            { type = "AA", name = "Radiant Cure", },
        },
    },
    ['Modes']         = {
        'DPS',
    },
    ['Themes']        = {
        ['DPS'] = {
            { element = ImGuiCol.TitleBgActive,    color = { r = 0.55, g = 0.05, b = 0.05, a = 0.8, }, },
            { element = ImGuiCol.TableHeaderBg,    color = { r = 0.55, g = 0.05, b = 0.05, a = 0.8, }, },
            { element = ImGuiCol.Tab,              color = { r = 0.22, g = 0.02, b = 0.02, a = 0.8, }, },
            { element = ImGuiCol.TabSelected,      color = { r = 0.55, g = 0.05, b = 0.05, a = 0.8, }, },
            { element = ImGuiCol.TabHovered,       color = { r = 0.55, g = 0.05, b = 0.05, a = 1.0, }, },
            { element = ImGuiCol.Header,           color = { r = 0.22, g = 0.02, b = 0.02, a = 0.8, }, },
            { element = ImGuiCol.HeaderActive,     color = { r = 0.55, g = 0.05, b = 0.05, a = 0.8, }, },
            { element = ImGuiCol.HeaderHovered,    color = { r = 0.55, g = 0.05, b = 0.05, a = 1.0, }, },
            { element = ImGuiCol.FrameBgHovered,   color = { r = 0.55, g = 0.05, b = 0.05, a = 0.7, }, },
            { element = ImGuiCol.Button,           color = { r = 0.36, g = 0.03, b = 0.03, a = 0.8, }, },
            { element = ImGuiCol.ButtonActive,     color = { r = 0.55, g = 0.05, b = 0.05, a = 0.8, }, },
            { element = ImGuiCol.ButtonHovered,    color = { r = 0.55, g = 0.05, b = 0.05, a = 1.0, }, },
            { element = ImGuiCol.TextSelectedBg,   color = { r = 0.55, g = 0.05, b = 0.05, a = 0.1, }, },
            { element = ImGuiCol.FrameBg,          color = { r = 0.22, g = 0.02, b = 0.02, a = 0.8, }, },
            { element = ImGuiCol.SliderGrab,       color = { r = 1.00, g = 0.35, b = 0.05, a = 0.8, }, },
            { element = ImGuiCol.SliderGrabActive, color = { r = 1.00, g = 0.35, b = 0.05, a = 0.9, }, },
            { element = ImGuiCol.FrameBgActive,    color = { r = 0.55, g = 0.05, b = 0.05, a = 1.0, }, },
        },
    },
    ['ItemSets']      = {
        ['RezStaff'] = {
            "Legendary Fabled Staff of Forbidden Rites",
            "Fabled Staff of Forbidden Rites",
            "Legendary Staff of Forbidden Rites",
        },
        ['Epic'] = {
            "Vengeful Taelosian Blood Axe",
            "Raging Taelosian Alloy Axe",
        },
        ['OoW_Chest'] = {
            "Wrathbringer's Chain Chestguard of the Vindicator",
            "Ragebound Chain Chestguard",
        },
    },
    ['AbilitySets']   = {
        ['BerAura'] = {
            "Bloodlust Aura",       -- Level 66
            "Aura of Rage",         -- Level 55
        },
        ['VolleyDisc'] = {          -- Timer 1
            "Annihilator's Volley", -- Level 72
            "Destroyer's Volley",   -- Level 69
            "Rage Volley",          -- Level 61
        },
        -- ['JarringStrike'] = { -- Timer 1, conflict with Volley
        --     "Jarring Strike", -- Level 72
        -- },
        ['FlurryDisc'] = {                -- Timer 5
            "Vengeful Flurry Discipline", -- Level 70
        },
        ['CritRageDisc'] = {              -- Timer 3, cleaving preferred, crit... lots of damage mod already (incuding ward of might)
            "Cleaving Rage Discipline",   -- Level 54
        },
        ['DmgModRageDisc'] = {            -- Timer 3
            "Berserking Discipline",      -- Level 72
            -- "Burning Rage Discipline", -- Level 60
            "Blind Rage Discipline",      -- Level 58
        },
        ['AngerDisc'] = {                 -- Timer 2
            "Cleaving Anger Discipline",  -- Level 65
        },
        ['CryDisc'] = {                   -- Timer 8
            "Ancient: Cry of Sullon",     -- Level 68 EQM Custom
            "Ancient: Cry of Chaos",      -- Level 66
            "Battle Cry of the Mastruq",  -- Level 65
            "War Cry of Dravel",          -- Level 64
            "Battle Cry of Dravel",       -- Level 57
            "War Cry",                    -- Level 50
            "Battle Cry",                 -- Level 30
        },
        ['GroupCrit'] = {
            "Cry Havoc",                        -- Level 68
        },
        ['StunStrike'] = {                      -- Timer 9
            "Temple Blow",                      -- Level 71
            "Mind Strike",                      -- Level 68
            "Head Crush",                       -- Level 60
            "Head Pummel",                      -- Level 40
            "Head Strike",                      -- Level 16
        },
        ['SnareStrike'] = {                     -- Timer 9
            "Tendon Cleave",                    -- Level 70
            "Crippling Strike",                 -- Level 67
            "Leg Slice",                        -- Level 54
            "Leg Cut",                          -- Level 32
            "Leg Strike",                       -- Level 8
        },
        ['DmgModProc'] = {                      -- Timer 6
            "Unpredictable Rage Discipline",    -- Level 66
        },
        ['HealingDisc'] = {                     -- Timer 4, EQM Custom, 2m duration, 5m reuse, hp regen
            "Lifebloom Will Discipline",        -- Level 70 EQM Custom
            "Rejuvenating Will Discipline",     -- Level 68 EQM Custom
            "Healing Determination Discipline", -- Level 66 EQM Custom
            "Healing Will Discipline",          -- Level 59
        },
        ['Scream'] = {                          -- Timer 9, Throwing/Archery Dmg taken debuff
            "Unsettling Scream",                -- Level 71
        },
        ['Revitalize'] = {                      -- Timer 6
            "Steely Revitalize",                -- Level 69 EQM Custom
            "Iron Revitalize",                  -- Level 65 EQM Custom
            "Hardened Revitalize",              -- Level 55 EQM Custom
            "Revitalize",                       -- Level 44 EQM Custom
        },
        ['EndRegen'] = {                        -- Timer 12
            "Second Wind",                      -- Level 70
            "Fresh Wind",                       -- Level 65 EQM Custom
        },
        ['BattlecryHeal'] = {                   -- Timer 11, EQM Custom, restores HP/End for group, 8m reuse
            "Rousing Battlecry",                -- Level 68 EQM Custom
            "Invigorating Battlecry",           -- Level 63 EQM Custom
        },
    },
    ['AASets']        = {
        ['Spire'] = {
            "Fundament: Third Spire of Savagery",
            "Fundament: Second Spire of Savagery",
            "Fundament: First Spire of Savagery",
        },
        ['RageAA'] = {
            "Cascading Rage",
            "Untamed Rage",
        },
    },
    ['RotationOrder'] = {
        {
            name = 'Buffs',
            state = 1,
            steps = 1,
            targetId = function(self)
                return mq.TLO.Target.ID() == Globals.AutoTargetID and { Globals.AutoTargetID, } or { mq.TLO.Me.ID(), }
            end,
            cond = function(self, combat_state)
                return combat_state == "Combat" or (combat_state == "Downtime" and Casting.OkayToBuff())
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
            name = 'Emergency(Health)',
            state = 1,
            steps = 1,
            doFullRotation = true,
            targetId = function(self) return Targeting.CheckForAutoTargetID() end,
            cond = function(self, combat_state)
                return Targeting.HasXTHaters() and Core.AtEmergencyHP()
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
        { --Keep things from running
            name = 'Snare',
            state = 1,
            steps = 1,
            load_cond = function() return Config:GetSetting('DoSnare') end,
            targetId = function(self) return Targeting.CheckForAutoTargetID() end,
            cond = function(self, combat_state)
                return combat_state == "Combat" and not Globals.AutoTargetIsNamed and Targeting.HasXTHatersMax(Config:GetSetting('SnareCount'))
            end,
        },
        {
            name           = 'Burn(Active Discs)',
            state          = 1,
            steps          = 1,
            doFullRotation = true,
            targetId       = function(self) return Targeting.CheckForAutoTargetID() end,
            cond           = function(self, combat_state)
                return combat_state == "Combat" and Casting.BurnCheck() and Casting.NoDiscActive()
            end,
        },
        {
            name = 'Burn',
            state = 1,
            steps = 4,
            targetId = function(self) return Targeting.CheckForAutoTargetID() end,
            cond = function(self, combat_state)
                return combat_state == "Combat" and Casting.BurnCheck()
            end,
        },
        {
            name = 'DPS',
            state = 1,
            steps = 1,
            targetId = function(self) return Targeting.CheckForAutoTargetID() end,
            cond = function(self, combat_state)
                return combat_state == "Combat"
            end,
        },
    },
    ['Rotations']     = {
        ['Buffs']              = {
            {
                name = "BerAura",
                type = "Disc",
                pre_activate = function(self, discSpell)
                    if not Casting.AuraActiveByName(Casting.GetRankName(discSpell)) then mq.TLO.Me.Aura(1).Remove() end
                end,
                cond = function(self, discSpell)
                    return not Casting.AuraActiveByName(Casting.GetRankName(discSpell)) and mq.TLO.Me.PctEndurance() > 10
                end,
            },
            {
                name = "GroupCrit",
                type = "Disc",
                cond = function(self, discSpell)
                    return Casting.SelfBuffCheck(discSpell)
                end,
            },
        },
        ['Emergency(Health)']  = {
            {
                name = "Revitalize",
                type = "Disc",
            },
            {
                name = "Eternal Recovery",
                type = "AA",
            },
            {
                name = "HealingDisc",
                type = "Disc",
                load_cond = function(self) return Config:GetSetting('DoHealingDisc') end,
            },
        },
        ['Emergency(Aggro)']   = {
            {
                name = "Self Preservation",
                type = "AA",
                cond = function(self, aaName)
                    return Casting.OkayToCombatEscape()
                end,
            },
            {
                name = "Uncanny Resilience",
                type = "AA",
            },
        },
        ['Snare']              = {
            {
                name = "SnareStrike",
                type = "Disc",
                cond = function(self, discSpell, target)
                    return Casting.DetSpellCheck(discSpell) and Targeting.MobHasLowHP(target) and not Casting.SnareImmuneTarget(target)
                end,
            },
        },
        ['Burn(Active Discs)'] = {
            {
                name = "FlurryDisc",
                type = "Disc",
            },
            {
                name = "CritRageDisc",
                type = "Disc",
                load_cond = function(self) return Config:GetSetting('RageDiscChoice') == 1 end,
            },
            {
                name = "DmgModRageDisc",
                type = "Disc",
                load_cond = function(self) return Config:GetSetting('RageDiscChoice') == 2 end,
            },
            { -- goes to disc window
                name = "RageAA",
                type = "AA",
            },
            { -- goes to disc window
                name = "Savage Spirit",
                type = "AA",
            },
            {
                name = "AngerDisc",
                type = "Disc",
            },
            {
                name = "DmgModProc",
                type = "Disc",
            },
        },
        ['Burn']               = {
            -- { -- Berserk state is not supported yet: our emergency rotation and healers will undo it.
            --     name = "Bloodfury",
            --     type = "AA",
            --     cond = function(self, aaName)
            --         return not mq.TLO.Me.IsBerserk()
            --     end,
            -- },
            {
                name = "OoW_Chest",
                type = "Item",
            },
            {
                name = "Juggernaut Surge",
                type = "AA",
            },
            {
                name = "Spire",
                type = "AA",
            },
            {
                name = "Cry of Battle",
                type = "AA",
            },
            {
                name = "CryDisc",
                type = "Disc",
            },
            {
                name = "Scream",
                type = "Disc",
                cond = function(self, discSpell, target)
                    return Casting.DetSpellCheck(discSpell, target)
                end,
            },
            {
                name = "Blood Pact",
                type = "AA",
            },
            {
                name = "Vehement Rage",
                type = "AA",
            },
            {
                name = "Blinding Fury",
                type = "AA",
            },
            {
                name = "Desperation",
                type = "AA",
            },
            {
                name = "Reckless Abandon",
                type = "AA",
            },
            {
                name = "BattlecryHeal",
                type = "Disc",
                cond = function(self, discSpell, target)
                    return mq.TLO.Me.PctHPs() < Config:GetSetting('EmergencyStart') or Targeting.BigGroupHealsNeeded()
                end,
            },
        },
        ['DPS']                = {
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
                    if Config:GetSetting('UseEpic') == 1 then return false end
                    return (Config:GetSetting('UseEpic') == 3 or (Config:GetSetting('UseEpic') == 2 and Casting.BurnCheck())) and Casting.SelfBuffItemCheck(itemName)
                end,
            },
            { --TODO: Verify all of this for laz. cursory exam shows it being the same
                name = "Battle Leap",
                type = "AA",
                cond = function(self, aaName)
                    if not Config:GetSetting('DoBattleLeap') or Core.IsWarden() then return false end
                    return Casting.SelfBuffAACheck(aaName) and not Casting.IHaveBuff("Group Bestial Alignment")
                        and not mq.TLO.Me.HeadWet() --Stops Leap from launching us above the water's surface
                end,
            },
            {
                name = "Battle Stomp",
                type = "AA",
                cond = function(self, aaName)
                    return not Core.IsWarden() and Casting.SelfBuffAACheck(aaName)
                end,
            },
            {
                name = "VolleyDisc",
                type = "Disc",
            },
            {
                name = "Frenzy",
                type = "Ability",
            },
            {
                name = "Distraction Attack",
                type = "AA",
                cond = function(self, aaName, target)
                    return Casting.OkayToCombatEscape()
                end,
            },
            {
                name = "StunStrike",
                type = "Disc",
                cond = function(self, discSpell, target)
                    if not Config:GetSetting('DoStun') then return false end
                    return Targeting.TargetNotStunned() and not Globals.AutoTargetIsNamed
                end,
            },
        },
        ['GroupBuff']          = { -- Added to anchor clickies to

        },
    },
    ['Helpers']       = {
    },
    ['DefaultConfig'] = {
        ['Mode']           = {
            DisplayName = "Mode",
            Category = "Combat",
            Tooltip = "Select the Combat Mode for this Toon",
            Type = "Custom",
            RequiresLoadoutChange = true,
            Default = 1,
            Min = 1,
            Max = 1,
            FAQ = "What do the different combat modes do?",
            Answer = "Currently Berserkers only have a DPS mode. More modes may be added in the future.",
        },

        --Equipment
        ['UseEpic']        = {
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
            ConfigType = "Advanced",
        },

        -- Combat
        ['DoBattleLeap']   = {
            DisplayName = "Do Battle Leap",
            Group = "Abilities",
            Header = "Damage",
            Category = "Direct",
            Index = 101,
            Tooltip = "Use the Battle Leap AA on cooldown.",
            Default = true,
        },
        ['RageDiscChoice'] = {
            DisplayName = "Timer 3 Rage Choice:",
            Group = "Abilities",
            Header = "Buffs",
            Category = "Self",
            Index = 101,
            Tooltip = "Choose which Timer 3 rage discipline to use during burns:\n" ..
                "Crit Chance: Cleaving Rage Discipline.\n" ..
                "Dmg Mod + Min Dmg: Berserking Discipline, Blind Rage Discipline.",
            Type = "Combo",
            ComboOptions = { 'Crit Chance', 'Dmg Mod + Min Dmg', },
            Default = 1,
            Min = 1,
            Max = 2,
            RequiresLoadoutChange = true,
        },
        ['DoSnare']        = {
            DisplayName = "Do Snare",
            Group = "Abilities",
            Header = "Debuffs",
            Category = "Snare",
            Index = 101,
            Tooltip = "Snare opponents with low health.",
            RequiresLoadoutChange = true,
            Default = false,
        },
        ['SnareCount']     = {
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
        ['DoStun']         = {
            DisplayName = "Do Stun",
            Group = "Abilities",
            Header = "Debuffs",
            Category = "Stun",
            Index = 101,
            Tooltip = "Attempt to stun your opponents.",
            Default = false,
            FAQ = "Why am I using Stun discs on an immune mob?",
            Answer = "If enabled, these abilities fires blindly. You can turn it off in your Class options.",
        },
        ['DoHealingDisc']  = {
            DisplayName = "Do Healing Disc",
            Group = "Abilities",
            Header = "Utility",
            Category = "Emergency",
            Index = 101,
            Tooltip = "Use the EQM Custom 'Healing Will/Determination' Disc to heal yourself in emergencies.",
            Default = false,
            RequiresLoadoutChange = true,
            ConfigType = "Advanced",
        },
    },
}
