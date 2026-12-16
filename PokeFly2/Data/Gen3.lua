-- Gen3.lua : 3e generation (#252 a #386, Rubis / Saphir / Emeraude) pour PokeFly V8.
-- GENERE par tools\gen3_donnees.py depuis PokeAPI (https://pokeapi.co) : ne pas modifier a la main.
-- Memes regles que la 2e generation de PokeFly 6.0 : Special = moyenne Att. Spe. / Def. Spe., types d'avant le type Fee,
-- attaques apprises par niveau en Emeraude (seulement celles que le moteur sait simuler), valeurs des attaques de 3e gen.
local _PF_ADDON, _PF_NS = ...
if type(_PF_NS) ~= "table" then _PF_NS = {} end
local R, D = _PF_NS.Roster, _PF_NS.Data
if type(R) ~= "table" or type(D) ~= "table" or not D.species or not D.moves then return end

-- ===== Attaques ajoutees (68) =====
-- k : effets speciaux du moteur V8 (hppower, fakeout, endeavor, focuspunch, refresh, healbell, psychup, bellydrum)
do
  D.moves[187] = { n = "Cognobidon", t = "Normal", p = 0, pp = 10, self = 1, k = "bellydrum" }
  D.moves[215] = { n = "Glas de Soin", t = "Normal", p = 0, pp = 5, k = "healbell" }
  D.moves[244] = { n = "Boost", t = "Normal", p = 0, pp = 10, k = "psychup" }
  D.moves[252] = { n = "Bluff", t = "Normal", p = 40, a = 100, pp = 10, fl = 100, pr = 3, k = "fakeout" }
  D.moves[253] = { n = "Brouhaha", t = "Normal", p = 50, a = 100, pp = 10 }
  D.moves[254] = { n = "Stockage", t = "Normal", p = 0, pp = 10, self = 1, sc = { { "def", 1 }, { "spc", 1 } } }
  D.moves[255] = { n = "Relâche", t = "Normal", p = 100, a = 100, pp = 10 }
  D.moves[256] = { n = "Avale", t = "Normal", p = 0, pp = 10, hl = 50 }
  D.moves[257] = { n = "Canicule", t = "Fire", p = 100, a = 90, pp = 10, st = "brn", ch = 10 }
  D.moves[260] = { n = "Flatterie", t = "Dark", p = 0, a = 100, pp = 15, st = "cnf", ch = 100, self = 0 }
  D.moves[261] = { n = "Feu Follet", t = "Fire", p = 0, a = 75, pp = 15, st = "brn", ch = 100 }
  D.moves[264] = { n = "Mitra-Poing", t = "Fighting", p = 150, a = 100, pp = 20, pr = -3, k = "focuspunch" }
  D.moves[265] = { n = "Stimulant", t = "Normal", p = 60, a = 100, pp = 10 }
  D.moves[267] = { n = "Force Nature", t = "Normal", p = 60, pp = 20 }
  D.moves[268] = { n = "Chargeur", t = "Electric", p = 0, pp = 20, self = 1, sc = { { "spc", 1 } } }
  D.moves[273] = { n = "Vœu", t = "Normal", p = 0, pp = 10, hl = 50 }
  D.moves[276] = { n = "Surpuissance", t = "Fighting", p = 120, a = 100, pp = 5, self = 1, sch = 100, sc = { { "atk", -1 }, { "def", -1 } } }
  D.moves[282] = { n = "Sabotage", t = "Dark", p = 20, a = 100, pp = 20 }
  D.moves[283] = { n = "Effort", t = "Normal", p = 0, a = 100, pp = 5, k = "endeavor" }
  D.moves[284] = { n = "Éruption", t = "Fire", p = 150, a = 100, pp = 5, k = "hppower" }
  D.moves[287] = { n = "Régénération", t = "Normal", p = 0, pp = 20, k = "refresh" }
  D.moves[292] = { n = "Cogne", t = "Fighting", p = 15, a = 100, pp = 20, h1 = 2, h2 = 5 }
  D.moves[294] = { n = "Lumi-Queue", t = "Bug", p = 0, pp = 20, self = 1, sc = { { "spc", 2 } } }
  D.moves[295] = { n = "Lumi-Éclat", t = "Psychic", p = 70, a = 100, pp = 5, self = 0, sch = 50, sc = { { "spc", -1 } } }
  D.moves[296] = { n = "Ball’Brume", t = "Psychic", p = 70, a = 100, pp = 5, self = 0, sch = 50, sc = { { "spc", -1 } } }
  D.moves[298] = { n = "Danse Folle", t = "Normal", p = 0, a = 100, pp = 20, st = "cnf", ch = 100 }
  D.moves[299] = { n = "Pied Brûleur", t = "Fire", p = 85, a = 90, pp = 10, st = "brn", ch = 10, hc = 1 }
  D.moves[301] = { n = "Ball’Glace", t = "Ice", p = 60, a = 90, pp = 20 }
  D.moves[302] = { n = "Poing Dard", t = "Grass", p = 60, a = 100, pp = 15, fl = 30 }
  D.moves[303] = { n = "Paresse", t = "Normal", p = 0, pp = 10, hl = 50 }
  D.moves[304] = { n = "Mégaphone", t = "Normal", p = 90, a = 100, pp = 10 }
  D.moves[305] = { n = "Crochet Venin", t = "Poison", p = 50, a = 100, pp = 15, st = "psn", ch = 30 }
  D.moves[306] = { n = "Éclate Griffe", t = "Normal", p = 75, a = 95, pp = 10, self = 0, sch = 50, sc = { { "def", -1 } } }
  D.moves[309] = { n = "Poing Météore", t = "Steel", p = 100, a = 85, pp = 10, self = 1, sch = 20, sc = { { "atk", 1 } } }
  D.moves[310] = { n = "Étonnement", t = "Ghost", p = 30, a = 100, pp = 15, fl = 30 }
  D.moves[311] = { n = "Ball’Météo", t = "Normal", p = 50, a = 100, pp = 10 }
  D.moves[312] = { n = "Aromathérapie", t = "Grass", p = 0, pp = 5, k = "healbell" }
  D.moves[313] = { n = "Croco Larme", t = "Dark", p = 0, a = 100, pp = 20, self = 0, sc = { { "spc", -2 } } }
  D.moves[317] = { n = "Tomberoche", t = "Rock", p = 50, a = 80, pp = 10, self = 0, sch = 100, sc = { { "spe", -1 } } }
  D.moves[318] = { n = "Vent Argenté", t = "Bug", p = 60, a = 100, pp = 5, self = 1, sch = 10, sc = { { "atk", 1 }, { "def", 1 }, { "spc", 1 }, { "spe", 1 } } }
  D.moves[319] = { n = "Strido-Son", t = "Steel", p = 0, a = 85, pp = 40, self = 0, sc = { { "spc", -2 } } }
  D.moves[320] = { n = "Siffl’Herbe", t = "Grass", p = 0, a = 55, pp = 15, st = "slp", ch = 100 }
  D.moves[321] = { n = "Chatouille", t = "Normal", p = 0, a = 100, pp = 20, self = 0, sc = { { "atk", -1 }, { "def", -1 } } }
  D.moves[322] = { n = "Force Cosmique", t = "Psychic", p = 0, pp = 20, self = 1, sc = { { "def", 1 }, { "spc", 1 } } }
  D.moves[323] = { n = "Giclédo", t = "Water", p = 150, a = 100, pp = 5, k = "hppower" }
  D.moves[324] = { n = "Rayon Signal", t = "Bug", p = 75, a = 100, pp = 15, st = "cnf", ch = 10 }
  D.moves[325] = { n = "Poing Ombre", t = "Ghost", p = 60, pp = 20 }
  D.moves[326] = { n = "Extrasenseur", t = "Psychic", p = 80, a = 100, pp = 30, fl = 10 }
  D.moves[327] = { n = "Stratopercut", t = "Fighting", p = 85, a = 90, pp = 15 }
  D.moves[328] = { n = "Tourbi-Sable", t = "Ground", p = 35, a = 85, pp = 15 }
  D.moves[329] = { n = "Glaciation", t = "Ice", p = 0, a = 30, pp = 5, k = "ohko" }
  D.moves[330] = { n = "Ocroupi", t = "Water", p = 95, a = 85, pp = 10, self = 0, sch = 30, sc = { { "acc", -1 } } }
  D.moves[332] = { n = "Aéropique", t = "Flying", p = 60, pp = 20 }
  D.moves[334] = { n = "Mur de Fer", t = "Steel", p = 0, pp = 15, self = 1, sc = { { "def", 2 } } }
  D.moves[336] = { n = "Grondement", t = "Normal", p = 0, pp = 40, self = 1, sc = { { "atk", 1 } } }
  D.moves[337] = { n = "Draco-Griffe", t = "Dragon", p = 80, a = 100, pp = 15 }
  D.moves[339] = { n = "Gonflette", t = "Fighting", p = 0, pp = 20, self = 1, sc = { { "atk", 1 }, { "def", 1 } } }
  D.moves[340] = { n = "Rebond", t = "Flying", p = 85, a = 85, pp = 5, st = "par", ch = 30 }
  D.moves[341] = { n = "Tir de Boue", t = "Ground", p = 55, a = 95, pp = 15, self = 0, sch = 100, sc = { { "spe", -1 } } }
  D.moves[342] = { n = "Queue-Poison", t = "Poison", p = 50, a = 100, pp = 25, st = "psn", ch = 10, hc = 1 }
  D.moves[343] = { n = "Implore", t = "Normal", p = 40, a = 100, pp = 40 }
  D.moves[345] = { n = "Feuille Magik", t = "Grass", p = 60, pp = 20 }
  D.moves[347] = { n = "Plénitude", t = "Psychic", p = 0, pp = 20, self = 1, sc = { { "spc", 1 } } }
  D.moves[348] = { n = "Lame Feuille", t = "Grass", p = 70, a = 100, pp = 15, hc = 1 }
  D.moves[349] = { n = "Danse Draco", t = "Dragon", p = 0, pp = 20, self = 1, sc = { { "atk", 1 }, { "spe", 1 } } }
  D.moves[350] = { n = "Boule Roc", t = "Rock", p = 25, a = 80, pp = 10, h1 = 2, h2 = 5 }
  D.moves[352] = { n = "Vibraqua", t = "Water", p = 60, a = 100, pp = 20, st = "cnf", ch = 20 }
  D.moves[353] = { n = "Vœu Destructeur", t = "Steel", p = 120, a = 85, pp = 5 }
end

-- ===== Especes =====
do
  R[252] = { file = "arcko", name = "Arcko", types = { "Grass" }, hp = 40, atk = 45,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[253] = { file = "massko", name = "Massko", types = { "Grass" }, hp = 50, atk = 65,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[254] = { file = "jungko", name = "Jungko", types = { "Grass" }, hp = 70, atk = 85,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[255] = { file = "poussifeu", name = "Poussifeu", types = { "Fire" }, hp = 45, atk = 60,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[256] = { file = "galifeu", name = "Galifeu", types = { "Fire", "Fighting" }, hp = 60, atk = 85,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[257] = { file = "brasegali", name = "Braségali", types = { "Fire", "Fighting" }, hp = 80, atk = 120,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[258] = { file = "gobou", name = "Gobou", types = { "Water" }, hp = 50, atk = 70,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[259] = { file = "flobio", name = "Flobio", types = { "Water", "Ground" }, hp = 70, atk = 85,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[260] = { file = "laggron", name = "Laggron", types = { "Water", "Ground" }, hp = 100, atk = 110,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[261] = { file = "medhyena", name = "Medhyèna", types = { "Dark" }, hp = 35, atk = 55,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[262] = { file = "grahyena", name = "Grahyèna", types = { "Dark" }, hp = 70, atk = 90,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[263] = { file = "zigzaton", name = "Zigzaton", types = { "Normal" }, hp = 38, atk = 30,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[264] = { file = "lineon", name = "Linéon", types = { "Normal" }, hp = 78, atk = 70,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[265] = { file = "chenipotte", name = "Chenipotte", types = { "Bug" }, hp = 45, atk = 45,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[266] = { file = "armulys", name = "Armulys", types = { "Bug" }, hp = 50, atk = 35,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[267] = { file = "charmillon", name = "Charmillon", types = { "Bug", "Flying" }, hp = 60, atk = 70,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[268] = { file = "blindalys", name = "Blindalys", types = { "Bug" }, hp = 50, atk = 35,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[269] = { file = "papinox", name = "Papinox", types = { "Bug", "Poison" }, hp = 60, atk = 50,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[270] = { file = "nenupiot", name = "Nénupiot", types = { "Water", "Grass" }, hp = 40, atk = 30,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[271] = { file = "lombre", name = "Lombre", types = { "Water", "Grass" }, hp = 60, atk = 50,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[272] = { file = "ludicolo", name = "Ludicolo", types = { "Water", "Grass" }, hp = 80, atk = 70,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[273] = { file = "grainipiot", name = "Grainipiot", types = { "Grass" }, hp = 40, atk = 40,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[274] = { file = "pifeuil", name = "Pifeuil", types = { "Grass", "Dark" }, hp = 70, atk = 70,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[275] = { file = "tengalice", name = "Tengalice", types = { "Grass", "Dark" }, hp = 90, atk = 100,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[276] = { file = "nirondelle", name = "Nirondelle", types = { "Normal", "Flying" }, hp = 40, atk = 55,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[277] = { file = "heledelle", name = "Hélédelle", types = { "Normal", "Flying" }, hp = 60, atk = 85,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[278] = { file = "goelise", name = "Goélise", types = { "Water", "Flying" }, hp = 40, atk = 30,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[279] = { file = "bekipan", name = "Bekipan", types = { "Water", "Flying" }, hp = 60, atk = 50,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[280] = { file = "tarsal", name = "Tarsal", types = { "Psychic" }, hp = 28, atk = 25,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[281] = { file = "kirlia", name = "Kirlia", types = { "Psychic" }, hp = 38, atk = 35,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[282] = { file = "gardevoir", name = "Gardevoir", types = { "Psychic" }, hp = 68, atk = 65,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[283] = { file = "arakdo", name = "Arakdo", types = { "Bug", "Water" }, hp = 40, atk = 30,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[284] = { file = "maskadra", name = "Maskadra", types = { "Bug", "Flying" }, hp = 70, atk = 60,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[285] = { file = "balignon", name = "Balignon", types = { "Grass" }, hp = 60, atk = 40,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[286] = { file = "chapignon", name = "Chapignon", types = { "Grass", "Fighting" }, hp = 60, atk = 130,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[287] = { file = "parecool", name = "Parecool", types = { "Normal" }, hp = 60, atk = 60,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[288] = { file = "vigoroth", name = "Vigoroth", types = { "Normal" }, hp = 80, atk = 80,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[289] = { file = "monaflemit", name = "Monaflèmit", types = { "Normal" }, hp = 150, atk = 160,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[290] = { file = "ningale", name = "Ningale", types = { "Bug", "Ground" }, hp = 31, atk = 45,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[291] = { file = "ninjask", name = "Ninjask", types = { "Bug", "Flying" }, hp = 61, atk = 90,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[292] = { file = "munja", name = "Munja", types = { "Bug", "Ghost" }, hp = 1, atk = 90,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[293] = { file = "chuchmur", name = "Chuchmur", types = { "Normal" }, hp = 64, atk = 51,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[294] = { file = "ramboum", name = "Ramboum", types = { "Normal" }, hp = 84, atk = 71,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[295] = { file = "brouhabam", name = "Brouhabam", types = { "Normal" }, hp = 104, atk = 91,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[296] = { file = "makuhita", name = "Makuhita", types = { "Fighting" }, hp = 72, atk = 60,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[297] = { file = "hariyama", name = "Hariyama", types = { "Fighting" }, hp = 144, atk = 120,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[298] = { file = "azurill", name = "Azurill", types = { "Normal" }, hp = 50, atk = 20,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[299] = { file = "tarinor", name = "Tarinor", types = { "Rock" }, hp = 30, atk = 45,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[300] = { file = "skitty", name = "Skitty", types = { "Normal" }, hp = 50, atk = 45,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[301] = { file = "delcatty", name = "Delcatty", types = { "Normal" }, hp = 70, atk = 65,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[302] = { file = "tenefix", name = "Ténéfix", types = { "Dark", "Ghost" }, hp = 50, atk = 75,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[303] = { file = "mysdibule", name = "Mysdibule", types = { "Steel" }, hp = 50, atk = 85,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[304] = { file = "galekid", name = "Galekid", types = { "Steel", "Rock" }, hp = 50, atk = 70,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[305] = { file = "galegon", name = "Galegon", types = { "Steel", "Rock" }, hp = 60, atk = 90,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[306] = { file = "galeking", name = "Galeking", types = { "Steel", "Rock" }, hp = 70, atk = 110,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[307] = { file = "meditikka", name = "Méditikka", types = { "Fighting", "Psychic" }, hp = 30, atk = 40,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[308] = { file = "charmina", name = "Charmina", types = { "Fighting", "Psychic" }, hp = 60, atk = 60,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[309] = { file = "dynavolt", name = "Dynavolt", types = { "Electric" }, hp = 40, atk = 45,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[310] = { file = "elecsprint", name = "Élecsprint", types = { "Electric" }, hp = 70, atk = 75,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[311] = { file = "posipi", name = "Posipi", types = { "Electric" }, hp = 60, atk = 50,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[312] = { file = "negapi", name = "Négapi", types = { "Electric" }, hp = 60, atk = 40,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[313] = { file = "muciole", name = "Muciole", types = { "Bug" }, hp = 65, atk = 73,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[314] = { file = "lumivole", name = "Lumivole", types = { "Bug" }, hp = 65, atk = 47,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[315] = { file = "roselia", name = "Rosélia", types = { "Grass", "Poison" }, hp = 50, atk = 60,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[316] = { file = "gloupti", name = "Gloupti", types = { "Poison" }, hp = 70, atk = 43,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[317] = { file = "avaltout", name = "Avaltout", types = { "Poison" }, hp = 100, atk = 73,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[318] = { file = "carvanha", name = "Carvanha", types = { "Water", "Dark" }, hp = 45, atk = 90,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[319] = { file = "sharpedo", name = "Sharpedo", types = { "Water", "Dark" }, hp = 70, atk = 120,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[320] = { file = "wailmer", name = "Wailmer", types = { "Water" }, hp = 130, atk = 70,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[321] = { file = "wailord", name = "Wailord", types = { "Water" }, hp = 170, atk = 90,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[322] = { file = "chamallot", name = "Chamallot", types = { "Fire", "Ground" }, hp = 60, atk = 60,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[323] = { file = "camerupt", name = "Camérupt", types = { "Fire", "Ground" }, hp = 70, atk = 100,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[324] = { file = "chartor", name = "Chartor", types = { "Fire" }, hp = 70, atk = 85,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[325] = { file = "spoink", name = "Spoink", types = { "Psychic" }, hp = 60, atk = 25,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[326] = { file = "groret", name = "Groret", types = { "Psychic" }, hp = 80, atk = 45,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[327] = { file = "spinda", name = "Spinda", types = { "Normal" }, hp = 60, atk = 60,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[328] = { file = "kraknoix", name = "Kraknoix", types = { "Ground" }, hp = 45, atk = 100,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[329] = { file = "vibraninf", name = "Vibraninf", types = { "Ground", "Dragon" }, hp = 50, atk = 70,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[330] = { file = "libegon", name = "Libégon", types = { "Ground", "Dragon" }, hp = 80, atk = 100,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[331] = { file = "cacnea", name = "Cacnea", types = { "Grass" }, hp = 50, atk = 85,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[332] = { file = "cacturne", name = "Cacturne", types = { "Grass", "Dark" }, hp = 70, atk = 115,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[333] = { file = "tylton", name = "Tylton", types = { "Normal", "Flying" }, hp = 45, atk = 40,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[334] = { file = "altaria", name = "Altaria", types = { "Dragon", "Flying" }, hp = 75, atk = 70,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[335] = { file = "mangriff", name = "Mangriff", types = { "Normal" }, hp = 73, atk = 115,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[336] = { file = "seviper", name = "Séviper", types = { "Poison" }, hp = 73, atk = 100,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[337] = { file = "seleroc", name = "Séléroc", types = { "Rock", "Psychic" }, hp = 90, atk = 55,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[338] = { file = "solaroc", name = "Solaroc", types = { "Rock", "Psychic" }, hp = 90, atk = 95,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[339] = { file = "barloche", name = "Barloche", types = { "Water", "Ground" }, hp = 50, atk = 48,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[340] = { file = "barbicha", name = "Barbicha", types = { "Water", "Ground" }, hp = 110, atk = 78,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[341] = { file = "ecrapince", name = "Écrapince", types = { "Water" }, hp = 43, atk = 80,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[342] = { file = "colhomard", name = "Colhomard", types = { "Water", "Dark" }, hp = 63, atk = 120,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[343] = { file = "balbuto", name = "Balbuto", types = { "Ground", "Psychic" }, hp = 40, atk = 40,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[344] = { file = "kaorine", name = "Kaorine", types = { "Ground", "Psychic" }, hp = 60, atk = 70,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[345] = { file = "lilia", name = "Lilia", types = { "Rock", "Grass" }, hp = 66, atk = 41,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[346] = { file = "vacilys", name = "Vacilys", types = { "Rock", "Grass" }, hp = 86, atk = 81,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[347] = { file = "anorith", name = "Anorith", types = { "Rock", "Bug" }, hp = 45, atk = 95,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[348] = { file = "armaldo", name = "Armaldo", types = { "Rock", "Bug" }, hp = 75, atk = 125,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[349] = { file = "barpau", name = "Barpau", types = { "Water" }, hp = 20, atk = 15,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[350] = { file = "milobellus", name = "Milobellus", types = { "Water" }, hp = 95, atk = 60,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[351] = { file = "morpheo", name = "Morphéo", types = { "Normal" }, hp = 70, atk = 70,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[352] = { file = "kecleon", name = "Kecleon", types = { "Normal" }, hp = 60, atk = 90,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[353] = { file = "polichombr", name = "Polichombr", types = { "Ghost" }, hp = 44, atk = 75,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[354] = { file = "branette", name = "Branette", types = { "Ghost" }, hp = 64, atk = 115,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[355] = { file = "skelenox", name = "Skelénox", types = { "Ghost" }, hp = 20, atk = 40,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[356] = { file = "teraclope", name = "Téraclope", types = { "Ghost" }, hp = 40, atk = 70,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[357] = { file = "tropius", name = "Tropius", types = { "Grass", "Flying" }, hp = 99, atk = 68,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[358] = { file = "eoko", name = "Éoko", types = { "Psychic" }, hp = 75, atk = 50,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[359] = { file = "absol", name = "Absol", types = { "Dark" }, hp = 65, atk = 130,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[360] = { file = "okeoke", name = "Okéoké", types = { "Psychic" }, hp = 95, atk = 23,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[361] = { file = "stalgamin", name = "Stalgamin", types = { "Ice" }, hp = 50, atk = 50,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[362] = { file = "oniglali", name = "Oniglali", types = { "Ice" }, hp = 80, atk = 80,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[363] = { file = "obalie", name = "Obalie", types = { "Ice", "Water" }, hp = 70, atk = 40,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[364] = { file = "phogleur", name = "Phogleur", types = { "Ice", "Water" }, hp = 90, atk = 60,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[365] = { file = "kaimorse", name = "Kaimorse", types = { "Ice", "Water" }, hp = 110, atk = 80,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[366] = { file = "coquiperl", name = "Coquiperl", types = { "Water" }, hp = 35, atk = 64,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[367] = { file = "serpang", name = "Serpang", types = { "Water" }, hp = 55, atk = 104,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[368] = { file = "rosabyss", name = "Rosabyss", types = { "Water" }, hp = 55, atk = 84,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[369] = { file = "relicanth", name = "Relicanth", types = { "Water", "Rock" }, hp = 100, atk = 90,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[370] = { file = "lovdisc", name = "Lovdisc", types = { "Water" }, hp = 43, atk = 30,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[371] = { file = "draby", name = "Draby", types = { "Dragon" }, hp = 45, atk = 75,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[372] = { file = "drackhaus", name = "Drackhaus", types = { "Dragon" }, hp = 65, atk = 95,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[373] = { file = "drattak", name = "Drattak", types = { "Dragon", "Flying" }, hp = 95, atk = 135,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[374] = { file = "terhal", name = "Terhal", types = { "Steel", "Psychic" }, hp = 40, atk = 55,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[375] = { file = "metang", name = "Métang", types = { "Steel", "Psychic" }, hp = 60, atk = 75,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[376] = { file = "metalosse", name = "Métalosse", types = { "Steel", "Psychic" }, hp = 80, atk = 135,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[377] = { file = "regirock", name = "Regirock", types = { "Rock" }, hp = 80, atk = 100,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[378] = { file = "regice", name = "Regice", types = { "Ice" }, hp = 80, atk = 50,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[379] = { file = "registeel", name = "Registeel", types = { "Steel" }, hp = 80, atk = 75,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[380] = { file = "latias", name = "Latias", types = { "Dragon", "Psychic" }, hp = 80, atk = 80,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[381] = { file = "latios", name = "Latios", types = { "Dragon", "Psychic" }, hp = 80, atk = 90,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[382] = { file = "kyogre", name = "Kyogre", types = { "Water" }, hp = 100, atk = 100,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[383] = { file = "groudon", name = "Groudon", types = { "Ground" }, hp = 100, atk = 150,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[384] = { file = "rayquaza", name = "Rayquaza", types = { "Dragon", "Flying" }, hp = 105, atk = 150,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[385] = { file = "jirachi", name = "Jirachi", types = { "Steel", "Psychic" }, hp = 100, atk = 100,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  R[386] = { file = "deoxys", name = "Deoxys", types = { "Psychic" }, hp = 50, atk = 150,
    moves = { { name = "Charge", type = "Normal", power = 40 } } }
  D.species[252] = { s = { 40, 45, 35, 70, 60 }, cr = 45, gr = "ms", xp = 62, wt = 50, from = nil,
    learn = { 1, 1, 1, 43, 6, 71, 11, 98, 16, 228, 21, 103, 26, 72, 31, 97, 36, 21, 46, 202 },
    evo = { { to = 253, lvl = 16 } } } -- Arcko
  D.species[253] = { s = { 50, 65, 45, 95, 75 }, cr = 45, gr = "ms", xp = 142, wt = 216, from = 252,
    learn = { 1, 1, 1, 43, 1, 71, 1, 98, 6, 71, 11, 98, 16, 210, 17, 228, 23, 103, 29, 348, 35, 97, 41, 21, 53, 206 },
    evo = { { to = 254, lvl = 36 } } } -- Massko
  D.species[254] = { s = { 70, 85, 65, 120, 95 }, cr = 45, gr = "ms", xp = 239, wt = 522, from = 253,
    learn = { 1, 1, 1, 43, 1, 71, 1, 98, 6, 71, 11, 98, 16, 210, 17, 228, 23, 103, 29, 348, 35, 97, 43, 21, 59, 206 },
    evo = {  } } -- Jungko
  D.species[255] = { s = { 45, 60, 40, 45, 60 }, cr = 45, gr = "ms", xp = 62, wt = 25, from = nil,
    learn = { 1, 10, 1, 45, 7, 116, 10, 52, 16, 64, 19, 28, 25, 83, 28, 98, 34, 163, 37, 119, 43, 53 },
    evo = { { to = 256, lvl = 16 } } } -- Poussifeu
  D.species[256] = { s = { 60, 85, 60, 55, 73 }, cr = 45, gr = "ms", xp = 142, wt = 195, from = 255,
    learn = { 1, 10, 1, 45, 1, 52, 1, 116, 7, 116, 13, 52, 16, 24, 17, 64, 21, 28, 28, 339, 32, 98, 39, 163, 43, 119, 50, 327 },
    evo = { { to = 257, lvl = 36 } } } -- Galifeu
  D.species[257] = { s = { 80, 120, 70, 80, 90 }, cr = 45, gr = "ms", xp = 239, wt = 520, from = 256,
    learn = { 1, 7, 1, 10, 1, 45, 1, 52, 1, 116, 7, 116, 13, 52, 16, 24, 17, 64, 21, 28, 28, 339, 32, 98, 36, 299, 42, 163, 49, 119, 59, 327 },
    evo = {  } } -- Braségali
  D.species[258] = { s = { 50, 70, 50, 40, 50 }, cr = 45, gr = "ms", xp = 62, wt = 76, from = nil,
    learn = { 1, 33, 1, 45, 6, 189, 10, 55, 15, 117, 28, 36, 33, 250, 42, 56, 46, 283 },
    evo = { { to = 259, lvl = 16 } } } -- Gobou
  D.species[259] = { s = { 70, 85, 70, 50, 65 }, cr = 45, gr = "ms", xp = 142, wt = 280, from = 258,
    learn = { 1, 33, 1, 45, 1, 55, 1, 189, 6, 189, 10, 55, 15, 117, 16, 341, 31, 36, 37, 330, 46, 89, 53, 283 },
    evo = { { to = 260, lvl = 36 } } } -- Flobio
  D.species[260] = { s = { 100, 110, 90, 60, 88 }, cr = 45, gr = "ms", xp = 241, wt = 819, from = 259,
    learn = { 1, 33, 1, 45, 1, 55, 1, 189, 6, 189, 10, 55, 15, 117, 16, 341, 31, 36, 39, 330, 52, 89, 61, 283 },
    evo = {  } } -- Laggron
  D.species[261] = { s = { 35, 55, 35, 35, 30 }, cr = 255, gr = "mf", xp = 56, wt = 136, from = nil,
    learn = { 1, 33, 5, 336, 9, 28, 13, 44, 21, 46, 25, 207, 29, 184, 33, 36, 41, 242, 45, 168 },
    evo = { { to = 262, lvl = 18 } } } -- Medhyèna
  D.species[262] = { s = { 70, 90, 70, 70, 60 }, cr = 127, gr = "mf", xp = 147, wt = 370, from = 261,
    learn = { 1, 28, 1, 33, 1, 44, 1, 336, 5, 336, 9, 28, 13, 44, 22, 46, 27, 207, 32, 184, 37, 36, 47, 242, 52, 168 },
    evo = {  } } -- Grahyèna
  D.species[263] = { s = { 38, 30, 41, 60, 36 }, cr = 255, gr = "mf", xp = 56, wt = 175, from = nil,
    learn = { 1, 33, 1, 45, 5, 39, 9, 29, 13, 28, 25, 42, 29, 343, 33, 175, 37, 156, 41, 187 },
    evo = { { to = 264, lvl = 20 } } } -- Zigzaton
  D.species[264] = { s = { 78, 70, 61, 100, 56 }, cr = 90, gr = "mf", xp = 147, wt = 325, from = 263,
    learn = { 1, 29, 1, 33, 1, 39, 1, 45, 5, 39, 9, 29, 13, 28, 29, 154, 35, 343, 41, 163, 47, 156, 53, 187 },
    evo = {  } } -- Linéon
  D.species[265] = { s = { 45, 45, 35, 20, 25 }, cr = 255, gr = "mf", xp = 56, wt = 36, from = nil,
    learn = { 1, 33, 1, 81, 5, 40 },
    evo = { { to = 266, lvl = 7, split = 0 }, { to = 268, lvl = 7, split = 1 } } } -- Chenipotte
  D.species[266] = { s = { 50, 35, 55, 15, 25 }, cr = 120, gr = "mf", xp = 72, wt = 100, from = 265,
    learn = { 1, 106, 7, 106 },
    evo = { { to = 267, lvl = 10 } } } -- Armulys
  D.species[267] = { s = { 60, 70, 50, 65, 75 }, cr = 45, gr = "mf", xp = 178, wt = 284, from = 266,
    learn = { 1, 71, 10, 71, 13, 16, 17, 78, 20, 234, 24, 72, 27, 18, 34, 318, 38, 202 },
    evo = {  } } -- Charmillon
  D.species[268] = { s = { 50, 35, 55, 15, 25 }, cr = 120, gr = "mf", xp = 72, wt = 115, from = 265,
    learn = { 1, 106, 7, 106 },
    evo = { { to = 269, lvl = 10 } } } -- Blindalys
  D.species[269] = { s = { 60, 50, 70, 65, 70 }, cr = 45, gr = "mf", xp = 173, wt = 316, from = 268,
    learn = { 1, 93, 10, 93, 13, 16, 20, 236, 24, 60, 27, 18, 31, 113, 34, 318, 38, 92 },
    evo = {  } } -- Papinox
  D.species[270] = { s = { 40, 30, 30, 30, 45 }, cr = 255, gr = "ms", xp = 44, wt = 26, from = nil,
    learn = { 1, 310, 3, 45, 7, 71, 13, 267, 21, 54, 43, 72 },
    evo = { { to = 271, lvl = 14 } } } -- Nénupiot
  D.species[271] = { s = { 60, 50, 50, 50, 65 }, cr = 120, gr = "ms", xp = 119, wt = 325, from = 270,
    learn = { 1, 310, 3, 45, 7, 71, 13, 267, 19, 252, 25, 154, 37, 168, 43, 253, 49, 56 },
    evo = { { to = 272, item = "eau" } } } -- Lombre
  D.species[272] = { s = { 80, 70, 70, 70, 95 }, cr = 45, gr = "ms", xp = 216, wt = 550, from = 271,
    learn = { 1, 45, 1, 71, 1, 267, 1, 310 },
    evo = {  } } -- Ludicolo
  D.species[273] = { s = { 40, 40, 50, 30, 30 }, cr = 255, gr = "ms", xp = 44, wt = 40, from = nil,
    learn = { 1, 117, 3, 106, 7, 74, 13, 267, 21, 235, 43, 153 },
    evo = { { to = 274, lvl = 14 } } } -- Grainipiot
  D.species[274] = { s = { 70, 70, 40, 60, 50 }, cr = 120, gr = "ms", xp = 119, wt = 280, from = 273,
    learn = { 1, 1, 3, 106, 7, 74, 13, 267, 19, 252, 31, 185, 37, 13, 43, 207, 49, 326 },
    evo = { { to = 275, item = "plante" } } } -- Pifeuil
  D.species[275] = { s = { 90, 100, 60, 80, 75 }, cr = 45, gr = "ms", xp = 216, wt = 596, from = 274,
    learn = { 1, 1, 1, 74, 1, 106, 1, 267 },
    evo = {  } } -- Tengalice
  D.species[276] = { s = { 40, 55, 30, 85, 30 }, cr = 200, gr = "ms", xp = 54, wt = 23, from = nil,
    learn = { 1, 45, 1, 64, 4, 116, 8, 98, 13, 17, 19, 104, 26, 283, 34, 332, 43, 97 },
    evo = { { to = 277, lvl = 22 } } } -- Nirondelle
  D.species[277] = { s = { 60, 85, 60, 125, 63 }, cr = 45, gr = "ms", xp = 159, wt = 198, from = 276,
    learn = { 1, 45, 1, 64, 1, 98, 1, 116, 4, 116, 8, 98, 13, 17, 19, 104, 28, 283, 38, 332, 49, 97 },
    evo = {  } } -- Hélédelle
  D.species[278] = { s = { 40, 30, 30, 85, 43 }, cr = 190, gr = "mf", xp = 54, wt = 95, from = nil,
    learn = { 1, 45, 1, 55, 7, 48, 13, 17, 21, 54, 31, 98, 43, 228, 55, 97 },
    evo = { { to = 279, lvl = 25 } } } -- Goélise
  D.species[279] = { s = { 60, 50, 100, 65, 83 }, cr = 45, gr = "mf", xp = 154, wt = 280, from = 278,
    learn = { 1, 17, 1, 45, 1, 55, 3, 55, 7, 48, 13, 17, 21, 54, 33, 254, 33, 256, 47, 255, 61, 56 },
    evo = {  } } -- Bekipan
  D.species[280] = { s = { 28, 25, 25, 40, 40 }, cr = 235, gr = "s", xp = 40, wt = 66, from = nil,
    learn = { 1, 45, 6, 93, 11, 104, 16, 100, 21, 347, 26, 94, 36, 248, 41, 95, 46, 138 },
    evo = { { to = 281, lvl = 20 } } } -- Tarsal
  D.species[281] = { s = { 38, 35, 35, 50, 60 }, cr = 120, gr = "s", xp = 97, wt = 202, from = 280,
    learn = { 1, 45, 1, 93, 1, 100, 1, 104, 6, 93, 11, 104, 16, 100, 21, 347, 26, 94, 40, 248, 47, 95, 54, 138 },
    evo = { { to = 282, lvl = 30 } } } -- Kirlia
  D.species[282] = { s = { 68, 65, 65, 80, 120 }, cr = 45, gr = "s", xp = 233, wt = 484, from = 281,
    learn = { 1, 45, 1, 93, 1, 100, 1, 104, 6, 93, 11, 104, 16, 100, 21, 347, 26, 94, 42, 248, 51, 95, 60, 138 },
    evo = {  } } -- Gardevoir
  D.species[283] = { s = { 40, 30, 32, 65, 51 }, cr = 200, gr = "mf", xp = 54, wt = 17, from = nil,
    learn = { 1, 145, 7, 98, 13, 230, 25, 61, 31, 97, 37, 54, 37, 114 },
    evo = { { to = 284, lvl = 22 } } } -- Arakdo
  D.species[284] = { s = { 70, 60, 62, 80, 91 }, cr = 75, gr = "mf", xp = 159, wt = 36, from = 283,
    learn = { 1, 98, 1, 145, 1, 230, 7, 98, 13, 230, 26, 16, 33, 184, 40, 78, 47, 318, 53, 18 },
    evo = {  } } -- Maskadra
  D.species[285] = { s = { 60, 40, 60, 35, 50 }, cr = 255, gr = "fl", xp = 59, wt = 45, from = nil,
    learn = { 1, 71, 4, 33, 7, 78, 10, 73, 16, 72, 22, 29, 28, 77, 36, 74, 45, 202, 54, 147 },
    evo = { { to = 286, lvl = 23 } } } -- Balignon
  D.species[286] = { s = { 60, 130, 80, 70, 60 }, cr = 90, gr = "fl", xp = 161, wt = 392, from = 285,
    learn = { 1, 33, 1, 71, 1, 73, 1, 78, 4, 33, 7, 78, 10, 73, 16, 72, 22, 29, 23, 183, 28, 68, 36, 327, 54, 223 },
    evo = {  } } -- Chapignon
  D.species[287] = { s = { 60, 60, 60, 30, 35 }, cr = 255, gr = "s", xp = 56, wt = 240, from = nil,
    learn = { 1, 10, 13, 303, 19, 185, 25, 133, 31, 343, 37, 68, 43, 175 },
    evo = { { to = 288, lvl = 18 } } } -- Parecool
  D.species[288] = { s = { 80, 80, 80, 90, 55 }, cr = 120, gr = "s", xp = 154, wt = 465, from = 287,
    learn = { 1, 10, 1, 116, 1, 253, 13, 253, 19, 154, 31, 163, 37, 68, 43, 264, 49, 179 },
    evo = { { to = 289, lvl = 36 } } } -- Vigoroth
  D.species[289] = { s = { 150, 160, 100, 100, 80 }, cr = 45, gr = "s", xp = 252, wt = 1305, from = 288,
    learn = { 1, 10, 1, 303, 13, 303, 19, 185, 25, 133, 31, 343, 36, 207, 37, 68, 43, 175 },
    evo = {  } } -- Monaflèmit
  D.species[290] = { s = { 31, 45, 90, 40, 30 }, cr = 255, gr = "e", xp = 53, wt = 55, from = nil,
    learn = { 1, 10, 1, 106, 5, 141, 9, 28, 14, 154, 25, 206, 31, 189, 38, 232, 45, 91 },
    evo = { { to = 291, lvl = 20 }, { to = 292, shed = true } } } -- Ningale
  D.species[291] = { s = { 61, 90, 45, 160, 50 }, cr = 120, gr = "e", xp = 160, wt = 120, from = 290,
    learn = { 1, 10, 1, 28, 1, 106, 1, 141, 5, 141, 9, 28, 14, 154, 20, 103, 20, 104, 20, 210, 25, 14, 31, 163, 38, 97 },
    evo = {  } } -- Ninjask
  D.species[292] = { s = { 1, 90, 45, 40, 30 }, cr = 45, gr = "e", xp = 83, wt = 12, from = 290,
    learn = { 1, 10, 1, 106, 5, 141, 9, 28, 14, 154, 31, 109, 38, 247 },
    evo = {  } } -- Munja
  D.species[293] = { s = { 64, 51, 23, 28, 37 }, cr = 190, gr = "ms", xp = 48, wt = 163, from = nil,
    learn = { 1, 1, 5, 253, 11, 310, 15, 336, 21, 48, 25, 23, 31, 103, 35, 46, 41, 156, 45, 304 },
    evo = { { to = 294, lvl = 20 } } } -- Chuchmur
  D.species[294] = { s = { 84, 71, 43, 48, 57 }, cr = 120, gr = "ms", xp = 126, wt = 405, from = 293,
    learn = { 1, 1, 1, 253, 1, 310, 1, 336, 5, 253, 11, 310, 15, 336, 23, 48, 29, 23, 37, 103, 43, 46, 51, 156, 57, 304 },
    evo = { { to = 295, lvl = 40 } } } -- Ramboum
  D.species[295] = { s = { 104, 91, 63, 68, 82 }, cr = 45, gr = "ms", xp = 221, wt = 840, from = 294,
    learn = { 1, 1, 1, 253, 1, 310, 1, 336, 5, 253, 11, 310, 15, 336, 23, 48, 29, 23, 37, 103, 40, 63, 45, 46, 55, 156, 63, 304 },
    evo = {  } } -- Brouhabam
  D.species[296] = { s = { 72, 60, 30, 25, 25 }, cr = 180, gr = "fl", xp = 47, wt = 864, from = nil,
    learn = { 1, 33, 1, 116, 4, 28, 10, 292, 13, 233, 19, 252, 22, 18, 28, 282, 31, 265, 37, 187, 46, 69, 49, 179 },
    evo = { { to = 297, lvl = 24 } } } -- Makuhita
  D.species[297] = { s = { 144, 120, 60, 50, 50 }, cr = 200, gr = "fl", xp = 166, wt = 2538, from = 296,
    learn = { 1, 28, 1, 33, 1, 116, 1, 292, 4, 28, 10, 292, 13, 233, 19, 252, 22, 18, 29, 282, 33, 265, 40, 187, 51, 69, 55, 179 },
    evo = {  } } -- Hariyama
  D.species[298] = { s = { 50, 20, 40, 20, 30 }, cr = 150, gr = "f", xp = 38, wt = 20, from = nil,
    learn = { 1, 150, 3, 204, 6, 39, 10, 145, 15, 21, 21, 55 },
    evo = { { to = 183, happy = 160 } } } -- Azurill
  D.species[299] = { s = { 30, 45, 135, 30, 68 }, cr = 255, gr = "mf", xp = 75, wt = 970, from = nil,
    learn = { 1, 33, 7, 106, 13, 88, 22, 86, 28, 157, 37, 156, 43, 192 },
    evo = {  } } -- Tarinor
  D.species[300] = { s = { 50, 45, 45, 50, 35 }, cr = 255, gr = "f", xp = 52, wt = 110, from = nil,
    learn = { 1, 33, 1, 45, 3, 39, 13, 47, 15, 3, 25, 204, 27, 185, 31, 343, 37, 215, 39, 38 },
    evo = { { to = 301, item = "lune" } } } -- Skitty
  D.species[301] = { s = { 70, 65, 65, 90, 55 }, cr = 60, gr = "f", xp = 140, wt = 326, from = 300,
    learn = { 1, 3, 1, 45, 1, 47 },
    evo = {  } } -- Delcatty
  D.species[302] = { s = { 50, 75, 75, 50, 65 }, cr = 45, gr = "ms", xp = 133, wt = 110, from = nil,
    learn = { 1, 10, 1, 43, 9, 101, 13, 310, 17, 154, 21, 252, 29, 185, 33, 282, 37, 109, 41, 247 },
    evo = {  } } -- Ténéfix
  D.species[303] = { s = { 50, 85, 85, 50, 55 }, cr = 45, gr = "f", xp = 133, wt = 115, from = nil,
    learn = { 1, 310, 6, 313, 11, 44, 16, 230, 21, 11, 26, 185, 36, 242, 41, 334, 46, 254, 46, 255, 46, 256 },
    evo = {  } } -- Mysdibule
  D.species[304] = { s = { 50, 70, 100, 30, 40 }, cr = 180, gr = "s", xp = 66, wt = 600, from = nil,
    learn = { 1, 33, 4, 106, 7, 189, 10, 29, 13, 232, 17, 334, 21, 46, 25, 36, 29, 231, 39, 319, 44, 38 },
    evo = { { to = 305, lvl = 32 } } } -- Galekid
  D.species[305] = { s = { 60, 90, 140, 40, 50 }, cr = 90, gr = "s", xp = 151, wt = 1200, from = 304,
    learn = { 1, 29, 1, 33, 1, 106, 1, 189, 4, 106, 7, 189, 10, 29, 13, 232, 17, 334, 21, 46, 25, 36, 29, 231, 45, 319, 53, 38 },
    evo = { { to = 306, lvl = 42 } } } -- Galegon
  D.species[306] = { s = { 70, 110, 180, 50, 60 }, cr = 45, gr = "s", xp = 239, wt = 3600, from = 305,
    learn = { 1, 29, 1, 33, 1, 106, 1, 189, 4, 106, 7, 189, 10, 29, 13, 232, 17, 334, 21, 46, 25, 36, 29, 231, 50, 319, 63, 38 },
    evo = {  } } -- Galeking
  D.species[307] = { s = { 30, 40, 55, 60, 48 }, cr = 180, gr = "mf", xp = 56, wt = 112, from = nil,
    learn = { 1, 117, 4, 96, 9, 93, 18, 237, 28, 347, 32, 136, 38, 244, 42, 179, 48, 105 },
    evo = { { to = 308, lvl = 37 } } } -- Méditikka
  D.species[308] = { s = { 60, 60, 75, 80, 68 }, cr = 90, gr = "mf", xp = 144, wt = 315, from = 307,
    learn = { 1, 7, 1, 8, 1, 9, 1, 93, 1, 96, 1, 117, 4, 96, 9, 93, 18, 237, 28, 347, 32, 136, 40, 244, 46, 179, 54, 105 },
    evo = {  } } -- Charmina
  D.species[309] = { s = { 40, 45, 40, 65, 53 }, cr = 120, gr = "s", xp = 59, wt = 152, from = nil,
    learn = { 1, 33, 4, 86, 9, 43, 12, 336, 17, 98, 20, 209, 28, 46, 33, 44, 36, 87, 41, 268 },
    evo = { { to = 310, lvl = 26 } } } -- Dynavolt
  D.species[310] = { s = { 70, 75, 60, 105, 83 }, cr = 45, gr = "s", xp = 166, wt = 402, from = 309,
    learn = { 1, 33, 1, 43, 1, 86, 1, 336, 4, 86, 9, 43, 12, 336, 17, 98, 20, 209, 31, 46, 39, 44, 45, 87, 53, 268 },
    evo = {  } } -- Élecsprint
  D.species[311] = { s = { 60, 50, 40, 95, 80 }, cr = 200, gr = "mf", xp = 142, wt = 42, from = nil,
    learn = { 1, 45, 4, 86, 10, 98, 19, 209, 28, 313, 31, 268, 37, 87, 47, 97 },
    evo = {  } } -- Posipi
  D.species[312] = { s = { 60, 40, 50, 95, 80 }, cr = 200, gr = "mf", xp = 142, wt = 42, from = nil,
    learn = { 1, 45, 4, 86, 10, 98, 19, 209, 28, 204, 31, 268, 37, 87, 47, 97 },
    evo = {  } } -- Négapi
  D.species[313] = { s = { 65, 73, 75, 85, 66 }, cr = 150, gr = "e", xp = 151, wt = 177, from = nil,
    learn = { 1, 33, 5, 109, 9, 104, 13, 236, 17, 98, 21, 294, 25, 324, 37, 38 },
    evo = {  } } -- Muciole
  D.species[314] = { s = { 65, 47, 75, 85, 79 }, cr = 150, gr = "fl", xp = 151, wt = 177, from = nil,
    learn = { 1, 33, 5, 230, 9, 204, 13, 236, 17, 98, 21, 273, 29, 260, 37, 343 },
    evo = {  } } -- Lumivole
  D.species[315] = { s = { 50, 60, 45, 65, 90 }, cr = 150, gr = "ms", xp = 140, wt = 20, from = nil,
    learn = { 1, 71, 5, 74, 9, 40, 13, 78, 17, 72, 21, 73, 25, 345, 29, 320, 33, 202, 37, 230, 45, 92, 49, 80, 53, 312, 57, 235 },
    evo = {  } } -- Rosélia
  D.species[316] = { s = { 70, 43, 53, 40, 48 }, cr = 225, gr = "fl", xp = 60, wt = 103, from = nil,
    learn = { 1, 1, 9, 139, 14, 124, 17, 133, 28, 92, 34, 254, 34, 255, 34, 256, 39, 188 },
    evo = { { to = 317, lvl = 26 } } } -- Gloupti
  D.species[317] = { s = { 100, 73, 83, 55, 78 }, cr = 75, gr = "fl", xp = 163, wt = 800, from = 316,
    learn = { 1, 1, 1, 124, 1, 139, 9, 139, 14, 124, 17, 133, 26, 34, 31, 92, 40, 254, 40, 255, 40, 256, 48, 188 },
    evo = {  } } -- Avaltout
  D.species[318] = { s = { 45, 90, 20, 65, 43 }, cr = 225, gr = "s", xp = 61, wt = 208, from = nil,
    learn = { 1, 43, 1, 44, 7, 99, 13, 116, 16, 184, 22, 242, 28, 103, 31, 36, 37, 207, 43, 97 },
    evo = { { to = 319, lvl = 30 } } } -- Carvanha
  D.species[319] = { s = { 70, 120, 40, 95, 68 }, cr = 60, gr = "s", xp = 161, wt = 888, from = 318,
    learn = { 1, 43, 1, 44, 1, 99, 1, 116, 7, 99, 13, 116, 16, 184, 22, 242, 28, 103, 33, 163, 43, 207, 48, 130, 53, 97 },
    evo = {  } } -- Sharpedo
  D.species[320] = { s = { 130, 70, 35, 60, 53 }, cr = 125, gr = "fl", xp = 80, wt = 1300, from = nil,
    learn = { 1, 150, 5, 45, 10, 55, 14, 205, 19, 250, 23, 310, 28, 352, 32, 54, 37, 156, 41, 323, 46, 133, 50, 56 },
    evo = { { to = 321, lvl = 40 } } } -- Wailmer
  D.species[321] = { s = { 170, 90, 45, 60, 68 }, cr = 60, gr = "fl", xp = 175, wt = 3980, from = 320,
    learn = { 1, 45, 1, 55, 1, 150, 1, 205, 5, 45, 10, 55, 14, 205, 19, 250, 23, 310, 28, 352, 32, 54, 37, 156, 44, 323, 52, 133, 59, 56 },
    evo = {  } } -- Wailord
  D.species[322] = { s = { 60, 60, 40, 35, 55 }, cr = 255, gr = "mf", xp = 61, wt = 240, from = nil,
    learn = { 1, 33, 1, 45, 11, 52, 19, 222, 25, 116, 29, 36, 31, 133, 35, 89, 41, 53, 49, 38 },
    evo = { { to = 323, lvl = 33 } } } -- Chamallot
  D.species[323] = { s = { 70, 100, 70, 40, 90 }, cr = 150, gr = "mf", xp = 161, wt = 2200, from = 322,
    learn = { 1, 33, 1, 45, 1, 52, 1, 222, 11, 52, 19, 222, 25, 116, 29, 36, 31, 133, 33, 157, 37, 89, 45, 284, 55, 90 },
    evo = {  } } -- Camérupt
  D.species[324] = { s = { 70, 85, 140, 20, 78 }, cr = 90, gr = "mf", xp = 165, wt = 804, from = nil,
    learn = { 1, 52, 4, 123, 14, 108, 17, 83, 20, 34, 30, 53, 33, 334, 40, 133, 43, 175, 46, 257 },
    evo = {  } } -- Chartor
  D.species[325] = { s = { 60, 25, 35, 60, 75 }, cr = 255, gr = "f", xp = 66, wt = 306, from = nil,
    learn = { 1, 150, 7, 149, 16, 60, 19, 244, 25, 109, 34, 94, 37, 156, 37, 173, 43, 340 },
    evo = { { to = 326, lvl = 32 } } } -- Spoink
  D.species[326] = { s = { 80, 45, 65, 80, 100 }, cr = 60, gr = "f", xp = 165, wt = 715, from = 325,
    learn = { 1, 60, 1, 149, 1, 150, 7, 149, 16, 60, 19, 244, 25, 109, 37, 94, 43, 156, 43, 173, 55, 340 },
    evo = {  } } -- Groret
  D.species[327] = { s = { 60, 60, 60, 60, 60 }, cr = 255, gr = "f", xp = 126, wt = 50, from = nil,
    learn = { 1, 33, 5, 253, 12, 185, 16, 60, 23, 95, 27, 146, 34, 298, 38, 244, 45, 38, 49, 175, 56, 37 },
    evo = {  } } -- Spinda
  D.species[328] = { s = { 45, 100, 45, 10, 45 }, cr = 255, gr = "ms", xp = 58, wt = 150, from = nil,
    learn = { 1, 44, 9, 28, 17, 185, 25, 328, 33, 242, 41, 91, 57, 63 },
    evo = { { to = 329, lvl = 35 } } } -- Kraknoix
  D.species[329] = { s = { 50, 70, 50, 70, 50 }, cr = 120, gr = "ms", xp = 119, wt = 153, from = 328,
    learn = { 1, 28, 1, 44, 1, 185, 1, 328, 9, 28, 17, 185, 25, 328, 33, 242, 35, 225, 41, 103, 57, 63 },
    evo = { { to = 330, lvl = 45 } } } -- Vibraninf
  D.species[330] = { s = { 80, 100, 80, 100, 80 }, cr = 45, gr = "ms", xp = 234, wt = 820, from = 329,
    learn = { 1, 28, 1, 44, 1, 185, 1, 328, 9, 28, 17, 185, 25, 328, 33, 242, 35, 225, 41, 103, 65, 63 },
    evo = {  } } -- Libégon
  D.species[331] = { s = { 50, 85, 40, 35, 63 }, cr = 190, gr = "ms", xp = 67, wt = 513, from = nil,
    learn = { 1, 40, 1, 43, 5, 71, 9, 74, 13, 73, 17, 28, 21, 42, 29, 185, 37, 302, 41, 178 },
    evo = { { to = 332, lvl = 32 } } } -- Cacnea
  D.species[332] = { s = { 70, 115, 60, 55, 88 }, cr = 60, gr = "ms", xp = 166, wt = 774, from = 331,
    learn = { 1, 40, 1, 43, 1, 71, 1, 74, 5, 71, 9, 74, 13, 73, 17, 28, 21, 42, 29, 185, 41, 302, 47, 178 },
    evo = {  } } -- Cacturne
  D.species[333] = { s = { 45, 40, 60, 50, 58 }, cr = 255, gr = "e", xp = 62, wt = 12, from = nil,
    learn = { 1, 45, 1, 64, 8, 310, 11, 47, 18, 31, 28, 54, 31, 36, 38, 119, 41, 287 },
    evo = { { to = 334, lvl = 35 } } } -- Tylton
  D.species[334] = { s = { 75, 70, 90, 80, 88 }, cr = 45, gr = "e", xp = 172, wt = 206, from = 333,
    learn = { 1, 45, 1, 47, 1, 64, 1, 310, 8, 310, 11, 47, 18, 31, 28, 54, 31, 36, 35, 225, 40, 349, 45, 287, 59, 143 },
    evo = {  } } -- Altaria
  D.species[335] = { s = { 73, 115, 60, 90, 60 }, cr = 90, gr = "e", xp = 160, wt = 403, from = nil,
    learn = { 1, 10, 4, 43, 7, 98, 10, 14, 13, 210, 19, 163, 25, 228, 31, 306, 55, 206 },
    evo = {  } } -- Mangriff
  D.species[336] = { s = { 73, 100, 60, 65, 80 }, cr = 90, gr = "fl", xp = 160, wt = 525, from = nil,
    learn = { 1, 35, 7, 122, 10, 44, 16, 342, 19, 103, 25, 137, 28, 242, 34, 305, 37, 207, 43, 114 },
    evo = {  } } -- Séviper
  D.species[337] = { s = { 90, 55, 65, 70, 90 }, cr = 45, gr = "f", xp = 161, wt = 1680, from = nil,
    learn = { 1, 33, 1, 106, 7, 93, 13, 88, 19, 95, 25, 149, 31, 322, 37, 94, 43, 248, 49, 153 },
    evo = {  } } -- Séléroc
  D.species[338] = { s = { 90, 95, 85, 70, 60 }, cr = 45, gr = "f", xp = 161, wt = 1540, from = nil,
    learn = { 1, 33, 1, 106, 7, 93, 13, 88, 19, 83, 25, 149, 31, 322, 37, 157, 43, 76, 49, 153 },
    evo = {  } } -- Solaroc
  D.species[339] = { s = { 50, 48, 43, 60, 44 }, cr = 190, gr = "mf", xp = 58, wt = 19, from = nil,
    learn = { 1, 189, 11, 55, 16, 222, 21, 133, 26, 156, 26, 173, 31, 89, 36, 248, 41, 90 },
    evo = { { to = 340, lvl = 30 } } } -- Barloche
  D.species[340] = { s = { 110, 78, 73, 60, 74 }, cr = 75, gr = "mf", xp = 164, wt = 236, from = 339,
    learn = { 1, 189, 1, 321, 11, 55, 16, 222, 21, 133, 26, 156, 26, 173, 36, 89, 46, 248, 56, 90 },
    evo = {  } } -- Barbicha
  D.species[341] = { s = { 43, 80, 65, 35, 43 }, cr = 205, gr = "fl", xp = 62, wt = 115, from = nil,
    learn = { 1, 145, 7, 106, 10, 11, 13, 43, 20, 61, 26, 282, 35, 152, 38, 14, 44, 12 },
    evo = { { to = 342, lvl = 30 } } } -- Écrapince
  D.species[342] = { s = { 63, 120, 85, 55, 73 }, cr = 155, gr = "fl", xp = 164, wt = 328, from = 341,
    learn = { 1, 11, 1, 43, 1, 106, 1, 145, 7, 106, 10, 11, 13, 43, 20, 61, 26, 282, 39, 152, 44, 14, 52, 12 },
    evo = {  } } -- Colhomard
  D.species[343] = { s = { 40, 40, 55, 55, 55 }, cr = 255, gr = "mf", xp = 60, wt = 215, from = nil,
    learn = { 1, 93, 3, 106, 5, 229, 7, 189, 11, 60, 15, 317, 19, 120, 25, 246, 37, 322, 45, 153 },
    evo = { { to = 344, lvl = 36 } } } -- Balbuto
  D.species[344] = { s = { 60, 70, 105, 75, 95 }, cr = 90, gr = "mf", xp = 175, wt = 1080, from = 343,
    learn = { 1, 93, 1, 100, 1, 106, 1, 229, 3, 106, 5, 229, 7, 189, 11, 60, 15, 317, 19, 120, 25, 246, 36, 63, 42, 322, 55, 153 },
    evo = {  } } -- Kaorine
  D.species[345] = { s = { 66, 41, 77, 23, 74 }, cr = 45, gr = "e", xp = 71, wt = 238, from = nil,
    learn = { 1, 310, 8, 132, 15, 51, 29, 109, 36, 133, 43, 246, 50, 254, 50, 255, 50, 256 },
    evo = { { to = 346, lvl = 40 } } } -- Lilia
  D.species[346] = { s = { 86, 81, 97, 43, 94 }, cr = 45, gr = "e", xp = 173, wt = 604, from = 345,
    learn = { 1, 51, 1, 132, 1, 310, 8, 132, 15, 51, 29, 109, 36, 133, 48, 246, 60, 254, 60, 255, 60, 256 },
    evo = {  } } -- Vacilys
  D.species[347] = { s = { 45, 95, 50, 75, 45 }, cr = 45, gr = "e", xp = 71, wt = 125, from = nil,
    learn = { 1, 10, 7, 106, 19, 55, 25, 232, 37, 246, 43, 210, 49, 163, 55, 350 },
    evo = { { to = 348, lvl = 40 } } } -- Anorith
  D.species[348] = { s = { 75, 125, 100, 45, 75 }, cr = 45, gr = "e", xp = 173, wt = 682, from = 347,
    learn = { 1, 10, 1, 55, 1, 106, 7, 106, 19, 55, 25, 232, 37, 246, 46, 210, 55, 163, 64, 350 },
    evo = {  } } -- Armaldo
  D.species[349] = { s = { 20, 15, 20, 80, 33 }, cr = 255, gr = "e", xp = 40, wt = 74, from = nil,
    learn = { 1, 150, 15, 33, 30, 175 },
    evo = { { to = 350, item = "pokebloc" } } } -- Barpau
  D.species[350] = { s = { 95, 60, 79, 81, 113 }, cr = 60, gr = "e", xp = 189, wt = 1620, from = 349,
    learn = { 1, 55, 5, 35, 15, 287, 20, 352, 25, 239, 30, 105, 40, 56 },
    evo = {  } } -- Milobellus
  D.species[351] = { s = { 70, 70, 70, 70, 70 }, cr = 45, gr = "mf", xp = 147, wt = 8, from = nil,
    learn = { 1, 33, 10, 52, 10, 55, 10, 181, 30, 311 },
    evo = {  } } -- Morphéo
  D.species[352] = { s = { 60, 90, 70, 40, 90 }, cr = 200, gr = "ms", xp = 154, wt = 220, from = nil,
    learn = { 1, 10, 1, 39, 1, 122, 1, 168, 1, 310, 4, 20, 7, 185, 12, 154, 17, 60, 24, 103, 31, 163, 40, 164, 49, 246 },
    evo = {  } } -- Kecleon
  D.species[353] = { s = { 44, 75, 35, 45, 48 }, cr = 225, gr = "f", xp = 59, wt = 23, from = nil,
    learn = { 1, 282, 8, 103, 13, 101, 32, 261, 37, 185, 44, 247 },
    evo = { { to = 354, lvl = 37 } } } -- Polichombr
  D.species[354] = { s = { 64, 115, 65, 65, 73 }, cr = 45, gr = "f", xp = 159, wt = 125, from = 353,
    learn = { 1, 101, 1, 103, 1, 282, 8, 103, 13, 101, 32, 261, 39, 185, 48, 247 },
    evo = {  } } -- Branette
  D.species[355] = { s = { 20, 40, 90, 25, 60 }, cr = 190, gr = "f", xp = 59, wt = 150, from = nil,
    learn = { 1, 43, 1, 101, 5, 50, 16, 310, 23, 109, 27, 228, 38, 261, 49, 248 },
    evo = { { to = 356, lvl = 37 } } } -- Skelénox
  D.species[356] = { s = { 40, 70, 130, 25, 95 }, cr = 90, gr = "f", xp = 159, wt = 306, from = 355,
    learn = { 1, 20, 1, 43, 1, 50, 1, 101, 5, 50, 16, 310, 23, 109, 27, 228, 37, 325, 41, 261, 58, 248 },
    evo = {  } } -- Téraclope
  D.species[357] = { s = { 99, 68, 83, 51, 80 }, cr = 200, gr = "s", xp = 161, wt = 1000, from = nil,
    learn = { 1, 16, 1, 43, 7, 74, 11, 75, 17, 23, 21, 230, 27, 18, 31, 345, 37, 34, 41, 76, 47, 235 },
    evo = {  } } -- Tropius
  D.species[358] = { s = { 75, 50, 80, 65, 93 }, cr = 45, gr = "f", xp = 159, wt = 10, from = nil,
    learn = { 1, 35, 6, 45, 9, 310, 14, 93, 17, 36, 22, 253, 30, 149, 33, 38, 38, 215, 46, 94 },
    evo = {  } } -- Éoko
  D.species[359] = { s = { 65, 130, 60, 75, 68 }, cr = 30, gr = "ms", xp = 163, wt = 470, from = nil,
    learn = { 1, 10, 5, 43, 13, 98, 17, 13, 21, 44, 26, 14, 31, 104, 36, 163, 41, 248 },
    evo = {  } } -- Absol
  D.species[360] = { s = { 95, 23, 48, 23, 36 }, cr = 125, gr = "mf", xp = 52, wt = 140, from = nil,
    learn = { 1, 150, 1, 204, 15, 68 },
    evo = { { to = 202, lvl = 15 } } } -- Okéoké
  D.species[361] = { s = { 50, 50, 50, 50, 50 }, cr = 190, gr = "mf", xp = 60, wt = 168, from = nil,
    learn = { 1, 43, 1, 181, 7, 104, 10, 44, 16, 196, 19, 29, 28, 242, 34, 58, 43, 59 },
    evo = { { to = 362, lvl = 42 } } } -- Stalgamin
  D.species[362] = { s = { 80, 80, 80, 80, 80 }, cr = 75, gr = "mf", xp = 168, wt = 2565, from = 361,
    learn = { 1, 43, 1, 44, 1, 104, 1, 181, 7, 104, 10, 44, 16, 196, 19, 29, 28, 242, 34, 58, 53, 59, 61, 329 },
    evo = {  } } -- Oniglali
  D.species[363] = { s = { 70, 40, 50, 25, 53 }, cr = 255, gr = "ms", xp = 58, wt = 395, from = nil,
    learn = { 1, 45, 1, 55, 1, 181, 13, 301, 19, 34, 25, 62, 37, 156, 37, 173, 43, 59, 49, 329 },
    evo = { { to = 364, lvl = 32 } } } -- Obalie
  D.species[364] = { s = { 90, 60, 70, 45, 73 }, cr = 120, gr = "ms", xp = 144, wt = 876, from = 363,
    learn = { 1, 45, 1, 55, 1, 181, 13, 301, 19, 34, 25, 62, 39, 156, 39, 173, 47, 59, 55, 329 },
    evo = { { to = 365, lvl = 44 } } } -- Phogleur
  D.species[365] = { s = { 110, 80, 90, 65, 93 }, cr = 45, gr = "ms", xp = 239, wt = 1506, from = 364,
    learn = { 1, 45, 1, 55, 1, 181, 13, 301, 19, 34, 25, 62, 39, 156, 39, 173, 50, 59, 61, 329 },
    evo = {  } } -- Kaimorse
  D.species[366] = { s = { 35, 64, 85, 32, 65 }, cr = 255, gr = "e", xp = 69, wt = 525, from = nil,
    learn = { 1, 55, 1, 128, 1, 250, 1, 334 },
    evo = { { to = 367, item = "dentocean" }, { to = 368, item = "ecailleocean" } } } -- Coquiperl
  D.species[367] = { s = { 55, 104, 105, 52, 85 }, cr = 60, gr = "e", xp = 170, wt = 270, from = 366,
    learn = { 1, 250, 8, 44, 15, 103, 22, 352, 29, 184, 36, 242, 50, 56 },
    evo = {  } } -- Serpang
  D.species[368] = { s = { 55, 84, 105, 52, 95 }, cr = 60, gr = "e", xp = 170, wt = 226, from = 366,
    learn = { 1, 250, 8, 93, 15, 97, 22, 352, 29, 133, 36, 94, 50, 56 },
    evo = {  } } -- Rosabyss
  D.species[369] = { s = { 100, 90, 130, 55, 55 }, cr = 25, gr = "s", xp = 170, wt = 234, from = nil,
    learn = { 1, 33, 1, 106, 8, 55, 15, 317, 29, 36, 43, 246, 50, 156, 57, 38, 64, 56 },
    evo = {  } } -- Relicanth
  D.species[370] = { s = { 43, 30, 55, 97, 53 }, cr = 225, gr = "f", xp = 116, wt = 87, from = nil,
    learn = { 1, 33, 4, 204, 12, 55, 16, 97, 24, 36, 36, 186, 40, 175 },
    evo = {  } } -- Lovdisc
  D.species[371] = { s = { 45, 75, 60, 50, 35 }, cr = 45, gr = "s", xp = 60, wt = 421, from = nil,
    learn = { 1, 99, 5, 44, 9, 43, 17, 29, 21, 116, 25, 52, 33, 225, 37, 184, 41, 242, 49, 337, 53, 38 },
    evo = { { to = 372, lvl = 30 } } } -- Draby
  D.species[372] = { s = { 65, 95, 100, 50, 55 }, cr = 45, gr = "s", xp = 147, wt = 1105, from = 371,
    learn = { 1, 29, 1, 43, 1, 44, 1, 99, 5, 44, 9, 43, 17, 29, 21, 116, 25, 52, 38, 225, 47, 184, 56, 242, 69, 337, 78, 38 },
    evo = { { to = 373, lvl = 50 } } } -- Drackhaus
  D.species[373] = { s = { 95, 135, 80, 100, 95 }, cr = 45, gr = "s", xp = 270, wt = 1026, from = 372,
    learn = { 1, 29, 1, 43, 1, 44, 1, 99, 5, 44, 9, 43, 17, 29, 21, 116, 25, 52, 38, 225, 47, 184, 50, 19, 61, 242, 79, 337, 93, 38 },
    evo = {  } } -- Drattak
  D.species[374] = { s = { 40, 55, 80, 30, 48 }, cr = 3, gr = "s", xp = 60, wt = 952, from = nil,
    learn = { 1, 36 },
    evo = { { to = 375, lvl = 20 } } } -- Terhal
  D.species[375] = { s = { 60, 75, 100, 50, 68 }, cr = 3, gr = "s", xp = 147, wt = 2025, from = 374,
    learn = { 1, 36, 20, 93, 20, 232, 26, 184, 32, 228, 38, 94, 44, 334, 50, 309, 56, 97, 62, 63 },
    evo = { { to = 376, lvl = 45 } } } -- Métang
  D.species[376] = { s = { 80, 135, 130, 70, 93 }, cr = 3, gr = "s", xp = 270, wt = 5500, from = 375,
    learn = { 1, 36, 1, 93, 1, 184, 1, 232, 20, 93, 20, 232, 26, 184, 32, 228, 38, 94, 44, 334, 55, 309, 66, 97, 77, 63 },
    evo = {  } } -- Métalosse
  D.species[377] = { s = { 80, 100, 200, 50, 75 }, cr = 3, gr = "s", xp = 261, wt = 2300, from = nil,
    learn = { 1, 153, 9, 88, 25, 276, 33, 246, 41, 334, 49, 192, 65, 63 },
    evo = {  } } -- Regirock
  D.species[378] = { s = { 80, 50, 100, 50, 150 }, cr = 3, gr = "s", xp = 261, wt = 1750, from = nil,
    learn = { 1, 153, 9, 196, 25, 276, 33, 246, 41, 133, 49, 192, 65, 63 },
    evo = {  } } -- Regice
  D.species[379] = { s = { 80, 75, 150, 50, 113 }, cr = 3, gr = "s", xp = 261, wt = 2050, from = nil,
    learn = { 1, 153, 9, 232, 25, 276, 33, 246, 41, 133, 41, 334, 49, 192, 65, 63 },
    evo = {  } } -- Registeel
  D.species[380] = { s = { 80, 80, 90, 110, 120 }, cr = 3, gr = "s", xp = 270, wt = 400, from = nil,
    learn = { 1, 149, 5, 273, 20, 225, 30, 287, 35, 296, 40, 94, 45, 105, 50, 204 },
    evo = {  } } -- Latias
  D.species[381] = { s = { 80, 90, 80, 110, 120 }, cr = 3, gr = "s", xp = 270, wt = 600, from = nil,
    learn = { 1, 149, 20, 225, 30, 287, 35, 295, 40, 94, 45, 105, 50, 349 },
    evo = {  } } -- Latios
  D.species[382] = { s = { 100, 100, 90, 90, 145 }, cr = 3, gr = "s", xp = 302, wt = 3520, from = nil,
    learn = { 1, 352, 5, 184, 15, 246, 20, 34, 30, 347, 35, 58, 45, 56, 50, 156, 60, 329, 65, 38, 75, 323 },
    evo = {  } } -- Kyogre
  D.species[383] = { s = { 100, 150, 140, 90, 95 }, cr = 3, gr = "s", xp = 302, wt = 9500, from = nil,
    learn = { 1, 341, 5, 184, 15, 246, 20, 163, 30, 339, 35, 89, 45, 126, 50, 156, 60, 90, 65, 76, 75, 284 },
    evo = {  } } -- Groudon
  D.species[384] = { s = { 105, 150, 90, 95, 120 }, cr = 45, gr = "s", xp = 306, wt = 2065, from = nil,
    learn = { 1, 239, 5, 184, 15, 246, 20, 337, 30, 349, 35, 242, 45, 19, 50, 156, 60, 245, 65, 200, 75, 63 },
    evo = {  } } -- Rayquaza
  D.species[385] = { s = { 100, 100, 100, 100, 100 }, cr = 3, gr = "s", xp = 270, wt = 11, from = nil,
    learn = { 1, 93, 1, 273, 5, 156, 10, 129, 20, 94, 25, 287, 30, 156, 35, 38, 40, 248, 45, 322, 50, 353 },
    evo = {  } } -- Jirachi
  D.species[386] = { s = { 50, 150, 50, 150, 100 }, cr = 3, gr = "s", xp = 270, wt = 608, from = nil,
    learn = {  },
    evo = {  } } -- Deoxys
end

-- ===== Liens avec les generations 1 et 2 =====
-- bebes de la 3e generation : Azurill -> Marill (bonheur), Okeoke -> Qulbutoke (niveau 15)
D.species[298].evo = { { to = 183, happy = 160 } }
D.species[360].evo = { { to = 202, lvl = 15 } }
if D.species[183] then D.species[183].from = 298 end
if D.species[202] then D.species[202].from = 360 end
-- correction : Leveinard (#113) avait pour pre-evolution Ptiravi (#440, 4e generation, absent de PokeFly)
if D.species[113] and D.species[113].from == 440 then D.species[113].from = nil end

_PF_NS.Roster, _PF_NS.Data = R, D
