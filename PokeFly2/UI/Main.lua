-- UI/Main.lua : fenetre principale PokeFly 2.0 (1120x630), integration MoteurFly 4.5,
-- HUD Exploration Switch, HUD Combat 3D PokeFly, synchro Zone WoW, auto-vol taxi et commandes /pf2.
local ADDON, ns = ...
local App = {
  initialized = false,
  open = false,
  onTaxi = false,
  toastTimer = 0,
  taxiPoll = 0,
}
ns.App = App

local W_VIEW, H_VIEW = 1120, 630

local function Say(msg)
  print("|cff44d8ffPokeFly 2.0|r : " .. tostring(msg))
end

local function GetCurrentWoWZone()
  local z = (GetRealZoneText and GetRealZoneText()) or (GetZoneText and GetZoneText()) or ""
  local sub = (GetSubZoneText and GetSubZoneText()) or ""
  return z, sub
end

function App.Toast(msg, dur)
  if not App.toastFrame then return end
  App.toastText:SetText(msg or "")
  -- Largeur ajustee au message, sur deux lignes s'il est long
  local w = App.toastText:GetStringWidth() or 360
  App.toastText:SetWidth(w > 620 and 620 or 0)
  App.toastFrame:SetSize(math.min(660, w + 40), w > 620 and 58 or 42)
  App.toastFrame:Show()
  App.toastTimer = dur or 3.6
end

-- Boite de dialogue : le texte s'ecrit lettre par lettre, E passe a la suite
function App.Dialogue(name, lines, suite) -- suite : ce qui se passe une fois tout lu
  if not App.dialogBox then return end
  if type(lines) == "string" then lines = { lines } end
  App.dialog = { name = name, lines = lines, i = 1, n = 0, suite = suite, x = ns.World3D.x, y = ns.World3D.y }
  App.dialogName:SetText(name)
  App.dialogText:SetText("")
  App.dialogBox:Show()
  App.promptBox:Hide()
end

function App.DialogueNext()
  local d = App.dialog
  if not d then return end
  if d.n < #d.lines[d.i] then d.n = #d.lines[d.i] App.dialogText:SetText(d.lines[d.i])
  elseif d.i < #d.lines then d.i, d.n = d.i + 1, 0
  else
    App.dialog = nil
    App.dialogBox:Hide()
    if d.suite then d.suite() end
  end
end

