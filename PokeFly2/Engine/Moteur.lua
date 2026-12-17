-- MoteurFly 4.5 : moteur graphique 3D haute performance pour addons WoW Forever (Interface 16001).
-- Repere : x a droite, y devant, h en haut. Cap (yaw) en radians, sens horaire, 0 = vers +y. Tangage (pitch) optionnel.
-- Ordre : ciel -> eau animee -> reflets -> sol -> brume/ombres/decals/lumieres -> objets tries -> meteo -> post-traitement -> etiquettes 3D.
local ADDON, ns = ...
local sin, cos, tan, atan2, sqrt, floor, ceil, max, min, abs, pi, random =
  math.sin, math.cos, math.tan, math.atan2, math.sqrt, math.floor, math.ceil, math.max, math.min, math.abs, math.pi, math.random
local TWO_PI = 2 * pi

local E = {}
E.__index = E
local MF = { VERSION = "4.5-PF2", Engine = E }
ns.M = MF

local DIR = "Interface\\AddOns\\" .. (type(ADDON) == "string" and ADDON or "PokeFly2") .. "\\Media\\"
local LAYERS = { "BACKGROUND", "BORDER", "ARTWORK", "OVERLAY" }
local NEAR = 8
local NFRAMES, NSLOTS = 16, 1024        -- 16 cadres x 4 calques x 16 sous-niveaux

-- Qualite : epaisseur des bandes du sol, portee, portee herbe, reflets, ombres, detail, nuages, brume, lissage, decoupage, particules
local QUALITY = {
  { name = "Basse",   strip = 5.2, far = 480, grass = 0,   parts = 40,  split = 1 },
  { name = "Moyenne", strip = 3.8, far = 620, grass = 160, cast = true, detail = true, wind = true, edge = 150, parts = 90,  split = 2 },
  { name = "Haute",   strip = 2.9, far = 740, grass = 225, reflect = true, cast = true, detail = true, wind = true, fog = true, smooth = true, edge = 300, parts = 150, split = 5 },
  { name = "Ultra",   strip = 2.1, far = 820, grass = 300, reflect = true, cast = true, detail = true, wind = true, fog = true, smooth = true, clouds = true, edge = 460, parts = 240, split = 8 },
}
E.QUALITY = QUALITY

local PATH_CACHE = {}
local function Path(f)
  local p = PATH_CACHE[f]
  if not p then
    p = f:find("^Interface\\") and f or (DIR .. f)
    PATH_CACHE[f] = p
  end
  return p
end
local HAS_REPEAT, HAS_NEAREST = nil, nil

-- ===================== style pixel =====================
-- Chaque image qui existe dans Media\\Retro est remplacee par sa version basse resolution, affichee sans flou.
-- Les variantes de taille (_p, _m) et d'ombre (_o) d'une meme image menent toutes a cette version unique.
local RETRO = ns.RETRO or {}
local STYLE = { pixel = true }
MF.STYLE = STYLE
local RMAP = setmetatable({}, { __index = function(t, k)
  local v = false
  if RETRO[k] then v = "Retro\\" .. k
  else
    local base, suf = k:match("^(.-)(_[pmo1])$")
    if base and RETRO[base] and (suf ~= "_1" or base:find("^monde") or base == "eau" or base == "reflets") then v = "Retro\\" .. base end
  end
  t[k] = v
  return v
end })
local function Repeat(t, file)
  local r = STYLE.pixel and RMAP[file]
  local p = Path(r or file)
  if r and pcall(t.SetTexture, t, p, "REPEAT", "REPEAT", "NEAREST") then return end
  if HAS_REPEAT == nil then
    HAS_REPEAT = pcall(t.SetTexture, t, p, "REPEAT", "REPEAT")
    if not HAS_REPEAT then t:SetTexture(p) end
  elseif HAS_REPEAT then
    t:SetTexture(p, "REPEAT", "REPEAT")
  else
    t:SetTexture(p)
  end
end
local function SetTexNearest(t, file)
  local p = Path(file)
  if HAS_NEAREST == nil then
    HAS_NEAREST = pcall(t.SetTexture, t, p, nil, nil, "NEAREST")
    if not HAS_NEAREST then t:SetTexture(p) end
  elseif HAS_NEAREST then
    t:SetTexture(p, nil, nil, "NEAREST")
  else
    t:SetTexture(p)
  end
end
local function InitTex(t)
  t.mCr, t.mCg, t.mCb, t.mAl = 1, 1, 1, 1
  t.mW, t.mH, t.mGrad, t.mAnc, t.mBent, t.mRot = -1, -1, false, 0, 0, 0
  t.mX, t.mY, t.mBx = -1e9, -1e9, 0
  t.mG1, t.mG2, t.mG3, t.mG4, t.mG5, t.mG6 = 0, 0, 0, 0, 0, 0
  t.mTcN, t.mT1, t.mT2, t.mT3, t.mT4 = 0, 0, 0, 0, 0
  t.mAdd, t.mOn, t.mLayer, t.mSub, t.mFile, t.mMode = false, true, "ARTWORK", 0, "", -1
  return t
end
local function Lerp(a, b, k) return a + (b - a) * k end
local function Clamp(v) return v < 0 and 0 or (v > 1 and 1 or v) end
local function Smooth(t)
  if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end
  if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
end

local LOD = ns.LOD or {}
local function HasLod(tex)
  if not tex then return false end
  if LOD[tex] then return true end
  return tex:sub(1, 7) == "Poke3D\\"
end
local MID = ns.MID or {}
local FOG_ALIAS = ns.FOG_ALIAS or { arbre = "arbre_fog" }
local VAR = setmetatable({}, {
  __index = function(t, k)
    local v = { p = k .. "_p", m = k .. "_m", b = FOG_ALIAS[k] or (k .. "_b"), o = k .. "_o" }
    t[k] = v
    return v
  end
})

-- ===================== cache d'etat sur les textures =====================
local function SetColor(t, r, g, b)
  if t.mGrad or not t.mCr or abs(t.mCr - r) > 0.0012 or abs(t.mCg - g) > 0.0012 or abs(t.mCb - b) > 0.0012 then
    t:SetVertexColor(r, g, b)
    t.mCr, t.mCg, t.mCb, t.mGrad = r, g, b, false
  end
end
local function SetGrad(t, mode, r1, g1, b1, r2, g2, b2, c1, c2)
  if t.mGrad ~= mode
    or abs(t.mG1 - r1) > 0.003 or abs(t.mG2 - g1) > 0.003 or abs(t.mG3 - b1) > 0.003
    or abs(t.mG4 - r2) > 0.003 or abs(t.mG5 - g2) > 0.003 or abs(t.mG6 - b2) > 0.003 then
    c1.r, c1.g, c1.b, c2.r, c2.g, c2.b = r1, g1, b1, r2, g2, b2
    t:SetGradient(mode == 2 and "VERTICAL" or "HORIZONTAL", c1, c2)
    t.mGrad, t.mG1, t.mG2, t.mG3, t.mG4, t.mG5, t.mG6 = mode, r1, g1, b1, r2, g2, b2
  end
end
local function SetAlpha(t, a)
  if a < 0 then a = 0 elseif a > 1 then a = 1 end
  local oa = t.mAl
  if not oa or abs(oa - a) > 0.0012 then
    t:SetAlpha(a)
    t.mAl = a
  end
end
local function SetTC4(t, a, b, c, d)
  if t.mTcN ~= 4 or t.mT1 ~= a or t.mT2 ~= b or t.mT3 ~= c or t.mT4 ~= d then
    t:SetTexCoord(a, b, c, d)
    t.mTcN, t.mT1, t.mT2, t.mT3, t.mT4 = 4, a, b, c, d
  end
end
local function SetTC8(t, x1, y1, x2, y2, x3, y3, x4, y4)
  t:SetTexCoord(x1, y1, x2, y2, x3, y3, x4, y4)
  t.mTcN = 8
end
local function SetRot(t, r)
  r = r or 0
  local cur = t.mRot or 0
  if abs(cur - r) > 0.0005 then
    t:SetRotation(r)
    t.mRot = r
  end
end
local function SetSizeC(t, w, h)
  if t.mW ~= w or t.mH ~= h then
    t:SetSize(w, h)
    t.mW, t.mH = w, h
  end
end

-- ===================== reserve de textures =====================
local function Take(f, file, layer, sub, add, mode) -- mode : nil normal, 1 = repetee, 2 = pixels nets
  local n = f.used + 1
  f.used = n
  local t = f.pool[n]
  if not t then
    t = InitTex(f:CreateTexture(nil, "ARTWORK"))
    Smooth(t)
    f.pool[n] = t
  end
  local md = mode or 0
  local r = STYLE.pixel and RMAP[file]
  if r then
    if md == 0 then file, md = r, 2 else md = md + 2 end
  end
  if t.mFile ~= file or t.mMode ~= md then
    if md == 1 or md == 3 then Repeat(t, file)
    elseif md == 2 then SetTexNearest(t, file)
    else t:SetTexture(Path(file)) end
    t.mFile, t.mMode = file, md
  end
  if t.mLayer ~= layer or t.mSub ~= sub then
    t:SetDrawLayer(layer, sub)
    t.mLayer, t.mSub = layer, sub
  end
  add = add or false
  if t.mAdd ~= add then
    t:SetBlendMode(add and "ADD" or "BLEND")
    t.mAdd = add
  end
  if t.mRot ~= 0 then t:SetRotation(0) t.mRot = 0 end
  if not t.mOn then t:Show() t.mOn = true end
  return t
end

local function Flush(f)
  local pool = f.pool
  for i = f.used + 1, #pool do
    local t = pool[i]
    if not t.mOn then break end
    t:Hide()
    t.mOn = false
  end
  local n = f.used
  f.used = 0
  return n
end

-- Expose les utilitaires partages pour Effets.lua
ns.Path, ns.Repeat, ns.Lerp, ns.Clamp, ns.Smooth = Path, Repeat, Lerp, Clamp, Smooth
ns.SetColor, ns.SetAlpha, ns.SetTC4, ns.SetTC8, ns.SetRot, ns.SetSizeC = SetColor, SetAlpha, SetTC4, SetTC8, SetRot, SetSizeC
ns.Take, ns.Flush, ns.NEAR, ns.LAYERS, ns.LOD, ns.VAR = Take, Flush, NEAR, LAYERS, LOD, VAR

function E:Rect(t, x, y, w, h, bendX)
  local bent = t.mBent
  if bendX and bendX ~= 0 then
    if bent == 2 then
      t:SetVertexOffset(2, 0, 0)
      t:SetVertexOffset(4, 0, 0)
      t:SetVertexOffset(1, bendX, 0)
      t:SetVertexOffset(3, bendX, 0)
      t.mBent, t.mBx = 1, bendX
    elseif bent ~= 1 or abs(t.mBx - bendX) > 0.22 then
      t:SetVertexOffset(1, bendX, 0)
      t:SetVertexOffset(3, bendX, 0)
      t.mBent, t.mBx = 1, bendX
    end
  elseif bent == 1 then
    t:SetVertexOffset(1, 0, 0)
    t:SetVertexOffset(3, 0, 0)
    t.mBent, t.mBx = 0, 0
  elseif bent == 2 then
    t:SetVertexOffset(1, 0, 0)
    t:SetVertexOffset(2, 0, 0)
    t:SetVertexOffset(3, 0, 0)
    t:SetVertexOffset(4, 0, 0)
    t.mBent, t.mBx = 0, 0
  end
  if t.mAnc ~= 1 then
    t:ClearAllPoints()
    t.mAnc = 1
    t:SetPoint("TOPLEFT", self.root, "TOPLEFT", x, -y)
    t.mX, t.mY = x, y
  elseif abs(t.mX - x) > 0.04 or abs(t.mY - y) > 0.04 then
    t:SetPoint("TOPLEFT", self.root, "TOPLEFT", x, -y)
    t.mX, t.mY = x, y
  end
  SetSizeC(t, w, h)
end

-- quadrilatere libre : haut gauche, haut droit, bas droit, bas gauche
function E:Quad(t, ax, ay, bx, by, cx, cy, dx, dy)
  local x0 = ax < bx and ax or bx
  if cx < x0 then x0 = cx end
  if dx < x0 then x0 = dx end
  local x1 = ax > bx and ax or bx
  if cx > x1 then x1 = cx end
  if dx > x1 then x1 = dx end
  local y0 = ay < by and ay or by
  if cy < y0 then y0 = cy end
  if dy < y0 then y0 = dy end
  local y1 = ay > by and ay or by
  if cy > y1 then y1 = cy end
  if dy > y1 then y1 = dy end
  if x1 - x0 < 0.5 then x1 = x0 + 0.5 end
  if y1 - y0 < 0.5 then y1 = y0 + 0.5 end
  if t.mAnc ~= 1 then
    t:ClearAllPoints()
    t.mAnc = 1
    t:SetPoint("TOPLEFT", self.root, "TOPLEFT", x0, -y0)
    t.mX, t.mY = x0, y0
  elseif abs(t.mX - x0) > 0.04 or abs(t.mY - y0) > 0.04 then
    t:SetPoint("TOPLEFT", self.root, "TOPLEFT", x0, -y0)
    t.mX, t.mY = x0, y0
  end
  SetSizeC(t, x1 - x0, y1 - y0)
  local v1x, v1y = ax - x0, y0 - ay
  local v3x, v3y = bx - x1, y0 - by
  local v4x, v4y = cx - x1, y1 - cy
  local v2x, v2y = dx - x0, y1 - dy
  if t.mBent ~= 2 or abs((t.mQ1 or 1e9) - v1x) > 0.08 or abs((t.mQ2 or 1e9) - v1y) > 0.08 then
    t:SetVertexOffset(1, v1x, v1y) t.mQ1, t.mQ2 = v1x, v1y
  end
  if t.mBent ~= 2 or abs((t.mQ3 or 1e9) - v3x) > 0.08 or abs((t.mQ4 or 1e9) - v3y) > 0.08 then
    t:SetVertexOffset(3, v3x, v3y) t.mQ3, t.mQ4 = v3x, v3y
  end
  if t.mBent ~= 2 or abs((t.mQ5 or 1e9) - v4x) > 0.08 or abs((t.mQ6 or 1e9) - v4y) > 0.08 then
    t:SetVertexOffset(4, v4x, v4y) t.mQ5, t.mQ6 = v4x, v4y
  end
  if t.mBent ~= 2 or abs((t.mQ7 or 1e9) - v2x) > 0.08 or abs((t.mQ8 or 1e9) - v2y) > 0.08 then
    t:SetVertexOffset(2, v2x, v2y) t.mQ7, t.mQ8 = v2x, v2y
  end
  t.mBent = 2
end

-- ===================== creation =====================
local function BuildGrid(T)
  if not T then return nil end
  local n = #T
  local g = { n = n }
  local idx = 0
  for j = 1, n do
    local row = T[j]
    for i = 1, n do
      idx = idx + 1
      g[idx] = tonumber(row:sub(i, i)) or 2
    end
  end
  return g
end

function MF.New(parent, w, h, opt)
  opt = opt or {}
  local e = setmetatable({}, E)
  e.W, e.H, e.K = w, h, w / 800
  e.focal = opt.focal or 0.82
  e.F = w * e.focal
  e.HY = floor(h * (opt.horizon or 0.38))
  e._hy, e._cx = e.HY, w * 0.5
  e._skyHY, e._stripHY = e.HY, e.HY
  e._shX, e._shY, e._shakeT, e._shakeDur, e._shakeInt, e._shakeFreq = 0, 0, 0, 0, 0, 32
  e.MAP = opt.mapSize or 1600
  e.invMAP = 1 / e.MAP
  e.grid = BuildGrid(opt.terrain or ns.TERRAIN)
  e.mapLv = opt.map and { opt.map } or { "monde", "monde_1", "monde_2", "monde_3" }
  e.eauLv, e.refLv, e.detLv = { "eau", "eau_1" }, { "reflets", "reflets_1" }, { "detail", "detail_1" }
  e.fogC, e.gl, e.bHead, e.bTail, e.order = { 1, 1, 1 }, { 1, 1, 1 }, {}, {}, {}
  e.fogA, e.fogH, e.wetStrips = 0, 1, 0
  e.cam = { x = 0, y = 0, h = 46, yaw = 0, pitch = 0 }
  e.hour, e.now = 10, 0
  -- Vue de dessus : tp (0 = 3D, 1 = plongee), zo = recul ajoute, ox/oy = vecteur camera -> personnage, z0/z1 = profondeurs visibles
  e.tp, e.zo, e.ox, e.oy, e.z0, e.z1 = 0, 0, 0, 0, 0, 1e9
  e.objs, e.dynObjs, e.lights, e.lit = {}, {}, {}, {}
  e.parts, e.partPool, e.wx, e.vis = {}, {}, {}, {}
  e.decals, e.labels, e.colliders, e.grassPushers = {}, {}, {}, {}
  e.stats = { tex = 0, quads = 0, objs = 0, culled = 0 }
  e.opts = {} -- surcharges manuelles de qualite

  -- Grille spatiale pour objets statiques et collisions (cellules exactes divisant MAP)
  local sc = max(4, floor(e.MAP / 128 + 0.5))
  e.spN, e.spCS, e.spCells, e.colCells = sc, e.MAP / sc, {}, {}
  e.colMaxR = 0

  local root = CreateFrame("Frame", nil, parent)
  root:SetSize(w, h)
  if root.SetClipsChildren then root:SetClipsChildren(true) end
  e.root = root
  local function Sub(level)
    local f = CreateFrame("Frame", nil, root)
    f:SetAllPoints(root)
    f:SetFrameLevel((root:GetFrameLevel() or 1) + level)
    f.pool, f.used = {}, 0
    return f
  end
  e.fSky, e.fRefl, e.fGround, e.fDecal = Sub(1), Sub(2), Sub(3), Sub(4)
  e.fObj = {}
  for i = 1, NFRAMES do e.fObj[i] = Sub(4 + i) end
  e.fPost = Sub(6 + NFRAMES)
  e.fLabel = Sub(7 + NFRAMES)

  e:BuildSky()
  e.hasPoly = type(e.sky.top.SetVertexOffset) == "function"
  if CreateColor and type(e.sky.top.SetGradient) == "function" then
    e.c1, e.c2 = CreateColor(1, 1, 1, 1), CreateColor(1, 1, 1, 1)
    e.hasGrad = pcall(e.sky.hor.SetGradient, e.sky.hor, "HORIZONTAL", e.c1, e.c2)
    e.hasVGrad = pcall(e.sky.hor.SetGradient, e.sky.hor, "VERTICAL", e.c1, e.c2)
  end
  if e.InitEffects then e:InitEffects() end
  e:BuildPost()
  e:SetQuality(opt.quality or 3)
  e:SetHour(e.hour)
  return e
