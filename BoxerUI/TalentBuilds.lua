-- Ready-made talent builds by spec for the talent planner.
-- Data: Talents Forever, https://talentsforever.com (CC BY 4.0), taken 2026-12-23. Its raid builds, and its most used
-- levelling orders for solo play (where an order stops early, the raid build of that spec finishes it).
-- C|class   N|talent names   R|spec|raid and dungeon build   S|spec|solo levelling, in order     (talent number:points)
local ADDON, ns = ...
local B = ns.B
B.TALENT_CREDIT = "Builds: talentsforever.com (CC BY 4.0)"

local DATA = [==[
C|WARRIOR
N|Improved Heroic Strike;Deflection;Improved Rend;Improved Charge;Improved Tactical Mastery;Improved Overpower;Anger Management;Deep Wounds;Spearing Strike;Two-Handed Weapon Specialization;Impale;Bloodthrill;Sweeping Strikes;Weaponmaster;Improved Slam;Improved Hamstring;Mortal Strike;Booming Voice;Cruelty;Lingering Rage;Unbridled Wrath;Furious Precision;Piercing Howl;Blood Craze;Enrage;Dual Wield Specialization;Reckless Swings;Improved Execute;Improved Berserker Rage;Death Wish;Gore Drinker;Improved Intercept;Improved Whirlwind;Flurry;Bloodthirst;Improved Bloodrage;Shield Specialization;Iron Will;Anticipation;Improved Revenge;Improved Thunder Clap;Last Stand;Master of Defense;Improved Disarm;Defiance;Improved Sunder Armor;Vanguard;Improved Shield Bash;Improved Shield Wall;Concussion Blow;Focused Rage;Bastion;Shield Slam
R|Fury|19:5 21:5 22:3 25:4 26:5 27:1 28:2 29:2 30:1 33:2 34:3 35:1 1:3 3:3 5:3 6:2 7:1 8:3 11:2
R|Protection|37:5 39:5 40:3 42:1 43:2 45:3 47:1 49:2 50:1 51:3 52:5 53:1 19:5 21:5 25:5 2:4
R|Arms|1:3 3:3 5:3 6:2 7:1 8:3 9:1 10:3 11:2 12:2 13:1 14:5 15:2 17:1 19:5 20:1 21:5 25:5 27:1 28:2
S|Protection|37:5 40:3 41:3 36:2 43:2 45:3 42:1 47:1 50:1 51:3 49:1 52:5 39:5 49:1 53:1 19:5 21:5 25:4
S|Fury|19:5 21:5 22:3 24:2 26:5 25:4 27:1 28:2 29:2 30:1 33:2 34:3 35:1 1:3 3:3 5:3 6:2 7:1 8:3
S|Arms|3:3 2:2 5:3 6:2 2:1 8:3 7:1 11:2 10:3 13:1 14:5 12:2 15:2 1:3 9:1 17:1 19:5 20:1 21:5 25:5
C|PALADIN
N|Spiritual Focus;Divine Strength;Healing Light;Reverence;Improved Seals;Purifying Power;Divine Favor;Illumination;Holy Conduit;Divine Precision;Infusion of Light;Oath of Light;Consecrated Ground;Holy Shock;Boundless Light;Holy Power;Light's Vigil;Divine Intellect;Redoubt;Precision;Guardian's Favor;Sacred Duty;Templar's Bulwark;Improved Hammer of Justice;Shield Specialization;Toughness;Swift Judgement;Improved Righteous Fury;Anticipation;Stoicism;Holy Shield;Reckoning;Iron Creed;Shieldsworn;Deflection;Benediction;Improved Judgement;Conviction;Sanctified Judgement;Vindication;Unyielding Faith;Seal of Command;Pursuit of Justice;Eye for an Eye;Sacred Arbiter;Two-Handed Weapon Specialization;Turn Evil;Repentance;Vengeance;Champion of the Light;Unsealed Wrath
R|Protection|19:5 20:3 22:2 23:1 25:2 26:3 27:1 28:3 29:5 31:1 32:5 33:3 34:1 35:5 37:2 38:3 39:3 43:2 45:1
R|Retribution|36:5 37:2 38:3 39:3 41:1 42:1 43:2 45:1 46:3 48:1 49:3 50:5 51:1 2:5 5:5 9:2 18:5 20:3
R|Holy|1:5 3:3 4:2 6:2 7:1 8:5 10:2 11:2 12:1 14:1 15:2 16:5 17:1 18:5 20:1 21:2 22:2 23:1 36:5 38:3
S|Retribution|36:5 37:2 38:3 39:3 42:1 43:2 46:3 45:1 49:3 48:1 40:1 50:5 2:5 51:1 5:4 18:5 5:1 20:3 9:2
S|Protection|19:5 20:3 22:2 25:2 23:1 26:2 28:3 27:1 29:2 31:1 32:5 33:3 35:5 34:1 37:2 38:2 26:1 29:3 38:1 39:3 43:2 45:1
S|Holy|1:5 4:2 3:3 8:5 7:1 11:2 12:1 10:2 14:1 15:2 6:1 16:5 18:5 17:1 36:4 6:1 36:1 21:2 38:3 22:2 20:1 23:1
C|HUNTER
N|Deadly Aspects;Endurance Training;Focused Fire;Improved Aspect of the Monkey;Improved Revive Pet;Pathfinding;Bestial Swiftness;Unleashed Fury;Improved Mend Pet;Ferocity;Summon Hawk;Spirit Bond;Intimidation;Bestial Discipline;Frenzy;Bestial Wrath;Hawk Eye;Improved Concussive Shot;Lethal Attacks;Improved Stings;Efficiency;Careful Aim;Rapid Killing;Improved Arcane Shot;Lone Wolf;Trueshot Aura;Mortal Shots;Rapid Recuperation;Barrage;Scatter Shot;Ranged Weapon Specialization;Sniper Shot;Improved Tracking;Deflection;Entrapment;Savage Strikes;Survivalist;Improved Wing Clip;Clever Traps;Surefooted;Deterrence;Survival Tactics;Predator's Edge;Counterattack;Resourcefulness;Expose Prey;Survivalist's Discipline;Strider Kick;Lightning Reflexes;Lacerating Strikes
R|Survival|33:5 36:2 37:3 39:2 40:3 43:5 45:2 46:2 47:1 49:5 50:1 19:5 20:3 22:5 24:1 25:1 26:1 27:4
R|Marksmanship|19:5 20:3 21:5 22:5 23:2 24:5 26:1 27:5 28:2 31:5 32:1 1:5 3:2 33:5
R|Beast Mastery|1:5 2:1 3:2 5:2 7:1 8:5 10:5 11:1 13:1 14:2 15:5 16:1 19:5 20:3 22:5 23:2 26:1 27:4
S|Survival|33:5 36:2 37:3 40:3 39:2 43:5 46:2 48:1 45:2 49:5 19:5 50:1 22:4 47:2 42:2 1:5 22:1 25:1
S|Marksmanship|19:5 22:5 17:3 23:2 26:1 27:4 20:3 21:5 24:5 27:1 28:2 31:5 32:1 1:5 3:2 33:2
S|Beast Mastery|1:5 3:2 5:2 2:1 8:5 7:1 10:5 11:1 13:1 14:2 15:5 16:1 19:5 22:5 20:3 23:2 27:4 26:1
C|ROGUE
N|Improved Gouge;Remorseless Attacks;Malice;Ruthlessness;Improved Expose Armor;Improved Slice and Dice;Vigor;Blood Splatter;Lethality;Vile Poisons;Cold Blood;Improved Poisons;Relentless Strikes;Venom;Improved Kidney Shot;Seal Fate;Mutilate;Coup de Grace;Efficient Strikes;Lightning Reflexes;Puncturing Wounds;Deflection;Precision;Improved Sprint;Endurance;Riposte;Composure;Improved Kick;Flawless Execution;Weapon Expertise;Aggression;Dual Wield Specialization;Blade Flurry;Hack and Slash;Flash of Steel;Adrenaline Rush;Setup;Master of Deception;Opportunity;Dirty Deeds;Camouflage;Improved Ambush;Dirty Tricks;Initiative;Premeditation;Serrated Blades;Elusiveness;Ghostly Strike;Quick Getaway;Heightened Senses;Preparation;Hemorrhage;Boot Knife;Death Mark
R|Subtlety|39:5 40:2 41:3 42:3 44:3 45:1 46:3 47:2 48:1 51:1 52:1 53:5 54:1 3:5 4:3 6:3 8:1 18:3 19:2 23:3
R|Combat|18:3 19:2 20:1 23:3 24:2 25:2 27:2 29:1 30:2 31:3 32:2 33:1 34:5 35:5 36:1 3:5 4:3 6:3 7:2 9:2 11:1
R|Assassination|3:5 4:3 6:3 7:1 8:1 9:2 10:3 11:1 12:2 13:5 14:1 16:3 17:1 18:3 19:2 21:3 23:3 25:2 27:2 29:1 31:3 39:1
S|Subtlety|39:5 42:3 40:2 46:3 44:3 45:1 48:1 47:2 41:3 52:1 51:1 53:5 54:1 3:5 4:3 6:3 8:1 18:3 19:2 23:3
S|Combat|19:2 18:3 22:3 23:3 26:1 27:2 25:2 29:1 31:3 33:1 32:2 34:2 35:5 20:1 24:2 30:2 34:3 36:1 3:5 4:3 6:3 7:1
S|Assassination|3:5 4:3 6:3 7:2 9:2 10:5 11:1 13:5 14:1 16:3 8:1 12:2 17:1 18:3 19:2 21:3 23:3 25:2 27:2 29:1 31:1
C|PRIEST
N|Power in Light;Wand Specialization;Twin Disciplines;Silent Resolve;Holy Precision;Mental Strength;Martyrdom;Mental Agility;Inner Focus;Improved Power Word: Shield;Meditation;Improved Inner Fire;Improved Mana Burn;Soul Warding;Penance;Renewed Hope;Divine Aegis;Power Infusion;Twilight Focus;Improved Renew;Holy Specialization;Spell Warding;Divine Fury;Holy Nova;Blessed Recovery;Inspiration;Holy Reach;Improved Healing;Searing Light;Holy Binding;Litany of Light;Spirit of Redemption;Spiritual Guidance;Spiritual Healing;Prayer of Mending;Shadow Focus;Blackout;Spirit Tap;Improved Mind Blast;Improved Shadow Word: Pain;Shadow Reach;Improved Psychic Scream;Mind Flay;Improved Mind Flay;Dark Inspiration;Vampiric Embrace;Shadow Weaving;Silence;Devouring Contagion;Early Demise;Darkness;Shadowform
R|Shadow|36:5 39:5 40:2 43:1 44:2 45:5 46:1 47:3 49:2 50:2 51:5 52:1 3:5 4:3 6:5 9:1 11:3
R|Discipline|3:5 6:5 8:3 9:1 10:3 11:3 14:1 15:1 16:5 17:3 18:1 20:3 21:5 23:5 24:1 26:3 28:3
R|Holy|20:3 21:5 23:5 24:1 26:3 28:3 30:1 31:2 32:1 33:5 34:3 35:1 3:5 6:5 9:1 10:3 11:3 14:1
S|Discipline|3:5 6:5 10:3 11:3 9:1 14:1 8:3 16:5 15:1 17:3 18:1 21:5 23:5 20:3 26:3 28:3 24:1
S|Shadow|37:5 40:2 41:2 36:2 42:2 43:1 44:2 46:1 47:3 36:2 49:2 48:1 51:5 19:3 52:1 3:5 4:3 7:2 9:1 10:3 8:1 12:2
S|Holy|21:5 23:5 20:3 26:3 24:1 28:3 33:5 32:1 34:3 31:1 30:1 31:1 35:1 3:5 6:5 9:1 10:3 11:3 14:1
C|SHAMAN
N|Convection;Concussion;Elemental Devastation;Reverberation;Elemental Alacrity;Call of Flame;Elemental Focus;Elemental Warding;Trial by Fire;Eye of the Storm;Earthbound;Elemental Reach;Call of Thunder;Lightning Overload;Elemental Fury;Lightning Mastery;Earth's Grasp;Thundering Strikes;Ancestral Knowledge;Guardian Totems;Mental Dexterity;Improved Lightning Shield;Elemental Weapons;Shamanistic Focus;Anticipation;Toughness;Flurry;Stormstrike;Improved Ghost Wolf;Spirit Weapons;Mental Quickness;Improved Stormstrike;Maelstrom Weapon;Rage of the Farseer;Improved Healing Wave;Tidal Focus;Mindfulness;Natural Grace;Totemic Focus;Improved Reincarnation;Ancestral Healing;Healing Focus;Water Shield;Tidal Mastery;Restorative Totems;Mana Tide Totem;Healing Way;Nature's Swiftness;Purification;Riptide
R|Enhancement|18:5 19:3 21:3 23:3 24:1 27:5 28:1 30:1 31:2 32:2 33:5 34:1 2:5 3:3 4:3 6:3 7:1 9:2 36:2
R|Elemental|1:5 2:5 5:3 6:3 7:1 9:2 10:3 13:1 14:3 15:5 16:1 18:5 19:5 24:1 36:5 37:3
R|Restoration|35:5 36:5 37:3 41:3 42:3 43:1 44:5 45:5 46:1 47:3 48:1 49:5 50:1 18:5 19:5
S|Enhancement|18:5 21:3 19:3 24:1 23:3 28:1 27:5 32:2 31:2 33:5 30:1 2:5 34:1 3:3 19:2 36:5 6:3 7:1
S|Restoration|35:5 37:3 36:5 43:1 41:3 42:3 44:5 46:1 47:3 48:1 45:5 49:5 19:5 50:1 18:5
S|Elemental|1:5 2:5 5:3 6:3 7:1 10:3 14:3 13:1 12:1 15:5 12:1 16:1 18:5 36:3 19:5 36:2 37:3 24:1
C|MAGE
N|Wand Specialization;Improved Channeling;Arcane Resilience;Arcane Subtlety;Magic Absorption;Arcane Concentration;Missile Barrage;Arcane Geometry;Arcane Impact;Arcane Blast;Arcane Shielding;Improved Counterspell;Arcane Meditation;Arcane Wrath;Presence of Mind;Arcane Mind;Arcane Instability;Arcane Power;Incineration;Accelerant;Ignite;Flame Throwing;Impact;Burning Soul;Improved Flamestrike;Pyroblast;Improved Fire Blast;Improved Scorch;Improved Fire Ward;Heating Up;Master of Elements;Critical Mass;Blast Wave;Fire Power;Combustion;Frost Warding;Improved Frostbolt;Precision;Ice Shards;Frostbite;Improved Frost Nova;Permafrost;Frost Channeling;Improved Blizzard;Ice Lance;Arctic Reach;Ice Block;Shatter;Improved Cone of Cold;Cold Snap;Fingers of Frost;Winter's Chill;Ice Barrier
R|Frost|37:5 38:3 39:5 44:1 45:1 46:2 47:1 48:3 49:3 50:1 51:2 52:5 53:1 1:2 3:3 4:2 5:2 6:5 8:1 13:3
R|Arcane|2:5 4:2 6:5 7:2 9:3 10:1 13:3 14:1 15:1 16:5 17:3 18:1 19:5 20:2 21:5 26:1 27:2 30:1 38:3
R|Fire|19:5 20:5 21:5 26:1 27:2 28:3 30:1 31:3 32:3 34:3 35:1 2:5 4:2 6:5 7:2 10:1 13:1 38:3
S|Frost|37:5 39:5 40:3 41:2 45:1 48:3 47:1 46:2 51:2 50:1 52:5 38:3 44:1 49:3 53:1 1:2 3:3 4:2 5:2 6:4
S|Arcane|2:5 6:5 7:2 10:1 9:3 13:3 14:1 16:5 15:1 17:3 4:2 38:3 19:5 18:1 8:2 5:2 20:5 11:2
S|Fire|20:5 21:5 24:3 22:1 26:1 28:3 30:1 31:3 32:3 34:3 38:2 36:2 38:1 39:5 40:2 19:5 27:2 35:1 2:3
C|WARLOCK
N|Improved Life Tap;Suppression;Improved Corruption;Grim Reach;Soul Harvest;Improved Drains;Improved Bane of Agony;Fel Concentration;Amplify Curse;Pandemic;Malevolence;Nightfall;Curse of Exhaustion;Siphon Life;Soul Siphon;Shadow Mastery;Wrack;Improved Health Funnel;Improved Imp;Demonic Embrace;Unholy Power;Demonic Aegis;Improved Voidwalker;Fel Vitality;Demonic Energies;Improved Sayaad;Demonic Sacrifice;Master Summoner;Decimation;Fel Domination;Demonic Brand;Improved Felhunter;Soul Link;Demonic Knowledge;Master Demonologist;Demonic Pact;Destructive Reach;Improved Shadow Bolt;Bane;Molten Skin;Cataclysm;Aftermath;Ruin;Shadowburn;Intensity;Agonizing Flames;Conflagrate;Pyroclasm;Bane of Havoc;Fire and Brimstone;Shadow and Flame;Incinerate
R|Demonology|19:3 21:5 24:3 25:2 27:1 28:2 29:2 31:3 33:1 34:3 35:5 36:1 39:5 42:5 43:5 46:3 2:1 3:1
R|Affliction|1:2 2:5 3:5 7:2 9:1 10:3 11:5 12:2 14:1 15:3 16:5 17:1 20:5 22:2 24:3 27:1 38:5
R|Destruction|39:5 41:3 42:5 43:5 44:1 46:3 47:1 49:1 50:3 51:5 52:1 1:2 2:5 3:5 7:2 9:1 10:3
S|Demonology|21:5 25:2 24:3 26:3 28:2 27:1 31:3 30:1 33:1 34:3 20:1 35:5 3:5 36:1 2:5 10:3 7:2 11:5
S|Affliction|3:5 2:5 6:3 7:2 10:3 11:5 12:2 14:1 15:3 16:5 20:5 22:1 17:1 22:1 24:3 38:5 27:1
S|Destruction|39:5 42:5 43:5 44:1 47:1 46:3 50:3 49:1 37:1 51:5 52:1 20:5 24:3 22:1 37:1 2:5 41:3 22:1 27:1
C|DRUID
N|Starlight Wrath;Genesis;Moonglow;Moon and Stars;Nature's Majesty;Nature's Reach;Improved Entangling Roots;Nature's Splendor;Insect Swarm;Vengeance;Improved Starfire;Overgrowth;Nature's Grace;Eclipse;Dreamstate;Moonkin Form;Ferocity;Furor;Feral Swiftness;Feral Instinct;Brutal Impact;Thick Hide;Shredding Attacks;Savage Fury;Feral Charge;Sharpened Claws;Predatory Strikes;Lacerate;Predatory Discipline;Blood Frenzy;Leader of the Pack;Natural Instinct;Rend and Tear;Natural Reaction;Primal Bite;Shifting Power;Nature's Focus;Heart of the Wild;Naturalist;Reflection;Natural Shapeshifter;Subtlety;Gift of Nature;Bloom;Tranquil Spirit;Improved Rejuvenation;Swiftmend;Nature's Swiftness;Living Spirit;Improved Tranquility;Improved Regrowth;Wild Growth
R|Feral (cat)|17:5 18:5 23:3 24:2 26:2 27:3 29:1 30:2 31:1 32:2 33:5 36:1 38:5 39:5 2:5 5:2 6:2
R|Feral (bear)|17:5 19:2 20:3 22:3 24:2 25:1 26:2 27:3 28:1 29:1 31:1 32:2 33:4 35:1 36:1 38:5 39:5 2:5 5:2 6:2
R|Balance|1:5 2:5 3:3 4:2 5:2 6:2 8:1 9:1 10:5 11:2 13:1 14:3 15:5 16:1 38:5 39:5 40:3
R|Restoration|37:5 38:5 39:5 40:3 43:5 44:1 46:3 47:1 48:1 49:3 50:2 51:5 52:1 2:5 3:3 5:2 8:1
S|Feral|17:5 20:3 19:2 24:2 26:2 25:1 30:2 27:3 28:1 29:1 31:1 32:2 33:5 35:1 36:1 38:5 39:3 2:5 39:2 5:2 6:2
S|Balance|1:5 3:3 4:2 5:2 6:2 8:1 9:1 10:5 13:1 14:3 11:5 16:1 37:5 39:5 40:3 42:2 2:5
S|Restoration|37:5 39:5 40:3 43:5 46:3 47:1 49:3 48:1 51:4 38:5 51:1 52:1 2:3 44:1 2:2 5:2 50:2 6:2 3:1 8:1
]==]

-- the builds for a class: { { spec, solo, steps = { { talent name, points }, ... } }, ... }
function B.TalentBuilds(class)
    local out, names, on = {}, {}, false
    for line in DATA:gmatch("[^\r\n]+") do
        local kind, a, b = line:match("^(%u)|([^|]*)|?(.*)$")
        if kind == "C" then on = a == class
        elseif on and kind == "N" then
            for name in a:gmatch("[^;]+") do names[#names + 1] = name end
        elseif on and (kind == "R" or kind == "S") then
            local steps = {}
            for i, n in b:gmatch("(%d+):(%d+)") do steps[#steps + 1] = { names[tonumber(i)], tonumber(n) } end
            out[#out + 1] = { spec = a, solo = kind == "S", steps = steps }
        end
    end
    return out
end
