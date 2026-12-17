-- v6.4 : plus aucune table globale : les modules de PokeFly vivent dans l'espace prive de l'addon (local _, ns = ...)
local _PF_ADDON, _PF_NS = ...
if type(_PF_NS) ~= "table" then _PF_NS = {} end
local PokeFlyWorld = _PF_NS.World or {}
_PF_NS.World = PokeFlyWorld
-- World.lua : zones de WoW -> rencontres, objets / boutique, champions d'arene et Ligue
-- Tables litterales modifiables a la main.
PokeFlyWorld = PokeFlyWorld or {}

-- ===== Zones =====
-- V8 : chaque zone a aussi ses especes signature de la 3e generation (en fin de liste sig).
-- keys = morceaux de nom (francais et anglais, minuscules sans accents) compares a GetZoneText().
-- w = poids par type (types absents = 0,15), sig = especes "signature" (x4), water = zone cotiere / lacs.
-- Rencontre : espece tiree selon ces poids, puis ramenee a une pre-evolution si le niveau est trop bas.
PokeFlyWorld.zones = {
  -- Royaumes de l'Est
  { label = "Forêt d'Elwynn", keys = { "elwynn" }, w = { Normal = 3, Bug = 3, Grass = 2, Flying = 2 }, sig = { 10, 13, 16, 19, 43, 161, 163, 165, 209, 263, 265, 261, 276, 270 } },
  { label = "Marche de l'Ouest", keys = { "marche de l ouest", "westfall" }, w = { Normal = 3, Ground = 2, Flying = 2, Bug = 1, Water = 1 }, sig = { 19, 21, 50, 84, 128, 161, 190, 234, 263, 276, 283, 333 }, water = true },
  { label = "Les Carmines", keys = { "carmines", "redridge" }, w = { Rock = 3, Ground = 2, Fighting = 2, Normal = 1, Water = 1 }, sig = { 74, 66, 56, 27, 185, 207, 231, 304, 299, 296, 322 } },
  { label = "Bois de la Pénombre", keys = { "penombre", "duskwood" }, w = { Ghost = 5, Poison = 3, Bug = 2, Psychic = 1 }, sig = { 92, 93, 41, 48, 96, 198, 200, 167, 353, 355, 302, 285 } },
  { label = "Vallée de Strangleronce", keys = { "strangleronce", "stranglethorn", "cap strangleronce", "baie du butin" }, w = { Grass = 4, Bug = 3, Poison = 2, Water = 2, Normal = 1 }, sig = { 46, 69, 114, 115, 123, 127, 56, 152, 187, 214, 190, 273, 285, 357, 352, 341 }, water = true },
  { label = "Défilé de Deuillevent", keys = { "deuillevent", "deadwind" }, w = { Ghost = 6, Psychic = 2, Poison = 1 }, sig = { 92, 93, 94, 200, 198, 353, 355, 302 } },
  { label = "Marais des Chagrins", keys = { "marais des chagrins", "swamp of sorrows" }, w = { Poison = 4, Water = 3, Grass = 2, Ghost = 1 }, sig = { 88, 109, 60, 23, 114, 194, 218, 211, 339, 316, 341, 270 }, water = true },
  { label = "Terres foudroyées", keys = { "terres foudroyees", "blasted lands" }, w = { Fire = 3, Rock = 3, Ground = 2, Poison = 1, Ghost = 1 }, sig = { 104, 74, 126, 58, 218, 228, 322, 324, 328 } },
  { label = "Steppes ardentes", keys = { "steppes ardentes", "burning steppes" }, w = { Fire = 6, Rock = 2, Ground = 1, Dragon = 0.5 }, sig = { 4, 37, 58, 77, 126, 155, 218, 240, 255, 322, 324 } },
  { label = "Gorge des Vents brûlants", keys = { "vents brulants", "searing gorge" }, w = { Fire = 5, Rock = 3, Ground = 2, Electric = 1 }, sig = { 77, 58, 74, 95, 126, 218, 155, 322, 323, 324 } },
  { label = "Terres ingrates", keys = { "terres ingrates", "badlands" }, w = { Ground = 4, Rock = 4, Fire = 1, Dragon = 0.4 }, sig = { 27, 50, 104, 111, 95, 142, 246, 207, 185, 328, 331, 343, 304 } },
  { label = "Loch Modan", keys = { "loch modan" }, w = { Water = 4, Rock = 2, Normal = 1, Flying = 1 }, sig = { 54, 60, 118, 74, 158, 194, 183, 339, 341, 318, 349 }, water = true },
  { label = "Dun Morogh", keys = { "dun morogh" }, w = { Ice = 5, Water = 2, Rock = 2, Normal = 1 }, sig = { 86, 90, 124, 74, 220, 225, 238, 361, 363, 351 } },
  { label = "Les Paluns", keys = { "paluns", "wetlands" }, w = { Water = 5, Poison = 2, Dragon = 0.6, Grass = 1 }, sig = { 60, 72, 98, 116, 147, 170, 183, 223, 258, 339, 270, 283 }, water = true },
  { label = "Hautes-terres d'Arathi", keys = { "arathi" }, w = { Normal = 3, Flying = 3, Fighting = 2, Rock = 1 }, sig = { 16, 21, 84, 66, 128, 161, 234, 241, 276, 263, 309, 287 } },
  { label = "Contreforts de Hautebrande", keys = { "hautebrande", "hillsbrad" }, w = { Normal = 2, Grass = 2, Water = 2, Bug = 1, Flying = 1 }, sig = { 16, 19, 43, 118, 52, 161, 191, 183, 209, 276, 278, 270, 300 }, water = true },
  { label = "Montagnes d'Alterac", keys = { "alterac" }, w = { Ice = 4, Rock = 3, Fighting = 2, Normal = 1 }, sig = { 86, 124, 66, 74, 220, 215, 225, 361, 363, 299 } },
  { label = "Forêt des Pins-Argentés", keys = { "pins argentes", "silverpine" }, w = { Ghost = 2, Grass = 2, Bug = 2, Poison = 2, Normal = 1 }, sig = { 92, 41, 48, 69, 167, 163, 198, 353, 355, 285 } },
  { label = "Clairières de Tirisfal", keys = { "tirisfal" }, w = { Ghost = 4, Poison = 3, Bug = 2, Grass = 1 }, sig = { 92, 88, 41, 46, 200, 198, 167, 353, 355, 316 } },
  { label = "Maleterre de l'Ouest", keys = { "maleterre de l ouest", "western plaguelands" }, w = { Ghost = 5, Poison = 4, Bug = 1 }, sig = { 92, 93, 109, 88, 200, 228, 204, 316, 336, 353 } },
  { label = "Maleterre de l'Est", keys = { "maleterre de l est", "eastern plaguelands" }, w = { Ghost = 6, Poison = 3, Psychic = 1 }, sig = { 93, 94, 89, 110, 200, 228, 215, 336, 355, 359 } },
  { label = "Les Hinterlands", keys = { "hinterlands" }, w = { Grass = 3, Flying = 3, Bug = 2, Normal = 1, Dragon = 0.4 }, sig = { 17, 22, 83, 123, 147, 163, 193, 227, 216, 357, 333, 371, 277 } },
  { label = "Hurlevent", keys = { "hurlevent", "stormwind" }, w = { Normal = 4, Psychic = 2, Water = 1 }, sig = { 52, 19, 35, 39, 122, 161, 173, 174, 235, 300, 311, 312, 325, 280 }, water = true },
  { label = "Forgefer", keys = { "forgefer", "ironforge" }, w = { Rock = 3, Electric = 3, Fire = 2, Normal = 1 }, sig = { 81, 100, 74, 137, 205, 208, 227, 303, 304, 374, 309 } },
  { label = "Fossoyeuse", keys = { "fossoyeuse", "undercity" }, w = { Ghost = 5, Poison = 4 }, sig = { 92, 88, 109, 200, 215, 353, 355, 302 } },
  { label = "Île de Quel'Danas", keys = { "quel danas" }, w = { Psychic = 3, Water = 2, Fire = 1 }, sig = { 63, 96, 201, 177, 202, 280, 325, 358, 337, 338 }, water = true },
  -- Kalimdor
  { label = "Durotar", keys = { "durotar" }, w = { Ground = 3, Fighting = 3, Rock = 2, Normal = 1, Water = 1 }, sig = { 27, 56, 66, 104, 23, 231, 207, 214, 296, 307, 331, 328 }, water = true },
  { label = "Mulgore", keys = { "mulgore" }, w = { Normal = 4, Flying = 2, Grass = 1, Ground = 1 }, sig = { 128, 84, 16, 19, 115, 241, 234, 179, 216, 263, 276, 287, 335 } },
  { label = "Les Tarides", keys = { "tarides", "barrens" }, w = { Normal = 3, Ground = 3, Electric = 1, Fire = 1, Poison = 1 }, sig = { 128, 84, 23, 50, 111, 77, 179, 231, 206, 331, 328, 343, 335 } },
  { label = "Teldrassil", keys = { "teldrassil" }, w = { Grass = 3, Bug = 3, Psychic = 2, Normal = 1 }, sig = { 43, 46, 48, 63, 152, 187, 191, 252, 273, 285, 290, 313, 314 } },
  { label = "Darnassus", keys = { "darnassus" }, w = { Psychic = 3, Grass = 3, Water = 1 }, sig = { 63, 102, 35, 175, 182, 177, 202, 280, 325, 300, 315 } },
  { label = "Sombrivage", keys = { "sombrivage", "darkshore" }, w = { Water = 5, Ghost = 1, Rock = 1 }, sig = { 72, 90, 98, 120, 138, 140, 170, 226, 211, 278, 318, 320, 366, 369 }, water = true },
  { label = "Orneval", keys = { "orneval", "ashenvale" }, w = { Grass = 4, Bug = 3, Psychic = 1, Poison = 1 }, sig = { 43, 46, 102, 114, 12, 152, 187, 193, 315, 273, 290, 313, 314 } },
  { label = "Les Serres-Rocheuses", keys = { "serres rocheuses", "stonetalon" }, w = { Rock = 4, Flying = 3, Ground = 1 }, sig = { 74, 95, 21, 22, 142, 227, 207, 213, 371, 299, 333, 304 } },
  { label = "Désolace", keys = { "desolace" }, w = { Ground = 3, Ghost = 2, Rock = 2, Poison = 1 }, sig = { 104, 105, 92, 27, 185, 206, 207, 203, 343, 345, 347, 331 } },
  { label = "Féralas", keys = { "feralas" }, w = { Grass = 4, Water = 2, Bug = 2, Normal = 1 }, sig = { 114, 127, 123, 115, 102, 152, 214, 193, 357, 252, 315, 341 }, water = true },
  { label = "Mille pointes", keys = { "mille pointes", "thousand needles" }, w = { Rock = 3, Ground = 3, Flying = 2 }, sig = { 27, 111, 95, 21, 185, 207, 231, 328, 331, 343 } },
  { label = "Marécage d'Âprefange", keys = { "aprefange", "dustwallow" }, w = { Water = 4, Poison = 3, Dragon = 0.8, Grass = 1 }, sig = { 60, 88, 147, 148, 116, 194, 170, 211, 339, 316, 341, 349 }, water = true },
  { label = "Tanaris", keys = { "tanaris" }, w = { Ground = 5, Fire = 2, Rock = 2, Water = 1 }, sig = { 27, 28, 50, 104, 111, 206, 185, 246, 328, 331, 343, 345, 347 }, water = true },
  { label = "Cratère d'Un'Goro", keys = { "un goro", "ungoro" }, w = { Grass = 3, Rock = 3, Fire = 2, Dragon = 1 }, sig = { 138, 140, 142, 102, 114, 77, 246, 214, 152, 345, 347, 357, 322, 324 } },
  { label = "Silithus", keys = { "silithus" }, w = { Bug = 6, Ground = 2, Psychic = 1 }, sig = { 46, 47, 123, 127, 15, 49, 204, 213, 167, 290, 313, 314, 328, 343 } },
  { label = "Gangrebois", keys = { "gangrebois", "felwood" }, w = { Poison = 5, Ghost = 2, Grass = 2, Bug = 1 }, sig = { 88, 89, 109, 69, 23, 218, 204, 167, 316, 285, 353, 336 } },
  { label = "Berceau-de-l'Hiver", keys = { "berceau de l hiver", "winterspring" }, w = { Ice = 6, Water = 1, Psychic = 1 }, sig = { 86, 87, 90, 124, 131, 220, 225, 215, 361, 363, 364, 351 } },
  { label = "Azshara", keys = { "azshara" }, w = { Water = 4, Psychic = 2, Dragon = 0.8, Grass = 1 }, sig = { 120, 121, 116, 147, 131, 222, 226, 170, 320, 366, 370, 318, 369 }, water = true },
  { label = "Reflet-de-Lune", keys = { "reflet de lune", "moonglade" }, w = { Psychic = 3, Normal = 2, Grass = 2 }, sig = { 35, 36, 39, 63, 133, 175, 173, 174, 280, 300, 358, 337, 338 }, water = true },
  { label = "Orgrimmar", keys = { "orgrimmar" }, w = { Fighting = 4, Fire = 2, Ground = 1, Normal = 1 }, sig = { 66, 56, 106, 107, 236, 214, 296, 307, 255 } },
  { label = "Les Pitons-du-Tonnerre", keys = { "pitons du tonnerre", "thunder bluff" }, w = { Electric = 4, Flying = 3, Normal = 2 }, sig = { 25, 100, 81, 125, 21, 179, 172, 239, 309, 311, 312, 276 } },
  { label = "Île de Brume-Azur", keys = { "brume azur", "azuremyst" }, w = { Water = 4, Psychic = 2 }, sig = { 72, 118, 54, 222, 183, 223, 258, 278, 320, 370, 366 }, water = true },
}

