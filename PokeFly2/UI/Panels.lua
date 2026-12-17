-- UI/Panels.lua : panneaux modaux style Switch de PokeFly 2.0 :
-- Starter (9 Starters 3D), Equipe/PC, Sac/Boutique, Pokedex National 386, Carte des 8 Mondes 3D,
-- Carnet d'Aventure (10 Chapitres, Badges Kanto/Hoenn, Ligues, Rangs Chercheur) et Evolutions.
local _, ns = ...
local P = {}
ns.Panels = P

local function BaseModal(parent, title, w, h)
  local W = ns.Widgets
  local f = W.Panel(parent, w or 860, h or 510, 0.05, 0.07, 0.12, 0.95, 0.30, 0.72, 1.0, 0.75)
  f:SetPoint("CENTER", parent, "CENTER", 0, 0)
  f:SetFrameLevel((parent:GetFrameLevel() or 10) + 40)
  f:EnableMouse(true)
  f:Hide()

  local hdr = W.Panel(f, (w or 860) - 4, 38, 0.09, 0.14, 0.24, 0.98, 0.30, 0.72, 1.0, 0.35)
  hdr:SetPoint("TOP", f, "TOP", 0, -2)
  f.title = W.Text(hdr, 16, title, 1, 0.90, 0.36)
  f.title:SetPoint("LEFT", hdr, "LEFT", 14, 0)

  local closeBtn = W.Button(hdr, 74, 26, "Fermer", 0.58, 0.16, 0.20, function() f:Hide() end)
  closeBtn:SetPoint("RIGHT", hdr, "RIGHT", -8, 0)
  f.closeBtn = closeBtn
  return f
end