local function UpdateDialogue(dt)
  local d, W3 = App.dialog, ns.World3D
  if math.abs(W3.x - d.x) + math.abs(W3.y - d.y) > 70 then App.dialog = nil App.dialogBox:Hide() return end
  local s = d.lines[d.i]
  if d.n >= #s then return end
  local n = math.min(#s, math.floor(d.n + math.max(1, dt * 60)))
  while n < #s and s:byte(n + 1) >= 128 and s:byte(n + 1) < 192 do n = n + 1 end -- jamais au milieu d'un accent
  d.n = n
  App.dialogText:SetText(s:sub(1, n))
end

function App.BuildUI()
  if App.frame then return end
  local W = ns.Widgets
  local f = CreateFrame("Frame", "PokeFly2Frame", UIParent)
  f:SetSize(W_VIEW, H_VIEW)
  f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  f:SetFrameStrata("HIGH")
  f:SetMovable(true)
  f:EnableMouse(true)
  f:EnableKeyboard(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function(self) if not ns.Battle.active then self:StartMoving() end end)
  f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
  f:Hide()
  App.frame = f

  -- Cadre exterieur sobre
  local border = W.Panel(f, W_VIEW + 4, H_VIEW + 4, 0.03, 0.04, 0.07, 0.96, 0.25, 0.70, 1.0, 0.70)
  border:SetPoint("CENTER", f, "CENTER", 0, 0)
  border:SetFrameLevel(math.max(1, (f:GetFrameLevel() or 2) - 1))

  -- ===== Moteur 3D MoteurFly 4.5 =====
  local qual = (PokeFly2DB and PokeFly2DB.quality) or 3
  local e = ns.M.New(f, W_VIEW, H_VIEW, { quality = qual, focal = 0.82, horizon = 0.38, mapSize = 1600 })
  e.root:SetPoint("CENTER", f, "CENTER", 0, 0)
  App.engine = e
  e:SetPixel(not (PokeFly2DB and PokeFly2DB.style == "lisse"))

  -- Interaction souris sur la scene 3D (clic droit orbite camera, clic gauche PickObject, molette zoom)
  local dragCam, lastMX, lastMY = false, 0, 0
  e.root:EnableMouse(true)
  e.root:EnableMouseWheel(true)
  e.root:SetScript("OnMouseDown", function(self, btn)
    if btn == "RightButton" then
      dragCam = true
      if GetCursorPosition then lastMX, lastMY = GetCursorPosition() end
    elseif btn == "LeftButton" and not ns.Battle.active then
      if GetCursorPosition and self.GetLeft and self:GetLeft() then
        local cx, cy = GetCursorPosition()
        local sc = self:GetEffectiveScale() or 1
        local sx = cx / sc - self:GetLeft()
        local sy = self:GetTop() - cy / sc
        local obj = e:PickObject(sx, sy, function(o) return o.entityRef ~= nil end)
        if obj and obj.entityRef then
          ns.Adventure.Interact(obj.entityRef, App.uiHooks)
          App.RefreshHUD()
        end
      end
    end
  end)
  e.root:SetScript("OnMouseUp", function(_, btn) if btn == "RightButton" then dragCam = false ns.Vue.Release() end end)
  e.root:SetScript("OnMouseWheel", function(_, delta)
    if ns.Battle.active then return end
    if ns.Vue.On() then ns.Vue.Zoom(delta)
    else
      ns.World3D.dist = math.max(92, math.min(230, ns.World3D.dist - delta * 14))
    end
  end)

  -- ===== Couche HUD par-dessus la 3D =====
  local hud = CreateFrame("Frame", nil, f)
  hud:SetAllPoints(f)
  hud:SetFrameLevel((e.fLabel:GetFrameLevel() or 25) + 5)
  App.hud = hud

  -- Toast de notification en haut au centre
  local toast = W.Panel(hud, 400, 42, 0.05, 0.08, 0.15, 0.97, 1.0, 0.84, 0.28, 1)
  toast:SetPoint("TOP", hud, "TOP", 0, -112)
  toast:Hide()
  App.toastFrame = toast
  App.toastText = W.Text(toast, 15, "", 1, 1, 1)
  App.toastText:SetPoint("CENTER", toast, "CENTER", 0, 0)

  -- =========================================================================
  -- HUD EXPLORATION (Style Switch : Monde, Objectif, Equipe, Dock, Interaction)
  -- =========================================================================
  local expHud = CreateFrame("Frame", nil, hud)
  expHud:SetAllPoints(hud)
  App.expHud = expHud

  -- Haut gauche : ou suis-je, quelle heure, quel temps
  local locBox = W.Panel(expHud, 300, 58, 0.05, 0.08, 0.15, 0.96, 0.36, 0.72, 1.0, 1)
  locBox:SetPoint("TOPLEFT", expHud, "TOPLEFT", 14, -14)
  App.locTitle = W.Text(locBox, 18, "", 1, 1, 1)
  App.locTitle:SetPoint("TOPLEFT", locBox, "TOPLEFT", 12, -8)
  App.locSub = W.Text(locBox, 13, "", 0.66, 0.86, 1.0)
  App.locSub:SetPoint("BOTTOMLEFT", locBox, "BOTTOMLEFT", 12, 8)

  -- Haut droite : une seule chose a faire, puis les compteurs
  local objBox = W.Panel(expHud, 372, 88, 0.05, 0.08, 0.15, 0.96, 1.0, 0.78, 0.26, 1)
  objBox:SetPoint("TOPRIGHT", expHud, "TOPRIGHT", -14, -14)
  App.objTitle = W.Text(objBox, 14, "", 1, 0.84, 0.32)
  App.objTitle:SetPoint("TOPLEFT", objBox, "TOPLEFT", 12, -8)
  App.objGoal = W.Text(objBox, 13, "", 1, 1, 1)
  App.objGoal:SetPoint("TOPLEFT", objBox, "TOPLEFT", 12, -28)
  App.objGoal:SetWidth(348)
  App.objGoal:SetJustifyH("LEFT")
  App.statLine = W.Text(objBox, 13, "", 0.55, 0.96, 0.70)
  App.statLine:SetPoint("BOTTOMLEFT", objBox, "BOTTOMLEFT", 12, 7)

  -- Colonne gauche : Equipe rapide (6 slots)
  App.teamStrip = {}
  for i = 1, 6 do
    local s = W.Panel(expHud, 190, 44, 0.05, 0.08, 0.15, 0.96, 0.26, 0.40, 0.60, 1)
    s:SetPoint("TOPLEFT", expHud, "TOPLEFT", 14, -84 - (i - 1) * 50)
    s.icon = W.PokeIcon(s, 34)
    s.icon:SetPoint("LEFT", s, "LEFT", 4, 0)
    s.nm = W.Text(s, 13, "", 1, 1, 1)
    s.nm:SetPoint("TOPLEFT", s, "TOPLEFT", 44, -6)
    s.bar = W.Bar(s, 136, 11)
    s.bar:SetPoint("BOTTOMLEFT", s, "BOTTOMLEFT", 44, 7)
    s:Hide()
    App.teamStrip[i] = s
  end

  ns.Vue.BuildMap(expHud)

  -- Bas centre : boite d'action. Une touche dessinee, un verbe, un nom.
  local prompt = W.Panel(expHud, 640, 54, 0.05, 0.08, 0.15, 0.97, 1.0, 1.0, 1.0, 1)
  prompt:SetPoint("BOTTOM", expHud, "BOTTOM", 0, 66)
  prompt:Hide()
  App.promptBox = prompt
  prompt.k1 = W.Key(prompt, 32, "E")
  prompt.k1:SetPoint("LEFT", prompt, "LEFT", 12, 0)
  App.promptTxt = W.Text(prompt, 17, "", 1, 1, 1)
  App.promptTxt:SetPoint("LEFT", prompt.k1, "RIGHT", 12, 0)
  prompt.t2 = W.Text(prompt, 15, "", 1, 0.90, 0.50)
  prompt.t2:SetPoint("RIGHT", prompt, "RIGHT", -14, 0)
  prompt.k2 = W.Key(prompt, 28, "F")
  prompt.k2:SetPoint("RIGHT", prompt, "RIGHT", -134, 0)

  local dlg = W.Panel(expHud, 640, 92, 0.05, 0.08, 0.15, 0.98, 1, 1, 1, 1)
  dlg:SetPoint("BOTTOM", expHud, "BOTTOM", 0, 66)
  dlg:Hide()
  App.dialogBox = dlg
  App.dialogName = W.Text(dlg, 14, "", 1, 0.84, 0.32)
  App.dialogName:SetPoint("TOPLEFT", dlg, "TOPLEFT", 16, -10)
  App.dialogText = W.Text(dlg, 16, "", 1, 1, 1)
  App.dialogText:SetPoint("TOPLEFT", dlg, "TOPLEFT", 16, -32)
  App.dialogText:SetWidth(566)
  App.dialogText:SetJustifyH("LEFT")
  local dk = W.Key(dlg, 26, "E")
  dk:SetPoint("BOTTOMRIGHT", dlg, "BOTTOMRIGHT", -12, 10)

  -- Barre du bas : six menus, chacun avec sa touche. Les reglages sont ranges dans Options.
  local menus = {
    { "Équipe",   "T", 0.17, 0.42, 0.76, "team" },
    { "Sac",      "B", 0.16, 0.50, 0.32, "bag" },
    { "Pokédex",  "P", 0.70, 0.22, 0.28, "dex" },
    { "Carte",    "M", 0.12, 0.50, 0.58, "worlds" },
    { "Aventure", "O", 0.72, 0.46, 0.10, "adventure" },
    { "Défis",    "J", 0.46, 0.32, 0.70, "defis" },
    { "Options",  "I", 0.32, 0.36, 0.46, "options" },
  }
  App.menuKeys = {}
  local dock = W.Panel(expHud, 7 * 118 + 10, 46, 0.05, 0.08, 0.15, 0.96, 0.26, 0.40, 0.60, 1)
  dock:SetPoint("BOTTOM", expHud, "BOTTOM", 64, 12)
  for i, m in ipairs(menus) do
    local b = W.Button(dock, 112, 34, "", m[3], m[4], m[5], function() ns.Panels.Open(m[6]) end)
    b:SetPoint("LEFT", dock, "LEFT", 8 + (i - 1) * 118, 0)
    local key = W.Key(b, 20, m[2])
    key:SetPoint("LEFT", b, "LEFT", 7, 0)
    b.text:ClearAllPoints()
    b.text:SetPoint("LEFT", b, "LEFT", 33, 0)
    b.text:SetText(m[1])
    App.menuKeys[m[2]] = m[6]
  end
  ns.Vue.BuildMap(expHud)

  -- =========================================================================
  -- HUD COMBAT 3D (Style Switch + Systeme PokeFly complet)
  -- =========================================================================
  local bHud = CreateFrame("Frame", nil, hud)
  bHud:SetAllPoints(hud)
  bHud:Hide()
  App.battleHud = bHud

  -- Boite Adversaire (haut gauche)
  local eBox = W.Panel(bHud, 372, 92, 0.05, 0.08, 0.15, 0.96, 1.0, 0.40, 0.32, 1)
  eBox:SetPoint("TOPLEFT", bHud, "TOPLEFT", 18, -18)
  eBox.name = W.Text(eBox, 19, "", 1, 0.96, 0.90)
  eBox.name:SetPoint("TOPLEFT", eBox, "TOPLEFT", 12, -8)
  eBox.lvl = W.Text(eBox, 17, "", 1, 0.86, 0.35)
  eBox.lvl:SetPoint("TOPRIGHT", eBox, "TOPRIGHT", -12, -10)
  eBox.sub = W.Text(eBox, 13, "", 0.78, 0.86, 0.96)
  eBox.sub:SetPoint("TOPLEFT", eBox.name, "BOTTOMLEFT", 0, -2)
  eBox.bar = W.Bar(eBox, 348, 17)
  eBox.bar:SetPoint("BOTTOMLEFT", eBox, "BOTTOMLEFT", 12, 12)
  eBox.teamTxt = W.Text(eBox, 10, "", 0.95, 0.65, 0.55)
  eBox.teamTxt:SetPoint("TOPRIGHT", eBox, "TOPRIGHT", -12, -34)
  App.eBox = eBox

  -- Boite Joueur (milieu-bas droite, au-dessus des commandes)
  local pBox = W.Panel(bHud, 372, 114, 0.05, 0.08, 0.15, 0.96, 0.36, 0.80, 1.0, 1)
  pBox:SetPoint("BOTTOMRIGHT", bHud, "BOTTOMRIGHT", -18, 166)
  pBox.name = W.Text(pBox, 19, "", 1, 0.98, 0.92)
  pBox.name:SetPoint("TOPLEFT", pBox, "TOPLEFT", 12, -8)
  pBox.lvl = W.Text(pBox, 17, "", 0.45, 0.92, 1.0)
  pBox.lvl:SetPoint("TOPRIGHT", pBox, "TOPRIGHT", -12, -10)
  pBox.sub = W.Text(pBox, 13, "", 0.78, 0.86, 0.96)
  pBox.sub:SetPoint("TOPLEFT", pBox.name, "BOTTOMLEFT", 0, -2)
  pBox.bar = W.Bar(pBox, 348, 17)
  pBox.bar:SetPoint("TOPLEFT", pBox, "TOPLEFT", 12, -54)
  pBox.hpNum = W.Text(pBox, 15, "", 0.92, 0.96, 1.0)
  pBox.hpNum:SetPoint("TOPRIGHT", pBox, "TOPRIGHT", -12, -32)
  pBox.xpBar = W.Bar(pBox, 316, 9, 0.24, 0.74, 1.0)
  pBox.xpBar:SetPoint("BOTTOMRIGHT", pBox, "BOTTOMRIGHT", -12, 14)
  pBox.xpLbl = W.Text(pBox, 12, "XP", 0.45, 0.82, 1)
  pBox.xpLbl:SetPoint("BOTTOMLEFT", pBox, "BOTTOMLEFT", 12, 11)
  App.pBox = pBox

  -- Barre de commandes de combat (bas complet)
  local cmdBar = W.Panel(bHud, W_VIEW - 28, 142, 0.05, 0.08, 0.15, 0.97, 1, 1, 1, 0.9)
  cmdBar:SetPoint("BOTTOM", bHud, "BOTTOM", 0, 12)

  -- Journal de combat a gauche
  local logBg = W.Panel(cmdBar, 390, 122, 0.08, 0.12, 0.21, 0.97, 0.26, 0.40, 0.60, 1)
  logBg:SetPoint("LEFT", cmdBar, "LEFT", 10, 0)
  App.battleLog = W.Text(logBg, 16, "", 0.96, 0.96, 0.98)
  App.battleLog:SetPoint("TOPLEFT", logBg, "TOPLEFT", 12, -12)
  App.battleLog:SetWidth(366)
  App.battleLog:SetJustifyH("LEFT")

  -- 4 boutons d'attaque (centre)
  App.moveBtns = {}
  for i = 1, 4 do
    local col = (i - 1) % 2
    local row = math.floor((i - 1) / 2)
    local b = W.Button(cmdBar, 226, 57, "", 0.22, 0.30, 0.46, function()
      ns.Battle.SubmitAction({ k = "move", slot = i })
    end)
    b:SetPoint("TOPLEFT", cmdBar, "TOPLEFT", 412 + col * 234, -10 - row * 63)
    b.text:ClearAllPoints()
    b.text:SetPoint("TOPLEFT", b, "TOPLEFT", 10, -8)
    if b.text.SetFont then b.text:SetFont("Fonts\\FRIZQT__.TTF", 17, "OUTLINE") end
    b.sub = W.Text(b, 12, "", 0.92, 0.94, 0.98)
    b.sub:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 10, 7)
    b.eff = W.Text(b, 16, "", 0.4, 1.0, 0.5)
    b.eff:SetPoint("RIGHT", b, "RIGHT", -10, 0)
    App.moveBtns[i] = b
  end

  -- 4 boutons tactiques a droite (Poké Ball, Sac, Équipe, Fuite + Vitesse)
  local bBall = W.Button(cmdBar, 198, 36, "Lancer une Ball", 0.80, 0.22, 0.24, function()
    local MON = ns.Mon
    local key = (MON.BagCount("hyperball") > 0 and "hyperball")
      or (MON.BagCount("superball") > 0 and "superball")
      or (MON.BagCount("pokeball") > 0 and "pokeball")
      or (MON.BagCount("masterball") > 0 and "masterball")
    if key then ns.Battle.SubmitAction({ k = "ball", key = key })
    else App.Toast("Aucune Ball dans ton sac !") end
  end)
  bBall:SetPoint("TOPRIGHT", cmdBar, "TOPRIGHT", -12, -12)
  App.btnBall = bBall

  local bBag = W.Button(cmdBar, 96, 36, "Sac", 0.20, 0.54, 0.40, function() ns.Panels.Open("bag") end)
  bBag:SetPoint("TOPLEFT", bBall, "BOTTOMLEFT", 0, -6)
  local bTeam = W.Button(cmdBar, 96, 36, "Équipe", 0.22, 0.46, 0.78, function() ns.Panels.Open("team", { switchMode = true }) end)
  bTeam:SetPoint("LEFT", bBag, "RIGHT", 6, 0)

  local bRun = W.Button(cmdBar, 96, 36, "Fuite", 0.52, 0.24, 0.24, function() ns.Battle.SubmitAction({ k = "run" }) end)
  bRun:SetPoint("TOPLEFT", bBag, "BOTTOMLEFT", 0, -6)
  local bSpd = W.Button(cmdBar, 96, 36, "Vitesse ×1", 0.32, 0.34, 0.48, function(self)
    local cur = (PokeFly2DB and PokeFly2DB.speed) or 1
    local nxt = (cur == 1 and 2) or (cur == 2 and 4) or 1
    PokeFly2DB.speed = nxt
    self.text:SetText("Vitesse ×" .. nxt)
  end)
  bSpd:SetPoint("LEFT", bRun, "RIGHT", 6, 0)
  App.btnSpd = bSpd

  -- ===== Callbacks unifies =====
  App.uiHooks = {
    toast = App.Toast,
    onRefresh = function() App.RefreshHUD() end,
    openStarter = function() ns.Panels.Open("starter") end,
    openShop = function() ns.Panels.Open("bag", { shop = true }) end,
    openWorlds = function() ns.Panels.Open("worlds") end,
    openDefis = function() ns.Panels.Open("defis") end,
    openAdventure = function() ns.Panels.Open("adventure") end,
    travelWorld = function(wid, from) App.TravelTo(wid, false, from) end,
    dialogue = function(name, lines) App.Dialogue(name, lines) end,
    syncWoWZone = function(force) App.SyncWithWoWZone(force) end,
  }

  ns.Panels.Init(hud, App.uiHooks)

  -- ===== Options : tout ce qui se regle, en phrases claires =====
  do
    local o = W.Panel(hud, 560, 430, 0.05, 0.08, 0.15, 0.98, 0.36, 0.72, 1.0, 1)
    o:SetPoint("CENTER", hud, "CENTER", 0, 0)
    o:SetFrameLevel((hud:GetFrameLevel() or 10) + 40)
    o:EnableMouse(true)
    o:Hide()
    ns.Panels.modals.options = o
    local t = W.Text(o, 19, "Options", 1, 1, 1)
    t:SetPoint("TOPLEFT", o, "TOPLEFT", 18, -14)
    local x = W.Button(o, 92, 30, "Fermer", 0.58, 0.16, 0.20, function() o:Hide() end)
    x:SetPoint("TOPRIGHT", o, "TOPRIGHT", -14, -10)
    local rows = {
      { "Vue", function() return ns.Vue.On() and "De dessus" or "3D" end, function() App.ToggleView() end },
      { "Images", function() return PokeFly2DB.style == "lisse" and "Lisses" or "Pixel" end, function() App.SetStyle(PokeFly2DB.style == "lisse") end },
      { "Qualité", function() return App.engine.Q.name end, function()
        local q = ((App.engine.q or 3) % 4) + 1
        PokeFly2DB.quality = q
        App.engine:SetQuality(q)
      end },
      { "Musique", function() return App.musicOff and "Coupée" or "Activée" end, function() App.musicOff = not ns.Audio.Toggle() end },
    }
    function o.Refresh() for _, r in ipairs(rows) do r.btn.text:SetText(r[2]()) end end
    for i, r in ipairs(rows) do
      local l = W.Text(o, 16, r[1], 0.80, 0.88, 1)
      l:SetPoint("TOPLEFT", o, "TOPLEFT", 24, -64 - (i - 1) * 46)
      r.btn = W.Button(o, 180, 36, "", 0.17, 0.42, 0.76, function() r[3]() o.Refresh() end)
      r.btn:SetPoint("TOPRIGHT", o, "TOPRIGHT", -24, -54 - (i - 1) * 46)
    end
    local help = W.Text(o, 14, "Bouger : ZQSD ou flèches      Courir : Maj\nAgir : E      Zoom : molette      Changer de vue : V\nTourner la vue : clic droit maintenu", 0.80, 0.88, 1)
    help:SetPoint("TOPLEFT", o, "TOPLEFT", 24, -252)
    help:SetWidth(512)
    help:SetJustifyH("LEFT")
    local heal = W.Button(o, 248, 40, "Soigner l'équipe", 0.16, 0.50, 0.32, function()
      ns.Mon.HealTeam()
      ns.World3D.RefreshPartner()
      App.RefreshHUD()
      App.Toast("Équipe soignée !")
      o:Hide()
    end)
    heal:SetPoint("BOTTOMLEFT", o, "BOTTOMLEFT", 24, 22)
    local quit = W.Button(o, 248, 40, "Quitter le jeu", 0.58, 0.16, 0.20, function() o:Hide() App.Hide() end)
    quit:SetPoint("BOTTOMRIGHT", o, "BOTTOMRIGHT", -24, 22)
    o:SetScript("OnShow", o.Refresh)
  end

  -- Hooks du moteur de combat PokeFly
  ns.Battle.hooks = {
    onLog = function(txt)
      local hist = ns.Battle.logHistory or { txt }
      local n = #hist
      local lines = {}
      for i = math.max(1, n - 1), n do lines[#lines + 1] = (i == n and "" or "|cff9fb0c8") .. hist[i] .. (i == n and "" or "|r") end
      App.battleLog:SetText(table.concat(lines, "\n"))
    end,
    onState = function() App.RefreshBattleHUD() end,
    onEnd = function(summary)
      App.RefreshHUD()
      if summary and summary.lines and #summary.lines > 0 then
        App.Toast(table.concat(summary.lines, " · "), 4.8)
      end
      -- Verifie les evolutions ou nouvelles attaques en attente
      ns.Panels.ProcessPending()
      if App.open then App.Theme() end
    end,
  }

  -- ===== Clavier propre (ne vole jamais les touches en combat WoW) =====
  local MOVE_KEYS = { W = true, Z = true, A = true, Q = true, S = true, D = true, UP = true, DOWN = true, LEFT = true, RIGHT = true, LSHIFT = true, RSHIFT = true }
  f:SetScript("OnKeyDown", function(self, key)
    if InCombatLockdown and InCombatLockdown() then
      if self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(true) end
      return
    end
    local handled = false
    if key == "ESCAPE" and ns.Centre.DuelOuvert() then
      App.Toast("Ferme d'abord la fenêtre du PC de duel.")
      handled = true
    elseif key == "ESCAPE" then
      local anyModal = false
      for k, m in pairs(ns.Panels.modals or {}) do
        if k ~= "starter" and m:IsShown() then m:Hide() anyModal = true end
      end
      if not anyModal and not ns.Battle.active then App.Hide() end
      handled = true
    elseif not ns.Battle.active then
      if MOVE_KEYS[key] then
        ns.World3D.keys[key] = true
        handled = true
      elseif key == "E" or key == "SPACE" then
        if App.dialog then App.DialogueNext()
        elseif ns.Surf.anim or ns.Maison.dodo then -- il monte, descend ou dort
        elseif not ns.World3D.nearest then ns.Surf.Action()
        elseif ns.World3D.nearest then
          ns.Adventure.Interact(ns.World3D.nearest, App.uiHooks)
          App.RefreshHUD()
        end
        handled = true
      elseif key == "F" then
        if ns.World3D.nearest and ns.World3D.nearest.kind == "wild" then
          local _, msg, notes = ns.Adventure.QuickThrow(ns.World3D.nearest)
          if msg then App.Toast(msg) end
          if notes and #notes > 0 then App.Toast(notes[1], 4.5) end
          App.RefreshHUD()
        end
        handled = true
      elseif App.menuKeys[key] then
        local m = ns.Panels.modals[App.menuKeys[key]]
        if m and m:IsShown() then m:Hide() else ns.Panels.Open(App.menuKeys[key]) end
        handled = true
      elseif key == "V" then
        App.ToggleView()
        handled = true
      end
    end
    if self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(not handled) end
  end)
  f:SetScript("OnKeyUp", function(_, key)
    if ns.World3D.keys[key] then ns.World3D.keys[key] = nil end
  end)

  -- ===== Boucle OnUpdate temps reel (60 FPS MoteurFly 4.5) =====
  f:SetScript("OnUpdate", function(_, dt)
    if not App.open then return end
    if dt > 0.1 then dt = 0.1 end

    if App.toastTimer > 0 then
      App.toastTimer = App.toastTimer - dt
      if App.toastTimer <= 0 then App.toastFrame:Hide() end
    end

    if dragCam and GetCursorPosition and not ns.Battle.active then
      local mx, my = GetCursorPosition()
      local ddx, ddy = mx - lastMX, my - lastMY
      lastMX, lastMY = mx, my
      if ns.Vue.On() then ns.Vue.Drag(ddx, ddy)
      else
        ns.World3D.orbit = ns.World3D.orbit + ddx * 0.008
        ns.World3D.pitch = math.max(-0.28, math.min(0.22, ns.World3D.pitch + ddy * 0.003))
      end
    end

    if ns.Battle.external then
      ns.World3D.Ambient(dt)   -- le combat se joue dans la fenetre de PokeFly
    elseif ns.Battle.active then
      ns.Battle.TickTimers(dt)
      ns.BattleFX3D.Update(dt)
      ns.World3D.Ambient(dt)
    else
      ns.World3D.Update(dt)
      if App.dialog then UpdateDialogue(dt) else App.UpdatePrompt() end
      ns.Vue.UpdateMap(dt)
      App.locTimer = (App.locTimer or 0) + dt
      if App.locTimer > 2 and App.locBase then
        App.locTimer = 0
        App.locSub:SetText(App.locBase .. "  ·  " .. ns.Ambiance.Label())
      end
    end

    App.engine:Render(dt)
  end)
end

-- Musique du lieu
function App.Theme() ns.Audio.Play(ns.Surf.on and "surf" or ns.World3D.worldDef and ns.World3D.worldDef.interieur and "centre" or "explore") end

function App.SetStyle(pixel)
  PokeFly2DB.style = pixel and "pixel" or "lisse"
  if App.engine then App.engine:SetPixel(pixel) end
end

function App.ToggleView(top)
  if ns.World3D.worldDef.interieur then App.Toast("À l'intérieur, la vue reste de dessus.", 2.4) return end
  if top == nil then top = not ns.Vue.On() end
  ns.Vue.Set(top)
  App.Toast(top and "Vue de dessus" or "Vue 3D derrière le dresseur", 1.8)
end

function App.UpdatePrompt()
  local ref = ns.World3D.nearest
  local txt
  if not ref then
    txt = ns.Surf.Invite()
    if not txt then App.promptBox:Hide() return end
    App.promptTxt:SetText(txt)
    App.promptBox.t2:SetText("")
    App.promptBox.k2:SetShown(false)
    App.promptBox:Show()
    return
  end
  if ns.Centre.TEXTE[ref.kind] then txt = "[E] " .. ns.Centre.TEXTE[ref.kind]
  elseif ns.Magasin and ns.Magasin.TEXTE[ref.kind] then
    txt = "[E] " .. (ref.kind == "porte_magasin" and ("Entrer : " .. (ref.name or "Magasin Poké Mart")) or ns.Magasin.TEXTE[ref.kind])
  elseif ns.Maison and ns.Maison.TEXTE[ref.kind] then
    txt = "[E] " .. (ref.kind == "porte_maison" and ("Entrer : " .. (ref.name or "Maison")) or ref.kind == "escalier" and ref.name or ns.Maison.TEXTE[ref.kind])
  elseif ref.kind == "wild" then
    local info = ns.Roster[ref.mon.sp]
    txt = "[E] Combattre " .. (ref.mon.shiny and "|TInterface\\AddOns\\PokeFly2\\Media\\etoile_croix:14:14|t " or "") .. info.name .. " N." .. ref.mon.lvl .. (ref.sleep and " (endormi)" or "") .. "   |   [F] Lancer Ball rapide"
  elseif ref.kind == "nurse" then txt = "[E] Parler : " .. ref.name .. " (soigner l'équipe)"
  elseif ref.kind == "habitant" then txt = ref.panneau and "[E] Lire le panneau" or ("[E] Parler : " .. ref.name)
  elseif ref.kind == "bateau" then txt = "[E] Prendre le bateau pour " .. (ref.to == "carmin" and "Kanto" or "Hoenn")
  elseif ref.kind == "mart" then txt = "[E] Ouvrir la Boutique Poké Mart"
  elseif ref.kind == "prof" then txt = "[E] Parler au " .. ref.name .. " (journal d'aventure)"
  elseif ref.kind == "defis" then txt = "[E] Parler à la Garde Maëlle (Défis du jour)"
  elseif ref.kind == "troc" then txt = "[E] Parler au Collectionneur Anselme (Échange du jour)"
  elseif ref.kind == "recolte" then txt = "[E] Récolter"
  elseif ref.kind == "portal" then txt = "[E] Voyager : villes et mondes"
  elseif ref.kind == "chest" then txt = "[E] Ramasser : " .. ref.labelTxt
  elseif ref.kind == "gym" then txt = "[E] Défier " .. ref.name .. " (" .. ref.badge .. ")"
  elseif ref.kind == "league" then txt = "[E] Défier la Ligue Pokémon (" .. (ref.region == "hoenn" and "Hoenn" or "Kanto") .. ")"
  elseif ref.kind == "trainer" then txt = "[E] Combattre " .. ref.name .. " (N." .. ref.lvl .. ")"
  elseif ref.kind == "sanctuary" then txt = "[E] Sanctuaire Légendaire : " .. ref.name .. (ref.open and (" N." .. ref.lvl) or (" (" .. ref.why .. ")"))
  end
  if txt then
    local a, b = txt:match("^%[E%] (.-)%s*|%s*%[F%] (.*)$")
    a = a or txt:gsub("^%[E%] ", "")
    App.promptTxt:SetText(a)
    App.promptBox.t2:SetText(b and "Lancer Ball" or "")
    App.promptBox.k2:SetShown(b and true or false)
    App.promptBox:Show()
  else
    App.promptBox:Hide()
  end
end

function App.RefreshBattleHUD()
  local B = ns.Battle
  if not B.active then
    App.battleHud:Hide()
    App.expHud:Show()
    return
  end
  App.expHud:Hide()
  App.battleHud:Show()

  local T, MON, MOVES = ns.Types, ns.Mon, ns.Data.moves
  local p, en = B.player, B.enemy

  local function TypeStr(types)
    local out = {}
    for _, ty in ipairs(types or {}) do out[#out + 1] = T.FR[ty] or ty end
    return table.concat(out, " / ")
  end

  if en then
    App.eBox.name:SetText((en.shiny and "|TInterface\\AddOns\\PokeFly2\\Media\\etoile_croix:14:14|t " or "") .. en.name)
    App.eBox.lvl:SetText("N." .. en.level)
    App.eBox.sub:SetText(TypeStr(en.types) .. (en.status and ("  [" .. (T.STATUS_INFO[en.status].tag or en.status) .. "]") or ""))
    App.eBox.bar:SetFrac(en.hp / math.max(1, en.maxhp), true)
    local alive = 0
    for _, b in ipairs(B.enemyTeam or {}) do if b.hp > 0 then alive = alive + 1 end end
    App.eBox.teamTxt:SetText(#(B.enemyTeam or {}) > 1 and ("Équipe adverse : " .. alive .. "/" .. #B.enemyTeam) or (B.kind == "legend" and "LÉGENDAIRE" or "Sauvage"))
  end

  if p then
    App.pBox.name:SetText((p.shiny and "|TInterface\\AddOns\\PokeFly2\\Media\\etoile_croix:14:14|t " or "") .. p.name)
    App.pBox.lvl:SetText("N." .. p.level)
    App.pBox.sub:SetText(TypeStr(p.types) .. (p.status and ("  [" .. (T.STATUS_INFO[p.status].tag or p.status) .. "]") or ""))
    App.pBox.bar:SetFrac(p.hp / math.max(1, p.maxhp), true)
    App.pBox.hpNum:SetText(p.hp .. " / " .. p.maxhp .. " PV")
    if p.mon then
      local gr = MON.Species(p.sp).gr
      local x0 = MON.ExpFor(gr, p.level)
      local x1 = MON.ExpFor(gr, math.min(100, p.level + 1))
      App.pBox.xpBar:SetFrac(x1 > x0 and ((p.mon.xp - x0) / (x1 - x0)) or 1)
    end

    for i = 1, 4 do
      local btn = App.moveBtns[i]
      local id = p.moveIds[i]
      local mv = id and MOVES[id]
      if mv then
        local c = T.COLORS[mv.t] or { 0.4, 0.4, 0.5 }
        btn:SetColor(c[1] * 0.62, c[2] * 0.62, c[3] * 0.62, 1)
        btn.text:SetText(mv.n)
        btn.sub:SetText((T.FR[mv.t] or mv.t) .. (mv.p > 0 and ("  ·  Force " .. mv.p) or "  ·  Statut") .. "  ·  PP " .. (p.pp[i] or 0) .. "/" .. mv.pp)
        local mult = (en and mv.p > 0) and T.Mult(mv.t, en.types) or 1
        local effLbl = T.FormatEff(mult)
        btn.eff:SetText(effLbl or "")
        if mult == 0 then btn.eff:SetTextColor(0.65, 0.65, 0.72)
        elseif mult > 1 then btn.eff:SetTextColor(0.35, 1.0, 0.48)
        elseif mult < 1 then btn.eff:SetTextColor(1.0, 0.80, 0.30) end
        btn:SetAlpha(B.busy and 0.55 or 1)
        btn:Show()
      else
        btn:Hide()
      end
    end
  end

  local canCatch = (B.kind == "wild" or B.kind == "legend")
  App.btnBall:SetAlpha((canCatch and not B.busy) and 1 or 0.42)
  App.btnSpd.text:SetText("Vitesse ×" .. ((PokeFly2DB and PokeFly2DB.speed) or 1))
end

function App.RefreshHUD()
  if not App.frame then return end
  if ns.Battle.external then return end
  if ns.Battle.active then App.RefreshBattleHUD() return end
  App.battleHud:Hide()
  App.expHud:Show()

  local MON = ns.Mon
  local W = ns.World3D.worldDef
  if W then
    App.locTitle:SetText(W.name)
    local o = W.interieur and ((W.id == "magasin" and ns.Magasin.Origine()) or ((W.id == "maison" or W.id == "chambre") and ns.Maison.Origine()) or ns.Centre.Origine())
    local wz = o and ns.Zones.WORLDS[o.world].name or W.ville and (W.region == "hoenn" and "Hoenn" or "Kanto") or (ns.World3D.wowZone ~= "" and ns.World3D.wowZone or "Exploration libre")
    App.locBase = wz
    App.locSub:SetText(App.locBase .. "  ·  " .. ns.Ambiance.Label())
  end

  local obj = ns.Villes.Objectif() or ns.Adventure.CurrentObjective()
  App.objTitle:SetText("À faire  ·  " .. obj.title)
  App.objGoal:SetText(obj.goal)
  local _, caught = MON.DexCount()
  local bTot = MON.BadgeCount() + MON.BadgeCountH()
  App.statLine:SetText((MON.P.money or 0) .. " P$  ·  " .. bTot .. "/16 badges  ·  Pokédex " .. caught .. "/386  ·  " .. "Rang " .. (MON.P.adv.rank or 0))

  local team = MON.TeamMons()
  for i = 1, 6 do
    local s = App.teamStrip[i]
    local m = team[i]
    if m then
      local info = MON.Info(m.sp)
      local st = MON.Stats(m)
      s.icon:SetSpecies(m.sp, m.shiny)
      s.nm:SetText((m.shiny and "|TInterface\\AddOns\\PokeFly2\\Media\\etoile_croix:14:14|t" or "") .. info.name .. " N." .. m.lvl)
      s.bar:SetFrac(m.hp / math.max(1, st.hp), true)
      s:Show()
    else
      s:Hide()
    end
  end
end

-- Change de Monde 3D (avec fondu cinematique MoteurFly 4.5)
function App.TravelTo(worldId, silent, from, at)
  if not App.engine then return end
  if ns.Battle.active then return end
  local ok, why = true, nil
  if not at then ok, why = ns.Villes.Ouverte(worldId) end
  if not ok then App.Toast(why, 5) return end
  App.dialog = nil
  if App.dialogBox then App.dialogBox:Hide() end
  local before = ns.World3D.worldId
  if before == "centre" then local o = ns.Centre.Origine() before = o and o.world
  elseif before == "magasin" then local o = ns.Magasin.Origine() before = o and o.world
  elseif before == "maison" or before == "chambre" then local o = ns.Maison.Origine() before = o and o.world end
  local W = ns.World3D.LoadWorld(App.engine, worldId, { from = from, at = at, resetPos = ns.Zones.WORLDS[worldId] and ns.Zones.WORLDS[worldId].ville })
  if before ~= ns.World3D.worldId and not W.interieur then ns.Defis.Event("travel") end
  if App.open then App.Theme() end
  App.engine:Fade(1, 0.01, 0, 0, 0)
  App.engine:Fade(0, 0.55)
  ns.Adventure.CheckProgress()
  App.RefreshHUD()
  if not silent and W then App.Toast("Bienvenue : " .. W.name .. " (" .. W.subtitle .. ")") end
end

-- Synchronise automatiquement le Monde 3D sur la zone WoW actuelle
function App.SyncWithWoWZone(force)
  local z, sub = GetCurrentWoWZone()
  ns.World3D.wowZone, ns.World3D.wowSub = z, sub
  local wid = ns.Zones.WorldIdForWoWZone(z, sub)
  local adv = ns.Mon.P and ns.Mon.P.adv
  local here = ns.World3D.worldDef
  if force or (adv and adv.autoSync and wid ~= ns.World3D.worldId and not (here and here.ville)) then -- en ville, on y reste
    if not ns.Battle.active and App.engine then
      App.TravelTo(wid, not App.open)
      if App.open and z ~= "" then
        App.Toast("Zone WoW (" .. z .. ") : " .. ns.Zones.WORLDS[wid].name .. " !")
      end
    end
  elseif App.open then
    App.RefreshHUD()
  end
end

function App.Show()
  if not App.initialized then App.Init() end
  App.open = true
  App.frame:Show()
  if not ns.Mon.HasStarter() then
    ns.Panels.Open("starter")
  end
  App.RefreshHUD()
  if not ns.Battle.external then if ns.Battle.active then ns.Audio.Play("battle") else App.Theme() end end
  if not PokeFly2DB.vuVilles then
    PokeFly2DB.vuVilles = true
    if ns.Mon.HasStarter() then App.Toast("Nouveau : 18 villes ! Les arènes y ont déménagé. Ouvre la Carte (M) pour y aller.", 9) end
  end
end

function App.Hide()
  App.open = false
  ns.World3D.keys = {}
  if App.frame then App.frame:Hide() end
  ns.Audio.Stop()
end

function App.Toggle()
  if App.open then App.Hide() else App.Show() end
end

-- Bouton discret sur la Minimap
local function BuildMinimapButton()
  if not Minimap then return end
  local b = CreateFrame("Button", "PokeFly2MinimapBtn", Minimap)
  b:SetSize(30, 30)
  b:SetPoint("BOTTOMLEFT", Minimap, "BOTTOMLEFT", -4, -4)
  b:SetFrameStrata("MEDIUM")
  local tex = b:CreateTexture(nil, "ARTWORK")
  tex:SetAllPoints(b)
  tex:SetTexture("Interface\\AddOns\\" .. ns.Types.ADDON .. "\\Media\\pokeball_3d")
  b:SetScript("OnClick", function() App.Toggle() end)
  b:SetScript("OnEnter", function(self)
    if GameTooltip then
      GameTooltip:SetOwner(self, "ANCHOR_LEFT")
      GameTooltip:SetText("PokeFly 2.0 (3D)", 1, 0.88, 0.32)
      GameTooltip:AddLine("Clic : Ouvrir / Fermer le jeu Pokémon 3D", 1, 1, 1)
      GameTooltip:Show()
    end
  end)
  b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
end

function App.Init()
  if App.initialized then return end
  App.initialized = true
  ns.Mon.Init()
  -- reglages du combat : ceux de PokeFly la premiere fois, puis les siens
  local cb = PokeFly2DB.combat
  if type(cb) ~= "table" then
    local o = type(PokeFlyDB) == "table" and PokeFlyDB or {}
    cb = { speed = o.speed, animOn = o.animOn, musicOn = o.musicOn, spriteAnim = o.spriteAnim, bwSprites = o.bwSprites, gfx = o.gfx, evoInfo = o.evoInfo, clock = o.clock }
    PokeFly2DB.combat = cb
  end
  cb.compact, cb.pos = nil, nil
  ns.PF.DB = cb
  ns.PF.UI.Login()
  App.BuildUI()
  BuildMinimapButton()
  local z, sub = GetCurrentWoWZone()
  ns.World3D.wowZone, ns.World3D.wowSub = z, sub
  local adv = ns.Mon.P.adv
  if not ns.Zones.WORLDS[adv.world or ""] then adv.world = "bourgpalette" end
  if not ns.Mon.HasStarter() then adv.world = "bourgpalette" end
  local startWorld = adv.world
  if adv.autoSync and z ~= "" and not ns.Zones.WORLDS[startWorld].ville then startWorld = ns.Zones.WorldIdForWoWZone(z, sub) end
  ns.World3D.LoadWorld(App.engine, startWorld)
  App.RefreshHUD()
end

-- ===== Evenements WoW (Zone, Vol Taxi, Combat Lockdown) =====
local evtFrame = CreateFrame("Frame")
evtFrame:RegisterEvent("PLAYER_LOGIN")
evtFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
evtFrame:RegisterEvent("ZONE_CHANGED")
evtFrame:RegisterEvent("ZONE_CHANGED_INDOORS")
evtFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
evtFrame:SetScript("OnEvent", function(_, ev)
  if ev == "PLAYER_LOGIN" then
    App.Init()
    Say("Prêt ! Tape /pf2 pour lancer l'aventure 3D (386 Pokémon · 18 villes · 8 mondes sauvages).")
  elseif ev == "ZONE_CHANGED_NEW_AREA" or ev == "ZONE_CHANGED" or ev == "ZONE_CHANGED_INDOORS" then
    if App.initialized then App.SyncWithWoWZone(false) end
  elseif ev == "PLAYER_REGEN_DISABLED" then
    ns.World3D.keys = {}
  end
end)

-- Detection legere des trajets de vol WoW (UnitOnTaxi) pour ouverture auto façon PokeFly
evtFrame:SetScript("OnUpdate", function(_, dt)
  App.taxiPoll = App.taxiPoll + dt
  if App.taxiPoll < 0.75 then return end
  App.taxiPoll = 0
  if App.initialized and ns.Sauvegarde.Check() then
    ns.World3D.RefreshPartner()
    App.RefreshHUD()
    if ns.Sauvegarde.first then
      ns.Sauvegarde.first = nil
      Say(ns.Sauvegarde.Text())
    end
  end
  if not App.initialized or not UnitOnTaxi then return end
  local flying = UnitOnTaxi("player") and true or false
  if flying and not App.onTaxi then
    App.onTaxi = true
    if PokeFly2DB and PokeFly2DB.autoTaxi and not App.open then
      App.Show()
      App.Toast("Bon vol ! PokeFly 2.0 s'ouvre pour ton trajet !")
    end
  elseif not flying and App.onTaxi then
    App.onTaxi = false
  end
end)

-- ===== Commandes Slash (/pf2 et /pokefly2) =====
SLASH_POKEFLY21 = "/pf2"
SLASH_POKEFLY22 = "/pokefly2"
SlashCmdList = SlashCmdList or {}
SlashCmdList["POKEFLY2"] = function(msg)
  local cmd, arg = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
  cmd = (cmd or ""):lower()
  if not App.initialized then App.Init() end
  if cmd == "" then
    App.Toggle()
  elseif cmd == "monde" or cmd == "world" then
    local wid = (arg or ""):lower()
    if ns.Zones.WORLDS[wid] then
      if not App.open then App.Show() end
      App.TravelTo(wid)
    else
      Say("Mondes : " .. table.concat(ns.Zones.ORDER, ", "))
      Say("Villes : " .. table.concat(ns.Villes.ORDER.kanto, ", ") .. ", " .. table.concat(ns.Villes.ORDER.hoenn, ", "))
    end
  elseif cmd == "sauvegarde" then
    Say(ns.Sauvegarde.Text())
  elseif cmd == "sync" then
    ns.Mon.P.adv.autoSync = true
    App.SyncWithWoWZone(true)
    Say("Synchronisé avec ta zone WoW actuelle.")
  elseif cmd == "heal" or cmd == "soin" then
    ns.Mon.HealTeam()
    ns.World3D.RefreshPartner()
    App.RefreshHUD()
    Say("Équipe soignée !")
  elseif cmd == "qual" or cmd == "q" then
    local q = tonumber(arg)
    if q and q >= 1 and q <= 4 then
      PokeFly2DB.quality = q
      App.engine:SetQuality(q)
      Say("Qualité 3D réglée sur " .. App.engine.Q.name .. ".")
    else
      Say("Usage : /pf2 qual 1|2|3|4")
    end
  elseif cmd == "defis" or cmd == "défis" then
    if not App.open then App.Show() end
    ns.Panels.Open("defis")
  elseif cmd == "lissage" then
    local m = (arg or ""):lower()
    if m == "on" or m == "off" then
      PokeFly2DB.lissage = m == "on"
      if App.engine then App.engine.noSmooth = m == "off" end
      Say("Lissage des contours et ombres douces : " .. (m == "on" and "activés" or "coupés") .. ".")
    else
      Say("Usage : /pf2 lissage on | off")
    end
  elseif cmd == "style" then
    local m = (arg or ""):lower()
    if m == "pixel" or m == "lisse" then
      App.SetStyle(m == "pixel")
      Say("Images : " .. (m == "pixel" and "style pixel" or "style lisse") .. ".")
    else
      Say("Usage : /pf2 style pixel | lisse")
    end
  elseif cmd == "vue" then
    local m = (arg or ""):lower()
    if not App.open then App.Show() end
    if m == "dessus" then App.ToggleView(true)
    elseif m == "3d" then App.ToggleView(false)
    else App.ToggleView() end
  elseif cmd == "temps" then
    local m = ({ cycle = "cycle", reel = "reel", ["réel"] = "reel", fixe = "fixe" })[(arg or ""):lower()]
    if m then
      PokeFly2DB.temps = m
      Say("Heure du jeu : " .. (m == "cycle" and "cycle jour/nuit en 24 minutes" or (m == "reel" and "heure de ton PC" or "heure fixe de chaque monde")) .. ".")
    else
      Say("Usage : /pf2 temps cycle | reel | fixe")
    end
  elseif cmd == "meteo" or cmd == "météo" then
    local w = (arg or ""):lower()
    if w == "beau" or ns.Ambiance.NAMES[w] then
      ns.Ambiance.ChangeWeather(w ~= "beau" and w or nil)
      Say("Le temps change...")
    else
      Say("Usage : /pf2 meteo beau | pluie | orage | neige | brume | feuilles | petales | braises")
    end
  elseif cmd == "objet" then
    Say(ns.Imports.Command(arg))
  elseif cmd == "taxi" then
    PokeFly2DB.autoTaxi = not PokeFly2DB.autoTaxi
    Say("Ouverture auto pendant les vols : " .. (PokeFly2DB.autoTaxi and "ACTIVÉE" or "DÉSACTIVÉE"))
  elseif cmd == "diag" then
    local s, c = ns.Mon.DexCount()
    Say("Monde=" .. tostring(ns.World3D.worldId) .. " · ZoneWoW=" .. tostring(ns.World3D.wowZone)
      .. " · Dex=" .. c .. "/" .. #ns.Roster .. " (vus " .. s .. ") · Badges=" .. ns.Mon.BadgeCount() .. "+" .. ns.Mon.BadgeCountH()
      .. " · Qualité=" .. App.engine.Q.name)
  else
    Say("Commandes : /pf2 | /pf2 vue dessus/3d | /pf2 style pixel/lisse | /pf2 monde <id> | /pf2 sync | /pf2 heal | /pf2 qual 1-4 | /pf2 defis | /pf2 temps | /pf2 meteo | /pf2 lissage | /pf2 objet | /pf2 taxi | /pf2 diag")
  end
end
