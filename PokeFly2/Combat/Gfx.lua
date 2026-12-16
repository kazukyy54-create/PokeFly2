-- Repris de l'addon PokeFly par combat_pokefly.py : ne pas modifier ici.
-- Gfx.lua : moteur graphique de PokeFly V8 (charge apres PokeFly.lua, avant Panels.lua).
-- Purement visuel : rien ici ne touche au combat, a l'aleatoire du PvP ni a la sauvegarde (seul _PF_NS.DB.gfx est lu).
--   * lumiere selon l'heure (aube, crepuscule, nuit) et vignette sur le decor ;
--   * particules d'ambiance selon le decor (feuilles, lucioles, poussiere, bulles, nuages, braises, neige) ;
--   * ombres sous les Pokemon, aura des legendaires, transition d'entree en combat (eclair, volets, glissade) ;
--   * barres de PV : couleur continue, trainee de degats, apercu des soins, reflet, alerte PV bas ; barre d'XP animee ;
--   * nombres de degats flottants (critique en dore), secousse de la scene ;
--   * trainee coloree de la Ball, etoiles de capture, etincelles des chromatiques, poussiere au K.O., eclat de niveau.
-- Textures : Sprites\gfx_*.tga (tools\gfx_textures.py, creations originales). /pokefly gfx [on|off] pour tout couper.
local _PF_ADDON, _PF_NS = ...
_PF_NS = _PF_NS.PF   -- espace du combat (Combat\Espace.lua)
local UI = _PF_NS.UI
if type(UI) ~= "table" or not UI.scene or type(UI.gfxRefs) ~= "table" then return end
local MON = _PF_NS.Mon

local G = {}
UI.Gfx = G
local R = UI.gfxRefs
local scene = UI.scene
local DIR = "Interface\\AddOns\\PokeFly\\Sprites\\"
local SW, SH = 500, 250
local sin, cos, max, min, random, pi, abs = math.sin, math.cos, math.max, math.min, math.random, math.pi, math.abs

local function On() return type(_PF_NS.DB) ~= "table" or _PF_NS.DB.gfx ~= false end
G.On = On

local function Tex(parent, layer, sub, file, add)
  local t = parent:CreateTexture(nil, layer, nil, sub)
  if file then t:SetTexture(DIR .. file) end
  if add then t:SetBlendMode("ADD") end
  return t
end

-- centre d'un sprite dans la scene (origine en haut a gauche, y vers le bas) : meme calcul que PokeFly.lua
local function Center(sp)
  local w, h = sp:GetWidth(), sp:GetHeight()
  if sp.pt == "TOPRIGHT" then return SW + sp.x - w / 2 + (sp.gfxDX or 0), -sp.y + h / 2 + 8 end
  return sp.x + w / 2 + (sp.gfxDX or 0), SH - sp.y - h / 2 + 4
end
G.Center = Center

local function Place(t, x, y)
  t:ClearAllPoints()
  t:SetPoint("CENTER", scene, "TOPLEFT", x, -y)
end

local function Ease(k) k = min(1, max(0, k)) return 1 - (1 - k) * (1 - k) * (1 - k) end

local LEGEND = {}
for _, id in ipairs({ 144, 145, 146, 150, 151, 243, 244, 245, 249, 250, 251, 377, 378, 379, 380, 381, 382, 383, 384, 385, 386 }) do LEGEND[id] = true end
G.LEGEND = LEGEND
-- Pokemon qui flottent : ombre plus petite et plus claire
local LEVITATE = {}
for _, id in ipairs({ 81, 82, 92, 93, 94, 109, 110, 200, 201, 292, 329, 330, 337, 338, 343, 344, 351, 355, 358, 374, 375, 380, 381, 385 }) do LEVITATE[id] = true end
local TYPE_RGB = {
  Normal = { 0.95, 0.92, 0.80 }, Fire = { 1, 0.45, 0.15 }, Water = { 0.30, 0.55, 1 }, Grass = { 0.40, 0.90, 0.35 },
  Electric = { 1, 0.90, 0.20 }, Ice = { 0.60, 0.95, 1 }, Fighting = { 0.95, 0.35, 0.25 }, Poison = { 0.75, 0.35, 0.90 },
  Ground = { 0.90, 0.75, 0.40 }, Flying = { 0.70, 0.75, 1 }, Psychic = { 1, 0.40, 0.70 }, Bug = { 0.65, 0.80, 0.20 },
  Rock = { 0.80, 0.70, 0.40 }, Ghost = { 0.55, 0.40, 0.85 }, Dragon = { 0.50, 0.35, 1 }, Dark = { 0.50, 0.35, 0.45 },
  Steel = { 0.75, 0.80, 0.90 },
}
local function HasType(p, ty)
  if p and p.types then for i = 1, #p.types do if p.types[i] == ty then return true end end end
  return false
end

-- ===================== calques =====================
-- haut : particules et nombres (au-dessus des sprites, des attaques et des boites) ; rideau : transition d'entree
local top = CreateFrame("Frame", nil, scene)
top:SetAllPoints(scene)
top:SetFrameLevel(scene:GetFrameLevel() + 20)
G.top = top
local cover = CreateFrame("Frame", nil, scene)
cover:SetAllPoints(scene)
cover:SetFrameLevel(scene:GetFrameLevel() + 30)

