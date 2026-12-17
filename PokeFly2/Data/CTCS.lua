-- Data/CTCS.lua : Capsules Techniques (CT01-CT50, usage unique) et Capsules Secrètes (CS01-CS08, réutilisables à l'infini)
-- inspirées fidèlement des jeux Pokémon Game Boy (Rouge/Bleu, Or/Argent, Rubis/Saphir/Émeraude).
local _, ns = ...
local CT = {}
ns.CTCS = CT

-- Liste ordonnée : { key, code, moveId, price, kind ("ct"|"cs"), tag ("univ"|"evo"|"fly"|"surf"|"cut"|"str"|"type") }
CT.LIST = {
  -- ===== CS01 à CS08 (réutilisables à l'infini une fois achetées) =====
  { key = "cs01", code = "CS01", moveId = 15,  price = 1500, kind = "cs", tag = "cut"  }, -- Coupe
  { key = "cs02", code = "CS02", moveId = 19,  price = 3000, kind = "cs", tag = "fly"  }, -- Vol
  { key = "cs03", code = "CS03", moveId = 57,  price = 4000, kind = "cs", tag = "surf" }, -- Surf
  { key = "cs04", code = "CS04", moveId = 70,  price = 2500, kind = "cs", tag = "str"  }, -- Force
  { key = "cs05", code = "CS05", moveId = 148, price = 1200, kind = "cs", tag = "flash"}, -- Flash
  { key = "cs06", code = "CS06", moveId = 249, price = 1500, kind = "cs", tag = "str"  }, -- Éclate-Roc
  { key = "cs07", code = "CS07", moveId = 127, price = 3500, kind = "cs", tag = "surf" }, -- Cascade
  { key = "cs08", code = "CS08", moveId = 250, price = 2000, kind = "cs", tag = "surf" }, -- Siphon

  -- ===== CT01 à CT50 (usage unique comme sur Game Boy) =====
  { key = "ct01", code = "CT01", moveId = 264, price = 3000, kind = "ct", tag = "punch" }, -- Mitra-Poing
  { key = "ct02", code = "CT02", moveId = 337, price = 3500, kind = "ct", tag = "claw"  }, -- Draco-Griffe
  { key = "ct03", code = "CT03", moveId = 352, price = 2500, kind = "ct", tag = "water" }, -- Vibraqua
  { key = "ct04", code = "CT04", moveId = 347, price = 2500, kind = "ct", tag = "mind"  }, -- Plénitude
  { key = "ct05", code = "CT05", moveId = 14,  price = 2500, kind = "ct", tag = "cut"   }, -- Danse Lames
  { key = "ct06", code = "CT06", moveId = 92,  price = 3000, kind = "ct", tag = "univ"  }, -- Toxik
  { key = "ct07", code = "CT07", moveId = 7,   price = 3000, kind = "ct", tag = "fire_p"}, -- Poing Feu
  { key = "ct08", code = "CT08", moveId = 8,   price = 3000, kind = "ct", tag = "ice_p" }, -- Poing Glace
  { key = "ct09", code = "CT09", moveId = 9,   price = 3000, kind = "ct", tag = "elec_p"}, -- Poing Éclair
  { key = "ct10", code = "CT10", moveId = 237, price = 2000, kind = "ct", tag = "univ"  }, -- Puissance Cachée
  { key = "ct11", code = "CT11", moveId = 339, price = 2500, kind = "ct", tag = "str"   }, -- Gonflette
  { key = "ct12", code = "CT12", moveId = 61,  price = 2000, kind = "ct", tag = "water" }, -- Bulles d'O
  { key = "ct13", code = "CT13", moveId = 58,  price = 4000, kind = "ct", tag = "ice"   }, -- Laser Glace
  { key = "ct14", code = "CT14", moveId = 59,  price = 5500, kind = "ct", tag = "ice"   }, -- Blizzard
  { key = "ct15", code = "CT15", moveId = 63,  price = 5500, kind = "ct", tag = "evo"   }, -- Ultralaser
  { key = "ct16", code = "CT16", moveId = 113, price = 2000, kind = "ct", tag = "mind"  }, -- Mur Lumière
  { key = "ct17", code = "CT17", moveId = 34,  price = 3000, kind = "ct", tag = "univ"  }, -- Plaquage
  { key = "ct18", code = "CT18", moveId = 196, price = 2000, kind = "ct", tag = "ice"   }, -- Vent Glace
  { key = "ct19", code = "CT19", moveId = 202, price = 3000, kind = "ct", tag = "grass" }, -- Giga-Sangsue
  { key = "ct20", code = "CT20", moveId = 38,  price = 3500, kind = "ct", tag = "univ"  }, -- Damoclès
  { key = "ct21", code = "CT21", moveId = 216, price = 2500, kind = "ct", tag = "univ"  }, -- Retour
  { key = "ct22", code = "CT22", moveId = 76,  price = 4500, kind = "ct", tag = "solar" }, -- Lance-Soleil
  { key = "ct23", code = "CT23", moveId = 231, price = 3500, kind = "ct", tag = "tail"  }, -- Queue de Fer
  { key = "ct24", code = "CT24", moveId = 85,  price = 4000, kind = "ct", tag = "elec"  }, -- Tonnerre
  { key = "ct25", code = "CT25", moveId = 87,  price = 5500, kind = "ct", tag = "elec"  }, -- Fatal-Foudre
  { key = "ct26", code = "CT26", moveId = 89,  price = 4500, kind = "ct", tag = "quake" }, -- Séisme
  { key = "ct27", code = "CT27", moveId = 157, price = 3000, kind = "ct", tag = "rock"  }, -- Éboulement
  { key = "ct28", code = "CT28", moveId = 91,  price = 3000, kind = "ct", tag = "dig"   }, -- Tunnel
  { key = "ct29", code = "CT29", moveId = 94,  price = 4000, kind = "ct", tag = "mind"  }, -- Psyko
  { key = "ct30", code = "CT30", moveId = 247, price = 3500, kind = "ct", tag = "shadow"}, -- Ball'Ombre
  { key = "ct31", code = "CT31", moveId = 242, price = 3500, kind = "ct", tag = "bite"  }, -- Mâchouille
  { key = "ct32", code = "CT32", moveId = 104, price = 2000, kind = "ct", tag = "univ"  }, -- Reflet
  { key = "ct33", code = "CT33", moveId = 115, price = 2000, kind = "ct", tag = "mind"  }, -- Protection
  { key = "ct34", code = "CT34", moveId = 86,  price = 2500, kind = "ct", tag = "elec"  }, -- Cage Éclair
  { key = "ct35", code = "CT35", moveId = 53,  price = 4000, kind = "ct", tag = "fire"  }, -- Lance-Flammes
  { key = "ct36", code = "CT36", moveId = 188, price = 3500, kind = "ct", tag = "poison"}, -- Bombe Beurk
  { key = "ct37", code = "CT37", moveId = 317, price = 2000, kind = "ct", tag = "rock"  }, -- Tomberoche
  { key = "ct38", code = "CT38", moveId = 126, price = 5500, kind = "ct", tag = "fire"  }, -- Déflagration
  { key = "ct39", code = "CT39", moveId = 129, price = 2000, kind = "ct", tag = "univ"  }, -- Météores
  { key = "ct40", code = "CT40", moveId = 332, price = 3000, kind = "ct", tag = "fly"   }, -- Aéropique
  { key = "ct41", code = "CT41", moveId = 211, price = 3000, kind = "ct", tag = "fly"   }, -- Ailes d'Acier
  { key = "ct42", code = "CT42", moveId = 324, price = 3000, kind = "ct", tag = "bug"   }, -- Rayon Signal
  { key = "ct43", code = "CT43", moveId = 261, price = 2500, kind = "ct", tag = "ghostf"}, -- Feu Follet
  { key = "ct44", code = "CT44", moveId = 156, price = 2500, kind = "ct", tag = "univ"  }, -- Repos
  { key = "ct45", code = "CT45", moveId = 206, price = 2000, kind = "ct", tag = "cut"   }, -- Faux-Chage
  { key = "ct46", code = "CT46", moveId = 168, price = 2000, kind = "ct", tag = "dark"  }, -- Larcin
  { key = "ct47", code = "CT47", moveId = 164, price = 3000, kind = "ct", tag = "univ"  }, -- Clonage
  { key = "ct48", code = "CT48", moveId = 138, price = 3000, kind = "ct", tag = "mind"  }, -- Dévorêve
  { key = "ct49", code = "CT49", moveId = 161, price = 3000, kind = "ct", tag = "tri"   }, -- Triplattaque
  { key = "ct50", code = "CT50", moveId = 153, price = 5000, kind = "ct", tag = "boom"  }, -- Explosion
}

CT.BY_KEY = {}
CT.BY_MOVE = {}

-- Enregistre toutes les CT/CS dans ns.World.items afin que le sac, la boutique et PokeFlyCheat les connaissent automatiquement
local D = ns.Data
local W = ns.World
local TYPE_FR = {
  Normal = "Normal", Fire = "Feu", Water = "Eau", Grass = "Plante",
  Electric = "Électrik", Ice = "Glace", Fighting = "Combat", Poison = "Poison",
  Ground = "Sol", Flying = "Vol", Psychic = "Psy", Bug = "Insecte",
  Rock = "Roche", Ghost = "Spectre", Dragon = "Dragon", Dark = "Ténèbres", Steel = "Acier",
}

for _, entry in ipairs(CT.LIST) do
  local mv = D and D.moves and D.moves[entry.moveId]
  local mName = (mv and mv.n) or ("Attaque #" .. tostring(entry.moveId))
  local mType = (mv and mv.t) or "Normal"
  local mTypeFr = TYPE_FR[mType] or mType
  local pwr = (mv and mv.p and mv.p > 0) and ("Force " .. mv.p) or "Statut"
  local pp = (mv and mv.pp) or 15
  local isCS = (entry.kind == "cs")
  entry.moveName = mName
  entry.moveType = mType
  entry.moveTypeFr = mTypeFr
  entry.power = (mv and mv.p) or 0
  entry.pp = pp
  entry.reusable = isCS
  entry.name = entry.code .. " " .. mName
  entry.desc = mTypeFr .. " · " .. pwr .. " · PP " .. pp .. (isCS and " · Réutilisable ∞" or " · Usage unique")
  CT.BY_KEY[entry.key] = entry
  CT.BY_MOVE[entry.moveId] = entry

  if W and W.items then
    W.items[#W.items + 1] = {
      key = entry.key,
      name = entry.name,
      kind = entry.kind,
      code = entry.code,
      moveId = entry.moveId,
      moveType = mType,
      price = entry.price,
      reusable = isCS,
      tm = true,
      desc = entry.desc,
    }
  end
end

-- Espèces ultra-limitées des jeux Game Boy (ne peuvent pas apprendre les CT classiques)
local NO_TM = {
  [10] = true, [11] = true, [13] = true, [14] = true, [129] = true,
  [132] = true, [201] = true, [202] = true, [265] = true, [266] = true,
  [268] = true, [360] = true, [374] = true,
}

-- Groupes d'affinité par type (fidèles aux pools de CT/CS Game Boy)
local AFFINITY = {
  cut    = { Normal = true, Grass = true, Bug = true, Steel = true, Dark = true, Fighting = true, Dragon = true, Ground = true },
  fly    = { Flying = true, Dragon = true },
  surf   = { Water = true, Ice = true, Dragon = true },
  str    = { Normal = true, Fighting = true, Rock = true, Ground = true, Steel = true, Dragon = true, Fire = true, Water = true, Dark = true },
  flash  = { Electric = true, Psychic = true, Grass = true, Normal = true, Ghost = true, Steel = true, Water = true, Fire = true },
  punch  = { Fighting = true, Normal = true, Rock = true, Ground = true, Dark = true, Fire = true, Electric = true, Ice = true },
  claw   = { Dragon = true, Fire = true, Steel = true, Dark = true, Ground = true, Fighting = true },
  water  = { Water = true, Ice = true, Dragon = true, Normal = true, Psychic = true },
  mind   = { Psychic = true, Ghost = true, Electric = true, Normal = true, Ice = true, Dark = true, Dragon = true },
  fire_p = { Fire = true, Fighting = true, Normal = true, Dragon = true, Electric = true },
  ice_p  = { Ice = true, Water = true, Fighting = true, Normal = true, Psychic = true },
  elec_p = { Electric = true, Fighting = true, Normal = true, Steel = true, Psychic = true },
  ice    = { Ice = true, Water = true, Normal = true, Dragon = true, Psychic = true },
  grass  = { Grass = true, Bug = true, Poison = true, Ghost = true },
  solar  = { Grass = true, Fire = true, Bug = true, Psychic = true, Normal = true },
  tail   = { Steel = true, Normal = true, Dragon = true, Ground = true, Rock = true, Electric = true, Fire = true, Water = true, Dark = true, Poison = true },
  elec   = { Electric = true, Steel = true, Normal = true, Psychic = true, Dragon = true, Ghost = true },
  quake  = { Ground = true, Rock = true, Steel = true, Fighting = true, Dragon = true, Normal = true, Fire = true, Water = true, Poison = true },
  rock   = { Rock = true, Ground = true, Fighting = true, Steel = true, Normal = true, Fire = true, Dragon = true },
  dig    = { Ground = true, Rock = true, Normal = true, Fire = true, Poison = true, Fighting = true, Dark = true, Bug = true, Steel = true },
  shadow = { Ghost = true, Psychic = true, Dark = true, Normal = true, Poison = true },
  bite   = { Dark = true, Dragon = true, Water = true, Fire = true, Ground = true, Rock = true, Normal = true, Steel = true },
  fire   = { Fire = true, Dragon = true, Normal = true, Rock = true, Ground = true, Poison = true },
  poison = { Poison = true, Grass = true, Bug = true, Ground = true, Ghost = true, Dark = true },
  bug    = { Bug = true, Psychic = true, Electric = true, Water = true, Ice = true, Grass = true },
  ghostf = { Fire = true, Ghost = true, Psychic = true, Dark = true },
  dark   = { Dark = true, Ghost = true, Poison = true, Normal = true, Flying = true, Fighting = true, Bug = true },
  tri    = { Normal = true, Electric = true, Ice = true, Fire = true, Psychic = true, Steel = true },
  boom   = { Rock = true, Ground = true, Steel = true, Electric = true, Poison = true, Fire = true, Grass = true, Ghost = true },
}

-- Exceptions célèbres Game Boy (ex: Dracaufeu/Dracolosse/Libégon apprennent Vol, Pikachu/Ronflex/Nidoking apprennent Surf, etc.)
local EXTRA_SPECIES = {
  fly  = { [6] = true, [149] = true, [150] = true, [330] = true, [373] = true, [380] = true, [381] = true, [384] = true },
  surf = { [25] = true, [26] = true, [31] = true, [34] = true, [112] = true, [115] = true, [143] = true, [149] = true, [248] = true, [263] = true, [264] = true, [306] = true, [384] = true },
  fire = { [31] = true, [34] = true, [112] = true, [143] = true, [149] = true, [150] = true, [248] = true, [330] = true, [373] = true, [383] = true, [384] = true },
  elec = { [25] = true, [26] = true, [31] = true, [34] = true, [94] = true, [113] = true, [121] = true, [131] = true, [143] = true, [149] = true, [150] = true, [248] = true, [382] = true, [384] = true },
}

local function HasTypeInLine(sp, map)
  local R = ns.Roster
  local cur, guard = sp, 0
  while cur and R and R[cur] and guard < 4 do
    for _, ty in ipairs(R[cur].types or {}) do
      if map[ty] then return true end
    end
    cur = D and D.species and D.species[cur] and D.species[cur].from
    guard = guard + 1
  end
  return false
end

local function IsEvolvedOrSingle(sp)
  local sd = D and D.species and D.species[sp]
  if not sd then return false end
  return (#(sd.evo or {}) == 0)
end

-- Attaque apprise par niveau, par l'espèce ou ses pré-évolutions
local function NiveauLegal(sp, id)
  local guard = 0
  while sp and D.species[sp] and guard < 4 do
    local l = D.species[sp].learn or {}
    for i = 2, #l, 2 do if l[i] == id then return true end end
    sp, guard = D.species[sp].from, guard + 1
  end
  return false
end

-- Vérifie si un Pokémon peut apprendre la CT/CS donnée ; renvoie ok (bool), raison (string|nil)
function CT.CanLearn(mon, key)
  local entry = CT.BY_KEY[key]
  if not entry then return false, "Capsule inconnue." end
  if not mon or not mon.sp then return false, "Pokémon invalide." end
  -- Déjà connue ?
  for _, id in ipairs(mon.moves or {}) do
    if id == entry.moveId then return false, "Déjà apprise" end
  end
  -- Mew (#151) apprend TOUTES les CT et CS (règle canonique Game Boy)
  if mon.sp == 151 then return true end
  -- Espèces qui n'apprennent pas de CT/CS
  if NO_TM[mon.sp] then return false, "Incompatible" end
  -- Déjà dans son learnset naturel (ou pré-évolution) ?
  -- (lu dans la vraie liste de l'espece : Mon.MoveLegal accepte tout depuis le retrait de l'anti-triche)
  if NiveauLegal(mon.sp, entry.moveId) then return true end

  local tag = entry.tag
  if tag == "univ" then return true end
  if tag == "evo" then
    return IsEvolvedOrSingle(mon.sp), IsEvolvedOrSingle(mon.sp) and nil or "Forme finale requise"
  end
  if EXTRA_SPECIES[tag] and EXTRA_SPECIES[tag][mon.sp] then return true end
  local aff = AFFINITY[tag]
  if aff and HasTypeInLine(mon.sp, aff) then return true end
  -- Même type que l'attaque directement
  if entry.moveType and HasTypeInLine(mon.sp, { [entry.moveType] = true }) then return true end
  return false, "Incompatible"
end

-- Enseigne une CT ou CS à un Pokémon.
-- Si le Pokémon a déjà 4 attaques et replaceSlot est nil, renvoie false, "FULL" pour demander quel emplacement remplacer.
function CT.Teach(mon, key, replaceSlot)
  local MON = ns.Mon
  local entry = CT.BY_KEY[key]
  if not entry then return false, "Capsule inconnue." end
  if not MON or MON.BagCount(key) <= 0 then return false, "Tu ne possèdes pas cette capsule." end
  local ok, why = CT.CanLearn(mon, key)
  if not ok then return false, why or "Ce Pokémon ne peut pas apprendre cette attaque." end

  local mv = D and D.moves and D.moves[entry.moveId]
  if not mv then return false, "Attaque introuvable." end
  mon.moves = mon.moves or {}
  mon.pp = mon.pp or {}

  local oldName = nil
  if #mon.moves < 4 then
    local idx = #mon.moves + 1
    mon.moves[idx] = entry.moveId
    mon.pp[idx] = mv.pp
  else
    local slot = tonumber(replaceSlot)
    if not slot or slot < 1 or slot > 4 then
      return false, "FULL"
    end
    local oldId = mon.moves[slot]
    oldName = (D.moves[oldId] and D.moves[oldId].n) or ("#" .. tostring(oldId))
    mon.moves[slot] = entry.moveId
    mon.pp[slot] = mv.pp
  end

  -- Consomme la CT (usage unique) ; conserve la CS (infinie)
  if not entry.reusable then
    MON.BagAdd(key, -1)
  end

  -- Son Game Boy d'apprentissage
  if PlaySoundFile and ns.Audio and ns.Audio.Enabled and ns.Audio.Enabled() then
    pcall(PlaySoundFile, ns.Types.SOUND_DIR .. "ct_appris.ogg", "SFX")
  end

  local pName = (ns.Roster and ns.Roster[mon.sp] and ns.Roster[mon.sp].name) or ("#" .. tostring(mon.sp))
  local msg
  if oldName then
    msg = "1, 2 et... Tadaa ! " .. pName .. " oublie " .. oldName .. " et apprend " .. entry.moveName .. " !"
  else
    msg = "1, 2 et... Tadaa ! " .. pName .. " apprend " .. entry.moveName .. " !"
  end
  return true, msg, oldName, entry.moveName
end
