-- Core/Adventure.lua : aventure complete inspiree des jeux Switch (Ecarlate/Violet + Legends Arceus) :
-- 9 Starters (Gen 1-3), 10 Chapitres d'histoire, Rangs Chercheur Pokedex (1* a 10*),
-- capture rapide hors combat (facon Legends Arceus) et interactions 3D unifiees.
local _, ns = ...
local A = {}
ns.Adventure = A

-- Les 9 Starters (Kanto, Johto, Hoenn)
A.STARTERS = {
  { sp = 1,   gen = "Kanto", desc = "Plante / Poison · Équilibré & statuts" },
  { sp = 4,   gen = "Kanto", desc = "Feu · Puissant attaquant spécial" },
  { sp = 7,   gen = "Kanto", desc = "Eau · Robuste et fiable" },
  { sp = 152, gen = "Johto", desc = "Plante · Défensif et endurant" },
  { sp = 155, gen = "Johto", desc = "Feu · Rapide et explosif" },
  { sp = 158, gen = "Johto", desc = "Eau · Puissante mâchoire physique" },
  { sp = 252, gen = "Hoenn", desc = "Plante · Agile et critique" },
  { sp = 255, gen = "Hoenn", desc = "Feu · Devient Feu / Combat" },
  { sp = 258, gen = "Hoenn", desc = "Eau · Devient Eau / Sol" },
}

-- 10 Chapitres d'histoire principale
A.CHAPTERS = {
  {
    id = 1, title = "Le Premier Compagnon",
    goal = "Choisis ton Pokémon de départ auprès du Professeur Chen.",
    check = function() return ns.Mon.HasStarter() end,
    rewardText = "5× Poké Ball, 3× Potion",
    reward = function() ns.Mon.BagAdd("pokeball", 5) ns.Mon.BagAdd("potion", 3) end,
  },
  {
    id = 2, title = "Premiers Pas",
    goal = "Prends la route au nord de Bourg Palette et capture 3 espèces de Pokémon.",
    check = function() local _, c = ns.Mon.DexCount() return c >= 3 end,
    rewardText = "1 000 P$ + 5× Super Ball",
    reward = function() ns.Mon.P.money = ns.Mon.P.money + 1000 ns.Mon.BagAdd("superball", 5) end,
  },
  {
    id = 3, title = "La Première Arène",
    goal = "Défie et remporte un 1er Badge d'Arène (Pierre t'attend à Argenta).",
    check = function() return (ns.Mon.BadgeCount() + ns.Mon.BadgeCountH()) >= 1 end,
    rewardText = "1 500 P$ + 3× Super Potion",
    reward = function() ns.Mon.P.money = ns.Mon.P.money + 1500 ns.Mon.BagAdd("superpotion", 3) end,
  },
  {
    id = 4, title = "L'Appel des Mondes",
    goal = "Visite 3 villes ou mondes différents et obtiens 3 Badges.",
    check = function()
      local v = 0
      for _ in pairs(ns.Mon.P.adv.visited or {}) do v = v + 1 end
      return v >= 3 and (ns.Mon.BadgeCount() + ns.Mon.BadgeCountH()) >= 3
    end,
    rewardText = "2 500 P$ + 5× Hyper Ball",
    reward = function() ns.Mon.P.money = ns.Mon.P.money + 2500 ns.Mon.BagAdd("hyperball", 5) end,
  },
  {
    id = 5, title = "La Route des Champions",
    goal = "Obtiens 6 Badges au total (Kanto & Hoenn) et capture 15 espèces.",
    check = function()
      local _, c = ns.Mon.DexCount()
      return (ns.Mon.BadgeCount() + ns.Mon.BadgeCountH()) >= 6 and c >= 15
    end,
    rewardText = "4 000 P$ + 1× Fil de Liaison",
    reward = function() ns.Mon.P.money = ns.Mon.P.money + 4000 ns.Mon.BagAdd("liaison", 1) end,
  },
  {
    id = 6, title = "Aux Portes de la Ligue",
    goal = "Réunis les 8 Badges de Kanto OU les 8 Badges de Hoenn.",
    check = function() return ns.Mon.BadgeCount() >= 8 or ns.Mon.BadgeCountH() >= 8 end,
    rewardText = "6 000 P$ + 5× Chrono Ball",
    reward = function() ns.Mon.P.money = ns.Mon.P.money + 6000 ns.Mon.BagAdd("chronoball", 5) end,
  },
  {
    id = 7, title = "Maître de la Ligue",
    goal = "Triomphe du Conseil 4 et du Maître (Kanto ou Hoenn) au Sanctuaire Céleste.",
    check = function() return (ns.Mon.P.league.wins or 0) >= 1 or (ns.Mon.P.leagueH.wins or 0) >= 1 end,
    rewardText = "10 000 P$ + 1× Master Ball",
    reward = function() ns.Mon.P.money = ns.Mon.P.money + 10000 ns.Mon.BagAdd("masterball", 1) end,
  },
  {
    id = 8, title = "L'Éveil des Sanctuaires",
    goal = "Capture un Pokémon Légendaire dans l'un des Sanctuaires 3D.",
    check = function()
      local legs = { 144, 145, 146, 150, 151, 243, 244, 245, 249, 250, 251, 377, 378, 379, 380, 381, 382, 383, 384, 385, 386 }
      for _, id in ipairs(legs) do if ns.Mon.P.dex.caught[id] then return true end end
      return false
    end,
    rewardText = "12 000 P$ + 10× Hyper Ball",
    reward = function() ns.Mon.P.money = ns.Mon.P.money + 12000 ns.Mon.BagAdd("hyperball", 10) end,
  },
  {
    id = 9, title = "Double Maître Kanto & Hoenn",
    goal = "Deviens Maître à la fois de la Ligue de Kanto ET de la Ligue de Hoenn.",
    check = function() return (ns.Mon.P.league.wins or 0) >= 1 and (ns.Mon.P.leagueH.wins or 0) >= 1 end,
    rewardText = "15 000 P$ + 5× Rappel",
    reward = function() ns.Mon.P.money = ns.Mon.P.money + 15000 ns.Mon.BagAdd("rappel", 5) end,
  },
  {
    id = 10, title = "Légende d'Émeraude",
    goal = "Capture Rayquaza au Pilier Céleste ou enregistre 150 espèces au Pokédex.",
    check = function()
      local _, c = ns.Mon.DexCount()
      return (ns.Mon.P.dex.caught[384] and true or false) or c >= 150
    end,
    rewardText = "25 000 P$ + 1× Master Ball",
    reward = function() ns.Mon.P.money = ns.Mon.P.money + 25000 ns.Mon.BagAdd("masterball", 1) end,
  },
}

