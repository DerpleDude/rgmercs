local mq           = require('mq')
local Casting      = require("utils.casting")
local Combat       = require("utils.combat")
local Config       = require('utils.config')
local Core         = require("utils.core")
local Globals      = require("utils.globals")
local Targeting    = require("utils.targeting")

local _ClassConfig = {
    _version          = "2.7 - EQ Might",
    _author           = "Algar, Derple",
    ['ModeChecks']    = {
        IsCuring = function() return Config:GetSetting('DoCures') end,
        IsRezing = function() return Core.GetResolvedActionMapItem('RezStaff') ~= nil and (Config:GetSetting('DoBattleRez') or not Targeting.HasXTHaters()) end,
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
            { type = "AA", name = "Purify Body",  selfOnly = true, },
        },
    },
    ['Modes']         = {
        'DPS',
    },
    ['Themes']        = {
        ['DPS'] = {
            { element = ImGuiCol.TitleBgActive,    color = { r = 0.35, g = 0.25, b = 0.15, a = 0.8, }, },
            { element = ImGuiCol.TableHeaderBg,    color = { r = 0.35, g = 0.25, b = 0.15, a = 0.8, }, },
            { element = ImGuiCol.Tab,              color = { r = 0.14, g = 0.10, b = 0.06, a = 0.8, }, },
            { element = ImGuiCol.TabSelected,      color = { r = 0.35, g = 0.25, b = 0.15, a = 0.8, }, },
            { element = ImGuiCol.TabHovered,       color = { r = 0.35, g = 0.25, b = 0.15, a = 1.0, }, },
            { element = ImGuiCol.Header,           color = { r = 0.14, g = 0.10, b = 0.06, a = 0.8, }, },
            { element = ImGuiCol.HeaderActive,     color = { r = 0.35, g = 0.25, b = 0.15, a = 0.8, }, },
            { element = ImGuiCol.HeaderHovered,    color = { r = 0.35, g = 0.25, b = 0.15, a = 1.0, }, },
            { element = ImGuiCol.FrameBgHovered,   color = { r = 0.35, g = 0.25, b = 0.15, a = 0.7, }, },
            { element = ImGuiCol.Button,           color = { r = 0.23, g = 0.16, b = 0.10, a = 0.8, }, },
            { element = ImGuiCol.ButtonActive,     color = { r = 0.35, g = 0.25, b = 0.15, a = 0.8, }, },
            { element = ImGuiCol.ButtonHovered,    color = { r = 0.35, g = 0.25, b = 0.15, a = 1.0, }, },
            { element = ImGuiCol.TextSelectedBg,   color = { r = 0.35, g = 0.25, b = 0.15, a = 0.1, }, },
            { element = ImGuiCol.FrameBg,          color = { r = 0.14, g = 0.10, b = 0.06, a = 0.8, }, },
            { element = ImGuiCol.SliderGrab,       color = { r = 0.85, g = 0.55, b = 0.15, a = 0.8, }, },
            { element = ImGuiCol.SliderGrabActive, color = { r = 0.85, g = 0.55, b = 0.15, a = 0.9, }, },
            { element = ImGuiCol.FrameBgActive,    color = { r = 0.35, g = 0.25, b = 0.15, a = 1.0, }, },
        },
    },
    ['ItemSets']      = {
        ['RezStaff'] = {
            "Legendary Fabled Staff of Forbidden Rites",
            "Fabled Staff of Forbidden Rites",
            "Legendary Staff of Forbidden Rites",
        },
        ['Epic'] = {
            "Transcended Fistwraps of Immortality",
            "Fistwraps of Celestial Discipline",
        },
    },
    ['AbilitySets']   = {
        ['MonkAura'] = {
            "Master's Aura",        -- Level 66
            "Disciple's Aura",      -- Level 55
        },
        ['Fang'] = {                -- Timer 8
            "Clawstriker's Flurry", -- Level 72
            "Dragon Fang",          -- Level 69
            "Panther Claw",         -- Level 66 EQM Custom
            "Leopard Claw",         -- Level 61
        },
        ['FistsOfWu'] = {
            "Fists of Wu",                -- Level 68
        },
        ['MeleeMit'] = {                  -- Timer 1
            "Impenetrable Discipline",    -- Level 70
            "Earthwalk Discipline",       -- Level 65
            "Stonestance Discipline",     -- Level 51
        },
        ['FistDisc'] = {                  -- Timer 3
            "Scaledfist Discipline",      -- Level 72
            "Ashenhand Discipline",       -- Level 60
            "Thunderkick Discipline",     -- Level 52
        },
        ['Heel'] = {                      -- Timer 5
            "Heel of Kanji",              -- Level 70
        },
        ['Focus'] = {                     -- Timer 10
            "Last Mile Focus Discipline", -- Level 69 EQM Custom
            "Speed Focus Discipline",     -- Level 63
        },
        ['Palm'] = {                      -- Timer 2
            "Hundred Fists Discipline",   -- Level 57
            "Innerflame Discipline",      -- Level 56
        },
        ['DmgModPalm'] = {                -- Timer 2
            "Crystalpalm Discipline",     -- Level 72
        },
        -- ['ResistantDisc'] = { -- Timer 4
        --     "Dreamwalk Discipline", -- Level 66
        --     "Resistant Discipline", -- Level 30
        -- },
        ['HealingDisc'] = {                     -- Timer 4, EQM Custom, 2m duration, 5m reuse, hp regen
            "Lifebloom Will Discipline",        -- Level 70 EQM Custom
            "Rejuvenating Will Discipline",     -- Level 68 EQM Custom
            "Healing Determination Discipline", -- Level 66 EQM Custom
            "Healing Will Discipline",          -- Level 59
        },
        ['EndRegen'] = {                        -- Timer 12
            "Second Wind",                      -- Level 70
            "Fresh Wind",                       -- Level 65 EQM Custom
        },
    },
    ['AASets']        = {
        ['Spire'] = {
            "Fundament: Third Spire of the Sensei",
            "Fundament: Second Spire of the Sensei",
            "Fundament: First Spire of the Sensei",
        },
    },
    ['Helpers']       = {
    },
    ['RotationOrder'] = {
        {
            name = 'Downtime',
            targetId = function(self) return { mq.TLO.Me.ID(), } end,
            cond = function(self, combat_state)
                return combat_state == "Downtime" and Casting.OkayToBuff() and Casting.AmIBuffable()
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
                return not mq.TLO.Me.Feigning() and Targeting.IHaveAggro(100) and (Core.AtEmergencyHP() or Globals.AutoTargetIsNamed)
            end,
        },
        {
            name = 'Burn',
            state = 1,
            steps = 4,
            targetId = function(self) return Targeting.CheckForAutoTargetID() end,
            cond = function(self, combat_state)
                return combat_state == "Combat" and Casting.BurnCheck() and not mq.TLO.Me.Feigning()
            end,
        },
        {
            name = 'BurnDisc',
            state = 1,
            steps = 1,
            doFullRotation = true,
            targetId = function(self) return Targeting.CheckForAutoTargetID() end,
            cond = function(self, combat_state)
                return combat_state == "Combat" and Casting.BurnCheck() and Casting.NoDiscActive()
            end,
        },
        {
            name = 'CombatBuff',
            state = 1,
            steps = 1,
            targetId = function(self) return Targeting.CheckForAutoTargetID() end,
            cond = function(self, combat_state)
                return combat_state == "Combat" and not mq.TLO.Me.Feigning()
            end,
        },
        {
            name = 'DPS',
            state = 1,
            steps = 1,
            targetId = function(self) return Targeting.CheckForAutoTargetID() end,
            cond = function(self, combat_state)
                return combat_state == "Combat" and not mq.TLO.Me.Feigning()
            end,
        },
    },
    ['Rotations']     = {
        ['Downtime']          = {
            {
                name = "MonkAura",
                type = "Disc",
                active_cond = function(self, discSpell)
                    return Casting.AuraActiveByName(Casting.GetRankName(discSpell))
                end,
                pre_activate = function(self, discSpell)
                    if not Casting.AuraActiveByName(Casting.GetRankName(discSpell)) then mq.TLO.Me.Aura(1).Remove() end
                end,
                cond = function(self, discSpell)
                    return not Casting.AuraActiveByName(Casting.GetRankName(discSpell))
                end,
            },
        },
        ['Emergency(Health)'] = {
            {
                name = "Mend",
                type = "Ability",
            },
            {
                name = "Epic",
                type = "Item",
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
        ['Emergency(Aggro)']  = {
            {
                name = "Imitate Death",
                type = "AA",
                mustWait = true,
                load_cond = function(self) return Config:GetSetting('AggroFeign') end,
                cond = function(self, aaName, target)
                    return Casting.OkayToCombatEscape()
                end,
            },
            {
                name = "MeleeMit",
                type = "Disc",
                cond = function(self, discName)
                    return Core.AtCriticalHP()
                end,
            },
            {
                name = "Feign Death",
                type = "Ability",
                load_cond = function(self) return Config:GetSetting('AggroFeign') end,
                cond = function(self, abilityName)
                    return Casting.OkayToCombatEscape()
                end,
            },
        },
        ['Burn']              = {
            { -- Use the selected spire, fall back to the AA set if we don't have it.
                name_func = function(self)
                    local chosen = "Fundament: " .. Globals.Constants.SpireChoices[Config:GetSetting('SpireChoice')] .. " Spire of the Sensei"
                    return Casting.CanUseAA(chosen) and chosen or "Spire"
                end,
                type = "AA",
                load_cond = function() return Config:GetSetting('SpireChoice') ~= 4 end,
            },
            {
                name = "Infusion of Thunder",
                type = "AA",
            },
            {
                name = "Zan Fi's Whistle",
                type = "AA",
                cond = function(self, aaName)
                    return Casting.SelfBuffAACheck(aaName)
                end,
            },
            {
                name = "Destructive Force",
                type = "AA",
                cond = function(self, aaName)
                    if not Config:GetSetting("DoAEDamage") then return false end
                    return Combat.AETargetCheck()
                end,
            },
            {
                name = "Five Point Palm",
                type = "AA",
                load_cond = function(self) return Config:GetSetting('DoFivePointPalm') end,
                cond = function(self, aaName, target)
                    return Targeting.GetTargetPctHPs(target) < 90 and Core.GetMainAssistPctHPs() > 80 and mq.TLO.Me.PctHPs() > 80
                end,
            },
        },
        ['BurnDisc']          = {
            {
                name = "Heel",
                type = "Disc",
            },
            {
                name = "Palm",
                type = "Disc",
                load_cond = function(self) return Config:GetSetting('PalmChoice') == 1 end,
            },
            {
                name = "DmgModPalm",
                type = "Disc",
                load_cond = function(self) return Config:GetSetting('PalmChoice') == 2 end,
            },
            {
                name = "FistDisc",
                type = "Disc",
            },
            {
                name = "Focus",
                type = "Disc",
            },
        },
        ['CombatBuff']        = {
            {
                name = "EndRegen",
                type = "Disc",
                cond = function(self, discSpell)
                    return mq.TLO.Me.PctEndurance() < 15
                end,
            },
            {
                name = "FistsOfWu",
                type = "Disc",
                cond = function(self, discSpell)
                    return Casting.SelfBuffCheck(discSpell)
                end,
            },
        },
        ['DPS']               = {
            {
                name = "Eye Gouge",
                type = "AA",
                cond = function(self, aaName, target)
                    return Casting.DetAACheck(aaName, target)
                end,
            },
            {
                name = "Fang",
                type = "Disc",
            },
            {
                name = "Tiger Claw",
                type = "Ability",
            },
            {
                name = "Flying Kick",
                type = "Ability",
            },
        },
        ['GroupBuff']         = { -- Added to anchor clickies to

        },
    },
    ['PullAbilities'] = {
        {
            id = 'Grappling Strike',
            Type = "AA",
            DisplayName = 'Grappling Strike',
            AbilityName = 'Grappling Strike',
            AbilityRange = 50,
            cond = function(self)
                return Casting.CanUseAA('Grappling Strike')
            end,
        },
        {
            id = 'Distant Strike',
            Type = "AA",
            DisplayName = 'Distant Strike',
            AbilityName = 'Distant Strike',
            AbilityRange = 300,
            cond = function(self)
                return Casting.CanUseAA('Distant Strike')
            end,
        },
    },
    ['DefaultConfig'] = {
        ['Mode']            = {
            DisplayName = "Mode",
            Category = "Combat",
            Tooltip = "Select the Combat Mode for this Toon",
            Type = "Custom",
            RequiresLoadoutChange = true,
            Default = 1,
            Min = 1,
            Max = 1,
            FAQ = "What do the different Modes Do?",
            Answer = "Currently there is only DPS mode for Monks, more modes may be added in the future.",
        },
        ['DoFivePointPalm'] = {
            DisplayName = "Do Five Point Palm",
            Group = "Abilities",
            Header = "Buffs",
            Category = "Self",
            Index = 101,
            Tooltip = "Use your Five Point Palm proc AA (slowly drains your life but adds a heavy proc effect).",
            Default = true,
            RequiresLoadoutChange = true,
        },
        ['SpireChoice']     = {
            DisplayName = "Spire Choice:",
            Group = "Abilities",
            Header = "Buffs",
            Category = "Self",
            Index = 102,
            Tooltip = "Choose which Fundament you would like to use during burns:\n" ..
                "First Spire: Weapon Proc Rate Buff and Guard to Self.\n" ..
                "Second Spire: Skill Damage Buff to Self.\n" ..
                "Third Spire: Evasion and Attack Buff to Self when attacked.",
            Type = "Combo",
            ComboOptions = Globals.Constants.SpireChoices,
            RequiresLoadoutChange = true,
            Default = 2,
            Min = 1,
            Max = #Globals.Constants.SpireChoices,
        },
        ['PalmChoice']      = {
            DisplayName = "Timer 2 Palm Choice:",
            Group = "Abilities",
            Header = "Buffs",
            Category = "Self",
            Index = 103,
            Tooltip = "Choose which Timer 2 discipline to use during burns:\n" ..
                "Attack Speed: Hundred Fists Discipline, Innerflame Discipline.\n" ..
                "Dmg Mod + Min Dmg: Crystalpalm Discipline.",
            Type = "Combo",
            ComboOptions = { 'Attack Speed', 'Dmg Mod + Min Dmg', },
            Default = 1,
            Min = 1,
            Max = 2,
            RequiresLoadoutChange = true,
        },
        ['AggroFeign']      = {
            DisplayName = "Emergency Feign",
            Group = "Abilities",
            Header = "Utility",
            Category = "Emergency",
            Index = 101,
            Tooltip = "Use your Feign AA when you have aggro at low health or aggro on a mob detected as a 'named' by RGMercs (see Spawns tab)..",
            Default = true,
            RequiresLoadoutChange = true,
        },
        ['DoHealingDisc']   = {
            DisplayName = "Do Healing Disc",
            Group = "Abilities",
            Header = "Utility",
            Category = "Emergency",
            Index = 102,
            Tooltip = "Use the EQM Custom 'Healing Will/Determination' Disc to heal yourself in emergencies.",
            Default = false,
            RequiresLoadoutChange = true,
            ConfigType = "Advanced",
        },
    },
}

return _ClassConfig
