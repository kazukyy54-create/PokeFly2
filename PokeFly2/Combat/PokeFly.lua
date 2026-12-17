-- Repris de l'addon PokeFly par combat_pokefly.py : ne pas modifier ici.
-- v6.4 : plus aucune table globale : les modules de PokeFly vivent dans l'espace prive de l'addon (local _, ns = ...)
local _PF_NS = select(2, ...)
_PF_NS = _PF_NS.PF   -- espace du combat (Combat\Espace.lua)
-- PokeFly 6.4 : mini-jeu Pokemon pendant les trajets de vol (WoW Forever 1.60.x, API moderne, Lua 5.1)
-- Capture et Pokedex, XP / niveaux / evolutions gen. 1, rencontres selon la zone, PC et equipe,
-- champions d'arene + Ligue, objets et boutique, combats PvP entre joueurs de l'addon.
-- Types gen. 1 (15), faiblesses / resistances / immunites, STAB

-- true = vrais sprites du dossier Sprites ; false = pastilles de couleur
local USE_SPRITES = true
local SPRITE_DIR = "Interface\\AddOns\\PokeFly\\Sprites\\"
-- true = decors pixel art (Sprites\\bg_*.tga) ; false = ancien decor uni (ciel + herbe)
local USE_BACKGROUNDS = true
-- true = menu principal pixel art (Sprites\\menu_*.tga) ; false = ancien ecran Start / Fermer
local USE_MENU_ART = true
-- true = animations d'attaque (Sprites\\fx_atlas1/2.tga + FX.lua) ; bouton FX en jeu ou /pokefly anim pour couper
local USE_ANIMS = true

-- ===== Musique (voir README_MUSIQUE.txt) =====
-- Pistes incluses : themes originaux chiptune (Sounds\\*.mp3).
-- Pour jouer TES fichiers : mets-les dans Sounds\\Custom\\ puis passe USE_CUSTOM_MUSIC a true.
-- (le client 1.12 / 1.60 ne permet pas de tester l'existence d'un fichier : un fichier manquant = silence)
local USE_MUSIC = true            -- false = aucune musique, bouton note masque
local USE_CUSTOM_MUSIC = false
local MUSIC_DIR = "Interface\\AddOns\\PokeFly\\Sounds\\"
local CUSTOM_MUSIC_DIR = "Interface\\AddOns\\PokeFly\\Sounds\\Custom\\"
local MUSIC_FILES = {          -- nom de piste -> fichier (avec extension, requise par PlayMusic)
  menu = "menu.mp3", battle = "battle.mp3", battle6 = "battle6.mp3",
  victory = "victory.mp3", defeat = "defeat.mp3",
  evolution = "evolution.mp3",   -- v5.3 : jingle original de la sequence d'evolution
}
local CUSTOM_MUSIC_FILES = {   -- fichiers personnalises (battle6 reprend battle.mp3 par defaut)
  menu = "menu.mp3", battle = "battle.mp3", battle6 = "battle.mp3",
  victory = "victory.mp3", defeat = "defeat.mp3",
  evolution = "evolution.mp3",   -- optionnel : ton propre jingle d'evolution
}

-- ========== Donnees (15 types de la generation 1) ==========
local TYPE_ORDER = {
  "Normal", "Fire", "Water", "Grass", "Electric", "Ice",
  "Fighting", "Poison", "Ground", "Flying", "Psychic",
  "Bug", "Rock", "Ghost", "Dragon",
  "Dark", "Steel",
}

local TYPE_COLORS = {
  Normal   = { 0.66, 0.65, 0.48 },
  Fire     = { 0.93, 0.51, 0.19 },
  Water    = { 0.39, 0.56, 0.94 },
  Grass    = { 0.48, 0.78, 0.30 },
  Electric = { 0.90, 0.75, 0.10 },
  Ice      = { 0.58, 0.85, 0.86 },
  Fighting = { 0.76, 0.18, 0.16 },
  Poison   = { 0.64, 0.24, 0.63 },
  Ground   = { 0.88, 0.75, 0.41 },
  Flying   = { 0.66, 0.56, 0.95 },
  Psychic  = { 0.98, 0.33, 0.53 },
  Bug      = { 0.65, 0.73, 0.16 },
  Rock     = { 0.71, 0.63, 0.31 },
  Ghost    = { 0.45, 0.34, 0.59 },
  Dragon   = { 0.44, 0.28, 0.85 },
  Dark     = { 0.44, 0.34, 0.27 },
  Steel    = { 0.66, 0.66, 0.75 },
}

local TYPE_FR = {
  Normal = "Normal", Fire = "Feu", Water = "Eau", Grass = "Plante",
  Electric = "Électrik", Ice = "Glace", Fighting = "Combat", Poison = "Poison",
  Ground = "Sol", Flying = "Vol", Psychic = "Psy", Bug = "Insecte",
  Rock = "Roche", Ghost = "Spectre", Dragon = "Dragon",
  Dark = "Ténèbres", Steel = "Acier",
}

