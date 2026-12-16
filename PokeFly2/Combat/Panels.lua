-- Repris de l'addon PokeFly par combat_pokefly.py : ne pas modifier ici.
-- v6.4 : plus aucune table globale : les modules de PokeFly vivent dans l'espace prive de l'addon (local _, ns = ...)
local _PF_ADDON, _PF_NS = ...
_PF_NS = _PF_NS.PF   -- espace du combat (Combat\Espace.lua)
local PokeFlyRoster, PokeFlyData, PokeFlyWorld, PokeFlyMon, PokeFlySFX, PokeFlyBW, PokeFlyUI, PokeFlyPvP = _PF_NS.Roster, _PF_NS.Data or {}, _PF_NS.World or {}, _PF_NS.Mon or {}, _PF_NS.SFX or {}, _PF_NS.BW or {}, _PF_NS.UI or {}, _PF_NS.PvP or {}
_PF_NS.Data = PokeFlyData
_PF_NS.World = PokeFlyWorld
_PF_NS.Mon = PokeFlyMon
_PF_NS.SFX = PokeFlySFX
_PF_NS.BW = PokeFlyBW
_PF_NS.UI = PokeFlyUI
_PF_NS.PvP = PokeFlyPvP
-- Panels.lua : ecrans de PokeFly 5 (Pokedex, PC / equipe, Sac, Boutique, Arenes / Ligue, starter,
-- apprentissage d'attaque, evolution, defi PvP). Superposes a la fenetre principale (500 x 400).
local UI = PokeFlyUI
local MON = PokeFlyMon
local MOVES = PokeFlyData.moves
local WORLD = PokeFlyWorld
local R = PokeFlyRoster
local f = UI.f
local Btn = UI.MakeFlatButton
local SFX = PokeFlySFX
local DIR = UI.SPRITE_DIR
local panels = {}
local Panel = {}

local BW = PokeFlyBW
local CELLFIT = { w = 46, h = 46 }
local STARTFIT = { w = 128, h = 128 }
-- v5.2 : sprite Noir/Blanc (planche animee si la texture a un animateur) ; sinon ancien sprite statique.
-- Renvoie true si la planche est deja chromatique (pas de teinte doree a ajouter).
local function SetSprite(tex, sp, back, shiny, fit)
  local ok, native = BW.Set(tex, sp, back, shiny, fit)
  if ok then return native end
  local path = DIR .. R[sp].file .. (back and "_back" or "_front")
  local ok2 = pcall(function() tex:SetTexture(path, nil, nil, "NEAREST") end)
  if not ok2 then tex:SetTexture(path) end
  return false
end

local function TypesText(sp)
  local t = {}
  for i, ty in ipairs(R[sp].types) do t[i] = UI.TYPE_FR[ty] or ty end
  return table.concat(t, " / ")
end

local function NewPanel(key, title, busy)
  local p = CreateFrame("Frame", nil, f, "BackdropTemplate")
  p:SetSize(500, 400)
  p:SetPoint("TOPLEFT", 10, -30)
  p:SetFrameLevel(f:GetFrameLevel() + 40)
  p:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2 })
  p:SetBackdropColor(0.06, 0.07, 0.10, 1)
  p:SetBackdropBorderColor(0.40, 0.42, 0.52, 1)
  p:EnableMouse(true)
  p.title = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  p.title:SetPoint("TOPLEFT", 12, -10)
  p.title:SetTextColor(1.0, 0.85, 0.30)
  p.title:SetText(title)
  p.info = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  p.info:SetPoint("TOPRIGHT", -36, -12)
  p.info:SetTextColor(0.80, 0.82, 0.90)
  p.msg = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  p.msg:SetPoint("BOTTOMLEFT", 12, 8)
  p.msg:SetTextColor(0.95, 0.85, 0.45)
  p.busy = busy
  if not busy then
    local x = Btn(p, 20, 20, 0.60, 0.20, 0.20)
    x:SetPoint("TOPRIGHT", -8, -6)
    x.text:SetText("x")
    x:SetScript("OnClick", function() p:Hide() end)
    p.close = x
  end
  p:Hide()
  panels[key] = p
  return p
end

local function Msg(p, t) p.msg:SetText(t or "") end

local function Label(parent, font, x, y, w, color)
  local s = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
  s:SetPoint("TOPLEFT", x, y)
  if w then s:SetWidth(w) end
  s:SetJustifyH("LEFT")
  if color then s:SetTextColor(color[1], color[2], color[3]) end
  return s
end

function UI.HideOverlays(all)
  for k, p in pairs(panels) do
    if all or not p.busy then p:Hide() end
  end
end
function UI.PanelBusy()
  for _, p in pairs(panels) do
    if p.busy and p:IsShown() then return true end
  end
  return false
end

local function MonLine(m)
  local st = MON.Stats(m)
  local tag = ""
  if m.hp <= 0 then tag = " · K.O." elseif m.st and UI.STATUS_INFO[m.st] then tag = " · " .. UI.STATUS_INFO[m.st].tag end
  return "N." .. m.lvl .. " · " .. m.hp .. "/" .. st.hp .. " PV" .. tag
end
local function MonName(m)
  return R[m.sp].name .. (m.shiny and " *" or "")
end

-- ======================= Pokedex =======================
local dex = NewPanel("dex", "Pokédex")
dex.page, dex.sel = 1, 1
dex.cells = {}
for i = 1, 30 do
  local c = CreateFrame("Button", nil, dex)
  c:SetSize(50, 50)
  local col, row = (i - 1) % 6, math.floor((i - 1) / 6)
  c:SetPoint("TOPLEFT", 10 + col * 52, -34 - row * 52)
  c.bg = c:CreateTexture(nil, "BACKGROUND")
  c.bg:SetAllPoints()
  c.bg:SetColorTexture(0.12, 0.13, 0.18, 1)
  c.img = c:CreateTexture(nil, "ARTWORK")
  c.img:SetPoint("TOPLEFT", 2, -2)
  c.img:SetPoint("BOTTOMRIGHT", -2, 2)
  c.num = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  c.num:SetPoint("TOPLEFT", 2, -2)
  c.ball = UI.MakeEllipse(c, "OVERLAY", 0.90, 0.20, 0.20, 1)
  c.ball:SetSize(8, 8)
  c.ball:SetPoint("BOTTOMRIGHT", -3, 3)
  c.star = c:CreateTexture(nil, "OVERLAY")
  c.star:SetSize(13, 13)
  c.star:SetPoint("TOPRIGHT", -2, -2)
  c.star:SetTexture(DIR .. "star")
  c.star:Hide()
  local hl = c:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(1, 1, 1, 0.15)
  c:SetScript("OnClick", function(self) dex.sel = self.id Panel.DexRefresh() end)
  dex.cells[i] = c
