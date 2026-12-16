-- World/Zones.lua : 8 Mondes 3D ouverts associes aux zones de World of Warcraft,
-- avec biomes MoteurFly 4.5, meteo, dresseurs, arenes Kanto & Hoenn, sanctuaires legendaires et coffres.
local _, ns = ...
local Z = {}
ns.Zones = Z

-- Liste ordonnee des 8 mondes 3D explorables
Z.ORDER = { "plaines", "foret", "littoral", "desert", "neige", "volcan", "fantome", "celeste" }

Z.WORLDS = {
  plaines = {
    id = "plaines",
    name = "Plaines d'Émeraude",
    subtitle = "Village Bourg-Émeraude & Prairies",
    biome = "prairie",
    weather = nil,
    defaultHour = 10.5,
    seed = 101,
    levelRange = { 3, 18 },
    desc = "Prairies verdoyantes, lac paisible, Laboratoire du Professeur et premières Arènes.",
    wowZones = { "elwynn", "marche de l ouest", "westfall", "mulgore", "hautebrande", "hillsbrad", "arathi", "hurlevent", "stormwind" },
    wildWeights = { Normal = 4, Grass = 3, Bug = 3, Flying = 3, Electric = 1.5, Water = 1 },
    wildSig = { 1, 4, 7, 10, 16, 19, 25, 43, 133, 143, 152, 161, 163, 179, 252, 263, 265, 276, 280, 300 },
    props = {
      trees = { { "arbre", 104, 110 }, { "arbre_b", 106, 95 }, { "bouleau", 96, 45 }, { "cerisier", 98, 28 }, { "sapin", 110, 40 } },
      rocks = 35, bushes = 110, mushrooms = 36, stumps = 22, crystals = 6,
      villageStyle = "prairie",
    },
    gyms = {
      { region = "kanto", idx = 1, dx = 148, dy = 40 },    -- Pierre (Argenta, Roche)
      { region = "hoenn", idx = 5, dx = -152, dy = 55 },   -- Norman (Clémenti-Ville, Normal)
    },
    trainers = {
      { id = "pl_t1", name = "Scout Léo", dx = 85, dy = 185, lvl = 6, team = { 10, 16, 265 }, line = "Nos regards se sont croisés ! En garde !", pay = 240 },
      { id = "pl_t2", name = "Fillette Clara", dx = -120, dy = 160, lvl = 10, team = { 25, 133, 300 }, line = "Mes Pokémon adorent courir dans ces prairies !", pay = 380 },
      { id = "pl_t3", name = "Rival Sacha", rival = 1, dx = 22, dy = 215, lvl = 12, line = "Voyons si ton starter a progressé depuis le labo !", pay = 650 },
    },
    chests = {
      { id = "pl_c1", dx = 115, dy = -110, item = "pokeball", qty = 5, label = "5× Poké Ball" },
      { id = "pl_c2", dx = -180, dy = 120, item = "potion", qty = 3, label = "3× Potion" },
      { id = "pl_c3", dx = 210, dy = 175, item = "superball", qty = 3, label = "3× Super Ball" },
    },
    sanctuaries = {},
  },

  foret = {
    id = "foret",
    name = "Bois Mystiques",
    subtitle = "Forêt Ancienne & Clairière Sacrée",
    biome = "foret",
    weather = "feuilles",
    defaultHour = 13.0,
    seed = 202,
    levelRange = { 14, 34 },
    desc = "Futaie majestueuse, ruines moussues, Pokémon Plante, Insecte et Vol, et sanctuaire de Celebi.",
    wowZones = { "teldrassil", "orneval", "ashenvale", "feralas", "strangleronce", "stranglethorn", "hinterlands", "darnassus" },
    wildWeights = { Grass = 5, Bug = 4, Flying = 3, Poison = 2, Psychic = 1.5, Normal = 1 },
    wildSig = { 1, 12, 15, 43, 46, 69, 102, 114, 123, 127, 152, 187, 193, 214, 252, 273, 285, 290, 315, 333, 357 },
    props = {
      trees = { { "arbre", 112, 155 }, { "arbre_b", 114, 135 }, { "bouleau", 104, 70 }, { "sapin", 116, 65 }, { "cerisier", 98, 18 } },
      rocks = 42, bushes = 140, mushrooms = 70, stumps = 46, crystals = 12,
      villageStyle = "foret",
    },
    gyms = {
      { region = "kanto", idx = 4, dx = 140, dy = 52 },    -- Erika (Plante)
      { region = "hoenn", idx = 6, dx = -148, dy = 60 },   -- Alizée (Vol)
    },
    trainers = {
      { id = "fo_t1", name = "Entomologiste Tom", dx = 110, dy = 170, lvl = 18, team = { 12, 123, 291 }, line = "Les insectes des Bois Mystiques sont imbattables !", pay = 580 },
      { id = "fo_t2", name = "Ranger Élodie", dx = -135, dy = 195, lvl = 26, team = { 45, 253, 357 }, line = "Montre-moi la force de ton lien avec la forêt !", pay = 820 },
    },
    chests = {
      { id = "fo_c1", dx = 165, dy = -95, item = "plante", qty = 1, label = "Pierre Plante" },
      { id = "fo_c2", dx = -195, dy = -70, item = "filetball", qty = 4, label = "4× Filet Ball" },
      { id = "fo_c3", dx = 45, dy = 240, item = "superpotion", qty = 3, label = "3× Super Potion" },
    },
    sanctuaries = {
      { id = "san_celebi", sp = 251, lvl = 50, dx = 0, dy = 290, needBadges = 8, place = "Autel des Bois Mystiques" },
    },
  },

  littoral = {
    id = "littoral",
    name = "Côtes & Archipels Azur",
    subtitle = "Port Azuria & Lagons de Hoenn",
    biome = "littoral",
    weather = nil,
    defaultHour = 11.5,
    seed = 303,
    levelRange = { 16, 44 },
    desc = "Plages ensoleillées, pontons sur l'océan, Pokémon Eau et Électrik, sanctuaires de Kyogre et Lugia.",
    wowZones = { "loch modan", "paluns", "wetlands", "sombrivage", "darkshore", "azshara", "brume azur", "azuremyst", "aprefange", "dustwallow", "marais des chagrins", "swamp of sorrows", "baie du butin" },
    wildWeights = { Water = 6, Electric = 2.5, Flying = 2, Poison = 1.5, Dragon = 1.2, Grass = 1 },
    wildSig = { 7, 54, 60, 72, 98, 116, 120, 130, 131, 147, 158, 170, 183, 226, 258, 270, 278, 318, 320, 341, 349, 366, 369 },
    props = {
      trees = { { "arbre", 96, 65 }, { "bouleau", 94, 48 }, { "cerisier", 94, 30 }, { "arbre_b", 100, 40 } },
      rocks = 48, bushes = 75, mushrooms = 18, stumps = 14, crystals = 14, reeds = 95, lilies = 85,
      villageStyle = "littoral",
    },
    gyms = {
      { region = "kanto", idx = 2, dx = 132, dy = 44 },    -- Ondine (Eau)
      { region = "kanto", idx = 3, dx = -135, dy = 48 },   -- Major Bob (Électrik)
      { region = "hoenn", idx = 8, dx = 18, dy = 215 },    -- Marc / Juan (Eau, Atalanopolis)
    },
    trainers = {
      { id = "li_t1", name = "Pêcheur Marcel", dx = 155, dy = 145, lvl = 20, team = { 116, 130, 341 }, line = "Je viens de pêcher du gros poisson !", pay = 640 },
      { id = "li_t2", name = "Nageuse Marine", dx = -155, dy = 165, lvl = 32, team = { 121, 259, 350 }, line = "Prêt à affronter la marée haute ?", pay = 980 },
    },
    chests = {
      { id = "li_c1", dx = 175, dy = -110, item = "eau", qty = 1, label = "Pierre Eau" },
      { id = "li_c2", dx = -170, dy = -95, item = "scubaball", qty = 4, label = "4× Scuba Ball" },
      { id = "li_c3", dx = 105, dy = 245, item = "pokebloc", qty = 1, label = "Pokébloc Bleu" },
    },
    sanctuaries = {
      { id = "san_kyogre", sp = 382, lvl = 65, dx = -220, dy = 250, needBadges = 7, place = "Grotte Marine" },
      { id = "san_lugia",  sp = 249, lvl = 65, dx = 220,  dy = 250, needBadges = 8, place = "Tourb'Îles Azur" },
    },
  },

  desert = {
    id = "desert",
    name = "Dunes & Canyons Arides",
    subtitle = "Oasis du Mirage & Ruines Antiques",
    biome = "desert",
    weather = nil,
    defaultHour = 14.5,
    seed = 404,
    levelRange = { 12, 46 },
    desc = "Dunes dorées, campements nomades, piliers du désert, Pokémon Sol, Roche et Combat, et Regirock.",
    wowZones = { "durotar", "tarides", "barrens", "tanaris", "mille pointes", "thousand needles", "terres ingrates", "badlands", "carmines", "redridge", "silithus", "serres rocheuses", "stonetalon", "orgrimmar" },
    wildWeights = { Ground = 5, Rock = 4.5, Fighting = 3, Fire = 1.5, Bug = 1.5, Dragon = 0.8 },
    wildSig = { 27, 50, 56, 66, 74, 95, 104, 111, 142, 207, 231, 246, 296, 299, 304, 307, 328, 331, 343, 345, 347 },
    props = {
      trees = { { "arbre", 84, 24 }, { "bouleau", 80, 16 } },
      rocks = 115, bushes = 42, mushrooms = 8, stumps = 18, crystals = 10, ruins = 4,
      villageStyle = "desert",
    },
    gyms = {
      { region = "hoenn", idx = 1, dx = 135, dy = 38 },    -- Roxanne (Roche)
      { region = "hoenn", idx = 2, dx = -138, dy = 44 },   -- Bastien (Combat)
      { region = "kanto", idx = 8, dx = 12, dy = 225 },    -- Giovanni (Sol)
    },
    trainers = {
      { id = "de_t1", name = "Montagnard Bruno", dx = 140, dy = 165, lvl = 22, team = { 75, 95, 305 }, line = "Ma défense est aussi dure que le roc !", pay = 720 },
      { id = "de_t2", name = "Karatéka Kenji", dx = -145, dy = 185, lvl = 35, team = { 67, 297, 308 }, line = "Un combat loyal sous le soleil brûlant !", pay = 1100 },
      { id = "de_t3", name = "Rival Sacha", rival = 2, dx = -25, dy = 155, lvl = 30, line = "On se retrouve dans le désert ! Prépare-toi !", pay = 1200 },
    },
    chests = {
      { id = "de_c1", dx = 190, dy = -85, item = "hyperball", qty = 4, label = "4× Hyper Ball" },
      { id = "de_c2", dx = -185, dy = -105, item = "soleil", qty = 1, label = "Pierre Soleil" },
      { id = "de_c3", dx = 70, dy = 250, item = "rappel", qty = 2, label = "2× Rappel" },
    },
    sanctuaries = {
      { id = "san_regirock", sp = 377, lvl = 50, dx = 0, dy = 295, needBadges = 6, place = "Ruines Désert" },
    },
  },

  neige = {
    id = "neige",
    name = "Pics Givrés & Toundra",
    subtitle = "Village Alpin & Glacier Éternel",
    biome = "neige",
    weather = "neige",
    defaultHour = 12.0,
    seed = 505,
    levelRange = { 24, 52 },
    desc = "Sapins enneigés, feux de camp chaleureux, cristaux de glace, Pokémon Glace et Acier, Artikodin et Regice.",
    wowZones = { "dun morogh", "alterac", "berceau de l hiver", "winterspring", "forgefer", "ironforge" },
    wildWeights = { Ice = 6, Steel = 3, Rock = 2.5, Water = 2, Electric = 2, Fighting = 1.5 },
    wildSig = { 81, 86, 90, 124, 131, 208, 215, 220, 225, 227, 303, 304, 309, 351, 361, 363, 364, 374 },
    props = {
      trees = { { "sapin", 118, 175 }, { "bouleau", 96, 45 } },
      rocks = 78, bushes = 28, mushrooms = 10, stumps = 24, crystals = 24,
      villageStyle = "neige",
    },
    gyms = {
      { region = "hoenn", idx = 3, dx = 138, dy = 48 },    -- Voltère (Électrik)
    },
    trainers = {
      { id = "ne_t1", name = "Skieur Nicolas", dx = 120, dy = 175, lvl = 32, team = { 87, 221, 362 }, line = "Le froid aiguise nos réflexes !", pay = 960 },
      { id = "ne_t2", name = "Dresseur Cool Léa", dx = -125, dy = 185, lvl = 42, team = { 131, 365, 375 }, line = "Seuls les meilleurs résistent au blizzard !", pay = 1350 },
    },
    chests = {
      { id = "ne_c1", dx = 175, dy = -90, item = "foudre", qty = 1, label = "Pierre Foudre" },
      { id = "ne_c2", dx = -175, dy = -90, item = "hyperpotion", qty = 3, label = "3× Hyper Potion" },
      { id = "ne_c3", dx = 110, dy = 240, item = "chronoball", qty = 4, label = "4× Chrono Ball" },
    },
    sanctuaries = {
      { id = "san_artikodin", sp = 144, lvl = 55, dx = -180, dy = 275, needBadges = 6, place = "Cime d'Artikodin" },
      { id = "san_regice",    sp = 378, lvl = 50, dx = 180,  dy = 275, needBadges = 6, place = "Grotte de l'Îlot" },
    },
  },

  volcan = {
    id = "volcan",
    name = "Terres Volcaniques",
    subtitle = "Caldeira Ardente & Forge de Magma",
    biome = "volcan",
    weather = "braises",
    defaultHour = 17.5,
    seed = 606,
    levelRange = { 30, 58 },
    desc = "Pluie de braises, magma incandescent, Pokémon Feu, Roche et Dragon, sanctuaires de Groudon, Sulfura et Ho-Oh.",
    wowZones = { "steppes ardentes", "burning steppes", "vents brulants", "searing gorge", "terres foudroyees", "blasted lands", "un goro", "ungoro" },
    wildWeights = { Fire = 6, Rock = 3.5, Ground = 2.5, Dragon = 1.8, Steel = 1.2 },
    wildSig = { 4, 6, 37, 58, 77, 126, 138, 140, 142, 155, 218, 228, 240, 246, 255, 322, 323, 324, 371 },
    props = {
      trees = { { "sapin", 90, 18 } },
      rocks = 130, bushes = 20, mushrooms = 6, stumps = 20, crystals = 18, ruins = 4,
      villageStyle = "volcan",
    },
    gyms = {
      { region = "hoenn", idx = 4, dx = 142, dy = 45 },    -- Adriane (Feu)
      { region = "kanto", idx = 7, dx = -142, dy = 52 },   -- Auguste (Feu)
    },
    trainers = {
      { id = "vo_t1", name = "Crache-Feu Enzo", dx = 135, dy = 170, lvl = 38, team = { 59, 219, 323 }, line = "La chaleur du volcan va te consumer !", pay = 1180 },
      { id = "vo_t2", name = "Dracologue Hugo", dx = -135, dy = 195, lvl = 46, team = { 6, 257, 372 }, line = "Mes dragons naissent au cœur des flammes !", pay = 1520 },
    },
    chests = {
      { id = "vo_c1", dx = 185, dy = -100, item = "feu", qty = 1, label = "Pierre Feu" },
      { id = "vo_c2", dx = -180, dy = -100, item = "liaison", qty = 1, label = "Fil de Liaison" },
      { id = "vo_c3", dx = 95, dy = 245, item = "hyperball", qty = 5, label = "5× Hyper Ball" },
    },
    sanctuaries = {
      { id = "san_groudon", sp = 383, lvl = 65, dx = 0,    dy = 295, needBadges = 7, place = "Grotte Terra" },
      { id = "san_sulfura", sp = 146, lvl = 55, dx = -210, dy = 250, needBadges = 6, place = "Crête de Sulfura" },
      { id = "san_hooh",    sp = 250, lvl = 68, dx = 210,  dy = 250, needBadges = 8, place = "Tour Carillon" },
    },
  },

  fantome = {
    id = "fantome",
    name = "Forêt Fantôme & Ruines",
    subtitle = "Val Brumeux & Tombeau Antique",
    biome = "donjon",
    weather = "brume",
    defaultHour = 21.5,
    seed = 707,
    levelRange = { 28, 56 },
    desc = "Brume nocturne, lanternes spectrales, Pokémon Spectre, Poison, Ténèbres et Psy, Mewtwo et Deoxys.",
    wowZones = { "penombre", "duskwood", "tirisfal", "maleterre", "plaguelands", "deuillevent", "deadwind", "pins argentes", "silverpine", "gangrebois", "felwood", "desolace", "fossoyeuse", "undercity" },
    wildWeights = { Ghost = 6, Poison = 4, Dark = 3.5, Psychic = 2.5, Bug = 1.5 },
    wildSig = { 23, 41, 63, 88, 92, 93, 94, 96, 109, 167, 198, 200, 215, 228, 261, 302, 316, 336, 353, 355, 359 },
    props = {
      trees = { { "sapin", 116, 100 }, { "arbre", 104, 70 }, { "bouleau", 98, 45 } },
      rocks = 68, bushes = 60, mushrooms = 45, stumps = 38, crystals = 20, ruins = 5,
      villageStyle = "fantome",
    },
    gyms = {
      { region = "kanto", idx = 5, dx = 138, dy = 48 },    -- Koga (Poison)
      { region = "kanto", idx = 6, dx = -138, dy = 48 },   -- Morgane (Psy)
    },
    trainers = {
      { id = "fa_t1", name = "Mystimaniac Iris", dx = 130, dy = 175, lvl = 36, team = { 93, 200, 354 }, line = "Les esprits m'ont prévenue de ta venue...", pay = 1120 },
      { id = "fa_t2", name = "Ninja Kuro", dx = -130, dy = 190, lvl = 42, team = { 110, 169, 359 }, line = "Dans l'ombre, un seul faux pas est fatal !", pay = 1380 },
    },
    chests = {
      { id = "fa_c1", dx = 180, dy = -95, item = "lune", qty = 1, label = "Pierre Lune" },
      { id = "fa_c2", dx = -180, dy = -95, item = "totalsoin", qty = 4, label = "4× Total Soin" },
      { id = "fa_c3", dx = 85, dy = 240, item = "bisball", qty = 4, label = "4× Bis Ball" },
    },
    sanctuaries = {
      { id = "san_mewtwo",    sp = 150, lvl = 70, dx = 0,    dy = 300, needLeague = "kanto", place = "Caverne Azurée" },
      { id = "san_registeel", sp = 379, lvl = 50, dx = -205, dy = 250, needBadges = 6,       place = "Tombeau Antique" },
      { id = "san_deoxys",    sp = 386, lvl = 70, dx = 205,  dy = 250, needLeague = "hoenn", place = "Île Aurore" },
    },
  },

  celeste = {
    id = "celeste",
    name = "Sanctuaire Céleste",
    subtitle = "Plateau Indigo & Pilier Céleste",
    biome = "feerique",
    weather = "petales",
    defaultHour = 16.5,
    seed = 808,
    levelRange = { 42, 72 },
    desc = "Cerisiers en fleurs, cristaux célestes, Ligue de Kanto, Ligue de Hoenn, Pierre Rochard et Rayquaza !",
    wowZones = { "reflet de lune", "moonglade", "quel danas", "pitons du tonnerre", "thunder bluff" },
    wildWeights = { Psychic = 4, Dragon = 3.5, Electric = 3, Flying = 2.5, Steel = 2, Normal = 1.5 },
    wildSig = { 35, 39, 63, 113, 125, 133, 137, 147, 148, 175, 177, 202, 242, 280, 281, 311, 312, 333, 337, 338, 358, 371, 374 },
    props = {
      trees = { { "cerisier", 110, 120 }, { "bouleau", 102, 65 }, { "arbre", 100, 45 } },
      rocks = 50, bushes = 85, mushrooms = 28, stumps = 14, crystals = 36, ruins = 4,
      villageStyle = "celeste",
    },
    gyms = {
      { region = "hoenn", idx = 7, dx = 148, dy = 42 },    -- Lévy & Tatia (Psy)
    },
    leagueHub = true, -- Presence du Palais de la Ligue (Kanto + Hoenn + Defi Pierre Rochard)
    trainers = {
      { id = "ce_t1", name = "Topdresseur Lucas", dx = 140, dy = 165, lvl = 50, team = { 149, 212, 282 }, line = "Seuls les dresseurs dignes de la Ligue passent ici !", pay = 1850 },
      { id = "ce_t2", name = "Rival Sacha (Ultime)", rival = 3, dx = -135, dy = 170, lvl = 56, line = "Notre grand duel avant la Ligue Pokémon !", pay = 2600 },
    },
    chests = {
      { id = "ce_c1", dx = 175, dy = -110, item = "hyperball", qty = 6, label = "6× Hyper Ball" },
      { id = "ce_c2", dx = -175, dy = -110, item = "dentocean", qty = 1, label = "Dent Océan" },
      { id = "ce_c3", dx = 120, dy = 240, item = "ecailleocean", qty = 1, label = "Écaille Océan" },
    },
    sanctuaries = {
      { id = "san_rayquaza", sp = 384, lvl = 70, dx = 0,    dy = 310, needLeague = "hoenn", place = "Pilier Céleste" },
      { id = "san_electhor", sp = 145, lvl = 55, dx = -220, dy = 250, needBadges = 6,       place = "Pic d'Électhor" },
      { id = "san_mew",      sp = 151, lvl = 60, dx = 220,  dy = 250, needLeague = "kanto", place = "Sanctuaire de Mew" },
      { id = "san_jirachi",  sp = 385, lvl = 55, dx = -115, dy = 285, needBadges = 8,       place = "Autel des Vœux" },
    },
  },
}

