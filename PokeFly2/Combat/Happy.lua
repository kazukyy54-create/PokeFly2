-- Repris de l'addon PokeFly par combat_pokefly.py : ne pas modifier ici.
-- v6.4 : plus aucune table globale : les modules de PokeFly vivent dans l'espace prive de l'addon (local _, ns = ...)
local _PF_ADDON, _PF_NS = ...
_PF_NS = _PF_NS.PF   -- espace du combat (Combat\Espace.lua)
local PokeFlyMon, PokeFlyUI = _PF_NS.Mon or {}, _PF_NS.UI or {}
_PF_NS.Mon = PokeFlyMon
_PF_NS.UI = PokeFlyUI
-- PokeFly v6.1 : jauge de bonheur (coeur + barre 0-255, repere au seuil 220)
PokeFlyUI = PokeFlyUI or {}
local UI = PokeFlyUI

local MON = PokeFlyMon


local HEART = "Interface\\AddOns\\PokeFly\\Sprites\\heart"

-- g.width = largeur de la barre (sans le coeur)
function UI.MakeHappyGauge(parent, width, height, showText)
  local g = CreateFrame("Frame", nil, parent)
  height = height or 6
  g.barW = width
  g.barH = height
  g:SetSize(width + height * 2 + 6, height * 2 + 2)
  g.heart = g:CreateTexture(nil, "OVERLAY")
  g.heart:SetTexture(HEART)
  g.heart:SetSize(height * 2 + 2, height * 2 + 2)
  g.heart:SetPoint("LEFT", g, "LEFT", 0, 0)
  g.bg = g:CreateTexture(nil, "ARTWORK")
  g.bg:SetPoint("LEFT", g.heart, "RIGHT", 3, 0)
  g.bg:SetSize(width + 2, height + 2)
  g.bg:SetColorTexture(0.10, 0.10, 0.13, 1)
  g.fill = g:CreateTexture(nil, "OVERLAY")
  g.fill:SetPoint("LEFT", g.bg, "LEFT", 1, 0)
  g.fill:SetSize(1, height)
  g.mark = g:CreateTexture(nil, "OVERLAY", nil, 2)
  g.mark:SetSize(1, height + 4)
  g.mark:SetPoint("LEFT", g.bg, "LEFT", 1 + math.floor(width * MON.HAPPY_MARK / 255 + 0.5), 0)
  g.mark:SetColorTexture(0.95, 0.95, 0.95, 0.9)
  if showText ~= false then
    g.text = g:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    g.text:SetPoint("LEFT", g.bg, "RIGHT", 5, 0)
  end
  g:EnableMouse(true)
  g:SetScript("OnEnter", function(self)
    local m = self.mon
    if not m then return end
    local h = MON.Happy(m)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Bonheur : " .. h .. " / 255", 1, 0.65, 0.8)
    GameTooltip:AddLine(MON.HappyMood(h), 1, 1, 1)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Pour l'augmenter :", 0.8, 0.9, 1)
    GameTooltip:AddLine("+" .. MON.HAPPY_PER_LEVEL .. " à chaque niveau gagné", 0.85, 0.85, 0.85)
    GameTooltip:AddLine("+" .. MON.HAPPY_PER_WIN .. " par combat gagné (Pokémon non K.O.)", 0.85, 0.85, 0.85)
    GameTooltip:AddLine(MON.HAPPY_KO .. " quand il est K.O.", 0.85, 0.85, 0.85)
    local need = MON.HappyNeed(m.sp)
    if need then
      GameTooltip:AddLine(" ")
      if h >= need then
        GameTooltip:AddLine("Assez de bonheur pour évoluer : il évoluera en montant de niveau.", 1, 0.82, 0.25)
      else
        GameTooltip:AddLine("Repère blanc : " .. need .. " de bonheur pour évoluer (en montant de niveau).", 1, 0.82, 0.25)
      end
    else
      GameTooltip:AddLine(" ")
      GameTooltip:AddLine("Repère blanc : " .. MON.HAPPY_MARK .. " (seuil des évolutions par bonheur).", 0.7, 0.7, 0.75)
    end
    GameTooltip:Show()
  end)
  g:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return g
end

function UI.SetHappyGauge(g, m)
  if not g then return end
  g.mon = m
  if not m then g:Hide() return end
  local h = MON.Happy(m)
  local w = math.floor(g.barW * h / 255 + 0.5)
  g.fill:SetWidth(math.max(1, w))
  if w < 1 then g.fill:Hide() else g.fill:Show() end
  local r, gg, b = MON.HappyColor(h)
  g.fill:SetColorTexture(r, gg, b, 1)
  g.heart:SetVertexColor(r, gg, b)
  if g.text then g.text:SetText(tostring(h)) end
  g:Show()
end