-- EFF[type de l'attaque][type du defenseur] = multiplicateur (absent = x1)
-- Tableau gen. 2 (17 types : + Tenebres, Acier ; pas de Fee).
-- Spectre -> Psy : x2 moderne (et non l'immunite buggée de la gen. 1).
local EFF = {
  Normal   = { Rock = 0.5, Ghost = 0, Steel = 0.5 },
  Fire     = { Fire = 0.5, Water = 0.5, Grass = 2, Ice = 2, Bug = 2, Rock = 0.5, Dragon = 0.5, Steel = 2 },
  Water    = { Fire = 2, Water = 0.5, Grass = 0.5, Ground = 2, Rock = 2, Dragon = 0.5, Steel = 0.5 },
  Grass    = { Fire = 0.5, Water = 2, Grass = 0.5, Poison = 0.5, Ground = 2, Flying = 0.5, Bug = 0.5, Rock = 2, Dragon = 0.5, Steel = 0.5 },
  Electric = { Water = 2, Electric = 0.5, Grass = 0.5, Ground = 0, Flying = 2, Dragon = 0.5, Steel = 0.5 },
  Ice      = { Fire = 0.5, Water = 0.5, Grass = 2, Ice = 0.5, Ground = 2, Flying = 2, Dragon = 2, Steel = 0.5 },
  Fighting = { Normal = 2, Ice = 2, Poison = 0.5, Flying = 0.5, Psychic = 0.5, Bug = 0.5, Rock = 2, Ghost = 0, Dark = 2, Steel = 2 },
  Poison   = { Grass = 2, Poison = 0.5, Ground = 0.5, Rock = 0.5, Ghost = 0.5, Steel = 0 },
  Ground   = { Fire = 2, Electric = 2, Grass = 0.5, Poison = 2, Flying = 0, Bug = 0.5, Rock = 2, Steel = 2 },
  Flying   = { Electric = 0.5, Grass = 2, Fighting = 2, Bug = 2, Rock = 0.5, Steel = 0.5 },
  Psychic  = { Fighting = 2, Poison = 2, Psychic = 0.5, Dark = 0, Steel = 0.5 },
  Bug      = { Fire = 0.5, Grass = 2, Fighting = 0.5, Poison = 0.5, Flying = 0.5, Psychic = 2, Ghost = 0.5, Dark = 2, Steel = 0.5 },
  Rock     = { Fire = 2, Ice = 2, Fighting = 0.5, Ground = 0.5, Flying = 2, Bug = 2, Steel = 0.5 },
  Ghost    = { Normal = 0, Psychic = 2, Ghost = 2, Dark = 0.5, Steel = 0.5 },
  Dragon   = { Dragon = 2, Steel = 0.5 },
  -- Gen. 2 : Tenebres (special) et Acier (physique) ; Spectre / Tenebres -> Acier x0,5 (regle gen. 2-5)
  Dark     = { Fighting = 0.5, Psychic = 2, Ghost = 2, Dark = 0.5, Steel = 0.5 },
  Steel    = { Fire = 0.5, Water = 0.5, Electric = 0.5, Ice = 2, Rock = 2, Steel = 0.5 },
}

-- Multiplie les deux types du defenseur (x4, x2, x1, x1/2, x1/4 ou x0).
local function TypeMult(atkType, defTypes)
  local mult = 1
  local row = EFF[atkType]
  if row and defTypes then
    for i = 1, #defTypes do
      local m = row[defTypes[i]]
      if m ~= nil then
        mult = mult * m
      end
    end
  end
  return mult
end

local function FormatEff(mult)
  if not mult or mult == 1 then return nil end
  if mult == 0 then return "×0" end
  if mult == 4 then return "×4" end
  if mult == 2 then return "×2" end
  if mult == 0.5 then return "×½" end
  if mult == 0.25 then return "×¼" end
  if mult == math.floor(mult) then return "×" .. tostring(mult) end
  return "×" .. string.format("%.2f", mult)
end

local function JoinFr(list)
  if #list == 0 then return "—" end
  return table.concat(list, ", ")
end

-- Infobulle : faiblesses / resistances / immunites du Pokemon (double type inclus).
local function ShowTypeTooltip(owner, p)
  if not p or not p.types then return end
  local weak, resist, immune = {}, {}, {}
  for i = 1, #TYPE_ORDER do
    local atk = TYPE_ORDER[i]
    local m = TypeMult(atk, p.types)
    local label = TYPE_FR[atk] or atk
    if m == 0 then
      table.insert(immune, label)
    elseif m > 1 then
      local extra = ""
      if m > 2 then extra = " " .. (FormatEff(m) or "") end
      table.insert(weak, label .. extra)
    elseif m < 1 then
      local extra = ""
      if m < 0.5 then extra = " " .. (FormatEff(m) or "") end
      table.insert(resist, label .. extra)
    end
  end
  local typenames = {}
  for i = 1, #p.types do
    typenames[i] = TYPE_FR[p.types[i]] or p.types[i]
  end
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip:SetText(p.name .. "  (" .. table.concat(typenames, " / ") .. ")", 1, 1, 1)
  GameTooltip:AddLine("Faiblesses : " .. JoinFr(weak), 1.00, 0.50, 0.38, true)
  GameTooltip:AddLine("Résistances : " .. JoinFr(resist), 0.44, 0.82, 0.44, true)
  GameTooltip:AddLine("Immunités : " .. JoinFr(immune), 0.70, 0.70, 0.88, true)
  GameTooltip:Show()
end

-- Roster des 151 Pokemon : voir Roster.lua (charge avant ce fichier, cf. .toc)
local POKEMON = _PF_NS.Roster
if type(POKEMON) ~= "table" or #POKEMON == 0 then
  error("PokeFly : Roster.lua introuvable ou vide (verifie le .toc)")
end

-- Statuts alteres (gen. 1) : poison, sommeil, brulure, paralysie
-- Statuts alteres (gen. 1) : poison, sommeil, brulure, paralysie, gel
local STATUS_INFO = {
  psn = { tag = "PSN", color = { 0.64, 0.24, 0.63 } },
  slp = { tag = "SOM", color = { 0.45, 0.50, 0.62 } },
  brn = { tag = "BRU", color = { 0.90, 0.38, 0.12 } },
  par = { tag = "PAR", color = { 0.80, 0.65, 0.05 } },
  frz = { tag = "GEL", color = { 0.35, 0.70, 0.90 } },
}
-- type immunise a un statut
local STATUS_IMMUNE = { psn = "Poison", brn = "Fire", par = "Electric", frz = "Ice" }

local state = { onTaxi = false, dismissed = false, inBattle = false, busy = false, mode6 = false }
local player, enemy
local playerTeam, enemyTeam
local playerIndex, enemyIndex
local battle
local lines = {}
local session = 0
local timers = {}
local rtimers = {}
local animSpeed = 1
local MON = _PF_NS.Mon
local SFX = _PF_NS.SFX
local BW = _PF_NS.BW
local MOVES = _PF_NS.Data.moves
local WORLD = _PF_NS.World
_PF_NS.UI = _PF_NS.UI or {}
local UI = _PF_NS.UI
UI.SPRITE_DIR = SPRITE_DIR
UI.TYPE_COLORS, UI.TYPE_FR, UI.STATUS_INFO = TYPE_COLORS, TYPE_FR, STATUS_INFO
UI.TypeMult, UI.ShowTypeTooltip = TypeMult, ShowTypeTooltip

-- teinte des Pokemon chromatiques (sprites en niveaux de gris : pas de sprite officiel, teinte de couleur)
local SHINY_TINTS = { { 1.00, 0.80, 0.30 }, { 0.50, 0.85, 1.00 }, { 1.00, 0.55, 0.78 }, { 0.60, 1.00, 0.50 }, { 0.82, 0.60, 1.00 }, { 1.00, 0.62, 0.40 } }
function UI.ShinyTint(sp) return SHINY_TINTS[((sp or 1) % #SHINY_TINTS) + 1] end

local function Later(sec, fn)
  local s = session
  table.insert(timers, { t = sec, fn = function() if s == session then fn() end end })
end
-- minuterie en temps reel (ignore la vitesse d'animation)
local function LaterReal(sec, fn)
  table.insert(rtimers, { t = sec, fn = fn })
end
UI.LaterReal = LaterReal

-- ========== Musique ==========
-- PlayMusic(fichier)/StopMusic() : boucle de fond (remplace la musique de zone ; arret = retour a la zone).
-- PlaySoundFile(fichier, canal) : jingles courts (canal "Music" : suit le volume musique du jeu).
local musicOn = true
local musicDesired = nil      -- piste voulue ("menu", "battle", ...), meme si la musique est coupee
local musicPlaying = nil      -- boucle reellement lancee par PokeFly
local jingleHandle = nil
local musicBtn

local function MusicPath(kind)
  local file
  if USE_CUSTOM_MUSIC then
    file = CUSTOM_MUSIC_FILES[kind]
    if file then return CUSTOM_MUSIC_DIR .. file end
  end
  file = MUSIC_FILES[kind]
  if file then return MUSIC_DIR .. file end
  return nil
end

local function MusicStopAll()
  if musicPlaying then
    musicPlaying = nil
    if StopMusic then pcall(StopMusic) end
  end
  if jingleHandle then
    if StopSound then pcall(StopSound, jingleHandle) end
    jingleHandle = nil
  end
end

local function MusicApply()
  if not USE_MUSIC or not musicOn or not musicDesired then return end
  local path = MusicPath(musicDesired)
  if not path then return end
  if musicDesired == "victory" or musicDesired == "defeat" then
    MusicStopAll()
    if PlaySoundFile then
      local ok, willPlay, handle = pcall(PlaySoundFile, path, "Music")
      if ok then jingleHandle = handle end
    end
  else
    if musicPlaying == musicDesired then return end
    if jingleHandle then
      if StopSound then pcall(StopSound, jingleHandle) end
      jingleHandle = nil
    end
    if PlayMusic then
      musicPlaying = musicDesired
      pcall(PlayMusic, path)
    end
  end
end

local function MusicSet(kind)
  musicDesired = kind
  MusicApply()
end


-- v5.3 : jingle de la sequence d'evolution (fichier original Sounds\evolution.mp3, ou Sounds\Custom\evolution.mp3 si
-- USE_CUSTOM_MUSIC). Renvoie true si un jingle a ete lance ; sinon l'appelant joue un son generique du jeu.
local evoHandle = nil
function UI.PlayEvoJingle(kind)
  if kind ~= "start" then return true end
  if not USE_MUSIC or not musicOn then return false end
  local path = MusicPath("evolution")
  if not path or not PlaySoundFile then return false end
  local ok, willPlay, handle = pcall(PlaySoundFile, path, "Music")
  if ok and willPlay ~= false then evoHandle = handle return true end
  return false
end
function UI.StopEvoJingle()
  if evoHandle and StopSound then pcall(StopSound, evoHandle) end
  evoHandle = nil
end

local function MusicRefreshButton()
  if not musicBtn then return end
  musicBtn.icon:SetTexture(SPRITE_DIR .. (musicOn and "music_on" or "music_off"))
  if musicOn then musicBtn:SetColor(0.20, 0.55, 0.40) else musicBtn:SetColor(0.35, 0.35, 0.40) end
end

local function MusicToggle()
  musicOn = not musicOn
  _PF_NS.DB = _PF_NS.DB or {}
  _PF_NS.DB.musicOn = musicOn
  if musicOn then
    if musicDesired == "victory" or musicDesired == "defeat" then
      -- on ne rejoue pas un jingle : retour a la boucle du menu
      musicDesired = "menu"
    end
    MusicApply()
  else
    MusicStopAll()
  end
  MusicRefreshButton()
end

-- Declarations anticipees (fonctions locales utilisees avant leur definition)
local StartBattle, SetMode, EndBattle, PlayerMove, ShowIntro
local OpenSwitchPanel, CloseSwitchPanel, SwitchIn, SetMovesEnabled
local RefreshMoves, UpdateTeamDots


-- ========== Helpers graphiques ==========
local function MakeEllipse(parent, layer, r, g, b, a)
  local t = parent:CreateTexture(nil, layer)
  t:SetColorTexture(r, g, b, a or 1)
  pcall(function()
    local m = parent:CreateMaskTexture()
    m:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    m:SetAllPoints(t)
    t:AddMaskTexture(m)
  end)
  return t
end

local function MakeFlatButton(parent, w, h, r, g, b)
  local btn = CreateFrame("Button", nil, parent)
  btn:SetSize(w, h)
  local border = btn:CreateTexture(nil, "BACKGROUND")
  border:SetAllPoints()
  border:SetColorTexture(0, 0, 0, 0.75)
  local bg = btn:CreateTexture(nil, "BORDER")
  bg:SetPoint("TOPLEFT", 1, -1)
  bg:SetPoint("BOTTOMRIGHT", -1, 1)
  bg:SetColorTexture(r, g, b, 1)
  btn.bg = bg
  local hl = btn:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints(bg)
  hl:SetColorTexture(1, 1, 1, 0.25)
  btn.text = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  btn.text:SetPoint("CENTER")
  btn.text:SetTextColor(1, 1, 1)
  btn.text:SetShadowOffset(1, -1)
  function btn:SetColor(cr, cg, cb) self.bg:SetColorTexture(cr, cg, cb, 1) end
  return btn
end

local function MakeTypeBadge(parent, w, h)
  local b = CreateFrame("Frame", nil, parent)
  b:SetSize(w or 52, h or 13)
  local edge = b:CreateTexture(nil, "BACKGROUND")
  edge:SetAllPoints()
  edge:SetColorTexture(0, 0, 0, 0.65)
  b.bg = b:CreateTexture(nil, "ARTWORK")
  b.bg:SetPoint("TOPLEFT", 1, -1)
  b.bg:SetPoint("BOTTOMRIGHT", -1, 1)
  b.bg:SetColorTexture(0.5, 0.5, 0.5, 1)
  b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  b.label:SetPoint("CENTER")
  b.label:SetTextColor(1, 1, 1)
  b.label:SetShadowOffset(1, -1)
  function b:SetType(typeKey)
    if not typeKey then
      self:Hide()
      return
    end
    local c = TYPE_COLORS[typeKey] or { 0.5, 0.5, 0.5 }
    self.bg:SetColorTexture(c[1], c[2], c[3], 1)
    self.label:SetText(TYPE_FR[typeKey] or typeKey)
    self:Show()
  end
  b:Hide()
  return b
end

local function MakeBadgeRow(parent, n, w, h, pad)
  n = n or 2
  w = w or 52
  h = h or 13
  pad = pad or 3
  local row = CreateFrame("Frame", nil, parent)
  row:SetSize(n * w + (n - 1) * pad, h)
  row.badges = {}
  row.bw, row.bh, row.pad = w, h, pad
  for i = 1, n do
    local b = MakeTypeBadge(row, w, h)
    b:SetPoint("LEFT", (i - 1) * (w + pad), 0)
    row.badges[i] = b
  end
  row:EnableMouse(true)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)
  row:SetScript("OnEnter", function(self)
    if self.poke then ShowTypeTooltip(self, self.poke) end
  end)
  function row:SetTypesFrom(p)
    self.poke = p
    if not p or not p.types then
      for i = 1, #self.badges do self.badges[i]:SetType(nil) end
      self:Hide()
      return
    end
    for i = 1, #self.badges do
      self.badges[i]:SetType(p.types[i])
    end
    local count = #p.types
    if count < 1 then count = 1 end
    if count > #self.badges then count = #self.badges end
    self:SetWidth(count * self.bw + (count - 1) * self.pad)
    self:Show()
  end
  return row
end

-- ========== Fenetre principale ==========
local f = CreateFrame("Frame", "PokeFly2Combat", UIParent, "BackdropTemplate")
UI.f = f
f:SetSize(520, 440)
f:SetPoint("CENTER", UIParent, "CENTER", 0, 80)
f:SetFrameStrata("DIALOG")
f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2 })
f:SetBackdropColor(0.07, 0.08, 0.11, 0.97)
f:SetBackdropBorderColor(0.30, 0.33, 0.42, 1)
f:EnableMouse(true)
f:SetMovable(true)
f:SetClampedToScreen(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart", function(self) self:StartMoving() end)
f:SetScript("OnDragStop", function(self)
  self:StopMovingOrSizing()
  local p, _, rp, x, y = self:GetPoint()
  _PF_NS.DB = _PF_NS.DB or {}
  _PF_NS.DB.pos = { p = p, rp = rp, x = x, y = y }
end)
f:SetScript("OnHide", function()
  musicDesired = nil
  MusicStopAll()
end)
f:Hide()

local titleText = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
titleText:SetPoint("TOPLEFT", 14, -10)
titleText:SetText("PokeFly")
titleText:SetTextColor(0.9, 0.9, 0.95)

-- ========== v6.0 : horloge (heure locale du PC) + icone soleil / lune ==========
-- Meme source d'heure que les evolutions jour / nuit (MON.TimeOfDay) : jour 6 h - 17 h 59, nuit sinon.
local clock = CreateFrame("Frame", nil, f)
clock:SetSize(70, 20)
clock:SetPoint("TOP", f, "TOP", -6, -6)
clock.icon = clock:CreateTexture(nil, "OVERLAY")
clock.icon:SetSize(16, 16)
clock.icon:SetPoint("LEFT", 0, 0)
clock.text = clock:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
clock.text:SetPoint("LEFT", clock.icon, "RIGHT", 4, 0)
clock.text:SetTextColor(0.95, 0.95, 0.85)
clock:EnableMouse(true)
clock:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
  GameTooltip:SetText("Heure locale du PC : " .. MON.ClockHM())
  GameTooltip:AddLine(MON.IsNight() and "Nuit : un Évoli de bonheur 220+ évolue en Noctali en montant de niveau" or "Jour : un Évoli de bonheur 220+ évolue en Mentali en montant de niveau", 0.85, 0.85, 0.85)
  GameTooltip:Show()
end)
clock:SetScript("OnLeave", function() GameTooltip:Hide() end)
local clockAcc = 0
function UI.RefreshClock()
  local night = MON.IsNight()
  clock.text:SetText(MON.ClockHM())
  clock.icon:SetTexture(SPRITE_DIR .. (night and "moon" or "sun"))
  clock:SetShown(_PF_NS.DB.clock ~= false)
end
clock:SetScript("OnUpdate", function(self, e)
  clockAcc = clockAcc + e
  if clockAcc < 1 then return end
  clockAcc = 0
  UI.RefreshClock()
end)
UI.clock = clock

-- ========== Scene de combat ==========
local scene = CreateFrame("Frame", nil, f)
UI.scene = scene
scene:SetSize(500, 250)
scene:SetPoint("TOPLEFT", 10, -30)
scene:SetClipsChildren(true)

local sky = scene:CreateTexture(nil, "BACKGROUND")
sky:SetAllPoints()
sky:SetColorTexture(0.55, 0.76, 0.95, 1)

local ground = scene:CreateTexture(nil, "BACKGROUND", nil, 1)
ground:SetPoint("BOTTOMLEFT")
ground:SetPoint("BOTTOMRIGHT")
ground:SetHeight(125)
ground:SetColorTexture(0.42, 0.70, 0.36, 1)

local horizon = scene:CreateTexture(nil, "BACKGROUND", nil, 2)
horizon:SetPoint("BOTTOMLEFT", ground, "TOPLEFT")
horizon:SetPoint("BOTTOMRIGHT", ground, "TOPRIGHT")
horizon:SetHeight(3)
horizon:SetColorTexture(0.33, 0.58, 0.28, 1)

local enemyPlat = MakeEllipse(scene, "BACKGROUND", 0.30, 0.55, 0.26, 0.9)
enemyPlat:SetSize(170, 42)
enemyPlat:SetPoint("TOPRIGHT", -52, -105)

local playerPlat = MakeEllipse(scene, "BACKGROUND", 0.30, 0.55, 0.26, 0.9)
playerPlat:SetSize(210, 50)
playerPlat:SetPoint("BOTTOMLEFT", 40, 8)

-- ----- Decors pixel art (512x256, partie utile 500x250) -----
local BG_SCENES = { "grass", "forest", "cave", "sea", "sky", "volcano", "night", "ice" }
local BG_BY_TYPE = {
  Water = "sea", Ice = "ice", Fire = "volcano", Ghost = "night", Psychic = "night",
  Rock = "cave", Ground = "cave", Fighting = "cave", Poison = "cave",
  Flying = "sky", Dragon = "sky", Electric = "sky",
  Grass = { "grass", "forest" }, Bug = "forest",
}
local BG_RANDOM = { "grass", "forest", "sky", "sea", "cave" }

local bgTex = scene:CreateTexture(nil, "BACKGROUND", nil, 3)
bgTex:SetAllPoints(scene)
bgTex:SetTexCoord(0, 500 / 512, 0, 250 / 256)
bgTex:Hide()

local function ApplyBackground(key)
  if not USE_BACKGROUNDS then
    bgTex:Hide()
    enemyPlat:Show()
    playerPlat:Show()
    if UI.Gfx then UI.Gfx.OnBackground(key or "grass") end
    return
  end
  key = key or "grass"
  -- filtrage NEAREST pour garder le pixel art net (ignore si non supporte)
  local ok = pcall(function()
    bgTex:SetTexture(SPRITE_DIR .. "bg_" .. key, nil, nil, "NEAREST")
  end)
  if not ok then bgTex:SetTexture(SPRITE_DIR .. "bg_" .. key) end
  bgTex:SetTexCoord(0, 500 / 512, 0, 250 / 256)
  bgTex:Show()
  -- les plateformes sont dessinees dans le decor
  enemyPlat:Hide()
  playerPlat:Hide()
  if UI.Gfx then UI.Gfx.OnBackground(key) end
end

-- Choisit le decor selon les types de l'ennemi (sinon aleatoire)
local function PickBackground(p)
  if p and p.types then
    for i = 1, #p.types do
      local k = BG_BY_TYPE[p.types[i]]
      if type(k) == "table" then return k[math.random(1, #k)] end
      if k then return k end
    end
  end
  return BG_RANDOM[math.random(1, #BG_RANDOM)]
end

-- Cadre propre autour de la scene
local function MakeFrameEdge(point1, point2, w, h, r, g, b)
  local e = scene:CreateTexture(nil, "OVERLAY")
  e:SetColorTexture(r, g, b, 1)
  e:SetPoint(point1)
  e:SetPoint(point2)
  if w then e:SetWidth(w) end
  if h then e:SetHeight(h) end
  return e
end
MakeFrameEdge("TOPLEFT", "TOPRIGHT", nil, 2, 0.05, 0.06, 0.10)
MakeFrameEdge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 2, 0.05, 0.06, 0.10)
MakeFrameEdge("TOPLEFT", "BOTTOMLEFT", 2, nil, 0.05, 0.06, 0.10)
MakeFrameEdge("TOPRIGHT", "BOTTOMRIGHT", 2, nil, 0.05, 0.06, 0.10)

-- Sprites (pastilles de couleur par defaut)
local function MakeSprite(w, h, point, x, y, back)
  local sp = CreateFrame("Frame", nil, scene)
  sp:SetSize(w, h)
  sp.pt, sp.x, sp.y, sp.back = point, x, y, back
  sp:SetPoint(point, scene, point, x, y)
  sp.circle = MakeEllipse(sp, "ARTWORK", 0.6, 0.6, 0.6, 1)
  sp.circle:SetAllPoints()
  sp.img = sp:CreateTexture(nil, "ARTWORK")
  sp.img:SetAllPoints()
  -- animations de sprite (SFX.lua) : l'image est ancree aux pieds pour pouvoir s'ecraser / s'etirer
  sp.sfx = SFX.Attach(sp.img, { frame = sp, rel = sp, relPt = "BOTTOM", x = 0, y = 0, w = w, h = h, side = back and 1 or 0 })
  sp.label = sp:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  sp.label:SetPoint("CENTER")
  sp.label:SetTextColor(1, 1, 1)
  sp.label:SetShadowOffset(1, -1)
  sp.shake = 0
  sp.fading = false
  sp:Hide()
  return sp
end

local enemySprite = MakeSprite(140, 140, "TOPRIGHT", -70, 6, false)
local playerSprite = MakeSprite(128, 128, "BOTTOMLEFT", 71, 20, true)

local function ShowSprite(sp, p)
  sp:SetAlpha(1)
  sp.fading = false
  sp.shake = 0
  sp.blink = 0
  sp.lunge = 0
  sp.shakeAmp = nil
  sp:ClearAllPoints()
  sp:SetPoint(sp.pt, scene, sp.pt, sp.x, sp.y)
  if USE_SPRITES then
    -- v5.2 : planche Noir/Blanc animee, sinon ancien sprite statique
    local bwOk, bwNative = BW.Set(sp.img, BW.IdFromFile(p.file) or p.sp, sp.back, p.shiny)
    if not bwOk then sp.img:SetTexture(SPRITE_DIR .. p.file .. (sp.back and "_back" or "_front")) end
    if p.shiny and not bwNative then
      local c = UI.ShinyTint(p.sp)
      sp.img:SetVertexColor(c[1], c[2], c[3])
    else
      sp.img:SetVertexColor(1, 1, 1)
    end
    sp.img:Show()
    sp.circle:Hide()
    sp.label:Hide()
  else
    local c = TYPE_COLORS[p.types[1]]
    sp.circle:SetColorTexture(c[1], c[2], c[3], 1)
    sp.circle:Show()
    sp.img:Hide()
    sp.label:SetText(p.name)
    sp.label:Show()
  end
  SFX.Bind(sp.sfx, p.sp, p, true, sp.back and 0 or 0.12)
  sp:Show()
  if UI.Gfx then UI.Gfx.OnShow(sp, p) end
end

-- Boites de statut (style Showdown)
local function MakeStatus(w, showNums)
  local s = CreateFrame("Frame", nil, scene, "BackdropTemplate")
  s:SetSize(w, 64)
  s:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
  s:SetBackdropColor(0.96, 0.96, 0.94, 0.96)
  s:SetBackdropBorderColor(0.20, 0.22, 0.28, 1)
  s.showNums = showNums

  s.name = s:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  s.name:SetPoint("TOPLEFT", 8, -5)
  s.name:SetTextColor(0.08, 0.08, 0.10)

  s.lvl = s:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  s.lvl:SetPoint("TOPRIGHT", -8, -6)
  s.lvl:SetTextColor(0.25, 0.25, 0.30)
  s.lvl:SetText("N.50")

  s.badgeRow = MakeBadgeRow(s, 2, 50, 12, 3)
  s.badgeRow:SetPoint("TOPLEFT", 8, -22)

  s.statusTag = MakeTypeBadge(s, 34, 12)
  s.statusTag:SetPoint("TOPLEFT", 118, -22)

  s.hpLabel = s:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  s.hpLabel:SetPoint("BOTTOMLEFT", 8, 22)
  s.hpLabel:SetTextColor(0.85, 0.35, 0.10)
  s.hpLabel:SetText("PV")

  s.BW = w - 46
  s.barBG = s:CreateTexture(nil, "ARTWORK")
  s.barBG:SetPoint("BOTTOMLEFT", 30, 22)
  s.barBG:SetSize(s.BW, 9)
  s.barBG:SetColorTexture(0.12, 0.12, 0.16, 1)

  s.fill = s:CreateTexture(nil, "OVERLAY")
  s.fill:SetPoint("BOTTOMLEFT", s.barBG, "BOTTOMLEFT", 1, 1)
  s.fill:SetHeight(7)
  s.fill:SetColorTexture(0.2, 0.8, 0.3, 1)

  s.txt = s:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  s.txt:SetPoint("BOTTOMRIGHT", -8, 6)
  s.txt:SetTextColor(0.15, 0.15, 0.2)

  -- barre d'XP (ton Pokemon)
  if showNums then
    s.xpBG = s:CreateTexture(nil, "ARTWORK")
    s.xpBG:SetPoint("BOTTOMLEFT", 30, 16)
    s.xpBG:SetSize(s.BW, 3)
    s.xpBG:SetColorTexture(0.12, 0.12, 0.16, 1)
    s.xp = s:CreateTexture(nil, "OVERLAY")
    s.xp:SetPoint("LEFT", s.xpBG, "LEFT", 0, 0)
    s.xp:SetHeight(3)
    s.xp:SetColorTexture(0.25, 0.55, 0.95, 1)
  end

  -- Pastilles d'equipe (cachees en 1v1)
  s.pipRow = CreateFrame("Frame", nil, s)
  s.pipRow:SetSize(90, 10)
  s.pipRow:SetPoint("BOTTOMLEFT", 8, 5)
  s.pips = {}
  for i = 1, 6 do
    local pip = MakeEllipse(s.pipRow, "OVERLAY", 0.35, 0.35, 0.38, 1)
    pip:SetSize(8, 8)
    pip:SetPoint("LEFT", (i - 1) * 13, 0)
    s.pips[i] = pip
  end
  s.pipRow:Hide()

  -- v6.1 : jauge de bonheur (cote joueur seulement), entre les pastilles d'equipe et les PV chiffres
  if showNums and UI.MakeHappyGauge then
    s.happy = UI.MakeHappyGauge(s, 44, 4, false)
    s.happy:SetPoint("BOTTOMLEFT", s, "BOTTOMLEFT", 92, 5)
    s.happy:Hide()
  end

  -- v5.4 : prochaine evolution, petite ligne juste au-dessus de la boite (donc au-dessus du nom)
  s.evoTag = CreateFrame("Frame", nil, s, "BackdropTemplate")
  if showNums then
    -- v6.1 : boite du joueur (a droite) : la ligne s'aligne a droite pour ne pas sortir de la fenetre (Evoli a 5 evolutions)
    s.evoTag:SetPoint("BOTTOMRIGHT", s, "TOPRIGHT", 0, 2)
  else
    s.evoTag:SetPoint("BOTTOMLEFT", s, "TOPLEFT", 0, 2)
  end
  s.evoTag:SetHeight(15)
  s.evoTag:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
  s.evoTag:SetBackdropColor(0.05, 0.06, 0.09, 0.72)
  s.evoTag:SetBackdropBorderColor(0.45, 0.48, 0.58, 0.8)
  s.evoText = s.evoTag:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  s.evoText:SetPoint("LEFT", s.evoTag, "LEFT", 5, 0)
  s.evoText:SetTextColor(0.80, 0.90, 1.0)
  s.evoTag:Hide()

  s.shown, s.target, s.maxhp = 1, 1, 1

  function s:Refresh()
    local frac = self.shown
    self.fill:SetWidth(math.max(0.01, (self.BW - 2) * frac))
    if frac > 0.5 then
      self.fill:SetColorTexture(0.20, 0.80, 0.30, 1)
    elseif frac > 0.2 then
      self.fill:SetColorTexture(0.95, 0.80, 0.10, 1)
    else
      self.fill:SetColorTexture(0.90, 0.20, 0.20, 1)
    end
    if self.showNums then
      self.txt:SetText(math.floor(frac * self.maxhp + 0.5) .. "/" .. self.maxhp)
    else
      self.txt:SetText(math.floor(frac * 100 + 0.5) .. "%")
    end
  end

  function s:RefreshStatus()
    local p = self.poke
    local info = p and p.status and STATUS_INFO[p.status]
    if info then
      self.statusTag.bg:SetColorTexture(info.color[1], info.color[2], info.color[3], 1)
      self.statusTag.label:SetText(info.tag)
      self.statusTag:Show()
    else
      self.statusTag:Hide()
    end
  end

  function s:SetPoke(p)
    self.poke = p
    self.name:SetText(p.name)
    if #p.name > 11 then self.name:SetFontObject("GameFontNormalSmall") else self.name:SetFontObject("GameFontNormal") end
    if p.shiny then self.name:SetTextColor(0.72, 0.45, 0.02) else self.name:SetTextColor(0.08, 0.08, 0.10) end
    self.lvl:SetText("N." .. (p.level or 50))
    if self.xp then
      local frac, m = 0, p.mon
      if m then
        local gr = MON.Species(m.sp).gr
        local a, b = MON.ExpFor(gr, m.lvl), MON.ExpFor(gr, m.lvl + 1)
        if m.lvl >= 100 then frac = 1 elseif b > a then frac = (m.xp - a) / (b - a) end
      end
      self.xp:SetWidth(math.max(0.01, self.BW * math.min(1, math.max(0, frac))))
      self.xpBG:SetShown(m ~= nil)
      self.xp:SetShown(m ~= nil)
    end
    self.maxhp = p.maxhp
    local frac = 0
    if p.maxhp > 0 then frac = p.hp / p.maxhp end
    self.shown, self.target = frac, frac
    self.badgeRow:SetTypesFrom(p)
    self:RefreshStatus()
    self:Refresh()
    self:RefreshEvo()
    if self.happy then UI.SetHappyGauge(self.happy, p.mon) end
  end

  -- v5.4 : ligne "→ Evolution (condition)"
  function s:RefreshEvo()
    local p = self.poke
    local tag = self.evoTag
    if not p or (_PF_NS.DB and _PF_NS.DB.evoInfo == false) then tag:Hide() return end
    local txt, ready
    if p.side == "enemy" and not p.dexKnown then
      -- adversaire jamais vu : pas de spoiler
      local ev = MON.NextEvoInfo(p.sp, nil)
      if not ev then tag:Hide() return end
      txt = "→ ???"
    else
      txt, ready = MON.NextEvoInfo(p.sp, p.mon or p)
    end
    if not txt then tag:Hide() return end
    if ready then txt = txt .. " |cffffd100prêt !|r" end
    self.evoText:SetText(txt)
    if ready then self.evoText:SetTextColor(1.0, 0.84, 0.25) else self.evoText:SetTextColor(0.80, 0.90, 1.0) end
    local plain = txt:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    local n = 0
    for i = 1, #plain do
      local c = plain:byte(i)
      if c < 128 or c >= 194 then n = n + 1 end
    end
    local w = n * 5.6 + 12
    if self.evoText.GetStringWidth then
      local ok, sw = pcall(self.evoText.GetStringWidth, self.evoText)
      if ok and sw and sw > 4 then w = sw + 12 end
    end
    tag:SetWidth(math.max(30, math.min(w, self.xp and 470 or 320)))   -- v6.1 : cote joueur, ligne alignee a droite, jusqu'a 470 px
    tag:Show()
  end

  function s:SetTarget(hp, maxhp)
    self.target = hp / maxhp
  end

  function s:SetTeam(team, activeIndex)
    if not team then
      self.pipRow:Hide()
      return
    end
    self.pipRow:Show()
    for i = 1, 6 do
      local p = team[i]
      if not p or p.hp <= 0 then
        self.pips[i]:SetColorTexture(0.40, 0.18, 0.18, 1)
      elseif i == activeIndex then
        self.pips[i]:SetColorTexture(0.95, 0.80, 0.15, 1)
      else
        self.pips[i]:SetColorTexture(0.25, 0.80, 0.35, 1)
      end
    end
  end

  s:Hide()
  return s
end

local enemyBox = MakeStatus(200, false)
enemyBox:SetPoint("TOPLEFT", 14, -32)
local playerBox = MakeStatus(215, true)
playerBox:SetPoint("BOTTOMRIGHT", -14, 14)

-- ========== Animations d'attaque (FX.lua + Sprites\\fx_atlasN.tga) ==========
-- Une texture superposee par element visible, placee et decoupee (SetTexCoord) a chaque image.
local animOn = true
local FX_DIR = SPRITE_DIR .. "fx_atlas"
local fxFrame = CreateFrame("Frame", nil, scene)
fxFrame:SetAllPoints(scene)
fxFrame:SetFrameLevel(enemySprite:GetFrameLevel() + 2)
-- V8 : references pour le moteur graphique (Gfx.lua) : aucune nouvelle locale ici (limite des 200 locales)
UI.gfxRefs = { enemySprite = enemySprite, playerSprite = playerSprite, enemyBox = enemyBox, playerBox = playerBox,
  bgTex = bgTex, sky = sky, ground = ground, fxFrame = fxFrame }
local fxActive, fxPool, fxBuf, fxShown = {}, {}, {}, 0

local function FXAvailable()
  return USE_ANIMS and animOn and type(_PF_NS.FX) == "table" and _PF_NS.FX.Eval ~= nil
end

-- centre d'un sprite dans la scene (origine en haut a gauche, y vers le bas)
local function SpriteCenter(sp)
  local w, h = sp:GetWidth(), sp:GetHeight()
  if sp.pt == "TOPRIGHT" then
    return { x = 500 + sp.x - w / 2, y = -sp.y + h / 2 + 8 }
  end
  return { x = sp.x + w / 2, y = 250 - sp.y - h / 2 + 4 }
end

local function FXClear()
  for i = #fxActive, 1, -1 do fxActive[i] = nil end
  for k = 1, fxShown do fxPool[k]:Hide() end
  fxShown = 0
end

-- lance une animation ; renvoie l'animation (ou nil si coupee)
local function FXPlay(anim, attSprite, defSprite)
  if not FXAvailable() or not anim then return nil end
  table.insert(fxActive, {
    anim = anim, t = 0, len = _PF_NS.FX.Duration(anim), session = session,
    a = SpriteCenter(attSprite), d = SpriteCenter(defSprite),
  })
  return anim
end

-- animation d'une attaque : renvoie le delai avant les degats (0,6 s si animations coupees)
local function PlayMoveFX(move, attSprite, defSprite)
  local anim = FXAvailable() and _PF_NS.FX.ForMove(move) or nil
  do   -- bond du sprite lanceur (SFX.lua) : independant des animations d'attaque
    local a, d = SpriteCenter(attSprite), SpriteCenter(defSprite)
    SFX.Attack(attSprite.sfx, (d.x >= a.x) and 1 or -1, anim and anim.lunge, attSprite == defSprite)
  end
  if not anim then return 0.6, nil end
  FXPlay(anim, attSprite, defSprite)
  if anim.lunge then
    local a, d = SpriteCenter(attSprite), SpriteCenter(defSprite)
    attSprite.lunge = 0.3
    attSprite.lungeX = (d.x > a.x) and 1 or -1
    attSprite.lungeY = (d.y < a.y) and 0.5 or -0.5
  end
  local hit = anim.hit or 0.6
  if hit < 0.35 then hit = 0.35 elseif hit > 1.1 then hit = 1.1 end
  return hit, anim
end

local function SpriteOf(p)
  if p and p.side == "enemy" then return enemySprite end
  return playerSprite
end

-- animation de statut (poison, sommeil, brulure, paralysie) sur le Pokemon p
local function PlayStatusFX(p, st)
  if not FXAvailable() or not st then return end
  local key = _PF_NS.FX.byStatus and _PF_NS.FX.byStatus[st]
  local anim = key and _PF_NS.FX.anims[key]
  if anim then
    local sp = SpriteOf(p)
    FXPlay(anim, sp, sp)
  end
end

local function FXSetTexture(tex, path)
  local ok = pcall(function() tex:SetTexture(path, nil, nil, "NEAREST") end)
  if not ok then tex:SetTexture(path) end
end

local function FXUpdate(elapsed)
  local used = 0
  local i = 1
  while i <= #fxActive do
    local inst = fxActive[i]
    inst.t = inst.t + elapsed
    if inst.session ~= session or inst.t >= inst.len then
      table.remove(fxActive, i)
    else
      local list, n = _PF_NS.FX.Eval(inst.anim, inst.t, inst.a, inst.d, fxBuf)
      for k = 1, n do
        local o = list[k]
        local fr = o.frame
        used = used + 1
        local tex = fxPool[used]
        if not tex then
          tex = fxFrame:CreateTexture(nil, "OVERLAY")
          fxPool[used] = tex
        end
        if tex.atlas ~= fr[1] then
          FXSetTexture(tex, FX_DIR .. fr[1])
          tex.atlas = fr[1]
        end
        if o.flip then
          tex:SetTexCoord(fr[3], fr[2], fr[4], fr[5])
        else
          tex:SetTexCoord(fr[2], fr[3], fr[4], fr[5])
        end
        tex:ClearAllPoints()
        tex:SetPoint("CENTER", scene, "TOPLEFT", o.x, -o.y)
        tex:SetSize(math.max(1, o.w), math.max(1, o.h))
        if o.tint then
          tex:SetVertexColor(o.tint[1], o.tint[2], o.tint[3])
        else
          tex:SetVertexColor(1, 1, 1)
        end
        tex:SetAlpha(o.alpha)
        tex:Show()
      end
      i = i + 1
    end
  end
  for k = used + 1, fxShown do fxPool[k]:Hide() end
  fxShown = used
end

-- ========== Journal de combat ==========
local logBox = CreateFrame("Frame", nil, f, "BackdropTemplate")
logBox:SetSize(500, 66)
logBox:SetPoint("TOPLEFT", 10, -285)
logBox:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
logBox:SetBackdropColor(0.03, 0.03, 0.05, 0.95)
logBox:SetBackdropBorderColor(0.30, 0.33, 0.42, 1)

local logText = logBox:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
logText:SetPoint("TOPLEFT", 8, -6)
logText:SetSize(484, 54)
logText:SetJustifyH("LEFT")
logText:SetJustifyV("TOP")

local function Log(text)
  table.insert(lines, text)
  while #lines > 4 do
    table.remove(lines, 1)
  end
  logText:SetText(table.concat(lines, "\n"))
end

-- ========== Boutons ==========
local startBtn = MakeFlatButton(f, 300, 72, 0.20, 0.55, 0.30)
startBtn:SetPoint("TOPLEFT", 10, -358)
startBtn.text:SetFontObject("GameFontNormalLarge")
startBtn.text:SetText("Start")

local closeBtn = MakeFlatButton(f, 190, 72, 0.50, 0.22, 0.22)
closeBtn:SetPoint("TOPLEFT", 320, -358)
closeBtn.text:SetFontObject("GameFontNormalLarge")
closeBtn.text:SetText("Fermer")

local xBtn = MakeFlatButton(f, 20, 20, 0.60, 0.20, 0.20)
xBtn:SetPoint("TOPRIGHT", -8, -6)
xBtn.text:SetText("x")

-- Bouton relancer (icone a gauche du x) : nouveau combat aleatoire 1v1
local restartBtn = MakeFlatButton(f, 20, 20, 0.20, 0.45, 0.65)
restartBtn:SetPoint("RIGHT", xBtn, "LEFT", -4, 0)
restartBtn.icon = restartBtn:CreateTexture(nil, "OVERLAY")
restartBtn.icon:SetPoint("TOPLEFT", 2, -2)
restartBtn.icon:SetPoint("BOTTOMRIGHT", -2, 2)
restartBtn.icon:SetTexture("Interface\\Buttons\\UI-RefreshButton")
restartBtn:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
  GameTooltip:SetText("Combat contre un Pokémon sauvage (selon la zone)")
  GameTooltip:Show()
end)
restartBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- Bouton combat a 6 (a gauche du bouton relance)
local sixBtn = MakeFlatButton(f, 20, 20, 0.45, 0.28, 0.62)
sixBtn:SetPoint("RIGHT", restartBtn, "LEFT", -4, 0)
sixBtn.text:SetFontObject("GameFontNormalSmall")
sixBtn.text:SetText("6")
sixBtn:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
  GameTooltip:SetText("Combat de dresseur (équipe contre équipe)")
  GameTooltip:Show()
end)
sixBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- Bouton musique (a gauche du bouton 6) : active / coupe la musique
musicBtn = MakeFlatButton(f, 20, 20, 0.20, 0.55, 0.40)
musicBtn:SetPoint("RIGHT", sixBtn, "LEFT", -4, 0)
musicBtn.icon = musicBtn:CreateTexture(nil, "OVERLAY")
musicBtn.icon:SetPoint("TOPLEFT", 2, -2)
musicBtn.icon:SetPoint("BOTTOMRIGHT", -2, 2)
musicBtn:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
  GameTooltip:SetText(musicOn and "Musique : activée (cliquer pour couper)" or "Musique : coupée (cliquer pour activer)")
  GameTooltip:Show()
end)
musicBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
musicBtn:SetScript("OnClick", function(self)
  MusicToggle()
  GameTooltip:Hide()
end)
if not USE_MUSIC then musicBtn:Hide() end
MusicRefreshButton()

-- Bouton FX (a gauche du bouton musique) : active / coupe les animations d'attaque
local animBtn = MakeFlatButton(f, 20, 20, 0.55, 0.40, 0.15)
animBtn:SetPoint("RIGHT", musicBtn, "LEFT", -4, 0)
animBtn.text:SetFontObject("GameFontNormalSmall")
animBtn.text:SetText("FX")
local function AnimRefreshButton()
  if animOn then animBtn:SetColor(0.70, 0.45, 0.12) else animBtn:SetColor(0.35, 0.35, 0.40) end
end
local function AnimToggle()
  animOn = not animOn
  _PF_NS.DB = _PF_NS.DB or {}
  _PF_NS.DB.animOn = animOn
  if not animOn then FXClear() end
  AnimRefreshButton()
end
animBtn:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
  GameTooltip:SetText(animOn and "Animations d'attaque : activées (cliquer pour couper)" or "Animations d'attaque : coupées (cliquer pour activer)")
  GameTooltip:Show()
end)
animBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
animBtn:SetScript("OnClick", function()
  AnimToggle()
  GameTooltip:Hide()
end)
if not USE_ANIMS then animBtn:Hide() end
AnimRefreshButton()