-- Rangs de Chercheur Pokedex (facon Legends Arceus : 1* a 10*)
A.RESEARCH_RANKS = {
  { rank = 1,  need = 5,   title = "Apprenti",        reward = "5× Poké Ball + 500 P$",      give = function() ns.Mon.BagAdd("pokeball", 5) ns.Mon.P.money = ns.Mon.P.money + 500 end },
  { rank = 2,  need = 15,  title = "Explorateur",     reward = "5× Super Ball + 1 000 P$",   give = function() ns.Mon.BagAdd("superball", 5) ns.Mon.P.money = ns.Mon.P.money + 1000 end },
  { rank = 3,  need = 30,  title = "Naturaliste",     reward = "Pierre Feu + Eau + Plante", give = function() ns.Mon.BagAdd("feu", 1) ns.Mon.BagAdd("eau", 1) ns.Mon.BagAdd("plante", 1) end },
  { rank = 4,  need = 60,  title = "Spécialiste",     reward = "8× Hyper Ball + 2 500 P$",   give = function() ns.Mon.BagAdd("hyperball", 8) ns.Mon.P.money = ns.Mon.P.money + 2500 end },
  { rank = 5,  need = 100, title = "Érudit",          reward = "Fil de Liaison + 4 000 P$",  give = function() ns.Mon.BagAdd("liaison", 1) ns.Mon.P.money = ns.Mon.P.money + 4000 end },
  { rank = 6,  need = 150, title = "Maître Kanto",    reward = "10× Chrono Ball + 6 000 P$", give = function() ns.Mon.BagAdd("chronoball", 10) ns.Mon.P.money = ns.Mon.P.money + 6000 end },
  { rank = 7,  need = 200, title = "Chasseur Chroma", reward = "Charme Chroma (Shiny x3 !)", give = function() ns.Mon.P.money = ns.Mon.P.money + 8000 end },
  { rank = 8,  need = 251, title = "Maître Johto",    reward = "1× Master Ball + 10 000 P$", give = function() ns.Mon.BagAdd("masterball", 1) ns.Mon.P.money = ns.Mon.P.money + 10000 end },
  { rank = 9,  need = 320, title = "Maître Hoenn",    reward = "15× Hyper Ball + 15 000 P$", give = function() ns.Mon.BagAdd("hyperball", 15) ns.Mon.P.money = ns.Mon.P.money + 15000 end },
  { rank = 10, need = 386, title = "Légende Ultime",  reward = "3× Master Ball + 50 000 P$", give = function() ns.Mon.BagAdd("masterball", 3) ns.Mon.P.money = ns.Mon.P.money + 50000 end },
}