function P.Init(root, callbacks)
  P.root = root
  P.cb = callbacks or {}
  P.modals = {}
  local W = ns.Widgets

  local function CloseAll(except)
    for _, m in pairs(P.modals) do
      if m ~= except then m:Hide() end
    end
  end
  P.CloseAll = CloseAll

  -- =========================================================================
  -- 1. ECRAN DE CHOIX DU STARTER (9 Starters Gen 1 / 2 / 3 en 3D + Version)
  -- =========================================================================
  do
    local f = BaseModal(root, "Bienvenue dans PokeFly 2.0 — Choisis ton Pokémon de départ !", 920, 540)
    f.closeBtn:Hide()
    P.modals.starter = f

    local sub = W.Text(f, 13, "Prof. Chen & Prof. Seko : Choisis ton partenaire parmi Kanto, Johto ou Hoenn. Il t'accompagnera de ville en ville !", 0.86, 0.92, 1)
    sub:SetPoint("TOP", f, "TOP", 0, -48)

    local chosenVer = "emeraude"
    local verBtns = {}
    local verLabel = W.Text(f, 12, "Version Hoenn :", 0.85, 0.88, 0.95)
    verLabel:SetPoint("TOPLEFT", f, "TOPLEFT", 24, -74)
    for i, v in ipairs({ { "rubis", "Rubis", 0.76, 0.20, 0.22 }, { "saphir", "Saphir", 0.18, 0.42, 0.80 }, { "emeraude", "Émeraude", 0.16, 0.62, 0.36 } }) do
      local b = W.Button(f, 96, 24, v[2], v[3], v[4], v[5], function()
        chosenVer = v[1]
        for k, ob in ipairs(verBtns) do ob:SetAlpha(k == i and 1 or 0.48) end
      end)
      b:SetPoint("LEFT", verLabel, "RIGHT", 10 + (i - 1) * 104, 0)
      b:SetAlpha(v[1] == chosenVer and 1 or 0.48)
      verBtns[i] = b
    end

    local cards = {}
    for i, st in ipairs(ns.Adventure.STARTERS) do
      local col = (i - 1) % 3
      local row = math.floor((i - 1) / 3)
      local card = W.Panel(f, 282, 132, 0.08, 0.12, 0.20, 0.92, 0.35, 0.65, 0.95, 0.55)
      card:SetPoint("TOPLEFT", f, "TOPLEFT", 24 + col * 294, -108 - row * 140)
      local icon = W.PokeIcon(card, 92)
      icon:SetPoint("LEFT", card, "LEFT", 8, 0)
      icon:SetSpecies(st.sp, false)

      local info = ns.Roster[st.sp]
      local tCol = ns.Types.COLORS[info.types[1]] or { 0.4, 0.7, 1 }
      card:SetBorderColor(tCol[1], tCol[2], tCol[3], 0.85)
      local nm = W.Text(card, 15, info.name, 1, 0.95, 0.80)
      nm:SetPoint("TOPLEFT", card, "TOPLEFT", 106, -12)
      local gn = W.Text(card, 11, st.gen .. " · #" .. string.format("%03d", st.sp), tCol[1], tCol[2], tCol[3])
      gn:SetPoint("TOPLEFT", nm, "BOTTOMLEFT", 0, -3)
      local ds = W.Text(card, 11, st.desc, 0.82, 0.86, 0.92)
      ds:SetPoint("TOPLEFT", gn, "BOTTOMLEFT", 0, -6)
      ds:SetWidth(166)
      ds:SetJustifyH("LEFT")

      local pick = W.Button(card, 146, 26, "Choisir " .. info.name, tCol[1] * 0.72, tCol[2] * 0.72, tCol[3] * 0.72, function()
        ns.Adventure.ChooseStarter(st.sp, chosenVer)
        f:Hide()
        if P.cb.onRefresh then P.cb.onRefresh() end
        if P.cb.toast then P.cb.toast(info.name .. " rejoint ton équipe ! Bonne aventure !") end
      end)
      pick:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -10, 10)
      cards[i] = card
    end
  end

  -- =========================================================================
  -- 2. EQUIPE & PC (6 emplacements + Boite PC + Evolution / Soin)
  -- =========================================================================
  do
    local f = BaseModal(root, "Équipe et PC", 900, 520)
    P.modals.team = f

    local healBtn = W.Button(f, 156, 26, "Soigner au Centre", 0.20, 0.62, 0.36, function()
      ns.Mon.HealTeam()
      ns.World3D.RefreshPartner()
      P.RefreshTeam()
      if P.cb.onRefresh then P.cb.onRefresh() end
      if P.cb.toast then P.cb.toast("Toute ton équipe a été soignée !") end
    end)
    healBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -100, -8)

    local teamTitle = W.Text(f, 14, "Équipe active (6 max — le 1er te suit en 3D)", 0.45, 0.90, 1)
    teamTitle:SetPoint("TOPLEFT", f, "TOPLEFT", 18, -48)

    local teamCards = {}
    for i = 1, 6 do
      local c = W.Panel(f, 276, 86, 0.08, 0.11, 0.18, 0.92)
      local col = (i - 1) % 3
      local row = math.floor((i - 1) / 3)
      c:SetPoint("TOPLEFT", f, "TOPLEFT", 18 + col * 290, -72 - row * 94)
      c.icon = W.PokeIcon(c, 64)
      c.icon:SetPoint("LEFT", c, "LEFT", 6, 0)
      c.name = W.Text(c, 13, "Vide", 1, 1, 1)
      c.name:SetPoint("TOPLEFT", c, "TOPLEFT", 74, -8)
      c.info = W.Text(c, 11, "", 0.78, 0.84, 0.92)
      c.info:SetPoint("TOPLEFT", c.name, "BOTTOMLEFT", 0, -2)
      c.bar = W.Bar(c, 145, 8)
      c.bar:SetPoint("TOPLEFT", c.info, "BOTTOMLEFT", 0, -4)
      c.btnLead = W.Button(c, 58, 20, "1er", 0.20, 0.46, 0.76, function()
        if c.monUid then
          local pos = ns.Mon.InTeam(c.monUid)
          if pos and pos > 1 then
            ns.Mon.P.team[1], ns.Mon.P.team[pos] = ns.Mon.P.team[pos], ns.Mon.P.team[1]
            ns.World3D.RefreshPartner()
            P.RefreshTeam()
            if P.cb.onRefresh then P.cb.onRefresh() end
          end
        end
      end)
      c.btnLead:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 74, 6)
      c.btnPC = W.Button(c, 58, 20, "-> PC", 0.46, 0.28, 0.22, function()
        if c.monUid and ns.Mon.TeamRemove(c.monUid) then
          ns.World3D.RefreshPartner()
          P.RefreshTeam()
          if P.cb.onRefresh then P.cb.onRefresh() end
        end
      end)
      c.btnPC:SetPoint("LEFT", c.btnLead, "RIGHT", 6, 0)
      c.btnBattle = W.Button(c, 66, 20, "Envoyer", 0.22, 0.58, 0.34, function()
        if P.teamSwitchMode and c.slotIdx then
          f:Hide()
          P.teamSwitchMode = false
          ns.Battle.SubmitAction({ k = "switch", slot = c.slotIdx })
        end
      end)
      c.btnBattle:SetPoint("LEFT", c.btnPC, "RIGHT", 6, 0)
      teamCards[i] = c
    end

    local pcTitle = W.Text(f, 14, "Boîte PC (cliquer pour ajouter à l'équipe)", 1, 0.86, 0.40)
    pcTitle:SetPoint("TOPLEFT", f, "TOPLEFT", 18, -268)
    f.pcPage = 1
    local pcPrev = W.Button(f, 54, 22, "< Prec", 0.20, 0.26, 0.38, function() f.pcPage = math.max(1, f.pcPage - 1) P.RefreshTeam() end)
    pcPrev:SetPoint("TOPRIGHT", f, "TOPRIGHT", -86, -264)
    local pcNext = W.Button(f, 54, 22, "Suiv >", 0.20, 0.26, 0.38, function() f.pcPage = f.pcPage + 1 P.RefreshTeam() end)
    pcNext:SetPoint("LEFT", pcPrev, "RIGHT", 6, 0)

    local pcBtns = {}
    for i = 1, 18 do
      local col = (i - 1) % 6
      local row = math.floor((i - 1) / 6)
      local b = W.Button(f, 138, 66, "", 0.09, 0.12, 0.20)
      b:SetPoint("TOPLEFT", f, "TOPLEFT", 18 + col * 144, -296 - row * 72)
      b.icon = W.PokeIcon(b, 44)
      b.icon:SetPoint("LEFT", b, "LEFT", 4, 0)
      b.lbl = W.Text(b, 11, "", 1, 1, 1)
      b.lbl:SetPoint("TOPLEFT", b, "TOPLEFT", 50, -8)
      b.sub = W.Text(b, 10, "", 0.72, 0.80, 0.90)
      b.sub:SetPoint("TOPLEFT", b.lbl, "BOTTOMLEFT", 0, -2)
      b:SetScript("OnClick", function()
        if b.monUid and not P.teamSwitchMode then
          if ns.Mon.TeamAdd(b.monUid) then
            ns.World3D.RefreshPartner()
            P.RefreshTeam()
            if P.cb.onRefresh then P.cb.onRefresh() end
          elseif P.cb.toast then
            P.cb.toast("Équipe pleine (6 max) : retire d'abord un Pokémon vers le PC.")
          end
        end
      end)
      pcBtns[i] = b
    end

    function P.RefreshTeam()
      local MON = ns.Mon
      local team = MON.TeamMons()
      local inBattle = ns.Battle.active
      for i = 1, 6 do
        local c = teamCards[i]
        local m = team[i]
        if m then
          local info = MON.Info(m.sp)
          local st = MON.Stats(m)
          c.monUid, c.slotIdx = m.uid, i
          c.icon:SetSpecies(m.sp, m.shiny)
          c.icon:Show()
          c.name:SetText((m.shiny and "|TInterface\\AddOns\\PokeFly2\\Media\\etoile_croix:14:14|t " or "") .. info.name .. " N." .. m.lvl)
          c.info:SetText("PV " .. m.hp .. "/" .. st.hp .. (m.st and (" · " .. m.st:upper()) or ""))
          c.bar:SetFrac(m.hp / math.max(1, st.hp), true)
          c.bar:Show()
          if P.teamSwitchMode and inBattle then
            c.btnLead:Hide() c.btnPC:Hide()
            if m.hp > 0 and i ~= ns.Battle.playerIndex then c.btnBattle:Show() else c.btnBattle:Hide() end
          else
            c.btnBattle:Hide()
            if inBattle then c.btnLead:Hide() c.btnPC:Hide() else c.btnLead:Show() c.btnPC:Show() end
          end
        else
          c.monUid, c.slotIdx = nil, nil
          c.icon:Hide()
          c.name:SetText("Libre")
          c.info:SetText("")
          c.bar:Hide()
          c.btnLead:Hide() c.btnPC:Hide() c.btnBattle:Hide()
        end
      end

      -- Box PC (hors equipe)
      local boxOnly = {}
      for _, m in ipairs(MON.P.box) do
        if not MON.InTeam(m.uid) then boxOnly[#boxOnly + 1] = m end
      end
      local maxP = math.max(1, math.ceil(#boxOnly / 18))
      if f.pcPage > maxP then f.pcPage = maxP end
      pcTitle:SetText("Boîte PC (" .. #boxOnly .. " Pokémon · Page " .. f.pcPage .. "/" .. maxP .. ")")
      local off = (f.pcPage - 1) * 18
      for i = 1, 18 do
        local b = pcBtns[i]
        local m = boxOnly[off + i]
        if m then
          local info = MON.Info(m.sp)
          b.monUid = m.uid
          b.icon:SetSpecies(m.sp, m.shiny)
          b.lbl:SetText((m.shiny and "|TInterface\\AddOns\\PokeFly2\\Media\\etoile_croix:14:14|t" or "") .. info.name)
          b.sub:SetText("N." .. m.lvl)
          b:Show()
        else
          b.monUid = nil
          b:Hide()
        end
      end
    end
  end

  -- =========================================================================
  -- 3. SAC & BOUTIQUE POKE MART
  -- =========================================================================
  do
    local f = BaseModal(root, "Sac & Boutique Poké Mart", 880, 520)
    P.modals.bag = f
    f.mode = "bag" -- "bag" ou "shop"
    f.cat = "all"

    local moneyTxt = W.Text(f, 14, "3 000 P$", 1, 0.88, 0.30)
    moneyTxt:SetPoint("TOPRIGHT", f, "TOPRIGHT", -104, -10)

    local tabBag = W.Button(f, 120, 28, "Mon sac", 0.22, 0.48, 0.82, function() f.mode = "bag" P.RefreshBag() end)
    tabBag:SetPoint("TOPLEFT", f, "TOPLEFT", 18, -46)
    local tabShop = W.Button(f, 126, 26, "Boutique Mart", 0.20, 0.60, 0.42, function() f.mode = "shop" P.RefreshBag() end)
    tabShop:SetPoint("LEFT", tabBag, "RIGHT", 8, 0)

    local rows = {}
    for i = 1, 16 do
      local col = (i - 1) % 2
      local row = math.floor((i - 1) / 2)
      local r = W.Panel(f, 412, 48, 0.08, 0.11, 0.18, 0.92)
      r:SetPoint("TOPLEFT", f, "TOPLEFT", 18 + col * 424, -84 - row * 52)
      r.name = W.Text(r, 13, "", 1, 0.95, 0.85)
      r.name:SetPoint("TOPLEFT", r, "TOPLEFT", 10, -6)
      r.desc = W.Text(r, 10, "", 0.72, 0.80, 0.88)
      r.desc:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -2)
      r.desc:SetWidth(285)
      r.desc:SetJustifyH("LEFT")
      r.act = W.Button(r, 98, 28, "Utiliser", 0.22, 0.56, 0.34, function()
        if not r.itemKey then return end
        local MON = ns.Mon
        if f.mode == "shop" then
          local ok, msg = MON.Buy(r.itemKey, 1)
          if P.cb.toast then P.cb.toast(ok and ("Acheté : " .. MON.ItemByKey(r.itemKey).name .. " !") or msg) end
          P.RefreshBag()
          if P.cb.onRefresh then P.cb.onRefresh() end
        else
          local it = MON.ItemByKey(r.itemKey)
          if ns.Battle.active then
            if it.kind == "ball" then
              f:Hide()
              ns.Battle.SubmitAction({ k = "ball", key = it.key })
            elseif it.kind == "heal" or it.kind == "revive" or it.kind == "cure" then
              f:Hide()
              ns.Battle.SubmitAction({ k = "item", key = it.key, slot = ns.Battle.playerIndex })
            elseif P.cb.toast then
              P.cb.toast("Cet objet s'utilise hors combat.")
            end
          else
            local team = MON.TeamMons()
            local used = false
            for _, m in ipairs(team) do
              local ok, res, toSp = MON.UseItemOnMon(it.key, m)
              if ok then
                used = true
                if res == "evo" and toSp then
                  MON.Evolve(m, toSp)
                  ns.World3D.RefreshPartner()
                  if P.cb.toast then P.cb.toast("Évolution ! " .. MON.Info(toSp).name .. " !") end
                else
                  if P.cb.toast then P.cb.toast(MON.Info(m.sp).name .. " " .. tostring(res) .. " !") end
                end
                break
              end
            end
            if not used and P.cb.toast then P.cb.toast("Aucun Pokémon de l'équipe ne peut utiliser cet objet maintenant.") end
            P.RefreshBag()
            if P.cb.onRefresh then P.cb.onRefresh() end
          end
        end
      end)
      r.act:SetPoint("RIGHT", r, "RIGHT", -8, 0)
      rows[i] = r
    end

    f.bagPage = 1
    local bPrev = W.Button(f, 70, 22, "< Prec", 0.20, 0.26, 0.38, function() f.bagPage = math.max(1, f.bagPage - 1) P.RefreshBag() end)
    bPrev:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 18, 10)
    local bNext = W.Button(f, 70, 22, "Suiv >", 0.20, 0.26, 0.38, function() f.bagPage = f.bagPage + 1 P.RefreshBag() end)
    bNext:SetPoint("LEFT", bPrev, "RIGHT", 8, 0)

    function P.RefreshBag()
      local MON = ns.Mon
      moneyTxt:SetText((MON.P.money or 0) .. " P$")
      tabBag:SetAlpha(f.mode == "bag" and 1 or 0.55)
      tabShop:SetAlpha(f.mode == "shop" and 1 or 0.55)
      local list = {}
      for _, it in ipairs(ns.World.items) do
        if f.mode == "shop" then
          if it.price then list[#list + 1] = it end
        else
          if MON.BagCount(it.key) > 0 then list[#list + 1] = it end
        end
      end
      local maxP = math.max(1, math.ceil(#list / 16))
      if f.bagPage > maxP then f.bagPage = maxP end
      local off = (f.bagPage - 1) * 16
      for i = 1, 16 do
        local r = rows[i]
        local it = list[off + i]
        if it then
          local cnt = MON.BagCount(it.key)
          r.itemKey = it.key
          r.name:SetText(it.name .. (cnt > 0 and ("  (x" .. cnt .. ")") or ""))
          r.desc:SetText(it.desc or "")
          if f.mode == "shop" then
            r.act.text:SetText(it.price .. " P$")
            r.act:SetColor(0.20, 0.56, 0.36)
          else
            r.act.text:SetText(it.kind == "ball" and "Lancer" or "Utiliser")
            r.act:SetColor(0.24, 0.48, 0.80)
          end
          r:Show()
        else
          r.itemKey = nil
          r:Hide()
        end
      end
    end
  end

  -- =========================================================================
  -- 4. POKEDEX NATIONAL (386 Pokemon Gen 1 a Emeraude, apercu 3D)
  -- =========================================================================
  do
    local f = BaseModal(root, "Pokédex National — Générations 1 à 3 (386 Pokémon)", 920, 540)
    P.modals.dex = f
    f.gen = 0 -- 0=tous, 1=Kanto, 2=Johto, 3=Hoenn
    f.page = 1
    f.selected = 1

    local countTxt = W.Text(f, 13, "", 0.45, 0.95, 0.65)
    countTxt:SetPoint("TOPRIGHT", f, "TOPRIGHT", -102, -10)

    for idx, g in ipairs({ { 0, "Tous" }, { 1, "Kanto" }, { 2, "Johto" }, { 3, "Hoenn" } }) do
      local b = W.Button(f, 118, 24, g[2], 0.18, 0.30, 0.48, function() f.gen = g[1] f.page = 1 P.RefreshDex() end)
      b:SetPoint("TOPLEFT", f, "TOPLEFT", 18 + (idx - 1) * 124, -46)
    end

    -- Fiche detaillee a droite avec modele 3D
    local det = W.Panel(f, 290, 446, 0.08, 0.11, 0.19, 0.94, 0.38, 0.72, 1.0, 0.65)
    det:SetPoint("TOPRIGHT", f, "TOPRIGHT", -16, -78)
    det.icon = W.PokeIcon(det, 172)
    det.icon:SetPoint("TOP", det, "TOP", 0, -14)
    det.name = W.Text(det, 16, "", 1, 0.94, 0.45)
    det.name:SetPoint("TOP", det.icon, "BOTTOM", 0, -4)
    det.types = W.Text(det, 12, "", 0.65, 0.88, 1)
    det.types:SetPoint("TOP", det.name, "BOTTOM", 0, -4)
    det.stats = W.Text(det, 11, "", 0.86, 0.90, 0.96)
    det.stats:SetPoint("TOPLEFT", det, "TOPLEFT", 16, -248)
    det.stats:SetWidth(258)
    det.stats:SetJustifyH("LEFT")
    det.evo = W.Text(det, 11, "", 0.98, 0.84, 0.45)
    det.evo:SetPoint("TOPLEFT", det.stats, "BOTTOMLEFT", 0, -12)
    det.evo:SetWidth(258)
    det.evo:SetJustifyH("LEFT")

    local cells = {}
    for i = 1, 20 do
      local col = (i - 1) % 4
      local row = math.floor((i - 1) / 4)
      local b = W.Button(f, 142, 76, "", 0.09, 0.12, 0.20)
      b:SetPoint("TOPLEFT", f, "TOPLEFT", 18 + col * 148, -78 - row * 82)
      b.icon = W.PokeIcon(b, 50)
      b.icon:SetPoint("LEFT", b, "LEFT", 4, 0)
      b.num = W.Text(b, 10, "", 0.62, 0.72, 0.84)
      b.num:SetPoint("TOPLEFT", b, "TOPLEFT", 56, -8)
      b.nm = W.Text(b, 11, "", 1, 1, 1)
      b.nm:SetPoint("TOPLEFT", b.num, "BOTTOMLEFT", 0, -3)
      b.st = W.Text(b, 10, "", 0.42, 0.95, 0.55)
      b.st:SetPoint("TOPLEFT", b.nm, "BOTTOMLEFT", 0, -3)
      b:SetScript("OnClick", function()
        if b.spId then f.selected = b.spId P.RefreshDexDetail() end
      end)
      cells[i] = b
    end

    local dPrev = W.Button(f, 76, 24, "< Prec", 0.20, 0.28, 0.42, function() f.page = math.max(1, f.page - 1) P.RefreshDex() end)
    dPrev:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 18, 12)
    local dNext = W.Button(f, 76, 24, "Suiv >", 0.20, 0.28, 0.42, function() f.page = f.page + 1 P.RefreshDex() end)
    dNext:SetPoint("LEFT", dPrev, "RIGHT", 8, 0)
    local dPageTxt = W.Text(f, 12, "", 0.82, 0.88, 0.96)
    dPageTxt:SetPoint("LEFT", dNext, "RIGHT", 14, 0)

    function P.RefreshDexDetail()
      local MON, T = ns.Mon, ns.Types
      local id = f.selected or 1
      local info = MON.Info(id)
      local sp = MON.Species(id)
      if not info or not sp then return end
      local caught = MON.P.dex.caught[id]
      local shiny = MON.ShinyCaught(id)
      det.icon:SetSpecies(id, shiny)
      det.name:SetText(string.format("#%03d %s%s", id, info.name, shiny and " |TInterface\\AddOns\\PokeFly2\\Media\\etoile_croix:14:14|t" or ""))
      local tNames = {}
      for _, ty in ipairs(info.types) do tNames[#tNames + 1] = T.FR[ty] or ty end
      det.types:SetText(table.concat(tNames, " / ") .. (caught and "  ·  Capturé" or "  ·  Non capturé"))
      det.stats:SetText(string.format(
        "Stats de base :\nPV : %d   ·   Attaque : %d\nDéfense : %d   ·   Vitesse : %d\nSpécial : %d   ·   Capture : %d\nCourbe XP : %s",
        sp.s[1], sp.s[2], sp.s[3], sp.s[4], sp.s[5], sp.cr or 45, MON.GROWTH_FR[sp.gr] or sp.gr
      ))
      det.evo:SetText(MON.EvoText(id))
    end

    function P.RefreshDex()
      local MON = ns.Mon
      local seen, caught = MON.DexCount()
      countTxt:SetText("Capturés : " .. caught .. " / 386  ·  Vus : " .. seen)
      local lo, hi = 1, #ns.Roster
      if f.gen == 1 then lo, hi = 1, 151
      elseif f.gen == 2 then lo, hi = 152, 251
      elseif f.gen == 3 then lo, hi = 252, #ns.Roster end
      local total = hi - lo + 1
      local maxP = math.max(1, math.ceil(total / 20))
      if f.page > maxP then f.page = maxP end
      dPageTxt:SetText("Page " .. f.page .. " / " .. maxP)
      local startId = lo + (f.page - 1) * 20
      for i = 1, 20 do
        local b = cells[i]
        local id = startId + i - 1
        if id <= hi and ns.Roster[id] then
          local info = ns.Roster[id]
          local isC = MON.P.dex.caught[id]
          local isS = MON.P.dex.seen[id]
          b.spId = id
          b.icon:SetSpecies(id, MON.ShinyCaught(id))
          b.icon:SetAlpha(isC and 1 or (isS and 0.72 or 0.42))
          b.num:SetText(string.format("#%03d", id))
          b.nm:SetText(info.name)
          b.st:SetText(isC and "Capturé" or (isS and "Vu" or "Sauvage"))
          b.st:SetTextColor(isC and 0.40 or 0.65, isC and 0.96 or 0.72, isC and 0.52 or 0.80)
          b:Show()
        else
          b.spId = nil
          b:Hide()
        end
      end
      P.RefreshDexDetail()
    end
  end

  -- =========================================================================
  -- 5. CARTE DES 8 MONDES 3D & SYNCHRONISATION ZONE WOW
  -- =========================================================================
  do
    local f = BaseModal(root, "Carte : villes et mondes sauvages", 900, 536)
    P.modals.worlds = f

    local TABS = {
      { "Villes de Kanto", function() return ns.Villes.ORDER.kanto end },
      { "Villes de Hoenn", function() return ns.Villes.ORDER.hoenn end },
      { "Mondes sauvages", function() return ns.Zones.ORDER end },
    }
    local tab = 1
    for i, t in ipairs(TABS) do
      t.btn = W.Button(f, 152, 28, t[1], 0.16, 0.22, 0.34, function() tab = i P.RefreshWorlds(true) end)
      t.btn:SetPoint("TOPLEFT", f, "TOPLEFT", 18 + (i - 1) * 158, -45)
    end

    local wowLbl = W.Text(f, 12, "", 0.55, 0.92, 1.0)
    wowLbl:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 20, 12)

    local syncBtn = W.Button(f, 210, 28, "Suivre ma zone : oui", 0.18, 0.58, 0.36, function()
      local adv = ns.Mon.P.adv
      adv.autoSync = not adv.autoSync
      if adv.autoSync and P.cb.syncWoWZone then P.cb.syncWoWZone(true) end
      P.RefreshWorlds(true)
    end)
    syncBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -18, -45)

    local wCards = {}
    for i = 1, 9 do
      local col = (i - 1) % 2
      local row = math.floor((i - 1) / 2)
      local c = W.Panel(f, 426, 78, 0.08, 0.11, 0.19, 0.94)
      c:SetPoint("TOPLEFT", f, "TOPLEFT", 18 + col * 438, -82 - row * 84)
      c.title = W.Text(c, 15, "", 1, 0.92, 0.45)
      c.title:SetPoint("TOPLEFT", c, "TOPLEFT", 12, -8)
      c.sub = W.Text(c, 12, "", 0.52, 0.86, 1)
      c.sub:SetPoint("TOPLEFT", c, "TOPLEFT", 12, -27)
      c.desc = W.Text(c, 11, "", 0.80, 0.85, 0.92)
      c.desc:SetPoint("TOPLEFT", c, "TOPLEFT", 12, -44)
      c.desc:SetWidth(308)
      c.desc:SetJustifyH("LEFT")
      c.go = W.Button(c, 88, 32, "Voyager", 0.22, 0.48, 0.84, function()
        local id = c.id
        if not ns.Villes.Ouverte(id) or id == ns.World3D.worldId then return end
        f:Hide()
        if P.cb.travelWorld then P.cb.travelWorld(id) end
      end)
      c.go:SetPoint("RIGHT", c, "RIGHT", -8, 0)
      wCards[i] = c
    end

    function P.RefreshWorlds(keep)
      local adv, MON, Z = ns.Mon.P.adv, ns.Mon, ns.Zones
      local here = Z.WORLDS[ns.World3D.worldId or "bourgpalette"]
      if not keep then tab = here.ville and (here.region == "hoenn" and 2 or 1) or 3 end
      local wz = ns.World3D.wowZone ~= "" and ns.World3D.wowZone or "Zone WoW inconnue"
      local mappedId, mappedW = Z.WorldIdForWoWZone(wz, ns.World3D.wowSub)
      wowLbl:SetText(tab == 3 and ("Ta zone WoW : " .. wz .. "  :  " .. (mappedW and mappedW.name or mappedId)) or "Chaque badge ouvre la ville suivante. On y va aussi à pied, par les routes.")
      syncBtn.text:SetText("Suivre ma zone : " .. (adv.autoSync and "oui" or "non"))
      if adv.autoSync then syncBtn:SetColor(0.18, 0.58, 0.36) else syncBtn:SetColor(0.52, 0.36, 0.18) end
      syncBtn:SetShown(tab == 3)
      for i, t in ipairs(TABS) do if i == tab then t.btn:SetColor(0.72, 0.46, 0.10) else t.btn:SetColor(0.16, 0.22, 0.34) end end
      local list = TABS[tab][2]()
      for i, c in ipairs(wCards) do
        local w = list[i] and Z.WORLDS[list[i]]
        c.id = list[i]
        if w then
          local cur = here == w
          local open, why = ns.Villes.Ouverte(w.id)
          c.title:SetText(w.name .. (cur and "  (tu es ici)" or ""))
          if w.badge then
            local reg = w.region == "hoenn" and "hoenn" or nil
            local g = MON.GymInfo("gym", w.badge, reg)
            local won = MON.Badges(reg)[w.badge]
            c.sub:SetText((won and "|cff5cf08a" or "|cffffd75e") .. g.badge .. (won and " gagné" or " à gagner") .. "|r  ·  " .. g.name)
          elseif w.ville then c.sub:SetText("Ville de départ")
          else c.sub:SetText("Niveaux " .. w.levelRange[1] .. " à " .. w.levelRange[2]) end
          c.desc:SetText(open and w.desc or ("|cffff9a7a" .. why .. "|r"))
          c:SetBorderColor(cur and 0.35 or 0.26, cur and 1.0 or 0.55, cur and 0.58 or 0.85, cur and 0.95 or 0.45)
          c.go.text:SetText(cur and "Ici" or (open and "Voyager" or "Fermé"))
          if cur or not open then c.go:SetColor(0.24, 0.27, 0.34) else c.go:SetColor(0.22, 0.48, 0.84) end
          c:Show()
        else c:Hide() end
      end
    end
  end

  -- =========================================================================
  -- 6. CARNET D'AVENTURE (10 Chapitres, 16 Badges, 2 Ligues, Rangs Chercheur)
  -- =========================================================================
  do
    local f = BaseModal(root, "Carnet d'Aventure — Chapitres, Arènes, Ligues & Rangs", 900, 530)
    P.modals.adventure = f

    local objTxt = W.Text(f, 14, "", 1, 0.90, 0.35)
    objTxt:SetPoint("TOPLEFT", f, "TOPLEFT", 18, -48)
    objTxt:SetWidth(860)
    objTxt:SetJustifyH("LEFT")

    local bodyTxt = W.Text(f, 12, "", 0.88, 0.92, 0.98)
    bodyTxt:SetPoint("TOPLEFT", objTxt, "BOTTOMLEFT", 0, -10)
    bodyTxt:SetWidth(540)
    bodyTxt:SetJustifyH("LEFT")

    local rightTxt = W.Text(f, 12, "", 0.72, 0.92, 0.84)
    rightTxt:SetPoint("TOPRIGHT", f, "TOPRIGHT", -18, -82)
    rightTxt:SetWidth(310)
    rightTxt:SetJustifyH("LEFT")

    local btnLK = W.Button(f, 195, 30, "Défier la Ligue Kanto", 0.74, 0.48, 0.16, function()
      f:Hide()
      ns.Adventure.Interact({ kind = "league", region = "kanto" }, P.cb)
    end)
    btnLK:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 18, 16)

    local btnLH = W.Button(f, 195, 30, "Défier la Ligue Hoenn", 0.16, 0.58, 0.42, function()
      f:Hide()
      ns.Adventure.Interact({ kind = "league", region = "hoenn" }, P.cb)
    end)
    btnLH:SetPoint("LEFT", btnLK, "RIGHT", 12, 0)

    local btnBonus = W.Button(f, 225, 30, "Défi Élite : Pierre Rochard", 0.38, 0.42, 0.68, function()
      local MON = ns.Mon
      if (MON.P.leagueH.wins or 0) <= 0 then
        if P.cb.toast then P.cb.toast("Triomphe d'abord de la Ligue de Hoenn !") end
        return
      end
      f:Hide()
      local g = MON.GymInfo("bonus", 1, "hoenn")
      if g then
        ns.Battle.Start({ kind = "bonus", enemyTeam = MON.TrainerTeam(g.team), trainerName = g.name, gymIdx = 1, region = "hoenn" })
      end
    end)
    btnBonus:SetPoint("LEFT", btnLH, "RIGHT", 12, 0)

    function P.RefreshAdventure()
      local MON = ns.Mon
      local obj = ns.Adventure.CurrentObjective()
      objTxt:SetText("Objectif actuel (Chapitre " .. obj.id .. "/10) : " .. obj.title .. " — " .. obj.goal)

      local lines = { "|cffffd10010 chapitres de l'histoire|r" }
      local curCh = MON.P.adv.chapter or 1
      for _, ch in ipairs(ns.Adventure.CHAPTERS) do
        local st = ch.id < curCh and "|cff44ee66Fait|r  " or (ch.id == curCh and "|cffffd100En cours|r  " or "|cff778899À venir|r  ")
        lines[#lines + 1] = st .. ch.id .. ". " .. ch.title .. " — " .. ch.rewardText
      end
      bodyTxt:SetText(table.concat(lines, "\n"))

      local rLines = {
        "|cff66ddffRégions|r",
        "Badges Kanto : " .. MON.BadgeCount() .. " / 8  (Ligues gagnées : " .. (MON.P.league.wins or 0) .. ")",
        "Badges Hoenn : " .. MON.BadgeCountH() .. " / 8  (Ligues gagnées : " .. (MON.P.leagueH.wins or 0) .. ")",
        "Version Hoenn : " .. (MON.VersionName(MON.Version()) or "Émeraude"),
        "",
        "|cffffd100Rangs de chercheur|r",
        "Rang actuel : " .. (MON.P.adv.rank or 0) .. " sur 10",
      }
      local _, caught = MON.DexCount()
      for _, rk in ipairs(ns.Adventure.RESEARCH_RANKS) do
        local ok = caught >= rk.need
        rLines[#rLines + 1] = (ok and "|cff44ee66" or "|cff8899aa") .. rk.rank .. "|r  " .. rk.title .. " (" .. rk.need .. ") : " .. rk.reward
      end
      rightTxt:SetText(table.concat(rLines, "\n"))
    end
  end

  -- =========================================================================
  -- 7. FENETRE D'EVOLUTION & APPRENTISSAGE D'ATTAQUE (MON.P.pending)
  -- =========================================================================
  do
    local f = BaseModal(root, "Évolution & Nouvelle Attaque !", 560, 340)
    P.modals.pending = f
    local icon = W.PokeIcon(f, 128)
    icon:SetPoint("TOP", f, "TOP", 0, -52)
    local msg = W.Text(f, 14, "", 1, 0.94, 0.72)
    msg:SetPoint("TOP", icon, "BOTTOM", 0, -8)
    msg:SetWidth(520)

    local btns = {}
    for i = 1, 5 do
      local b = W.Button(f, 240, 28, "", 0.20, 0.50, 0.34)
      btns[i] = b
    end

    function P.ProcessPending()
      local MON = ns.Mon
      if not MON.P or not MON.P.pending or #MON.P.pending == 0 then
        f:Hide()
        return false
      end
      local item = MON.P.pending[1]
      local m = MON.ByUid(item.uid)
      if not m then
        table.remove(MON.P.pending, 1)
        return P.ProcessPending()
      end
      for _, b in ipairs(btns) do b:Hide() end

      if item.k == "evo" then
        local fromName = MON.Info(m.sp).name
        local toName = MON.Info(item.to).name
        f.title:SetText("Quoi ? " .. fromName .. " évolue !")
        icon:SetSpecies(item.to, m.shiny)
        msg:SetText(fromName .. " est prêt à évoluer en " .. toName .. " !")
        ns.Audio.Play("evolution")

        btns[1]:ClearAllPoints()
        btns[1]:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 28, 22)
        btns[1].text:SetText("Faire évoluer en " .. toName .. " !")
        btns[1]:SetColor(0.20, 0.64, 0.36)
        btns[1]:SetScript("OnClick", function()
          table.remove(MON.P.pending, 1)
          MON.Evolve(m, item.to)
          ns.World3D.RefreshPartner()
          if P.cb.toast then P.cb.toast("Félicitations ! " .. fromName .. " a évolué en " .. toName .. " !") end
          if P.cb.onRefresh then P.cb.onRefresh() end
          P.ProcessPending()
        end)
        btns[1]:Show()

        btns[2]:ClearAllPoints()
        btns[2]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -28, 22)
        btns[2].text:SetText("Annuler (plus tard)")
        btns[2]:SetColor(0.50, 0.24, 0.24)
        btns[2]:SetScript("OnClick", function()
          table.remove(MON.P.pending, 1)
          m.evoDeferLvl = m.lvl
          P.ProcessPending()
        end)
        btns[2]:Show()
        f:Show()
        return true
      elseif item.k == "learn" then
        local mv = ns.Data.moves[item.move]
        local mName = MON.Info(m.sp).name
        f.title:SetText(mName .. " veut apprendre " .. (mv and mv.n or "une attaque") .. " !")
        icon:SetSpecies(m.sp, m.shiny)
        msg:SetText("Choisis une attaque à remplacer par " .. (mv and mv.n or "?") .. " (" .. (ns.Types.FR[mv.t] or mv.t) .. ", Puiss. " .. (mv.p or 0) .. ") :")
        for i = 1, 4 do
          local omv = ns.Data.moves[m.moves[i]]
          local col = (i - 1) % 2
          local row = math.floor((i - 1) / 2)
          btns[i]:ClearAllPoints()
          btns[i]:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 26 + col * 260, 56 - row * 34)
          btns[i].text:SetText("Oublier " .. (omv and omv.n or "?"))
          btns[i]:SetColor(0.24, 0.36, 0.56)
          btns[i]:SetScript("OnClick", function()
            table.remove(MON.P.pending, 1)
            MON.LearnMove(m, item.move, i)
            if P.cb.toast then P.cb.toast(mName .. " apprend " .. mv.n .. " !") end
            P.ProcessPending()
          end)
          btns[i]:Show()
        end
        btns[5]:ClearAllPoints()
        btns[5]:SetPoint("BOTTOM", f, "BOTTOM", 0, -2)
        btns[5].text:SetText("Ne pas apprendre")
        btns[5]:SetColor(0.46, 0.22, 0.22)
        btns[5]:SetScript("OnClick", function()
          table.remove(MON.P.pending, 1)
          P.ProcessPending()
        end)
        btns[5]:Show()
        f:Show()
        return true
      end
      table.remove(MON.P.pending, 1)
      return P.ProcessPending()
    end
  end
end

-- Defis du jour, echange du jour
function P.BuildDefis()
  local W = ns.Widgets
  local f = BaseModal(P.root, "Défis du jour & Échange", 660, 400)
  P.modals.defis = f
  f.rows = {}
  for i = 1, 3 do
    local r = W.Panel(f, 620, 46, 0.08, 0.12, 0.20, 0.95, 0.30, 0.72, 1.0, 0.25)
    r:SetPoint("TOP", f, "TOP", 0, -50 - (i - 1) * 52)
    r.txt = W.Text(r, 13, "", 0.94, 0.97, 1)
    r.txt:SetPoint("TOPLEFT", r, "TOPLEFT", 12, -7)
    r.bar = W.Bar(r, 440, 8, 0.36, 0.86, 0.46)
    r.bar:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 12, 7)
    r.pay = W.Text(r, 13, "", 1, 0.88, 0.36)
    r.pay:SetPoint("RIGHT", r, "RIGHT", -14, 0)
    f.rows[i] = r
  end
  f.bonus = W.Text(f, 12, "", 0.72, 0.92, 0.84)
  f.bonus:SetPoint("TOP", f, "TOP", 0, -212)
  local t = W.Panel(f, 620, 116, 0.12, 0.10, 0.07, 0.95, 1.0, 0.78, 0.36, 0.35)
  t:SetPoint("TOP", f, "TOP", 0, -240)
  f.trTitle = W.Text(t, 13, "Échange du jour — Collectionneur Anselme", 1, 0.84, 0.46)
  f.trTitle:SetPoint("TOPLEFT", t, "TOPLEFT", 12, -8)
  f.icoA = W.PokeIcon(t, 56)
  f.icoA:SetPoint("BOTTOMLEFT", t, "BOTTOMLEFT", 18, 14)
  f.icoB = W.PokeIcon(t, 56)
  f.icoB:SetPoint("BOTTOMLEFT", t, "BOTTOMLEFT", 356, 14)
  f.trA = W.Text(t, 12, "", 0.94, 0.95, 1)
  f.trA:SetPoint("BOTTOMLEFT", t, "BOTTOMLEFT", 82, 26)
  f.trA:SetWidth(190)
  f.trA:SetJustifyH("LEFT")
  f.trB = W.Text(t, 12, "", 0.94, 0.95, 1)
  f.trB:SetPoint("BOTTOMLEFT", t, "BOTTOMLEFT", 420, 26)
  f.trB:SetWidth(90)
  f.trB:SetJustifyH("LEFT")
  f.btn = W.Button(t, 96, 30, "Échanger", 0.62, 0.44, 0.14, function()
    -- Deux clics : le Pokemon donne est perdu
    if not f.sure and ns.Defis.TradeCandidate() then
      f.sure = true
      f.btn.text:SetText("Confirmer ?")
      return
    end
    local ok, msg = ns.Defis.DoTrade()
    if P.cb.toast then P.cb.toast(msg, 4.5) end
    P.RefreshDefis()
    if ok and P.cb.onRefresh then P.cb.onRefresh() end
  end)
  f.btn:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", -12, 14)
end

function P.RefreshDefis()
  local f, s = P.modals.defis, ns.Defis.State()
  if not s then return end
  for i, l in ipairs(ns.Defis.Lines()) do
    local r = f.rows[i]
    r.txt:SetText((l.done and "|cff66ee77" or "") .. l.txt .. "   " .. l.v .. "/" .. l.n .. (l.done and "  Réussi|r" or ""))
    r.bar:SetFrac(l.v / l.n)
    r.pay:SetText(l.pay .. " P$")
  end
  local b = ns.Defis.BONUS[s.day % #ns.Defis.BONUS + 1]
  f.bonus:SetText("Bonus pour les 3 défis : " .. b[3] .. (s.bonus and " (reçu)" or "") .. "   ·   Défis réussis en tout : " .. (s.total or 0))
  local t, MON = s.trade, ns.Mon
  local c = ns.Defis.TradeCandidate()
  f.icoA:SetSpecies(t.want)
  f.icoB:SetSpecies(t.give)
  f.trA:SetText("Il cherche : " .. MON.Info(t.want).name .. "\n" .. (t.done and "|cff66ee77Échange conclu|r" or (c and ("Tu donnes le tien, N." .. c.lvl) or "|cffff9966Tu n'en as pas encore|r")))
  f.trB:SetText("Il offre :\n" .. MON.Info(t.give).name)
  f.sure = nil
  f.btn.text:SetText(t.done and "À demain" or "Échanger")
  f.btn:SetAlpha((c and not t.done) and 1 or 0.45)
end

function P.Open(name, opts)
  if name == "defis" and not P.modals.defis then P.BuildDefis() end
  opts = opts or {}
  P.CloseAll(P.modals[name])
  if name == "team" then
    P.teamSwitchMode = opts.switchMode and true or false
    P.modals.team.title:SetText(opts.pc and "PC de stockage : équipe et boîte" or "Équipe et PC")
    P.RefreshTeam()
  elseif name == "bag" then
    P.modals.bag.mode = opts.shop and "shop" or "bag"
    P.RefreshBag()
  elseif name == "dex" then
    P.RefreshDex()
  elseif name == "worlds" then
    P.RefreshWorlds()
  elseif name == "defis" then
    P.RefreshDefis()
  elseif name == "adventure" then
    P.RefreshAdventure()
  end
  if P.modals[name] then P.modals[name]:Show() end
end