-- Bouton vitesse d'animation (x1 / x2 / x4) et mode compact
local speedBtn = MakeFlatButton(f, 24, 20, 0.25, 0.42, 0.50)
speedBtn:SetPoint("RIGHT", animBtn, "LEFT", -4, 0)
speedBtn.text:SetFontObject("GameFontNormalSmall")
speedBtn.text:SetText("x1")
speedBtn:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
  GameTooltip:SetText("Vitesse des animations de combat (x1, x2, x4)")
  GameTooltip:Show()
end)
speedBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
local compactBtn = MakeFlatButton(f, 20, 20, 0.30, 0.32, 0.40)
compactBtn:SetPoint("RIGHT", speedBtn, "LEFT", -4, 0)
compactBtn.text:SetFontObject("GameFontNormalSmall")
compactBtn.text:SetText("C")
compactBtn:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
  GameTooltip:SetText("Mode compact (fenêtre réduite, pour les files d'attente)")
  GameTooltip:Show()
end)
compactBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
UI.MakeFlatButton, UI.MakeBadgeRow, UI.MakeEllipse = MakeFlatButton, MakeBadgeRow, MakeEllipse

-- Attaques (2 x 2) + colonne d'actions : Pokemon / Sac / Fuite
local moveBtns = {}
for i = 1, 4 do
  local b = MakeFlatButton(f, 190, 34, 0.5, 0.5, 0.5)
  local col = (i - 1) % 2
  local row = math.floor((i - 1) / 2)
  b:SetPoint("TOPLEFT", 10 + col * 196, -358 - row * 38)
  b.text:ClearAllPoints()
  b.text:SetPoint("TOP", 0, -5)
  b.sub = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  b.sub:SetPoint("BOTTOM", -6, 4)
  b.sub:SetTextColor(1, 1, 1, 0.9)
  b.sub:SetShadowOffset(1, -1)
  b.eff = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  b.eff:SetPoint("TOPRIGHT", -5, -4)
  b.eff:SetShadowOffset(1, -1)
  b.eff:SetText("")
  b.eff:Hide()
  b:Hide()
  moveBtns[i] = b
end
local function MakeActBtn(label, idx, r, g, bl)
  local btn = MakeFlatButton(f, 108, 22, r, g, bl)
  btn:SetPoint("TOPLEFT", 402, -358 - (idx - 1) * 25)
  btn.text:SetFontObject("GameFontNormalSmall")
  btn.text:SetText(label)
  btn:Hide()
  return btn