-- Choisit le Starter et lance l'aventure
function A.ChooseStarter(sp, versionKey)
  local MON = ns.Mon
  if versionKey and MON.SetVersion then MON.SetVersion(versionKey) end
  local m = MON.GiveStarter(sp)
  if m then
    MON.P.adv.starterChosen = true
    MON.P.adv.partnerUid = m.uid
    ns.World3D.RefreshPartner()
    A.CheckProgress()
  end
  return m
end

-- Verifie la progression des chapitres et des rangs Chercheur Pokedex
function A.CheckProgress()
  local MON = ns.Mon
  if not MON or not MON.P or not MON.P.adv then return {} end
  local adv = MON.P.adv
  local notes = {}

  -- Chapitres
  while adv.chapter <= #A.CHAPTERS do
    local ch = A.CHAPTERS[adv.chapter]
    if ch.check() then
      ch.reward()
      notes[#notes + 1] = "Chapitre " .. ch.id .. " terminé : " .. ch.title .. " (" .. ch.rewardText .. ") !"
      adv.chapter = adv.chapter + 1
    else
      break
    end
  end

  -- Rangs Chercheur Pokedex
  local _, caught = MON.DexCount()
  adv.claimedRanks = adv.claimedRanks or {}
  for _, rk in ipairs(A.RESEARCH_RANKS) do
    if caught >= rk.need and not adv.claimedRanks[rk.rank] then
      adv.claimedRanks[rk.rank] = true
      adv.rank = math.max(adv.rank or 0, rk.rank)
      rk.give()
      notes[#notes + 1] = "Rang Chercheur " .. rk.rank .. " atteint (" .. rk.title .. ") : " .. rk.reward .. " !"
    end
  end

  return notes
end

function A.CurrentObjective()
  local MON = ns.Mon
  local idx = (MON and MON.P and MON.P.adv and MON.P.adv.chapter) or 1
  if idx > #A.CHAPTERS then
    return { id = 10, done = true, title = "Aventure Complétée !", goal = "Complète le Pokédex National (386) et affronte tous les Légendaires !" }
  end
  return A.CHAPTERS[idx]
end

-- Capture rapide hors combat (touche [F], facon Legends Arceus !) sur un Pokemon sauvage proche
function A.QuickThrow(wildRef)
  local MON = ns.Mon
  if not wildRef or wildRef.kind ~= "wild" or not wildRef.mon then return false, "Aucun Pokémon sauvage à portée." end
  local key = (MON.BagCount("pokeball") > 0 and "pokeball")
    or (MON.BagCount("superball") > 0 and "superball")
    or (MON.BagCount("hyperball") > 0 and "hyperball")
  if not key then return false, "Aucune Ball dans ton sac !" end
  local it = MON.ItemByKey(key)
  if not (ns.CallCheatHook and ns.CallCheatHook("KeepBall", key)) then
    MON.BagAdd(key, -1)
  end
  local m = wildRef.mon
  local wildHooked = false
  if ns.CallCheatHook then
    local cw = ns.CallCheatHook("Wild", m)
    if type(cw) == "table" and cw.sp then m = cw end
    wildHooked = true
  end
  local st = MON.Stats(m)
  -- Bonus surprise hors combat : simule un Pokemon a 65% PV
  local caught = MON.TryCatch(it, st.hp, math.max(1, math.floor(st.hp * 0.65)), wildRef.sleep and "slp" or nil, MON.Species(m.sp).cr)
  if ns.CallCheatHook and ns.CallCheatHook("Catch", { sp = m.sp, level = m.lvl, hp = st.hp, maxhp = st.hp, mon = m }, key) then
    caught = true
  end
  local e = ns.World3D.e
  if caught then
    local captured = MON.DeepCopy and MON.DeepCopy(m) or m
    if ns.CallCheatHook then ns.CallCheatHook("BeforeCatch", captured) end
    MON.AddMon(captured)
    MON.P.stats.caught = (MON.P.stats.caught or 0) + 1
    MON.P.adv.quickCatch = (MON.P.adv.quickCatch or 0) + 1
    if captured.shiny then MON.P.stats.shinies = (MON.P.stats.shinies or 0) + 1 end
    if e then
      e:Burst({ tex = "etoile_croix", x = wildRef.x, y = wildRef.y, alt = 14, count = 18, speed = 55, vh = 45, size = 11, life = 0.8, r = 1, g = 0.90, b = 0.25, add = true })
      e:FloatText(wildRef.x, wildRef.y, 28, "CAPTURÉ !", { r = 1, g = 0.90, b = 0.25, size = 20, life = 1.3, vh = 20 })
    end
    ns.World3D.RemoveWild(wildRef)
    ns.Defis.Event("capture", { quick = true, sleep = wildRef.sleep })
    local notes = A.CheckProgress()
    return true, ns.Roster[captured.sp].name .. " capturé par lancer rapide (" .. it.name .. ") !", notes
  else
    if e then
      e:FloatText(wildRef.x, wildRef.y, 26, "Raté ! Combat !", { r = 1, g = 0.45, b = 0.35, size = 16, life = 1.0, vh = 18 })
    end
    -- S'il s'echappe, le combat s'engage aussitot !
    ns.Battle.Start({ kind = "wild", enemyMon = m, wildRef = wildRef, cheatWildDone = wildHooked })
    return false, ns.Roster[m.sp].name .. " a esquivé la " .. it.name .. " et attaque !"
  end
end

-- Interaction unifiee avec l'entite 3D la plus proche (touche [E] ou clic gauche)
function A.Interact(ref, uiHooks)
  local MON = ns.Mon
  uiHooks = uiHooks or {}
  if not ref then return false, "Rien à proximité." end
  if not MON.HasStarter() then
    if uiHooks.openStarter then uiHooks.openStarter() end
    return true, "Choisis d'abord ton starter !"
  end

  if ref.kind == "wild" then
    return ns.Battle.Start({ kind = "wild", enemyMon = ref.mon, wildRef = ref })
  elseif ns.Centre.TEXTE[ref.kind] then
    return ns.Centre.Interact(ref)
  elseif ns.Magasin and ns.Magasin.TEXTE[ref.kind] then
    return ns.Magasin.Interact(ref)
  elseif ns.Maison and ns.Maison.TEXTE[ref.kind] then
    return ns.Maison.Interact(ref)
  elseif ref.kind == "nurse" then
    MON.HealTeam()
    ns.World3D.RefreshPartner()
    local e = ns.World3D.e
    if e then
      e:Burst({ tex = "etoile_croix", x = ref.x, y = ref.y, alt = 20, count = 16, speed = 32, vh = 40, size = 10, life = 0.8, r = 1, g = 0.55, b = 0.78, add = true })
      e:FloatText(ref.x, ref.y, 34, "Équipe soignée !", { r = 0.42, g = 1, b = 0.60, size = 18, life = 1.4, vh = 14 })
    end
    if uiHooks.toast then uiHooks.toast(ref.name .. " : Ton équipe est en pleine forme !") end
    return true, "Équipe soignée !"
  elseif ref.kind == "mart" then
    if uiHooks.openShop then uiHooks.openShop() end
    return true, "Boutique ouverte"
  elseif ref.kind == "habitant" then
    if uiHooks.dialogue then uiHooks.dialogue(ref.name, ref.lines) end
    return true, ref.lines[1]
  elseif ref.kind == "bateau" then
    local ok, why = ns.Villes.Ouverte(ref.to)
    if not ok then
      if uiHooks.dialogue then uiHooks.dialogue(ref.name, "Le bateau n'est pas prêt pour toi. " .. why) end
      return false, why
    end
    if uiHooks.travelWorld then uiHooks.travelWorld(ref.to, ns.World3D.worldId) end
    return true, "En route !"
  elseif ref.kind == "prof" then
    if uiHooks.openAdventure then uiHooks.openAdventure() end
    return true, "Journal d'aventure ouvert"
  elseif ref.kind == "defis" or ref.kind == "troc" then
    if uiHooks.openDefis then uiHooks.openDefis() end
    return true, "Défis ouverts"
  elseif ref.kind == "recolte" then
    local ok, msg = ns.Defis.Gather(ref)
    if uiHooks.toast then uiHooks.toast(msg .. " !") end
    return ok, msg
  elseif ref.kind == "portal" then
    if uiHooks.openWorlds then uiHooks.openWorlds() end
    return true, "Carte des mondes ouverte"
  elseif ref.kind == "chest" then
    MON.BagAdd(ref.item, ref.qty)
    MON.P.adv.chests = MON.P.adv.chests or {}
    MON.P.adv.chests[ref.id] = true
    local e = ns.World3D.e
    if e then
      e:Burst({ tex = "etoile_croix", x = ref.x, y = ref.y, alt = 10, count = 16, speed = 48, vh = 45, size = 10, life = 0.8, r = 1, g = 0.88, b = 0.25, add = true })
      e:FloatText(ref.x, ref.y, 24, "+ " .. ref.labelTxt, { r = 1, g = 0.90, b = 0.30, size = 17, life = 1.4, vh = 18 })
    end
    ns.World3D.RemoveChest(ref)
    if uiHooks.toast then uiHooks.toast("Trouvé : " .. ref.labelTxt .. " !") end
    return true, "Trouvé : " .. ref.labelTxt
  elseif ref.kind == "trainer" then
    local team
    if ref.rival then
      team = ns.World3D.BuildRivalTeam(ref.rival, ref.lvl)
    else
      team = {}
      for _, sp in ipairs(ref.teamIds or { 25 }) do
        team[#team + 1] = MON.NewMon(sp, ref.lvl, { dv = { 9, 8, 8, 8 } })
      end
    end
    if uiHooks.toast and ref.line then uiHooks.toast(ref.name .. " : « " .. ref.line .. " »") end
    return ns.Battle.Start({
      kind = "trainer", enemyTeam = team, trainerName = ref.name,
      trainerId = ref.id, rivalTier = ref.rival, pay = ref.pay,
    })
  elseif ref.kind == "gym" then
    local reg = (ref.region == "hoenn") and "hoenn" or nil
    local list = MON.GymTeamList("gym", ref.idx, reg)
    local team = MON.TrainerTeam(list)
    if uiHooks.toast then uiHooks.toast("Arène : " .. ref.name .. " (" .. ref.title .. ") accepte ton défi !") end
    return ns.Battle.Start({
      kind = "gym", enemyTeam = team, trainerName = ref.name,
      gymIdx = ref.idx, region = ref.region,
    })
  elseif ref.kind == "league" then
    local reg = (ref.region == "hoenn") and "hoenn" or nil
    local bCount = (reg == "hoenn") and MON.BadgeCountH() or MON.BadgeCount()
    if bCount < 8 then
      local msg = "Il te faut les 8 Badges de " .. (reg == "hoenn" and "Hoenn" or "Kanto") .. " pour défier la Ligue ! (" .. bCount .. "/8)"
      if uiHooks.toast then uiHooks.toast(msg) end
      return false, msg
    end
    local L = MON.League(reg)
    local step = (L.step or 0) + 1
    local gInfo = MON.GymInfo("league", step, reg)
    if not gInfo then step = 1 gInfo = MON.GymInfo("league", 1, reg) end
    local team = MON.TrainerTeam(MON.GymTeamList("league", step, reg))
    if uiHooks.toast then uiHooks.toast("Ligue : " .. gInfo.name .. " (" .. gInfo.title .. ") !") end
    return ns.Battle.Start({
      kind = "league", enemyTeam = team, trainerName = gInfo.name,
      gymIdx = step, region = ref.region,
    })
  elseif ref.kind == "sanctuary" then
    local open, why = ns.World3D.SanctuaryOpen(ref)
    if not open then
      if uiHooks.toast then uiHooks.toast("Sanctuaire fermé : " .. why) end
      return false, why
    end
    local legMon = MON.NewMon(ref.sp, ref.lvl, { shiny = math.random(1, 256) == 1, met = ref.place })
    return ns.Battle.Start({ kind = "legend", enemyMon = legMon, trainerName = ref.name })
  end
  return false, "Interaction inconnue"
end