end
dex.prev = Btn(dex, 60, 22, 0.25, 0.30, 0.45)
dex.prev:SetPoint("TOPLEFT", 10, -302)
dex.prev.text:SetText("<")
dex.next = Btn(dex, 60, 22, 0.25, 0.30, 0.45)
dex.next:SetPoint("TOPLEFT", 262, -302)
dex.next.text:SetText(">")
dex.pageText = Label(dex, "GameFontNormalSmall", 120, -308, 120)
dex.pageText:SetJustifyH("CENTER")
dex.prev:SetScript("OnClick", function() dex.page = math.max(1, dex.page - 1) Panel.DexRefresh() end)
local DEX_PAGES = math.ceil(#R / 30)
dex.next:SetScript("OnClick", function() dex.page = math.min(DEX_PAGES, dex.page + 1) Panel.DexRefresh() end)
-- V8 : acces direct aux trois regions (Kanto #1, Johto #152, Hoenn #252)
dex.regions = {}
for i, rg in ipairs({ { "Kanto", 1 }, { "Johto", 152 }, { "Hoenn", 252 } }) do
  local b = Btn(dex, 100, 20, 0.22, 0.26, 0.38)
  b:SetPoint("TOPLEFT", 10 + (i - 1) * 104, -330)
  b.text:SetFontObject("GameFontNormalSmall")
  b.text:SetText(rg[1])
  b.first = rg[2]
  b:SetScript("OnClick", function(self)
    dex.page = math.floor((self.first - 1) / 30) + 1
    dex.sel = self.first
    Panel.DexRefresh()
  end)
  dex.regions[i] = b
end
dex.big = dex:CreateTexture(nil, "ARTWORK")
dex.big:SetSize(128, 128)
dex.big:SetPoint("TOPLEFT", 346, -30)
dex.sfx = SFX.Attach(dex.big, { frame = dex, rel = dex, relPt = "TOPLEFT", x = 410, y = -158, w = 128, h = 128, real = true })
dex.name = Label(dex, "GameFontNormalLarge", 330, -160, 160, { 1, 1, 1 })
dex.badges = UI.MakeBadgeRow(dex, 2, 52, 13, 3)
dex.badges:SetPoint("TOPLEFT", 330, -184)
dex.txt = Label(dex, "GameFontHighlightSmall", 330, -204, 162)
dex.txt:SetSpacing(2)
-- v6.1 : jauge de bonheur du Pokemon possede le plus heureux de cette espece (seulement si possede)
dex.happy = UI.MakeHappyGauge(dex, 60, 6)
dex.happy:SetPoint("TOPLEFT", dex, "TOPLEFT", 330, -372)
dex.happy:Hide()
-- v6.0 : bouton « Chromatique » (voir le Pokemon en version chromatique) + etoile « chromatique capture »
dex.shinyBtn = Btn(dex, 150, 22, 0.30, 0.30, 0.42)
dex.shinyBtn:SetPoint("TOPLEFT", 330, -344)
dex.shinyBtn.text:SetFontObject("GameFontNormalSmall")
dex.shinyBtn.text:SetText("Chromatique")
dex.shinyBtn:SetScript("OnClick", function()
  if dex.shinyBtn.locked then return end
  dex.shinyView = not dex.shinyView
  Panel.DexRefresh()
end)
dex.star = dex:CreateTexture(nil, "OVERLAY")
dex.star:SetSize(18, 18)
dex.star:SetTexture(DIR .. "star")
dex.star:SetPoint("TOPRIGHT", dex, "TOPRIGHT", -10, -162)
dex.star:Hide()
Panel.dex = dex

function Panel.DexRefresh()
  local P = MON.P
  local s, c = MON.DexCount()
  dex.info:SetText("Vus : " .. s .. "   Capturés : " .. c .. " / " .. #R)
  dex.pageText:SetText("Page " .. dex.page .. " / " .. DEX_PAGES)
  for i, b in ipairs(dex.regions) do
    local lo, hi = b.first, (dex.regions[i + 1] and dex.regions[i + 1].first - 1) or #R
    local here = dex.sel >= lo and dex.sel <= hi
    if here then b:SetColor(0.55, 0.42, 0.14) else b:SetColor(0.22, 0.26, 0.38) end
  end
  for i = 1, 30 do
    local id = (dex.page - 1) * 30 + i
    local cell = dex.cells[i]
    if id > #R then
      cell:Hide()
    else
      cell:Show()
      cell.id = id
      cell.num:SetText(string.format("%03d", id))
      local seen, caught = P.dex.seen[id], P.dex.caught[id]
      if seen or caught then
        SetSprite(cell.img, id, false, false, CELLFIT)
        cell.img:SetVertexColor(1, 1, 1)
        cell.img:SetAlpha(1)
      else
        SetSprite(cell.img, id, false, false, CELLFIT)
        cell.img:SetVertexColor(0, 0, 0)
        cell.img:SetAlpha(0.55)
      end
      cell.ball:SetShown(caught and true or false)
      cell.star:SetShown(MON.ShinyCaught(id))
      if id == dex.sel then cell.bg:SetColorTexture(0.35, 0.30, 0.12, 1) else cell.bg:SetColorTexture(0.12, 0.13, 0.18, 1) end
    end
  end
  local id = dex.sel
  local sp = MON.Species(id)
  local seen, caught = P.dex.seen[id], P.dex.caught[id]
  local known = (seen or caught) and true or false
  -- bouton Chromatique : disponible pour tout Pokemon deja vu, grise sinon
  local sb = dex.shinyBtn
  sb.locked = not known
  if not known then
    sb:SetColor(0.18, 0.18, 0.22) sb.text:SetTextColor(0.45, 0.45, 0.50) sb:SetAlpha(0.7)
    sb.text:SetText("Chromatique")
  elseif dex.shinyView then
    sb:SetColor(0.75, 0.58, 0.12) sb.text:SetTextColor(1, 1, 1) sb:SetAlpha(1)
    sb.text:SetText("Chromatique : oui")
  else
    sb:SetColor(0.30, 0.30, 0.42) sb.text:SetTextColor(1, 1, 1) sb:SetAlpha(1)
    sb.text:SetText("Chromatique")
  end
  local wantShiny = known and dex.shinyView and true or false
  local dexNative = SetSprite(dex.big, id, false, wantShiny)
  SFX.SetSpecies(dex.sfx, known and id or nil)
  if dex.lastId ~= id then dex.lastId = id if known then SFX.Enter(dex.sfx, 0.35, true) end end
  if known then
    if wantShiny and not dexNative then
      local tt = UI.ShinyTint(id)
      dex.big:SetVertexColor(tt[1], tt[2], tt[3])
    else
      dex.big:SetVertexColor(1, 1, 1)
    end
    dex.name:SetText(string.format("N° %03d  ", id) .. R[id].name)
    dex.badges:SetTypesFrom(R[id])
    local b = sp.s
    local shinyC = MON.ShinyCaught(id)
    local lines = {
      caught and "|cff66ff66Capturé|r" or "|cffaaaaaaVu, pas encore capturé|r",
      shinyC and "|cffffcc33Chromatique capturé|r" or false,
      "Taux de capture : " .. sp.cr .. " / 255",
      "Croissance : " .. MON.GROWTH_FR[sp.gr] .. " · XP de base " .. sp.xp,
      "PV " .. b[1] .. " · Att " .. b[2] .. " · Déf " .. b[3],
      "Vit " .. b[4] .. " · Spécial " .. b[5],
      MON.EvoText(id),
    }
    local out = {}
    for i = 1, 7 do if lines[i] then out[#out + 1] = lines[i] end end
    dex.txt:SetText(table.concat(out, "\n"))
    -- etoile en haut a droite du panneau de detail (pas de mesure de texte necessaire)
    dex.star:SetShown(shinyC)
    local own = MON.BestOwned(id)
    if own then UI.SetHappyGauge(dex.happy, own) else dex.happy:Hide() end
  else
    dex.big:SetVertexColor(0, 0, 0)
    dex.name:SetText(string.format("N° %03d  ???", id))
    dex.badges:SetTypesFrom(nil)
    dex.txt:SetText("Pas encore rencontré.\nVole au-dessus d'autres zones pour le croiser !")
    dex.star:Hide()
    dex.happy:Hide()
  end
end

-- ======================= PC / equipe =======================
local pc = NewPanel("pc", "PC de Léo · Équipe")
pc.page, pc.sel = 1, nil
pc.team = {}
for i = 1, 6 do
  local b = Btn(pc, 152, 34, 0.18, 0.30, 0.22)
  b:SetPoint("TOPLEFT", 10, -34 - (i - 1) * 37)
  b.text:ClearAllPoints()
  b.text:SetPoint("TOPLEFT", 6, -4)
  b.text:SetFontObject("GameFontNormalSmall")
  b.sub = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.sub:SetPoint("BOTTOMLEFT", 6, 4)
  b:SetScript("OnClick", function(self) if self.uid then pc.sel = self.uid Panel.PCRefresh() end end)
  -- v6.1 : mini jauge de bonheur en bas a droite du bouton d'equipe
  b.happy = UI.MakeHappyGauge(b, 26, 4, false)
  b.happy:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -4, 4)
  b.happy:EnableMouse(false)
  pc.team[i] = b
end
pc.cells = {}
for i = 1, 24 do
  local c = CreateFrame("Button", nil, pc)
  c:SetSize(50, 50)
  local col, row = (i - 1) % 6, math.floor((i - 1) / 6)
  c:SetPoint("TOPLEFT", 172 + col * 52, -34 - row * 52)
  c.bg = c:CreateTexture(nil, "BACKGROUND")
  c.bg:SetAllPoints()
  c.bg:SetColorTexture(0.12, 0.13, 0.18, 1)
  c.img = c:CreateTexture(nil, "ARTWORK")
  c.img:SetPoint("TOPLEFT", 2, -2)
  c.img:SetPoint("BOTTOMRIGHT", -2, 2)
  c.lvl = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  c.lvl:SetPoint("BOTTOMRIGHT", -2, 2)
  c.dot = UI.MakeEllipse(c, "OVERLAY", 0.95, 0.80, 0.15, 1)
  c.dot:SetSize(7, 7)
  c.dot:SetPoint("TOPLEFT", 3, -3)
  local hl = c:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(1, 1, 1, 0.15)
  c:SetScript("OnClick", function(self) if self.uid then pc.sel = self.uid Panel.PCRefresh() end end)
  pc.cells[i] = c
end
pc.prev = Btn(pc, 40, 20, 0.25, 0.30, 0.45)
pc.prev:SetPoint("TOPLEFT", 172, -244)
pc.prev.text:SetText("<")
pc.next = Btn(pc, 40, 20, 0.25, 0.30, 0.45)
pc.next:SetPoint("TOPLEFT", 438, -244)
pc.next.text:SetText(">")
pc.pageText = Label(pc, "GameFontNormalSmall", 220, -248, 210)
pc.pageText:SetJustifyH("CENTER")
pc.prev:SetScript("OnClick", function() pc.page = math.max(1, pc.page - 1) Panel.PCRefresh() end)
pc.next:SetScript("OnClick", function() pc.page = pc.page + 1 Panel.PCRefresh() end)
pc.big = pc:CreateTexture(nil, "ARTWORK")
pc.big:SetSize(72, 72)
pc.big:SetPoint("TOPLEFT", 8, -262)
pc.sfx = SFX.Attach(pc.big, { frame = pc, rel = pc, relPt = "TOPLEFT", x = 44, y = -334, w = 72, h = 72, real = true })
pc.name = Label(pc, "GameFontNormal", 84, -268, 200, { 1, 1, 1 })
pc.txt = Label(pc, "GameFontHighlightSmall", 84, -286, 200)
pc.txt:SetSpacing(2)
pc.moves = Label(pc, "GameFontHighlightSmall", 290, -268, 200)
-- v6.1 : jauge de bonheur du Pokemon selectionne, sous son sprite, au-dessus des boutons
pc.happy = UI.MakeHappyGauge(pc, 44, 6)
pc.happy:SetPoint("TOPLEFT", pc, "TOPLEFT", 12, -337)
pc.moves:SetSpacing(2)
local PCA = {
  { "Équipe +", function(m) if MON.TeamAdd(m.uid) then return "Ajouté à l'équipe." end return "Équipe pleine (6) ou déjà dedans." end },
  { "Retirer", function(m) if MON.TeamRemove(m.uid) then return "Rangé dans le PC." end return "Il faut au moins 1 Pokémon dans l'équipe." end },
  { "Monter", function(m) MON.TeamMove(m.uid, -1) end },
  { "Descendre", function(m) MON.TeamMove(m.uid, 1) end },
  { "Échanger", function(m)
    if MON.InTeam(m.uid) then return "Choisis un Pokémon du PC, puis Échanger avec le slot marqué." end
    local slot = pc.swapSlot or #MON.P.team
    local out = MON.P.team[slot]
    if out and MON.TeamSwap(m.uid, out) then return "Échangé avec le slot " .. slot .. "." end
    return "Échange impossible."
  end },
  { "Soigner", function() MON.HealTeam() return "Centre Pokémon : ton équipe est soignée !" end },
}
pc.actions = {}
for i, a in ipairs(PCA) do
  local b = Btn(pc, 78, 22, 0.22, 0.32, 0.50)
  b:SetPoint("TOPLEFT", 10 + (i - 1) * 81, -352)
  b.text:SetFontObject("GameFontNormalSmall")
  b.text:SetText(a[1])
  b:SetScript("OnClick", function()
    if UI.state.inBattle then Msg(pc, "Pas pendant un combat.") return end
    local m = pc.sel and MON.ByUid(pc.sel)
    if not m and i ~= 6 then Msg(pc, "Choisis d'abord un Pokémon.") return end
    if MON.InTeam(pc.sel or -1) then pc.swapSlot = MON.InTeam(pc.sel) end
    Msg(pc, a[2](m) or "")
    Panel.PCRefresh()
  end)
  pc.actions[i] = b
end

function Panel.PCRefresh()
  local P = MON.P
  pc.info:SetText(#P.box .. " Pokémon · " .. P.money .. " P$")
  local team = MON.TeamMons()
  for i = 1, 6 do
    local b = pc.team[i]
    local m = team[i]
    if m then
      b.uid = m.uid
      b.text:SetText(i .. ". " .. (MON.MonProblem(m) and "|cffff4040(!)|r " or "") .. MonName(m))
      b.sub:SetText(MonLine(m))
      UI.SetHappyGauge(b.happy, m)
      if m.uid == pc.sel then b:SetColor(0.45, 0.40, 0.15) elseif m.hp <= 0 then b:SetColor(0.30, 0.20, 0.20) else b:SetColor(0.18, 0.30, 0.22) end
      b:Enable()
    else
      b.uid = nil
      b.text:SetText(i .. ". —")
      b.sub:SetText("")
      UI.SetHappyGauge(b.happy, nil)
      b:SetColor(0.14, 0.15, 0.18)
    end
  end
  local per = 24
  local pages = math.max(1, math.ceil(#P.box / per))
  if pc.page > pages then pc.page = pages end
  pc.pageText:SetText("Boîte " .. pc.page .. " / " .. pages)
  for i = 1, per do
    local c = pc.cells[i]
    local m = P.box[(pc.page - 1) * per + i]
    if m then
      c:Show()
      c.uid = m.uid
      local nat = SetSprite(c.img, m.sp, false, m.shiny, CELLFIT)
      if m.shiny and not nat then local t = UI.ShinyTint(m.sp) c.img:SetVertexColor(t[1], t[2], t[3]) else c.img:SetVertexColor(1, 1, 1) end
      c.lvl:SetText(MON.MonProblem(m) and ("|cffff4040!|r" .. m.lvl) or m.lvl)
      c.dot:SetShown(MON.InTeam(m.uid) ~= nil)
      if m.uid == pc.sel then c.bg:SetColorTexture(0.35, 0.30, 0.12, 1) else c.bg:SetColorTexture(0.12, 0.13, 0.18, 1) end
    else
      c:Hide()
      c.uid = nil
    end
  end
  local m = pc.sel and MON.ByUid(pc.sel)
  if m then
    pc.big:Show()
    local pcNative = SetSprite(pc.big, m.sp, false, m.shiny)
    SFX.SetSpecies(pc.sfx, m.sp)
    if pc.lastUid ~= m.uid then pc.lastUid = m.uid SFX.Enter(pc.sfx, 0.35, true) end
    if m.shiny and not pcNative then local t = UI.ShinyTint(m.sp) pc.big:SetVertexColor(t[1], t[2], t[3]) else pc.big:SetVertexColor(1, 1, 1) end
    local st = MON.Stats(m)
    local gr = MON.Species(m.sp).gr
    local nxt = (m.lvl >= 100) and 0 or (MON.ExpFor(gr, m.lvl + 1) - m.xp)
    pc.name:SetText(MonName(m) .. "  ·  " .. TypesText(m.sp))
    pc.txt:SetText(MonLine(m) .. "\nXP " .. m.xp .. " · prochain niveau : " .. nxt ..
      "\nAtt " .. st.atk .. " · Déf " .. st.def .. " · Vit " .. st.spe .. " · Spé " .. st.spc ..
      "\nRencontré : " .. (m.met or "?") ..
      (MON.MonProblem(m) and ("\n|cffff5050Non vérifié : " .. MON.MonProblem(m) .. " — interdit en PvP|r") or ""))
    local mv = {}
    for i = 1, #m.moves do
      local d = MOVES[m.moves[i]]
      mv[i] = d.n .. "  |cffaaaaaa" .. (UI.TYPE_FR[d.t] or d.t) .. " · PP " .. (m.pp[i] or 0) .. "/" .. d.pp .. "|r"
    end
    pc.moves:SetText("Attaques :\n" .. table.concat(mv, "\n"))
    UI.SetHappyGauge(pc.happy, m)
  else
    pc.big:Hide()
    pc.name:SetText("Sélectionne un Pokémon")
    pc.txt:SetText("Clique sur un Pokémon de l'équipe (à gauche) ou du PC.\nPoint jaune = dans l'équipe (6 max).")
    pc.moves:SetText("")
    UI.SetHappyGauge(pc.happy, nil)
  end
end

-- ======================= Sac =======================
local bag = NewPanel("sac", "Sac")
bag.rows = {}
bag.page = 1
local BAG_ROWS = 13
for i = 1, BAG_ROWS do
  local b = Btn(bag, 250, 22, 0.18, 0.20, 0.28)
  b:SetPoint("TOPLEFT", 10, -32 - (i - 1) * 24)
  b.text:ClearAllPoints()
  b.text:SetPoint("LEFT", 8, 0)
  b.text:SetFontObject("GameFontNormalSmall")
  b.count = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.count:SetPoint("RIGHT", -8, 0)
  b:SetScript("OnClick", function(self) Panel.BagPick(self.key) end)
  bag.rows[i] = b
end
-- V8 : 24 sortes d'objets -> pages
bag.prev = Btn(bag, 40, 20, 0.25, 0.30, 0.45)
bag.prev:SetPoint("TOPLEFT", 10, -348)
bag.prev.text:SetText("<")
bag.next = Btn(bag, 40, 20, 0.25, 0.30, 0.45)
bag.next:SetPoint("TOPLEFT", 220, -348)
bag.next.text:SetText(">")
bag.pageText = Label(bag, "GameFontNormalSmall", 54, -352, 162)
bag.pageText:SetJustifyH("CENTER")
bag.prev:SetScript("OnClick", function() bag.page = math.max(1, bag.page - 1) Panel.BagRefresh() end)
bag.next:SetScript("OnClick", function() bag.page = bag.page + 1 Panel.BagRefresh() end)
bag.desc = Label(bag, "GameFontHighlightSmall", 272, -34, 216)
bag.targets = {}
for i = 1, 6 do
  local b = Btn(bag, 216, 32, 0.20, 0.40, 0.28)
  b:SetPoint("TOPLEFT", 272, -82 - (i - 1) * 35)
  b.text:ClearAllPoints()
  b.text:SetPoint("TOPLEFT", 6, -4)
  b.text:SetFontObject("GameFontNormalSmall")
  b.sub = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.sub:SetPoint("BOTTOMLEFT", 6, 3)
  b:SetScript("OnClick", function(self) Panel.BagUse(self.uid) end)
  b:Hide()
  bag.targets[i] = b
end

function Panel.BagRefresh()
  local P = MON.P
  bag.info:SetText(P.money .. " P$")
  local owned = {}
  for _, it in ipairs(WORLD.items) do
    if MON.BagCount(it.key) > 0 and (not bag.inBattle or it.kind ~= "stone") then owned[#owned + 1] = it end
  end
  local n = #owned
  local pages = math.max(1, math.ceil(n / BAG_ROWS))
  bag.page = math.max(1, math.min(pages, bag.page or 1))
  local shown = 0
  for i = 1, BAG_ROWS do
    local it = owned[(bag.page - 1) * BAG_ROWS + i]
    local b = bag.rows[i]
    if it then
      shown = shown + 1
      b.key = it.key
      b.text:SetText(it.name)
      b.count:SetText("x" .. MON.BagCount(it.key))
      if bag.pick == it.key then b:SetColor(0.45, 0.40, 0.15) else b:SetColor(0.18, 0.20, 0.28) end
      b:Show()
    else
      b:Hide()
    end
  end
  bag.pageText:SetText(pages > 1 and ("Page " .. bag.page .. " / " .. pages) or "")
  bag.prev:SetShown(pages > 1)
  bag.next:SetShown(pages > 1)
  if n == 0 then bag.desc:SetText("Ton sac est vide. Achète des objets à la Boutique avec tes Poké Dollars (P$) gagnés en combat.") end
  for i = 1, 6 do bag.targets[i]:Hide() end
  local it = bag.pick and MON.ItemByKey(bag.pick)
  if it and MON.BagCount(it.key) > 0 then
    bag.desc:SetText(it.name .. " : " .. it.desc .. (bag.inBattle and "\n(utiliser un objet prend ton tour)" or "\nChoisis le Pokémon :"))
    if not bag.inBattle and it.kind ~= "ball" then
      for i, m in ipairs(MON.TeamMons()) do
        local b = bag.targets[i]
        b.uid = m.uid
        b.text:SetText(MonName(m))
        b.sub:SetText(MonLine(m))
        local ok
        if it.kind == "stone" then
          ok = MON.ItemEvo(m, it.key) ~= nil
        else
          ok = MON.ItemEffect(it, { hp = m.hp, maxhp = MON.Stats(m).hp, status = m.st }) ~= nil
        end
        if ok then b:Enable() b:SetAlpha(1) else b:Disable() b:SetAlpha(0.45) end
        b:Show()
      end
    end
  elseif n > 0 then
    bag.desc:SetText("Choisis un objet.")
  end
end

function Panel.BagPick(key)
  bag.pick = key
  if bag.inBattle then
    bag:Hide()
    UI.BattleItem(key)
    return
  end
  local it = MON.ItemByKey(key)
  if it and it.kind == "ball" then Msg(bag, "Les Balls s'utilisent pendant un combat sauvage.") end
  Panel.BagRefresh()
end

function Panel.BagUse(uid)
  local m = MON.ByUid(uid)
  if not m or not bag.pick then return end
  local ok, txt, to = MON.UseItemOnMon(bag.pick, m)
  if not ok then Msg(bag, txt) Panel.BagRefresh() return end
  if txt == "evo" then
    bag:Hide()
    -- v5.3 : annulable ; l'objet n'est retire qu'a la fin de l'evolution (rendu si annulee)
    MON.BagAdd(bag.pick, 1)
    Panel.ShowEvolution(m, to, true, function() UI.ProcessPending() end, bag.pick)
    return
  end
  Msg(bag, R[m.sp].name .. " " .. txt .. " !")
  Panel.BagRefresh()
end

function UI.OpenBag(inBattle)
  bag.inBattle = inBattle and true or false
  bag.pick = nil
  bag.page = 1
  Msg(bag, inBattle and "Combat : Potions, Rappel, Total Soin et Balls." or "")
  UI.HideOverlays()
  Panel.BagRefresh()
  bag:Show()
end

-- ======================= Boutique =======================
local shop = NewPanel("boutique", "Boutique Pokémon")
-- V8 : onglets Balls / Soins / Evolution (23 objets en vente : une seule liste ne tenait plus dans le panneau)
local SHOP_TABS = { { "Balls", { ball = true } }, { "Soins", { heal = true, revive = true, cure = true } }, { "Évolution", { stone = true } } }
shop.tab = 1
shop.tabs = {}
for i, t in ipairs(SHOP_TABS) do
  local b = Btn(shop, 110, 20, 0.22, 0.26, 0.38)
  b:SetPoint("TOPLEFT", 12 + (i - 1) * 114, -30)
  b.text:SetFontObject("GameFontNormalSmall")
  b.text:SetText(t[1])
  b:SetScript("OnClick", function() shop.tab = i Msg(shop, "") Panel.ShopRefresh() end)
  shop.tabs[i] = b
end
shop.rows = {}
for i = 1, 12 do
  local y = -58 - (i - 1) * 27
  local r = {}
  r.name = Label(shop, "GameFontNormalSmall", 12, y - 5, 120, { 1, 1, 1 })
  r.desc = Label(shop, "GameFontHighlightSmall", 132, y - 1, 190, { 0.70, 0.72, 0.80 })
  r.price = Label(shop, "GameFontNormalSmall", 322, y - 5, 60, { 1.0, 0.85, 0.30 })
  r.own = Label(shop, "GameFontHighlightSmall", 380, y - 5, 30)
  r.b1 = Btn(shop, 36, 20, 0.20, 0.45, 0.30)
  r.b1:SetPoint("TOPLEFT", 410, y)
  r.b1.text:SetFontObject("GameFontNormalSmall")
  r.b1.text:SetText("x1")
  r.b5 = Btn(shop, 36, 20, 0.20, 0.38, 0.45)
  r.b5:SetPoint("TOPLEFT", 450, y)
  r.b5.text:SetFontObject("GameFontNormalSmall")
  r.b5.text:SetText("x5")
  local function buy(q)
    if not r.key then return end
    local it = MON.ItemByKey(r.key)
    local ok, err = MON.Buy(r.key, q)
    Msg(shop, ok and ("Acheté : " .. it.name .. " x" .. q .. ".") or err)
    Panel.ShopRefresh()
  end
  r.b1:SetScript("OnClick", function() buy(1) end)
  r.b5:SetScript("OnClick", function() buy(5) end)
  shop.rows[i] = r
end
function Panel.ShopRefresh()
  local money = MON.P.money
  shop.info:SetText("Argent : " .. money .. " P$")
  for i, b in ipairs(shop.tabs) do
    if i == shop.tab then b:SetColor(0.55, 0.42, 0.14) else b:SetColor(0.22, 0.26, 0.38) end
  end
  local kinds = SHOP_TABS[shop.tab][2]
  local list = {}
  for _, it in ipairs(WORLD.items) do
    if it.price and kinds[it.kind] then list[#list + 1] = it end
  end
  for i, r in ipairs(shop.rows) do
    local it = list[i]
    local parts = { r.name, r.desc, r.price, r.own, r.b1, r.b5 }
    if it then
      r.key = it.key
      r.name:SetText(it.name)
      r.desc:SetText(it.desc)
      r.price:SetText(it.price .. " P$")
      r.own:SetText("x" .. MON.BagCount(it.key))
      r.b1:SetAlpha(money >= it.price and 1 or 0.45)
      r.b5:SetAlpha(money >= it.price * 5 and 1 or 0.45)
      for _, w in ipairs(parts) do w:Show() end
    else
      r.key = nil
      for _, w in ipairs(parts) do w:Hide() end
    end
  end
end

-- ======================= Arenes et Ligue =======================
local gym = NewPanel("arenes", "Arènes et Ligue Pokémon")
-- V8 : trois onglets : Kanto (Rouge / Bleu), Hoenn (Rubis / Saphir / Emeraude, version au choix), Legendaires de Hoenn
gym.tab = 1
gym.rows = {}
local function LevelsText(list)
  local lo, hi = 100, 1
  for i = 2, #list, 2 do
    if list[i] < lo then lo = list[i] end
    if list[i] > hi then hi = list[i] end
  end
  return "N." .. lo .. (hi ~= lo and ("-" .. hi) or "")
end
gym.tabs = {}
for i, name in ipairs({ "Kanto", "Hoenn", "Légendaires" }) do
  local b = Btn(gym, 92, 20, 0.22, 0.26, 0.38)
  b:SetPoint("TOPLEFT", 12 + (i - 1) * 96, -28)
  b.text:SetFontObject("GameFontNormalSmall")
  b.text:SetText(name)
  b:SetScript("OnClick", function() gym.tab = i Msg(gym, "") Panel.GymRefresh() end)
  gym.tabs[i] = b
end
gym.vers = {}
for i, v in ipairs(WORLD.versions) do
  local b = Btn(gym, 62, 20, 0.30, 0.20, 0.20)
  b:SetPoint("TOPLEFT", 300 + (i - 1) * 64, -28)
  b.text:SetFontObject("GameFontNormalSmall")
  b.text:SetText(v.name)
  b.key = v.key
  b:SetScript("OnClick", function(self)
    if MON.SetVersion(self.key) then Msg(gym, "Version : Pokémon " .. v.name .. ".") end
    Panel.GymRefresh()
    if UI.RefreshMenu then UI.RefreshMenu() end
  end)
  gym.vers[i] = b
end
local VERS_COLOR = { rubis = { 0.62, 0.14, 0.16 }, saphir = { 0.14, 0.26, 0.62 }, emeraude = { 0.12, 0.50, 0.26 } }
for i = 1, 13 do
  local y = -54 - (i - 1) * 25 - (i > 8 and 4 or 0)
  local sq = gym:CreateTexture(nil, "ARTWORK")
  sq:SetSize(18, 18)
  sq:SetPoint("TOPLEFT", 12, y - 2)
  local icon = gym:CreateTexture(nil, "ARTWORK", nil, 2)
  icon:SetSize(24, 24)
  icon:SetPoint("TOPLEFT", 9, y + 1)
  icon:Hide()
  local name = Label(gym, "GameFontNormalSmall", 38, y - 1, 250, { 1, 1, 1 })
  local sub = Label(gym, "GameFontHighlightSmall", 38, y - 12, 260, { 0.65, 0.68, 0.78 })
  local st = Label(gym, "GameFontHighlightSmall", 300, y - 6, 116)
  local b = Btn(gym, 70, 21, 0.55, 0.25, 0.20)
  b:SetPoint("TOPLEFT", 418, y)
  b.text:SetFontObject("GameFontNormalSmall")
  b.text:SetText("Défier")
  local row = { sq = sq, icon = icon, name = name, sub = sub, st = st, b = b }
  b:SetScript("OnClick", function()
    if not MON.HasStarter() then Msg(gym, "Choisis d'abord ton starter.") return end
    if row.legend then
      local mon = MON.LegendMon(row.legend)
      if not mon then Panel.GymRefresh() return end
      gym:Hide()
      UI.StartBattle("wild", { mon = mon, legend = true })
      return
    end
    gym:Hide()
    UI.StartBattle(row.kind, { idx = row.idx, region = row.region })
  end)
  gym.rows[i] = row
end
local function GymRow(r, kind, idx, region)
  r.kind, r.idx, r.region, r.legend = kind, idx, region, nil
  r.icon:Hide()
  r.sq:Show()
  local P = MON.P
  local g = MON.GymInfo(kind, idx, region)
  local c = UI.TYPE_COLORS[g.type] or { 0.5, 0.5, 0.5 }
  local list = MON.GymTeamList(kind, idx, region)
  local B, L = MON.Badges(region), MON.League(region)
  local nb = (region == "hoenn") and MON.BadgeCountH() or MON.BadgeCount()
  local open, status
  if kind == "gym" then
    local has = B[idx]
    open = MON.GymUnlocked(idx, region)
    r.name:SetText(g.name .. "  ·  " .. g.badge)
    status = has and "|cff66ff66Badge obtenu|r" or (open and "|cffffcc33Disponible|r" or "|cff888888Verrouillé|r")
    r.b.text:SetText(has and "Revanche" or "Défier")
    if has then r.sq:SetColorTexture(c[1], c[2], c[3], 1) else r.sq:SetColorTexture(0.22, 0.22, 0.26, 1) end
  elseif kind == "bonus" then
    open = (P.leagueH.wins or 0) > 0
    local wins = P.bonusH[idx] or 0
    r.name:SetText(g.name .. "  ·  Défi d'élite")
    status = wins > 0 and ("|cff66ff66Battu " .. wins .. " fois|r") or (open and "|cffffcc33Disponible|r" or "|cff888888Ligue de Hoenn requise|r")
    r.b.text:SetText(wins > 0 and "Revanche" or "Défier")
    r.sq:SetColorTexture(c[1], c[2], c[3], wins > 0 and 1 or 0.35)
  else
    local step = L.step or 0
    open = nb >= 8 and step == idx - 1
    local done = nb >= 8 and step >= idx
    r.name:SetText(g.name .. "  ·  " .. g.title)
    status = done and "|cff66ff66Battu|r" or (open and "|cffffcc33Prochain|r" or "|cff888888" .. (nb < 8 and "8 badges requis" or "En attente") .. "|r")
    r.b.text:SetText("Défier")
    if done then r.sq:SetColorTexture(c[1], c[2], c[3], 1) else r.sq:SetColorTexture(0.22, 0.22, 0.26, 1) end
  end
  r.sub:SetText(g.title .. " · " .. (UI.TYPE_FR[g.type] or g.type) .. " · " .. (#list / 2) .. " Pokémon " .. LevelsText(list))
  r.st:SetText(status)
  return open
end
local function LegendRow(r, x)
  r.kind, r.idx, r.region, r.legend = nil, nil, nil, x.idx
  r.sq:Hide()
  r.icon:Show()
  SetSprite(r.icon, x.sp, false, false, { w = 24, h = 24 })
  r.icon:SetVertexColor(1, 1, 1)
  if not (MON.P.dex.seen[x.sp] or x.caught) then r.icon:SetVertexColor(0, 0, 0) end
  r.name:SetText(R[x.sp].name .. "  ·  " .. x.place)
  r.sub:SetText("N." .. x.lvl .. " · " .. TypesText(x.sp) .. " · " .. x.why .. (x.night and " · la nuit" or ""))
  local status
  if x.caught then status = "|cff66ff66Capturé|r"
  elseif x.open then status = "|cffffcc33Il t'attend...|r"
  elseif x.night and not MON.IsNight() then status = "|cff8899ffRevenir la nuit|r"
  else status = "|cff888888Verrouillé|r" end
  r.st:SetText(status)
  r.b.text:SetText("Affronter")
  return x.open
end
function Panel.GymRefresh()
  local P = MON.P
  for i, b in ipairs(gym.tabs) do
    if i == gym.tab then b:SetColor(0.55, 0.42, 0.14) else b:SetColor(0.22, 0.26, 0.38) end
  end
  local ver = MON.Version()
  for _, b in ipairs(gym.vers) do
    local c = VERS_COLOR[b.key]
    if b.key == ver then b:SetColor(c[1], c[2], c[3]) b:SetAlpha(1) else b:SetColor(c[1] * 0.45, c[2] * 0.45, c[3] * 0.45) b:SetAlpha(0.8) end
    b:SetShown(gym.tab ~= 1)
  end
  local n = 0
  local function Use(fn, ...)
    n = n + 1
    local r = gym.rows[n]
    if not r then return end
    local open = fn(r, ...)
    for _, w in ipairs({ r.name, r.sub, r.st, r.b }) do w:Show() end
    if open then r.b:Enable() r.b:SetAlpha(1) else r.b:Disable() r.b:SetAlpha(0.4) end
  end
  if gym.tab == 1 then
    gym.info:SetText(MON.BadgeCount() .. "/8 badges · Maître " .. (P.league.wins or 0) .. " fois")
    for i = 1, 8 do Use(GymRow, "gym", i, nil) end
    for i = 1, #WORLD.league do Use(GymRow, "league", i, nil) end
    Msg(gym, "Ligue : 5 combats d'affilée (Conseil 4 puis Maître). Une défaite fait recommencer au début.")
  elseif gym.tab == 2 then
    gym.info:SetText("")
    for i = 1, 8 do Use(GymRow, "gym", i, "hoenn") end
    for i = 1, #WORLD.hoenn.league do Use(GymRow, "league", i, "hoenn") end
    if (gym.msg:GetText() or "") == "" then
      Msg(gym, "Hoenn : " .. MON.BadgeCountH() .. "/8 badges · Maître " .. (P.leagueH.wins or 0) .. " fois · équipes de Pokémon " .. MON.VersionName(ver) .. ".")
    end
  else
    gym.info:SetText("")
    for _, x in ipairs(MON.LegendList()) do Use(LegendRow, x) end
    for i, b in ipairs(WORLD.hoenn.bonus) do
      if b.versions[ver] then Use(GymRow, "bonus", i, "hoenn") end
    end
    local roam = MON.Roamer()
    if (gym.msg:GetText() or "") == "" then
      Msg(gym, roam and (R[roam].name .. " erre dans le monde : il peut surgir pendant un vol (N.40).")
        or "Sanctuaires de Hoenn : rencontres uniques, à retenter tant que le Pokémon n'est pas capturé.")
    end
  end
  for i = n + 1, #gym.rows do
    local r = gym.rows[i]
    for _, w in ipairs({ r.sq, r.icon, r.name, r.sub, r.st, r.b }) do w:Hide() end
  end
end

-- ======================= Starter =======================
local starter = NewPanel("starter", "Choisis ton premier Pokémon !", true)
-- V8 : starters des trois regions (Kanto, Johto, Hoenn)
local STARTERS = { { "Kanto", { 1, 4, 7 } }, { "Johto", { 152, 155, 158 } }, { "Hoenn", { 252, 255, 258 } } }
starter.region = 1
starter.cards = {}
starter.tabs = {}
for i, rg in ipairs(STARTERS) do
  local b = Btn(starter, 92, 20, 0.22, 0.26, 0.38)
  b:SetPoint("TOPLEFT", 212 + (i - 1) * 94, -8)
  b.text:SetFontObject("GameFontNormalSmall")
  b.text:SetText(rg[1])
  b:SetScript("OnClick", function() starter.region = i UI.RefreshStarter() end)
  starter.tabs[i] = b
end
for i = 1, 3 do
  local x = 14 + (i - 1) * 160
  local card = {}
  card.bg = starter:CreateTexture(nil, "BACKGROUND", nil, 1)
  card.bg:SetSize(150, 300)
  card.bg:SetPoint("TOPLEFT", x, -40)
  card.img = starter:CreateTexture(nil, "ARTWORK")
  card.img:SetSize(128, 128)
  card.img:SetPoint("TOPLEFT", x + 11, -52)
  card.name = Label(starter, "GameFontNormalLarge", x + 8, -190, 134, { 1, 1, 1 })
  card.name:SetJustifyH("CENTER")
  card.t = Label(starter, "GameFontHighlightSmall", x + 8, -214, 134)
  card.t:SetJustifyH("CENTER")
  card.b = Btn(starter, 120, 30, 0.20, 0.50, 0.30)
  card.b:SetPoint("TOPLEFT", x + 15, -300)
  card.b.text:SetText("Choisir")
  card.b:SetScript("OnClick", function()
    local sp = card.sp
    local m = MON.GiveStarter(sp)
    starter:Hide()
    if m then UI.Say(R[sp].name .. " rejoint ton équipe ! Tu reçois aussi 5 Poké Balls, 3 Potions et 3000 P$.") end
    UI.ShowIntro()
  end)
  starter.cards[i] = card
end
function UI.RefreshStarter()
  for i, b in ipairs(starter.tabs) do
    if i == starter.region then b:SetColor(0.55, 0.42, 0.14) else b:SetColor(0.22, 0.26, 0.38) end
  end
  for i, card in ipairs(starter.cards) do
    local sp = STARTERS[starter.region][2][i]
    card.sp = sp
    local c = UI.TYPE_COLORS[R[sp].types[1]] or { 0.5, 0.5, 0.5 }
    card.bg:SetColorTexture(c[1] * 0.35, c[2] * 0.35, c[3] * 0.35, 1)
    SetSprite(card.img, sp, false, false, STARTFIT)
    card.name:SetText(R[sp].name)
    card.t:SetText(TypesText(sp) .. "\nNiveau 5")
  end
end
local st2 = Label(starter, "GameFontHighlightSmall", 14, -352, 470, { 0.8, 0.8, 0.9 })
st2:SetText("Ton équipe, tes captures, évolutions et niveaux sont sauvegardés (par personnage ; /pokefly compte pour partager entre personnages).")
function UI.ShowStarter()
  UI.HideOverlays()
  if not UI.f:IsShown() then UI.f:Show() end
  UI.RefreshStarter()
  starter:Show()
end

-- ======================= Apprendre une attaque =======================
local learn = NewPanel("learn", "Nouvelle attaque", true)
learn.head = Label(learn, "GameFontNormal", 14, -40, 470, { 1, 1, 1 })
learn.newm = Label(learn, "GameFontHighlightSmall", 14, -64, 470)
learn.btns = {}
for i = 1, 4 do
  local b = Btn(learn, 470, 40, 0.30, 0.30, 0.35)
  b:SetPoint("TOPLEFT", 14, -96 - (i - 1) * 46)
  b.text:ClearAllPoints()
  b.text:SetPoint("TOPLEFT", 10, -6)
  b.sub = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.sub:SetPoint("BOTTOMLEFT", 10, 6)
  b:SetScript("OnClick", function() Panel.LearnDone(i) end)
  learn.btns[i] = b
end
learn.skip = Btn(learn, 470, 32, 0.45, 0.22, 0.22)
learn.skip:SetPoint("TOPLEFT", 14, -290)
learn.skip.text:SetText("Ne pas apprendre")
learn.skip:SetScript("OnClick", function() Panel.LearnDone(nil) end)
local function MoveDesc(d)
  local s = (UI.TYPE_FR[d.t] or d.t) .. " · " .. (d.p > 0 and ("Puissance " .. d.p) or "Statut") .. " · Précision " .. (d.a and (d.a .. " %") or "—") .. " · PP " .. d.pp
  if d.st and UI.STATUS_INFO[d.st] then s = s .. " · " .. UI.STATUS_INFO[d.st].tag .. " " .. (d.ch or 100) .. " %" end
  return s
end
function Panel.ShowLearn(m, moveId, done)
  learn.m, learn.move, learn.done = m, moveId, done
  local d = MOVES[moveId]
  learn.head:SetText(R[m.sp].name .. " veut apprendre " .. d.n .. " !")
  learn.newm:SetText("Mais il connaît déjà 4 attaques. Laquelle oublier ?\nNouvelle : " .. d.n .. " — " .. MoveDesc(d))
  for i = 1, 4 do
    local id = m.moves[i]
    local b = learn.btns[i]
    if id then
      local od = MOVES[id]
      local c = UI.TYPE_COLORS[od.t] or { 0.4, 0.4, 0.4 }
      b:SetColor(c[1] * 0.7, c[2] * 0.7, c[3] * 0.7)
      b.text:SetText("Oublier " .. od.n)
      b.sub:SetText(MoveDesc(od))
      b:Show()
    else
      b:Hide()
    end
  end
  UI.HideOverlays()
  learn:Show()
end
function Panel.LearnDone(slot)
  local m, id = learn.m, learn.move
  learn:Hide()
  if slot and m then
    local old = MOVES[m.moves[slot]].n
    MON.LearnMove(m, id, slot)
    UI.Log("1, 2, 3... Pouf ! " .. R[m.sp].name .. " oublie " .. old .. " et apprend " .. MOVES[id].n .. " !")
  elseif m then
    UI.Log(R[m.sp].name .. " n'a pas appris " .. MOVES[id].n .. ".")
  end
  if learn.done then learn.done() end
end

-- ======================= Evolution (v5.3 : sequence complete facon jeux) =======================
-- Sequence (temps reel, ~10 s, independante de la vitesse x1/x2/x4) :
--   0,0 - 1,3  « Quoi ? X évolue ! », ancienne forme animee
--   1,3 - 2,6  l'ancienne forme devient une silhouette blanche (copies additives blanches synchronisees)
--   2,6 - 7,6  la silhouette alterne ancienne / nouvelle forme de plus en plus vite, avec un tween d'echelle ;
--              etincelles qui montent et convergent, halo + rayons lumineux
--   7,6        flash blanc
--   7,6 - 8,6  la nouvelle forme apparait en couleurs, animee
--   « Félicitations ! X a évolué en Y ! »
-- Annuler (bouton ou clic droit) avant le flash : evolution reportee au prochain niveau (m.evoDeferLvl, sauvegarde) ;
-- pour une pierre / un Fil de Liaison, l'objet est rendu.
-- animsprite off : fondu court (ancienne forme -> nouvelle forme) au lieu de la sequence.
local BW = PokeFlyBW
local evo = NewPanel("evo", "Évolution", true)
local SPRD = UI.SPRITE_DIR
local pi = math.pi
local function clamp01(x) return x < 0 and 0 or (x > 1 and 1 or x) end
local function smooth(x) x = clamp01(x) return x * x * (3 - 2 * x) end

-- durees (s)
local T_WHITE0, T_WHITE1 = 1.3, 2.6      -- passage en silhouette
local T_ALT0, T_FLASH = 2.6, 7.6        -- alternance
local T_REVEAL = 8.6                    -- fin du fondu du flash / pop
local T_END = 10.4                      -- fermeture
local F_FLASH, F_END = 1.6, 3.6         -- mode fondu court (animsprite off)
local NSIL, NRAY, NSPARK = 3, 12, 44

-- calques : fond (halo, rayons) derriere le sprite ; silhouette + etincelles devant
-- ordre : fond du panneau < halo / rayons < sprite < silhouette blanche / etincelles / flash / textes / bouton
local function Layer(n)
  local fr = CreateFrame("Frame", nil, evo)
  fr:SetAllPoints()
  fr:SetFrameLevel(evo:GetFrameLevel() + n)
  return fr
end
evo.bg = Layer(1)
evo.mid = Layer(2)
evo.fg = Layer(4)

evo.halo = evo.bg:CreateTexture(nil, "ARTWORK")
evo.halo:SetTexture(SPRD .. "evo_glow", nil, nil, "LINEAR")
evo.halo:SetBlendMode("ADD")
evo.halo:SetSize(300, 300)
evo.halo:SetPoint("CENTER", evo, "TOP", 0, -146)
evo.halo:Hide()
evo.rays = {}
for i = 1, NRAY do
  local r = evo.bg:CreateTexture(nil, "ARTWORK")
  r:SetTexture(SPRD .. "evo_ray", nil, nil, "LINEAR")
  r:SetBlendMode("ADD")
  r:SetSize(34, 190)
  r:Hide()
  evo.rays[i] = r
end

evo.img = evo.mid:CreateTexture(nil, "ARTWORK")
evo.img:SetSize(192, 192)
evo.img:SetPoint("TOP", evo, "TOP", 0, -50)
evo.sfx = SFX.Attach(evo.img, { frame = evo.mid, rel = evo, relPt = "TOP", x = 0, y = -242, w = 192, h = 192, real = true })

-- silhouette blanche : rectangle blanc dont l'alpha est decoupe par un masque = le sprite lui-meme (meme image de planche).
-- Si le client ne gere pas les masques, repli : copies additives du sprite (silhouette teintee, non blanche pure).
evo.sil = {}
evo.maskOK = false
for i = 1, NSIL do
  local s = evo.fg:CreateTexture(nil, "ARTWORK")
  s:SetAllPoints(evo.img)
  s:SetBlendMode("ADD")
  s:SetColorTexture(1, 1, 1, 1)
  s:Hide()
  evo.sil[i] = s
end
do
  local ok, mask = pcall(function() return evo.fg:CreateMaskTexture() end)
  if ok and mask then
    local ok2 = pcall(function()
      mask:SetAllPoints(evo.img)
      evo.sil[1]:AddMaskTexture(mask)
    end)
    if ok2 then evo.mask = mask evo.maskOK = true end
  end
end
if evo.maskOK then evo.sil[2] = nil evo.sil[3] = nil end
evo.sparks = {}
for i = 1, NSPARK do
  local s = evo.fg:CreateTexture(nil, "OVERLAY")
  s:SetTexture(SPRD .. "evo_spark", nil, nil, "LINEAR")
  s:SetBlendMode("ADD")
  s:Hide()
  evo.sparks[i] = s
end
evo.flash = evo.fg:CreateTexture(nil, "OVERLAY", nil, 6)
evo.flash:SetAllPoints(evo)
evo.flash:SetColorTexture(1, 1, 1, 0)
evo.text = evo.fg:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
evo.text:SetPoint("TOP", 0, -262)
evo.text:SetWidth(470)
evo.hint = evo.fg:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
evo.hint:SetPoint("TOP", 0, -296)
evo.hint:SetTextColor(0.75, 0.77, 0.85)
evo.hint:SetText("Clic droit : annuler l'évolution")
evo.cancel = Btn(evo.fg, 170, 30, 0.45, 0.22, 0.22)
evo.cancel:SetPoint("TOP", 0, -318)
evo.cancel.text:SetText("Annuler (clic droit)")

local function EvoTint(sp, shiny)
  if shiny and not evo.native then local t = UI.ShinyTint(sp) evo.img:SetVertexColor(t[1], t[2], t[3]) else evo.img:SetVertexColor(1, 1, 1) end
end

-- affiche l'espece sp (planche BW animee ou ancien sprite)
local function ShowForm(sp)
  evo.native = SetSprite(evo.img, sp, false, evo.m.shiny)
  SFX.SetSpecies(evo.sfx, sp)
  EvoTint(sp, evo.m.shiny)
end

local function HideFX()
  evo.halo:Hide()
  for i = 1, NRAY do evo.rays[i]:Hide() end
  for _, s in ipairs(evo.sil) do s:Hide() end
  for i = 1, NSPARK do evo.sparks[i]:Hide() end
  evo.flash:SetColorTexture(1, 1, 1, 0)
  evo.sfx.ext = {}
end

-- sons : jingle original PokeFly (Sounds\evolution.mp3) si la musique est activee ; sinon sons generiques du jeu (PlaySound)
local function PlayEvoSound(kind)
  local musicOk = UI.PlayEvoJingle and UI.PlayEvoJingle(kind)
  if not musicOk and PlaySound then
    local ids = (kind == "start") and { 888 } or ((kind == "flash") and { 888, 895 } or { 895 })
    for _, id in ipairs(ids) do pcall(PlaySound, id) end
  end
end

-- ---------- etincelles : montee + convergence vers le Pokemon ----------
local function SparkInit(p, i, t)
  p.born = t
  p.life = 1.3 + math.random() * 0.9
  p.x0 = (math.random() - 0.5) * 440
  p.y0 = -360 - math.random() * 50
  p.sway = 8 + math.random() * 14
  p.ph = math.random() * 2 * pi
  p.size = 12 + math.random() * 12
  p.warm = math.random() < 0.35
end

local function Sparks(t, intensity, cy)
  for i = 1, NSPARK do
    local p = evo.sparks[i]
    local d = p.data
    if not d then d = {} p.data = d SparkInit(d, i, t - math.random() * 1.5) end
    local age = t - d.born
    if age > d.life or age < 0 then SparkInit(d, i, t) age = 0 end
    local k = clamp01(age / d.life)
    -- trajectoire : part du bas, monte et se rapproche du centre du Pokemon
    local ease = k * k
    local x = d.x0 * (1 - ease) + math.sin(d.ph + k * 6) * d.sway * (1 - k)
    local y = d.y0 + (cy - d.y0) * (k ^ 1.4)
    local a = math.sin(k * pi) * intensity
    if a > 0.02 then
      p:ClearAllPoints()
      p:SetPoint("CENTER", evo, "TOP", x, y)
      local sz = d.size * (0.6 + 0.6 * math.sin(k * pi))
      p:SetSize(sz, sz)
      if d.warm then p:SetVertexColor(1, 0.9, 0.55) else p:SetVertexColor(0.85, 0.92, 1) end
      p:SetAlpha(a)
      p:Show()
    else
      p:Hide()
    end
  end
end

-- ---------- rayons + halo ----------
local function Rays(t, intensity)
  if intensity <= 0.01 then
    evo.halo:Hide()
    for i = 1, NRAY do evo.rays[i]:Hide() end
    return
  end
  evo.halo:Show()
  evo.halo:SetAlpha(intensity * (0.55 + 0.2 * math.sin(t * 5)))
  evo.halo:SetVertexColor(1, 0.97, 0.85)
  local rot = t * 0.35
  for i = 1, NRAY do
    local r = evo.rays[i]
    local ang = rot + (i - 1) * 2 * pi / NRAY
    -- la base du rayon est au centre : decalage de la moitie de sa longueur le long de sa direction
    local L = 190 * (0.8 + 0.2 * math.sin(t * 3 + i))
    r:SetSize(30 + 10 * (i % 2), L)
    r:ClearAllPoints()
    -- rotation autour du centre : la direction "haut" de la texture devient (-sin ang, cos ang)
    local ux, uy = -math.sin(ang), math.cos(ang)
    r:SetPoint("CENTER", evo, "TOP", ux * L / 2, -146 + uy * L / 2)
    if r.SetRotation then r:SetRotation(ang) end
    r:SetVertexColor(1, 0.98, 0.9)
    r:SetAlpha(intensity * (0.45 + 0.25 * math.sin(t * 7 + i * 1.7)))
    r:Show()
  end
end

-- ---------- silhouette blanche ----------
local function Silhouette(level)
  local on = level > 0.01
  evo.sfx.ext.sil = on and level or nil
  for i, s in ipairs(evo.sil) do
    if on then
      BW.SyncShadow(evo.maskOK and evo.mask or s, evo.img)
      s:SetAlpha(evo.maskOK and level or level * 0.67)
      s:Show()
    else
      s:Hide()
    end
  end
end

-- ---------- fin de sequence ----------
local function RemovePending()
  local P = MON.P
  for i = #P.pending, 1, -1 do
    local e = P.pending[i]
    if e.k == "evo" and e.uid == evo.m.uid then table.remove(P.pending, i) end
  end
end

local function Commit()
  if evo.committed then return end
  evo.committed = true
  local ev = {}
  local oldName = R[evo.from].name
  local shed = MON.Evolve(evo.m, evo.to, ev)
  if evo.item then MON.BagAdd(evo.item, -1) end
  evo.m.evoDeferLvl = nil
  RemovePending()
  ShowForm(evo.to)
  evo.shown = evo.to
  evo.text:SetText("Félicitations ! Ton " .. oldName .. " a évolué en " .. R[evo.to].name .. " !")
  UI.Log(oldName .. " a évolué en " .. R[evo.to].name .. " !")
  for _, e in ipairs(ev) do
    if e.k == "learn" then UI.Log(R[evo.to].name .. " apprend " .. MOVES[e.move].n .. " !") end
  end
  if shed then   -- V8 : Ningale -> Ninjask : Munja nait dans l'equipe (une Poke Ball utilisee)
    UI.Log("Quoi ? Un " .. R[shed.sp].name .. " est apparu dans ton équipe ! (une Poké Ball utilisée)")
  end
  evo.cancel:Hide()
  evo.hint:Hide()
end

local function Cancel()
  if evo.committed or evo.cancelled then return end
  evo.cancelled = true
  RemovePending()
  if evo.item then
    -- objet non consomme (il n'est retire qu'a la fin de l'evolution)
  else
    evo.m.evoDeferLvl = evo.m.lvl       -- reportee : reproposee au prochain niveau gagne
  end
  ShowForm(evo.from)
  evo.shown = evo.from
  HideFX()
  evo.text:SetText("Hein ? " .. R[evo.from].name .. " n'a pas évolué !" .. (evo.item and " (objet rendu)" or ""))
  evo.cancel:Hide()
  evo.hint:Hide()
  if UI.StopEvoJingle then UI.StopEvoJingle() end
  evo.phase = "cancel"
  evo.t = 0
end
evo.cancel:SetScript("OnClick", function() if evo.cancellable then Cancel() end end)
evo:SetScript("OnMouseUp", function(_, button)
  if button == "RightButton" and evo.cancellable then Cancel() end
end)

-- m : Pokemon ; to : espece cible ; cancellable ; done : suite de la file ; item : objet utilise (pierre) ou nil
function Panel.ShowEvolution(m, to, cancellable, done, item)
  evo.m, evo.to, evo.done, evo.t = m, to, done, 0
  evo.from = m.sp
  evo.item = item
  evo.cancellable = cancellable and true or false
  evo.committed, evo.cancelled = false, false
  evo.short = not SFX.enabled
  evo.phase = "run"
  evo.shown = nil
  evo.sfx.mon = { shiny = m.shiny }
  evo.sfx.ext = {}
  HideFX()
  ShowForm(m.sp)
  evo.shown = m.sp
  evo.text:SetText("Quoi ? " .. R[m.sp].name .. " évolue !")
  evo.cancel:SetShown(evo.cancellable)
  evo.hint:SetShown(evo.cancellable)
  UI.HideOverlays()
  evo:Show()
  PlayEvoSound("start")
end

evo:SetScript("OnUpdate", function(self, el)
  if not self:IsShown() or self.phase ~= "run" and self.phase ~= "cancel" then return end
  if self.phase == "cancel" then
    self.t = self.t + el
    if self.t >= 1.6 then
      self.phase = nil
      self:Hide()
      if self.done then self.done() end
    end
    return
  end
  local spd = 1   -- sequence d'evolution en temps reel (~10 s), independante de la vitesse x1/x2/x4 des combats
  self.t = self.t + el * spd
  local t = self.t

  if self.short then
    -- fondu court : ancienne forme -> blanc -> nouvelle forme
    if t < F_FLASH then
      local k = smooth(t / F_FLASH)
      self.flash:SetColorTexture(1, 1, 1, k)
    else
      if not self.committed then Commit() PlayEvoSound("flash") end
      local k = 1 - smooth((t - F_FLASH) / (F_END - F_FLASH - 1.0))
      self.flash:SetColorTexture(1, 1, 1, clamp01(k))
    end
    if t >= F_END then
      self.phase = nil
      self:Hide()
      if self.done then self.done() end
    end
    return
  end

  -- ----- sequence complete -----
  local white = smooth((t - T_WHITE0) / (T_WHITE1 - T_WHITE0))
  if t >= T_FLASH then white = 0 end
  Silhouette(white)

  -- alternance de plus en plus rapide des silhouettes
  if t >= T_ALT0 and t < T_FLASH then
    local u = (t - T_ALT0) / (T_FLASH - T_ALT0)
    -- indice d'alternance : la duree de chaque forme diminue (0,55 s -> 0,07 s)
    self.altAcc = (self.altAcc or 0) + el * spd * (1.8 + 12 * u * u)
    local idx = math.floor(self.altAcc)
    local show = (idx % 2 == 0) and self.from or self.to
    if self.shown ~= show then
      ShowForm(show)
      self.shown = show
    end
    -- tween d'echelle : la forme change de taille a chaque bascule, avec un leger rebond
    local frac = self.altAcc - idx
    local bounce = math.sin(frac * pi) * 0.10
    self.sfx.ext.pulse = ((idx % 2 == 0) and -0.06 or 0.06) * (0.4 + 0.6 * u) + bounce * 0.5
  else
    self.altAcc = 0
  end

  -- etincelles, halo, rayons
  local fxk = smooth((t - 1.8) / 1.6)
  if t >= T_FLASH then fxk = fxk * (1 - clamp01((t - T_FLASH) / 0.5)) end
  if t < T_FLASH + 0.5 then
    Rays(t, fxk * 0.9)
    Sparks(t, fxk, -146)
  else
    Rays(t, 0)
    for i = 1, NSPARK do self.sparks[i]:Hide() end
  end

  -- flash final puis revelation
  if t >= T_FLASH then
    if not self.committed then
      Commit()
      PlayEvoSound("flash")
      SFX.Enter(self.sfx, 0.6)
      for i = 1, NSPARK do if self.sparks[i].data then self.sparks[i].data.born = -10 end end
    end
    local k
    if t < T_FLASH + 0.25 then k = 1
    else k = 1 - smooth((t - T_FLASH - 0.25) / 0.9) end
    self.flash:SetColorTexture(1, 1, 1, clamp01(k))
    self.cancel:Hide()
    self.hint:Hide()
  end

  if t >= T_END then
    HideFX()
    self.phase = nil
    self:Hide()
    if self.done then self.done() end
  end
end)

-- file d'attente : evolutions puis attaques a apprendre (sauvegardee, reprise a la prochaine ouverture)
function UI.ProcessPending(done)
  if UI.state.inBattle or UI.PanelBusy() then return end
  local P = MON.P
  while #P.pending > 0 do
    local e = P.pending[1]
    local m = MON.ByUid(e.uid)
    if m and e.k == "evo" and m.sp ~= e.to then
      -- v5.3 : l'entree reste dans la file (sauvegardee) jusqu'a la fin ou l'annulation de la sequence
      Panel.ShowEvolution(m, e.to, true, function() UI.ProcessPending(done) end)
      return
    end
    table.remove(P.pending, 1)
    if m then
      if e.k == "learn" and not MON.Knows(m, e.move) then
        if #m.moves < 4 then
          MON.LearnMove(m, e.move)
        else
          Panel.ShowLearn(m, e.move, function() UI.ProcessPending(done) end)
          return
        end
      end
    end
  end
  if done then done() end
end

-- ======================= Defi PvP =======================
local pvp = NewPanel("defi", "Défi PvP (joueurs avec PokeFly)")
pvp.help = Label(pvp, "GameFontHighlightSmall", 14, -40, 470, { 0.8, 0.82, 0.9 })
pvp.help:SetText("Défie un joueur qui a la même version de PokeFly que toi (v" .. (PokeFlyMon and PokeFlyMon.VERSION or "?") .. ") : ton équipe actuelle contre la sienne (PV pleins, sans objets ni XP).\nMessages d'addon en chuchotement (ou groupe / raid si vous êtes groupés). Même royaume ou royaume connecté, même faction.\nTape un nom (Nom ou Nom-Royaume) ou prends le joueur en cible. Le joueur défié doit cliquer sur Accepter.")
pvp.edit = CreateFrame("EditBox", nil, pvp, "InputBoxTemplate")
pvp.edit:SetSize(200, 24)
pvp.edit:SetPoint("TOPLEFT", 20, -104)
pvp.edit:SetAutoFocus(false)
pvp.go = Btn(pvp, 120, 24, 0.55, 0.25, 0.20)
pvp.go:SetPoint("TOPLEFT", 232, -104)
pvp.go.text:SetText("Défier")
pvp.tgt = Btn(pvp, 120, 24, 0.30, 0.30, 0.50)
pvp.tgt:SetPoint("TOPLEFT", 360, -104)
pvp.tgt.text:SetText("Ma cible")
pvp.ping = Btn(pvp, 120, 20, 0.25, 0.30, 0.45)
pvp.ping:SetPoint("TOPLEFT", 232, -130)
pvp.ping.text:SetFontObject("GameFontNormalSmall")
pvp.ping.text:SetText("Tester (ping)")
pvp.status = Label(pvp, "GameFontNormal", 14, -156, 470, { 1, 0.9, 0.5 })
pvp.accept = Btn(pvp, 140, 30, 0.20, 0.50, 0.30)
pvp.accept:SetPoint("TOPLEFT", 80, -200)
pvp.accept.text:SetText("Accepter")
pvp.decline = Btn(pvp, 140, 30, 0.50, 0.22, 0.22)
pvp.decline:SetPoint("TOPLEFT", 280, -200)
pvp.decline.text:SetText("Refuser")
pvp.rec = Label(pvp, "GameFontHighlightSmall", 14, -260, 470)
local function Challenge(name)
  if not PokeFlyPvP then return end
  local ok, err = PokeFlyPvP.Challenge(name)
  Msg(pvp, ok and "" or err)
  Panel.PvPRefresh()
end
pvp.go:SetScript("OnClick", function() Challenge(pvp.edit:GetText()) end)
pvp.ping:SetScript("OnClick", function()
  if not PokeFlyPvP then return end
  local ok, err = PokeFlyPvP.Ping(pvp.edit:GetText())
  Msg(pvp, ok and "Ping envoyé : la réponse s'affiche dans le chat." or err)
end)
pvp.tgt:SetScript("OnClick", function()
  local n = UnitIsPlayer and UnitIsPlayer("target") and UnitName("target")
  if n and UnitFullName then
    -- Nom-Royaume si le joueur est d'un autre royaume (necessaire pour chuchoter)
    local nm, realm = UnitFullName("target")
    if nm and realm and realm ~= "" then n = nm .. "-" .. realm end
  end
  if not n then Msg(pvp, "Aucun joueur en cible.") return end
  pvp.edit:SetText(n)
  Challenge(n)
end)
pvp.accept:SetScript("OnClick", function() if PokeFlyPvP then PokeFlyPvP.Accept() end Panel.PvPRefresh() end)
pvp.decline:SetScript("OnClick", function() if PokeFlyPvP then PokeFlyPvP.Decline() end Panel.PvPRefresh() end)
function Panel.PvPRefresh()
  local V = PokeFlyPvP
  local P = MON.P
  pvp.rec:SetText("Bilan PvP : " .. P.stats.pvpWins .. " victoire(s), " .. P.stats.pvpLosses .. " défaite(s).")
  local inc = V and V.incoming
  pvp.accept:SetShown(inc ~= nil)
  pvp.decline:SetShown(inc ~= nil)
  if inc then
    pvp.status:SetText(inc.from .. " te défie ! (" .. inc.n .. " Pokémon) — refus automatique dans " .. math.max(0, math.ceil(30 - (inc.age or 0))) .. " s")
  elseif V and V.cur then
    pvp.status:SetText(V.StatusText())
  else
    pvp.status:SetText("Aucun défi en cours.")
  end
end
function UI.PvPPanelRefresh() if pvp:IsShown() then Panel.PvPRefresh() end end
function UI.ShowPvPPanel()
  if UI.state.inBattle then return end
  if not UI.f:IsShown() then UI.ShowIntro() end
  UI.HideOverlays()
  Panel.PvPRefresh()
  pvp:Show()
end

-- ======================= Ouverture des ecrans =======================
local REFRESH = { dex = Panel.DexRefresh, pc = Panel.PCRefresh, boutique = Panel.ShopRefresh, arenes = Panel.GymRefresh, defi = Panel.PvPRefresh }
function UI.OpenPanel(key)
  if key == "sac" then
    if UI.state.inBattle then return end
    if not UI.f:IsShown() then UI.ShowIntro() end
    UI.OpenBag(false)
    return
  end
  if UI.state.inBattle then UI.Say("termine d'abord le combat.") return end
  if not MON.HasStarter() then UI.ShowStarter() return end
  if not UI.f:IsShown() then UI.ShowIntro() end
  local p = panels[key]
  if not p then return end
  UI.HideOverlays()
  Msg(p, "")
  if key == "dex" then Panel.dex.shinyView = false end   -- v6.0 : la vue chromatique repart en normal a chaque ouverture
  if REFRESH[key] then REFRESH[key]() end
  p:Show()
end

local SLASH = { dex = "dex", pokedex = "dex", pc = "pc", equipe = "pc", sac = "sac", boutique = "boutique", shop = "boutique", arenes = "arenes", arene = "arenes", ligue = "arenes" }
function UI.Slash(cmd, rest)
  if SLASH[cmd] then UI.OpenPanel(SLASH[cmd]) return true end
  if cmd == "defi" or cmd == "pvp" then
    if rest and string.lower(string.match(rest, "^(%S*)") or "") == "debug" and PokeFlyPvP then
      PokeFlyPvP.DebugReport(string.match(rest, "^%S+%s*(.-)$"))
    elseif rest and rest ~= "" and PokeFlyPvP then
      local ok, err = PokeFlyPvP.Challenge(rest)
      if not ok then UI.Say(err) end
    else
      UI.OpenPanel("defi")
    end
    return true
  end
  if cmd == "ping" and PokeFlyPvP then
    local ok, err = PokeFlyPvP.Ping(rest)
    if not ok then UI.Say(err) end
    return true
  end
  if cmd == "accepter" and PokeFlyPvP then PokeFlyPvP.Accept() return true end
  if cmd == "refuser" and PokeFlyPvP then PokeFlyPvP.Decline() return true end
  return false
end
UI.Panels = Panel
UI.panels = panels