end
local switchBtn = MakeActBtn("Pokémon", 1, 0.28, 0.38, 0.58)
local bagBtn = MakeActBtn("Sac", 2, 0.55, 0.40, 0.15)
local runBtn = MakeActBtn("Fuite", 3, 0.45, 0.22, 0.22)

-- Panneau de choix / changement de Pokemon
local switchPanel = CreateFrame("Frame", nil, f, "BackdropTemplate")
switchPanel:SetSize(300, 354)
switchPanel:SetPoint("CENTER", f, "CENTER", 0, -8)
switchPanel:SetFrameStrata("DIALOG")
switchPanel:SetFrameLevel(f:GetFrameLevel() + 30)
switchPanel:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2 })
switchPanel:SetBackdropColor(0.08, 0.09, 0.12, 0.98)
switchPanel:SetBackdropBorderColor(0.40, 0.42, 0.52, 1)
switchPanel:EnableMouse(true)
switchPanel.forced = false
switchPanel.title = switchPanel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
switchPanel.title:SetPoint("TOP", 0, -10)
switchPanel.title:SetTextColor(0.95, 0.95, 0.90)
switchPanel.title:SetText("Changer de Pokémon")
switchPanel.slots = {}
for i = 1, 6 do
  local b = MakeFlatButton(switchPanel, 272, 40, 0.20, 0.45, 0.30)
  b:SetPoint("TOP", 0, -32 - (i - 1) * 44)
  b.text:ClearAllPoints()
  b.text:SetPoint("LEFT", 10, 7)
  b.sub = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  b.sub:SetPoint("RIGHT", -10, 0)
  b.sub:SetTextColor(1, 1, 1, 0.9)
  b.sub:SetShadowOffset(1, -1)
  b.badgeRow = MakeBadgeRow(b, 2, 48, 11, 3)
  b.badgeRow:SetPoint("BOTTOMLEFT", 10, 4)
  b.slot = i
  switchPanel.slots[i] = b
end
local switchCancel = MakeFlatButton(switchPanel, 160, 28, 0.40, 0.22, 0.22)
switchCancel:SetPoint("BOTTOM", 0, 10)
switchCancel.text:SetText("Annuler")
switchPanel.cancel = switchCancel
switchPanel:Hide()