-- lumiere du decor (sous les sprites : les Pokemon restent lisibles la nuit)
local light = Tex(scene, "BACKGROUND", 5)
light:SetAllPoints(scene)
light:Hide()
local skyGlow = Tex(scene, "BACKGROUND", 5, "gfx_grad")
skyGlow:SetPoint("TOPLEFT", scene, "TOPLEFT", 0, 0)
skyGlow:SetPoint("TOPRIGHT", scene, "TOPRIGHT", 0, 0)
skyGlow:SetHeight(150)
skyGlow:Hide()
local vig = Tex(scene, "BACKGROUND", 6, "gfx_vignette")
vig:SetAllPoints(scene)
vig:SetAlpha(0.5)
local mood = Tex(scene, "BORDER", 7)     -- voile gris apres une defaite
mood:SetAllPoints(scene)
mood:SetColorTexture(0.05, 0.06, 0.12, 1)
mood:SetAlpha(0)
mood:Hide()

-- { voile r, g, b, a, lueur du ciel r, g, b, a }
local TOD = {
  dawn = { 1.00, 0.78, 0.72, 0.06, 1.00, 0.62, 0.55, 0.30 },
  dusk = { 1.00, 0.55, 0.22, 0.08, 1.00, 0.45, 0.15, 0.38 },
  night = { 0.05, 0.08, 0.25, 0.30, 0.02, 0.03, 0.16, 0.42 },
}
local INDOOR = { cave = true, volcano = true, night = true }   -- decor deja sombre ou souterrain : pas de lumiere du jour
function G.Period(h)
  if h >= 6 and h < 8 then return "dawn" end
  if h >= 8 and h < 17 then return "day" end
  if h >= 17 and h < 19 then return "dusk" end
  return "night"
end
local function Hour() return (MON and MON.LocalHour and MON.LocalHour()) or 12 end

local function UpdateLight()
  local per = G.Period(Hour())
  G.period = per
  local c = TOD[per]
  local bgOn = R.bgTex and R.bgTex:IsShown()
  vig:SetShown(On())
  vig:SetAlpha((G.bg == "cave" or G.bg == "night" or per == "night") and 0.7 or 0.5)
  if not On() or not c or INDOOR[G.bg or ""] then light:Hide() skyGlow:Hide() return end
  light:SetColorTexture(c[1], c[2], c[3], c[4])
  light:Show()
  skyGlow:SetVertexColor(c[5], c[6], c[7])
  skyGlow:SetAlpha(bgOn and c[8] or c[8] * 0.7)
  skyGlow:Show()
end
G.UpdateLight = UpdateLight

-- ===================== particules d'ambiance =====================
local AMB = {
  grass = { file = "gfx_leaf", n = 6, col = { 0.62, 0.88, 0.40 }, vx = { 14, 30 }, vy = { -4, 8 }, size = { 7, 11 }, spin = 2.5, sway = 8, a = 0.85 },
  forest = { file = "gfx_leaf", n = 8, col = { 0.50, 0.75, 0.28 }, vx = { -8, 8 }, vy = { 12, 24 }, size = { 7, 12 }, spin = 2, sway = 16, a = 0.9 },
  cave = { file = "gfx_mote", n = 12, col = { 1, 0.88, 0.65 }, vx = { -4, 4 }, vy = { -4, 3 }, size = { 4, 7 }, twinkle = 2, a = 0.6, add = true },
  sea = { file = "gfx_mote", n = 10, col = { 0.80, 0.95, 1 }, vx = { -4, 4 }, vy = { -16, -7 }, size = { 3, 7 }, sway = 6, a = 0.6, add = true, zone = { 130, 250 } },
  sky = { file = "gfx_cloud", n = 4, col = { 1, 1, 1 }, vx = { 7, 15 }, vy = { 0, 0 }, size = { 60, 100 }, a = 0.45, asp = 0.5, zone = { 8, 105 } },
  volcano = { file = "gfx_mote", n = 14, col = { 1, 0.55, 0.15 }, vx = { -6, 6 }, vy = { -34, -14 }, size = { 4, 7 }, sway = 10, twinkle = 6, a = 0.95, add = true },
  night = { file = "gfx_mote", n = 10, col = { 0.75, 1, 0.45 }, vx = { -9, 9 }, vy = { -7, 7 }, size = { 7, 10 }, twinkle = 1.5, wander = true, a = 1, add = true },
  ice = { file = "gfx_snow", n = 16, col = { 1, 1, 1 }, vx = { -10, 4 }, vy = { 16, 32 }, size = { 5, 9 }, spin = 1.5, sway = 10, a = 0.9 },
}
G.AMB = AMB
local amb, ambTex = {}, {}
local function Rnd(r) return r[1] + (r[2] - r[1]) * random() end