end

-- ===================== gestion de monde multi-zones =====================
-- Change l'image du sol (et son grain) sans toucher au relief ; nil = prairie d'origine
function E:SetGround(suffix)
  suffix = suffix or ""
  if self.groundSuffix == suffix then return end
  self.groundSuffix = suffix
  local m, d = "monde" .. suffix, "detail" .. suffix
  self.mapLv = { m, m .. "_1", m .. "_2", m .. "_3" }
  self.detLv = { d, d .. "_1" }
  for i = 1, self.nStrips or 0 do self.strips[i].lv.g, self.strips[i].lv.d = nil, nil end
  self._groundDirty = true
end

-- Style pixel (true) ou lisse (false) : change toutes les images au prochain affichage
function E:SetPixel(on)
  STYLE.pixel = on and true or false
  for i = 1, #(self.strips or {}) do self.strips[i].lv = {} end
  self._groundDirty = true
end

function E:SetTerrain(terrain, mapLv)
  self.grid = BuildGrid(terrain)
  if mapLv then
    self.mapLv = type(mapLv) == "table" and mapLv or { mapLv }
    if self.strips then
      for i = 1, self.nStrips do self.strips[i].lv.g = nil end
    end
  end
  if self.gr then self.gr.cells = {} end
end

function E:SetHeightFn(fn)
  self.heightFn = fn
end

function E:GetHeight(x, y)
  local fn = self.heightFn
  return fn and fn(x, y) or 0
end

