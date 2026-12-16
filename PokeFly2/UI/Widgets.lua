-- UI/Widgets.lua : composants graphiques modernes style Switch pour WoW Forever 16001
-- (zéro dépendance BackdropTemplate : textures unies propres, compatibles 100% WoW Forever + Lua 5.1).
local _, ns = ...
local W = {}
ns.Widgets = W

local WHITE = "Interface\\Buttons\\WHITE8X8"

function W.SetColor(tex, r, g, b, a)
  if tex.SetColorTexture then
    tex:SetColorTexture(r, g, b, a or 1)
  else
    tex:SetTexture(WHITE)
    tex:SetVertexColor(r, g, b, a or 1)
  end
end

-- Cree un panneau sombre translucide moderne avec fine bordure lumineuse
function W.Panel(parent, w, h, bgR, bgG, bgB, bgA, brdR, brdG, brdB, brdA)
  local f = CreateFrame("Frame", nil, parent)
  if w and h then f:SetSize(w, h) end
  local bg = f:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints(f)
  -- Fond presque opaque : le texte reste lisible quel que soit le decor derriere
  W.SetColor(bg, bgR or 0.06, bgG or 0.08, bgB or 0.13, math.max(0.94, bgA or 0.94))
  f.bg = bg
  -- Contour sombre exterieur, comme le trait des sprites
  local out = f:CreateTexture(nil, "BACKGROUND", nil, -8)
  out:SetPoint("TOPLEFT", f, "TOPLEFT", -2, 2)
  out:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 2, -2)
  W.SetColor(out, 0.02, 0.03, 0.06, 0.95)

  local br, bgc, bb, ba = brdR or 0.28, brdG or 0.62, brdB or 0.92, brdA or 0.55
  local function Edge(p1, p2, ew, eh)
    local t = f:CreateTexture(nil, "BORDER")
    t:SetPoint(p1, f, p1)
    t:SetPoint(p2, f, p2)
    if ew then t:SetWidth(ew) end
    if eh then t:SetHeight(eh) end
    W.SetColor(t, br, bgc, bb, ba)
    return t
  end
  f.edges = {
    Edge("TOPLEFT", "TOPRIGHT", nil, 2),
    Edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 2),
    Edge("TOPLEFT", "BOTTOMLEFT", 2, nil),
    Edge("TOPRIGHT", "BOTTOMRIGHT", 2, nil),
  }
  function f:SetBorderColor(r, g, b, a)
    for _, e in ipairs(self.edges) do W.SetColor(e, r, g, b, a or 0.7) end
  end
  return f
end

-- Cree un bouton moderne cliquable avec teinte personnalisee et survol
function W.Button(parent, w, h, label, r, g, b, onClick)
  local btn = CreateFrame("Button", nil, parent)
  btn:SetSize(w, h)
  btn.baseCol = { r or 0.16, g or 0.24, b or 0.36 }

  local bg = btn:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints(btn)
  W.SetColor(bg, btn.baseCol[1], btn.baseCol[2], btn.baseCol[3], 0.92)
  btn.bg = bg

  local hi = btn:CreateTexture(nil, "HIGHLIGHT")
  hi:SetAllPoints(btn)
  W.SetColor(hi, 1, 1, 1, 0.14)

  local topLine = btn:CreateTexture(nil, "ARTWORK")
  topLine:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0)
  topLine:SetPoint("TOPRIGHT", btn, "TOPRIGHT", 0, 0)
  topLine:SetHeight(2)
  W.SetColor(topLine, 1, 1, 1, 0.30)
  local low = btn:CreateTexture(nil, "ARTWORK")
  low:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 0, 0)
  low:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 0, 0)
  low:SetHeight(3)
  W.SetColor(low, 0, 0, 0, 0.34)

  local txt = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  txt:SetPoint("CENTER", btn, "CENTER", 0, 0)
  if txt.SetFont then pcall(txt.SetFont, txt, "Fonts\\FRIZQT__.TTF", h >= 32 and 15 or (h >= 26 and 14 or 12), "OUTLINE") end
  txt:SetTextColor(1, 1, 1)
  txt:SetText(label or "")
  btn.text = txt

  function btn:SetColor(nr, ng, nb, na)
    self.baseCol = { nr, ng, nb }
    W.SetColor(self.bg, nr, ng, nb, na or 0.92)
  end

  if onClick then btn:SetScript("OnClick", onClick) end
  return btn