-- ========== Menu principal (ecran d'accueil pixel art) ==========
-- menu_bg.tga 512x512 (zone utile 500x400), menu_logo.tga 512x128 (zone 288x72), menu_cursor.tga 16x16
local menu = CreateFrame("Frame", nil, f)
menu:SetSize(500, 400)
menu:SetPoint("TOPLEFT", 10, -30)
menu:SetFrameLevel(f:GetFrameLevel() + 20)
menu:Hide()

local function MenuTex(tex, name)
  local ok = pcall(function() tex:SetTexture(SPRITE_DIR .. name, nil, nil, "NEAREST") end)
  if not ok then tex:SetTexture(SPRITE_DIR .. name) end
end

menu.bg = menu:CreateTexture(nil, "BACKGROUND")
menu.bg:SetAllPoints(menu)
MenuTex(menu.bg, "menu_bg")
menu.bg:SetTexCoord(0, 500 / 512, 0, 400 / 512)

menu.back = menu:CreateTexture(nil, "ARTWORK", nil, 1)
menu.back:SetSize(128, 128)
menu.back:SetPoint("TOPLEFT", 30, -96)
menu.front = menu:CreateTexture(nil, "ARTWORK", nil, 1)
menu.front:SetSize(128, 128)
menu.front:SetPoint("TOPLEFT", 340, -84)

menu.logo = menu:CreateTexture(nil, "ARTWORK", nil, 3)
menu.logo:SetSize(288, 72)
menu.logo:SetPoint("TOP", 0, -6)
MenuTex(menu.logo, "menu_logo")
menu.logo:SetTexCoord(0, 288 / 512, 0, 72 / 128)

menu.cursor = menu:CreateTexture(nil, "OVERLAY")
menu.cursor:SetSize(16, 16)
MenuTex(menu.cursor, "menu_cursor")

-- trois options (zones cliquables ; le texte est dans menu_bg)
local MENU_ROWS = { 288, 322, 356 }
menu.opts = {}
local function PlaceCursor(i)
  menu.cursor:ClearAllPoints()
  menu.cursor:SetPoint("TOPLEFT", menu, "TOPLEFT", 30, -(MENU_ROWS[i] + 8))
  menu.cursor:Show()
end
for i = 1, 3 do
  local b = CreateFrame("Button", nil, menu)
  b:SetSize(472, 32)
  b:SetPoint("TOPLEFT", 14, -MENU_ROWS[i])
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(1.0, 0.85, 0.20, 0.30)
  b:SetScript("OnEnter", function() PlaceCursor(i) end)
  menu.opts[i] = b
end
PlaceCursor(1)

-- informations dynamiques du menu (argent, badges, zone)
menu.info = menu:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
menu.info:SetPoint("TOPRIGHT", menu, "TOPLEFT", 478, -272)
menu.info:SetTextColor(0.25, 0.25, 0.38)
menu.sub = {}
for i = 1, 2 do
  local s = menu:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  s:SetPoint("RIGHT", menu, "TOPLEFT", 478, -(MENU_ROWS[i] + 17))
  s:SetTextColor(0.40, 0.40, 0.52)
  menu.sub[i] = s
end

do
-- v6.2 : version du menu dessinee par code (elle etait gravee « V5.0 » dans menu_bg.tga).
-- Police pixel 5x7 du decor, echelle 2, gris #9c9cb0, alignee a droite au meme endroit que l'ancien « V5.0 ».
-- Chaque suite de pixels horizontale = une texture ; le texte vient de MON.VERSION.
local FONT={
['A']=".###.|#...#|#...#|#####|#...#|#...#|#...#",['B']="####.|#...#|#...#|####.|#...#|#...#|####.",
['C']=".###.|#...#|#....|#....|#....|#...#|.###.",['D']="####.|#...#|#...#|#...#|#...#|#...#|####.",
['E']="#####|#....|#....|####.|#....|#....|#####",['F']="#####|#....|#....|####.|#....|#....|#....",
['G']=".###.|#...#|#....|#.###|#...#|#...#|.####",['H']="#...#|#...#|#...#|#####|#...#|#...#|#...#",
['I']="###|.#.|.#.|.#.|.#.|.#.|###",['J']="..###|...#.|...#.|...#.|#..#.|#..#.|.##..",
['K']="#...#|#..#.|#.#..|##...|#.#..|#..#.|#...#",['L']="#....|#....|#....|#....|#....|#....|#####",
['M']="#...#|##.##|#.#.#|#.#.#|#...#|#...#|#...#",['N']="#...#|##..#|#.#.#|#..##|#...#|#...#|#...#",
['O']=".###.|#...#|#...#|#...#|#...#|#...#|.###.",['P']="####.|#...#|#...#|####.|#....|#....|#....",
['Q']=".###.|#...#|#...#|#...#|#.#.#|#..#.|.##.#",['R']="####.|#...#|#...#|####.|#.#..|#..#.|#...#",
['S']=".####|#....|#....|.###.|....#|....#|####.",['T']="#####|..#..|..#..|..#..|..#..|..#..|..#..",
['U']="#...#|#...#|#...#|#...#|#...#|#...#|.###.",['V']="#...#|#...#|#...#|#...#|#...#|.#.#.|..#..",
['W']="#...#|#...#|#...#|#.#.#|#.#.#|##.##|#...#",['X']="#...#|#...#|.#.#.|..#..|.#.#.|#...#|#...#",
['Y']="#...#|#...#|.#.#.|..#..|..#..|..#..|..#..",['Z']="#####|....#|...#.|..#..|.#...|#....|#####",
['0']=".###.|#...#|#..##|#.#.#|##..#|#...#|.###.",['1']="..#..|.##..|..#..|..#..|..#..|..#..|.###.",
['2']=".###.|#...#|....#|...#.|..#..|.#...|#####",['3']="####.|....#|....#|.###.|....#|....#|####.",
['4']="...#.|..##.|.#.#.|#..#.|#####|...#.|...#.",['5']="#####|#....|####.|....#|....#|#...#|.###.",
['6']=".###.|#....|#....|####.|#...#|#...#|.###.",['7']="#####|....#|...#.|..#..|.#...|.#...|.#...",
['8']=".###.|#...#|#...#|.###.|#...#|#...#|.###.",['9']=".###.|#...#|#...#|.####|....#|....#|.###.",
[' ']="..|..|..|..|..|..|..",['.']="..|..|..|..|..|##|##",['-']="...|...|...|###|...|...|...",
['\'']="#|#|.|.|.|.|.",['!']="#|#|#|#|#|.|#",['(']=".#|#.|#.|#.|#.|#.|.#",[')']="#.|.#|.#|.#|.#|.#|#.",['/']="....#|...#.|...#.|..#..|.#...|.#...|#....",
[':']="..|##|##|..|##|##|..",
}
local PIX_S, PIX_RIGHT, PIX_TOP = 2, 482, 372
local pixPool, pixUsed = {}, 0
local function PixTex()
  pixUsed = pixUsed + 1
  local t = pixPool[pixUsed]
  if not t then
    t = menu:CreateTexture(nil, "OVERLAY")
    t:SetColorTexture(156 / 255, 156 / 255, 176 / 255, 1)
    pixPool[pixUsed] = t
  end
  t:Show()
  return t
end
local function PixGlyph(ch)
  if ch == "É" then ch = "E" end
  local g = FONT[ch] or FONT["-"]
  local rows = {}
  for r in string.gmatch(g, "[^|]+") do rows[#rows + 1] = r end
  return rows
end
-- V8 : correction : la fonction etait vide (« end » juste apres l'en-tete) ; son corps ne tournait qu'une fois au chargement
function UI.DrawMenuVersion()
  local txt = "V" .. tostring(MON.VERSION or "?")
  txt = string.upper(txt)
  for i = 1, pixUsed do pixPool[i]:Hide() end
  pixUsed = 0
  local glyphs, w = {}, 0
  for i = 1, #txt do
    local rows = PixGlyph(txt:sub(i, i))
    glyphs[i] = rows
    w = w + (#rows[1] + 1) * PIX_S
  end
  w = w - PIX_S
  local x0 = PIX_RIGHT - w
  local cx = x0
  for i = 1, #glyphs do
    local rows = glyphs[i]
    for ry = 1, #rows do
      local row = rows[ry]
      local rx = 1
      while rx <= #row do
        if row:sub(rx, rx) == "#" then
          local re = rx
          while re < #row and row:sub(re + 1, re + 1) == "#" do re = re + 1 end
          local t = PixTex()
          t:ClearAllPoints()
          t:SetSize((re - rx + 1) * PIX_S, PIX_S)
          t:SetPoint("TOPLEFT", menu, "TOPLEFT", cx + (rx - 1) * PIX_S, -(PIX_TOP + (ry - 1) * PIX_S))
          rx = re + 1
        else
          rx = rx + 1
        end
      end
    end
    cx = cx + (#rows[1] + 1) * PIX_S
  end
  menu.versionText = txt
end
end
UI.DrawMenuVersion()

-- barre de navigation (menu) : Pokedex, PC, Sac, Boutique, Arenes, Defi
local navBar = CreateFrame("Frame", nil, f)
navBar:SetSize(492, 24)
navBar:SetPoint("TOPLEFT", 14, -254)
navBar:SetFrameLevel(f:GetFrameLevel() + 25)
navBar.btns = {}
local NAV = { { "Pokédex", "dex" }, { "PC / Équipe", "pc" }, { "Sac", "sac" }, { "Boutique", "boutique" }, { "Arènes", "arenes" }, { "Défi PvP", "defi" } }
for i, e in ipairs(NAV) do
  local b = MakeFlatButton(navBar, 78, 22, 0.16, 0.30, 0.55)
  b:SetPoint("LEFT", (i - 1) * 82, 0)
  b.text:SetFontObject("GameFontNormalSmall")
  b.text:SetText(e[1])
  b.key = e[2]
  b:SetScript("OnClick", function() if UI.OpenPanel then UI.OpenPanel(e[2]) end end)
  navBar.btns[i] = b
end
navBar:Hide()
UI.navBar = navBar

function UI.RefreshMenu()
  if not MON.P then return end
  local s, c = MON.DexCount()
  menu.info:SetText(MON.P.money .. " P$  ·  Badges " .. MON.BadgeCount() .. " Kanto + " .. MON.BadgeCountH() .. " Hoenn  ·  " .. c .. "/" .. #POKEMON)
  local zone = MON.ZoneFor(GetZoneText and GetZoneText() or "")
  menu.sub[1]:SetText(zone.label)
  menu.sub[2]:SetText("Équipe : " .. #MON.P.team)
end


-- Pokemon en vedette (au hasard a chaque ouverture)
local function MenuShow()
  local a = POKEMON[math.random(1, #POKEMON)]
  local b = POKEMON[math.random(1, #POKEMON)]
  if USE_SPRITES then
    if not BW.Set(menu.front, BW.IdFromFile(a.file), false, false, { w = 128, h = 128 }) then
      menu.front:SetTexture(SPRITE_DIR .. a.file .. "_front")
    end
    if not BW.Set(menu.back, BW.IdFromFile(b.file), true, false, { w = 128, h = 128 }) then
      menu.back:SetTexture(SPRITE_DIR .. b.file .. "_back")
    end
    menu.front:Show()
    menu.back:Show()
  else
    menu.front:Hide()
    menu.back:Hide()
  end
  PlaceCursor(1)
  menu:Show()
end

-- ========== Modes d'affichage ==========
local actBtns = { switchBtn, bagBtn, runBtn }
function SetMode(mode)
  switchPanel:Hide()
  menu:Hide()
  if UI.HideOverlays then UI.HideOverlays() end
  if mode == "battle" then
    MusicSet(state.mode6 and "battle6" or "battle")
  elseif mode == "intro" then
    MusicSet("menu")
  end
  if mode == "battle" then
    startBtn:Hide()
    closeBtn:Hide()
    navBar:Hide()
    for i = 1, 4 do moveBtns[i]:Show() end
    for i = 1, 3 do actBtns[i]:Show() end
    enemyBox:Show()
    playerBox:Show()
  else
    for i = 1, 4 do moveBtns[i]:Hide() end
    for i = 1, 3 do actBtns[i]:Hide() end
    startBtn:Show()
    closeBtn:Show()
    if mode == "intro" then
      enemyBox:Hide()
      playerBox:Hide()
      enemySprite:Hide()
      playerSprite:Hide()
      startBtn.text:SetText("Start")
      closeBtn.text:SetText("Fermer")
      navBar:Show()
      if UI.RefreshMenu then UI.RefreshMenu() end
      if USE_MENU_ART then
        startBtn:Hide()
        closeBtn:Hide()
        MenuShow()
      end
    else
      navBar:Hide()
      local k = battle and battle.kind
      startBtn.text:SetText((k == "wild" or k == "trainer") and "Rejouer" or "Continuer")
      closeBtn.text:SetText("Menu")
    end
  end
end

-- ========== Logique de combat (gen. 1) ==========
-- Etages de stats gen. 1 (-6 .. +6)
local STAGE = { [-6] = 0.25, [-5] = 0.28, [-4] = 0.33, [-3] = 0.40, [-2] = 0.50, [-1] = 0.66, [0] = 1,
  [1] = 1.5, [2] = 2, [3] = 2.5, [4] = 3, [5] = 3.5, [6] = 4 }
local STAT_FR = { atk = "l'Attaque", def = "la Défense", spe = "la Vitesse", spc = "le Spécial", acc = "la Précision", eva = "l'Esquive" }

local function NewStages() return { atk = 0, def = 0, spe = 0, spc = 0, acc = 0, eva = 0 } end

-- src : Pokemon sauvegarde (owned = true, PV et PP partages), genere (sauvage / dresseur) ou recu en PvP
local function MakeBattler(src, side, owned)
  local info = MON.Info(src.sp)
  local st = src.stats or MON.Stats(src)
  local maxhp = src.maxhp or st.hp
  local b = {
    sp = src.sp, file = info.file, name = info.name, types = info.types, level = src.lvl,
    maxhp = maxhp, hp = math.min(src.hp or maxhp, maxhp),
    stats = { atk = st.atk, def = st.def, spe = st.spe, spc = st.spc },
    moveIds = src.moves, pp = src.pp, status = src.st, sleepTurns = src.slp or 0,
    shiny = src.shiny, side = side, mon = owned and src or nil, src = src,
    stages = NewStages(), cnf = 0,
  }
  if not b.pp then
    b.pp = {}
    for i = 1, #b.moveIds do b.pp[i] = MOVES[b.moveIds[i]].pp end
  end
  if b.status == "slp" and b.sleepTurns <= 0 then b.sleepTurns = 1 end
  -- v5.4 : espece deja vue dans le Pokedex avant ce combat ? (sinon la ligne d'evolution affiche "→ ???" pour l'adversaire)
  b.dexKnown = (MON.P and MON.P.dex and MON.P.dex.seen[b.sp]) and true or false
  return b
end

-- remet a zero les effets temporaires (changement / fin de combat), annule Morphing
local function ResetVolatile(b)
  if not b then return end
  b.stages = NewStages()
  b.cnf, b.seed, b.flinch, b.recharge, b.reflect, b.lscreen = 0, nil, nil, nil, nil, nil
  b.acts, b.hitTurn = 0, nil          -- V8 : Bluff (premiere action) et Mitra-Poing (touche ce tour-ci)
  if b.orig then
    b.types, b.stats, b.moveIds, b.pp, b.file = b.orig.types, b.orig.stats, b.orig.moveIds, b.orig.pp, b.orig.file
    b.orig = nil
  end
end

-- reporte PV / statut sur les Pokemon sauvegardes
local function SyncTeam()
  if not playerTeam then return end
  for _, b in ipairs(playerTeam) do
    if b.mon then
      ResetVolatile(b)
      b.mon.hp = b.hp
      b.mon.st = b.status
      b.mon.slp = (b.status == "slp") and b.sleepTurns or nil
    end
  end
end

local function CountAlive(team)
  local n = 0
  if not team then return 0 end
  for i = 1, #team do
    if team[i].hp > 0 then n = n + 1 end
  end
  return n
end

local function NextLiving(team)
  if not team then return nil end
  for i = 1, #team do
    if team[i].hp > 0 then return i end
  end
  return nil
end

function UpdateTeamDots()
  if state.mode6 and playerTeam and enemyTeam then
    playerBox:SetTeam(playerTeam, playerIndex)
    enemyBox:SetTeam(enemyTeam, enemyIndex)
  else
    playerBox:SetTeam(nil)
    enemyBox:SetTeam(nil)
  end
end

local function HasPP(b)
  for i = 1, #b.moveIds do
    if (b.pp[i] or 0) > 0 then return true end
  end
  return false
end

function RefreshMoves()
  local struggle = not HasPP(player)
  for i = 1, 4 do
    local btn = moveBtns[i]
    local id = player.moveIds[i]
    if struggle and i == 1 then id = MON.STRUGGLE end
    local mv = id and MOVES[id]
    btn.slot = i
    if not mv then
      btn:SetColor(0.20, 0.20, 0.24)
      btn.text:SetText("—")
      btn.sub:SetText("")
      btn.eff:Hide()
      btn.empty = true
    else
      btn.empty = false
      local c = TYPE_COLORS[mv.t] or { 0.5, 0.5, 0.5 }
      btn:SetColor(c[1], c[2], c[3])
      btn.text:SetText(mv.n)
      local subTxt
      if mv.p == 0 then
        subTxt = (TYPE_FR[mv.t] or mv.t) .. " · Statut"
      else
        subTxt = (TYPE_FR[mv.t] or mv.t) .. " · " .. mv.p
      end
      if id == MON.STRUGGLE then
        subTxt = subTxt .. " · plus de PP"
      else
        subTxt = subTxt .. " · PP " .. (player.pp[i] or 0) .. "/" .. mv.pp
      end
      btn.sub:SetText(subTxt)
      btn.noPP = (id ~= MON.STRUGGLE) and (player.pp[i] or 0) <= 0
      local mult = 1
      if enemy and mv.p > 0 then mult = TypeMult(mv.t, enemy.types) end
      local label = FormatEff(mult)
      if label then
        btn.eff:SetText(label)
        if mult == 0 then
          btn.eff:SetTextColor(0.55, 0.55, 0.62)
        elseif mult > 1 then
          btn.eff:SetTextColor(0.35, 1.00, 0.45)
        else
          btn.eff:SetTextColor(1.00, 0.82, 0.30)
        end
        btn.eff:Show()
      else
        btn.eff:SetText("")
        btn.eff:Hide()
      end
    end
  end
  SetMovesEnabled(not state.busy)
end

function SetMovesEnabled(on)
  local inB = state.inBattle
  for i = 1, 4 do
    local b = moveBtns[i]
    local ok = on and inB and not b.empty and not b.noPP
    if ok then b:Enable() b:SetAlpha(1) else b:Disable() b:SetAlpha(0.5) end
  end
  local pvp = battle and battle.kind == "pvp"
  local canSwitch = on and inB and playerTeam and CountAlive(playerTeam) > 1
  local canBag = on and inB and not pvp
  local canRun = on and inB
  runBtn.text:SetText(pvp and "Abandon" or "Fuite")
  local list = { { switchBtn, canSwitch }, { bagBtn, canBag }, { runBtn, canRun } }
  for _, e in ipairs(list) do
    if e[2] then e[1]:Enable() e[1]:SetAlpha(1) else e[1]:Disable() e[1]:SetAlpha(0.5) end
  end
end

-- Crochets PokeFlyCheat (combat hors PvP uniquement)
function UI.Cheat(name, ...)
  if battle and battle.kind == "pvp" then return nil end
  local racine = _PF_NS.Racine -- l'espace de PokeFly 2.0 : « ns » n'existe pas dans ce fichier
  if racine and racine.CallCheatHook then return racine.CallCheatHook(name, ...) end
  return nil
end

local function Eff(v, stage) return math.max(1, math.floor(v * STAGE[stage or 0])) end
local function EffSpeed(b)
  local s = Eff(b.stats.spe, b.stages.spe)
  if b.status == "par" then s = math.max(1, math.floor(s / 4)) end
  local cs = UI.Cheat("Speed", b, s)
  if type(cs) == "number" then s = cs end
  return s
end

local function HasType(p, ty)
  for i = 1, #p.types do
    if p.types[i] == ty then return true end
  end
  return false
end

-- Degats gen. 1 : ((2N/5+2) x Puiss x A/D)/50 + 2, STAB, types, aleatoire 217-255
local function CalcDamage(att, def, move, typeless)
  local mult = typeless and 1 or TypeMult(move.t, def.types)
  if mult == 0 then return 0, 0, false end
  local special = (not typeless) and MON.SPECIAL_TYPES[move.t]
  local crit = false
  if not typeless then
    local T = math.floor(MON.Species(att.sp).s[4] / 2)
    if move.hc then T = math.min(255, T * 8) end
    crit = MON.Rint(0, 255) < T
    if UI.Cheat("Crit", att, def, move) then crit = true end
  end
  local L = att.level
  if crit then L = L * 2 end
  local A, Dd
  if special then A, Dd = att.stats.spc, def.stats.spc else A, Dd = att.stats.atk, def.stats.def end
  if not crit then
    A = Eff(A, att.stages[special and "spc" or "atk"])
    Dd = Eff(Dd, def.stages[special and "spc" or "def"])
    if (special and def.lscreen) or ((not special) and def.reflect) then Dd = Dd * 2 end
    if (not special) and att.status == "brn" then A = math.max(1, math.floor(A / 2)) end
  end
  if A > 255 or Dd > 255 then
    A = math.max(1, math.floor(A / 4))
    Dd = math.max(1, math.floor(Dd / 4))
  end
  local dmg = math.floor(math.floor(math.floor(2 * L / 5 + 2) * A * move.p / Dd) / 50)
  dmg = math.min(dmg, 997) + 2
  if (not typeless) and HasType(att, move.t) then dmg = math.floor(dmg * 1.5) end
  dmg = math.floor(dmg * mult)
  if dmg > 1 and not typeless then dmg = math.floor(dmg * MON.Rint(217, 255) / 255) end
  return math.max(1, dmg), mult, crit
end

local function Hits(att, def, move)
  local ch = UI.Cheat("Hit", att, def, move)
  if ch ~= nil then return ch and true or false end
  if not move.a then return true end
  local acc = math.floor(move.a * 255 / 100)
  acc = math.floor(acc * STAGE[att.stages.acc] * STAGE[-def.stages.eva])
  if acc > 255 then acc = 255 elseif acc < 1 then acc = 1 end
  return MON.Rint(0, 255) < acc
end

-- ----- Statuts -----
local function DName(p)
  if p.side == "enemy" then
    if battle and battle.kind == "wild" then return p.name .. " sauvage" end
    return p.name .. " adverse"
  end
  return p.name
end

local function BoxOf(p) if p.side == "enemy" then return enemyBox end return playerBox end

local function RefreshStatusBoxes()
  enemyBox:RefreshStatus()
  playerBox:RefreshStatus()
end

-- v5.4
function UI.RefreshEvoTags()
  if enemyBox.RefreshEvo then enemyBox:RefreshEvo() end
  if playerBox.RefreshEvo then playerBox:RefreshEvo() end
end

local function SetStatus(p, st)
  p.status = st
  if st == "slp" then p.sleepTurns = MON.Rint(1, 7) else p.sleepTurns = 0 end
  RefreshStatusBoxes()
  if st then PlayStatusFX(p, st) end
end

local STATUS_MSG = {
  psn = " est empoisonné !",
  slp = " s'endort !",
  brn = " est brûlé !",
  par = " est paralysé ! Il aura du mal à attaquer.",
  frz = " est gelé !",
}

-- Tente d'infliger move.st a def (pure = attaque de statut sans degats)
local function TryInflict(def, move, pure)
  local st = move.st
  if not st or def.hp <= 0 then return end
  if UI.Cheat("Status", def, move) then
    if pure then Log(DName(def) .. " est immunisé !") end
    return
  end
  local chance = move.ch or 100
  if st == "cnf" then
    if def.cnf > 0 then
      if pure then Log(DName(def) .. " est déjà confus !") end
      return
    end
    if MON.Rint(0, 99) >= chance then
      if pure then Log("Mais cela échoue !") end
      return
    end
    def.cnf = MON.Rint(2, 5)
    Log(DName(def) .. " devient confus !")
    return
  end
  if st == "seed" then
    if def.seed or HasType(def, "Grass") then
      Log("Mais cela échoue !")
      return
    end
    def.seed = true
    Log(DName(def) .. " est infecté par Vampigraine !")
    return
  end
  if def.status then
    if pure then Log("Mais cela échoue !") end
    return
  end
  local imm = STATUS_IMMUNE[st]
  if imm and HasType(def, imm) then
    if pure then Log("Ça n'affecte pas " .. DName(def) .. "...") end
    return
  end
  if MON.Rint(0, 99) >= chance then
    if pure then Log("Mais cela échoue !") end
    return
  end
  SetStatus(def, st)
  Log(DName(def) .. STATUS_MSG[st])
end

local function ApplyStages(target, sc, pure)
  for _, c in ipairs(sc) do
    local key, d = c[1], c[2]
    local cur = target.stages[key] or 0
    local nv = math.max(-6, math.min(6, cur + d))
    if nv == cur then
      if pure then Log("Rien ne se passe ! (" .. STAT_FR[key] .. " ne bouge plus)") end
    else
      target.stages[key] = nv
      local verb = (d > 0) and " augmente" or " baisse"
      if math.abs(d) >= 2 then verb = verb .. " beaucoup" end
      Log(STAT_FR[key]:gsub("^%l", string.upper) .. " de " .. DName(target) .. verb .. " !")
    end
  end
end

local function HurtSelfConfused(p)
  local d = CalcDamage(p, p, { p = 40, t = "Normal" }, true)
  p.hp = math.max(0, p.hp - d)
  BoxOf(p):SetTarget(p.hp, p.maxhp)
  SpriteOf(p).shake = 0.5
  SFX.Hit(SpriteOf(p).sfx, 1, 0)
end

-- Le Pokemon peut-il agir ce tour ? (gel, sommeil, peur, confusion, paralysie)
local function CanAct(p)
  if p.status == "frz" then
    -- gen. 1 : gel permanent ; ici 10 % de chance de degeler par tour (jouabilite)
    if MON.Rint(0, 99) < 10 then
      SetStatus(p, nil)
      Log(DName(p) .. " n'est plus gelé !")
      return true
    end
    Log(DName(p) .. " est gelé, il ne peut pas bouger !")
    return false
  end
  if p.status == "slp" then
    if (p.sleepTurns or 0) > 0 then
      p.sleepTurns = p.sleepTurns - 1
      Log(DName(p) .. " dort profondément.")
      PlayStatusFX(p, "slp")
      return false
    end
    SetStatus(p, nil)
    Log(DName(p) .. " se réveille !")
    return true
  end
  if p.flinch then
    p.flinch = nil
    Log(DName(p) .. " a peur, il ne peut pas attaquer !")
    return false
  end
  if (p.cnf or 0) > 0 then
    p.cnf = p.cnf - 1
    if p.cnf <= 0 then
      Log(DName(p) .. " n'est plus confus !")
    else
      Log(DName(p) .. " est confus...")
      if MON.Rint(0, 1) == 0 then
        Log("Il se blesse dans sa confusion !")
        HurtSelfConfused(p)
        return false
      end
    end
  end
  if p.status == "par" and MON.Rint(0, 255) < 63 then
    Log(DName(p) .. " est paralysé, il ne peut pas attaquer !")
    PlayStatusFX(p, "par")
    return false
  end
  return true
end

-- Degats de fin d'action : poison 1/16, brulure 1/16 (gen. 1), Vampigraine 1/16
local function Residual(p, other)
  if p.hp <= 0 then return false end
  local did = false
  if p.status == "psn" or p.status == "brn" then
    local d = math.max(1, math.floor(p.maxhp / 16))
    p.hp = math.max(0, p.hp - d)
    BoxOf(p):SetTarget(p.hp, p.maxhp)
    SpriteOf(p).shake = 0.3
    PlayStatusFX(p, p.status)
    if p.status == "psn" then
      Log(DName(p) .. " souffre du poison !")
    else
      Log(DName(p) .. " souffre de sa brûlure !")
    end
    did = true
  end
  if p.seed and p.hp > 0 then
    local d = math.max(1, math.floor(p.maxhp / 16))
    d = math.min(d, p.hp)
    p.hp = p.hp - d
    BoxOf(p):SetTarget(p.hp, p.maxhp)
    if other and other.hp > 0 then
      other.hp = math.min(other.maxhp, other.hp + d)
      BoxOf(other):SetTarget(other.hp, other.maxhp)
    end
    Log("Vampigraine draine l'énergie de " .. DName(p) .. " !")
    did = true
  end
  return did
end

local function EndOfAct(att, def, cb)
  Later(1.0, function()
    if def.hp > 0 and Residual(att, def) then
      Later(1.0, cb)
    else
      cb()
    end
  end)
end

local function DoTransform(att, def)
  if att.orig then Log("Mais cela échoue !") return end
  att.orig = { types = att.types, stats = att.stats, moveIds = att.moveIds, pp = att.pp, file = att.file }
  att.types = def.types
  att.stats = { atk = def.stats.atk, def = def.stats.def, spe = def.stats.spe, spc = def.stats.spc }
  att.moveIds = {}
  att.pp = {}
  for i = 1, #def.moveIds do att.moveIds[i] = def.moveIds[i] att.pp[i] = 5 end
  att.file = def.file
  att.stages = {}
  for k, v in pairs(def.stages) do att.stages[k] = v end
  ShowSprite(SpriteOf(att), att)
  Log(DName(att) .. " se métamorphose en " .. def.name .. " !")
  if att.side == "player" then RefreshMoves() end
end

-- coups multiples gen. 1 : 2 ou 3 (37,5 % chacun), 4 ou 5 (12,5 % chacun)
local function HitCount(move)
  if not move.h1 then return 1 end
  if move.h1 == move.h2 then return move.h1 end
  local r = MON.Rint(0, 7)
  if r <= 2 then return 2 elseif r <= 5 then return 3 elseif r == 6 then return 4 end
  return 5
end

local function ApplyMove(att, def, move, anim)
  local k = move.k
  local defBox, attBox = BoxOf(def), BoxOf(att)
  if k == "none" or k == "splash" then
    Log("Mais rien ne se passe !")
    return
  end
  if k == "flee" then
    if battle.kind == "wild" then
      state.fled = true
      if att.side == "enemy" then Log(DName(att) .. " s'enfuit !") else Log("Tu prends la fuite !") end
    else
      Log("Mais cela échoue !")
    end
    return
  end
  if k == "haze" then
    player.stages, enemy.stages = NewStages(), NewStages()
    player.cnf, enemy.cnf = 0, 0
    Log("Toutes les modifications de stats sont annulées !")
    return
  end
  if k == "reflect" or k == "lightscreen" then
    if k == "reflect" then att.reflect = true else att.lscreen = true end
    Log(DName(att) .. " est protégé par " .. move.n .. " !")
    return
  end
  if k == "rest" then
    if att.hp >= att.maxhp then Log("Mais cela échoue !") return end
    att.hp = att.maxhp
    att.status = "slp"
    att.sleepTurns = 2
    attBox:SetTarget(att.hp, att.maxhp)
    RefreshStatusBoxes()
    PlayStatusFX(att, "slp")
    Log(DName(att) .. " s'endort et récupère tous ses PV !")
    return
  end
  if k == "transform" then DoTransform(att, def) return end
  -- ===== V8 : effets de la 3e generation =====
  if k == "bellydrum" then
    local cost = math.floor(att.maxhp / 2)
    if att.hp <= cost or (att.stages.atk or 0) >= 6 then Log("Mais cela échoue !") return end
    att.hp = att.hp - cost
    attBox:SetTarget(att.hp, att.maxhp)
    att.stages.atk = 6
    Log(DName(att) .. " sacrifie la moitié de ses PV et monte son Attaque au maximum !")
    return
  end
  if k == "psychup" then
    for key, v in pairs(def.stages) do att.stages[key] = v end
    Log(DName(att) .. " copie les changements de stats de " .. DName(def) .. " !")
    return
  end
  if k == "refresh" then
    if att.status == "psn" or att.status == "brn" or att.status == "par" then
      SetStatus(att, nil)
      Log(DName(att) .. " retrouve un état normal !")
    else
      Log("Mais cela échoue !")
    end
    return
  end
  if k == "healbell" then
    local n = 0
    for _, b in ipairs(((att.side == "player") and playerTeam or enemyTeam) or { att }) do
      if b.status and b.hp > 0 then b.status, b.sleepTurns = nil, 0 n = n + 1 end
    end
    RefreshStatusBoxes()
    Log(n > 0 and "Les statuts de l'équipe sont soignés !" or "Mais rien ne se passe !")
    return
  end
  if k == "focuspunch" and att.hitTurn == battle.turn then
    Log(DName(att) .. " perd sa concentration et ne peut pas attaquer !")
    return
  end
  if k == "fakeout" and (att.acts or 0) > 1 then
    Log("Mais cela échoue !")
    return
  end
  if move.hl and move.p == 0 then
    if att.hp >= att.maxhp then Log("Mais cela échoue !") return end
    att.hp = math.min(att.maxhp, att.hp + math.floor(att.maxhp * move.hl / 100))
    attBox:SetTarget(att.hp, att.maxhp)
    Log(DName(att) .. " récupère des PV !")
    return
  end
  if k == "dreameater" and def.status ~= "slp" then
    Log("Mais cela échoue !")
    return
  end
  if k == "ohko" and EffSpeed(att) < EffSpeed(def) then
    Log("Mais cela échoue !")
    return
  end
  if not Hits(att, def, move) then
    if move.p == 0 then Log("Mais cela échoue !") else Log(DName(att) .. " rate son attaque !") end
    if k == "explode" then
      att.hp = 0
      attBox:SetTarget(0, att.maxhp)
    end
    return
  end
  local selfTarget = move.self == 1
  if move.p == 0 and not MON.FIXED_K[k] then
    if move.st then
      if move.t == "Electric" and TypeMult(move.t, def.types) == 0 then
        Log("Ça n'affecte pas " .. DName(def) .. "...")
      else
        TryInflict(def, move, true)
      end
    elseif move.sc then
      ApplyStages(selfTarget and att or def, move.sc, true)
    else
      Log("Mais rien ne se passe !")
    end
    return
  end
  -- attaques offensives
  -- V8 : Garde Mystik (Munja) : seules les attaques super efficaces le touchent
  if def.sp == MON.SHEDINJA and not def.orig then
    local tm = TypeMult(move.t, def.types)
    if tm > 0 and tm <= 1 then
      Log("Garde Mystik protège " .. DName(def) .. " !")
      if k == "explode" then att.hp = 0 attBox:SetTarget(0, att.maxhp) end
      return
    end
  end
  -- V8 : Eruption / Giclédo : puissance proportionnelle aux PV restants du lanceur
  if k == "hppower" then move = setmetatable({ p = math.max(1, math.floor(move.p * att.hp / att.maxhp)) }, { __index = move }) end
  local dmg, mult, crit, hits = 0, 1, false, 1
  if MON.FIXED_K[k] then
    mult = TypeMult(move.t, def.types)
    if k == "endeavor" and mult ~= 0 and def.hp <= att.hp then Log("Mais cela échoue !") return end
    if mult ~= 0 then
      if k == "endeavor" then dmg = def.hp - att.hp
      elseif k == "fix20" then dmg = 20
      elseif k == "fix40" then dmg = 40
      elseif k == "level" then dmg = att.level
      elseif k == "psywave" then dmg = MON.Rint(1, math.max(1, math.floor(att.level * 1.5)))
      elseif k == "halfhp" then dmg = math.max(1, math.floor(def.hp / 2))
      else dmg = def.hp Log("K.O. en un coup !") end
      mult = 1
    end
  else
    hits = HitCount(move)
    local n = 0
    for i = 1, hits do
      local d, m, c = CalcDamage(att, def, move)
      mult = m
      if m == 0 then break end
      n = n + 1
      dmg = dmg + d
      if c then crit = true end
      if def.hp - dmg <= 0 then break end
    end
    hits = n
  end
  if mult == 0 and UI.Cheat("Pierce", att, def, move) == true then mult, hits = 1, math.max(hits, 1) end
  if mult == 0 then
    Log("Ça n'affecte pas " .. DName(def) .. "...")
    if k == "explode" then
      att.hp = 0
      attBox:SetTarget(0, att.maxhp)
    end
    return
  end
  local cd = UI.Cheat("Damage", att, def, dmg, move)
  if type(cd) == "number" then dmg = math.max(0, math.floor(cd)) end
  dmg = math.min(dmg, def.hp)
  def.hp = def.hp - dmg
  def.hitTurn = battle.turn
  defBox:SetTarget(def.hp, def.maxhp)
  if UI.Gfx and UI.Gfx.OnDamage then UI.Gfx.OnDamage(def, dmg, mult, crit) end
  local sp = SpriteOf(def)
  sp.shake = (anim and anim.shake) and 0.9 or 0.5
  if anim then sp.blink = 0.45 end
  do   -- SFX.lua : eclair + recul, plus fort sur une attaque super efficace ou un coup critique
    local str = (mult > 1) and 1.6 or ((mult < 1) and 0.5 or 1)
    if crit then str = str + 0.3 end
    sp.shakeAmp = (str > 1.5) and 1.7 or ((str < 1) and 0.6 or 1)
    SFX.Hit(sp.sfx, str, (def.side == "enemy") and 1 or -1)
  end
  if crit then Log("Coup critique !") end
  if mult > 1 then
    Log("C'est super efficace !")
  elseif mult < 1 then
    Log("Ce n'est pas très efficace...")
  end
  if hits > 1 then Log("Touché " .. hits .. " fois !") end
  if move.t == "Fire" and def.status == "frz" and def.hp > 0 then
    SetStatus(def, nil)
    Log(DName(def) .. " n'est plus gelé !")
  end
  if move.dr and dmg > 0 then
    if move.dr > 0 then
      local h = math.max(1, math.floor(dmg * move.dr / 100))
      att.hp = math.min(att.maxhp, att.hp + h)
      attBox:SetTarget(att.hp, att.maxhp)
      Log(DName(def) .. " perd de l'énergie !")
    else
      local h = math.max(1, math.floor(dmg * (-move.dr) / 100))
      att.hp = math.max(0, att.hp - h)
      attBox:SetTarget(att.hp, att.maxhp)
      Log(DName(att) .. " se blesse en frappant !")
    end
  end
  if k == "explode" then
    att.hp = 0
    attBox:SetTarget(0, att.maxhp)
  end
  if k == "recharge" and def.hp > 0 then att.recharge = true end
  if def.hp > 0 then
    if move.st then TryInflict(def, move, false) end
    if move.fl and MON.Rint(0, 99) < move.fl then def.flinch = true end
    if move.sc and move.sch and MON.Rint(0, 99) < move.sch then
      ApplyStages(selfTarget and att or def, move.sc, false)
    end
  end
end

local function MoveIdFor(b, slot)
  if not HasPP(b) then return MON.STRUGGLE end
  local id = b.moveIds[slot or 1]
  if not id or (b.pp[slot] or 0) <= 0 then
    for i = 1, #b.moveIds do
      if (b.pp[i] or 0) > 0 then return b.moveIds[i], i end
    end
    return MON.STRUGGLE
  end
  return id, slot
end

local function DoAttack(att, def, slot, cb)
  att.acts = (att.acts or 0) + 1
  if att.recharge then
    att.recharge = nil
    Log(DName(att) .. " doit se reposer !")
    EndOfAct(att, def, cb)
    return
  end
  if not CanAct(att) then
    EndOfAct(att, def, cb)
    return
  end
  local id, used = MoveIdFor(att, slot)
  if id ~= MON.STRUGGLE and used and not UI.Cheat("KeepPP", att) then att.pp[used] = math.max(0, (att.pp[used] or 0) - 1) end
  local move = MOVES[id]
  if move.k == "metronome" then
    Log(DName(att) .. " utilise " .. move.n .. " !")
    local pick
    repeat pick = MON.Rint(1, 164) until pick ~= 118 and pick ~= MON.STRUGGLE
    move = MOVES[pick]
  end
  Log(DName(att) .. " utilise " .. move.n .. " !")
  if att.side == "player" then RefreshMoves() end
  local hitAt, anim = PlayMoveFX(move, SpriteOf(att), SpriteOf(def))
  Later(hitAt, function()
    ApplyMove(att, def, move, anim)
    EndOfAct(att, def, cb)
  end)
end

-- IA : prefere les attaques super efficaces, evite x0 / resistances / statuts inutiles
local function ChooseEnemyMove(att, def)
  if not HasPP(att) then return 1 end
  local total = 0
  local weights = {}
  for i = 1, #att.moveIds do
    local mv = MOVES[att.moveIds[i]]
    local w
    if (att.pp[i] or 0) <= 0 then
      w = 0
    elseif mv.p == 0 then
      local imm = mv.st and STATUS_IMMUNE[mv.st]
      if mv.st and (def.status or (imm and HasType(def, imm)) or (mv.t == "Electric" and TypeMult(mv.t, def.types) == 0)) then
        w = 0.03
      elseif mv.st == "cnf" and def.cnf > 0 then
        w = 0.03
      elseif mv.k == "none" or mv.k == "splash" then
        w = 0.05
      elseif mv.k == "flee" then
        w = (battle.kind == "wild") and 0.15 or 0.01
      elseif (mv.k == "refresh" or mv.k == "healbell") and not att.status then
        w = 0.03
      elseif mv.k == "bellydrum" and (att.hp * 2 <= att.maxhp or (att.stages.atk or 0) >= 6) then
        w = 0.02
      elseif mv.k == "endeavor" and def.hp <= att.hp then
        w = 0.02
      else
        w = mv.st and 1.8 or 0.8
      end
    else
      local mult = TypeMult(mv.t, def.types)
      if mult == 0 then w = 0.05
      elseif mult >= 4 then w = 8
      elseif mult >= 2 then w = 4
      elseif mult <= 0.25 then w = 0.25
      elseif mult < 1 then w = 0.45
      else w = 1 end
      w = w * (0.65 + 0.35 * (mv.p / 90))
      -- V8 : Bluff seulement a la premiere action ; Munja (Garde Mystik) : seules les attaques super efficaces servent
      if mv.k == "fakeout" then w = ((att.acts or 0) == 0) and 3 or 0.02 end
      if def.sp == MON.SHEDINJA and mult > 0 and mult <= 1 then w = 0.02 end
    end
    weights[i] = w
    total = total + w
  end
  if total <= 0 then return 1 end
  local r = math.random() * total
  for i = 1, #weights do
    r = r - weights[i]
    if r <= 0 then return i end
  end
  return 1
end

local function SidesAB()
  if battle and battle.kind == "pvp" and not battle.isA then return "enemy", "player" end
  return "player", "enemy"
end
local function Active(side) if side == "player" then return player end return enemy end
local function Other(side) if side == "player" then return enemy end return player end

local RunSteps, EndTurn, NewTurn, ExecAct

-- ordre du tour : actions hors attaque (A puis B), puis attaques par priorite / vitesse (egalite : au hasard)
local function ResolveTurn(pAct, eAct)
  state.busy = true
  SetMovesEnabled(false)
  CloseSwitchPanel()
  local a, b = SidesAB()
  local acts = { player = pAct, enemy = eAct }
  local list, mv = {}, {}
  for _, s in ipairs({ a, b }) do
    local act = acts[s]
    if act then
      if act.k == "move" then mv[#mv + 1] = { side = s, act = act } else list[#list + 1] = { side = s, act = act } end
    end
  end
  if #mv == 2 then
    local function prio(e)
      local id = MoveIdFor(Active(e.side), e.act.slot)
      return MOVES[id].pr or 0
    end
    local p1, p2 = prio(mv[1]), prio(mv[2])
    local swap = false
    if p2 > p1 then
      swap = true
    elseif p1 == p2 then
      local s1, s2 = EffSpeed(Active(mv[1].side)), EffSpeed(Active(mv[2].side))
      if s2 > s1 then swap = true elseif s1 == s2 then swap = MON.Rand() >= 0.5 end
    end
    if swap then mv[1], mv[2] = mv[2], mv[1] end
  end
  for _, e in ipairs(mv) do list[#list + 1] = e end
  battle.steps = list
  RunSteps(1)
end

function RunSteps(i)
  if not state.inBattle then return end
  local list = battle.steps
  if i > #list then EndTurn() return end
  local step = list[i]
  local actor = Active(step.side)
  if step.act.k == "move" and actor.hp <= 0 then RunSteps(i + 1) return end
  ExecAct(step.side, step.act, function()
    if not state.inBattle then return end
    if player.hp <= 0 or enemy.hp <= 0 or state.caught or state.fled then
      EndTurn()
    else
      RunSteps(i + 1)
    end
  end)
end

-- ----- XP (gen. 1 : partagee entre les participants encore debout) -----
local function RefreshFromMon(b)
  local m = b.mon
  local st = MON.Stats(m)
  b.level = m.lvl
  b.maxhp = st.hp
  b.hp = m.hp
  if not b.orig then
    b.stats = { atk = st.atk, def = st.def, spe = st.spe, spc = st.spc }
    b.moveIds, b.pp = m.moves, m.pp
  else
    b.orig.stats = { atk = st.atk, def = st.def, spe = st.spe, spc = st.spc }
  end
end

local function AwardExp(foe)
  if battle.kind == "pvp" then return end
  local parts = {}
  for idx in pairs(foe.part or {}) do
    local b = playerTeam[idx]
    if b and b.hp > 0 and b.mon and b.mon.lvl < 100 then parts[#parts + 1] = b end
  end
  if #parts == 0 then return end
  local amount = MON.ExpYield(foe.sp, foe.level, #parts, battle.kind ~= "wild")
  local ca = UI.Cheat("Exp", amount, foe)
  if type(ca) == "number" then amount = math.max(1, math.floor(ca)) end
  for _, b in ipairs(parts) do
    local ev = {}
    b.mon.hp = b.hp
    UI.Cheat("BeforeExp", b.mon, amount)
    MON.GainExp(b.mon, amount, ev)
    Log(b.name .. " gagne " .. amount .. " points d'EXP. !")
    for _, e in ipairs(ev) do
      if e.k == "lvl" then
        if UI.Gfx then UI.Gfx.OnLevelUp(b) end
        Log(b.name .. " monte au niveau " .. e.lvl .. " !" .. ((e.happy and e.happy > 0) and (" |cffff77aa+" .. e.happy .. " |TInterface\\AddOns\\PokeFly\\Sprites\\heart:0|t|r") or ""))
        battle.leveled[#battle.leveled + 1] = b.mon
        if playerBox.happy and playerBox.poke and playerBox.poke.mon == b.mon then UI.SetHappyGauge(playerBox.happy, b.mon) end
      elseif e.k == "learn" then
        Log(b.name .. " apprend " .. MOVES[e.move].n .. " !")
      elseif e.k == "ask" then
        Log(b.name .. " veut apprendre " .. MOVES[e.move].n .. "...")
      end
    end
    RefreshFromMon(b)
    if b == player then
      playerBox:SetPoke(player)
      RefreshMoves()
    end
  end
end

local function MarkPart()
  if enemy and playerIndex then
    enemy.part = enemy.part or {}
    enemy.part[playerIndex] = true
  end
end

local function SendEnemy(idx)
  enemyIndex = idx
  enemy = enemyTeam[idx]
  ResetVolatile(enemy)
  MON.SetSeen(enemy.sp)
  ShowSprite(enemySprite, enemy)
  enemyBox:SetPoke(enemy)
  MarkPart()
  UpdateTeamDots()
  RefreshMoves()
  if battle.trainer then
    Log(battle.trainer.name .. " envoie " .. enemy.name .. " !")
  else
    Log(enemy.name .. " adverse entre en combat !")
  end
end

local function SwitchPlayer(slot)
  local p = playerTeam[slot]
  if not p or p.hp <= 0 then return false end
  if player and player ~= p then ResetVolatile(player) end
  playerIndex = slot
  player = p
  ResetVolatile(player)
  ShowSprite(playerSprite, player)
  playerBox:SetPoke(player)
  MarkPart()
  RefreshMoves()
  UpdateTeamDots()
  Log("Go ! " .. player.name .. " !")
  return true
end

-- fin du tour : K.O., XP, remplacements
function EndTurn()
  if not state.inBattle then return end
  player.flinch, enemy.flinch = nil, nil
  if state.caught then UI.OnCaught() return end
  if state.fled then EndBattle(nil, "fled") return end
  local pf, ef = player.hp <= 0, enemy.hp <= 0
  if ef then
    Log(DName(enemy) .. " est K.O. !")
    if not SFX.Faint(enemySprite.sfx) then enemySprite.fading = true end
    if UI.Gfx then UI.Gfx.OnFaint(enemySprite) end
    AwardExp(enemy)
  end
  if pf then
    Log(player.name .. " est K.O. !")
    if not SFX.Faint(playerSprite.sfx) then playerSprite.fading = true end
    if UI.Gfx then UI.Gfx.OnFaint(playerSprite) end
    -- v6.1 : bonheur -1 quand ton Pokemon est K.O. (comme dans les jeux), une seule fois par K.O., hors PvP
    if player.mon and not player.happyKO and battle and battle.kind ~= "pvp" then
      player.happyKO = true
      MON.AddHappy(player.mon, MON.HAPPY_KO)
      if playerBox.happy then UI.SetHappyGauge(playerBox.happy, player.mon) end
    end
  end
  UpdateTeamDots()
  if not pf and not ef then
    NewTurn()
    return
  end
  Later(1.2, function()
    if CountAlive(playerTeam) == 0 then EndBattle(false) return end
    if CountAlive(enemyTeam) == 0 then EndBattle(true) return end
    battle.needRepl = { player = pf, enemy = ef }
    if ef then
      if battle.kind == "pvp" then
        Log("En attente du choix de l'adversaire...")
        if UI.PvPApplyPendingRepl then UI.PvPApplyPendingRepl() end
      else
        SendEnemy(NextLiving(enemyTeam))
        battle.needRepl.enemy = false
      end
    end
    if pf then
      OpenSwitchPanel("forced")
    end
    UI.CheckRepl()
  end)
end

function UI.CheckRepl()
  if not battle or not battle.needRepl then return end
  if battle.needRepl.player or battle.needRepl.enemy then return end
  battle.needRepl = nil
  Later(0.6, NewTurn)
end

-- remplacement adverse recu en PvP
function UI.RemoteReplace(slot)
  if not battle or not battle.needRepl or not battle.needRepl.enemy then return false end
  local p = enemyTeam[slot]
  if not p or p.hp <= 0 then return false end
  SendEnemy(slot)
  battle.needRepl.enemy = false
  UI.CheckRepl()
  return true
end

function NewTurn()
  if not state.inBattle then return end
  battle.turn = battle.turn + 1
  state.busy = false
  RefreshMoves()
  SetMovesEnabled(true)
  if battle.kind == "pvp" and UI.PvPTurnDone then UI.PvPTurnDone(battle.turn - 1) end
end

-- ----- Actions -----
local function TryRun()
  if UI.Cheat("Run") then return true end
  battle.runs = battle.runs + 1
  local a, b = EffSpeed(player), EffSpeed(enemy)
  local q = math.floor(b / 4) % 256
  if q == 0 then return true end
  local F = math.floor(a * 32 / q) + 30 * battle.runs
  return F > 255 or MON.Rint(0, 255) < F
end

local SHAKE_MSG = {
  [0] = "Raté ! Le Pokémon s'est libéré !",
  [1] = "Mince ! Ça y était presque !",
  [2] = "Aaaah ! Il s'en est fallu de peu !",
  [3] = "Zut ! Il s'est échappé !",
}

local ballTex = scene:CreateTexture(nil, "OVERLAY", nil, 6)
ballTex:SetSize(32, 32)
ballTex:Hide()
UI.gfxRefs.ballTex = ballTex

local function ThrowBall(key, cb)
  local it = MON.ItemByKey(key)
  if not UI.Cheat("KeepBall", key) then MON.BagAdd(key, -1) end
  Log("Tu lances une " .. it.name .. " !")
  local ok, shakes = MON.TryCatch(MON.BallFor(it, { sp = enemy.sp, level = enemy.level, turn = battle.turn, water = battle.water }), enemy.maxhp, enemy.hp, enemy.status, MON.Species(enemy.sp).cr)
  if UI.Cheat("Catch", enemy, key) then ok, shakes = true, 3 end
  pcall(function() ballTex:SetTexture(SPRITE_DIR .. "ball", nil, nil, "NEAREST") end)
  ballTex:ClearAllPoints()
  local c = SpriteCenter(enemySprite)
  local pc = SpriteCenter(playerSprite)
  ballTex.fly = { t = 0, x0 = pc.x + 30, y0 = pc.y - 10, x1 = c.x, y1 = c.y + 40 }
  ballTex:SetPoint("CENTER", scene, "TOPLEFT", ballTex.fly.x0, -ballTex.fly.y0)
  ballTex:Show()
  ballTex.landed = nil
  if UI.Gfx then UI.Gfx.OnBall(it) end
  if SFX.enabled then
    Later(0.45, function() SFX.Absorb(enemySprite.sfx) end)
  else
    enemySprite:SetAlpha(0.15)
  end
  local n = ok and 3 or shakes
  local function finish()
    if UI.Gfx then UI.Gfx.OnCatch(ok) end
    ballTex.fly = nil
    ballTex:Hide()
    if ok then
      Log("Gotcha ! " .. enemy.name .. " est capturé !")
      state.caught = true
      SFX.Burst(enemySprite.sfx, 8, 1, 0.95, 0.5)
    else
      enemySprite:SetAlpha(1)
      SFX.Release(enemySprite.sfx)
      Log(SHAKE_MSG[shakes] or SHAKE_MSG[0])
    end
    Later(0.8, cb)
  end
  local function shake(i)
    if i > n then finish() return end
    ballTex.wobble = 0.35
    Log("La Ball bouge... " .. i)
    Later(0.7, function() shake(i + 1) end)
  end
  Later(0.6, function() shake(1) end)
end

function ExecAct(side, act, cb)
  local actor = Active(side)
  if act.k == "move" then
    DoAttack(actor, Other(side), act.slot, cb)
  elseif act.k == "switch" then
    if side == "player" then
      Log(player.name .. ", reviens !")
      SwitchPlayer(act.slot)
    else
      SendEnemy(act.slot)
    end
    Later(0.8, cb)
  elseif act.k == "item" then
    local it = MON.ItemByKey(act.key)
    local b = playerTeam[act.slot]
    local o = { hp = b.hp, maxhp = b.maxhp, status = b.status }
    local txt = it and MON.ItemEffect(it, o)
    Log("Tu utilises " .. (it and it.name or "?") .. ".")
    if txt then
      MON.BagAdd(act.key, -1)
      b.hp, b.status = o.hp, o.status
      if not b.status then b.sleepTurns = 0 end
      if b == player then
        playerBox:SetTarget(b.hp, b.maxhp)
        RefreshStatusBoxes()
      end
      UpdateTeamDots()
      Log(b.name .. " " .. txt .. " !")
    else
      Log("Ça n'a aucun effet.")
    end
    Later(0.8, cb)
  elseif act.k == "ball" then
    ThrowBall(act.key, cb)
  elseif act.k == "run" then
    if TryRun() then
      Log("Tu prends la fuite !")
      state.fled = true
    else
      Log("Impossible de fuir !")
    end
    Later(0.8, cb)
  else
    cb()
  end
end

-- choix du joueur pour ce tour (attaque, changement, objet, Ball, fuite)
function UI.PlayerChoose(act)
  if not state.inBattle or state.busy then return false end
  if act.k == "run" then
    if battle.kind == "pvp" then
      if UI.PvPForfeit then UI.PvPForfeit() end
      return true
    elseif battle.kind ~= "wild" then
      Log("Impossible de fuir un combat de dresseur !")
      return false
    end
  end
  if act.k == "ball" and battle.kind ~= "wild" then
    Log("Le dresseur bloque la Ball ! Ne sois pas un voleur !")
    return false
  end
  if battle.kind == "pvp" then
    state.busy = true
    SetMovesEnabled(false)
    CloseSwitchPanel()
    Log("En attente de l'adversaire...")
    if UI.PvPSendAct then UI.PvPSendAct(act) end
    return true
  end
  ResolveTurn(act, { k = "move", slot = ChooseEnemyMove(enemy, player) })
  return true
end

-- les deux actions PvP sont connues : on resout le tour
function UI.RemoteTurn(myAct, theirAct)
  if not state.inBattle then return end
  state.busy = false
  ResolveTurn(myAct, theirAct)
end

function PlayerMove(i)
  if switchPanel:IsShown() then return end
  UI.PlayerChoose({ k = "move", slot = i })
end

for i = 1, 4 do
  moveBtns[i]:SetScript("OnClick", function() PlayerMove(i) end)
end

-- Panneau equipe : mode "switch" (volontaire), "forced" (remplacant), "item" (cible d'un objet)
function OpenSwitchPanel(mode, itemKey)
  if not playerTeam then return end
  switchPanel.mode = mode
  switchPanel.item = itemKey
  switchPanel.forced = (mode == "forced")
  if mode == "forced" then
    switchPanel.title:SetText("Choisis un remplaçant")
    switchCancel:Hide()
  elseif mode == "item" then
    switchPanel.title:SetText("Sur quel Pokémon ?")
    switchCancel:Show()
  else
    switchPanel.title:SetText("Changer de Pokémon")
    switchCancel:Show()
  end
  local it = itemKey and MON.ItemByKey(itemKey)
  for i = 1, 6 do
    local p = playerTeam[i]
    local b = switchPanel.slots[i]
    if not p then
      b:Hide()
    else
      b:Show()
      b.badgeRow:SetTypesFrom(p)
      local stTag = (p.status and STATUS_INFO[p.status]) and (" · " .. STATUS_INFO[p.status].tag) or ""
      local sub = "N." .. p.level .. " · " .. p.hp .. "/" .. p.maxhp .. " PV" .. stTag
      b.text:SetText(p.name .. ((i == playerIndex) and "  (actif)" or ""))
      b.sub:SetText(p.hp <= 0 and ("N." .. p.level .. " · K.O.") or sub)
      local enabled
      if mode == "item" then
        local o = { hp = p.hp, maxhp = p.maxhp, status = p.status }
        enabled = it and MON.ItemEffect(it, o) ~= nil
      else
        enabled = p.hp > 0 and i ~= playerIndex
      end
      if enabled then
        b:SetColor(0.20, 0.45, 0.30)
        b:Enable()
        b:SetAlpha(1)
      else
        b:SetColor(p.hp <= 0 and 0.25 or 0.40, p.hp <= 0 and 0.25 or 0.38, p.hp <= 0 and 0.28 or 0.18)
        b:Disable()
        b:SetAlpha(p.hp <= 0 and 0.5 or 1)
      end
    end
  end
  switchPanel:Show()
end

function CloseSwitchPanel()
  switchPanel:Hide()
end

-- remplacement apres K.O. (PvP : envoye a l'adversaire)
function SwitchIn(slot)
  if not playerTeam or not playerTeam[slot] then return end
  local p = playerTeam[slot]
  local mode = switchPanel.mode
  if mode == "item" then
    switchPanel:Hide()
    UI.PlayerChoose({ k = "item", key = switchPanel.item, slot = slot })
    return
  end
  if p.hp <= 0 or slot == playerIndex then return end
  if mode == "forced" then
    switchPanel:Hide()
    SwitchPlayer(slot)
    if battle.kind == "pvp" and UI.PvPSendRepl then UI.PvPSendRepl(slot) end
    if battle.needRepl then battle.needRepl.player = false end
    UI.CheckRepl()
    return
  end
  switchPanel:Hide()
  UI.PlayerChoose({ k = "switch", slot = slot })
end

for i = 1, 6 do
  switchPanel.slots[i]:SetScript("OnClick", function(self)
    SwitchIn(self.slot)
  end)
end

switchCancel:SetScript("OnClick", function()
  if switchPanel.forced then return end
  CloseSwitchPanel()
end)

switchBtn:SetScript("OnClick", function()
  if not state.inBattle or state.busy then return end
  OpenSwitchPanel("switch")
end)
bagBtn:SetScript("OnClick", function()
  if not state.inBattle or state.busy or battle.kind == "pvp" then return end
  if UI.OpenBag then UI.OpenBag(true) end
end)
runBtn:SetScript("OnClick", function()
  if not state.inBattle or state.busy then return end
  UI.PlayerChoose({ k = "run" })
end)

-- objet choisi dans le Sac pendant le combat
function UI.BattleItem(key)
  local it = MON.ItemByKey(key)
  if not it or not state.inBattle or state.busy then return end
  if it.kind == "ball" then
    UI.PlayerChoose({ k = "ball", key = key })
  elseif it.kind == "stone" then
    Log("Ce n'est pas le moment d'utiliser ça !")
  else
    OpenSwitchPanel("item", key)
  end
end

local function TeamBattlers(owned)
  local t = {}
  for i, m in ipairs(MON.TeamMons()) do
    t[i] = MakeBattler(m, "player", owned)
  end
  return t
end
UI.MakeBattler = MakeBattler

-- kind : "wild", "trainer", "gym" (opts.idx), "league" (opts.idx), "pvp" (opts.myTeam / theirTeam / seed / isA / foe)
function StartBattle(kind, opts)
  opts = opts or {}
  if battle and battle.kind == "pvp" and state.inBattle and kind ~= "pvp" then return end
  if not MON.HasStarter() then
    if UI.ShowStarter then UI.ShowStarter() end
    return
  end
  if state.inBattle then SyncTeam() end
  session = session + 1
  FXClear()
  switchPanel:Hide()
  if UI.HideOverlays then UI.HideOverlays() end
  lines = {}
  local healed = false
  battle = { kind = kind, turn = 1, runs = 0, leveled = {}, idx = opts.idx, isA = opts.isA ~= false, foe = opts.foe,
    region = opts.region, legend = opts.legend }   -- V8 : region = "hoenn" (arenes / Ligue / defi bonus), legend = sanctuaire
  if not state.onTaxi then state.landed = false end
  state.ended = false
  state.caught, state.fled = nil, nil
  if kind == "pvp" then
    playerTeam = opts.myTeam
    MON.SeedRNG(opts.seed)
  else
    MON.SeedRNG(nil)
    playerTeam = TeamBattlers(true)
    if CountAlive(playerTeam) == 0 then
      MON.HealTeam()
      playerTeam = TeamBattlers(true)
      healed = true
    end
  end
  local zoneName = GetZoneText and GetZoneText() or ""
  local subName = GetSubZoneText and GetSubZoneText() or ""
  local bgType
  if kind == "wild" then
    local mon, zone = opts.mon, nil
    if not mon then mon, zone = MON.PickWild(zoneName, subName) end
    if not opts.legend and not opts.cheatWildDone then
      local cw = UI.Cheat("Wild", mon, zoneName, subName)
      if type(cw) == "table" and cw.sp then mon = cw end
    end
    battle.water = MON.IsWaterSub(subName) or (zone and zone.water and true) or false   -- V8 : Scuba Ball
    battle.wildMon = mon
    battle.zone = zone
    enemyTeam = { MakeBattler(mon, "enemy", false) }
  elseif kind == "trainer" then
    local tr = opts.trainer or MON.RandomTrainer(math.min(6, math.max(1, #playerTeam)), zoneName)
    battle.trainer = { name = tr.name, pay = tr.pay }
    enemyTeam = {}
    for i, m in ipairs(tr.team) do enemyTeam[i] = MakeBattler(m, "enemy", false) end
  elseif kind == "gym" or kind == "league" or kind == "bonus" then
    local g = MON.GymInfo(kind, opts.idx, opts.region)
    battle.trainer = { name = g.name, pay = WORLD.pay.gym, info = g }
    bgType = g.type
    enemyTeam = {}
    for i, m in ipairs(MON.TrainerTeam(MON.GymTeamList(kind, opts.idx, opts.region))) do enemyTeam[i] = MakeBattler(m, "enemy", false) end
  else
    battle.trainer = { name = opts.foe or "Adversaire", pay = 0 }
    enemyTeam = opts.theirTeam
  end
  for i = 1, #enemyTeam do enemyTeam[i].side = "enemy" end
  playerIndex = NextLiving(playerTeam) or 1
  enemyIndex = 1
  player = playerTeam[playerIndex]
  enemy = enemyTeam[1]
  MON.SetSeen(enemy.sp)
  MarkPart()
  state.mode6 = (#playerTeam > 1 or #enemyTeam > 1)
  state.inBattle = true
  state.busy = false
  battle.lastKind = kind

  local bgKey
  if bgType and BG_BY_TYPE[bgType] then
    bgKey = BG_BY_TYPE[bgType]
    if type(bgKey) == "table" then bgKey = bgKey[1] end
  end
  ApplyBackground(bgKey or PickBackground(enemy))
  ShowSprite(enemySprite, enemy)
  ShowSprite(playerSprite, player)
  enemyBox:SetPoke(enemy)
  playerBox:SetPoke(player)
  UpdateTeamDots()
  SetMode("battle")
  if UI.Gfx then UI.Gfx.OnBattleStart(kind, battle) end
  RefreshMoves()
  SetMovesEnabled(true)

  if healed then Log("Ton équipe a été soignée au Centre Pokémon.") end
  if kind == "wild" and battle.legend then
    Log("Le légendaire " .. enemy.name .. (enemy.shiny and " chromatique" or "") .. " (N." .. enemy.level .. ") se dresse devant toi !")
    if enemy.shiny then PlayStatusFX(enemy, "par") end
  elseif kind == "wild" then
    Log((enemy.shiny and "Oh ! Un " or "Un ") .. enemy.name .. (enemy.shiny and " chromatique" or "") .. " sauvage (N." .. enemy.level .. ") apparaît !")
    if enemy.shiny then PlayStatusFX(enemy, "par") end
  elseif kind == "pvp" then
    Log("Combat PvP contre " .. battle.trainer.name .. " !")
    Log(battle.trainer.name .. " envoie " .. enemy.name .. " !")
  else
    local g = battle.trainer.info
    Log((g and (g.title .. " ") or "") .. battle.trainer.name .. " veut se battre !")
    Log(battle.trainer.name .. " envoie " .. enemy.name .. " !")
  end
  Log("Go ! " .. player.name .. " !")
end

-- capture reussie : le Pokemon rejoint l'equipe (ou le PC)
function UI.OnCaught()
  local mon = battle.wildMon
  local b = enemy
  mon.hp = b.hp
  mon.st = b.status
  mon.slp = (b.status == "slp") and b.sleepTurns or nil
  mon.moves, mon.pp = b.orig and b.orig.moveIds or b.moveIds, b.orig and b.orig.pp or b.pp
  local P = MON.P
  local full = #P.team >= 6
  UI.Cheat("BeforeCatch", mon)
  MON.AddMon(mon)
  P.stats.caught = P.stats.caught + 1
  if mon.shiny then P.stats.shinies = P.stats.shinies + 1 end
  if full then Log(mon.lvl and (b.name .. " est envoyé au PC.") or "") else Log(b.name .. " rejoint ton équipe !") end
  EndBattle(true, "caught")
end

local AUTO_CLOSE_DELAY = 4
local autoCloseToken = 0
local function CloseWindow(byUser)
  if state.inBattle then
    if battle and battle.kind == "pvp" and UI.PvPForfeit then UI.PvPForfeit(true) end
    SyncTeam()
  end
  session = session + 1
  if byUser then state.dismissed = true end
  state.inBattle = false
  state.busy = false
  state.landed = false
  MON.SeedRNG(nil)
  switchPanel:Hide()
  if UI.HideOverlays then UI.HideOverlays(true) end
  f:Hide()
end
UI.CloseWindow = CloseWindow

-- fermeture auto : vol termine ET combat termine (apres l'ecran de resultat + delai)
function UI.CheckAutoClose()
  if not state.landed or state.onTaxi or state.inBattle or not f:IsShown() then return end
  if UI.PanelBusy and UI.PanelBusy() then return end
  autoCloseToken = autoCloseToken + 1
  local tok = autoCloseToken
  LaterReal(AUTO_CLOSE_DELAY, function()
    if tok ~= autoCloseToken then return end
    if not state.landed or state.onTaxi or state.inBattle or not f:IsShown() then return end
    if UI.PanelBusy and UI.PanelBusy() then return end
    CloseWindow(false)
  end)
end

local function AfterResult()
  if UI.ProcessPending then
    UI.ProcessPending(function() UI.CheckAutoClose() end)
  else
    UI.CheckAutoClose()
  end
end

function EndBattle(won, how)
  state.inBattle = false
  state.busy = false
  state.ended = true
  switchPanel:Hide()
  if UI.HideOverlays then UI.HideOverlays() end
  ResetVolatile(enemy)
  SyncTeam()
  UpdateTeamDots()
  local P = MON.P
  local k = battle.kind
  local music = won and "victory" or "defeat"
  if k == "pvp" then
    MON.SeedRNG(nil)
    if won then P.stats.pvpWins = P.stats.pvpWins + 1 elseif won == false then P.stats.pvpLosses = P.stats.pvpLosses + 1 end
    Log(won and ("Tu as battu " .. battle.trainer.name .. " !") or (won == false and ("Tu as perdu contre " .. battle.trainer.name .. "...") or "Combat interrompu."))
    if UI.PvPEnded then UI.PvPEnded(won, how) end
  elseif won then
    P.stats.wins = P.stats.wins + 1
    if how == "caught" then
      Log("Pokédex : " .. enemy.name .. " enregistré !")
    else
      local rate = (k == "wild") and WORLD.pay.wild or battle.trainer.pay
      local pay = rate * enemy.level
      local cp = UI.Cheat("Money", pay)
      if type(cp) == "number" then pay = math.max(0, math.floor(cp)) end
      P.money = P.money + pay
      if k == "wild" then
        Log("Tu as gagné le combat ! +" .. pay .. " P$")
      else
        Log("Tu as battu " .. battle.trainer.name .. " ! +" .. pay .. " P$")
      end
      if k == "gym" or k == "league" or k == "bonus" then
        -- V8 : badges / Ligue de Kanto ou de Hoenn (Mon.lua)
        local names = {}
        for _, b in ipairs(playerTeam) do names[#names + 1] = b.sp end
        for _, line in ipairs(MON.RecordGymWin(k, battle.idx, battle.region, names)) do Log(line) end
      end
    end
  elseif won == false then
    P.stats.losses = P.stats.losses + 1
    MON.RecordGymLoss(k, battle.region)
    Log("Ton équipe est K.O.... Tu cours au Centre Pokémon.")
    MON.HealTeam()
  else
    music = "menu"
    Log(how == "fled" and "Fin du combat." or "Combat terminé.")
  end
  if won == true and battle.kind ~= "pvp" then
    for _, m in ipairs(MON.TeamMons()) do
      if (m.hp or 0) > 0 then MON.AddHappy(m, MON.HAPPY_PER_WIN) end
    end
  end
  MON.QueueLevelEvos(battle.leveled)
  UI.Cheat("AfterBattle", won, how)
  if UI.Gfx then UI.Gfx.OnBattleEnd(won, how, k) end
  SetMode("end")
  MusicSet(music)
  Later(1.6, AfterResult)
end

function ShowIntro()
  if state.inBattle and f:IsShown() then return end
  session = session + 1
  ApplyBackground("grass")
  state.inBattle = false
  state.busy = false
  state.ended = false
  state.mode6 = false
  playerTeam, enemyTeam = nil, nil
  switchPanel:Hide()
  UpdateTeamDots()
  lines = {}
  local zone = MON.ZoneFor(GetZoneText and GetZoneText() or "")
  logText:SetText("Un Pokémon sauvage rôde pendant ton vol... (" .. zone.label .. ")\n\nStart : Pokémon sauvage · 6 : dresseur.\nPokédex, PC, Sac, Boutique, Arènes et Défi PvP dans le menu.")
  SetMode("intro")
  f:Show()
  if not MON.HasStarter() then
    if UI.ShowStarter then UI.ShowStarter() end
  elseif UI.ProcessPending then
    UI.ProcessPending()
  end
end
UI.ShowIntro = ShowIntro

startBtn:SetScript("OnClick", function()
  local k = battle and battle.lastKind
  if state.ended and k ~= "wild" and k ~= "trainer" then ShowIntro() return end
  StartBattle(k == "trainer" and "trainer" or "wild")
end)
closeBtn:SetScript("OnClick", function()
  if state.ended then ShowIntro() return end
  CloseWindow(true)
end)
xBtn:SetScript("OnClick", function() CloseWindow(true) end)
restartBtn:SetScript("OnClick", function()
  GameTooltip:Hide()
  StartBattle("wild")
end)
sixBtn:SetScript("OnClick", function()
  GameTooltip:Hide()
  StartBattle("trainer")
end)
menu.opts[1]:SetScript("OnClick", function() StartBattle("wild") end)
menu.opts[2]:SetScript("OnClick", function() StartBattle("trainer") end)
menu.opts[3]:SetScript("OnClick", function() CloseWindow(true) end)

UI.StartBattle = StartBattle
UI.Log = Log
UI.state = state
function UI.Battle() return battle end
function UI.Teams() return playerTeam, enemyTeam, playerIndex, enemyIndex end
function UI.Actives() return player, enemy end
function UI.EndBattle(won, how) if state.inBattle then EndBattle(won, how) end end
function UI.SetBusyWaiting(on) state.busy = on SetMovesEnabled(not on) end
function UI.BattleHash()
  -- empreinte de l'etat (A puis B) pour detecter une desynchronisation PvP
  local a, b = SidesAB()
  local h = 0
  local teams = { player = playerTeam, enemy = enemyTeam }
  for si, s in ipairs({ a, b }) do
    for i, p in ipairs(teams[s]) do
      h = (h * 31 + p.hp * (i + si * 7) + (p.status and #p.status or 0)) % 16777213
    end
  end
  h = (h * 31 + (MON.RNGState() or 0)) % 16777213
  return h
end

-- ========== Animations + detection du vol ==========
local function AnimSprite(sp, elapsed)
  local ox, oy, moved = 0, 0, false
  if sp.shake > 0 then
    sp.shake = sp.shake - elapsed
    if sp.shake > 0 then ox = math.sin(sp.shake * 60) * 8 * (sp.shakeAmp or 1) end
    moved = true
  end
  if (sp.lunge or 0) > 0 then
    -- bond du lanceur vers la cible (attaques au contact)
    sp.lunge = sp.lunge - elapsed
    if sp.lunge > 0 then
      local k = math.sin((1 - sp.lunge / 0.3) * math.pi) * 14
      ox = ox + k * (sp.lungeX or 1)
      oy = oy + k * (sp.lungeY or 0)
    end
    moved = true
  end
  if moved then
    sp:ClearAllPoints()
    sp:SetPoint(sp.pt, scene, sp.pt, sp.x + ox, sp.y + oy)
  end
  if (sp.blink or 0) > 0 then
    -- clignotement de la cible touchee
    sp.blink = sp.blink - elapsed
    if not sp.fading then
      if sp.blink > 0 and math.floor(sp.blink * 16) % 2 == 0 then sp:SetAlpha(0.25) else sp:SetAlpha(1) end
    end
  end
  if sp.fading then
    sp:SetAlpha(math.max(0, sp:GetAlpha() - elapsed * 1.5))
  end
end

local function TweenBox(b, elapsed)
  if b.shown ~= b.target then
    local step = elapsed * 0.6
    if b.shown > b.target then
      b.shown = math.max(b.target, b.shown - step)
    else
      b.shown = math.min(b.target, b.shown + step)
    end
    b:Refresh()
  end
end

local pollTimer = 0
local watcher = CreateFrame("Frame")
watcher:SetScript("OnUpdate", function(self, realElapsed)
  -- vitesse d'animation x1 / x2 / x4 (minuteries du combat + animations)
  local elapsed = realElapsed * animSpeed
  local i = 1
  while i <= #timers do
    local tm = timers[i]
    tm.t = tm.t - elapsed
    if tm.t <= 0 then
      table.remove(timers, i)
      tm.fn()
    else
      i = i + 1
    end
  end
  i = 1
  while i <= #rtimers do
    local tm = rtimers[i]
    tm.t = tm.t - realElapsed
    if tm.t <= 0 then
      table.remove(rtimers, i)
      tm.fn()
    else
      i = i + 1
    end
  end

  if f:IsShown() then
    AnimSprite(enemySprite, elapsed)
    AnimSprite(playerSprite, elapsed)
    TweenBox(enemyBox, elapsed)
    TweenBox(playerBox, elapsed)
    if fxShown > 0 or #fxActive > 0 then FXUpdate(elapsed) end
    SFX.Tick(realElapsed, elapsed, animSpeed)
    local fly = ballTex.fly
    if fly then
      -- lancer en arc vers la cible, puis petit rebond a l'arrivee
      fly.t = fly.t + elapsed
      local k = math.min(1, fly.t / 0.45)
      local x = fly.x0 + (fly.x1 - fly.x0) * k
      local y = fly.y0 + (fly.y1 - fly.y0) * k - math.sin(k * math.pi) * 50
      if k >= 1 then
        local b = fly.t - 0.45
        y = fly.y1 - math.abs(math.sin(b * 12)) * 8 * math.max(0, 1 - b * 3)
        if b > 0.35 then ballTex.fly = nil y = fly.y1 ballTex:SetRotation(0) end
      end
      ballTex:ClearAllPoints()
      ballTex:SetPoint("CENTER", scene, "TOPLEFT", x, -y)
      if ballTex.fly then ballTex:SetRotation(k * 12.5) end
    end
    if ballTex.wobble and ballTex.wobble > 0 then
      ballTex.wobble = ballTex.wobble - elapsed
      ballTex:SetRotation(math.sin(ballTex.wobble * 30) * 0.5)
    end
  end
  if UI.OnTick then UI.OnTick(realElapsed) end

end)

-- ========== Vitesse / mode compact ==========
local function SpeedRefresh()
  speedBtn.text:SetText("x" .. animSpeed)
end
function UI.SetSpeed(v)
  if v ~= 1 and v ~= 2 and v ~= 4 then v = 1 end
  animSpeed = v
  _PF_NS.DB.speed = v
  SpeedRefresh()
end
speedBtn:SetScript("OnClick", function()
  UI.SetSpeed(animSpeed == 1 and 2 or (animSpeed == 2 and 4 or 1))
  GameTooltip:Hide()
end)
function UI.SetCompact(on)
  _PF_NS.DB.compact = on and true or false
  f:SetScale(on and 0.62 or 1)
  compactBtn:SetColor(on and 0.55 or 0.30, on and 0.45 or 0.32, on and 0.20 or 0.40)
end
compactBtn:SetScript("OnClick", function()
  UI.SetCompact(not _PF_NS.DB.compact)
  GameTooltip:Hide()
end)

-- ========== Sauvegarde + commande ==========
local loader = CreateFrame("Frame")
UI.Login = function()
  if _PF_NS.DB.animOn ~= nil then
    animOn = _PF_NS.DB.animOn and true or false
    AnimRefreshButton()
  end
  if _PF_NS.DB.musicOn ~= nil then
    musicOn = _PF_NS.DB.musicOn and true or false
    MusicRefreshButton()
  end
  SFX.SetEnabled(_PF_NS.DB.spriteAnim ~= false)
  local pos = _PF_NS.DB.pos
  if pos then
    f:ClearAllPoints()
    f:SetPoint(pos.p, UIParent, pos.rp, pos.x, pos.y)
  end
  UI.SetSpeed(_PF_NS.DB.speed or 1)
  UI.SetCompact(_PF_NS.DB.compact)
  UI.RefreshClock()
  if UI.OnLogin then UI.OnLogin() end
end

local function Say(t) print("|cffffd100PokeFly|r : " .. t) end
UI.Say = Say
UI.Commande = function(msg)
  msg = msg or ""
  local cmd, rest = string.match(msg, "^%s*(%S*)%s*(.-)%s*$")
  cmd = string.lower(cmd or "")
  if cmd == "animsprite" or cmd == "animsprites" or cmd == "sprites" then
    local on = not SFX.enabled
    if rest == "on" or rest == "1" then on = true elseif rest == "off" or rest == "0" then on = false end
    SFX.SetEnabled(on)
    _PF_NS.DB.spriteAnim = on
    Say("animations des sprites " .. (on and "activées" or "coupées") .. ".")
    return
  end
  if cmd == "evoinfo" then
    local on = (_PF_NS.DB.evoInfo == false)
    if rest == "on" or rest == "1" then on = true elseif rest == "off" or rest == "0" then on = false end
    _PF_NS.DB.evoInfo = on
    if UI.RefreshEvoTags then UI.RefreshEvoTags() end
    Say("prochaine évolution au-dessus des noms (combat) " .. (on and "affichée" or "masquée") .. ".")
    return
  end
  if cmd == "horloge" or cmd == "clock" then
    local on = (_PF_NS.DB.clock == false)
    if rest == "on" or rest == "1" then on = true elseif rest == "off" or rest == "0" then on = false end
    _PF_NS.DB.clock = on
    UI.RefreshClock()
    Say("horloge " .. (on and "affichée" or "masquée") .. ".")
    return
  end
  if cmd == "bw" or cmd == "spritebw" then
    local on = not BW.Enabled()
    if rest == "on" or rest == "1" then on = true elseif rest == "off" or rest == "0" then on = false end
    _PF_NS.DB.bwSprites = on
    local f_, b_, s_, t_ = BW.Stats()
    Say("sprites Noir/Blanc " .. (on and "activés" or "coupés (anciens sprites)") .. " (" .. f_ .. " face, " .. b_ .. " dos, " .. s_ .. " chromatiques, " .. t_ .. " dos chromatiques). Pris en compte à l'affichage suivant (nouveau combat, Pokédex…).")
    return
  end
  if string.find(cmd, "anim") or cmd == "fx" then
    AnimToggle()
    Say("animations d'attaque " .. (animOn and "activées" or "coupées") .. ".")
    return
  end
  if cmd == "vitesse" or cmd == "speed" then
    local v = tonumber(rest)
    UI.SetSpeed(v or (animSpeed == 1 and 2 or (animSpeed == 2 and 4 or 1)))
    Say("vitesse d'animation x" .. animSpeed .. ".")
    return
  end
  if cmd == "compact" then
    UI.SetCompact(not _PF_NS.DB.compact)
    Say("mode compact " .. (_PF_NS.DB.compact and "activé" or "désactivé") .. ".")
    return
  end
  if cmd == "compte" or cmd == "account" then
    if state.inBattle then Say("termine d'abord le combat.") return end
    MON.SetAccountWide(not _PF_NS.DB.useAccount)
    Say(_PF_NS.DB.useAccount and "sauvegarde commune au compte (tous tes personnages partagent le PC)." or "sauvegarde par personnage.")
    if f:IsShown() then ShowIntro() end
    return
  end
  if cmd == "soin" or cmd == "centre" then
    if state.inBattle then Say("impossible pendant un combat.") return end
    MON.HealTeam()
    Say("ton équipe est soignée (Centre Pokémon).")
    return
  end
  if cmd == "verif" or cmd == "verification" or cmd == "triche" then
    -- v6.4 : Pokemon non verifies (signature invalide, valeurs impossibles, marque « Code secret »)
    local n = 0
    for _, m in ipairs(MON.P.box) do
      local why = MON.MonProblem(m)
      if why then
        n = n + 1
        if n <= 12 then Say("non vérifié : " .. (MON.Info(m.sp) and MON.Info(m.sp).name or "?") .. " niv. " .. tostring(m.lvl) .. " — " .. why) end
      end
    end
    if n > 12 then Say("… et " .. (n - 12) .. " autre(s).") end
    Say(n == 0 and ("tous tes Pokémon sont vérifiés (" .. #MON.P.box .. ").") or (n .. " Pokémon non vérifié(s) sur " .. #MON.P.box .. " : interdits en PvP (marqués (!) dans le PC)."))
    return
  end
  if (cmd == "gfx" or cmd == "effets") and UI.Gfx then
    Say("effets graphiques V8 (lumière, ambiance, ombres, barres, nombres de dégâts) " .. (UI.Gfx.Slash(rest) and "activés" or "coupés") .. ".")
    return
  end
  if cmd == "help" or cmd == "aide" then
    Say("/pokefly (menu), dex, pc, sac, boutique, arenes, defi [nom] (défi PvP ; defi debug = diagnostic), ping <nom> (tester si un joueur a PokeFly), vitesse [1|2|4], compact, compte, soin, verif (Pokémon non vérifiés), anim (attaques), animsprite (sprites animés), gfx [on|off] (effets graphiques V8), bw [on|off] (sprites Noir/Blanc), evoinfo [on|off] (prochaine évolution en combat), horloge [on|off]")
    return
  end
  if UI.Slash and UI.Slash(cmd, rest) then return end
  state.dismissed = false
  ShowIntro()
end

math.randomseed(time())