function E:ClearWorld()
  self.objs, self.dynObjs, self.lights, self.lit = {}, {}, {}, {}
  self.decals, self.colliders = {}, {}
  self.spCells, self.colCells, self.colMaxR = {}, {}, 0
  -- Recycle les particules actives dans le pool
  local P, pool = self.parts, self.partPool
  for i = #P, 1, -1 do
    pool[#pool + 1] = P[i]
    P[i] = nil
  end
  if self.ClearLabels then self:ClearLabels() end
  if self.gr then self.gr.cells = {} end
  self.focus = nil
end

-- ===================== camera & projections =====================
function E:SetFocal(focal)
  self.focal = focal
  self.F = self.W * focal
end

function E:Shake(intensity, duration, freq)
  if intensity and intensity > 0 then
    self._shakeInt = max(self._shakeInt or 0, intensity)
    self._shakeDur = max(self._shakeDur or 0, duration or 0.35)
    self._shakeT = self._shakeDur
    self._shakeFreq = freq or 34
  end
end

function E:LookAt(tx, ty, th)
  local dx, dy = self:Wrap(tx - self.cam.x), self:Wrap(ty - self.cam.y)
  self.cam.yaw = atan2(dx, dy)
  local dist = sqrt(dx * dx + dy * dy)
  if th and dist > 1 then
    self.cam.pitch = max(-0.42, min(0.42, atan2(th - self.cam.h, dist)))
  end
end

function E:Wrap(d)
  local M = self.MAP
  return d - M * floor(d * self.invMAP + 0.5)
end

function E:Turn(a, b) return (a - b + pi) % TWO_PI - pi end

-- point relatif a la camera -> ecran x, y, profondeur
function E:Project(dx, dy, h)
  local z = dx * self.sy + dy * self.cy
  local s = dx * self.cy - dy * self.sy
  local k = self.F / (z > 1 and z or 1)
  return self._cx + s * k, self._hy + (self.cam.h - h) * k, z
end

-- Coordonnees monde (x, y, alt) -> (sx, sy, z, visible, scale)
function E:WorldToScreen(x, y, alt)
  local dx, dy = self:Wrap(x - self.cam.x - self.ox) + self.ox, self:Wrap(y - self.cam.y - self.oy) + self.oy
  local z = dx * self.sy + dy * self.cy
  if z <= NEAR then return nil, nil, z, false, 0 end
  local s = dx * self.cy - dy * self.sy
  local k = self.F / z
  local sx = self._cx + s * k
  local sy = self._hy + (self.cam.h - (alt or self:GetHeight(x, y))) * k
  local vis = sx >= 0 and sx <= self.W and sy >= 0 and sy <= self.H and z - self.zo <= self.Q.far
  return sx, sy, z, vis, k
end

-- Raycast ecran (sx, sy en pixels depuis TOPLEFT de e.root) -> (wx, wy, z) sur le plan h (defaut 0)
function E:ScreenToWorld(sx, sy, planeH)
  local dyScr = sy - self._hy
  local dh = self.cam.h - (planeH or 0)
  if dyScr <= 1 or dh <= 0 then return nil end
  local z = dh * self.F / dyScr
  if z < NEAR or z - self.zo > self.Q.far * 1.5 then return nil end
  local s = (sx - self._cx) * z / self.F
  local syaw, cyaw = self.sy or sin(self.cam.yaw), self.cy or cos(self.cam.yaw)
  local wx = (self.cam.x + syaw * z + cyaw * s) % self.MAP
  local wy = (self.cam.y + cyaw * z - syaw * s) % self.MAP
  return wx, wy, z
end

-- Selection d'un objet visible sous (sx, sy) (le plus proche devant)
function E:PickObject(sx, sy, filter)
  local order = self.order
  local n = self.lastVisN or 0
  for i = n, 1, -1 do
    local o = order[i]
    if o and not o.grass and (not filter or filter(o)) then
      if o.kind == "sprite" then
        local k = self.F / o._z
        local w, h = o.w * k, o.h * k * (o.squash or 1)
        local x0 = o._x - w * 0.5
        local y0 = o._y - h * (1 - o.foot)
        if sx >= x0 and sx <= x0 + w and sy >= y0 and sy <= y0 + h then
          return o, o._z
        end
      elseif o.kind == "mesh" and o._bx0 then
        if sx >= o._bx0 and sx <= o._bx1 and sy >= o._by0 and sy <= o._by1 then
          return o, o._z
        end
      end
    end
  end
  return nil
end

function E:Barre(x, y) -- eau ou lisiere : on ne passe pas
  local t = self:Terrain(x, y)
  if self.nage then return t ~= 0 end -- sur l'eau (Surf) : c'est la terre qui arrete
  return t == 0 or t == 4
end

function E:Terrain(x, y) -- 0 eau, 1 sable, 2 herbe, 3 chemin, 4 lisiere (foret ou falaise)
  local G = self.grid
  if not G then return 2 end
  local n = G.n
  local f = n * self.invMAP
  return G[(floor(y * f) % n) * n + floor(x * f) % n + 1]
end

-- ===================== heure, soleil et eclairage 3.0 =====================
-- heure, ciel haut, horizon, soleil, ambiance, rebond sol
local KEYS = {
  { 0,    { .02, .03, .12 }, { .08, .12, .28 }, { .18, .24, .42 }, { .22, .27, .45 }, { .08, .11, .18 } },
  { 4.8,  { .03, .05, .17 }, { .13, .16, .35 }, { .20, .25, .42 }, { .24, .29, .46 }, { .10, .13, .20 } },
  { 6.6,  { .20, .32, .64 }, { 1.0, .64, .42 }, { .66, .38, .22 }, { .46, .42, .52 }, { .32, .28, .22 } },
  { 9.0,  { .11, .41, .88 }, { .72, .89, 1.0 }, { .54, .50, .42 }, { .54, .58, .64 }, { .30, .38, .22 } },
  { 15.5, { .11, .41, .88 }, { .72, .89, 1.0 }, { .54, .50, .42 }, { .54, .58, .64 }, { .30, .38, .22 } },
  { 18.2, { .22, .23, .54 }, { 1.0, .50, .25 }, { .68, .33, .14 }, { .46, .38, .48 }, { .34, .25, .18 } },
  { 20.0, { .04, .06, .21 }, { .24, .19, .39 }, { .19, .22, .38 }, { .27, .29, .46 }, { .11, .12, .19 } },
  { 24.0, { .02, .03, .12 }, { .08, .12, .28 }, { .18, .24, .42 }, { .22, .27, .45 }, { .08, .11, .18 } },
}

function E:SetHour(h)
  h = h % 24
  self.hour = h
  local a, b = KEYS[1], KEYS[2]
  for i = 1, #KEYS - 1 do
    if h >= KEYS[i][1] and h <= KEYS[i + 1][1] then a, b = KEYS[i], KEYS[i + 1] break end
  end
  local k = (h - a[1]) / (b[1] - a[1])
  local C = self.colors or { {}, {}, {}, {}, {} }
  self.colors = C
  for c = 1, 5 do
    local tc, ca, cb = C[c], a[c + 1], b[c + 1]
    tc[1], tc[2], tc[3] = Lerp(ca[1], cb[1], k), Lerp(ca[2], cb[2], k), Lerp(ca[3], cb[3], k)
  end
  self.top, self.hor, self.sunC, self.amb, self.bounce = C[1], C[2], C[3], C[4], C[5]
  local day = h >= 6 and h < 18.6
  self.isDay = day
  local t = day and (h - 6) / 12.6 or ((h - 18.6) % 24) / 11.4
  local el = 0.10 + 0.85 * sin(t * pi)
  local az = pi * 0.5 - t * pi
  self.sunEl, self.sunAz = el, az
  local cel = cos(el)
  self.sunD = self.sunD or {}
  self.sunD[1], self.sunD[2], self.sunD[3] = sin(az) * cel, cos(az) * cel, sin(el)
  self.night = Clamp(1 - (self.amb[2] - 0.28) / 0.23)

  -- Modificateurs de biome / atmosphere (definis dans Effets.lua)
  local bm = self.biome
  if bm then
    local st = bm.skyTint
    if st then
      for n = 1, 2 do
        local c = C[n]
        c[1], c[2], c[3] = Lerp(c[1], st[1], st[4]), Lerp(c[2], st[2], st[4]), Lerp(c[3], st[3], st[4])
      end
    end
    local am = bm.ambMult
    if am then
      self.amb[1], self.amb[2], self.amb[3] = self.amb[1] * am[1], self.amb[2] * am[2], self.amb[3] * am[3]
    end
    local sm = bm.sunMult
    if sm then
      self.sunC[1], self.sunC[2], self.sunC[3] = self.sunC[1] * sm[1], self.sunC[2] * sm[2], self.sunC[3] * sm[3]
    end
    local bc = bm.bounce
    if bc then
      self.bounce[1], self.bounce[2], self.bounce[3] = Lerp(self.bounce[1], bc[1], 0.6), Lerp(self.bounce[2], bc[2], 0.6), Lerp(self.bounce[3], bc[3], 0.6)
    end
  end

  if self.overcast then
    local oc = self.overcastStrength or 0.72
    for n = 1, 2 do
      local c = C[n]
      local g = (c[1] + c[2] + c[3]) * 0.273
      c[1], c[2], c[3] = Lerp(c[1], g, oc), Lerp(c[2], g, oc), Lerp(c[3], g, oc)
    end
    local sf = 1 - oc * 0.9
    self.sunC[1], self.sunC[2], self.sunC[3] = self.sunC[1] * sf, self.sunC[2] * sf, self.sunC[3] * sf
    self.amb[1], self.amb[2], self.amb[3] = self.amb[1] * 0.90, self.amb[2] * 0.91, self.amb[3] * 0.94
  end

  local L = min(1.9, cel / max(0.12, sin(el)))
  self._sunCos, self._sunSin = cos(az), sin(az)
  self.shX, self.shY = -self._sunSin * L, -self._sunCos * L
  self.shA = (day and 0.42 or 0.24) * (self.overcast and 0.35 or 1)
  self._groundDirty = true
end

-- Eclairage hemispherique 3-points + diffusion douce + lumieres dynamiques + eclairs d'orage
function E:Light(x, y, h, nx, ny, nh, soft)
  local D, S, A, B = self.sunD, self.sunC, self.amb, self.bounce
  local r, g, b
  if soft then
    r, g, b = A[1] + S[1] * 0.72, A[2] + S[2] * 0.72, A[3] + S[3] * 0.72
  else
    local ndl = nx * D[1] + ny * D[2] + nh * D[3]
    -- Wrap diffuse leger : evite les faces ombrees plates, garde un modelage riche
    local d = ndl > 0 and (ndl * 0.92 + 0.08) or max(0, (ndl + 0.28) * 0.28)
    local hemi = nh * 0.5 + 0.5 -- 1 vers le ciel, 0 vers le sol
    local kSky = 0.72 + 0.28 * hemi
    local kGnd = (1 - hemi) * 0.24
    r = A[1] * kSky + B[1] * kGnd + S[1] * d
    g = A[2] * kSky + B[2] * kGnd + S[2] * d
    b = A[3] * kSky + B[3] * kGnd + S[3] * d
  end
  local fl = self._lightning
  if fl and fl > 0.01 then
    r, g, b = r + fl * 0.65, g + fl * 0.75, b + fl * 0.95
  end
  local lit = self.lit
  local nlit = #lit
  if nlit > 0 then
    local M, invM = self.MAP, self.invMAP
    for i = 1, nlit do
      local L = lit[i]
      local lx = L.x - x; lx = lx - M * floor(lx * invM + 0.5)
      local ly = L.y - y; ly = ly - M * floor(ly * invM + 0.5)
      local lh = L.h - h
      local q = lx * lx + ly * ly + lh * lh
      if q < L.r2 then
        local dist = sqrt(q) + 0.01
        local f = 1 - dist * L.invR
        f = f * f * L.now * (soft and 0.92 or max(0.14, (nx * lx + ny * ly + nh * lh) / dist) * 1.28)
        r, g, b = r + L.r * f, g + L.g * f, b + L.b * f
      end
    end
  end
  return r, g, b
end

-- ===================== ciel & atmosphere 3.0 =====================
function E:BuildSky()
  local f, W, HY, F = self.fSky, self.W, self.HY, self.F
  local function T(layer, sub, file, rep, add)
    local t = InitTex(f:CreateTexture(nil, layer, nil, sub))
    if rep then Repeat(t, file) elseif file then t:SetTexture(Path(file)) end
    if add then t:SetBlendMode("ADD") t.mAdd = true end
    Smooth(t)
    return t
  end
  local s = {}
  self.sky = s
  s.top = T("BACKGROUND", -8)
  s.top:SetAllPoints(self.root)
  s.stars = T("BACKGROUND", -7, "etoiles", true, true)
  s.hor = T("BACKGROUND", -6, "degrade")
  s.sunHor = T("BACKGROUND", -5, "halo", false, true)        -- lueur d'horizon directionnelle cote soleil
  s.glow = T("BACKGROUND", -4, "halo", false, true)
  s.rays = T("BACKGROUND", -3, "rayons", false, true)
  s.disc = T("BACKGROUND", -2, "point")
  s.cloudsFar = T("BORDER", -1, "nuages", true)              -- couche haute en parallaxe lente
  s.clouds = T("BORDER", 0, "nuages", true)                  -- couche principale
  s.mount = T("ARTWORK", 0, "relief", true)
  s.haze = T("ARTWORK", 1, "degrade")
  self:LayoutSky(HY)
end

function E:LayoutSky(HY)
  local s, W, F = self.sky, self.W, self.F
  self._skyHY = HY
  self:Rect(s.stars, 0, 0, W, max(2, HY + 4))
  self:Rect(s.hor, 0, 0, W, max(2, HY + 4))
  self:Rect(s.cloudsFar, 0, HY - F * 0.48, W, F * 0.36)
  self:Rect(s.clouds, 0, HY - F * 0.40, W, F * 0.40)
  self:Rect(s.mount, 0, HY - F * 0.192, W, F * 0.216)
  self:Rect(s.haze, 0, HY - F * 0.075, W, F * 0.078)
end

function E:SunPos()
  local rel = self.sunAz - self.cam.yaw
  local c = cos(rel)
  self.sunDot = c -- cosinus entre direction camera et soleil (pour Mie scattering)
  if c < 0.10 then return nil end
  local x = self._cx + tan(rel) * self.F
  local y = self._hy - tan(self.sunEl * 0.50) * self.F * 0.62
  if x < -260 or x > self.W + 260 then return nil end
  return x, y
end

function E:DrawSky()
  local s, yaw, K, HY = self.sky, self.cam.yaw, self.K, self._hy
  -- Vue de dessus : le ciel est hors de l'ecran, on ne le calcule plus
  if HY < -6 then
    self.sunX, self.sunY = nil, nil
    if not self.skyOff then self.fSky:Hide() self.skyOff = true end
    return
  elseif self.skyOff then self.fSky:Show() self.skyOff = false end
  if abs(HY - self._skyHY) > 0.4 then self:LayoutSky(HY) end

  local a, b, A, S = self.top, self.hor, self.amb, self.sunC
  local fl = self._lightning or 0
  local tr, tg, tb = Clamp(a[1] + fl * 0.55), Clamp(a[2] + fl * 0.62), Clamp(a[3] + fl * 0.80)
  if abs((s.tr or -1) - tr) > 0.0012 or abs((s.tg or -1) - tg) > 0.0012 or abs((s.tb or -1) - tb) > 0.0012 then
    s.top:SetColorTexture(tr, tg, tb, 1)
    s.tr, s.tg, s.tb = tr, tg, tb
  end
  SetColor(s.hor, Clamp(b[1] + fl * 0.5), Clamp(b[2] + fl * 0.55), Clamp(b[3] + fl * 0.7))

  local turn, du = yaw / TWO_PI, self.W / self.F / TWO_PI
  local u = (turn * 3) % 1
  local stA = (self.overcast and 0 or self.night) * (0.90 + 0.10 * sin(self.now * 1.9))
  SetAlpha(s.stars, stA)
  if stA > 0.01 then SetTC4(s.stars, u, u + du * 3, 0.1, 0.9) end

  local r, g, bl = Clamp(A[1] + S[1] + fl * 0.6), Clamp(A[2] + S[2] + fl * 0.65), Clamp(A[3] + S[3] + fl * 0.8)
  -- Nuages lointains (parallaxe lente)
  local cuFar = (turn * 1.45 + self.now * 0.00025 + 0.37) % 1
  local cfA = self.q >= 3 and (self.overcast and 0.55 or Lerp(0.45, 0.16, self.night)) or 0
  if cfA > 0.01 then
    if not s.cfOn then s.cloudsFar:Show() s.cfOn = true end
    SetTC4(s.cloudsFar, cuFar, cuFar + du * 1.45, 0.004, 0.996)
    SetColor(s.cloudsFar, Lerp(r, b[1], .40), Lerp(g, b[2], .40), Lerp(bl, b[3], .40))
    SetAlpha(s.cloudsFar, cfA)
  elseif s.cfOn ~= false then
    s.cloudsFar:Hide()
    s.cfOn = false
  end

  -- Nuages principaux
  local cu = (turn * 2 + self.now * 0.00065 * (self.wind or 1)) % 1
  SetTC4(s.clouds, cu, cu + du * 2, 0.004, 0.996)
  SetColor(s.clouds, Lerp(r, b[1], .20), Lerp(g, b[2], .20), Lerp(bl, b[3], .20))
  SetAlpha(s.clouds, self.overcast and 1 or Lerp(1, 0.45, self.night))

  u = (turn * 2) % 1
  self.panU, self.panD = u, du * 2
  SetTC4(s.mount, u, u + du * 2, 0.006, 0.994)
  local m = self.overcast and 0.48 or 0.16
  self.panR, self.panG, self.panB = Lerp(r, b[1], m), Lerp(g, b[2], m), Lerp(bl, b[3], m)
  SetColor(s.mount, self.panR, self.panG, self.panB)

  local x, y = self:SunPos()
  self.sunX, self.sunY = x, y
  local warm = Clamp(b[1] - b[3])
  local sunFwd = Clamp((self.sunDot or 0) * 0.5 + 0.5) ^ 2
  local hazeR = Lerp(b[1], 1.0, warm * sunFwd * 0.35)
  local hazeG = Lerp(b[2], 0.68, warm * sunFwd * 0.25)
  local hazeB = Lerp(b[3], 0.35, warm * sunFwd * 0.25)
  SetColor(s.haze, hazeR, hazeG, hazeB)
  SetAlpha(s.haze, self.overcast and 0.92 or (0.58 + warm * 0.16))

  -- Lueur atmospherique directionnelle a l'horizon (Rayleigh/Mie)
  local shOn = x and not self.overcast and (self.isDay or self.night < 0.8)
  if shOn then
    if not s.shOn then s.sunHor:Show() s.shOn = true end
    local sw = (self.isDay and (480 + warm * 380) or 260) * K
    local sh = (200 + warm * 140) * K
    self:Rect(s.sunHor, x - sw * 0.5, HY - sh * 0.62, sw, sh)
    SetColor(s.sunHor, Clamp(S[1] * 1.6 + warm * 0.35), Clamp(S[2] * 1.25 + warm * 0.15), Clamp(S[3] * 1.1))
    SetAlpha(s.sunHor, (self.isDay and (0.24 + warm * 0.46) or 0.18))
  elseif s.shOn ~= false then
    s.sunHor:Hide()
    s.shOn = false
  end

  local on = (x and not self.overcast) and true or false
  if s.sunVis ~= on then
    s.disc:SetShown(on)
    s.glow:SetShown(on)
    s.sunVis = on
  end
  local raysOn = on and self.isDay
  if s.raysVis ~= raysOn then s.rays:SetShown(raysOn) s.raysVis = raysOn end
  if on then
    local day = self.isDay
    local d, g2 = (day and 42 or 38) * K, (day and 420 or 210) * K
    local file = day and "point" or "lune"
    if s.file ~= file then s.file = file s.disc:SetTexture(Path(file)) end
    if day then SetColor(s.disc, 1, 0.97, 0.84) else SetColor(s.disc, 0.96, 0.98, 1) end
    self:Rect(s.disc, x - d * 0.5, y - d * 0.5, d, d)
    self:Rect(s.glow, x - g2 * 0.5, y - g2 * 0.5, g2, g2)
    SetColor(s.glow, Clamp(S[1] * 1.75), Clamp(S[2] * 1.62), Clamp(S[3] * 1.50))
    SetAlpha(s.glow, day and 0.92 or 0.62)
    if raysOn then
      self:Rect(s.rays, x - 270 * K, y - 270 * K, 540 * K, 540 * K)
      SetColor(s.rays, 1, 0.91, 0.72)
      SetAlpha(s.rays, 0.30 + 0.07 * sin(self.now * 0.75))
      SetRot(s.rays, self.now * 0.04)
    end
  end
end

-- ===================== qualite & bandes de sol =====================
local function BuildEffectiveQ(base, opts)
  if not opts or not next(opts) then return base end
  local q = {}
  for k, v in pairs(base) do q[k] = v end
  for k, v in pairs(opts) do q[k] = v end
  return q
end

function E:SetOptions(opts)
  self.opts = opts or {}
  self:SetQuality(self.q or 3)
end

function E:LayoutStrips(HY)
  local f, fr = self.fGround, self.fRefl
  self.strips = self.strips or {}
  local st = self.Q.strip
  local H, W = self.H, self.W
  local y, i = HY < 0 and 0 or HY + 1, 0
  local big = HY < -300 and st * 6 or st * 3.8 -- vue de dessus : presque pas de fuite, des bandes plus hautes suffisent
  while y < H do
    local y1 = min(H, y + max(st * 0.85, min(big, (y - HY) * 0.036 * st)))
    i = i + 1
    local s = self.strips[i]
    if not s then
      s = { lv = {}, wet = true, detOn = false, cldOn = false }
      s.water = InitTex(fr:CreateTexture(nil, "BACKGROUND", nil, -8))
      s.glint = InitTex(fr:CreateTexture(nil, "OVERLAY", nil, 0))
      s.glint:SetBlendMode("ADD")
      s.glint.mAdd = true
      s.ground = InitTex(f:CreateTexture(nil, "BACKGROUND", nil, 0))
      s.detail = InitTex(f:CreateTexture(nil, "BORDER", nil, 0))
      s.cloud = InitTex(f:CreateTexture(nil, "ARTWORK", nil, 0))
      Repeat(s.cloud, "ombre_nuages")
      s.all = { s.water, s.glint, s.ground, s.detail, s.cloud }
      for _, t in ipairs(s.all) do Smooth(t) end
      s.detail:Hide()
      s.cloud:Hide()
      self.strips[i] = s
    end
    s.y0, s.y1 = y, y1
    local sh = y1 - y
    self:Rect(s.ground, 0, y, W, sh)
    if not s.gOn then s.ground:Show() s.gOn = true end
    self:Rect(s.water, 0, y, W, sh)
    self:Rect(s.glint, 0, y, W, sh)
    self:Rect(s.detail, 0, y, W, sh)
    self:Rect(s.cloud, 0, y, W, sh)
    y = y1
  end
  for j = i + 1, #self.strips do
    local s = self.strips[j]
    if s.gOn then
      for _, t in ipairs(s.all) do t:Hide() end
      s.gOn, s.wet, s.detOn, s.cldOn = false, false, false, false
    end
  end
  self.nStrips = i
  self._stripHY = HY
  self._groundDirty = true
end

function E:SetQuality(q)
  q = max(1, min(#QUALITY, q))
  self.q = q
  self.Q = BuildEffectiveQ(QUALITY[q], self.opts)
  self:LayoutStrips(self._hy or self.HY)
end

local function Trap(t, invSize, ox, oy, ax, ay, bx, by, cx, cy, dx, dy)
  local ua, va = (ax + ox) * invSize, (ay + oy) * invSize
  local bu, bv = floor(ua), floor(va)
  t:SetTexCoord(
    ua - bu, va - bv,
    (dx + ox) * invSize - bu, (dy + oy) * invSize - bv,
    (bx + ox) * invSize - bu, (by + oy) * invSize - bv,
    (cx + ox) * invSize - bu, (cy + oy) * invSize - bv
  )
end

local function Level(s, key, t, names, l)
  if s.lv[key] ~= l then
    s.lv[key] = l
    Repeat(t, names[l] or names[#names])
  end
end

function E:DrawGround()
  local C, F, HY, W, H, now = self.cam, self.F, self._hy, self.W, self.H, self.now
  if abs(HY - self._stripHY) > 0.5 then self:LayoutStrips(HY) end

  local sy, cy = self.sy, self.cy
  local A, S, D, hor, top = self.amb, self.sunC, self.sunD, self.hor, self.top
  local fl = self._lightning or 0
  local up = 0.45 + 0.55 * D[3]
  local gr, gg, gb = Clamp(A[1] + S[1] * up + fl * 0.6), Clamp(A[2] + S[2] * up + fl * 0.68), Clamp(A[3] + S[3] * up + fl * 0.85)
  local bm = self.biome
  if bm and bm.groundMult then
    local gm = bm.groundMult
    gr, gg, gb = Clamp(gr * gm[1]), Clamp(gg * gm[2]), Clamp(gb * gm[3])
  end
  local lr, lg, lb = Clamp(A[1] + S[1] + fl * 0.7), Clamp(A[2] + S[2] + fl * 0.75), Clamp(A[3] + S[3] + fl * 0.9)
  local r2, g2, b2 = Lerp(hor[1], top[1], .45), Lerp(hor[2], top[2], .45), Lerp(hor[3], top[3], .45)
  local wt = bm and bm.waterTint
  local l = 0.35 + 0.65 * gg
  local detail = self.Q.detail
  local w2 = W * 0.5 / F
  local top3 = self.tp > 0.5
  local cs = ((self.Q.clouds or (top3 and self.q >= 3)) and not self.overcast and not self.interieur) and 0.28 * (1 - self.night) or 0
  local invMAP = self.invMAP
  local texel = self.MAP / 2048
  local invH = 1 / max(1, H - HY)
  local anyWater, activeDet, activeCld = 0, 0, 0
  local G = self.grid
  local gn = G and G.n or 0
  local gf = gn * invMAP
  local inv170, inv115, inv62, inv1150 = 1 / 170, 1 / 115, 1 / 62, 1 / 1150
  if STYLE.pixel then now = floor(now * 8) / 8 end -- l'eau avance par petites images
  local oxW, oyW = now * 5.2, now * 3.1
  local oxG, oyG = -now * 7.2, now * 4.2
  local oxC, oyC = now * 11 * (self.wind or 1), now * 5 * (self.wind or 1)
  local chF = C.h * F
  local strips = self.strips
  local camStatic = (not self._groundDirty) and self._gX == C.x and self._gY == C.y and self._gH == C.h and self._gYaw == C.yaw and self._gHY == HY
  if not camStatic then
    self._gX, self._gY, self._gH, self._gYaw, self._gHY = C.x, C.y, C.h, C.yaw, HY
    self._groundDirty = false
  end

  for i = 1, self.nStrips do
    local s = strips[i]
    local dy0, dy1 = s.y0 - HY, s.y1 - HY
    if dy0 < 0.5 then dy0 = 0.5 end
    if dy1 <= dy0 then dy1 = dy0 + 0.5 end
    local ax, ay, bx, by, ex, ey, dx, dy, px
    if camStatic and s._px then
      ax, ay, bx, by, ex, ey, dx, dy, px = s._ax, s._ay, s._bx, s._by, s._ex, s._ey, s._dx, s._dy, s._px
      SetColor(s.ground, gr, gg, gb)
    else
      local z0, z1 = chF / dy0, chF / dy1
      local h0, h1 = z0 * w2, z1 * w2
      local cx0, cy0 = C.x + sy * z0, C.y + cy * z0
      local cx1, cy1 = C.x + sy * z1, C.y + cy * z1
      ax, ay = cx0 - cy * h0, cy0 + sy * h0
      bx, by = cx0 + cy * h0, cy0 - sy * h0
      ex, ey = cx1 + cy * h1, cy1 - sy * h1
      dx, dy = cx1 - cy * h1, cy1 + sy * h1
      px = sqrt(z1 / F * (z0 - z1) / (s.y1 - s.y0)) * 0.6
      s._ax, s._ay, s._bx, s._by, s._ex, s._ey, s._dx, s._dy, s._px = ax, ay, bx, by, ex, ey, dx, dy, px
      local m = px / texel
      Level(s, "g", s.ground, self.mapLv, m < 1.5 and 1 or (m < 3 and 2 or (m < 6 and 3 or 4)))
      Trap(s.ground, invMAP, 0, 0, ax, ay, bx, by, ex, ey, dx, dy)
      SetColor(s.ground, gr, gg, gb)
    end

    -- Detection rapide de l'eau (inlined, mise en cache si camera immobile)
    local wet = s.wet
    if not camStatic then
      wet = false
      if G then
        local spanX, spanY = bx - ax, by - ay
        for q = 0, 9 do
          local e = q * 0.11111111
          local gx = floor((ax + spanX * e) * gf) % gn
          local gy = floor((ay + spanY * e) * gf) % gn
          if G[gy * gn + gx + 1] < 2 then wet = true break end
        end
      end
      if wet ~= s.wet then
        s.wet = wet
        s.water:SetShown(wet)
        s.glint:SetShown(wet)
      end
    end
    local k = Clamp(dy0 * invH)
    if wet then
      anyWater = anyWater + 1
      local fr = (1 - k) ^ 2.5
      local wl = px > 1.4 and 2 or 1
      Level(s, "w", s.water, self.eauLv, wl)
      Level(s, "r", s.glint, self.refLv, wl)
      local wr, wg, wb = Lerp(0.05 * l, r2, fr), Lerp(0.47 * l, g2, fr), Lerp(0.66 * l, b2, fr)
      if wt then
        wr, wg, wb = Lerp(wr, wt[1], wt[4]), Lerp(wg, wt[2], wt[4]), Lerp(wb, wt[3], wt[4])
      end
      SetColor(s.water, wr, wg, wb)
      Trap(s.water, inv170, oxW, oyW, ax, ay, bx, by, ex, ey, dx, dy)
      SetColor(s.glint, lr, lg, lb)
      SetAlpha(s.glint, Clamp((k - 0.03) * 4) * 0.44 * (0.4 + 0.6 * gg))
      Trap(s.glint, inv115, oxG, oyG, ax, ay, bx, by, ex, ey, dx, dy)
    end

    local da = detail and (STYLE.pixel and 0.25 or 1) * Clamp((0.62 - px) * 2.6) * 0.80 or 0
    if da > 0.006 then
      activeDet = activeDet + 1
      if not s.detOn then s.detail:Show() s.detOn = true end
      if not camStatic then
        Level(s, "d", s.detail, self.detLv, px > 0.17 and 2 or 1)
        Trap(s.detail, inv62, 0, 0, ax, ay, bx, by, ex, ey, dx, dy)
      end
      SetColor(s.detail, gr, gg, gb)
      SetAlpha(s.detail, da)
    elseif s.detOn then
      s.detail:Hide()
      s.detOn = false
    end

    local ca = cs * Clamp((k - 0.10) * 5)
    if ca > 0.006 then
      activeCld = activeCld + 1
      if not s.cldOn then s.cloud:Show() s.cldOn = true end
      SetAlpha(s.cloud, ca)
      Trap(s.cloud, inv1150, oxC, oyC, ax, ay, bx, by, ex, ey, dx, dy)
    elseif s.cldOn then
      s.cloud:Hide()
      s.cldOn = false
    end
  end

  self.wetStrips, self._activeDet, self._activeCld = anyWater, activeDet, activeCld

  -- Reflet des montagnes dans les lacs
  local t
  if anyWater > 0 and self.Q.reflect and not self.skyOff then
    t = Take(self.fRefl, "relief", "BACKGROUND", -7, false, 1)
    self:Rect(t, sin(now * 0.9) * 1.8, HY, W, F * 0.17)
    SetTC4(t, self.panU, self.panU + self.panD, 0.88, 0.006)
    SetColor(t, self.panR * 0.82, self.panG * 0.92, self.panB)
    SetAlpha(t, 0.42)
  end

  -- Brume du sol (avec diffusion solaire directionnelle Mie)
  t = Take(self.fDecal, "degrade", "BACKGROUND", -8)
  local fogScale = (bm and bm.fogH) or (self.weatherName == "brume" and 0.92 or 0.55)
  self.fogH = max(40, (H - HY) * fogScale)
  self:Rect(t, 0, HY, W, self.fogH)
  SetTC4(t, 0, 1, 1, 0)
  local f = self.fogC
  local warm = Clamp(hor[1] - hor[3])
  local sunFwd = Clamp((self.sunDot or 0) * 0.5 + 0.5) ^ 2
  local fr0, fg0, fb0 = Lerp(hor[1], top[1], .18), Lerp(hor[2], top[2], .18), Lerp(hor[3], top[3], .18)
  if bm and bm.fogColor then
    local fc = bm.fogColor
    fr0, fg0, fb0 = Lerp(fr0, fc[1], fc[4]), Lerp(fg0, fc[2], fc[4]), Lerp(fb0, fc[3], fc[4])
  end
  local mie = (not self.overcast) and (warm * sunFwd * 0.34) or 0
  f[1], f[2], f[3] = Lerp(fr0, 1.0, mie), Lerp(fg0, 0.72, mie), Lerp(fb0, 0.42, mie)
  SetColor(t, f[1], f[2], f[3])
  local tp = self.tp
  self.fogA = self.weatherName == "brume" and 1.0 or (self.overcast and 0.98 or ((bm and bm.fogA) or 0.82))
  SetAlpha(t, self.fogA * (1 - tp))
  if tp > 0.02 then
    -- Leger voile en haut de l'image : donne de la profondeur sans cacher le decor
    local fog = self.weatherName == "brume"
    t = Take(self.fPost, "degrade", "BACKGROUND", 0)
    self:Rect(t, 0, 0, W, H * (fog and 0.75 or 0.30))
    SetTC4(t, 0, 1, 1, 0)
    SetColor(t, f[1], f[2], f[3])
    SetAlpha(t, tp * (fog and 0.50 or 0.20))
    if fog then
      for i = 1, 2 do
        t = Take(self.fPost, "brume_vol", "BACKGROUND", i)
        self:Rect(t, -W * 0.2 + sin(now * 0.11 * i + i * 2) * W * 0.12, H * (0.02 + 0.36 * (i - 1)), W * 1.4, H * 0.62)
        SetTC4(t, 0, 1, 0, 1)
        SetColor(t, Lerp(f[1], 1, 0.2), Lerp(f[2], 1, 0.2), Lerp(f[3], 1, 0.2))
        SetAlpha(t, tp * 0.26)
      end
    end
  end

  -- Brume volumetrique douce a l'horizon / ras des lacs (aube, crepuscule, feerique, foret, brume)
  if self.q >= 3 and tp < 0.5 then
    local mistA = (anyWater > 0 and (warm * 0.16 + 0.05) or 0) + (self.weatherName == "brume" and 0.24 or 0) + ((bm and (self.biomeName == "feerique" or self.biomeName == "foret")) and 0.10 or 0)
    if mistA > 0.04 then
      local mh = (H - HY) * 0.34
      local mx1 = sin(now * 0.18) * W * 0.06
      t = Take(self.fDecal, "brume_vol", "BACKGROUND", -7)
      self:Rect(t, -W * 0.12 + mx1, HY - mh * 0.12, W * 1.24, mh)
      SetTC4(t, 0, 1, 0, 1)
      SetColor(t, Lerp(f[1], 1, 0.20), Lerp(f[2], 0.98, 0.16), Lerp(f[3], 1, 0.18))
      SetAlpha(t, min(0.36, mistA))
    end
  end

  -- Trainee solaire / lunaire animee sur l'eau
  if anyWater > 0 and self.sunX and not self.overcast then
    local sx = self.sunX
    t = Take(self.fRefl, "halo", "OVERLAY", 2, true)
    self:Rect(t, sx - 78 * self.K, HY - (H - HY) * 0.52, 156 * self.K, (H - HY) * 1.25)
    SetTC4(t, 0, 1, 0, 1)
    SetColor(t, Clamp(S[1] * 1.75), Clamp(S[2] * 1.6), Clamp(S[3] * 1.45))
    SetAlpha(t, 0.58)
    -- Scintillements d'eau le long du reflet solaire (Haute/Ultra)
    if self.q >= 3 then
      local rsr, rsg, rsb = Clamp(S[1] * 1.9), Clamp(S[2] * 1.75), Clamp(S[3] * 1.5)
      for k = 1, 4 do
        local frac = k * 0.21
        local sy2 = HY + (H - HY) * frac
        local sw = (26 + frac * 110) * self.K
        local sh = (4 + frac * 11) * self.K
        local ox = sin(now * (2.6 + k * 0.7) + k * 1.9) * (6 + frac * 14) * self.K
        local st2 = Take(self.fRefl, "halo", "OVERLAY", 3, true)
        self:Rect(st2, sx + ox - sw * 0.5, sy2 - sh * 0.5, sw, sh)
        SetTC4(st2, 0, 1, 0, 1)
        SetColor(st2, rsr, rsg, rsb)
        SetAlpha(st2, (0.34 + 0.16 * sin(now * 4.1 + k * 2.3)) * (1 - frac * 0.35))
      end
    end
  end
end

function E:Fog(z)
  local far = self.Q.far
  local air = 0
  if z > 82 then
    local ak = Clamp((z - 82) / (far * 0.58))
    air = self.fogA * 0.12 * (ak * ak)
  end
  local k = 1 - self.cam.h * self.F / (z * self.fogH)
  local hor = k > 0 and (self.fogA * 0.74 * k ^ 2.3) or 0
  return min(0.92, hor + air * (1 - hor))
end

-- ===================== objets & grille spatiale =====================
local function SpatialId(e, x, y)
  local n, cs = e.spN, e.spCS
  return (floor(y / cs) % n) * n + (floor(x / cs) % n)
end

local function SpatialAdd(e, o)
  local id = SpatialId(e, o.x, o.y)
  local cell = e.spCells[id]
  if not cell then cell = {} e.spCells[id] = cell end
  cell[#cell + 1] = o
  o._spId = id
end

local function SpatialRemove(e, o)
  local id = o._spId
  if not id then return end
  local cell = e.spCells[id]
  if cell then
    for i = #cell, 1, -1 do
      if cell[i] == o then
        cell[i] = cell[#cell]
        cell[#cell] = nil
        break
      end
    end
  end
  o._spId = nil
end

function E:AddSprite(o)
  o.alt, o.foot, o.kind = o.alt or 0, o.foot or 0.06, "sprite"
  return self:Register(o)
end

function E:AddMesh(o)
  o.alt, o.yaw, o.scale, o.kind = o.alt or 0, o.yaw or 0, o.scale or 1, "mesh"
  return self:Register(o)
end

function E:Register(o)
  if o.shadow == nil then o.shadow = true end
  if o.reflect == nil then
    for i = 0, 11 do
      local a, d = i * pi / 6, (i % 2 == 0) and 45 or 95
      if self:Terrain(o.x + sin(a) * d, o.y + cos(a) * d) == 0 then o.reflect = true break end
    end
  end
  self.objs[#self.objs + 1] = o
  if o.static and not o.spin and not o.bob and not o.anim then
    SpatialAdd(self, o)
  else
    self.dynObjs[#self.dynObjs + 1] = o
  end
  return o
end

function E:SetStatic(o, isStatic)
  if isStatic and not o._spId then
    o.static = true
    for i = #self.dynObjs, 1, -1 do
      if self.dynObjs[i] == o then
        self.dynObjs[i] = self.dynObjs[#self.dynObjs]
        self.dynObjs[#self.dynObjs] = nil
        break
      end
    end
    SpatialAdd(self, o)
  elseif not isStatic and o._spId then
    o.static = false
    SpatialRemove(self, o)
    self.dynObjs[#self.dynObjs + 1] = o
  end
end

function E:Move(o, x, y, alt)
  o.x, o.y = x, y
  if alt ~= nil then o.alt = alt end
  if o._spId then
    local nid = SpatialId(self, x, y)
    if nid ~= o._spId then
      SpatialRemove(self, o)
      SpatialAdd(self, o)
    end
  end
end

function E:Remove(o)
  for i = #self.objs, 1, -1 do
    if self.objs[i] == o then
      self.objs[i] = self.objs[#self.objs]
      self.objs[#self.objs] = nil
      break
    end
  end
  if o._spId then
    SpatialRemove(self, o)
  else
    for i = #self.dynObjs, 1, -1 do
      if self.dynObjs[i] == o then
        self.dynObjs[i] = self.dynObjs[#self.dynObjs]
        self.dynObjs[#self.dynObjs] = nil
        break
      end
    end
  end
end

-- ===================== collisions 2D rapides (grille spatiale O(1)) =====================
function E:AddCollider(x, y, r, tag)
  local c = { x = x, y = y, r = r, tag = tag }
  self.colliders[#self.colliders + 1] = c
  if r > self.colMaxR then self.colMaxR = r end
  local id = SpatialId(self, x, y)
  local cell = self.colCells[id]
  if not cell then cell = {} self.colCells[id] = cell end
  cell[#cell + 1] = c
  c._cid = id
  return c
end

function E:RemoveCollider(c)
  local C = self.colliders
  for i = #C, 1, -1 do
    if C[i] == c then C[i] = C[#C] C[#C] = nil break end
  end
  local id = c._cid
  if id then
    local cell = self.colCells[id]
    if cell then
      for i = #cell, 1, -1 do
        if cell[i] == c then cell[i] = cell[#cell] cell[#cell] = nil break end
      end
    end
    c._cid = nil
  end
end

-- Boite orientee (meme convention que S.Box) : w = largeur, d = profondeur
function E:AddBox(x, y, w, d, yaw, tag)
  local c = self:AddCollider(x, y, sqrt(w * w + d * d) * 0.5, tag)
  c.hw, c.hd, c.c, c.s = w * 0.5, d * 0.5, cos(yaw or 0), sin(yaw or 0)
  return c
end

-- Contact entre un disque et une forme : enfoncement et normale de sortie, ou nil
local function Contact(s, dx, dy, r)
  if not s.hw then
    local rr = s.r + r
    local d2 = dx * dx + dy * dy
    if d2 >= rr * rr then return nil end
    local d = sqrt(d2)
    if d < 1e-4 then return rr, 0, 1 end
    return rr - d, dx / d, dy / d
  end
  local lx, ly = dx * s.c - dy * s.s, dx * s.s + dy * s.c
  local hx, hy = s.hw, s.hd
  local qx, qy = max(-hx, min(hx, lx)), max(-hy, min(hy, ly))
  local ox, oy = lx - qx, ly - qy
  local d2 = ox * ox + oy * oy
  if d2 >= r * r then return nil end
  local depth, nx, ny
  if d2 > 1e-8 then
    local d = sqrt(d2)
    depth, nx, ny = r - d, ox / d, oy / d
  elseif hx - abs(lx) < hy - abs(ly) then
    depth, nx, ny = hx - abs(lx) + r, lx < 0 and -1 or 1, 0
  else
    depth, nx, ny = hy - abs(ly) + r, 0, ly < 0 and -1 or 1
  end
  return depth, nx * s.c + ny * s.s, ny * s.c - nx * s.s
end

-- Contact le plus profond autour d'un point. want : nil = obstacles, "soft" = buissons, "tall" = batiments
function E:Deepest(x, y, r, want)
  local cells, n, cs = self.colCells, self.spN, self.spCS
  local reach = r + self.colMaxR
  local M, invM = self.MAP, self.invMAP
  local best, bs, bx, by
  for j = floor((y - reach) / cs), floor((y + reach) / cs) do
    local row = (j % n) * n
    for i = floor((x - reach) / cs), floor((x + reach) / cs) do
      local cell = cells[row + (i % n)]
      if cell then
        for k = 1, #cell do
          local s = cell[k]
          local ok
          if want then ok = s[want] else ok = not s.soft end
          if ok then
            local dx, dy = x - s.x, y - s.y
            dx, dy = dx - M * floor(dx * invM + 0.5), dy - M * floor(dy * invM + 0.5)
            local rr = s.r + r
            if dx * dx + dy * dy < rr * rr then
              local d, nx, ny = Contact(s, dx, dy, r)
              if d and (not best or d > best) then best, bs, bx, by = d, s, nx, ny end
            end
          end
        end
      end
    end
  end
  return best, bs, bx, by
end

function E:SoftAt(x, y, r) local _, s = self:Deepest(x, y, r, "soft") return s end
function E:TallAt(x, y, r) local _, s = self:Deepest(x, y, r, "tall") return s end

function E:CheckCollision(x, y, r, checkWater)
  if checkWater and self:Barre(x, y) then return true, "water" end
  local d, s = self:Deepest(x, y, r)
  if d then return true, s end
  return false
end

-- Deplacement avec glissade : petits pas (rien n'est traverse, meme a 5 images/s), repousse le long de la normale.
-- Renvoie x, y, touche, forme (nil = eau), normale x, normale y
local SHORE = { 0.35, -0.35, 0.7, -0.7, 1.1, -1.1, 1.4, -1.4 }
function E:ResolveMove(ox, oy, nx, ny, r, checkWater)
  local M = self.MAP
  local dx, dy = self:Wrap(nx - ox), self:Wrap(ny - oy)
  local len = sqrt(dx * dx + dy * dy)
  local steps = max(1, min(24, ceil(len / (r * 0.6))))
  local sx, sy, sl = dx / steps, dy / steps, len / steps
  local x, y = ox, oy
  local hit, col, hx, hy = false, nil, nil, nil
  for _ = 1, steps do
    local px, py = x, y
    local inside = self:Deepest(px, py, r - 0.05) ~= nil
    x, y = x + sx, y + sy
    for _ = 1, 4 do
      local d, s, cx, cy = self:Deepest(x, y, r)
      if not d then break end
      if not hit or not col then col, hx, hy = s, cx, cy end
      hit = true
      -- Deja coince au depart : on sort en douceur au lieu d'etre ejecte
      if inside then d = min(d, sl + 0.5) end
      x, y = x + cx * (d + 0.001), y + cy * (d + 0.001)
      if inside then break end
    end
    -- Coin sans issue : on reste ou on etait
    if not inside and self:Deepest(x, y, r - 0.05) then x, y = px, py end
    if checkWater and self:Barre(x, y) and not self:Barre(px, py) then
      -- Rivage : on cherche la direction la plus proche qui reste au sec
      local a, ok = atan2(sx, sy), false
      if sl > 1e-4 then
        for i = 1, #SHORE do
          local b = a + SHORE[i]
          local l = sl * cos(SHORE[i])
          local tx, ty = px + sin(b) * l, py + cos(b) * l
          if not self:Barre(tx, ty) and not self:Deepest(tx, ty, r - 0.05) then x, y, ok = tx, ty, true break end
        end
      end
      if not ok then x, y = px, py end
      if not hit then hit, col, hx, hy = true, nil, sl > 1e-4 and -sx / sl or 0, sl > 1e-4 and -sy / sl or 1 end
    end
  end
  return x % M, y % M, hit, col, hx, hy
end

-- ===================== lumieres =====================
function E:AddLight(l)
  l.r2 = l.radius * l.radius
  l.invR = 1 / max(0.01, l.radius)
  l.now = 1
  if l.halo then
    l.sprite = { kind = "sprite", tex = "halo", w = l.halo, h = l.halo, foot = 0.5, add = true, unlit = true, r = l.r, g = l.g, b = l.b, bias = -6 }
  end
  self.lights[#self.lights + 1] = l
  return l
end

function E:RemoveLight(l)
  local L = self.lights
  for i = #L, 1, -1 do
    if L[i] == l then L[i] = L[#L] L[#L] = nil break end
  end
end

function E:DrawLights()
  local lit, n = self.lit, 0
  for i = #lit, 1, -1 do lit[i] = nil end
  local C, sy, cy, far, now, night = self.cam, self.sy, self.cy, self.Q.far + self.zo, self.now, self.night
  local ox, oy = self.ox, self.oy
  local M, invM = self.MAP, self.invMAP
  local lights = self.lights
  for i = 1, #lights do
    local L = lights[i]
    local fl = 1
    if L.flicker then fl = 0.88 + 0.12 * sin(now * 11 + L.x) * sin(now * 7.3 + L.y)
    elseif L.pulse then fl = 0.82 + 0.18 * sin(now * (L.pulse or 3) + L.x) end
    local pw = (L.power or 1) * fl * Lerp(L.dayPower or 0.12, 1, night)
    L.now = pw
    if pw > 0.01 then
      local dx = L.x - C.x - ox; dx = dx - M * floor(dx * invM + 0.5) + ox
      local dy = L.y - C.y - oy; dy = dy - M * floor(dy * invM + 0.5) + oy
      local z = dx * sy + dy * cy
      if z > -L.radius and z < far then
        n = n + 1
        lit[n] = L
        -- Flaque de lumiere au sol : active aussi de jour pour sorts / explosions (pw > 0.12)
        if z > 22 and (night > 0.12 or pw > 0.25) then
          local R = L.radius * 0.95
          local R2 = min(R, z * 0.62)
          local x, _, zz = self:Project(dx, dy, 0)
          local _, y0 = self:Project(dx + sy * R, dy + cy * R, 0)
          local _, y1 = self:Project(dx - sy * R2, dy - cy * R2, 0)
          local w = R * self.F / zz
          local t = Take(self.fDecal, "halo", "ARTWORK", 0, true)
          self:Rect(t, x - w, y0, 2 * w, max(2, y1 - y0))
          SetTC4(t, 0, 1, 0, 1)
          SetColor(t, L.r, L.g, L.b)
          local dayScale = night > 0.12 and 0.56 or 0.34
          SetAlpha(t, min(1, dayScale * pw * Clamp((far - z) / 120)))
        end
        local s = L.sprite
        if s then
          s.x, s.y, s.alt, s.a = L.x, L.y, L.h, min(1, 0.22 + 0.78 * pw)
          s.r, s.g, s.b = L.r, L.g, L.b
          self:Push(s)
        end
      end
    end
  end
end

-- ===================== sprites & animations =====================
local function Slot(s)
  local f = floor(s / 64)
  s = s - f * 64
  local l = floor(s / 16)
  return f + 1, LAYERS[l + 1], s - l * 16 - 8
end

local function TickAnim(o, now)
  local an = o.anim
  if not an then return end
  local order = an.order
  local idx
  if order then
    idx = order[floor(now * (an.fps or 12) + (o.ph or 0)) % #order + 1] - 1
  else
    idx = floor(now * (an.fps or 12) + (o.ph or 0)) % (an.count or 1)
  end
  local cols = an.cols or 1
  local cx, cy = idx % cols, floor(idx / cols)
  local tc = o.tc
  if not tc then tc = { 0, 1, 0, 1 } o.tc = tc end
  if an.texW then
    local px, py = cx * an.cellW, cy * an.cellH
    tc[1], tc[2] = (px + 0.5) / an.texW, (px + an.cellW - 0.5) / an.texW
    tc[3], tc[4] = (py + 0.5) / an.texH, (py + an.cellH - 0.5) / an.texH
  else
    local rows = an.rows or cols
    tc[1], tc[2] = (cx + 0.004) / cols, (cx + 0.996) / cols
    tc[3], tc[4] = (cy + 0.004) / rows, (cy + 0.996) / rows
  end
end

-- Selection multi-vues 3D (o.views = { f=face, s=profil droit, b=dos } + o.facing) selon l'angle camera
local function ResolveView(o, rel)
  if o.poseTex then return o.poseTex, o.mirror end -- pose imposee par l'animation
  local v = o.views
  if not v or not o.facing then return o.tex, o.mirror end
  local ang = (o.facing - rel) % TWO_PI
  if v.s then
    if ang < 0.72 or ang > TWO_PI - 0.72 then
      return v.b or v.f or o.tex, false
    elseif abs(ang - pi) < 0.88 then
      return v.f or o.tex, o.mirror
    else
      -- Profil droit (ang < pi) ou profil gauche en miroir (ang > pi)
      return v.s, (ang > pi)
    end
  else
    if ang < pi * 0.52 or ang > pi * 1.48 then
      return v.b or v.f or o.tex, false
    else
      return v.f or o.tex, o.mirror
    end
  end
end

function E:SpriteCoords(t, o, rel, flip, mirOv)
  local n = o.atlas
  local mir = (mirOv ~= nil) and mirOv or o.mirror
  if o.tc then
    local tc = o.tc
    local a, b, c, d = tc[1], tc[2], tc[3], tc[4]
    if mir then a, b = b, a end
    if flip then c, d = d, c end
    SetTC4(t, a, b, c, d)
  elseif n then
    local fr = o.frame or 0
    if o.heading then
      if STYLE.pixel and n == 4 then
        -- Huit directions franches, avec un seuil : la pose ne tremble pas entre deux angles
        local a = ((o.heading - rel) / TWO_PI * 8) % 8
        local d = o._dir8
        if not d or abs((a - d + 4) % 8 - 4) > 0.62 then d = floor(a + 0.5) % 8 o._dir8 = d end
        fr = d * 2
      else fr = floor((o.heading - rel) / TWO_PI * (n * n) + 0.5) % (n * n) end
    end
    local c, r = fr % n, floor(fr / n)
    local invN = 1 / n
    local a, b = (r + 0.004) * invN, (r + 0.996 - (o.cut or 0)) * invN
    local u, v = (c + 0.004) * invN, (c + 0.996) * invN
    if flip then a, b = b, a end
    if mir then u, v = v, u end
    SetTC4(t, u, v, a, b)
  elseif mir then
    SetTC4(t, 1, 0, flip and 1 or 0, flip and 0 or 1)
  elseif flip then
    SetTC4(t, 0, 1, 1, 0)
  else
    SetTC4(t, 0, 1, 0, 1)
  end
end

-- Taille d'image avec deux seuils (pas de va-et-vient a la limite). restZ : taille fixe, celle de la distance normale
function E:MidTex(o, base, w0)
  if o.restZ and self.tp > 0.5 then return VAR[base].m end -- vue de dessus : taille moyenne, jamais d'echange en route
  local px = self:PixelSize()
  local pw = (o.restZ and o.w * self.F / o.restZ or w0) / px
  local s = o._mid
  if not s then s = pw < 100 and 1 or (pw < 290 and 2 or 3)
  elseif s == 1 then if pw > 112 then s = pw > 310 and 3 or 2 end
  elseif s == 2 then if pw < 92 then s = 1 elseif pw > 310 then s = 3 end
  elseif pw < 265 then s = pw < 92 and 1 or 2 end
  o._mid = s
  return s == 1 and VAR[base].p or (s == 2 and VAR[base].m or base)
end

-- Garde des images en memoire video : un pixel quasi invisible par fichier, jamais recycle
function E:Hold(base, o)
  local H = self.held
  if not H then H = {} self.held = H end
  local list = { self:MidTex(o, base, o.w), VAR[base].b, VAR[base].o, o.restZ and VAR[base].m or nil }
  for i = 1, #list do
    local f = list[i]
    if not H[f] then
      local t = self.fDecal:CreateTexture(nil, "BACKGROUND")
      t:SetTexture(Path(f))
      t:SetSize(1, 1)
      t:SetPoint("BOTTOMLEFT", self.fDecal, "BOTTOMLEFT", 0, 0)
      t:SetAlpha(0.01)
      t:Show()
      H[f] = t
    end
  end
end

function E:DrawSprite(o, f, layer, sub, f2, layer2, sub2)
  local k1 = self.cam.k1 -- vue de dessus en place : echelle unique, images posees sur de vrais pixels
  local k = k1 or self.F / o._z
  local w0 = o.w * k
  local w, h = w0 * (o.wide or 1), o.h * k * (o.squash or 1)
  local fade = o._fade
  if o.grass then h = h * (0.35 + 0.65 * fade) end
  local x, y = o._x - w * 0.5, o._y - h * (1 - o.foot)
  if k1 and not o.grass then
    local px = self:PixelSize()
    x, y = floor(x / px + 0.513) * px, floor(y / px + 0.513) * px
  end
  if o.cut then h = h * (1 - o.cut) end
  local a = (o.a or 1) * fade * (o._see or 1)
  local rel = (o.heading or o.views) and atan2(o._dx, o._dy) or 0
  local baseTex, mir = ResolveView(o, rel)
  local lod = HasLod(baseTex)
  -- Taille d'image choisie selon les VRAIS pixels de l'ecran : en 1440p, 105 unites font pres de 200 pixels
  local tex = baseTex
  if MID[baseTex] then
    tex = self:MidTex(o, baseTex, w0)
  elseif lod and w0 / self:PixelSize() < (o.grass and 150 or 125) then
    tex = VAR[baseTex].p
  end
  local mode = o.pixel and 2 or nil

  -- Calcul du vent AVANT Rect() : fusionne Bend() dans Rect() et elimine ~1200 SetVertexOffset inutiles/image !
  local dx = 0
  if o.sway and self.hasPoly and self.Q.wind and o._z - self.zo < 480 then
    local n = STYLE.pixel and floor(self.now * 7) / 7 or self.now -- style pixel : vent anime par etapes
    local sw1 = o._sw1
    if not sw1 then
      sw1 = o.x * 0.021 + o.y * 0.013
      o._sw1, o._sw2 = sw1, o.x * 0.083
    end
    dx = o.sway * h * (sin(n * 1.7 + sw1) * 0.6 + sin(n * 3.7 + o._sw2) * 0.22 + 0.25) * (self.wind or 1)
    if o.grass and o._z - self.zo < 245 then
      local pushers = self.grassPushers
      for pi = 1, #pushers do
        local P = pushers[pi]
        if P._z then
          local px, py = o._dx - P._dx, o._dy - P._dy
          local rad = P._pushR2 or 260
          local q = px * px + py * py
          if q < rad then
            dx = dx + (o._x >= P._x and 1 or -1) * h * 0.56 * (1 - q / rad)
          end
        end
      end
    end
  end

  -- Inclinaison (creatures animees) : cisaillement, les pieds restent au sol
  if o.lean and self.hasPoly then dx = dx + o.lean * h end

  local t = Take(f, tex, layer, sub, o.add, mode)
  self:Rect(t, x, y, w, h, dx)
  self:SpriteCoords(t, o, rel, false, mir)
  if o.rot and o.rot ~= 0 then SetRot(t, o.rot) end

  if o.unlit then
    SetColor(t, o.r or 1, o.g or 1, o.b or 1)
  else
    local r, g, b
    if o.grass and #self.lit == 0 then
      local gl = self.gl
      r, g, b = gl[1], gl[2], gl[3]
    else
      r, g, b = self:Light(o.x, o.y, o.alt + o.h * 0.4, 0, 0, 1, true)
    end
    if o.glow then
      local glk = (o.glow == true) and 0.65 or o.glow
      r, g, b = Lerp(r, 1, glk), Lerp(g, 1, glk), Lerp(b, 1, glk)
    end
    -- Integration environnementale 3D unifiee (personnages, Pokemon ET arbres/buissons/rochers proches)
    local doEnv = (not o.grass) and (o.hero or o.envShade or (lod and o._z - self.zo < 460))
    if doEnv then
      local orr, ogg, obb = o.r or 1, o.g or 1, o.b or 1
      -- Legere modulation par les nuages qui defilent en plein jour
      if self.Q.clouds and not self.overcast and not self.interieur and self.night < 0.4 then
        local cl = sin((o.x + self.now * 11) * 0.0055) * cos((o.y + self.now * 5) * 0.0055)
        local cm = 0.965 + 0.055 * cl
        r, g, b = r * cm, g * cm, b * cm
      end
      -- Desaturation/refroidissement subtil par temps couvert / pluie
      if self.overcast then
        local av = (r + g + b) * 0.3333
        local dm = o.hero and 0.22 or 0.14
        r = Lerp(r, av * 0.93, dm)
        g = Lerp(g, av * 0.97, dm)
        b = Lerp(b, av * 1.05, dm)
      end
      local tr = Clamp(r * orr)
      local tg = Clamp(g * ogg)
      local tb = Clamp(b * obb)
      if self.hasVGrad and self.Q.smooth then
        local ter = o._ter
        if not ter then
          ter = self:Terrain(o.x, o.y)
          if o.static then o._ter = ter end
        end
        local br, bg, bb
        if ter == 2 then br, bg, bb = 0.72, 0.88, 0.64       -- herbe : rebond vert naturel
        elseif ter == 1 then br, bg, bb = 1.00, 0.87, 0.68   -- sable : rebond dore chaud
        elseif ter == 0 then br, bg, bb = 0.74, 0.88, 1.00   -- eau : rebond bleu ciel
        else br, bg, bb = 0.86, 0.79, 0.68 end               -- chemin : rebond terre chaude
        local gndK = max(0, 1 - (o.alt or 0) * 0.08)
        local str = o.hero and 1.0 or 0.70
        local occ = 1 - 0.21 * gndK * str
        local mixB = 0.25 * gndK * str
        -- Sommet legerement rechauffe par le soleil, bas ancre dans l'ombre et la couleur du sol
        local warm = Clamp(self.hor[1] - self.hor[3])
        local topR = Clamp(tr * (1.035 + warm * 0.055))
        local topG = Clamp(tg * (1.02 + warm * 0.01))
        local topB = Clamp(tb * (1.005 - warm * 0.04))
        local botR = Clamp(tr * occ * Lerp(1, br, mixB))
        local botG = Clamp(tg * occ * Lerp(1, bg, mixB))
        local botB = Clamp(tb * occ * Lerp(1, bb, mixB))
        SetGrad(t, 2, botR, botG, botB, topR, topG, topB, self.c1, self.c2)
      else
        SetColor(t, tr, tg, tb)
      end
    else
      SetColor(t, Clamp(r * (o.r or 1)), Clamp(g * (o.g or 1)), Clamp(b * (o.b or 1)))
    end
  end
  SetAlpha(t, a)

  if f2 and ((o.hero and o._fog > 0.018) or o._fog > 0.04) then
    t = Take(f2, VAR[baseTex].b, layer2, sub2)
    self:Rect(t, x, y, w, h, dx)
    self:SpriteCoords(t, o, rel, false, mir)
    if o.rot and o.rot ~= 0 then SetRot(t, o.rot) end
    local c = self.fogC
    SetColor(t, c[1], c[2], c[3])
    SetAlpha(t, a * o._fog)
  end

  -- Halo de surbrillance optionnel (cible, PNJ interactif)
  if o.highlight and f2 then
    local hl = o.highlight
    t = Take(f2, "halo", layer2, sub2, true)
    local hw = w * 1.25
    self:Rect(t, o._x - hw * 0.5, y - h * 0.1, hw, h * 1.2)
    SetTC4(t, 0, 1, 0, 1)
    SetColor(t, hl[1] or 1, hl[2] or 0.9, hl[3] or 0.4)
    SetAlpha(t, (hl[4] or 0.35) * fade)
  end

  if o.reflect and self.wetStrips > 0 and self.Q.reflect and not o.add and o._z - self.zo < 520 then
    t = Take(self.fRefl, tex, "BORDER", o._rs, false, mode)
    self:Rect(t, x + sin(self.now * 2.2 + o.x) * 1.4, self._hy + (self.cam.h + o.alt) * k - h * o.foot, w, h)
    self:SpriteCoords(t, o, rel, true, mir)
    local A = self.amb
    SetColor(t, A[1] * 0.8, A[2], Clamp(A[3] * 1.2))
    SetAlpha(t, 0.45 * a)
  end
end

function E:SpriteShadow(o)
  if o.alt > 60 or o._z - self.zo > 520 then return end
  local dx, dy = o._dx, o._dy
  local baseTex, mir = ResolveView(o, o.views and atan2(dx, dy) or 0)
  local lod = HasLod(baseTex)
  local A = self.amb
  local sr, sg, sb = A[1] * 0.09, A[2] * 0.11, A[3] * 0.20
  local k = self.F / o._z
  if o._z - self.zo < 360 or not self.Q.cast then
    local altF = max(0.18, 1 - o.alt * 0.032)
    local w = o.w * (o.contact or 0.5) * k * (0.85 + 0.15 * altF) * (0.45 + 0.55 * (o.wide or 1))
    altF = altF * (o.a or 1)
    local y = self._hy + self.cam.h * k
    local t = Take(self.fDecal, "ombre", "BORDER", -1)
    if self.Q.cast then w = w * 0.80 end
    local fl = 0.27 + 0.20 * self.tp -- ombre ronde vue de haut
    w = w * (1 + 0.55 * self.tp)
    self:Rect(t, o._x - w * 0.5, y - w * fl * 0.48, w, w * fl)
    SetTC4(t, 0, 1, 0, 1)
    SetColor(t, sr, sg, sb)
    local baseA = (o.is3D or o.hero) and 0.56 or 0.42
    SetAlpha(t, baseA * o._fade * altF)
    -- Double halo AO doux autour des creatures 3D au sol pour un ancrage naturel
    if o.is3D and o.alt < 3 and o._z - self.zo < 280 then
      local w2 = w * 1.35
      local t2 = Take(self.fDecal, "ombre", "BORDER", -2)
      self:Rect(t2, o._x - w2 * 0.5, y - w2 * fl * 0.5, w2, w2 * (fl + 0.01))
      SetTC4(t2, 0, 1, 0, 1)
      SetColor(t2, sr, sg, sb)
      SetAlpha(t2, 0.16 * o._fade * altF)
    end
  end
  if self.Q.cast and self.hasPoly and not o.blob then
    local hw = o.w * 0.5 * (o.wide or 1)
    local px, py = self._sunCos * hw, -self._sunSin * hw
    local k0 = o.is3D and o.alt or (o.alt - o.foot * o.h * 0.5)
    local k1 = o.alt + (1 - o.foot) * o.h * (o.squash or 1)
    local x0, y0 = dx + self.shX * k0, dy + self.shY * k0
    local x1, y1 = dx + self.shX * k1, dy + self.shY * k1
    local ax, ay, az = self:Project(x1 - px, y1 - py, 0)
    local bx, by, bz = self:Project(x1 + px, y1 + py, 0)
    local cx, cy, cz = self:Project(x0 + px, y0 + py, 0)
    local ex, ey, ez = self:Project(x0 - px, y0 - py, 0)
    local n2 = NEAR * 2
    if az < n2 or bz < n2 or cz < n2 or ez < n2 then return end
    local t = Take(self.fDecal, (lod or o.soft) and VAR[baseTex].o or baseTex, "BORDER", 0)
    self:Quad(t, ax, ay, bx, by, cx, cy, ex, ey)
    self:SpriteCoords(t, o, self.sunAz + pi, false, mir)
    SetColor(t, sr, sg, sb)
    SetAlpha(t, self.shA * o._fade * (o.a or 1) * max(0.35, 1 - o.alt * 0.015))
  end
end

-- ===================== maillages 3D (clipping plan proche + subdivision U/V adaptative + zero-GC) =====================
local VX, VY, VH, VS, VZ = {}, {}, {}, {}, {}
-- Buffers reutilises pour grille de projection (jusqu'a 9x5 = 45 sommets) et clipping plan proche (jusqu'a 6 sommets)
local GX, GY = {}, {}
local IS, IZ, IH, IU, IV = {}, {}, {}, {}, {}
local CS, CZ, CH, CU, CV = {}, {}, {}, {}, {}

function E:Vertices(o)
  local v, s = o.mesh.v, o.scale
  local c, n = cos(o.yaw), sin(o.yaw)
  local sy, cy = self.sy, self.cy
  local odx, ody, oalt = o._dx, o._dy, o.alt
  local roll = o.roll
  if roll then
    local rc, rn = cos(roll), sin(roll)
    for i = 1, #v do
      local p = v[i]
      local rx = p[1] * rc + p[3] * rn
      local rh = p[3] * rc - p[1] * rn
      local wx = odx + (rx * c + p[2] * n) * s
      local wy = ody + (p[2] * c - rx * n) * s
      VX[i], VY[i], VH[i] = wx, wy, oalt + rh * s
      VZ[i], VS[i] = wx * sy + wy * cy, wx * cy - wy * sy
    end
  else
    for i = 1, #v do
      local p = v[i]
      local px, py = p[1], p[2]
      local wx = odx + (px * c + py * n) * s
      local wy = ody + (py * c - px * n) * s
      VX[i], VY[i], VH[i] = wx, wy, oalt + p[3] * s
      VZ[i], VS[i] = wx * sy + wy * cy, wx * cy - wy * sy
    end
  end
end

local function Normal(a, b, c, d)
  local x1, y1, h1 = VX[c] - VX[a], VY[c] - VY[a], VH[c] - VH[a]
  local x2, y2, h2 = VX[d] - VX[b], VY[d] - VY[b], VH[d] - VH[b]
  local nx, ny, nh = y2 * h1 - h2 * y1, h2 * x1 - x2 * h1, x2 * y1 - y2 * x1
  local l = sqrt(nx * nx + ny * ny + nh * nh)
  if l < 1e-6 then return 0, 0, 1 end
  local il = 1 / l
  return nx * il, ny * il, nh * il
end

function E:Tint(t, r, g, b, r2, g2, b2)
  if r2 and self.hasGrad then
    SetGrad(t, 1, r, g, b, r2, g2, b2, self.c1, self.c2)
  elseif r2 then
    SetColor(t, (r + r2) * 0.5, (g + g2) * 0.5, (b + b2) * 0.5)
  else
    SetColor(t, r, g, b)
  end
end

-- Zero-allocation UV mapping (pas de closure interne !)
local function CoordsUV(t, q, u0, u1, v0, v1)
  local U = q.uv
  if not U then
    local su, sv = q.su or 1, q.sv or 1
    SetTC4(t, u0 * su, u1 * su, v0 * sv, v1 * sv)
    return
  end
  local a1, a2, b1, b2, c1, c2, d1, d2 = U[1], U[2], U[3], U[4], U[5], U[6], U[7], U[8]
  local iu0, iu1, iv0, iv1 = 1 - u0, 1 - u1, 1 - v0, 1 - v1
  local p1, r1, s1, w1 = iu0 * iv0, u0 * iv0, u0 * v0, iu0 * v0
  local p2, r2, s2, w2 = iu0 * iv1, u0 * iv1, u0 * v1, iu0 * v1
  local p3, r3, s3, w3 = iu1 * iv0, u1 * iv0, u1 * v0, iu1 * v0
  local p4, r4, s4, w4 = iu1 * iv1, u1 * iv1, u1 * v1, iu1 * v1
  SetTC8(t,
    a1 * p1 + b1 * r1 + c1 * s1 + d1 * w1, a2 * p1 + b2 * r1 + c2 * s1 + d2 * w1,
    a1 * p2 + b1 * r2 + c1 * s2 + d1 * w2, a2 * p2 + b2 * r2 + c2 * s2 + d2 * w2,
    a1 * p3 + b1 * r3 + c1 * s3 + d1 * w3, a2 * p3 + b2 * r3 + c2 * s3 + d2 * w3,
    a1 * p4 + b1 * r4 + c1 * s4 + d1 * w4, a2 * p4 + b2 * r4 + c2 * s4 + d2 * w4
  )
end

-- Applique les UVs arbitraires aux 4 coins (u, v) d'un polygone decoupe
local function CoordsClipped(t, q, ua, va, ub, vb, uc, vc, ud, vd)
  local U = q.uv
  if not U then
    local su, sv = q.su or 1, q.sv or 1
    -- Ordre WoW SetTexCoord 8 args : UL(a), LL(d), UR(b), LR(c)
    SetTC8(t, ua * su, va * sv, ud * su, vd * sv, ub * su, vb * sv, uc * su, vc * sv)
    return
  end
  local a1, a2, b1, b2, c1, c2, d1, d2 = U[1], U[2], U[3], U[4], U[5], U[6], U[7], U[8]
  local pa, ra, sa, wa = (1 - ua) * (1 - va), ua * (1 - va), ua * va, (1 - ua) * va
  local pd, rd, sd, wd = (1 - ud) * (1 - vd), ud * (1 - vd), ud * vd, (1 - ud) * vd
  local pb, rb, sb, wb = (1 - ub) * (1 - vb), ub * (1 - vb), ub * vb, (1 - ub) * vb
  local pc, rc, sc, wc = (1 - uc) * (1 - vc), uc * (1 - vc), uc * vc, (1 - uc) * vc
  SetTC8(t,
    a1 * pa + b1 * ra + c1 * sa + d1 * wa, a2 * pa + b2 * ra + c2 * sa + d2 * wa,
    a1 * pd + b1 * rd + c1 * sd + d1 * wd, a2 * pd + b2 * rd + c2 * sd + d2 * wd,
    a1 * pb + b1 * rb + c1 * sb + d1 * wb, a2 * pb + b2 * rb + c2 * sb + d2 * wb,
    a1 * pc + b1 * rc + c1 * sc + d1 * wc, a2 * pc + b2 * rc + c2 * sc + d2 * wc
  )
end

-- Decoupe Sutherland-Hodgman d'un quad (a,b,c,d) contre z >= NEAR (zero allocation)
local function ClipNearQuad(a, b, c, d)
  IS[1], IZ[1], IH[1], IU[1], IV[1] = VS[a], VZ[a], VH[a], 0, 0
  IS[2], IZ[2], IH[2], IU[2], IV[2] = VS[b], VZ[b], VH[b], 1, 0
  IS[3], IZ[3], IH[3], IU[3], IV[3] = VS[c], VZ[c], VH[c], 1, 1
  IS[4], IZ[4], IH[4], IU[4], IV[4] = VS[d], VZ[d], VH[d], 0, 1
  local nOut = 0
  local ps, pz, ph, pu, pv = IS[4], IZ[4], IH[4], IU[4], IV[4]
  local pIn = pz >= NEAR
  for i = 1, 4 do
    local cs, cz, ch, cu, cv = IS[i], IZ[i], IH[i], IU[i], IV[i]
    local cIn = cz >= NEAR
    if cIn ~= pIn then
      local t = (NEAR - pz) / (cz - pz)
      nOut = nOut + 1
      CS[nOut] = ps + (cs - ps) * t
      CZ[nOut] = NEAR
      CH[nOut] = ph + (ch - ph) * t
      CU[nOut] = pu + (cu - pu) * t
      CV[nOut] = pv + (cv - pv) * t
    end
    if cIn then
      nOut = nOut + 1
      CS[nOut], CZ[nOut], CH[nOut], CU[nOut], CV[nOut] = cs, cz, ch, cu, cv
    end
    ps, pz, ph, pu, pv, pIn = cs, cz, ch, cu, cv, cIn
  end
  return nOut
end

-- Emission d'un quad decoupe au plan proche (zero closure)
function E:EmitClippedQuad(f, tex, layer, sub, mode, f2, layer2, sub2, q, r, g, bl, r2, g2, b2, qa, fade, i1, i2, i3, i4)
  local t = Take(f, tex, layer, sub, false, mode)
  self:Quad(t, GX[i1], GY[i1], GX[i2], GY[i2], GX[i3], GY[i3], GX[i4], GY[i4])
  CoordsClipped(t, q, CU[i1], CV[i1], CU[i2], CV[i2], CU[i3], CV[i3], CU[i4], CV[i4])
  self:Tint(t, r, g, bl, r2, g2, b2)
  SetAlpha(t, qa)
  self.stats.quads = self.stats.quads + 1
  if q.lit and self.night > 0.1 then
    t = Take(f2, q.lit, layer2, sub2, true, 1)
    self:Quad(t, GX[i1], GY[i1], GX[i2], GY[i2], GX[i3], GY[i3], GX[i4], GY[i4])
    CoordsClipped(t, q, CU[i1], CV[i1], CU[i2], CV[i2], CU[i3], CV[i3], CU[i4], CV[i4])
    SetColor(t, 1, 0.74, 0.36)
    SetAlpha(t, self.night * fade)
  end
end

-- ---------- lissage des contours ----------
-- L'interface de WoW n'a pas d'anticrenelage : on borde chaque silhouette d'un liseré degrade d'un pixel.
-- Teinte moyenne du bord de chaque texture opaque (les textures absentes d'ici ne sont pas lissees)
local EDGE = { blanc = { 1, 1, 1 }, bassin = { 0.36, 0.66, 0.82 }, f_toit = { 0.74, 0.77, 0.74 }, f_pierre = { 0.56, 0.58, 0.56 }, f_bois = { 0.54, 0.42, 0.31 }, f_devant = { 0.31, 0.35, 0.20 }, f_arriere = { 0.44, 0.36, 0.28 }, f_cote = { 0.59, 0.54, 0.46 } }
local FT, FCr, FCg, FCb = {}, {}, {}, {}

-- Aretes d'un maillage, avec la ou les deux faces qui les partagent (calcule une seule fois)
local function Edges(mesh)
  local list, seen, n = {}, {}, #mesh.v + 1
  for i = 1, #mesh.f do
    local q = mesh.f[i]
    for k = 1, 4 do
      local a, b = q[k], q[k % 4 + 1]
      local va, vb, no = mesh.v[a], mesh.v[b], mesh.noEdge
      -- Ni les aretes posees au sol, ni celles cachees sous une autre piece
      if a ~= b and not (abs(va[3]) <= 0.01 and abs(vb[3]) <= 0.01) and not (no and no[a] and no[b]) then
        local key = (a < b and a or b) * n + (a < b and b or a)
        local ed = seen[key]
        if ed then ed[4] = i
        else
          ed = { a, b, i }
          seen[key] = ed
          list[#list + 1] = ed
        end
      end
    end
  end
  mesh.edges = list
  return list
end

-- Taille d'un vrai pixel de l'ecran, en unites du moteur
function E:PixelSize()
  if self._px and (self._pxT or 0) > self.now then return self._px end
  local px
  if GetPhysicalScreenSize and self.root.GetEffectiveScale then
    local ok, _, h = pcall(GetPhysicalScreenSize)
    local sc = self.root:GetEffectiveScale()
    if ok and type(h) == "number" and h > 0 and sc and sc > 0 then px = 768 / h / sc end
  end
  self._px, self._pxT = max(0.4, min(2, px or 1.17)), self.now + 2
  return self._px
end

function E:DrawEdges(o, f, layer, sub)
  local mesh, fade, fog, fc = o.mesh, o._fade, o._fog or 0, self.fogC
  local F, cx0, hy0, camH, W, H = self.F, self._cx, self._hy, self.cam.h, self.W, self.H
  local wpx = self:PixelSize() * 1.35
  for _, ed in ipairs(mesh.edges or Edges(mesh)) do
    local i, j = ed[3], ed[4]
    local fi, fj = FT[i], j and FT[j]
    if (fi and not fj) or (fj and not fi) then
      local k = fi and i or j
      local q = mesh.f[k]
      local ec = EDGE[q.tex or "blanc"]
      if ec and not q.a then
        local a, b = ed[1], ed[2]
        local ka, kb = F / VZ[a], F / VZ[b]
        local ax, ay = cx0 + VS[a] * ka, hy0 + (camH - VH[a]) * ka
        local bx, by = cx0 + VS[b] * kb, hy0 + (camH - VH[b]) * kb
        local ex, ey = bx - ax, by - ay
        local l = sqrt(ex * ex + ey * ey)
        if l > 2 and max(ax, bx) > 0 and min(ax, bx) < W and max(ay, by) > 0 and min(ay, by) < H then
          -- Vers l'exterieur : a l'oppose du centre de la face
          local mx, my = 0, 0
          for c = 1, 4 do
            local p = q[c]
            local kp = F / VZ[p]
            mx, my = mx + VS[p] * kp * 0.25, my - VH[p] * kp * 0.25 + camH * kp * 0.25
          end
          mx, my = mx + cx0, my + hy0
          local nx, ny = -ey / l * wpx, ex / l * wpx
          if nx * (ax - mx) + ny * (ay - my) < 0 then nx, ny = -nx, -ny end
          local t = Take(f, "bord", layer, sub)
          self:Quad(t, ax, ay, bx, by, bx + nx, by + ny, ax + nx, ay + ny)
          SetTC4(t, 0.1, 0.9, 0.02, 0.98)
          SetColor(t, Lerp(FCr[k] * ec[1], fc[1], fog), Lerp(FCg[k] * ec[2], fc[2], fog), Lerp(FCb[k] * ec[3], fc[3], fog))
          SetAlpha(t, 0.88 * fade)
          self.stats.edges = (self.stats.edges or 0) + 1
        end
      end
    end
  end
end

function E:DrawMesh(o, f, layer, sub, f2, layer2, sub2)
  if not self.hasPoly then return end
  self:Vertices(o)
  local faces, C, fog = o.mesh.f, self.cam, o._fog or 0
  local yc, yn = cos(o.yaw), sin(o.yaw)
  local refl = o.reflect and self.Q.reflect and self.wetStrips > 0 and o._z - self.zo < 480
  local W, H, F, cx0, hy0, camH = self.W, self.H, self.F, self._cx, self._hy, C.h
  local split = self.Q.split
  local fade = o._fade
  local bx0, by0, bx1, by1 = 1e9, 1e9, -1e9, -1e9

  for i = 1, #faces do
    FT[i] = false
    local q = faces[i]
    local a, b, c, d = q[1], q[2], q[3], q[4]
    local za, zb, zc, zd = VZ[a], VZ[b], VZ[c], VZ[d]
    local zmax = za > zb and za or zb
    if zc > zmax then zmax = zc end
    if zd > zmax then zmax = zd end
    if zmax > NEAR then
      local nx, ny, nh = Normal(a, b, c, d)
      local mx, my, mh = (VX[a] + VX[c]) * 0.5, (VY[a] + VY[c]) * 0.5, (VH[a] + VH[c]) * 0.5
      local front = nx * mx + ny * my + nh * (mh - camH) < 0
      if q.two and not front then front, nx, ny, nh = true, -nx, -ny, -nh end
      local zn = za < zb and za or zb
      if zc < zn then zn = zc end
      if zd < zn then zn = zd end
      local mirror = refl and zn > NEAR and (nx * mx + ny * my - nh * (mh + camH) < 0)

      if front or mirror then
        local r, g, bl, r2, g2, b2
        if q.glow then
          local k = Lerp(0.84, 1, self.night)
          r, g, bl = q.r * k, q.g * k, q.b * k
        elseif q.nl and self.Q.smooth then
          local p, s = q.nl, q.nr
          r, g, bl = self:Light(C.x + mx, C.y + my, mh, p[1] * yc + p[2] * yn, p[2] * yc - p[1] * yn, p[3])
          r2, g2, b2 = self:Light(C.x + mx, C.y + my, mh, s[1] * yc + s[2] * yn, s[2] * yc - s[1] * yn, s[3])
          r, g, bl = Clamp(r * q.r), Clamp(g * q.g), Clamp(bl * q.b)
          r2, g2, b2 = Clamp(r2 * q.r), Clamp(g2 * q.g), Clamp(b2 * q.b)
        else
          r, g, bl = self:Light(C.x + mx, C.y + my, mh, nx, ny, nh)
          r, g, bl = Clamp(r * q.r), Clamp(g * q.g), Clamp(bl * q.b)
        end

        if front and zn > NEAR then
          FT[i] = true
          if r2 then FCr[i], FCg[i], FCb[i] = (r + r2) * 0.5, (g + g2) * 0.5, (bl + b2) * 0.5
          else FCr[i], FCg[i], FCb[i] = r, g, bl end
        end
        local tex = q.tex or "blanc"
        local mode = q.tex and 1 or nil
        local qa = (q.a or 1) * fade

        if front then
          if zn > NEAR then
            -- Chemin rapide : tous les sommets devant NEAR
            local ka, kb, kc, kd = F / za, F / zb, F / zc, F / zd
            local pax, pay = cx0 + VS[a] * ka, hy0 + (camH - VH[a]) * ka
            local pbx, pby = cx0 + VS[b] * kb, hy0 + (camH - VH[b]) * kb
            local pcx, pcy = cx0 + VS[c] * kc, hy0 + (camH - VH[c]) * kc
            local pdx, pdy = cx0 + VS[d] * kd, hy0 + (camH - VH[d]) * kd

            -- Rejet ecran rapide (face entierement hors fenetre)
            local fx0 = min(pax, pbx, pcx, pdx)
            local fx1 = max(pax, pbx, pcx, pdx)
            local fy0 = min(pay, pby, pcy, pdy)
            local fy1 = max(pay, pby, pcy, pdy)
            if fx1 >= 0 and fx0 <= W and fy1 >= 0 and fy0 <= H then
              if fx0 < bx0 then bx0 = fx0 end
              if fy0 < by0 then by0 = fy0 end
              if fx1 > bx1 then bx1 = fx1 end
              if fy1 > by1 then by1 = fy1 end

              -- Subdivision directionnelle intelligente : separe U et V !
              local n, m = 1, 1
              if q.tex and not r2 and split > 1 then
                local ru1 = za > zb and (za / zb) or (zb / za)
                local ru2 = zd > zc and (zd / zc) or (zc / zd)
                local ru = ru1 > ru2 and ru1 or ru2
                local rv1 = za > zd and (za / zd) or (zd / za)
                local rv2 = zb > zc and (zb / zc) or (zc / zb)
                local rv = rv1 > rv2 and rv1 or rv2
                local spanU = max(abs(pbx - pax), abs(pcx - pdx))
                local spanV = max(abs(pdy - pay), abs(pcy - pby))
                if ru > 1.04 and spanU > 22 then
                  n = min(split, max(1, floor((ru - 1) * 15 + 1)), max(1, floor(spanU / 18)))
                end
                if rv > 1.06 and spanV > 22 then
                  m = min(4, split, max(1, floor((rv - 1) * 12 + 1)), max(1, floor(spanV / 18)))
                end
              end

              if n == 1 and m == 1 then
                local t = Take(f, tex, layer, sub, false, mode)
                self:Quad(t, pax, pay, pbx, pby, pcx, pcy, pdx, pdy)
                CoordsUV(t, q, 0, 1, 0, 1)
                self:Tint(t, r, g, bl, r2, g2, b2)
                SetAlpha(t, qa)
                self.stats.quads = self.stats.quads + 1
                if q.lit and self.night > 0.1 then
                  t = Take(f2, q.lit, layer2, sub2, true, 1)
                  self:Quad(t, pax, pay, pbx, pby, pcx, pcy, pdx, pdy)
                  CoordsUV(t, q, 0, 1, 0, 1)
                  SetColor(t, 1, 0.74, 0.36)
                  SetAlpha(t, self.night * fade)
                end
              else
                -- Pre-projection partagee des (n+1)*(m+1) sommets de la grille
                local sa, sb, sc2, sd2 = VS[a], VS[b], VS[c], VS[d]
                local ha, hb, hc, hd = VH[a], VH[b], VH[c], VH[d]
                local cols = n + 1
                for l = 0, m do
                  local v = l / m
                  local iv = 1 - v
                  local sl = sa * iv + sd2 * v
                  local sr = sb * iv + sc2 * v
                  local zl = za * iv + zd * v
                  local zr = zb * iv + zc * v
                  local hl = ha * iv + hd * v
                  local hr = hb * iv + hc * v
                  local row = l * cols
                  for j = 0, n do
                    local u = j / n
                    local gz = zl + (zr - zl) * u
                    local gk = F / gz
                    local idx = row + j + 1
                    GX[idx] = cx0 + (sl + (sr - sl) * u) * gk
                    GY[idx] = hy0 + (camH - (hl + (hr - hl) * u)) * gk
                  end
                end
                local doLit = q.lit and self.night > 0.1
                local litA = doLit and (self.night * fade) or 0
                for l = 0, m - 1 do
                  local v0, v1 = l / m, (l + 1) / m
                  local r0, r1 = l * cols + 1, (l + 1) * cols + 1
                  for j = 0, n - 1 do
                    local u0, u1 = j / n, (j + 1) / n
                    local i00, i10, i11, i01 = r0 + j, r0 + j + 1, r1 + j + 1, r1 + j
                    local qax, qay, qbx, qby = GX[i00], GY[i00], GX[i10], GY[i10]
                    local qcx, qcy, qdx, qdy = GX[i11], GY[i11], GX[i01], GY[i01]
                    local t = Take(f, tex, layer, sub, false, mode)
                    self:Quad(t, qax, qay, qbx, qby, qcx, qcy, qdx, qdy)
                    CoordsUV(t, q, u0, u1, v0, v1)
                    self:Tint(t, r, g, bl, r2, g2, b2)
                    SetAlpha(t, qa)
                    self.stats.quads = self.stats.quads + 1
                    if doLit then
                      t = Take(f2, q.lit, layer2, sub2, true, 1)
                      self:Quad(t, qax, qay, qbx, qby, qcx, qcy, qdx, qdy)
                      CoordsUV(t, q, u0, u1, v0, v1)
                      SetColor(t, 1, 0.74, 0.36)
                      SetAlpha(t, litA)
                    end
                  end
                end
              end

              -- Passe brume : un seul quad uni suffit pour toute la face (pixel-identique, jusqu'a 31x moins de textures !)
              if fog > 0.05 and not q.glow then
                local t = Take(f2, "blanc", layer2, min(7, sub2))
                self:Quad(t, pax, pay, pbx, pby, pcx, pcy, pdx, pdy)
                SetTC4(t, 0, 1, 0, 1)
                local fc = self.fogC
                SetColor(t, fc[1], fc[2], fc[3])
                SetAlpha(t, fog * fade)
              end
            end
          else
            -- Decoupe au plan proche (Sutherland-Hodgman) : aucun popping de mur ou pont !
            local nv = ClipNearQuad(a, b, c, d)
            if nv >= 3 then
              for p = 1, nv do
                local gk = F / CZ[p]
                GX[p] = cx0 + CS[p] * gk
                GY[p] = hy0 + (camH - CH[p]) * gk
              end
              if nv == 3 then
                self:EmitClippedQuad(f, tex, layer, sub, mode, f2, layer2, sub2, q, r, g, bl, r2, g2, b2, qa, fade, 1, 2, 3, 3)
              elseif nv == 4 then
                self:EmitClippedQuad(f, tex, layer, sub, mode, f2, layer2, sub2, q, r, g, bl, r2, g2, b2, qa, fade, 1, 2, 3, 4)
              else
                self:EmitClippedQuad(f, tex, layer, sub, mode, f2, layer2, sub2, q, r, g, bl, r2, g2, b2, qa, fade, 1, 2, 3, 4)
                self:EmitClippedQuad(f, tex, layer, sub, mode, f2, layer2, sub2, q, r, g, bl, r2, g2, b2, qa, fade, 1, 4, 5, 5)
              end
            end
          end
        end

        if mirror then
          local ka, kb, kc, kd = F / za, F / zb, F / zc, F / zd
          local ax, ay = cx0 + VS[a] * ka, hy0 + (camH + VH[a]) * ka
          local bx, by = cx0 + VS[b] * kb, hy0 + (camH + VH[b]) * kb
          local cx, cy = cx0 + VS[c] * kc, hy0 + (camH + VH[c]) * kc
          local dx, dy = cx0 + VS[d] * kd, hy0 + (camH + VH[d]) * kd
          local t = Take(self.fRefl, tex, "BORDER", o._rs, false, mode)
          self:Quad(t, ax, ay, bx, by, cx, cy, dx, dy)
          CoordsUV(t, q, 0, 1, 0, 1)
          SetColor(t, r * 0.6, g * 0.75, bl * 0.9)
          SetAlpha(t, 0.45 * fade)
        end
      end
    end
  end

  if self.Q.edge and not self.noSmooth and o._z - self.zo < self.Q.edge and bx1 >= bx0 then self:DrawEdges(o, f2, layer2, min(7, sub2)) end
  if bx1 >= bx0 then o._bx0, o._by0, o._bx1, o._by1 = bx0, by0, bx1, by1 else o._bx0 = nil end
end

-- ---------- ombre portee d'un seul tenant ----------
-- Contour convexe des sommets projetes au sol, puis un bord degrade qui s'elargit avec la hauteur
-- (net au pied de l'objet, doux au bout). Le contour est garde tant que le soleil et l'objet ne bougent pas.
local HP, HC = {}, {}
local function ByX(p, q) if p[1] ~= q[1] then return p[1] < q[1] end return p[2] < q[2] end
local function Cross(o, a, b) return (a[1] - o[1]) * (b[2] - o[2]) - (a[2] - o[2]) * (b[1] - o[1]) end

function E:BuildHull(o, K)
  local v, s, sx, sy = o.mesh.cast or o.mesh.v, o.scale, self.shX, self.shY
  local c, n = cos(o.yaw), sin(o.yaw)
  local N = #v
  for i = 1, N do
    local p, t = v[i], HP[i] or {}
    local h = max(0, o.alt + p[3] * s)
    t[1], t[2], t[3] = (p[1] * c + p[2] * n) * s + sx * h, (p[2] * c - p[1] * n) * s + sy * h, h
    HP[i] = t
  end
  for i = N + 1, #HP do HP[i] = nil end
  table.sort(HP, ByX)
  local m = 0
  for i = 1, N do
    while m >= 2 and Cross(HC[m - 1], HC[m], HP[i]) <= 0 do m = m - 1 end
    m = m + 1
    HC[m] = HP[i]
  end
  local low = m + 1
  for i = N - 1, 1, -1 do
    while m >= low and Cross(HC[m - 1], HC[m], HP[i]) <= 0 do m = m - 1 end
    m = m + 1
    HC[m] = HP[i]
  end
  m = m - 1
  -- Sommets presque confondus : un seul suffit
  local k = 0
  for i = 1, m do
    local p, q = HC[i], k > 0 and HC[k]
    if not q or (p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2 > 0.5 then k = k + 1 HC[k] = p end
  end
  if k > 1 and (HC[k][1] - HC[1][1]) ^ 2 + (HC[k][2] - HC[1][2]) ^ 2 <= 0.5 then k = k - 1 end
  K.sx, K.sy, K.yaw, K.alt = sx, sy, o.yaw, o.alt
  -- Objet tres elance (reverbere, poteau) : quatre coins suffisent, sans facettes plus fines qu'un pixel
  if k > 4 then
    local a, b, far = HC[1], HC[1], 0
    for i = 1, k do for j = i + 1, k do
      local l = (HC[i][1] - HC[j][1]) ^ 2 + (HC[i][2] - HC[j][2]) ^ 2
      if l > far then a, b, far = HC[i], HC[j], l end
    end end
    local l = sqrt(far)
    local ux, uy = (b[1] - a[1]) / l, (b[2] - a[2]) / l
    local lo0, hi0, lo1, hi1 = 0, 0, 0, 0
    for i = 1, k do
      local px, py = HC[i][1] - a[1], HC[i][2] - a[2]
      local s1, s2 = px * ux + py * uy, py * ux - px * uy
      if s1 < l * 0.5 then lo0, hi0 = min(lo0, s2), max(hi0, s2) else lo1, hi1 = min(lo1, s2), max(hi1, s2) end
    end
    if max(hi0, hi1) - min(lo0, lo1) < l * 0.16 then
      local C4 = K.c4 or { {}, {}, {}, {} }
      K.c4 = C4
      local function Set(t, p, e) t[1], t[2], t[3] = p[1] - uy * e, p[2] + ux * e, p[3] end
      Set(C4[1], a, lo0) Set(C4[2], b, min(lo1, -0.2)) Set(C4[3], b, max(hi1, 0.2)) Set(C4[4], a, hi0)
      if hi0 - lo0 < 0.4 then Set(C4[1], a, -0.2) Set(C4[4], a, 0.2) end
      for i = 1, 4 do HC[i] = C4[i] end
      k = 4
    end
  end
  K.n = k
  if k < 3 then K.n = 0 return end
  -- Plus petite largeur de l'ombre : le fondu interieur ne doit pas la manger
  local wide = 1e9
  for i = 1, k do
    local a, b = HC[i], HC[i % k + 1]
    local l, far = sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2), 0
    for j = 1, k do far = max(far, Cross(a, b, HC[j]) / l) end
    wide = min(wide, far, k <= 6 and l or far)
  end
  for i = 1, k do
    local p, a, b = HC[i], HC[(i - 2) % k + 1], HC[i % k + 1]
    local x1, y1, x2, y2 = p[1] - a[1], p[2] - a[2], b[1] - p[1], b[2] - p[2]
    local l1, l2 = sqrt(x1 * x1 + y1 * y1), sqrt(x2 * x2 + y2 * y2)
    local nx, ny = y1 / l1 + y2 / l2, -x1 / l1 - x2 / l2
    local l = max(0.02, sqrt(nx * nx + ny * ny))
    local w = 0.35 + 0.05 * p[3]
    local g = 1 / max(0.45, l * 0.5) / l
    local wi = min(w, wide * 0.32)
    local t = K[i] or {}
    t[1], t[2], t[3], t[4] = p[1] - nx * g * wi, p[2] - ny * g * wi, p[1] + nx * g * w, p[2] + ny * g * w
    K[i] = t
  end
end

local SX, SY, SZ = {}, {}, {}
local function ClipLine(ax, ay, bx, by, sy, cy, n)
  local za, zb = ax * sy + ay * cy, bx * sy + by * cy
  if za < n and zb < n then return nil end
  if za < n then local k = (n - za) / (zb - za) ax, ay = ax + (bx - ax) * k, ay + (by - ay) * k
  elseif zb < n then local k = (n - zb) / (za - zb) bx, by = bx + (ax - bx) * k, by + (ay - by) * k end
  return ax, ay, bx, by
end

function E:HullShadow(o)
  local K = o._hull
  if not K then K = { n = 0, sx = 1e9 } o._hull = K end
  if abs(K.sx - self.shX) > 0.006 or abs(K.sy - self.shY) > 0.006 or K.yaw ~= o.yaw or K.alt ~= o.alt then self:BuildHull(o, K) end
  local n = K.n
  if n < 3 then return end
  local dx, dy, sy, cy, near = o._dx, o._dy, self.sy, self.cy, NEAR * 2 + 0.1
  local A = self.amb
  local r, g, b, al = A[1] * 0.09, A[2] * 0.11, A[3] * 0.20, self.shA * o._fade
  -- Coeur de l'ombre, coupe au plan proche
  local soft = not self.noSmooth and o._z - self.zo < 300 -- au loin la penombre ferait moins d'un pixel : contour simple
  local m = 0
  for i = 1, n do
    local p, q = K[i], K[i % n + 1]
    local ax, ay, bx, by = dx + p[1], dy + p[2], dx + q[1], dy + q[2]
    if not soft then
      ax, ay = dx + (p[1] + p[3]) * 0.5, dy + (p[2] + p[4]) * 0.5
      bx, by = dx + (q[1] + q[3]) * 0.5, dy + (q[2] + q[4]) * 0.5
    end
    local za = ax * sy + ay * cy
    local x1, y1, x2, y2 = ClipLine(ax, ay, bx, by, sy, cy, near)
    if x1 then
      m = m + 1
      SX[m], SY[m] = x1, y1
      if bx * sy + by * cy < near then m = m + 1 SX[m], SY[m] = x2, y2 end
    end
  end
  for i = 1, m do SX[i], SY[i] = self:Project(SX[i], SY[i], 0) end
  for i = 2, m - 1, 2 do
    local j = min(m, i + 2)
    local t = Take(self.fDecal, "blanc", "BORDER", 0)
    self:Quad(t, SX[1], SY[1], SX[i], SY[i], SX[i + 1], SY[i + 1], SX[j], SY[j])
    SetTC4(t, 0, 1, 0, 1)
    SetColor(t, r, g, b)
    SetAlpha(t, al)
  end
  if not soft then return end
  -- Penombre
  for i = 1, n do
    local p, q = K[i], K[i % n + 1]
    local ax, ay, bx, by = ClipLine(dx + p[1], dy + p[2], dx + q[1], dy + q[2], sy, cy, near)
    local cx, cy2, ex, ey = ClipLine(dx + p[3], dy + p[4], dx + q[3], dy + q[4], sy, cy, near)
    if ax and cx then
      local x1, y1 = self:Project(ax, ay, 0)
      local x2, y2 = self:Project(bx, by, 0)
      local x3, y3 = self:Project(ex, ey, 0)
      local x4, y4 = self:Project(cx, cy2, 0)
      local t = Take(self.fDecal, "bord", "BORDER", 0)
      self:Quad(t, x1, y1, x2, y2, x3, y3, x4, y4)
      SetTC4(t, 0.1, 0.9, 0.02, 0.98)
      SetColor(t, r, g, b)
      SetAlpha(t, al)
    end
  end
end

function E:MeshShadow(o)
  if not self.hasPoly or not self.Q.cast or o._z - self.zo > 560 then return end
  if o.mesh.convex and not o.roll then return self:HullShadow(o) end
  self:Vertices(o)
  local sx, sy, faces = self.shX, self.shY, o.mesh.f
  local fade, shA = o._fade, self.shA
  for i = 1, #faces do
    local q = faces[i]
    local a, b, c, d = q[1], q[2], q[3], q[4]
    local nx, ny, nh = Normal(a, b, c, d)
    local k = nh - nx * sx - ny * sy
    if k > 0.01 or (q.two and k < -0.01) then
      local ax, ay, az = self:Project(VX[a] + sx * VH[a], VY[a] + sy * VH[a], 0)
      local bx, by, bz = self:Project(VX[b] + sx * VH[b], VY[b] + sy * VH[b], 0)
      local cx, cy, cz = self:Project(VX[c] + sx * VH[c], VY[c] + sy * VH[c], 0)
      local dx, dy, dz = self:Project(VX[d] + sx * VH[d], VY[d] + sy * VH[d], 0)
      local n2 = NEAR * 2
      if az > n2 and bz > n2 and cz > n2 and dz > n2 then
        local t = Take(self.fDecal, "blanc", "BORDER", 0)
        self:Quad(t, ax, ay, bx, by, cx, cy, dx, dy)
        SetTC4(t, 0, 1, 0, 1)
        SetColor(t, 0.02, 0.03, 0.10)
        SetAlpha(t, shA * fade)
      end
    end
  end
end

-- Ombre de contact d'un batiment (zero closure !)
function E:MeshAO(o)
  if not self.hasPoly or o._z - self.zo > 620 then return end
  local c, n = cos(o.yaw), sin(o.yaw)
  local w, d = o.ao[1], o.ao[2]
  local odx, ody = o._dx, o._dy
  local wc, wn, dc, dn = w * c, w * n, d * c, d * n
  local ax, ay, az = self:Project(odx - wc + dn, ody + dc + wn, 0)
  local bx, by, bz = self:Project(odx + wc + dn, ody + dc - wn, 0)
  local cx, cy, cz = self:Project(odx + wc - dn, ody - dc - wn, 0)
  local dx, dy, dz = self:Project(odx - wc - dn, ody - dc + wn, 0)
  local n2 = NEAR * 2
  if az < n2 or bz < n2 or cz < n2 or dz < n2 then return end
  local t = Take(self.fDecal, "ao", "BORDER", -2)
  self:Quad(t, ax, ay, bx, by, cx, cy, dx, dy)
  SetTC4(t, 0, 1, 0, 1)
  SetColor(t, 0.02, 0.05, 0.06)
  SetAlpha(t, 0.62 * o._fade)
end

-- ===================== herbe 3D avec LOD progressif =====================
function E:SetGrass(opt)
  if not opt then self.gr = nil return end
  local n = floor(self.MAP / (opt.cell or 9) + 0.5)
  self.gr = { n = n, cs = self.MAP / n, cells = {}, density = opt.density, tint = opt.tint, tex = opt.tex or "herbes" }
end

local function Hash(i, j, k)
  local v = sin(i * 127.1 + j * 311.7 + k * 74.7) * 43758.5453
  return v - floor(v)
end

local WHITE = { 1, 1, 1 }
function E:GrassCell(i, j)
  local G = self.gr
  local ox, oy = Hash(i, j, 1) * G.cs, Hash(i, j, 2) * G.cs
  local x, y = i * G.cs + ox, j * G.cs + oy
  if self:Terrain(x, y) ~= 2 or self:Terrain(x + 5, y) ~= 2 or self:Terrain(x - 5, y) ~= 2 or self:Terrain(x, y + 5) ~= 2 or self:Terrain(x, y - 5) ~= 2 then return false end
  local d, tall, gk = G.density(x, y)
  if Hash(i, j, 3) > d then return false end
  local big, v = Hash(i, j, 4) < tall, 0.90 + 0.16 * Hash(i, j, 5)
  local s = (big and 19 or 12.5) * (0.85 + 0.35 * Hash(i, j, 6)) * (gk or 1)
  local tn = G.tint or WHITE
  local fr = big and (Hash(i, j, 7) < 0.5 and 1 or 2) or (Hash(i, j, 7) < 0.13 and 3 or 0)
  return {
    kind = "sprite", tex = G.tex, atlas = 2, frame = fr, w = s, h = s, x = x, y = y, ox = ox, oy = oy,
    alt = self:GetHeight(x, y), foot = 0.078, grass = true, sway = big and 0.15 or 0.11,
    haute = gk and true or nil, mirror = Hash(i, j, 8) < 0.5, r = v * tn[1], g = v * (0.97 + 0.05 * Hash(i, j, 9)) * tn[2], b = v * tn[3]
  }
end

function E:PushGrass()
  local G, R = self.gr, self.Q.grass
  if not G or R <= 0 then return end
  if self.tp > 0.02 then return self:PushGrassTop() end
  local C, sy, cy, cs, n, cells, vis = self.cam, self.sy, self.cy, G.cs, G.n, G.cells, self.vis
  local F, cx0, hy0, camH = self.F, self._cx, self._hy, C.h
  local w2 = self.W * 0.5 / F
  local hw = R * w2
  local x1, x2 = C.x + sy * R - cy * hw, C.x + sy * R + cy * hw
  local y1, y2 = C.y + cy * R + sy * hw, C.y + cy * R - sy * hw
  local j0, j1 = floor(min(C.y, y1, y2) / cs), floor(max(C.y, y1, y2) / cs)
  local i0, i1 = floor(min(C.x, x1, x2) / cs), floor(max(C.x, x1, x2) / cs)
  local nv = #vis
  local lodZ = R * 0.68
  local invFadeFar = 1 / (R * 0.35)
  local invFadeNear = 1 / 26

  for j = j0, j1 do
    local jm = j % n
    local row = jm * n
    local baseY = j * cs - C.y
    for i = i0, i1 do
      local dx = i * cs - C.x
      local z = dx * sy + baseY * cy
      if z > 10 and z < R then
        -- LOD progressif au loin : saute une touffe sur 2 en damier au-dela de 68% de portee
        if z < lodZ or ((i + j) % 2 == 0) then
          local im = i % n
          local id = row + im
          local o = cells[id]
          if o == nil then o = self:GrassCell(im, jm) cells[id] = o end
          if o then
            local odx, ody = dx + o.ox, baseY + o.oy
            local oz = odx * sy + ody * cy
            if oz > 22 and oz < R then
              local s = odx * cy - ody * sy
              if abs(s) - 10 < oz * w2 then
                local k = F / oz
                o._dx, o._dy, o._z = odx, ody, oz
                o._x, o._y = cx0 + s * k, hy0 + (camH - o.alt) * k
                o._key, o._fog = oz, 0
                local fa, fb = (R - oz) * invFadeFar, (oz - 22) * invFadeNear
                o._fade = fa < fb and (fa < 1 and fa or 1) or (fb < 1 and fb or 1)
                nv = nv + 1
                vis[nv] = o
              end
            end
          end
        end
      end
    end
  end
end

-- Vue de dessus : l'herbe couvre tout l'ecran. Budget fixe de touffes, les hautes herbes d'abord.
local TOP_GRASS = { 0, 220, 400, 680 }
function E:PushGrassTop()
  local G, vis, C, sy, cy = self.gr, self.vis, self.cam, self.sy, self.cy
  local cs, n, cells = G.cs, G.n, G.cells
  local F, cx0, hy0, camH, w2 = self.F, self._cx, self._hy, C.h, self._w2
  local z0, z1 = max(10, self.z0), min(self.z1, self.zo + 620)
  local x0, x1, y0, y1 = self:ViewBox(z1)
  -- Part des touffes gardees : le budget divise par la surface visible
  local area = (z1 * z1 - z0 * z0) * w2 / (cs * cs)
  local keep = (TOP_GRASS[self.q] or 560) * (self.grassK or 1) / max(1, area)
  local nv, tp = #vis, self.tp
  for j = floor(y0 / cs), floor(y1 / cs) do
    local jm, baseY = j % n, j * cs - C.y
    for i = floor(x0 / cs), floor(x1 / cs) do
      local dx = i * cs - C.x
      local z = dx * sy + baseY * cy
      if z > z0 - cs and z < z1 then
        local im = i % n
        local id = jm * n + im
        local o = cells[id]
        if o == nil then o = self:GrassCell(im, jm) cells[id] = o end
        if o then
          local rk = o.rank
          if not rk then
            rk = Hash(im, jm, 11) * (o.haute and 0.12 or (o.h > 15 and 0.42 or 1))
            o.rank = rk
          end
          local f = (keep - rk) * 8
          if f > 0.02 then
            local odx, ody = dx + o.ox, baseY + o.oy
            local oz = odx * sy + ody * cy
            local s = odx * cy - ody * sy
            if oz > z0 and abs(s) - 10 < oz * w2 then
              local k = F / oz
              o._dx, o._dy, o._z = odx, ody, oz
              o._x, o._y = cx0 + s * k, hy0 + (camH - o.alt) * k
              o._key, o._fog = oz, 0
              o._fade = f < 1 and f or 1
              nv = nv + 1
              vis[nv] = o
            end
          end
        end
      end
    end
  end
end

-- ===================== visibilite, tri par seaux & rendu =====================
-- Vue de dessus : o passe-t-il devant le personnage P a l'ecran ?
function E:Covers(o, P, z, k)
  if not P or P == o or P.hidden or o.plein or o.add or o.hero or not P._z or z >= P._z - 4 then return false end
  local pk = self.F / P._z
  local px, top, bot = P._x, P._y - P.h * pk * 0.85, P._y - P.h * pk * 0.15
  if o.kind == "sprite" then
    return o.h > 34 and abs(o._x - px) < o.w * 0.40 * k + 8 and o._y - o.h * k * 0.94 < bot and o._y > top
  end
  return o._bx0 and o.mesh.radius * o.scale > 14 and px > o._bx0 - 6 and px < o._bx1 + 6 and bot > o._by0 and top < o._by1
end

function E:Push(o)
  if o.minQ and self.q < o.minQ then return end
  local C, M, invM = self.cam, self.MAP, self.invMAP
  local ox, oy, zo, tp = self.ox, self.oy, self.zo, self.tp
  local dx = o.x - C.x - ox; dx = dx - M * floor(dx * invM + 0.5) + ox
  local dy = o.y - C.y - oy; dy = dy - M * floor(dy * invM + 0.5) + oy
  local z = dx * self.sy + dy * self.cy
  local far = zo + (o.maxDist and min(self.Q.far, o.maxDist) or self.Q.far)
  if tp > 0.5 then
    far = self.z1 + 130 -- tout l'ecran est proche : aucun fondu au loin
    if z < self.z0 then return end
  end
  if z < 14 or z > far then return end
  local s = dx * self.cy - dy * self.sy
  local R = (o.kind == "mesh") and o.mesh.radius * o.scale or o.w
  if abs(s) - (o.shadow and R * 2.2 or R) > z * self._w2 then return end
  local k = self.F / z
  o._dx, o._dy, o._z = dx, dy, z
  o._x, o._y = self._cx + s * k, self._hy + (C.h - o.alt) * k
  local fade = o.maxDist and Clamp((far - z) / min(110, far * 0.28)) or Clamp((far - z) * 0.0090909)
  if o.kind == "sprite" and not o.hero then
    local n = o.h > 60 and 62 or 14
    fade = fade * Clamp((z - n) / (o.h > 60 and 45 or 30))
    if o.shy then
      local P = self.focus
      if P and P._z and z < P._z + 2 then
        local pk = self.F / P._z
        fade = fade * Clamp((abs(o._x - P._x) - (P.w * 0.30 * pk + o.w * 0.5 * k)) / (9 * pk))
      end
    end
    if fade <= 0.004 then return end
  end
  o._fade = fade
  o._key = z + (o.bias or 0)
  if self.Q.fog and not o.add and not o.unlit and (o.kind == "mesh" or HasLod(o.tex)) then
    local air = 0
    if z - zo > 82 then
      local ak = Clamp((z - zo - 82) / ((far - zo) * 0.58))
      air = self.fogA * 0.12 * (ak * ak)
    end
    local fk = 1 - C.h * self.F / (z * self.fogH)
    local hor = fk > 0 and (self.fogA * 0.74 * fk ^ 2.3) or 0
    o._fog = min(0.92, hor + air * (1 - hor)) * (1 - tp)
  else
    o._fog = 0
  end
  if (o.hero or o.partGrass) and o.kind == "sprite" and z - zo < 260 then
    local pushers = self.grassPushers
    if #pushers < 8 then
      local pr = max(14, (o.w or 24) * 0.55)
      o._pushR2 = pr * pr
      pushers[#pushers + 1] = o
    end
  end
  local P = self.focus
  if tp > 0.5 then
    -- Vue de dessus : ce qui recouvre vraiment le personnage devient transparent (arbres et batiments)
    local hide = self:Covers(o, P, z, k) or self:Covers(o, self.focus2, z, k)
    local want, cur = hide and 0.34 or 1, o._see or 1
    o._see = cur < want and min(want, cur + 0.06) or max(want, cur - 0.06)
    if o.kind == "mesh" then o._fade = fade * o._see end
  elseif P and P ~= o and P._z and o.kind == "sprite" and not o.add and z < P._z - 4 and o.h > 24 and abs(o._x - P._x) < (o.w * 0.42 * k + 14) then
    o._see = max(0.22, (o._see or 1) - 0.08)
  else
    o._see = min(1, (o._see or 1) + 0.08)
  end
  local vis = self.vis
  vis[#vis + 1] = o
end

-- Rectangle du monde qui contient tout ce qui est visible jusqu'a la profondeur "far" (depuis z0 en vue de dessus)
function E:ViewBox(far)
  local C, sy, cy, w2 = self.cam, self.sy, self.cy, self._w2
  local near = self.z0
  local ax, ay, hn, hf = C.x + sy * near, C.y + cy * near, near * w2, far * w2
  local bx, by = C.x + sy * far, C.y + cy * far
  return min(ax - abs(cy) * hn, bx - abs(cy) * hf), max(ax + abs(cy) * hn, bx + abs(cy) * hf),
    min(ay - abs(sy) * hn, by - abs(sy) * hf), max(ay + abs(sy) * hn, by + abs(sy) * hf)
end

-- Parcours spatial uniquement sur les cellules dans le frustum 2D de la camera
function E:PushStaticSpatial()
  local cells = self.spCells
  local n, cs = self.spN, self.spCS
  local bx0, bx1, by0, by1 = self:ViewBox(self.tp > 0.5 and self.z1 + 60 or self.Q.far + self.zo)
  local i0, i1 = floor(bx0 / cs) - 1, floor(bx1 / cs) + 1
  local j0, j1 = floor(by0 / cs) - 1, floor(by1 / cs) + 1
  if i1 - i0 >= n then i1 = i0 + n - 1 end
  if j1 - j0 >= n then j1 = j0 + n - 1 end
  for j = j0, j1 do
    local row = (j % n) * n
    for i = i0, i1 do
      local list = cells[row + (i % n)]
      if list then
        for k = 1, #list do
          local o = list[k]
          if not o.hidden then self:Push(o) end
        end
      end
    end
  end
end

local NB = 1024
function E:SortVisible()
  local vis, head, tail, out, k = self.vis, self.bHead, self.bTail, self.order, NB / self.Q.far
  local base = self.zo
  if self.tp > 0.5 then base, k = self.z0, NB / max(1, self.z1 + 60 - self.z0) end
  for i = 0, NB do head[i] = false end
  for i = 1, #vis do
    local o = vis[i]
    local b = floor((o._key - base) * k)
    if b < 0 then b = 0 elseif b > NB then b = NB end
    o._next = false
    if head[b] then tail[b]._next = o else head[b] = o end
    tail[b] = o
  end
  local n = 0
  for b = NB, 0, -1 do
    local o = head[b]
    while o do n = n + 1 out[n] = o o = o._next end
  end
  for i = n + 1, #out do out[i] = nil end
  self.lastVisN = n
  return out, n
end

function E:Render(dt)
  local realDt = dt or 0
  dt = min(realDt, 0.1)
  self.now = self.now + dt

  -- Mise a jour du tremblement camera
  if self._shakeT > 0 then
    self._shakeT = max(0, self._shakeT - dt)
    local env = (self._shakeT / max(0.001, self._shakeDur))
    local amp = self._shakeInt * env * env * self.K
    local f = self._shakeFreq
    self._shX = sin(self.now * f) * amp
    self._shY = cos(self.now * f * 1.37) * amp * 0.72
  else
    self._shX, self._shY, self._shakeInt = 0, 0, 0
  end

  -- Tangage (pitch) et FOV dynamique
  if self.cam.fov then self.F = self.W * self.cam.fov end
  local pitch = self.cam.pitch or 0
  self._cx = self.W * 0.5 + self._shX
  local C = self.cam
  self._hy = (C.hy or (self.HY + (pitch ~= 0 and tan(pitch) * self.F or 0))) + self._shY
  self.tp, self.zo, self.ox, self.oy = C.tp or 0, C.zo or 0, C.ox or 0, C.oy or 0
  self.z0, self.z1 = 0, self.Q.far + self.zo
  if self.tp > 0.5 and self._hy < -4 then
    -- Profondeurs du haut et du bas de l'ecran (170 = hauteur des plus grands arbres)
    self.z1 = min(self.z1 + 400, C.h * self.F / -self._hy)
    self.z0 = max(0, (C.h - 170) * self.F / (self.H - self._hy))
  end
  self._w2 = self.W * 0.5 / self.F

  self.sy, self.cy = sin(self.cam.yaw), cos(self.cam.yaw)

  -- Mise a jour atmosphere/transitions/eclairs
  if self.TickEffects then self:TickEffects(dt) end

  local vis, A, S, pushers = self.vis, self.amb, self.sunC, self.grassPushers
  for i = #vis, 1, -1 do vis[i] = nil end
  for i = #pushers, 1, -1 do pushers[i] = nil end
  self.stats.quads = 0
  local fl = self._lightning or 0
  self.gl[1] = A[1] + S[1] * 0.72 + fl * 0.65
  self.gl[2] = A[2] + S[2] * 0.72 + fl * 0.75
  self.gl[3] = A[3] + S[3] * 0.72 + fl * 0.95

  self:DrawSky()
  self:DrawGround()
  if self.DrawDecals then self:DrawDecals(dt) end
  if self.focus then self:Push(self.focus) vis[#vis] = nil end
  self:DrawLights()

  -- Objets dynamiques (animes, mobiles, tournants)
  local dyn = self.dynObjs
  local now = self.now
  for i = 1, #dyn do
    local o = dyn[i]
    if o.spin then
      if o.roll then o.roll = (o.roll + o.spin * dt) % TWO_PI
      else o.yaw = (o.yaw + o.spin * dt) % TWO_PI end
    end
    if o.bob then
      o.alt0 = o.alt0 or o.alt
      o.alt = o.alt0 + sin(now * 1.8 + o.x) * o.bob
    end
    if o.anim then TickAnim(o, now) end
    if not o.hidden then self:Push(o) end
  end

  -- Objets statiques via grille spatiale (O(visible) meme sur 10 000 objets !)
  self:PushStaticSpatial()

  self:TickParticles(dt)
  self:PushGrass()
  local order, n = self:SortVisible()

  -- Attribution des slots de profondeur (16 cadres = 1024 slots)
  local total = 0
  for i = 1, n do
    local o = order[i]
    local need2 = o.kind == "mesh" or o._fog > 0.04 or (o.hero and o._fog > 0.018) or o.highlight
    local c = o.grass and 0.34 or (need2 and 2 or 1)
    o._slot, total = total, total + c
    o._rs = min(7, floor((i - 1) / n * 16) - 8)
    if not o.grass then
      if o.ao then self:MeshAO(o) end
      if o.shadow then
        if o.kind == "mesh" then self:MeshShadow(o) else self:SpriteShadow(o) end
      end
    end
  end

  local q = (total > NSLOTS) and (NSLOTS / total) or 1
  local fr = self.fObj
  for i = 1, n do
    local o = order[i]
    local s = floor(o._slot * q)
    if s >= NSLOTS then s = NSLOTS - 1 end
    local f, layer, sub = Slot(s)
    if o.kind == "mesh" or o._fog > 0.04 or (o.hero and o._fog > 0.018) or o.highlight then
      local f2, layer2, sub2 = Slot(min(NSLOTS - 1, s + 1))
      if o.kind == "mesh" then self:DrawMesh(o, fr[f], layer, sub, fr[f2], layer2, sub2)
      else self:DrawSprite(o, fr[f], layer, sub, fr[f2], layer2, sub2) end
    else
      self:DrawSprite(o, fr[f], layer, sub)
    end
  end

  self:TickWeather(dt)
  self:DrawPost()
  if self.TickLabels then self:TickLabels(dt) end

  local c = Flush(self.fDecal) + Flush(self.fRefl) + Flush(self.fPost) + self.nStrips + (self._activeDet or 0) + (self._activeCld or 0) + (self.wetStrips or 0) * 2
  for i = 1, NFRAMES do c = c + Flush(fr[i]) end
  self.stats.tex, self.stats.objs = c, n
  self.lastYaw = self.cam.yaw
  if self.auto and realDt < 0.25 then self:Adapt(realDt) end
end

-- Qualite dynamique EMA (ignore les micro-freezes ponctuels de chargement WoW)
function E:Adapt(dt)
  local a = self.ad or { ema = 60, t = 0, good = 0, bad = 0, need = 5 }
  self.ad = a
  local inst = 1 / max(0.004, dt)
  a.ema = a.ema * 0.90 + inst * 0.10
  a.t = a.t + dt
  if a.t < 0.5 then return end
  a.t = 0
  local lo = self.fpsMin or 40
  local hi = self.fpsMax or 57
  if a.ema < lo and self.q > 1 then
    a.bad, a.good = a.bad + 1, 0
    if a.bad >= 2 then
      self:SetQuality(self.q - 1)
      a.bad, a.need = 0, min(40, a.need * 2)
    end
  elseif a.ema > hi and self.q < #QUALITY then
    a.good, a.bad = a.good + 1, 0
    if a.good >= a.need then
      self:SetQuality(self.q + 1)
      a.good = 0
    end
  else
    a.good, a.bad = 0, 0
  end
end