end

-- Touche de clavier dessinee : fond clair, lettre sombre
function W.Key(parent, size, letter)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(size, size)
  local function T(sub, r, g, b, x0, y0, x1, y1)
    local t = f:CreateTexture(nil, "BACKGROUND", nil, sub)
    t:SetPoint("TOPLEFT", f, "TOPLEFT", x0, y0)
    t:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", x1, y1)
    W.SetColor(t, r, g, b, 1)
  end
  T(0, 0.02, 0.03, 0.06, -2, 2, 2, -2)
  T(1, 0.62, 0.66, 0.74, 0, 0, 0, 0)
  T(2, 0.97, 0.97, 0.94, 0, 0, 0, 3)
  local fs = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  if fs.SetFont then pcall(fs.SetFont, fs, "Fonts\\FRIZQT__.TTF", math.floor(size * 0.58), "") end
  if fs.SetShadowOffset then fs:SetShadowOffset(0, 0) end
  fs:SetTextColor(0.07, 0.09, 0.16)
  fs:SetPoint("CENTER", f, "CENTER", 0, 1)
  fs:SetText(letter)
  f.text = fs
  return f
end

-- Aucun texte sous 12 : les petites tailles d'origine etaient illisibles en 1440p
local SIZES = { [10] = 12, [11] = 12, [12] = 13, [13] = 14, [14] = 15 }
-- Texte stylise
function W.Text(parent, size, text, r, g, b)
  local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  if fs.SetFont then
    pcall(fs.SetFont, fs, "Fonts\\FRIZQT__.TTF", SIZES[size or 13] or size, "OUTLINE")
  end
  fs:SetTextColor(r or 1, g or 1, b or 1)
  fs:SetText(text or "")
  return fs
end

-- Barre de progression fluide (PV ou XP)
function W.Bar(parent, w, h, r, g, b)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(w, h)
  local bg = f:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints(f)
  W.SetColor(bg, 0.12, 0.14, 0.18, 0.95)
  local fill = f:CreateTexture(nil, "ARTWORK")
  fill:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
  fill:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 1)
  fill:SetWidth(math.max(1, w - 2))
  W.SetColor(fill, r or 0.24, g or 0.85, b or 0.36, 1)
  f.fill, f.maxW = fill, w - 2

  function f:SetFrac(frac, autoHpColor)
    frac = math.max(0, math.min(1, frac or 0))
    self.fill:SetWidth(math.max(1, self.maxW * frac))
    if frac <= 0.001 then self.fill:Hide() else self.fill:Show() end
    if autoHpColor then
      if frac > 0.5 then W.SetColor(self.fill, 0.24, 0.86, 0.36, 1)
      elseif frac > 0.22 then W.SetColor(self.fill, 0.96, 0.78, 0.16, 1)
      else W.SetColor(self.fill, 0.94, 0.24, 0.22, 1) end
    end
  end
  return f
end

-- Apercu 2D d'un Pokemon 3D dans une icone / carte UI (utilise nos TGA Poke3D\pNNN !)
function W.PokeIcon(parent, size)
  local tex = parent:CreateTexture(nil, "ARTWORK")
  tex:SetSize(size, size)
  function tex:SetSpecies(sp, shiny)
    local spec = ns.Types.PokeSpriteSpec(sp, false, shiny)
    local path = ns.Path and ns.Path(spec.tex) or ("Interface\\AddOns\\PokeFly2\\Media\\" .. spec.tex)
    self:SetTexture(path)
    self:SetVertexColor(spec.r, spec.g, spec.b, 1)
  end
  return tex
end
