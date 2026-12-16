-- v6.4 : plus aucune table globale : les modules de PokeFly vivent dans l'espace prive de l'addon (local _, ns = ...)
local _PF_ADDON, _PF_NS = ...
if type(_PF_NS) ~= "table" then _PF_NS = {} end
local PokeFlyRoster = _PF_NS.Roster
-- Roster.lua : 251 Pokemon (generations 1 et 2), genere depuis PokeAPI (types / attaques gen. 1)
-- Ne contient que des tables litterales.
PokeFlyRoster = {
  { file = "bulbizarre", name = "Bulbizarre", types = { "Grass", "Poison" }, hp = 45, atk = 65,
    moves = { { name = "Tranch’Herbe", type = "Grass", power = 55 }, { name = "Fouet Lianes", type = "Grass", power = 45 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Poudre Dodo", type = "Grass", power = 0, status = "slp", chance = 75 } } }, -- 001
  { file = "herbizarre", name = "Herbizarre", types = { "Grass", "Poison" }, hp = 60, atk = 80,
    moves = { { name = "Tranch’Herbe", type = "Grass", power = 55 }, { name = "Fouet Lianes", type = "Grass", power = 45 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Poudre Dodo", type = "Grass", power = 0, status = "slp", chance = 75 } } }, -- 002
  { file = "florizarre", name = "Florizarre", types = { "Grass", "Poison" }, hp = 80, atk = 100,
    moves = { { name = "Tranch’Herbe", type = "Grass", power = 55 }, { name = "Fouet Lianes", type = "Grass", power = 45 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Poudre Dodo", type = "Grass", power = 0, status = "slp", chance = 75 } } }, -- 003
  { file = "salameche", name = "Salamèche", types = { "Fire" }, hp = 39, atk = 60,
    moves = { { name = "Lance-Flammes", type = "Fire", power = 95, status = "brn", chance = 10 }, { name = "Déflagration", type = "Fire", power = 110, status = "brn", chance = 10 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 004
  { file = "reptincel", name = "Reptincel", types = { "Fire" }, hp = 58, atk = 80,
    moves = { { name = "Lance-Flammes", type = "Fire", power = 95, status = "brn", chance = 10 }, { name = "Déflagration", type = "Fire", power = 110, status = "brn", chance = 10 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 005
  { file = "dracaufeu", name = "Dracaufeu", types = { "Fire", "Flying" }, hp = 78, atk = 109,
    moves = { { name = "Lance-Flammes", type = "Fire", power = 95, status = "brn", chance = 10 }, { name = "Vol", type = "Flying", power = 70 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 006
  { file = "carapuce", name = "Carapuce", types = { "Water" }, hp = 44, atk = 50,
    moves = { { name = "Hydrocanon", type = "Water", power = 120 }, { name = "Surf", type = "Water", power = 95 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 007
  { file = "carabaffe", name = "Carabaffe", types = { "Water" }, hp = 59, atk = 65,
    moves = { { name = "Hydrocanon", type = "Water", power = 120 }, { name = "Surf", type = "Water", power = 95 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 008
  { file = "tortank", name = "Tortank", types = { "Water" }, hp = 79, atk = 85,
    moves = { { name = "Hydrocanon", type = "Water", power = 120 }, { name = "Surf", type = "Water", power = 95 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 009
  { file = "chenipan", name = "Chenipan", types = { "Bug" }, hp = 45, atk = 30,
    moves = { { name = "Charge", type = "Normal", power = 35 }, { name = "Plaquage", type = "Normal", power = 85 }, { name = "Morsure", type = "Normal", power = 60 }, { name = "Vive-Attaque", type = "Normal", power = 40 } } }, -- 010
  { file = "chrysacier", name = "Chrysacier", types = { "Bug" }, hp = 50, atk = 25,
    moves = { { name = "Charge", type = "Normal", power = 35 }, { name = "Plaquage", type = "Normal", power = 85 }, { name = "Morsure", type = "Normal", power = 60 }, { name = "Vive-Attaque", type = "Normal", power = 40 } } }, -- 011
  { file = "papilusion", name = "Papilusion", types = { "Bug", "Flying" }, hp = 60, atk = 90,
    moves = { { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Rafale Psy", type = "Psychic", power = 65 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Poudre Dodo", type = "Grass", power = 0, status = "slp", chance = 75 } } }, -- 012
  { file = "aspicot", name = "Aspicot", types = { "Bug", "Poison" }, hp = 40, atk = 35,
    moves = { { name = "Dard-Venin", type = "Poison", power = 35, status = "psn", chance = 30 }, { name = "Charge", type = "Normal", power = 35 }, { name = "Plaquage", type = "Normal", power = 85 }, { name = "Morsure", type = "Normal", power = 60 } } }, -- 013
  { file = "coconfort", name = "Coconfort", types = { "Bug", "Poison" }, hp = 45, atk = 25,
    moves = { { name = "Charge", type = "Normal", power = 35 }, { name = "Plaquage", type = "Normal", power = 85 }, { name = "Morsure", type = "Normal", power = 60 }, { name = "Vive-Attaque", type = "Normal", power = 40 } } }, -- 014
  { file = "dardargnan", name = "Dardargnan", types = { "Bug", "Poison" }, hp = 65, atk = 90,
    moves = { { name = "Double Dard", type = "Bug", power = 35, status = "psn", chance = 20 }, { name = "Dard-Nuée", type = "Bug", power = 35 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Méga-Sangsue", type = "Grass", power = 40 } } }, -- 015
  { file = "roucool", name = "Roucool", types = { "Normal", "Flying" }, hp = 40, atk = 45,
    moves = { { name = "Vol", type = "Flying", power = 70 }, { name = "Cru-Ailes", type = "Flying", power = 35 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 016
  { file = "roucoups", name = "Roucoups", types = { "Normal", "Flying" }, hp = 63, atk = 60,
    moves = { { name = "Vol", type = "Flying", power = 70 }, { name = "Cru-Ailes", type = "Flying", power = 35 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 017
  { file = "roucarnage", name = "Roucarnage", types = { "Normal", "Flying" }, hp = 83, atk = 80,
    moves = { { name = "Vol", type = "Flying", power = 70 }, { name = "Cru-Ailes", type = "Flying", power = 35 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 018
  { file = "rattata", name = "Rattata", types = { "Normal" }, hp = 30, atk = 56,
    moves = { { name = "Damoclès", type = "Normal", power = 100 }, { name = "Tunnel", type = "Ground", power = 100 }, { name = "Croc de Mort", type = "Normal", power = 80 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 019
  { file = "rattatac", name = "Rattatac", types = { "Normal" }, hp = 55, atk = 81,
    moves = { { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Tunnel", type = "Ground", power = 100 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 020
  { file = "piafabec", name = "Piafabec", types = { "Normal", "Flying" }, hp = 40, atk = 60,
    moves = { { name = "Bec Vrille", type = "Flying", power = 80 }, { name = "Vol", type = "Flying", power = 70 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 021
  { file = "rapasdepic", name = "Rapasdepic", types = { "Normal", "Flying" }, hp = 65, atk = 90,
    moves = { { name = "Bec Vrille", type = "Flying", power = 80 }, { name = "Vol", type = "Flying", power = 70 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 022
  { file = "abo", name = "Abo", types = { "Poison" }, hp = 35, atk = 60,
    moves = { { name = "Acide", type = "Poison", power = 40 }, { name = "Dard-Venin", type = "Poison", power = 35, status = "psn", chance = 30 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Regard Médusant", type = "Normal", power = 0, status = "par", chance = 100 } } }, -- 023
  { file = "arbok", name = "Arbok", types = { "Poison" }, hp = 60, atk = 95,
    moves = { { name = "Acide", type = "Poison", power = 40 }, { name = "Dard-Venin", type = "Poison", power = 35, status = "psn", chance = 30 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Regard Médusant", type = "Normal", power = 0, status = "par", chance = 100 } } }, -- 024
  { file = "pikachu", name = "Pikachu", types = { "Electric" }, hp = 35, atk = 55,
    moves = { { name = "Tonnerre", type = "Electric", power = 95, status = "par", chance = 10 }, { name = "Fatal-Foudre", type = "Electric", power = 110, status = "par", chance = 30 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Cage Éclair", type = "Electric", power = 0, status = "par", chance = 90 } } }, -- 025
  { file = "raichu", name = "Raichu", types = { "Electric" }, hp = 60, atk = 90,
    moves = { { name = "Tonnerre", type = "Electric", power = 95, status = "par", chance = 10 }, { name = "Fatal-Foudre", type = "Electric", power = 110, status = "par", chance = 30 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Cage Éclair", type = "Electric", power = 0, status = "par", chance = 90 } } }, -- 026
  { file = "sabelette", name = "Sabelette", types = { "Ground" }, hp = 50, atk = 75,
    moves = { { name = "Séisme", type = "Ground", power = 100 }, { name = "Tunnel", type = "Ground", power = 100 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 027
  { file = "sablaireau", name = "Sablaireau", types = { "Ground" }, hp = 75, atk = 100,
    moves = { { name = "Séisme", type = "Ground", power = 100 }, { name = "Tunnel", type = "Ground", power = 100 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 028
  { file = "nidoran-f", name = "Nidoran♀", types = { "Poison" }, hp = 55, atk = 47,
    moves = { { name = "Dard-Venin", type = "Poison", power = 35, status = "psn", chance = 30 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Tonnerre", type = "Electric", power = 95, status = "par", chance = 10 }, { name = "Plaquage", type = "Normal", power = 85, status = "par", chance = 30 } } }, -- 029
  { file = "nidorina", name = "Nidorina", types = { "Poison" }, hp = 70, atk = 62,
    moves = { { name = "Dard-Venin", type = "Poison", power = 35, status = "psn", chance = 30 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Laser Glace", type = "Ice", power = 95 }, { name = "Tonnerre", type = "Electric", power = 95, status = "par", chance = 10 } } }, -- 030
  { file = "nidoqueen", name = "Nidoqueen", types = { "Poison", "Ground" }, hp = 90, atk = 92,
    moves = { { name = "Dard-Venin", type = "Poison", power = 35, status = "psn", chance = 30 }, { name = "Séisme", type = "Ground", power = 100 }, { name = "Plaquage", type = "Normal", power = 85, status = "par", chance = 30 }, { name = "Surf", type = "Water", power = 95 } } }, -- 031
  { file = "nidoran-m", name = "Nidoran♂", types = { "Poison" }, hp = 46, atk = 57,
    moves = { { name = "Dard-Venin", type = "Poison", power = 35, status = "psn", chance = 30 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Tonnerre", type = "Electric", power = 95, status = "par", chance = 10 }, { name = "Koud’Korne", type = "Normal", power = 65 } } }, -- 032
  { file = "nidorino", name = "Nidorino", types = { "Poison" }, hp = 61, atk = 72,
    moves = { { name = "Dard-Venin", type = "Poison", power = 35, status = "psn", chance = 30 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Laser Glace", type = "Ice", power = 95 }, { name = "Tonnerre", type = "Electric", power = 95, status = "par", chance = 10 } } }, -- 033
  { file = "nidoking", name = "Nidoking", types = { "Poison", "Ground" }, hp = 81, atk = 102,
    moves = { { name = "Dard-Venin", type = "Poison", power = 35, status = "psn", chance = 30 }, { name = "Séisme", type = "Ground", power = 100 }, { name = "Mania", type = "Normal", power = 90 }, { name = "Surf", type = "Water", power = 95 } } }, -- 034
  { file = "melofee", name = "Mélofée", types = { "Normal" }, hp = 70, atk = 60,
    moves = { { name = "Damoclès", type = "Normal", power = 100 }, { name = "Laser Glace", type = "Ice", power = 95 }, { name = "Tonnerre", type = "Electric", power = 95, status = "par", chance = 10 }, { name = "Berceuse", type = "Normal", power = 0, status = "slp", chance = 55 } } }, -- 035
  { file = "melodelfe", name = "Mélodelfe", types = { "Normal" }, hp = 95, atk = 95,
    moves = { { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Laser Glace", type = "Ice", power = 95 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Berceuse", type = "Normal", power = 0, status = "slp", chance = 55 } } }, -- 036
  { file = "goupix", name = "Goupix", types = { "Fire" }, hp = 38, atk = 50,
    moves = { { name = "Lance-Flammes", type = "Fire", power = 95, status = "brn", chance = 10 }, { name = "Déflagration", type = "Fire", power = 110, status = "brn", chance = 10 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 037
  { file = "feunard", name = "Feunard", types = { "Fire" }, hp = 73, atk = 81,
    moves = { { name = "Déflagration", type = "Fire", power = 110, status = "brn", chance = 10 }, { name = "Flammèche", type = "Fire", power = 40, status = "brn", chance = 10 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 038
  { file = "rondoudou", name = "Rondoudou", types = { "Normal" }, hp = 115, atk = 45,
    moves = { { name = "Damoclès", type = "Normal", power = 100 }, { name = "Laser Glace", type = "Ice", power = 95 }, { name = "Plaquage", type = "Normal", power = 85, status = "par", chance = 30 }, { name = "Berceuse", type = "Normal", power = 0, status = "slp", chance = 55 } } }, -- 039
  { file = "grodoudou", name = "Grodoudou", types = { "Normal" }, hp = 140, atk = 85,
    moves = { { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Laser Glace", type = "Ice", power = 95 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Berceuse", type = "Normal", power = 0, status = "slp", chance = 55 } } }, -- 040
  { file = "nosferapti", name = "Nosferapti", types = { "Poison", "Flying" }, hp = 40, atk = 45,
    moves = { { name = "Cru-Ailes", type = "Flying", power = 35 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Vampirisme", type = "Bug", power = 35 }, { name = "Morsure", type = "Normal", power = 60 } } }, -- 041
  { file = "nosferalto", name = "Nosferalto", types = { "Poison", "Flying" }, hp = 75, atk = 80,
    moves = { { name = "Cru-Ailes", type = "Flying", power = 35 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Vampirisme", type = "Bug", power = 35 }, { name = "Damoclès", type = "Normal", power = 100 } } }, -- 042
  { file = "mystherbe", name = "Mystherbe", types = { "Grass", "Poison" }, hp = 45, atk = 75,
    moves = { { name = "Danse Fleurs", type = "Grass", power = 70 }, { name = "Acide", type = "Poison", power = 40 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Poudre Dodo", type = "Grass", power = 0, status = "slp", chance = 75 } } }, -- 043
  { file = "ortide", name = "Ortide", types = { "Grass", "Poison" }, hp = 60, atk = 85,
    moves = { { name = "Danse Fleurs", type = "Grass", power = 70 }, { name = "Acide", type = "Poison", power = 40 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Poudre Dodo", type = "Grass", power = 0, status = "slp", chance = 75 } } }, -- 044
  { file = "rafflesia", name = "Rafflesia", types = { "Grass", "Poison" }, hp = 75, atk = 110,
    moves = { { name = "Danse Fleurs", type = "Grass", power = 70 }, { name = "Acide", type = "Poison", power = 40 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Poudre Dodo", type = "Grass", power = 0, status = "slp", chance = 75 } } }, -- 045
  { file = "paras", name = "Paras", types = { "Bug", "Grass" }, hp = 35, atk = 70,
    moves = { { name = "Vampirisme", type = "Bug", power = 35 }, { name = "Méga-Sangsue", type = "Grass", power = 40 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Spore", type = "Grass", power = 0, status = "slp", chance = 100 } } }, -- 046
  { file = "parasect", name = "Parasect", types = { "Bug", "Grass" }, hp = 60, atk = 95,
    moves = { { name = "Vampirisme", type = "Bug", power = 35 }, { name = "Méga-Sangsue", type = "Grass", power = 40 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Spore", type = "Grass", power = 0, status = "slp", chance = 100 } } }, -- 047
  { file = "mimitoss", name = "Mimitoss", types = { "Bug", "Poison" }, hp = 60, atk = 55,
    moves = { { name = "Vampirisme", type = "Bug", power = 35 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Psyko", type = "Psychic", power = 90 }, { name = "Poudre Dodo", type = "Grass", power = 0, status = "slp", chance = 75 } } }, -- 048
  { file = "aeromite", name = "Aéromite", types = { "Bug", "Poison" }, hp = 70, atk = 90,
    moves = { { name = "Vampirisme", type = "Bug", power = 35 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Psyko", type = "Psychic", power = 90 }, { name = "Poudre Dodo", type = "Grass", power = 0, status = "slp", chance = 75 } } }, -- 049
  { file = "taupiqueur", name = "Taupiqueur", types = { "Ground" }, hp = 10, atk = 55,
    moves = { { name = "Séisme", type = "Ground", power = 100 }, { name = "Tunnel", type = "Ground", power = 100 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 050
  { file = "triopikeur", name = "Triopikeur", types = { "Ground" }, hp = 35, atk = 100,
    moves = { { name = "Séisme", type = "Ground", power = 100 }, { name = "Tunnel", type = "Ground", power = 100 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 051
  { file = "miaouss", name = "Miaouss", types = { "Normal" }, hp = 40, atk = 45,
    moves = { { name = "Damoclès", type = "Normal", power = 100 }, { name = "Tonnerre", type = "Electric", power = 95, status = "par", chance = 10 }, { name = "Tranche", type = "Normal", power = 70 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 052
  { file = "persian", name = "Persian", types = { "Normal" }, hp = 65, atk = 70,
    moves = { { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Tonnerre", type = "Electric", power = 95, status = "par", chance = 10 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 053
  { file = "psykokwak", name = "Psykokwak", types = { "Water" }, hp = 50, atk = 65,
    moves = { { name = "Hydrocanon", type = "Water", power = 120 }, { name = "Surf", type = "Water", power = 95 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 054
  { file = "akwakwak", name = "Akwakwak", types = { "Water" }, hp = 80, atk = 95,
    moves = { { name = "Hydrocanon", type = "Water", power = 120 }, { name = "Surf", type = "Water", power = 95 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 055
  { file = "ferosinge", name = "Férosinge", types = { "Fighting" }, hp = 40, atk = 80,
    moves = { { name = "Balayage", type = "Fighting", power = 50 }, { name = "Sacrifice", type = "Fighting", power = 80 }, { name = "Mania", type = "Normal", power = 90 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 056
  { file = "colossinge", name = "Colossinge", types = { "Fighting" }, hp = 65, atk = 105,
    moves = { { name = "Balayage", type = "Fighting", power = 50 }, { name = "Sacrifice", type = "Fighting", power = 80 }, { name = "Mania", type = "Normal", power = 90 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 057
  { file = "caninos", name = "Caninos", types = { "Fire" }, hp = 55, atk = 70,
    moves = { { name = "Lance-Flammes", type = "Fire", power = 95, status = "brn", chance = 10 }, { name = "Déflagration", type = "Fire", power = 110, status = "brn", chance = 10 }, { name = "Bélier", type = "Normal", power = 90 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 058
  { file = "arcanin", name = "Arcanin", types = { "Fire" }, hp = 90, atk = 110,
    moves = { { name = "Déflagration", type = "Fire", power = 110, status = "brn", chance = 10 }, { name = "Flammèche", type = "Fire", power = 40, status = "brn", chance = 10 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 059
  { file = "ptitard", name = "Ptitard", types = { "Water" }, hp = 40, atk = 50,
    moves = { { name = "Hydrocanon", type = "Water", power = 120 }, { name = "Surf", type = "Water", power = 95 }, { name = "Plaquage", type = "Normal", power = 85, status = "par", chance = 30 }, { name = "Hypnose", type = "Psychic", power = 0, status = "slp", chance = 60 } } }, -- 060
  { file = "tetarte", name = "Têtarte", types = { "Water" }, hp = 65, atk = 65,
    moves = { { name = "Hydrocanon", type = "Water", power = 120 }, { name = "Surf", type = "Water", power = 95 }, { name = "Plaquage", type = "Normal", power = 85, status = "par", chance = 30 }, { name = "Hypnose", type = "Psychic", power = 0, status = "slp", chance = 60 } } }, -- 061
  { file = "tartard", name = "Tartard", types = { "Water", "Fighting" }, hp = 90, atk = 95,
    moves = { { name = "Surf", type = "Water", power = 95 }, { name = "Sacrifice", type = "Fighting", power = 80 }, { name = "Plaquage", type = "Normal", power = 85, status = "par", chance = 30 }, { name = "Hypnose", type = "Psychic", power = 0, status = "slp", chance = 60 } } }, -- 062
  { file = "abra", name = "Abra", types = { "Psychic" }, hp = 25, atk = 105,
    moves = { { name = "Psyko", type = "Psychic", power = 90 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Sacrifice", type = "Fighting", power = 80 }, { name = "Cage Éclair", type = "Electric", power = 0, status = "par", chance = 90 } } }, -- 063
  { file = "kadabra", name = "Kadabra", types = { "Psychic" }, hp = 40, atk = 120,
    moves = { { name = "Psyko", type = "Psychic", power = 90 }, { name = "Rafale Psy", type = "Psychic", power = 65 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Cage Éclair", type = "Electric", power = 0, status = "par", chance = 90 } } }, -- 064
  { file = "alakazam", name = "Alakazam", types = { "Psychic" }, hp = 55, atk = 135,
    moves = { { name = "Psyko", type = "Psychic", power = 90 }, { name = "Rafale Psy", type = "Psychic", power = 65 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Cage Éclair", type = "Electric", power = 0, status = "par", chance = 90 } } }, -- 065
  { file = "machoc", name = "Machoc", types = { "Fighting" }, hp = 70, atk = 80,
    moves = { { name = "Sacrifice", type = "Fighting", power = 80 }, { name = "Balayage", type = "Fighting", power = 50 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 066
  { file = "machopeur", name = "Machopeur", types = { "Fighting" }, hp = 80, atk = 100,
    moves = { { name = "Sacrifice", type = "Fighting", power = 80 }, { name = "Balayage", type = "Fighting", power = 50 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 067
  { file = "mackogneur", name = "Mackogneur", types = { "Fighting" }, hp = 90, atk = 130,
    moves = { { name = "Sacrifice", type = "Fighting", power = 80 }, { name = "Balayage", type = "Fighting", power = 50 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 068
  { file = "chetiflor", name = "Chétiflor", types = { "Grass", "Poison" }, hp = 50, atk = 75,
    moves = { { name = "Tranch’Herbe", type = "Grass", power = 55 }, { name = "Acide", type = "Poison", power = 40 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Poudre Dodo", type = "Grass", power = 0, status = "slp", chance = 75 } } }, -- 069
  { file = "boustiflor", name = "Boustiflor", types = { "Grass", "Poison" }, hp = 65, atk = 90,
    moves = { { name = "Tranch’Herbe", type = "Grass", power = 55 }, { name = "Acide", type = "Poison", power = 40 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Poudre Dodo", type = "Grass", power = 0, status = "slp", chance = 75 } } }, -- 070
  { file = "empiflor", name = "Empiflor", types = { "Grass", "Poison" }, hp = 80, atk = 105,
    moves = { { name = "Tranch’Herbe", type = "Grass", power = 55 }, { name = "Acide", type = "Poison", power = 40 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Poudre Dodo", type = "Grass", power = 0, status = "slp", chance = 75 } } }, -- 071
  { file = "tentacool", name = "Tentacool", types = { "Water", "Poison" }, hp = 40, atk = 50,
    moves = { { name = "Hydrocanon", type = "Water", power = 120 }, { name = "Acide", type = "Poison", power = 40 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Laser Glace", type = "Ice", power = 95 } } }, -- 072
  { file = "tentacruel", name = "Tentacruel", types = { "Water", "Poison" }, hp = 80, atk = 80,
    moves = { { name = "Hydrocanon", type = "Water", power = 120 }, { name = "Acide", type = "Poison", power = 40 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Laser Glace", type = "Ice", power = 95 } } }, -- 073
  { file = "racaillou", name = "Racaillou", types = { "Rock", "Ground" }, hp = 40, atk = 80,
    moves = { { name = "Jet-Pierres", type = "Rock", power = 50 }, { name = "Séisme", type = "Ground", power = 100 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 074
  { file = "gravalanch", name = "Gravalanch", types = { "Rock", "Ground" }, hp = 55, atk = 95,
    moves = { { name = "Jet-Pierres", type = "Rock", power = 50 }, { name = "Séisme", type = "Ground", power = 100 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 075
  { file = "grolem", name = "Grolem", types = { "Rock", "Ground" }, hp = 80, atk = 120,
    moves = { { name = "Jet-Pierres", type = "Rock", power = 50 }, { name = "Séisme", type = "Ground", power = 100 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 076
  { file = "ponyta", name = "Ponyta", types = { "Fire" }, hp = 50, atk = 85,
    moves = { { name = "Déflagration", type = "Fire", power = 110, status = "brn", chance = 10 }, { name = "Flammèche", type = "Fire", power = 40, status = "brn", chance = 10 }, { name = "Bélier", type = "Normal", power = 90 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 077
  { file = "galopa", name = "Galopa", types = { "Fire" }, hp = 65, atk = 100,
    moves = { { name = "Déflagration", type = "Fire", power = 110, status = "brn", chance = 10 }, { name = "Flammèche", type = "Fire", power = 40, status = "brn", chance = 10 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 078
  { file = "ramoloss", name = "Ramoloss", types = { "Water", "Psychic" }, hp = 90, atk = 65,
    moves = { { name = "Surf", type = "Water", power = 95 }, { name = "Psyko", type = "Psychic", power = 90 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Cage Éclair", type = "Electric", power = 0, status = "par", chance = 90 } } }, -- 079
  { file = "flagadoss", name = "Flagadoss", types = { "Water", "Psychic" }, hp = 95, atk = 100,
    moves = { { name = "Surf", type = "Water", power = 95 }, { name = "Psyko", type = "Psychic", power = 90 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Cage Éclair", type = "Electric", power = 0, status = "par", chance = 90 } } }, -- 080
  { file = "magneti", name = "Magnéti", types = { "Electric", "Steel" }, hp = 25, atk = 95,
    moves = { { name = "Tonnerre", type = "Electric", power = 95, status = "par", chance = 10 }, { name = "Fatal-Foudre", type = "Electric", power = 110, status = "par", chance = 30 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Cage Éclair", type = "Electric", power = 0, status = "par", chance = 90 } } }, -- 081
  { file = "magneton", name = "Magnéton", types = { "Electric", "Steel" }, hp = 50, atk = 120,
    moves = { { name = "Tonnerre", type = "Electric", power = 95, status = "par", chance = 10 }, { name = "Fatal-Foudre", type = "Electric", power = 110, status = "par", chance = 30 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Cage Éclair", type = "Electric", power = 0, status = "par", chance = 90 } } }, -- 082
  { file = "canarticho", name = "Canarticho", types = { "Normal", "Flying" }, hp = 52, atk = 90,
    moves = { { name = "Vol", type = "Flying", power = 70 }, { name = "Picpic", type = "Flying", power = 35 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 083
  { file = "doduo", name = "Doduo", types = { "Normal", "Flying" }, hp = 35, atk = 85,
    moves = { { name = "Bec Vrille", type = "Flying", power = 80 }, { name = "Vol", type = "Flying", power = 70 }, { name = "Triplattaque", type = "Normal", power = 80 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 084
  { file = "dodrio", name = "Dodrio", types = { "Normal", "Flying" }, hp = 60, atk = 110,
    moves = { { name = "Bec Vrille", type = "Flying", power = 80 }, { name = "Vol", type = "Flying", power = 70 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 085
  { file = "otaria", name = "Otaria", types = { "Water" }, hp = 65, atk = 45,
    moves = { { name = "Surf", type = "Water", power = 95 }, { name = "Bulles d’O", type = "Water", power = 65 }, { name = "Bélier", type = "Normal", power = 90 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 086
  { file = "lamantine", name = "Lamantine", types = { "Water", "Ice" }, hp = 90, atk = 70,
    moves = { { name = "Surf", type = "Water", power = 95 }, { name = "Laser Glace", type = "Ice", power = 95 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 087
  { file = "tadmorv", name = "Tadmorv", types = { "Poison" }, hp = 80, atk = 80,
    moves = { { name = "Détritus", type = "Poison", power = 65, status = "psn", chance = 30 }, { name = "Plaquage", type = "Normal", power = 85, status = "par", chance = 30 }, { name = "Tonnerre", type = "Electric", power = 95, status = "par", chance = 10 }, { name = "Déflagration", type = "Fire", power = 110, status = "brn", chance = 10 } } }, -- 088
  { file = "grotadmorv", name = "Grotadmorv", types = { "Poison" }, hp = 105, atk = 105,
    moves = { { name = "Détritus", type = "Poison", power = 65, status = "psn", chance = 30 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Tonnerre", type = "Electric", power = 95, status = "par", chance = 10 }, { name = "Déflagration", type = "Fire", power = 110, status = "brn", chance = 10 } } }, -- 089
  { file = "kokiyas", name = "Kokiyas", types = { "Water" }, hp = 30, atk = 65,
    moves = { { name = "Surf", type = "Water", power = 95 }, { name = "Bulles d’O", type = "Water", power = 65 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 090
  { file = "crustabri", name = "Crustabri", types = { "Water", "Ice" }, hp = 50, atk = 95,
    moves = { { name = "Surf", type = "Water", power = 95 }, { name = "Laser Glace", type = "Ice", power = 95 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 091
  { file = "fantominus", name = "Fantominus", types = { "Ghost", "Poison" }, hp = 30, atk = 100,
    moves = { { name = "Léchouille", type = "Ghost", power = 35, status = "par", chance = 30 }, { name = "Frénésie", type = "Normal", power = 35 }, { name = "Tonnerre", type = "Electric", power = 95, status = "par", chance = 10 }, { name = "Hypnose", type = "Psychic", power = 0, status = "slp", chance = 60 } } }, -- 092
  { file = "spectrum", name = "Spectrum", types = { "Ghost", "Poison" }, hp = 45, atk = 115,
    moves = { { name = "Léchouille", type = "Ghost", power = 35, status = "par", chance = 30 }, { name = "Frénésie", type = "Normal", power = 35 }, { name = "Tonnerre", type = "Electric", power = 95, status = "par", chance = 10 }, { name = "Hypnose", type = "Psychic", power = 0, status = "slp", chance = 60 } } }, -- 093
  { file = "ectoplasma", name = "Ectoplasma", types = { "Ghost", "Poison" }, hp = 60, atk = 130,
    moves = { { name = "Léchouille", type = "Ghost", power = 35, status = "par", chance = 30 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Tonnerre", type = "Electric", power = 95, status = "par", chance = 10 }, { name = "Hypnose", type = "Psychic", power = 0, status = "slp", chance = 60 } } }, -- 094
  { file = "onix", name = "Onix", types = { "Rock", "Ground" }, hp = 35, atk = 45,
    moves = { { name = "Jet-Pierres", type = "Rock", power = 50 }, { name = "Séisme", type = "Ground", power = 100 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 095
  { file = "soporifik", name = "Soporifik", types = { "Psychic" }, hp = 60, atk = 48,
    moves = { { name = "Psyko", type = "Psychic", power = 90 }, { name = "Choc Mental", type = "Psychic", power = 50 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Hypnose", type = "Psychic", power = 0, status = "slp", chance = 60 } } }, -- 096
  { file = "hypnomade", name = "Hypnomade", types = { "Psychic" }, hp = 85, atk = 73,
    moves = { { name = "Psyko", type = "Psychic", power = 90 }, { name = "Choc Mental", type = "Psychic", power = 50 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Hypnose", type = "Psychic", power = 0, status = "slp", chance = 60 } } }, -- 097
  { file = "krabby", name = "Krabby", types = { "Water" }, hp = 30, atk = 105,
    moves = { { name = "Pince-Masse", type = "Water", power = 100 }, { name = "Surf", type = "Water", power = 95 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 098
  { file = "krabboss", name = "Krabboss", types = { "Water" }, hp = 55, atk = 130,
    moves = { { name = "Pince-Masse", type = "Water", power = 100 }, { name = "Surf", type = "Water", power = 95 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 099
  { file = "voltorbe", name = "Voltorbe", types = { "Electric" }, hp = 40, atk = 55,
    moves = { { name = "Tonnerre", type = "Electric", power = 95, status = "par", chance = 10 }, { name = "Fatal-Foudre", type = "Electric", power = 110, status = "par", chance = 30 }, { name = "Météores", type = "Normal", power = 60 }, { name = "Cage Éclair", type = "Electric", power = 0, status = "par", chance = 90 } } }, -- 100
  { file = "electrode", name = "Électrode", types = { "Electric" }, hp = 60, atk = 80,
    moves = { { name = "Tonnerre", type = "Electric", power = 95, status = "par", chance = 10 }, { name = "Fatal-Foudre", type = "Electric", power = 110, status = "par", chance = 30 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Cage Éclair", type = "Electric", power = 0, status = "par", chance = 90 } } }, -- 101
  { file = "noeunoeuf", name = "Noeunoeuf", types = { "Grass", "Psychic" }, hp = 60, atk = 60,
    moves = { { name = "Psyko", type = "Psychic", power = 90 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Bélier", type = "Normal", power = 90 }, { name = "Poudre Dodo", type = "Grass", power = 0, status = "slp", chance = 75 } } }, -- 102
  { file = "noadkoko", name = "Noadkoko", types = { "Grass", "Psychic" }, hp = 95, atk = 125,
    moves = { { name = "Méga-Sangsue", type = "Grass", power = 40 }, { name = "Psyko", type = "Psychic", power = 90 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Hypnose", type = "Psychic", power = 0, status = "slp", chance = 60 } } }, -- 103
  { file = "osselait", name = "Osselait", types = { "Ground" }, hp = 50, atk = 50,
    moves = { { name = "Séisme", type = "Ground", power = 100 }, { name = "Tunnel", type = "Ground", power = 100 }, { name = "Mania", type = "Normal", power = 90 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 104
  { file = "ossatueur", name = "Ossatueur", types = { "Ground" }, hp = 60, atk = 80,
    moves = { { name = "Séisme", type = "Ground", power = 100 }, { name = "Tunnel", type = "Ground", power = 100 }, { name = "Mania", type = "Normal", power = 90 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 105
  { file = "kicklee", name = "Kicklee", types = { "Fighting" }, hp = 50, atk = 120,
    moves = { { name = "Pied Voltige", type = "Fighting", power = 85 }, { name = "Pied Sauté", type = "Fighting", power = 70 }, { name = "Ultimawashi", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 106
  { file = "tygnon", name = "Tygnon", types = { "Fighting" }, hp = 50, atk = 105,
    moves = { { name = "Sacrifice", type = "Fighting", power = 80 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Poing Feu", type = "Fire", power = 75, status = "brn", chance = 10 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 107
  { file = "excelangue", name = "Excelangue", types = { "Normal" }, hp = 90, atk = 60,
    moves = { { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Séisme", type = "Ground", power = 100 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 108
  { file = "smogo", name = "Smogo", types = { "Poison" }, hp = 40, atk = 65,
    moves = { { name = "Détritus", type = "Poison", power = 65, status = "psn", chance = 30 }, { name = "Purédpois", type = "Poison", power = 35, status = "psn", chance = 40 }, { name = "Charge", type = "Normal", power = 35 }, { name = "Tonnerre", type = "Electric", power = 95, status = "par", chance = 10 } } }, -- 109
  { file = "smogogo", name = "Smogogo", types = { "Poison" }, hp = 65, atk = 90,
    moves = { { name = "Détritus", type = "Poison", power = 65, status = "psn", chance = 30 }, { name = "Purédpois", type = "Poison", power = 35, status = "psn", chance = 40 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Tonnerre", type = "Electric", power = 95, status = "par", chance = 10 } } }, -- 110
  { file = "rhinocorne", name = "Rhinocorne", types = { "Ground", "Rock" }, hp = 80, atk = 85,
    moves = { { name = "Séisme", type = "Ground", power = 100 }, { name = "Éboulement", type = "Rock", power = 75 }, { name = "Bélier", type = "Normal", power = 90 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 111
  { file = "rhinoferos", name = "Rhinoféros", types = { "Ground", "Rock" }, hp = 105, atk = 130,
    moves = { { name = "Séisme", type = "Ground", power = 100 }, { name = "Éboulement", type = "Rock", power = 75 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 112
  { file = "leveinard", name = "Leveinard", types = { "Normal" }, hp = 250, atk = 35,
    moves = { { name = "Damoclès", type = "Normal", power = 100 }, { name = "Laser Glace", type = "Ice", power = 95 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Berceuse", type = "Normal", power = 0, status = "slp", chance = 55 } } }, -- 113
  { file = "saquedeneu", name = "Saquedeneu", types = { "Grass" }, hp = 65, atk = 100,
    moves = { { name = "Fouet Lianes", type = "Grass", power = 45 }, { name = "Vole-Vie", type = "Grass", power = 35 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Poudre Dodo", type = "Grass", power = 0, status = "slp", chance = 75 } } }, -- 114
  { file = "kangourex", name = "Kangourex", types = { "Normal" }, hp = 105, atk = 95,
    moves = { { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Séisme", type = "Ground", power = 100 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 115
  { file = "hypotrempe", name = "Hypotrempe", types = { "Water" }, hp = 30, atk = 70,
    moves = { { name = "Hydrocanon", type = "Water", power = 120 }, { name = "Surf", type = "Water", power = 95 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 116
  { file = "hypocean", name = "Hypocéan", types = { "Water" }, hp = 55, atk = 95,
    moves = { { name = "Hydrocanon", type = "Water", power = 120 }, { name = "Surf", type = "Water", power = 95 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 117
  { file = "poissirene", name = "Poissirène", types = { "Water" }, hp = 45, atk = 67,
    moves = { { name = "Cascade", type = "Water", power = 80 }, { name = "Surf", type = "Water", power = 95 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 118
  { file = "poissoroy", name = "Poissoroy", types = { "Water" }, hp = 80, atk = 92,
    moves = { { name = "Cascade", type = "Water", power = 80 }, { name = "Surf", type = "Water", power = 95 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 119
  { file = "stari", name = "Stari", types = { "Water" }, hp = 30, atk = 70,
    moves = { { name = "Hydrocanon", type = "Water", power = 120 }, { name = "Surf", type = "Water", power = 95 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Cage Éclair", type = "Electric", power = 0, status = "par", chance = 90 } } }, -- 120
  { file = "staross", name = "Staross", types = { "Water", "Psychic" }, hp = 60, atk = 100,
    moves = { { name = "Surf", type = "Water", power = 95 }, { name = "Psyko", type = "Psychic", power = 90 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Cage Éclair", type = "Electric", power = 0, status = "par", chance = 90 } } }, -- 121
  { file = "mmime", name = "M. Mime", types = { "Psychic" }, hp = 40, atk = 100,
    moves = { { name = "Psyko", type = "Psychic", power = 90 }, { name = "Choc Mental", type = "Psychic", power = 50 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Cage Éclair", type = "Electric", power = 0, status = "par", chance = 90 } } }, -- 122
  { file = "insecateur", name = "Insécateur", types = { "Bug", "Flying" }, hp = 70, atk = 110,
    moves = { { name = "Cru-Ailes", type = "Flying", power = 35 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 123
  { file = "lippoutou", name = "Lippoutou", types = { "Ice", "Psychic" }, hp = 65, atk = 115,
    moves = { { name = "Blizzard", type = "Ice", power = 110 }, { name = "Psyko", type = "Psychic", power = 90 }, { name = "Mania", type = "Normal", power = 90 }, { name = "Grobisou", type = "Normal", power = 0, status = "slp", chance = 75 } } }, -- 124
  { file = "elektek", name = "Élektek", types = { "Electric" }, hp = 65, atk = 95,
    moves = { { name = "Fatal-Foudre", type = "Electric", power = 110, status = "par", chance = 30 }, { name = "Poing Éclair", type = "Electric", power = 75, status = "par", chance = 10 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Cage Éclair", type = "Electric", power = 0, status = "par", chance = 90 } } }, -- 125
  { file = "magmar", name = "Magmar", types = { "Fire" }, hp = 65, atk = 100,
    moves = { { name = "Lance-Flammes", type = "Fire", power = 95, status = "brn", chance = 10 }, { name = "Poing Feu", type = "Fire", power = 75, status = "brn", chance = 10 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 126
  { file = "scarabrute", name = "Scarabrute", types = { "Bug" }, hp = 65, atk = 125,
    moves = { { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Sacrifice", type = "Fighting", power = 80 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 127
  { file = "tauros", name = "Tauros", types = { "Normal" }, hp = 75, atk = 100,
    moves = { { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Séisme", type = "Ground", power = 100 }, { name = "Bélier", type = "Normal", power = 90 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 128
  { file = "magicarpe", name = "Magicarpe", types = { "Water" }, hp = 20, atk = 15,
    moves = { { name = "Charge", type = "Normal", power = 35 }, { name = "Plaquage", type = "Normal", power = 85 }, { name = "Morsure", type = "Normal", power = 60 }, { name = "Vive-Attaque", type = "Normal", power = 40 } } }, -- 129
  { file = "leviator", name = "Léviator", types = { "Water", "Flying" }, hp = 95, atk = 125,
    moves = { { name = "Hydrocanon", type = "Water", power = 120 }, { name = "Surf", type = "Water", power = 95 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 130
  { file = "lokhlass", name = "Lokhlass", types = { "Water", "Ice" }, hp = 130, atk = 85,
    moves = { { name = "Hydrocanon", type = "Water", power = 120 }, { name = "Laser Glace", type = "Ice", power = 95 }, { name = "Plaquage", type = "Normal", power = 85, status = "par", chance = 30 }, { name = "Berceuse", type = "Normal", power = 0, status = "slp", chance = 55 } } }, -- 131
  { file = "metamorph", name = "Métamorph", types = { "Normal" }, hp = 48, atk = 48,
    moves = { { name = "Charge", type = "Normal", power = 35 }, { name = "Plaquage", type = "Normal", power = 85 }, { name = "Morsure", type = "Normal", power = 60 }, { name = "Vive-Attaque", type = "Normal", power = 40 } } }, -- 132
  { file = "evoli", name = "Évoli", types = { "Normal" }, hp = 55, atk = 55,
    moves = { { name = "Bélier", type = "Normal", power = 90 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Plaquage", type = "Normal", power = 85, status = "par", chance = 30 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 133
  { file = "aquali", name = "Aquali", types = { "Water" }, hp = 130, atk = 110,
    moves = { { name = "Hydrocanon", type = "Water", power = 120 }, { name = "Surf", type = "Water", power = 95 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 134
  { file = "voltali", name = "Voltali", types = { "Electric" }, hp = 65, atk = 110,
    moves = { { name = "Fatal-Foudre", type = "Electric", power = 110, status = "par", chance = 30 }, { name = "Tonnerre", type = "Electric", power = 95, status = "par", chance = 10 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Cage Éclair", type = "Electric", power = 0, status = "par", chance = 90 } } }, -- 135
  { file = "pyroli", name = "Pyroli", types = { "Fire" }, hp = 65, atk = 130,
    moves = { { name = "Lance-Flammes", type = "Fire", power = 95, status = "brn", chance = 10 }, { name = "Déflagration", type = "Fire", power = 110, status = "brn", chance = 10 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 136
  { file = "porygon", name = "Porygon", types = { "Normal" }, hp = 65, atk = 85,
    moves = { { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Laser Glace", type = "Ice", power = 95 }, { name = "Triplattaque", type = "Normal", power = 80 }, { name = "Cage Éclair", type = "Electric", power = 0, status = "par", chance = 90 } } }, -- 137
  { file = "amonita", name = "Amonita", types = { "Rock", "Water" }, hp = 35, atk = 90,
    moves = { { name = "Hydrocanon", type = "Water", power = 120 }, { name = "Surf", type = "Water", power = 95 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 138
  { file = "amonistar", name = "Amonistar", types = { "Rock", "Water" }, hp = 70, atk = 115,
    moves = { { name = "Hydrocanon", type = "Water", power = 120 }, { name = "Surf", type = "Water", power = 95 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 139
  { file = "kabuto", name = "Kabuto", types = { "Rock", "Water" }, hp = 30, atk = 80,
    moves = { { name = "Hydrocanon", type = "Water", power = 120 }, { name = "Surf", type = "Water", power = 95 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 140
  { file = "kabutops", name = "Kabutops", types = { "Rock", "Water" }, hp = 60, atk = 115,
    moves = { { name = "Hydrocanon", type = "Water", power = 120 }, { name = "Surf", type = "Water", power = 95 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 141
  { file = "ptera", name = "Ptéra", types = { "Rock", "Flying" }, hp = 80, atk = 105,
    moves = { { name = "Vol", type = "Flying", power = 70 }, { name = "Cru-Ailes", type = "Flying", power = 35 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 142
  { file = "ronflex", name = "Ronflex", types = { "Normal" }, hp = 160, atk = 110,
    moves = { { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Séisme", type = "Ground", power = 100 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 143
  { file = "artikodin", name = "Artikodin", types = { "Ice", "Flying" }, hp = 90, atk = 95,
    moves = { { name = "Laser Glace", type = "Ice", power = 95 }, { name = "Vol", type = "Flying", power = 70 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 144
  { file = "electhor", name = "Électhor", types = { "Electric", "Flying" }, hp = 90, atk = 125,
    moves = { { name = "Fatal-Foudre", type = "Electric", power = 110, status = "par", chance = 30 }, { name = "Bec Vrille", type = "Flying", power = 80 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Cage Éclair", type = "Electric", power = 0, status = "par", chance = 90 } } }, -- 145
  { file = "sulfura", name = "Sulfura", types = { "Fire", "Flying" }, hp = 90, atk = 125,
    moves = { { name = "Déflagration", type = "Fire", power = 110, status = "brn", chance = 10 }, { name = "Vol", type = "Flying", power = 70 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Toxik", type = "Poison", power = 0, status = "psn", chance = 90 } } }, -- 146
  { file = "minidraco", name = "Minidraco", types = { "Dragon" }, hp = 41, atk = 64,
    moves = { { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Surf", type = "Water", power = 95 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Cage Éclair", type = "Electric", power = 0, status = "par", chance = 90 } } }, -- 147
  { file = "draco", name = "Draco", types = { "Dragon" }, hp = 61, atk = 84,
    moves = { { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Surf", type = "Water", power = 95 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Cage Éclair", type = "Electric", power = 0, status = "par", chance = 90 } } }, -- 148
  { file = "dracolosse", name = "Dracolosse", types = { "Dragon", "Flying" }, hp = 91, atk = 134,
    moves = { { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Surf", type = "Water", power = 95 }, { name = "Damoclès", type = "Normal", power = 100 }, { name = "Cage Éclair", type = "Electric", power = 0, status = "par", chance = 90 } } }, -- 149
  { file = "mewtwo", name = "Mewtwo", types = { "Psychic" }, hp = 106, atk = 154,
    moves = { { name = "Psyko", type = "Psychic", power = 90 }, { name = "Choc Mental", type = "Psychic", power = 50 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Cage Éclair", type = "Electric", power = 0, status = "par", chance = 90 } } }, -- 150
  { file = "mew", name = "Mew", types = { "Psychic" }, hp = 100, atk = 100,
    moves = { { name = "Psyko", type = "Psychic", power = 90 }, { name = "Ultralaser", type = "Normal", power = 120 }, { name = "Séisme", type = "Ground", power = 100 }, { name = "Cage Éclair", type = "Electric", power = 0, status = "par", chance = 90 } } }, -- 151
  { file = "germignon", name = "Germignon", types = { "Grass" }, hp = 45, atk = 49,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 152
  { file = "macronium", name = "Macronium", types = { "Grass" }, hp = 60, atk = 63,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 153
  { file = "meganium", name = "Méganium", types = { "Grass" }, hp = 80, atk = 83,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 154
  { file = "hericendre", name = "Héricendre", types = { "Fire" }, hp = 39, atk = 60,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 155
  { file = "feurisson", name = "Feurisson", types = { "Fire" }, hp = 58, atk = 80,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 156
  { file = "typhlosion", name = "Typhlosion", types = { "Fire" }, hp = 78, atk = 109,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 157
  { file = "kaiminus", name = "Kaiminus", types = { "Water" }, hp = 50, atk = 65,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 158
  { file = "crocrodil", name = "Crocrodil", types = { "Water" }, hp = 65, atk = 80,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 159
  { file = "aligatueur", name = "Aligatueur", types = { "Water" }, hp = 85, atk = 105,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 160
  { file = "fouinette", name = "Fouinette", types = { "Normal" }, hp = 35, atk = 46,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 161
  { file = "fouinar", name = "Fouinar", types = { "Normal" }, hp = 85, atk = 76,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 162
  { file = "hoothoot", name = "Hoothoot", types = { "Normal", "Flying" }, hp = 60, atk = 36,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 163
  { file = "noarfang", name = "Noarfang", types = { "Normal", "Flying" }, hp = 100, atk = 86,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 164
  { file = "coxy", name = "Coxy", types = { "Bug", "Flying" }, hp = 40, atk = 40,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 165
  { file = "coxyclaque", name = "Coxyclaque", types = { "Bug", "Flying" }, hp = 55, atk = 55,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 166
  { file = "mimigal", name = "Mimigal", types = { "Bug", "Poison" }, hp = 40, atk = 60,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 167
  { file = "migalos", name = "Migalos", types = { "Bug", "Poison" }, hp = 70, atk = 90,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 168
  { file = "nostenfer", name = "Nostenfer", types = { "Poison", "Flying" }, hp = 85, atk = 90,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 169
  { file = "loupio", name = "Loupio", types = { "Water", "Electric" }, hp = 75, atk = 56,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 170
  { file = "lanturn", name = "Lanturn", types = { "Water", "Electric" }, hp = 125, atk = 76,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 171
  { file = "pichu", name = "Pichu", types = { "Electric" }, hp = 20, atk = 40,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 172
  { file = "melo", name = "Mélo", types = { "Normal" }, hp = 50, atk = 45,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 173
  { file = "toudoudou", name = "Toudoudou", types = { "Normal" }, hp = 90, atk = 40,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 174
  { file = "togepi", name = "Togepi", types = { "Normal" }, hp = 35, atk = 40,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 175
  { file = "togetic", name = "Togetic", types = { "Normal", "Flying" }, hp = 55, atk = 80,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 176
  { file = "natu", name = "Natu", types = { "Psychic", "Flying" }, hp = 40, atk = 70,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 177
  { file = "xatu", name = "Xatu", types = { "Psychic", "Flying" }, hp = 65, atk = 95,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 178
  { file = "wattouat", name = "Wattouat", types = { "Electric" }, hp = 55, atk = 65,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 179
  { file = "lainergie", name = "Lainergie", types = { "Electric" }, hp = 70, atk = 80,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 180
  { file = "pharamp", name = "Pharamp", types = { "Electric" }, hp = 90, atk = 115,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 181
  { file = "joliflor", name = "Joliflor", types = { "Grass" }, hp = 75, atk = 90,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 182
  { file = "marill", name = "Marill", types = { "Water" }, hp = 70, atk = 20,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 183
  { file = "azumarill", name = "Azumarill", types = { "Water" }, hp = 100, atk = 60,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 184
  { file = "simularbre", name = "Simularbre", types = { "Rock" }, hp = 70, atk = 100,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 185
  { file = "tarpaud", name = "Tarpaud", types = { "Water" }, hp = 90, atk = 90,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 186
  { file = "granivol", name = "Granivol", types = { "Grass", "Flying" }, hp = 35, atk = 35,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 187
  { file = "floravol", name = "Floravol", types = { "Grass", "Flying" }, hp = 55, atk = 45,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 188
  { file = "cotovol", name = "Cotovol", types = { "Grass", "Flying" }, hp = 75, atk = 55,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 189
  { file = "capumain", name = "Capumain", types = { "Normal" }, hp = 55, atk = 70,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 190
  { file = "tournegrin", name = "Tournegrin", types = { "Grass" }, hp = 30, atk = 30,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 191
  { file = "heliatronc", name = "Héliatronc", types = { "Grass" }, hp = 75, atk = 105,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 192
  { file = "yanma", name = "Yanma", types = { "Bug", "Flying" }, hp = 65, atk = 75,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 193
  { file = "axoloto", name = "Axoloto", types = { "Water", "Ground" }, hp = 55, atk = 45,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 194
  { file = "maraiste", name = "Maraiste", types = { "Water", "Ground" }, hp = 95, atk = 85,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 195
  { file = "mentali", name = "Mentali", types = { "Psychic" }, hp = 65, atk = 130,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 196
  { file = "noctali", name = "Noctali", types = { "Dark" }, hp = 95, atk = 65,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 197
  { file = "cornebre", name = "Cornèbre", types = { "Dark", "Flying" }, hp = 60, atk = 85,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 198
  { file = "roigada", name = "Roigada", types = { "Water", "Psychic" }, hp = 95, atk = 100,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 199
  { file = "feuforeve", name = "Feuforêve", types = { "Ghost" }, hp = 60, atk = 85,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 200
  { file = "zarbi", name = "Zarbi", types = { "Psychic" }, hp = 48, atk = 72,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 201
  { file = "qulbutoke", name = "Qulbutoké", types = { "Psychic" }, hp = 190, atk = 33,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 202
  { file = "girafarig", name = "Girafarig", types = { "Normal", "Psychic" }, hp = 70, atk = 90,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 203
  { file = "pomdepik", name = "Pomdepik", types = { "Bug" }, hp = 50, atk = 65,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 204
  { file = "foretress", name = "Foretress", types = { "Bug", "Steel" }, hp = 75, atk = 90,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 205
  { file = "insolourdo", name = "Insolourdo", types = { "Normal" }, hp = 100, atk = 70,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 206
  { file = "scorplane", name = "Scorplane", types = { "Ground", "Flying" }, hp = 65, atk = 75,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 207
  { file = "steelix", name = "Steelix", types = { "Steel", "Ground" }, hp = 75, atk = 85,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 208
  { file = "snubbull", name = "Snubbull", types = { "Normal" }, hp = 60, atk = 80,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 209
  { file = "granbull", name = "Granbull", types = { "Normal" }, hp = 90, atk = 120,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 210
  { file = "qwilfish", name = "Qwilfish", types = { "Water", "Poison" }, hp = 65, atk = 95,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 211
  { file = "cizayox", name = "Cizayox", types = { "Bug", "Steel" }, hp = 70, atk = 130,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 212
  { file = "caratroc", name = "Caratroc", types = { "Bug", "Rock" }, hp = 20, atk = 10,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 213
  { file = "scarhino", name = "Scarhino", types = { "Bug", "Fighting" }, hp = 80, atk = 125,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 214
  { file = "farfuret", name = "Farfuret", types = { "Dark", "Ice" }, hp = 55, atk = 95,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 215
  { file = "teddiursa", name = "Teddiursa", types = { "Normal" }, hp = 60, atk = 80,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 216
  { file = "ursaring", name = "Ursaring", types = { "Normal" }, hp = 90, atk = 130,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 217
  { file = "limagma", name = "Limagma", types = { "Fire" }, hp = 40, atk = 70,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 218
  { file = "volcaropod", name = "Volcaropod", types = { "Fire", "Rock" }, hp = 60, atk = 90,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 219
  { file = "marcacrin", name = "Marcacrin", types = { "Ice", "Ground" }, hp = 50, atk = 50,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 220
  { file = "cochignon", name = "Cochignon", types = { "Ice", "Ground" }, hp = 100, atk = 100,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 221
  { file = "corayon", name = "Corayon", types = { "Water", "Rock" }, hp = 65, atk = 65,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 222
  { file = "remoraid", name = "Rémoraid", types = { "Water" }, hp = 35, atk = 65,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 223
  { file = "octillery", name = "Octillery", types = { "Water" }, hp = 75, atk = 105,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 224
  { file = "cadoizo", name = "Cadoizo", types = { "Ice", "Flying" }, hp = 45, atk = 65,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 225
  { file = "demanta", name = "Démanta", types = { "Water", "Flying" }, hp = 85, atk = 80,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 226
  { file = "airmure", name = "Airmure", types = { "Steel", "Flying" }, hp = 65, atk = 80,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 227
  { file = "malosse", name = "Malosse", types = { "Dark", "Fire" }, hp = 45, atk = 80,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 228
  { file = "demolosse", name = "Démolosse", types = { "Dark", "Fire" }, hp = 75, atk = 110,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 229
  { file = "hyporoi", name = "Hyporoi", types = { "Water", "Dragon" }, hp = 75, atk = 95,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 230
  { file = "phanpy", name = "Phanpy", types = { "Ground" }, hp = 90, atk = 60,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 231
  { file = "donphan", name = "Donphan", types = { "Ground" }, hp = 90, atk = 120,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 232
  { file = "porygon2", name = "Porygon2", types = { "Normal" }, hp = 85, atk = 105,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 233
  { file = "cerfrousse", name = "Cerfrousse", types = { "Normal" }, hp = 73, atk = 95,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 234
  { file = "queulorior", name = "Queulorior", types = { "Normal" }, hp = 55, atk = 20,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 235
  { file = "debugant", name = "Debugant", types = { "Fighting" }, hp = 35, atk = 35,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 236
  { file = "kapoera", name = "Kapoera", types = { "Fighting" }, hp = 50, atk = 95,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 237
  { file = "lippouti", name = "Lippouti", types = { "Ice", "Psychic" }, hp = 45, atk = 85,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 238
  { file = "elekid", name = "Élekid", types = { "Electric" }, hp = 45, atk = 65,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 239
  { file = "magby", name = "Magby", types = { "Fire" }, hp = 45, atk = 75,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 240
  { file = "ecremeuh", name = "Écrémeuh", types = { "Normal" }, hp = 95, atk = 80,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 241
  { file = "leuphorie", name = "Leuphorie", types = { "Normal" }, hp = 255, atk = 75,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 242
  { file = "raikou", name = "Raikou", types = { "Electric" }, hp = 90, atk = 115,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 243
  { file = "entei", name = "Entei", types = { "Fire" }, hp = 115, atk = 115,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 244
  { file = "suicune", name = "Suicune", types = { "Water" }, hp = 100, atk = 90,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 245
  { file = "embrylex", name = "Embrylex", types = { "Rock", "Ground" }, hp = 50, atk = 64,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 246
  { file = "ymphect", name = "Ymphect", types = { "Rock", "Ground" }, hp = 70, atk = 84,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 247
  { file = "tyranocif", name = "Tyranocif", types = { "Rock", "Dark" }, hp = 100, atk = 134,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 248
  { file = "lugia", name = "Lugia", types = { "Psychic", "Flying" }, hp = 106, atk = 90,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 249
  { file = "ho-oh", name = "Ho-Oh", types = { "Fire", "Flying" }, hp = 106, atk = 130,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 250
  { file = "celebi", name = "Celebi", types = { "Psychic", "Grass" }, hp = 100, atk = 100,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }, -- 251
}

_PF_NS.Roster = PokeFlyRoster