local function SetAmbience(key)
  local cfg = AMB[key]
  if cfg and (key == "grass" or key == "forest") and G.period == "night" then cfg = AMB.night end   -- lucioles la nuit
  G.ambCfg = (On() and cfg) or nil
  for i = 1, #ambTex do ambTex[i]:Hide() end
  for i = #amb, 1, -1 do amb[i] = nil end
  cfg = G.ambCfg
  if not cfg then return end
  for i = 1, cfg.n do
    local t = ambTex[i]
    if not t then t = Tex(scene, "BORDER", 2) ambTex[i] = t end
    t:SetTexture(DIR .. cfg.file)
    t:SetBlendMode(cfg.add and "ADD" or "BLEND")
    t:SetVertexColor(cfg.col[1], cfg.col[2], cfg.col[3])
    local s = Rnd(cfg.size)
    t:SetSize(s, s * (cfg.asp or 1))
    local z = cfg.zone or { 0, SH }
    amb[i] = { tex = t, x = random() * SW, y = Rnd(z), vx = Rnd(cfg.vx), vy = Rnd(cfg.vy), ph = random() * 6.28, rot = random() * 6.28 }
    t:Show()
  end
end
G.SetAmbience = SetAmbience

local function TickAmbience(dt, now)
  local cfg = G.ambCfg
  if not cfg then return end
  local z = cfg.zone or { -12, SH + 12 }
  for i = 1, #amb do
    local p = amb[i]
    if cfg.wander then
      p.vx = max(cfg.vx[1], min(cfg.vx[2], p.vx + (random() - 0.5) * 40 * dt))
      p.vy = max(cfg.vy[1], min(cfg.vy[2], p.vy + (random() - 0.5) * 40 * dt))
    end
    p.x = p.x + (p.vx + (cfg.sway or 0) * sin(now * 1.3 + p.ph)) * dt
    p.y = p.y + p.vy * dt
    if p.x > SW + 30 then p.x = -30 elseif p.x < -30 then p.x = SW + 30 end
    if p.y > z[2] + 12 then p.y = z[1] - 10 p.x = random() * SW
    elseif p.y < z[1] - 12 then p.y = z[2] + 10 p.x = random() * SW end
    local a = cfg.a
    if cfg.twinkle then a = a * (0.45 + 0.55 * (0.5 + 0.5 * sin(now * cfg.twinkle + p.ph))) end
    p.tex:SetAlpha(a)
    if cfg.spin then p.tex:SetRotation(p.rot + now * cfg.spin * ((i % 2 == 0) and 1 or -1)) end
    Place(p.tex, p.x, p.y)
  end
end

-- ===================== ombres et auras =====================
local function SpriteFx(sp, shadowW, shadowH)
  local st = { base = 0.55 }
  st.shadow = Tex(scene, "BORDER", 0, "gfx_shadow")
  st.shadow:SetPoint("CENTER", sp, "BOTTOM", 0, 8)
  st.shadow:SetSize(shadowW, shadowH)
  st.w, st.h = shadowW, shadowH
  st.shadow:Hide()
  st.aura = Tex(scene, "BORDER", 1, "gfx_aura", true)
  st.aura:Hide()
  st.twinkle = 2
  sp.gfx = st
  return st
end
SpriteFx(R.enemySprite, 104, 22)
SpriteFx(R.playerSprite, 124, 26)

local function TickSprite(sp, dt, now)
  local st = sp.gfx
  local vis = On() and sp:IsShown()
  if st.gone then st.gone = st.gone + dt end
  local fade = st.gone and max(0, 1 - st.gone / 0.45) or 1
  local a = vis and (sp:GetAlpha() or 1) * fade or 0
  if a <= 0.01 then st.shadow:Hide() st.aura:Hide() return end
  st.shadow:SetAlpha(st.base * a)
  st.shadow:Show()
  local x, y = Center(sp)
  if st.legend then
    local c = st.col or TYPE_RGB.Normal
    local s = 235 + 14 * sin(now * 2.2)
    st.aura:SetVertexColor(c[1], c[2], c[3])
    st.aura:SetAlpha((0.62 + 0.2 * sin(now * 3.1)) * a)
    st.aura:SetSize(s, s)
    Place(st.aura, x, y)
    st.aura:Show()
    -- energie qui monte autour du legendaire
    st.rise = (st.rise or 0) - dt
    if st.rise <= 0 and a > 0.5 then
      st.rise = 0.18
      G.Spawn("gfx_mote", x + (random() - 0.5) * 110, y + 40 + random() * 20, { add = true, r = c[1], g = c[2], b = c[3],
        vy = -45 - random() * 30, life = 1.1, s0 = 9, s1 = 3, a0 = 0.9, a1 = 0, sway = 10 })
    end
  else
    st.aura:Hide()
  end
  if st.shiny then
    st.twinkle = st.twinkle - dt
    if st.twinkle <= 0 then
      st.twinkle = 1.6 + random() * 1.6
      G.Spawn("gfx_star", x + (random() - 0.5) * 80, y + (random() - 0.5) * 80,
        { add = true, r = 1, g = 0.95, b = 0.6, life = 0.7, s0 = 6, s1 = 18, a0 = 1, a1 = 0, vr = 3 })
    end
  end
end