-- Zones du continent par defaut (zone inconnue / nouvelles zones de Forever)
PokeFlyWorld.defaultZone = { label = "Contrée inconnue", w = { Normal = 2, Grass = 1, Bug = 1, Flying = 1, Water = 1, Poison = 1, Ground = 1 }, sig = {} }
-- Mots-cles de sous-zone (GetSubZoneText) qui renforcent l'Eau : lacs, cotes, ports...
PokeFlyWorld.waterWords = { "lac", "loch", "cote", "rivage", "baie", "port", "mer", "plage", "ocean", "greve", "iles", "ile", "lagon", "chute", "riviere", "fleuve", "marais", "lake", "coast", "shore", "bay", "harbor", "sea", "beach", "river", "falls" }
-- Especes rares (objets d'echange / cadeaux / fossiles en gen. 1) : poids x0,25 ; legendaires : seulement a partir du niveau 45, 1 chance sur 300
PokeFlyWorld.rare = { [1] = true, [4] = true, [7] = true, [106] = true, [107] = true, [131] = true, [133] = true, [137] = true, [138] = true, [140] = true, [142] = true, [143] = true, [113] = true, [147] = true,
  [172] = true, [173] = true, [174] = true, [175] = true, [236] = true, [238] = true, [239] = true, [240] = true,   -- bebes gen. 2
  [233] = true, [242] = true }
PokeFlyWorld.legend = { [144] = true, [145] = true, [146] = true, [150] = true, [151] = true }
-- legendaires / fabuleux de la 2e generation : encore plus rares (niveau 50+, 1 chance sur 600, un seul des six tire au hasard)
PokeFlyWorld.legend2 = { 243, 244, 245, 249, 250, 251 }

-- ===== Objets (prix gen. 1 ; Fil de Liaison = remplacement des evolutions par echange) =====
-- kind : ball / heal / revive / cure / stone ; rate = bonus de capture (formule gen. 1)
PokeFlyWorld.items = {
  { key = "pokeball", name = "Poké Ball", kind = "ball", price = 200, ballMax = 255, ballF = 12, desc = "Capture un Pokémon sauvage." },
  { key = "superball", name = "Super Ball", kind = "ball", price = 600, ballMax = 200, ballF = 8, desc = "Meilleur taux de capture." },
  { key = "hyperball", name = "Hyper Ball", kind = "ball", price = 1200, ballMax = 150, ballF = 12, desc = "Excellent taux de capture." },
  { key = "potion", name = "Potion", kind = "heal", price = 300, heal = 20, desc = "Rend 20 PV." },
  { key = "superpotion", name = "Super Potion", kind = "heal", price = 700, heal = 50, desc = "Rend 50 PV." },
  { key = "hyperpotion", name = "Hyper Potion", kind = "heal", price = 1500, heal = 200, desc = "Rend 200 PV." },
  { key = "potionmax", name = "Potion Max", kind = "heal", price = 2500, heal = 9999, desc = "Rend tous les PV d'un Pokémon." },
  { key = "guerison", name = "Guérison", kind = "heal", price = 3000, heal = 9999, cureAll = true, desc = "Rend tous les PV et soigne tous les statuts." },
  { key = "rappel", name = "Rappel", kind = "revive", price = 1500, desc = "Ranime un Pokémon K.O. (moitié des PV)." },
  { key = "rappelmax", name = "Rappel Max", kind = "revive", price = 4000, fullRevive = true, desc = "Ranime un Pokémon K.O. avec tous ses PV." },
  { key = "antidote", name = "Antidote", kind = "cure", price = 100, cureStatus = "psn", desc = "Soigne un Pokémon empoisonné." },
  { key = "antipara", name = "Anti-Para", kind = "cure", price = 200, cureStatus = "par", desc = "Soigne un Pokémon paralysé." },
  { key = "reveil", name = "Réveil", kind = "cure", price = 250, cureStatus = "slp", desc = "Réveille un Pokémon endormi." },
  { key = "antibrul", name = "Anti-Brûle", kind = "cure", price = 250, cureStatus = "brn", desc = "Soigne un Pokémon brûlé." },
  { key = "antigel", name = "Antigel", kind = "cure", price = 250, cureStatus = "frz", desc = "Dégèle un Pokémon gelé." },
  { key = "totalsoin", name = "Total Soin", kind = "cure", price = 600, desc = "Soigne tous les statuts." },
  { key = "ether", name = "Éther Max", kind = "pp", price = 1200, desc = "Restaure tous les PP des attaques d'un Pokémon." },
  { key = "superbonbon", name = "Super Bonbon", kind = "candy", price = 4800, desc = "Fait monter un Pokémon d'un niveau (hors combat)." },
  { key = "feu", name = "Pierre Feu", kind = "stone", price = 2100, desc = "Fait évoluer certains Pokémon." },
  { key = "eau", name = "Pierre Eau", kind = "stone", price = 2100, desc = "Fait évoluer certains Pokémon." },
  { key = "foudre", name = "Pierre Foudre", kind = "stone", price = 2100, desc = "Fait évoluer certains Pokémon." },
  { key = "plante", name = "Pierre Plante", kind = "stone", price = 2100, desc = "Fait évoluer certains Pokémon." },
  { key = "lune", name = "Pierre Lune", kind = "stone", price = 2100, desc = "Fait évoluer certains Pokémon." },
  { key = "soleil", name = "Pierre Soleil", kind = "stone", price = 2100, desc = "Fait évoluer Ortide et Tournegrin." },
  { key = "liaison", name = "Fil de Liaison", kind = "stone", price = 3000, desc = "Remplace l'échange : Kadabra, Machopeur, Gravalanch, Spectrum, et les échanges avec objet (Steelix, Cizayox, Hyporoi, Porygon2, Tarpaud, Roigada)." },
  -- V8 : objets de la 3e generation (Rubis / Saphir / Emeraude). Balls : boost = taux d'une Hyper Ball renforcee quand la
  -- condition est remplie (sinon taux d'une Poke Ball) ; voir MON.BallFor.
  { key = "filetball", name = "Filet Ball", kind = "ball", price = 1000, ballMax = 255, ballF = 12, boost = "net", desc = "Très efficace sur les Pokémon Eau et Insecte." },
  { key = "faibloball", name = "Faiblo Ball", kind = "ball", price = 1000, ballMax = 255, ballF = 12, boost = "nest", desc = "Plus efficace sur les Pokémon de bas niveau." },
  { key = "bisball", name = "Bis Ball", kind = "ball", price = 1000, ballMax = 255, ballF = 12, boost = "repeat", desc = "Très efficace sur une espèce déjà capturée." },
  { key = "chronoball", name = "Chrono Ball", kind = "ball", price = 1000, ballMax = 255, ballF = 12, boost = "timer", desc = "De plus en plus efficace au fil des tours." },
  { key = "scubaball", name = "Scuba Ball", kind = "ball", price = 1000, ballMax = 255, ballF = 12, boost = "dive", desc = "Très efficace au bord de l'eau (lacs, côtes)." },
  { key = "masterball", name = "Master Ball", kind = "ball", master = true, ballMax = 0, ballF = 1, desc = "Capture à coup sûr. Offerte au Maître de la Ligue de Hoenn (pas en boutique)." },
  { key = "pokebloc", name = "Pokébloc Bleu", kind = "stone", price = 2100, desc = "Friandise de Beauté : fait évoluer Barpau en Milobellus." },
  { key = "dentocean", name = "Dent Océan", kind = "stone", price = 2100, desc = "Fait évoluer Coquiperl en Serpang." },
  { key = "ecailleocean", name = "Écaille Océan", kind = "stone", price = 2100, desc = "Fait évoluer Coquiperl en Rosabyss." },
}

-- ===== Champions d'arene (equipes de Pokemon Rouge / Bleu) puis Ligue =====
-- team = { espece, niveau, ... } ; attaques = les 4 dernieres apprises au niveau (comme en gen. 1)
PokeFlyWorld.gyms = {
  { name = "Pierre", title = "Champion d'Argenta", type = "Rock", badge = "Badge Roche", team = { 74, 12, 95, 14 } },
  { name = "Ondine", title = "Championne d'Azuria", type = "Water", badge = "Badge Cascade", team = { 120, 18, 121, 21 } },
  { name = "Major Bob", title = "Champion de Carmin sur Mer", type = "Electric", badge = "Badge Foudre", team = { 100, 21, 25, 18, 26, 24 } },
  { name = "Erika", title = "Championne de Céladopole", type = "Grass", badge = "Badge Prisme", team = { 71, 29, 114, 24, 45, 29 } },
  { name = "Koga", title = "Champion de Parmanie", type = "Poison", badge = "Badge Âme", team = { 109, 37, 89, 39, 109, 37, 110, 43 } },
  { name = "Morgane", title = "Championne de Safrania", type = "Psychic", badge = "Badge Marais", team = { 64, 38, 122, 37, 49, 38, 65, 43 } },
  { name = "Auguste", title = "Champion de Cramois'Île", type = "Fire", badge = "Badge Volcan", team = { 58, 42, 77, 40, 78, 42, 59, 47 } },
  { name = "Giovanni", title = "Champion de Jadielle", type = "Ground", badge = "Badge Terre", team = { 111, 45, 51, 42, 31, 44, 34, 45, 112, 50 } },
}
PokeFlyWorld.league = {
  { name = "Olga", title = "Conseil 4", type = "Ice", team = { 87, 54, 91, 53, 80, 54, 124, 56, 131, 56 } },
  { name = "Aldo", title = "Conseil 4", type = "Fighting", team = { 95, 53, 107, 55, 106, 55, 95, 56, 68, 58 } },
  { name = "Agatha", title = "Conseil 4", type = "Ghost", team = { 94, 56, 42, 56, 93, 55, 24, 58, 94, 60 } },
  { name = "Peter", title = "Conseil 4", type = "Dragon", team = { 130, 58, 148, 56, 148, 56, 142, 60, 149, 62 } },
  -- Champion : l'equipe depend du starter choisi (comme le rival de Rouge / Bleu)
  { name = "Regis", title = "Maître de la Ligue", type = "Normal", champion = true, teams = {
    [1] = { 18, 61, 65, 59, 112, 61, 103, 61, 130, 63, 6, 65 },
    [4] = { 18, 61, 65, 59, 112, 61, 59, 61, 103, 63, 9, 65 },
    [7] = { 18, 61, 65, 59, 112, 61, 130, 61, 59, 63, 3, 65 },
  } },
}
-- ===== V8 : region de Hoenn (Pokemon Rubis, Saphir et Emeraude) =====
-- Badges et Ligue de Hoenn separes de Kanto (P.badgesH, P.leagueH). Equipes du premier combat, d'apres Poképédia :
-- rs = Rubis / Saphir, e = Emeraude. Le profil choisit sa version (P.version : rubis / saphir / emeraude).
PokeFlyWorld.versions = { { key = "rubis", name = "Rubis" }, { key = "saphir", name = "Saphir" }, { key = "emeraude", name = "Émeraude" } }
PokeFlyWorld.hoenn = {
  gyms = {
    { name = "Roxanne", title = "Championne de Mérouville", type = "Rock", badge = "Badge Roche",
      rs = { team = { 74, 14, 299, 15 } }, e = { team = { 74, 12, 74, 12, 299, 15 } } },
    { name = "Bastien", title = "Champion de Myokara", type = "Fighting", badge = "Badge Poing",
      rs = { team = { 66, 17, 296, 18 } }, e = { team = { 66, 16, 307, 16, 296, 19 } } },
    { name = "Voltère", title = "Champion de Lavandia", type = "Electric", badge = "Badge Dynamo",
      rs = { team = { 81, 22, 100, 20, 82, 23 } }, e = { team = { 100, 20, 309, 20, 82, 22, 310, 24 } } },
    { name = "Adriane", title = "Championne de Vermilava", type = "Fire", badge = "Badge Chaleur",
      rs = { team = { 218, 26, 218, 26, 324, 28 } }, e = { team = { 322, 24, 218, 24, 323, 26, 324, 29 } } },
    { name = "Norman", title = "Champion de Clémenti-Ville", type = "Normal", badge = "Badge Balance",
      rs = { team = { 289, 28, 288, 30, 289, 31 } }, e = { team = { 327, 27, 288, 27, 264, 29, 289, 31 } } },
    { name = "Alizée", title = "Championne de Cimetronelle", type = "Flying", badge = "Badge Plume",
      rs = { team = { 277, 31, 279, 30, 227, 32, 334, 33 } }, e = { team = { 333, 29, 357, 29, 279, 30, 227, 31, 334, 33 } } },
    { name = "Lévy & Tatia", title = "Champions d'Algatia", type = "Psychic", badge = "Badge Esprit",
      rs = { team = { 337, 42, 338, 42 } }, e = { team = { 344, 41, 178, 41, 337, 42, 338, 42 } } },
    { name = "Marc", title = "Champion d'Atalanopolis", type = "Water", badge = "Badge Pluie",
      rs = { team = { 370, 40, 364, 40, 340, 42, 119, 42, 350, 43 } },
      e = { name = "Juan", team = { 370, 41, 340, 41, 364, 43, 342, 43, 230, 46 } } },
  },
  league = {
    { name = "Damien", title = "Conseil 4", type = "Dark",
      rs = { team = { 262, 46, 332, 46, 275, 48, 319, 48, 359, 49 } }, e = { team = { 262, 46, 332, 46, 275, 48, 342, 48, 359, 49 } } },
    { name = "Spectra", title = "Conseil 4", type = "Ghost",
      rs = { team = { 356, 48, 354, 49, 302, 50, 354, 49, 356, 51 } }, e = { team = { 356, 48, 354, 49, 302, 50, 354, 49, 356, 51 } } },
    { name = "Glacia", title = "Conseil 4", type = "Ice",
      rs = { team = { 362, 50, 364, 50, 364, 52, 362, 52, 365, 53 } }, e = { team = { 364, 50, 362, 50, 364, 52, 362, 52, 365, 53 } } },
    { name = "Aragon", title = "Conseil 4", type = "Dragon",
      rs = { team = { 372, 52, 334, 54, 330, 53, 330, 53, 373, 55 } }, e = { team = { 372, 52, 334, 54, 230, 53, 330, 53, 373, 55 } } },
    { name = "Pierre Rochard", title = "Maître de la Ligue de Hoenn", type = "Steel", champion = true,
      rs = { team = { 227, 57, 344, 55, 306, 56, 346, 56, 348, 56, 376, 58 } },
      e = { name = "Marc", type = "Water", team = { 321, 57, 73, 55, 130, 56, 272, 56, 340, 56, 350, 58 } } },
  },
  -- Emeraude, apres la Ligue : Pierre Rochard attend a la Grotte Météo (Météorville)
  bonus = {
    { name = "Pierre Rochard", title = "Dresseur d'élite (Grotte Météo)", type = "Steel", versions = { emeraude = true },
      e = { team = { 227, 77, 344, 75, 346, 76, 348, 76, 306, 76, 376, 78 } } },
  },
  -- Sanctuaires : rencontres fixes, a retenter tant que le Pokemon n'est pas capture. lvl = niveau par version ;
  -- need : badges7 (7 badges de Hoenn), league (Maitre de Hoenn), regis (Ligue + Wailord et Relicanth captures),
  -- trio (Ligue + les trois Regis captures). night = seulement la nuit (horloge du PC).
  legends = {
    { sp = 383, place = "Grotte Origine", versions = { rubis = 45 }, need = "badges7" },
    { sp = 383, place = "Grotte Terra", versions = { emeraude = 70 }, need = "league" },
    { sp = 382, place = "Grotte Origine", versions = { saphir = 45 }, need = "badges7" },
    { sp = 382, place = "Grotte Marine", versions = { emeraude = 70 }, need = "league" },
    { sp = 384, place = "Pilier Céleste", versions = { rubis = 70, saphir = 70, emeraude = 70 }, need = "league" },
    { sp = 377, place = "Ruines Désert", versions = { rubis = 40, saphir = 40, emeraude = 40 }, need = "regis" },
    { sp = 378, place = "Grotte de l'Îlot", versions = { rubis = 40, saphir = 40, emeraude = 40 }, need = "regis" },
    { sp = 379, place = "Tombeau Antique", versions = { rubis = 40, saphir = 40, emeraude = 40 }, need = "regis" },
    { sp = 380, place = "Île du Sud", versions = { rubis = 50, emeraude = 50 }, need = "league" },
    { sp = 381, place = "Île du Sud", versions = { saphir = 50 }, need = "league" },
    { sp = 385, place = "Nuit des vœux", versions = { rubis = 40, saphir = 40, emeraude = 40 }, need = "league", night = true },
    { sp = 386, place = "Île Aurore", versions = { rubis = 30, saphir = 30, emeraude = 30 }, need = "trio" },
  },
  -- Pokemon errant apres la Ligue de Hoenn (rencontre sauvage rare, niveau 40) : Latios en Rubis / Emeraude, Latias en Saphir
  roamer = { rubis = 381, saphir = 380, emeraude = 381 },
}
-- legendaires de la 3e generation : jamais dans les rencontres normales (sanctuaires et Pokemon errant seulement)
PokeFlyWorld.legend3 = { 377, 378, 379, 380, 381, 382, 383, 384, 385, 386 }
-- jamais sauvages : Munja (nait de l'evolution de Ningale)
PokeFlyWorld.nowild = { [292] = true }
-- rares de la 3e generation (starters, fossiles, bebes, especes recherchees) : poids x0,25
for _, id in ipairs({ 252, 255, 258, 298, 360, 345, 347, 349, 351, 352, 359, 369, 371, 374, 357, 335, 336, 337, 338, 313, 314, 302, 303 }) do
  PokeFlyWorld.rare[id] = true
end

PokeFlyWorld.trainerNames = { "Gamin", "Scout", "Pêcheur", "Montagnard", "Fillette", "Ornithologue", "Motard", "Gentleman", "Canon", "Ranger", "Karatéka", "Mystimaniac", "Scientifique", "Dresseur Cool" }
-- Gains (₽) : sauvage = 10 x niveau, dresseur = 30 x niveau du dernier Pokemon, arene / Ligue = 99 x niveau (gen. 1)
PokeFlyWorld.pay = { wild = 10, trainer = 30, gym = 99 }