-- Resolve le Monde 3D correspondant au nom de zone WoW (GetRealZoneText / GetZoneText)
function Z.WorldIdForWoWZone(zoneText, subZoneText)
  local MON = ns.Mon
  local norm = MON and MON.Norm or function(s) return string.lower(tostring(s or "")) end
  local n = norm(zoneText)
  if n ~= "" then
    for _, id in ipairs(Z.ORDER) do
      local w = Z.WORLDS[id]
      for _, key in ipairs(w.wowZones) do
        if string.find(n, key, 1, true) then
          return id, w
        end
      end
    end
  end
  -- Fallback sous-zone aquatique -> Littoral
  if subZoneText and MON and MON.IsWaterSub and MON.IsWaterSub(subZoneText) then
    return "littoral", Z.WORLDS.littoral
  end
  return "plaines", Z.WORLDS.plaines
end

-- Calcule le meilleur pool sauvage : fusionne la zone WoW exacte (si presente) avec le Monde 3D actuel
function Z.PickWildForWorld(worldId, wowZone, wowSub, opts)
  local MON = ns.Mon
  local W = Z.WORLDS[worldId] or Z.WORLDS.plaines
  opts = opts or {}

  -- Niveau adapte intelligemment a l'equipe et a la fourchette du monde
  local avg = MON.TeamAvg()
  local lo, hi = W.levelRange[1], W.levelRange[2]
  local baseLvl = math.floor(avg * 0.65 + (lo + hi) * 0.175 + 0.5)
  baseLvl = math.max(lo, math.min(math.max(hi, math.floor(avg) + 3), baseLvl))
  local lvl = baseLvl + math.random(-2, 2)
  if lvl < 2 then lvl = 2 elseif lvl > 100 then lvl = 100 end

  -- Chance Shiny (amelioree par le Charme Chroma au rang Chercheur 7+)
  local shinyOdds = 512
  if MON.P and MON.P.adv and (MON.P.adv.rank or 0) >= 7 then shinyOdds = 180 end
  local isShiny = opts.shiny or (math.random(1, shinyOdds) == 1)

  -- Si la zone WoW correspond a ce monde, on profite des rencontres exactes WoW de PokeFly V8
  local useWowZone = wowZone and wowZone ~= "" and (Z.WorldIdForWoWZone(wowZone, wowSub) == worldId)
  if useWowZone then
    local mon, z, water = MON.PickWild(wowZone, wowSub, { level = lvl, shiny = isShiny })
    mon.met = W.name .. " (" .. (z and z.label or wowZone) .. ")"
    return mon, W, water
  end

  -- Sinon, tirage directement sur la table du Monde 3D (toutes les 386 especes)
  local pseudoZone = { label = W.name, w = W.wildWeights, sig = W.wildSig, water = (worldId == "littoral") }
  local wts, total = MON.ZoneWeights(pseudoZone, worldId == "littoral", lvl)
  local R = ns.Roster
  local id = W.wildSig[math.random(1, #W.wildSig)]
  for _ = 1, 2 do
    local r = math.random() * total
    for i = 1, #R do
      r = r - wts[i]
      if r <= 0 and wts[i] > 0 then id = i break end
    end
    id = MON.Devolve(id, lvl)
    if lvl >= 20 or MON.BaseTotal(id) <= 440 then break end
  end
  local mon = MON.NewMon(id, lvl, { shiny = isShiny, met = W.name })
  return mon, W, (worldId == "littoral")
end