-- ===================== particules d'effets (pool) =====================
local parts, pool = {}, {}
G.parts = parts
function G.Spawn(file, x, y, o)
  if not On() or #parts >= 100 then return nil end
  local t = table.remove(pool)
  if not t then t = top:CreateTexture(nil, "OVERLAY") end
  local path = file:find("\\", 1, true) and file or (DIR .. file)
  if t.path ~= path then t:SetTexture(path) t.path = path end
  t:SetBlendMode(o.add and "ADD" or "BLEND")
  t:SetVertexColor(o.r or 1, o.g or 1, o.b or 1)
  t:SetRotation(0)
  t:Hide()
  local p = { tex = t, x = x, y = y, vx = o.vx or 0, vy = o.vy or 0, grav = o.grav or 0, drag = o.drag or 0,
    life = o.life or 0.6, age = -(o.delay or 0), s0 = o.s0 or 16, s1 = o.s1 or o.s0 or 16, a0 = o.a0 or 1, a1 = o.a1 or 0,
    rot = o.rot or 0, vr = o.vr or 0, asp = o.asp or 1, sway = o.sway }
  parts[#parts + 1] = p
  return p
end

local function TickParts(dt)
  local i = 1
  while i <= #parts do
    local p = parts[i]
    p.age = p.age + dt
    if p.age >= p.life then
      p.tex:Hide()
      pool[#pool + 1] = p.tex
      table.remove(parts, i)
    else
      if p.age >= 0 then
        local k = p.age / p.life
        p.vy = p.vy + p.grav * dt
        if p.drag > 0 then local d = max(0, 1 - p.drag * dt) p.vx, p.vy = p.vx * d, p.vy * d end
        p.x = p.x + (p.vx + (p.sway and p.sway * sin(p.age * 7 + p.s0) or 0)) * dt
        p.y = p.y + p.vy * dt
        local s = p.s0 + (p.s1 - p.s0) * k
        local a = p.a0 + (p.a1 - p.a0) * k
        if p.age < 0.06 then a = a * p.age / 0.06 end
        p.tex:SetSize(max(1, s), max(1, s * p.asp))
        p.tex:SetAlpha(max(0, min(1, a)))
        if p.vr ~= 0 or p.rot ~= 0 then p.tex:SetRotation(p.rot + p.vr * p.age) end
        Place(p.tex, p.x, p.y)
        p.tex:Show()
      end
      i = i + 1
    end
  end
end

local function Burst(file, x, y, n, o)
  for i = 1, n do
    local a = (i / n) * 2 * pi + random() * 0.4
    local v = (o.speed or 80) * (0.7 + random() * 0.6)
    G.Spawn(file, x + cos(a) * (o.r0 or 0), y + sin(a) * (o.r0 or 0), {
      add = o.add, r = o.r, g = o.g, b = o.b, vx = cos(a) * v, vy = sin(a) * v + (o.up or 0), grav = o.grav, drag = o.drag or 2,
      life = (o.life or 0.7) * (0.8 + random() * 0.4), s0 = o.s0, s1 = o.s1, a0 = o.a0 or 1, a1 = 0, vr = o.vr or 0,
      delay = o.delay, asp = o.asp })
  end
end
G.Burst = Burst

-- ===================== nombres de degats =====================
local nums, numPool = {}, {}
local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local function Number(text, x, y, size, r, g, b)
  if not On() then return end
  local fs = table.remove(numPool)
  if not fs then fs = top:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge") end
  pcall(fs.SetFont, fs, FONT, size, "OUTLINE")
  fs:SetText(text)
  fs:SetTextColor(r, g, b)
  fs:SetShadowOffset(1, -1)
  fs:SetAlpha(1)
  fs:Show()
  nums[#nums + 1] = { fs = fs, x = x + (random() - 0.5) * 16, y = y, age = 0, life = 1.0 }
  Place(fs, x, y)
end
G.Number = Number

local function TickNums(dt)
  local i = 1
  while i <= #nums do
    local n = nums[i]
    n.age = n.age + dt
    if n.age >= n.life then
      n.fs:Hide()
      numPool[#numPool + 1] = n.fs
      table.remove(nums, i)
    else
      local k = n.age / n.life
      n.fs:SetAlpha(k < 0.6 and 1 or (1 - (k - 0.6) / 0.4))
      Place(n.fs, n.x, n.y - 36 * Ease(k * 1.4))
      i = i + 1
    end
  end
end

-- ===================== secousse de la scene =====================
local shake = { t = 0 }
function G.Shake(amp, dur)
  if not On() then return end
  if not shake.p then
    local pt, rel, rp, x, y = scene:GetPoint(1)
    if type(x) ~= "number" or type(y) ~= "number" then return end   -- ancrage inattendu : pas de secousse
    shake.p = { pt, rel, rp, x, y }
  end
  shake.dur = dur
  shake.amp = (shake.t > 0) and max(shake.amp or 0, amp) or amp
  shake.t = dur
end
local function TickShake(dt, now)
  if shake.t <= 0 then return end
  shake.t = shake.t - dt
  local p = shake.p
  scene:ClearAllPoints()
  if shake.t > 0 then
    local k = shake.t / shake.dur
    scene:SetPoint(p[1], p[2], p[3], p[4] + sin(now * 83) * shake.amp * k, p[5] + cos(now * 67) * shake.amp * 0.5 * k)
  else
    scene:SetPoint(p[1], p[2], p[3], p[4], p[5])
    shake.p = nil
  end
end

-- ===================== barres de PV et d'XP =====================
local GREEN, YELLOW, RED = { 0.20, 0.80, 0.30 }, { 0.95, 0.80, 0.10 }, { 0.90, 0.20, 0.20 }
-- memes seuils que la 6.4 (vert > 50 %, jaune > 20 %, rouge), avec un fondu de 10 % autour de chaque seuil
function G.BarColor(f)
  local a, b, k
  if f >= 0.55 then return GREEN[1], GREEN[2], GREEN[3] end
  if f > 0.45 then a, b, k = YELLOW, GREEN, (f - 0.45) / 0.1
  elseif f >= 0.25 then return YELLOW[1], YELLOW[2], YELLOW[3]
  elseif f > 0.15 then a, b, k = RED, YELLOW, (f - 0.15) / 0.1
  else return RED[1], RED[2], RED[3] end
  return a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k
end

local boxes = {}
function G.PaintBar(b)
  local g = b.gfx
  if not g then return end
  if not On() then g.ghost:Hide() g.gloss:Hide() g.shade:Hide() return end
  local r, gg, bb = G.BarColor(b.shown or 0)
  local k = g.pulse or 1
  b.fill:SetColorTexture(r * k, gg * k, bb * k, 1)
  g.gloss:Show()
  g.shade:Show()
end

local function XPFrac(b) return (b.xp and b.BW and b.BW > 0) and min(1, max(0, (b.xp:GetWidth() or 0) / b.BW)) or 0 end

local function SetupBox(b)
  if not b or b.gfx then return end
  local g = { trail = 1, hold = 0, flash = 0 }
  b.gfx = g
  g.ghost = b:CreateTexture(nil, "ARTWORK", nil, 2)
  g.ghost:SetPoint("BOTTOMLEFT", b.fill, "BOTTOMLEFT", 0, 0)
  g.ghost:SetHeight(7)
  g.ghost:SetColorTexture(1, 1, 1, 1)
  g.ghost:Hide()
  g.gloss = b:CreateTexture(nil, "OVERLAY", nil, 3)
  g.gloss:SetPoint("TOPLEFT", b.fill, "TOPLEFT", 0, 0)
  g.gloss:SetPoint("TOPRIGHT", b.fill, "TOPRIGHT", 0, 0)
  g.gloss:SetHeight(3)
  g.gloss:SetColorTexture(1, 1, 1, 0.30)
  g.shade = b:CreateTexture(nil, "OVERLAY", nil, 3)
  g.shade:SetPoint("BOTTOMLEFT", b.fill, "BOTTOMLEFT", 0, 0)
  g.shade:SetPoint("BOTTOMRIGHT", b.fill, "BOTTOMRIGHT", 0, 0)
  g.shade:SetHeight(2)
  g.shade:SetColorTexture(0, 0, 0, 0.20)
  g.flashTex = b:CreateTexture(nil, "OVERLAY", nil, 5)
  g.flashTex:SetAllPoints(b)
  g.flashTex:SetColorTexture(1, 0.85, 0.30, 1)
  g.flashTex:SetBlendMode("ADD")
  g.flashTex:Hide()
  if b.xp then
    g.xpGlow = b:CreateTexture(nil, "OVERLAY", nil, 4)
    g.xpGlow:SetAllPoints(b.xpBG)
    g.xpGlow:SetColorTexture(0.55, 0.85, 1, 1)
    g.xpGlow:SetBlendMode("ADD")
    g.xpGlow:Hide()
  end
  local refresh, setPoke = b.Refresh, b.SetPoke
  b.Refresh = function(self) refresh(self) G.PaintBar(self) end
  b.SetPoke = function(self, p)
    local prevMon, prevLvl, prevFrac = g.mon, g.lvl, g.frac
    setPoke(self, p)
    g.trail, g.hold = self.shown or 0, 0.45
    if self.xp then
      local m = p and p.mon
      local frac = XPFrac(self)
      g.xa = nil
      if m and m == prevMon and On() and prevFrac then
        local lv = (m.lvl or 0) - (prevLvl or 0)
        if lv > 0 or frac > prevFrac + 0.002 then
          g.xa = { cur = prevFrac, to = frac, lvls = min(2, max(0, lv)) }
          self.xp:SetWidth(math.max(0.01, self.BW * prevFrac))
        end
      end
      g.mon, g.lvl, g.frac = m, m and m.lvl, frac
    end
  end
  boxes[#boxes + 1] = b
end
SetupBox(R.enemyBox)
SetupBox(R.playerBox)

local function TickBox(b, dt, now)
  local g = b.gfx
  if not g or not b:IsShown() then return end
  local on = On()
  local shown, target = b.shown or 0, b.target or 0
  -- trainee de degats : reste en place 0,45 s puis rattrape la barre
  if shown >= g.trail then g.trail, g.hold = shown, 0.45
  elseif g.hold > 0 then g.hold = g.hold - dt
  else g.trail = max(shown, g.trail - dt * 0.9) end
  local w = (b.BW or 100) - 2
  if on and target > shown + 0.002 then
    g.ghost:SetColorTexture(0.55, 1, 0.62, 0.55)          -- soin : la barre se remplit vers sa cible
    g.ghost:SetWidth(max(0.01, w * target))
    g.ghost:Show()
  elseif on and g.trail > shown + 0.002 then
    g.ghost:SetColorTexture(1, 0.93, 0.78, 0.9)
    g.ghost:SetWidth(max(0.01, w * g.trail))
    g.ghost:Show()
  else
    g.ghost:Hide()
  end
  -- PV bas : la barre et le cadre battent
  local low = on and shown > 0 and shown <= 0.2
  if low then
    g.pulse = 0.72 + 0.28 * (0.5 + 0.5 * sin(now * 9))
    local k = 0.5 + 0.5 * sin(now * 9)
    b:SetBackdropBorderColor(0.20 + 0.65 * k, 0.22 - 0.05 * k, 0.28 - 0.1 * k, 1)
    g.lowOn = true
    G.PaintBar(b)
  elseif g.lowOn then
    g.lowOn, g.pulse = nil, nil
    b:SetBackdropBorderColor(0.20, 0.22, 0.28, 1)
    G.PaintBar(b)
  end
  -- eclat de montee de niveau
  if g.flash > 0 then
    g.flash = g.flash - dt
    g.flashTex:SetAlpha(max(0, g.flash / 0.7) * 0.45)
    g.flashTex:SetShown(g.flash > 0 and on)
  end
  -- barre d'XP qui se remplit (et repart de zero a chaque niveau)
  local A = g.xa
  if A and b.xp then
    local goal = (A.lvls > 0) and 1 or A.to
    A.cur = min(goal, A.cur + dt * 0.85)
    if A.cur >= goal then
      if A.lvls > 0 then
        A.lvls = A.lvls - 1
        A.cur = 0
        g.xpFlash = 0.5
      else
        g.xa = nil
      end
    end
    b.xp:SetWidth(math.max(0.01, b.BW * A.cur))
  end
  if g.xpGlow and (g.xpFlash or 0) > 0 then
    g.xpFlash = g.xpFlash - dt
    g.xpGlow:SetAlpha(max(0, g.xpFlash / 0.5))
    g.xpGlow:SetShown(g.xpFlash > 0 and on)
  end
end

-- ===================== transition d'entree en combat =====================
local flash = Tex(cover, "ARTWORK", 0)
flash:SetAllPoints(cover)
flash:SetColorTexture(1, 1, 1, 1)
flash:Hide()
local bands = {}
local NB = 10
for i = 1, NB do
  local t = Tex(cover, "OVERLAY", 0)
  t:SetHeight(SH / NB + 1)
  t:Hide()
  bands[i] = t
end
local KIND_RGB = {
  wild = { 0.02, 0.02, 0.04 }, trainer = { 0.04, 0.06, 0.16 }, gym = { 0.24, 0.05, 0.05 }, league = { 0.22, 0.15, 0.02 },
  bonus = { 0.22, 0.15, 0.02 }, pvp = { 0.02, 0.14, 0.16 }, legend = { 0.15, 0.03, 0.24 },
}

local function SlideSprite(sp, dx)
  if (sp.shake or 0) > 0 or (sp.lunge or 0) > 0 then return end
  sp.gfxDX = (dx ~= 0) and dx or nil
  sp:ClearAllPoints()
  sp:SetPoint(sp.pt, scene, sp.pt, sp.x + dx, sp.y)
end

local function TickIntro(dt)
  local I = G.intro
  if not I then return end
  I.t = I.t + dt
  local t = I.t
  if t < 0.26 then
    local k = t / 0.26
    flash:SetAlpha(0.9 * (sin(k * pi * 2) ^ 2) * (1 - k * 0.5))
    flash:Show()
  else
    flash:Hide()
  end
  local k = Ease((t - 0.22) / 0.5)
  for i = 1, NB do
    local b = bands[i]
    local ki = min(1, max(0, k * 1.25 - ((i % 2) * 0.1) - i * 0.012))
    local w = SW * (1 - ki)
    if w < 1 then b:Hide() else b:SetWidth(w) b:Show() end
  end
  local e = Ease((t - 0.18) / 0.62)
  SlideSprite(R.enemySprite, -270 * (1 - e))
  SlideSprite(R.playerSprite, 270 * (1 - e))
  if t >= 0.85 then
    for i = 1, NB do bands[i]:Hide() end
    flash:Hide()
    SlideSprite(R.enemySprite, 0)
    SlideSprite(R.playerSprite, 0)
    G.intro = nil
    if I.legend then
      local x, y = Center(R.enemySprite)
      G.Spawn("gfx_ring", x, y, { add = true, r = 1, g = 0.85, b = 0.5, life = 0.7, s0 = 40, s1 = 260, a0 = 0.9, a1 = 0 })
      G.Shake(4, 0.35)
    end
  end
end

function G.StartIntro(kind, legend)
  if not On() then return end
  local c = KIND_RGB[legend and "legend" or kind] or KIND_RGB.wild
  for i = 1, NB do
    local b = bands[i]
    b:SetColorTexture(c[1], c[2], c[3], 1)
    b:ClearAllPoints()
    local y = -(i - 1) * SH / NB
    if i % 2 == 1 then b:SetPoint("TOPLEFT", cover, "TOPLEFT", 0, y) else b:SetPoint("TOPRIGHT", cover, "TOPRIGHT", 0, y) end
    b:SetWidth(SW)
    b:Show()
  end
  G.intro = { t = 0, legend = legend }
end

-- ===================== crochets appeles par PokeFly.lua =====================
function G.OnBackground(key)
  G.bg = key or "grass"
  mood:SetAlpha(0)
  mood:Hide()
  G.moodTarget = 0
  UpdateLight()
  SetAmbience(G.bg)
end

function G.OnShow(sp, p)
  local st = sp.gfx
  if not st then return end
  st.p, st.gone = p, nil
  st.shiny = p and p.shiny and true or false
  st.legend = p and LEGEND[p.sp] or false
  st.col = p and p.types and TYPE_RGB[p.types[1]] or TYPE_RGB.Normal
  local lev = p and (LEVITATE[p.sp] or HasType(p, "Flying"))
  st.base = lev and 0.32 or 0.55
  st.shadow:SetSize(st.w * (lev and 0.7 or 1), st.h * (lev and 0.7 or 1))
  st.twinkle = 1 + random()
  if not On() or not p then return end
  local x, y = Center(sp)
  G.Spawn("gfx_glow", x, y, { add = true, life = 0.35, s0 = 60, s1 = 150, a0 = 0.8, a1 = 0 })
  G.Spawn("gfx_ring", x, y, { add = true, life = 0.45, s0 = 30, s1 = 170, a0 = 0.8, a1 = 0 })
  if p.shiny then
    Burst("gfx_star", x, y, 8, { add = true, r = 1, g = 0.95, b = 0.55, speed = 110, life = 0.9, s0 = 22, s1 = 8, vr = 5, r0 = 10 })
    Burst("gfx_star", x, y, 6, { add = true, r = 0.7, g = 0.9, b = 1, speed = 70, life = 0.8, s0 = 14, s1 = 6, vr = -4, delay = 0.3 })
  end
end

function G.OnBattleStart(kind, battle)
  G.moodTarget = 0
  mood:SetAlpha(0)
  mood:Hide()
  local legend = (battle and battle.legend) or (R.enemySprite.gfx and R.enemySprite.gfx.legend)
  G.StartIntro(kind, legend and true or false)
end

function G.OnDamage(def, dmg, mult, crit)
  if not On() or not def or not dmg or dmg <= 0 then return end
  local sp = (def.side == "enemy") and R.enemySprite or R.playerSprite
  local x, y = Center(sp)
  mult = mult or 1
  if crit then
    Number("-" .. dmg .. " !", x, y - 22, 22, 1, 0.84, 0.18)
    Burst("gfx_star", x, y, 6, { add = true, r = 1, g = 0.9, b = 0.4, speed = 130, life = 0.45, s0 = 18, s1 = 6 })
  elseif mult > 1 then
    Number("-" .. dmg, x, y - 22, 19, 1, 0.55, 0.2)
  elseif mult < 1 then
    Number("-" .. dmg, x, y - 22, 13, 0.78, 0.78, 0.82)
  else
    Number("-" .. dmg, x, y - 22, 16, 1, 1, 1)
  end
  G.Spawn("gfx_glow", x, y, { add = true, life = 0.2, s0 = 90, s1 = 130, a0 = (mult > 1 or crit) and 0.75 or 0.45, a1 = 0 })
  if crit or mult > 1 then G.Shake(crit and 5 or 3, 0.28) end
end

local BALL_RGB = {
  superball = { 0.55, 0.75, 1 }, hyperball = { 1, 0.9, 0.4 }, masterball = { 0.8, 0.5, 1 }, filetball = { 0.4, 0.95, 0.8 },
  faibloball = { 0.6, 1, 0.45 }, bisball = { 1, 0.6, 0.3 }, chronoball = { 1, 0.45, 0.45 }, scubaball = { 0.35, 0.7, 1 },
}
G.BALL_RGB = BALL_RGB
function G.OnBall(it)
  local c = it and BALL_RGB[it.key]
  G.ball = { col = c or { 1, 1, 1 }, acc = 0 }
  if R.ballTex then
    if c and On() then R.ballTex:SetVertexColor(0.55 + 0.45 * c[1], 0.55 + 0.45 * c[2], 0.55 + 0.45 * c[3]) else R.ballTex:SetVertexColor(1, 1, 1) end
  end
end

local function BallPos()
  if not R.ballTex then return nil end
  local _, _, _, x, y = R.ballTex:GetPoint(1)
  if type(x) ~= "number" or type(y) ~= "number" then return nil end
  return x, -y
end

function G.OnCatch(ok)
  local x, y = BallPos()
  local c = (G.ball and G.ball.col) or { 1, 1, 1 }
  G.ball = nil
  if not x or not On() then return end
  if ok then
    for i = -1, 1 do
      G.Spawn("gfx_star", x, y, { add = true, r = 1, g = 0.88, b = 0.35, vx = i * 70, vy = -120, grav = 260, life = 0.95, s0 = 20, s1 = 14, a0 = 1, a1 = 0.3, vr = 6 })
    end
    Burst("gfx_mote", x, y, 10, { add = true, r = c[1], g = c[2], b = c[3], speed = 90, life = 0.6, s0 = 10, s1 = 3 })
  else
    G.Spawn("gfx_glow", x, y, { add = true, life = 0.35, s0 = 30, s1 = 110, a0 = 0.9, a1 = 0 })
    G.Spawn("gfx_ring", x, y, { add = true, r = c[1], g = c[2], b = c[3], life = 0.45, s0 = 20, s1 = 120, a0 = 0.9, a1 = 0 })
  end
end

function G.OnLevelUp(b)
  if not On() or not b or not R.playerBox or R.playerBox.poke ~= b then return end
  local x, y = Center(R.playerSprite)
  G.Spawn("gfx_ring", x, y, { add = true, r = 1, g = 0.85, b = 0.35, life = 0.6, s0 = 40, s1 = 170, a0 = 0.9, a1 = 0 })
  for i = 1, 12 do
    G.Spawn("gfx_star", x + (random() - 0.5) * 90, y + 30 + random() * 20, { add = true, r = 1, g = 0.9, b = 0.45,
      vy = -60 - random() * 40, life = 0.8, s0 = 12, s1 = 6, a0 = 1, a1 = 0, delay = random() * 0.45, sway = 14, vr = 3 })
  end
  local g = R.playerBox.gfx
  if g then g.flash = 0.7 end
end

function G.OnFaint(sp)
  local st = sp and sp.gfx
  if not st then return end
  st.gone = 0
  st.shiny = false
  if not On() then return end
  local x, y = Center(sp)
  y = y + sp:GetHeight() / 2 - 12
  for i = 1, 7 do
    local s = (i % 2 == 0) and 1 or -1
    G.Spawn("gfx_cloud", x + s * random() * 40, y, { r = 0.85, g = 0.80, b = 0.72, vx = s * (20 + random() * 30), vy = -8 - random() * 18,
      life = 0.8, s0 = 16, s1 = 38, a0 = 0.7, a1 = 0, asp = 0.5, drag = 1.5, delay = random() * 0.15 })
  end
end

function G.OnBattleEnd(won, how, kind)
  if not On() then return end
  if won == false then
    G.moodTarget = 0.38
    mood:Show()
  elseif won and how ~= "caught" and (kind == "gym" or kind == "league" or kind == "bonus") then
    -- confettis de victoire (badge, Ligue)
    local COLS = { { 1, 0.3, 0.3 }, { 1, 0.85, 0.2 }, { 0.3, 0.8, 1 }, { 0.5, 1, 0.4 }, { 1, 0.5, 0.9 } }
    for i = 1, 46 do
      local c = COLS[(i % #COLS) + 1]
      G.Spawn("Interface\\Buttons\\WHITE8X8", random() * SW, -10 - random() * 30, { r = c[1], g = c[2], b = c[3],
        vx = (random() - 0.5) * 40, vy = 60 + random() * 60, life = 2.2, s0 = 5, s1 = 5, asp = 0.6, a0 = 1, a1 = 0.6,
        rot = random() * 6, vr = (random() - 0.5) * 12, sway = 30, delay = random() * 0.9 })
    end
  end
end

-- ===================== boucle =====================
local now = 0
local lightAcc = 0
top:SetScript("OnUpdate", function(_, dt)
  dt = min(dt or 0, 0.1)
  now = now + dt
  G.now = now
  TickIntro(dt)
  TickShake(dt, now)
  if On() then TickAmbience(dt, now) end
  TickSprite(R.enemySprite, dt, now)
  TickSprite(R.playerSprite, dt, now)
  for i = 1, #boxes do TickBox(boxes[i], dt, now) end
  local B = G.ball
  if B and R.ballTex and R.ballTex.fly and On() then
    B.acc = B.acc + dt
    if B.acc >= 0.03 then
      B.acc = 0
      local x, y = BallPos()
      if x then G.Spawn("gfx_mote", x, y, { add = true, r = B.col[1], g = B.col[2], b = B.col[3], life = 0.35, s0 = 12, s1 = 3, a0 = 0.8, a1 = 0 }) end
    end
  end
  TickParts(dt)
  TickNums(dt)
  if (G.moodTarget or 0) > 0 then
    local a = mood:GetAlpha() or 0
    if a < G.moodTarget then mood:SetAlpha(min(G.moodTarget, a + dt * 0.5)) end
  end
  lightAcc = lightAcc + dt
  if lightAcc > 30 then
    lightAcc = 0
    local per = G.period
    UpdateLight()
    if per ~= G.period then SetAmbience(G.bg or "grass") end
  end
end)

-- ===================== reglage =====================
function G.Apply()
  local on = On()
  UpdateLight()
  SetAmbience(G.bg or "grass")
  if not on then
    for i = #parts, 1, -1 do parts[i].tex:Hide() pool[#pool + 1] = parts[i].tex parts[i] = nil end
    for i = #nums, 1, -1 do nums[i].fs:Hide() numPool[#numPool + 1] = nums[i].fs nums[i] = nil end
    mood:Hide()
    G.moodTarget = 0
    if G.intro then G.intro.t = 10 TickIntro(0) end
  end
  for i = 1, #boxes do
    local b = boxes[i]
    if b.gfx then b.gfx.lowOn = true end   -- remet le cadre et la couleur au prochain passage
    if b.Refresh then b:Refresh() end
  end
end

function G.Slash(rest)
  local on = not On()
  if rest == "on" or rest == "1" then on = true elseif rest == "off" or rest == "0" then on = false end
  _PF_NS.DB.gfx = on
  G.Apply()
  return on
end
