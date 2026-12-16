-- Effets.lua : biomes, decals 3D au sol, particules zero-GC, 7 meteos (dont orage avec eclairs), post-traitement, etiquettes 3D.
local _, ns = ...
local M = ns.M
local E = M.Engine
local sin, cos, sqrt, floor, max, min, abs, pi, random =
  math.sin, math.cos, math.sqrt, math.floor, math.max, math.min, math.abs, math.pi, math.random
local TWO_PI = 2 * pi

local Path, Lerp, Clamp = ns.Path, ns.Lerp, ns.Clamp
local SetColor, SetAlpha, SetTC4, SetSizeC = ns.SetColor, ns.SetAlpha, ns.SetTC4, ns.SetSizeC
local Take, NEAR = ns.Take, ns.NEAR

-- ===================== biomes & atmospheres =====================
local BIOMES = {
  prairie = nil, -- defaut naturel lumineux
  foret = {
    name = "Forêt",
    skyTint = { 0.14, 0.36, 0.28, 0.22 },
    ambMult = { 0.88, 1.02, 0.90 },
    sunMult = { 0.92, 1.04, 0.86 },
    bounce  = { 0.14, 0.38, 0.16 },
    groundMult = { 0.88, 1.04, 0.88 },
    waterTint = { 0.12, 0.42, 0.48, 0.35 },
    fogColor = { 0.36, 0.62, 0.50, 0.36 },
    fogH = 0.68, fogA = 0.88,
    grade = { 0.12, 0.34, 0.20, 0.05 },
    vignette = 0.48,
  },
  desert = {
    name = "Désert",
    skyTint = { 0.96, 0.80, 0.52, 0.24 },
    ambMult = { 1.12, 1.02, 0.86 },
    sunMult = { 1.18, 1.06, 0.84 },
    bounce  = { 0.58, 0.46, 0.28 },
    groundMult = { 0.98, 0.96, 0.98 },
    waterTint = { 0.22, 0.66, 0.68, 0.40 },
    fogColor = { 0.96, 0.82, 0.58, 0.42 },
    fogH = 0.62, fogA = 0.86,
    grade = { 1.0, 0.72, 0.32, 0.06 },
    vignette = 0.38,
  },
  neige = {
    name = "Neige",
    skyTint = { 0.72, 0.86, 1.0, 0.34 },
    ambMult = { 0.94, 1.0, 1.12 },
    sunMult = { 0.90, 0.96, 1.08 },
    bounce  = { 0.62, 0.72, 0.84 },
    groundMult = { 0.96, 0.98, 1.02 },
    waterTint = { 0.38, 0.64, 0.88, 0.52 },
    fogColor = { 0.80, 0.89, 0.98, 0.50 },
    fogH = 0.72, fogA = 0.90,
    grade = { 0.55, 0.78, 1.0, 0.06 },
    vignette = 0.44,
  },
  volcan = {
    name = "Volcan",
    skyTint = { 0.42, 0.12, 0.08, 0.62 },
    ambMult = { 1.12, 0.68, 0.52 },
    sunMult = { 1.25, 0.62, 0.34 },
    bounce  = { 0.62, 0.20, 0.08 },
    groundMult = { 0.90, 1.30, 1.50 },
    waterTint = { 0.95, 0.32, 0.08, 0.72 },
    fogColor = { 0.54, 0.20, 0.12, 0.65 },
    fogH = 0.76, fogA = 0.92,
    grade = { 0.95, 0.28, 0.10, 0.10 },
    vignette = 0.58,
  },
  donjon = {
    name = "Donjon",
    skyTint = { 0.06, 0.08, 0.16, 0.78 },
    ambMult = { 0.54, 0.58, 0.76 },
    sunMult = { 0.32, 0.38, 0.56 },
    bounce  = { 0.10, 0.12, 0.22 },
    groundMult = { 0.62, 0.66, 0.84 },
    waterTint = { 0.12, 0.22, 0.44, 0.55 },
    fogColor = { 0.09, 0.12, 0.22, 0.78 },
    fogH = 0.88, fogA = 0.96,
    grade = { 0.10, 0.14, 0.38, 0.12 },
    vignette = 0.68,
  },
  feerique = {
    name = "Féerique",
    skyTint = { 0.56, 0.40, 0.84, 0.36 },
    ambMult = { 1.0, 0.92, 1.14 },
    sunMult = { 1.05, 0.86, 1.12 },
    bounce  = { 0.34, 0.28, 0.50 },
    groundMult = { 0.96, 0.92, 1.14 },
    waterTint = { 0.46, 0.48, 0.90, 0.45 },
    fogColor = { 0.64, 0.52, 0.88, 0.42 },
    fogH = 0.66, fogA = 0.86,
    grade = { 0.68, 0.42, 0.95, 0.07 },
    vignette = 0.46,
  },
  littoral = {
    name = "Littoral",
    skyTint = { 0.26, 0.72, 0.96, 0.22 },
    ambMult = { 1.04, 1.06, 1.08 },
    sunMult = { 1.12, 1.08, 0.96 },
    bounce  = { 0.28, 0.52, 0.60 },
    groundMult = { 1.08, 1.06, 0.92 },
    waterTint = { 0.14, 0.72, 0.92, 0.48 },
    fogColor = { 0.56, 0.84, 0.96, 0.34 },
    fogH = 0.58, fogA = 0.82,
    grade = { 0.25, 0.75, 0.95, 0.04 },
    vignette = 0.34,
  },
}
M.BIOMES = BIOMES

function E:InitEffects()
  self.biome = nil
  self.biomeName = "prairie"
  self.decalPool = {}
  self.labelPool = {}
  self.floatLabels = {}
  self._lightning = 0
  self._stormCD = 3.5
  self._flash = { a = 0, a0 = 0, t = 0, dur = 0.1, r = 1, g = 1, b = 1 }
  self._fade = { cur = 0, target = 0, dur = 0, r = 0, g = 0, b = 0 }
  self._vigBase = 0.42
  self._rainSplash = 0
end

function E:SetBiome(name)
  local key = (name or "prairie"):lower()
  self.biomeName = BIOMES[key] and key or "prairie"
  self.biome = BIOMES[key]
  self:SetHour(self.hour)
end

function E:SetAtmosphere(cfg)
  self.biome = cfg
  self.biomeName = (cfg and cfg.name) or "custom"
  self:SetHour(self.hour)
end

function E:SetVignette(a)
  self._vigBase = Clamp(a or 0.42)
end

function E:Flash(r, g, b, a, dur)
  local fl = self._flash
  fl.r, fl.g, fl.b = r or 1, g or 1, b or 1
  fl.a0, fl.a = Clamp(a or 0.75), Clamp(a or 0.75)
  fl.dur = max(0.02, dur or 0.25)
  fl.t = fl.dur
end

function E:Fade(targetAlpha, dur, r, g, b)
  local fd = self._fade
  fd.target = Clamp(targetAlpha or 0)
  fd.dur = max(0, dur or 0.5)
  if r then fd.r, fd.g, fd.b = r, g or 0, b or 0 end
  if fd.dur <= 0 then fd.cur = fd.target end
end

function E:TickEffects(dt)
  -- Flash d'ecran
  local fl = self._flash
  if fl.t > 0 then
    fl.t = max(0, fl.t - dt)
    fl.a = fl.a0 * (fl.t / fl.dur)
  else
    fl.a = 0
  end

  -- Fondu enchaine
  local fd = self._fade
  if fd.cur ~= fd.target then
    if fd.dur <= 0 then
      fd.cur = fd.target
    else
      local step = dt / fd.dur
      if fd.cur < fd.target then fd.cur = min(fd.target, fd.cur + step)
      else fd.cur = max(fd.target, fd.cur - step) end
    end
  end

  -- Eclairs d'orage
  if self.weatherName == "orage" then
    self._stormCD = self._stormCD - dt
    if self._stormCD <= 0 then
      self._stormCD = 3.2 + random() * 5.5
      self._lightning = 1.0
      self:Flash(0.84, 0.90, 1.0, 0.36, 0.24)
    end
  end
  if self._lightning > 0 then
    self._lightning = max(0, self._lightning - dt * 4.2)
    -- Double scintillement realiste d'eclair
    if self._lightning > 0.35 and self._lightning < 0.52 then
      self._lightning = self._lightning + dt * 2.4
    end
  end

  -- Clapotis de pluie au sol (Haute/Ultra, zero-GC)
  if (self.weatherName == "pluie" or self.weatherName == "orage") and self.q >= 3 then
    self._rainSplash = self._rainSplash - dt
    if self._rainSplash <= 0 then
      self._rainSplash = self.weatherName == "orage" and 0.06 or 0.11
      local C = self.cam
      local dist = 35 + random() * 140
      local lat = (random() - 0.5) * dist * 1.1
      if self.tp > 0.5 then
        dist = self.z0 + random() * (self.z1 - self.z0)
        lat = (random() * 2 - 1) * dist * self._w2
      end
      local rx = (C.x + self.sy * dist + self.cy * lat) % self.MAP
      local ry = (C.y + self.cy * dist - self.sy * lat) % self.MAP
      self:EmitDecalPooled("onde", rx, ry, 4, 4, 2.6, 0.42, 0.78, 0.88, 1.0, 0.32, true)
    end
  end
end

-- ===================== decals 3D au sol (cercles, AoE, ondes, traces) =====================
function E:AddDecal(d)
  d.alt = d.alt or 0
  d.w = d.w or 24
  d.h = d.h or d.w
  d.yaw = d.yaw or 0
  d.tex = d.tex or "cercle_sol"
  d.r, d.g, d.b = d.r or 1, d.g or 1, d.b or 1
  d.a0 = d.a or 0.85
  d.a = d.a0
  d.age = 0
  d.w0, d.h0 = d.w, d.h
  self.decals[#self.decals + 1] = d
  return d
end

-- Emission zero-GC sans table temporaire
function E:EmitDecalPooled(tex, x, y, w, h, grow, life, r, g, b, a, add, yaw, spin, alt)
  local list = self.decals
  if #list >= 80 then return nil end
  local pool = self.decalPool
  local d = pool[#pool]
  if d then pool[#pool] = nil else d = {} end
  d.tex = tex or "onde"
  d.x, d.y, d.alt = x, y, alt or 0
  d.w0, d.h0 = w or 16, h or w or 16
  d.w, d.h = d.w0, d.h0
  d.yaw, d.spin = yaw or 0, spin or 0
  d.grow = grow or 0
  d.life, d.age = life or 0.6, 0
  d.r, d.g, d.b = r or 1, g or 1, b or 1
  d.a0, d.a = a or 0.75, a or 0.75
  d.add = add or false
  d.pulse, d.hidden = nil, nil
  d._pooled = true
  list[#list + 1] = d
  return d
end

-- Version temporaire recyclee (accepte une table d'options)
function E:EmitDecal(spec)
  return self:EmitDecalPooled(spec.tex, spec.x, spec.y, spec.w, spec.h, spec.grow, spec.life, spec.r, spec.g, spec.b, spec.a, spec.add, spec.yaw, spec.spin, spec.alt)
end

function E:RemoveDecal(d)
  local D = self.decals
  for i = #D, 1, -1 do
    if D[i] == d then
      D[i] = D[#D]
      D[#D] = nil
      if d._pooled then self.decalPool[#self.decalPool + 1] = d end
      break
    end
  end
end

function E:DrawDecals(dt)
  local D = self.decals
  local n = #D
  if n == 0 then return end
  local C, sy, cy, far, M, invM = self.cam, self.sy, self.cy, self.Q.far + self.zo, self.MAP, self.invMAP
  local ox, oy = self.ox, self.oy
  local hasPoly, now = self.hasPoly, self.now
  local i = 1
  while i <= #D do
    local d = D[i]
    local dead = false
    if d.life then
      d.age = d.age + dt
      if d.age >= d.life then
        dead = true
      else
        local k = d.age / d.life
        local sc = 1 + (d.grow or 0) * k
        d.w, d.h = d.w0 * sc, d.h0 * sc
        d.a = d.a0 * (k < 0.12 and (k / 0.12) or (1 - (k - 0.12) / 0.88))
      end
    end
    if dead then
      D[i] = D[#D]
      D[#D] = nil
      if d._pooled then self.decalPool[#self.decalPool + 1] = d end
    else
      if d.spin and d.spin ~= 0 then d.yaw = (d.yaw + d.spin * dt) % TWO_PI end
      if not d.hidden then
        local dx = d.x - C.x - ox; dx = dx - M * floor(dx * invM + 0.5) + ox
        local dy = d.y - C.y - oy; dy = dy - M * floor(dy * invM + 0.5) + oy
        local z = dx * sy + dy * cy
        local rad = max(d.w, d.h) * 0.6
        if z > NEAR - rad and z < far then
          local fade = Clamp((far - z) * 0.009)
          local pa = d.pulse and (0.75 + 0.25 * sin(now * d.pulse + d.x)) or 1
          local hw, hh = d.w * 0.5, d.h * 0.5
          if hasPoly then
            local c, sn = cos(d.yaw), sin(d.yaw)
            local wc, wn, hc, hn = hw * c, hw * sn, hh * c, hh * sn
            local alt = d.alt or 0
            local ax, ay, az = self:Project(dx - wc + hn, dy + hc + wn, alt)
            local bx, by, bz = self:Project(dx + wc + hn, dy + hc - wn, alt)
            local cx, cy2, cz = self:Project(dx + wc - hn, dy - hc - wn, alt)
            local ex, ey, ez = self:Project(dx - wc - hn, dy - hc + wn, alt)
            if min(az, bz, cz, ez) > NEAR * 1.3 then
              local t = Take(self.fDecal, d.tex, "ARTWORK", d.add and 2 or -1, d.add)
              self:Quad(t, ax, ay, bx, by, cx, cy2, ex, ey)
              SetTC4(t, 0, 1, 0, 1)
              SetColor(t, d.r, d.g, d.b)
              SetAlpha(t, d.a * pa * fade)
            end
          elseif z > NEAR then
            local sx, sy2 = self:Project(dx, dy, d.alt or 0)
            local k = self.F / z
            local sw, sh = d.w * k, d.h * k * 0.35
            local t = Take(self.fDecal, d.tex, "ARTWORK", d.add and 2 or -1, d.add)
            self:Rect(t, sx - sw * 0.5, sy2 - sh * 0.5, sw, sh)
            SetTC4(t, 0, 1, 0, 1)
            SetColor(t, d.r, d.g, d.b)
            SetAlpha(t, d.a * pa * fade)
          end
        end
      end
      i = i + 1
    end
  end
end

-- ===================== particules 3.0 (pool zero-GC + couleur interpolee + rotation + rebond) =====================
function E:Emit(p)
  if #self.parts >= self.Q.parts then return end
  p.age, p.kind, p.foot = 0, "sprite", 0.5
  p.vx, p.vy, p.vh, p.life = p.vx or 0, p.vy or 0, p.vh or 0, p.life or 1
  p.w0, p.a0 = p.size or 4, p.a or 1
  p.r0, p.g0, p.b0 = p.r or 1, p.g or 1, p.b or 1
  self.parts[#self.parts + 1] = p
  return p
end

-- Emission ultra-rapide zero-allocation (reutilise les tables expirees)
function E:EmitPooled(tex, x, y, alt, vx, vy, vh, size, life, r, g, b, a, add, grow, grav, wander, blink, rot, vrot, r2, g2, b2, bounce, drag)
  if #self.parts >= self.Q.parts then return nil end
  local pool = self.partPool
  local p = pool[#pool]
  if p then
    pool[#pool] = nil
  else
    p = {}
  end
  p.kind, p.foot, p.age = "sprite", 0.5, 0
  p.tex = tex or "halo"
  p.x, p.y, p.alt = x, y, alt or 1
  p.vx, p.vy, p.vh = vx or 0, vy or 0, vh or 0
  p.w0, p.w, p.h = size or 4, size or 4, size or 4
  p.life = life or 1
  p.r0, p.g0, p.b0 = r or 1, g or 1, b or 1
  p.r, p.g, p.b = p.r0, p.g0, p.b0
  p.r2, p.g2, p.b2 = r2, g2, b2
  p.a0, p.a = a or 1, a or 1
  p.add = add or false
  p.unlit = true
  p.grow = grow or 0
  p.grav = grav or 0
  p.wander = wander
  p.blink = blink
  p.rot, p.vrot = rot or 0, vrot or 0
  p.bounce = bounce
  p.drag = drag
  p.shy = self.shy -- particule discrete : s'efface au lieu de passer devant le personnage suivi
  p.shadow, p.reflect, p.atlas, p.tc, p.sway, p.grass, p.cut, p.squash, p.pixel, p.highlight = nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
  p._pooled = true
  self.parts[#self.parts + 1] = p
  return p
end

-- Rafale de particules en 1 appel (explosions, impacts, magie, poussiere)
function E:Burst(opt)
  local n = opt.count or 12
  local spd = opt.speed or 55
  local spread = opt.spread or 1
  for _ = 1, n do
    if #self.parts >= self.Q.parts then break end
    local ang = random() * TWO_PI
    local sp = spd * (0.45 + random() * 0.75) * spread
    local vh = (opt.vh or 35) * (0.5 + random() * 0.9)
    self:EmitPooled(
      opt.tex or "etincelle",
      (opt.x or 0) + (random() - 0.5) * (opt.jitter or 4),
      (opt.y or 0) + (random() - 0.5) * (opt.jitter or 4),
      (opt.alt or 8) + (random() - 0.5) * (opt.jitterH or 3),
      sin(ang) * sp + (opt.vx or 0),
      cos(ang) * sp + (opt.vy or 0),
      vh,
      (opt.size or 9) * (0.7 + random() * 0.6),
      (opt.life or 0.65) * (0.75 + random() * 0.5),
      opt.r or 1, opt.g or 0.9, opt.b or 0.6,
      opt.a or 1,
      opt.add ~= false,
      opt.grow or 0.3,
      opt.grav or 110,
      opt.wander, opt.blink,
      opt.spin and random() * TWO_PI or 0,
      opt.spin and (random() - 0.5) * opt.spin or 0,
      opt.r2, opt.g2, opt.b2,
      opt.bounce, opt.drag
    )
  end
end

function E:TickParticles(dt)
  local i, P, pool = 1, self.parts, self.partPool
  while i <= #P do
    local p = P[i]
    p.age = p.age + dt
    if p.age >= p.life then
      P[i] = P[#P]
      P[#P] = nil
      if p._pooled then pool[#pool + 1] = p end
    else
      local k = p.age / p.life
      if p.drag then
        local dr = max(0, 1 - p.drag * dt)
        p.vx, p.vy, p.vh = p.vx * dr, p.vy * dr, p.vh * dr
      end
      p.vh = p.vh - (p.grav or 0) * dt
      local na = p.alt + p.vh * dt
      if na < 0.3 then
        na = 0.3
        if p.bounce and p.vh < -2 then
          p.vh = -p.vh * p.bounce
          p.vx, p.vy = p.vx * 0.72, p.vy * 0.72
        else
          p.vh = 0
        end
      end
      p.x, p.y, p.alt = p.x + p.vx * dt, p.y + p.vy * dt, na
      if p.wander then
        p.vx = p.vx + (random() - 0.5) * p.wander * dt
        p.vy = p.vy + (random() - 0.5) * p.wander * dt
      end
      if p.vrot and p.vrot ~= 0 then p.rot = (p.rot or 0) + p.vrot * dt end
      local w = p.w0 * (1 + (p.grow or 0) * k)
      p.w, p.h = w, w
      if p.r2 then
        p.r = Lerp(p.r0, p.r2, k)
        p.g = Lerp(p.g0, p.g2, k)
        p.b = Lerp(p.b0, p.b2, k)
      end
      p.a = p.a0 * (k < 0.15 and (k / 0.15) or (1 - (k - 0.15) / 0.85)) * (p.blink and (0.5 + 0.5 * sin(p.age * p.blink)) or 1)
      self:Push(p)
      i = i + 1
    end
  end
end

-- ===================== 7 meteos (plan ecran, zero ClearAllPoints) =====================
local WEATHER = {
  pluie    = { tex = "pluie",     n = 165, w = 5,   h = 34, vy = 720,  vx = -75,  a = 0.82, overcast = true, oc = 0.72, r = .76, g = .86, b = 1 },
  orage    = { tex = "pluie",     n = 210, w = 5.5, h = 42, vy = 920,  vx = -190, a = 0.90, overcast = true, oc = 0.88, r = .70, g = .80, b = 1, wind = 2.6 },
  neige    = { tex = "flocon",    n = 110, w = 9,   h = 9,  vy = 62,   vx = -16,  sway = 24, a = 0.95, overcast = true, oc = 0.52 },
  feuilles = { tex = "feuille",   n = 24,  w = 10,  h = 14, vy = 42,   vx = 48,   sway = 34, spin = 2.4, a = 0.95, r = 1, g = .62, b = .25 },
  petales  = { tex = "petale",    n = 36,  w = 10,  h = 10, vy = 34,   vx = 36,   sway = 42, spin = 2.0, a = 0.92, r = 1, g = .74, b = .84 },
  braises  = { tex = "braise",    n = 55,  w = 9,   h = 9,  vy = -68,  vx = 28,   sway = 38, a = 0.90, add = true, r = 1, g = .64, b = .24 },
  brume    = { tex = "brume_vol", n = 16,  w = 340, h = 170, vy = 0,   vx = 22,   sway = 8,  a = 0.24, overcast = true, oc = 0.60, r = .82, g = .88, b = .94 },
}
M.WEATHER = WEATHER

function E:SetWeather(name)
  local c = WEATHER[name or ""]
  self.weather, self.weatherName = c, c and name or nil
  self.overcast = c and c.overcast or false
  self.overcastStrength = c and c.oc or 0.72
  if c and c.wind then self.wind = c.wind elseif not c then self.wind = 1 end
  for _, p in ipairs(self.wx) do
    if p.on then p.t:Hide() p.on = false end
  end
  if c then
    local count = floor(c.n * (0.4 + 0.2 * self.q))
    for i = 1, count do
      local p = self.wx[i]
      if not p then
        local t = self.fPost:CreateTexture(nil, "BACKGROUND", nil, 0)
        p = { t = t, anc = false }
        self.wx[i] = p
      end
      p.x = random() * self.W
      p.y = random() * self.H
      p.d = 0.45 + random() * 0.75
      p.ph = random() * TWO_PI
      p.on = true
      local t = p.t
      t:SetTexture(Path(c.tex))
      t:SetBlendMode(c.add and "ADD" or "BLEND")
      SetColor(t, c.r or 1, c.g or 1, c.b or 1)
      t:SetRotation(0)
      SetSizeC(t, c.w * p.d, (c.h or c.w) * p.d)
      SetAlpha(t, c.a * min(1, p.d))
      t:Show()
    end
  end
  self:SetHour(self.hour)
end

function E:TickWeather(dt)
  local c = self.weather
  if not c then return end
  local turn = self:Turn(self.cam.yaw, self.lastYaw or self.cam.yaw) * self.F * 0.8
  local W40, H20, root, now = self.W + 40, self.H + 20, self.root, self.now
  local vx, vy, sway, spin = c.vx, c.vy, c.sway, c.spin
  local wx = self.wx
  for i = 1, #wx do
    local p = wx[i]
    if p.on then
      local d = p.d
      p.x = (p.x + (vx + (sway and sway * sin(now * 1.7 + p.ph) or 0)) * d * dt - turn * d) % W40
      p.y = p.y + vy * d * dt
      if vy > 0 and p.y > H20 then
        p.y, p.x = -20, random() * W40
      elseif vy < 0 and p.y < -20 then
        p.y, p.x = H20, random() * W40
      end
      local t = p.t
      if not p.anc then t:ClearAllPoints() p.anc = true end
      t:SetPoint("CENTER", root, "TOPLEFT", p.x - 20, -p.y)
      if spin then t:SetRotation(p.ph + now * spin) end
    end
  end
end

-- ===================== post-traitement & cinematique =====================
function E:BuildPost()
  local f, p = self.fPost, {}
  self.post = p
  local function T(sub, file, add)
    local t = f:CreateTexture(nil, "OVERLAY", nil, sub)
    if file then t:SetTexture(Path(file)) end
    if add then t:SetBlendMode("ADD") end
    return t
  end
  p.grade = T(0)
  p.grade:SetAllPoints(self.root)
  p.glare = T(1, "halo", true)
  p.bloom = T(1, "halo", true)
  self:Rect(p.bloom, -self.W * 0.25, self.HY - self.H * 0.34, self.W * 1.5, self.H * 0.68)
  p.flare = {}
  for i, c in ipairs({ { 0.5, 46, "anneau", 1, .7, .4 }, { 1.25, 26, "point", .6, 1, .7 }, { 1.6, 74, "anneau", .5, .7, 1 }, { 1.9, 38, "halo", 1, .8, .5 } }) do
    local t = T(2, c[3], true)
    t:SetVertexColor(c[4], c[5], c[6])
    t:SetSize(c[2] * self.K, c[2] * self.K)
    p.flare[i] = { t = t, k = c[1], anc = false }
  end
  p.vig = T(4, "vignette")
  p.vig:SetAllPoints(self.root)
  p.vig:SetAlpha(0.42)
  p.flash = T(5, nil, true)
  p.flash:SetAllPoints(self.root)
  p.flash:Hide()
  p.fade = T(6)
  p.fade:SetAllPoints(self.root)
  p.fade:Hide()
end

function E:DrawPost()
  local p, hor, W, H, HY = self.post, self.hor, self.W, self.H, self._hy
  local bm = self.biome
  local warm = Clamp(hor[1] - hor[3])
  local gr, gg, gb, ga = Lerp(0.10, 1, warm), Lerp(0.14, 0.5, warm), Lerp(0.40, 0.15, warm), 0.008 + warm * 0.08 + self.night * 0.09
  if bm and bm.grade then
    local g2 = bm.grade
    gr, gg, gb = Lerp(gr, g2[1], 0.55), Lerp(gg, g2[2], 0.55), Lerp(gb, g2[3], 0.55)
    ga = max(ga, g2[4])
  end
  if abs((p.gr or -1) - gr) > 0.0012 or abs((p.gg or -1) - gg) > 0.0012 or abs((p.gb or -1) - gb) > 0.0012 or abs((p.ga or -1) - ga) > 0.0012 then
    p.grade:SetColorTexture(gr, gg, gb, ga)
    p.gr, p.gg, p.gb, p.ga = gr, gg, gb, ga
  end

  if abs(HY - (p.bloomHY or self.HY)) > 0.5 then
    self:Rect(p.bloom, -W * 0.25, HY - H * 0.34, W * 1.5, H * 0.68)
    p.bloomHY = HY
  end
  SetColor(p.bloom, hor[1], hor[2], hor[3])
  SetAlpha(p.bloom, self.overcast and 0.05 or (0.09 + 0.11 * warm))

  local vigA = (bm and bm.vignette or self._vigBase or 0.42) + self.night * 0.08
  SetAlpha(p.vig, Clamp(vigA))

  local x, y = self.sunX, self.sunY
  local a = (x and self.isDay and not self.overcast) and Clamp(1 - abs(x - W * 0.5) / (W * 0.62)) or 0
  local on = a > 0.02
  if p.glareOn ~= on then
    p.glare:SetShown(on)
    for _, fl in ipairs(p.flare) do fl.t:SetShown(on) end
    p.glareOn = on
  end
  if on then
    self:Rect(p.glare, x - W * 0.55, y - W * 0.55, W * 1.1, W * 1.1)
    SetColor(p.glare, 1, 0.86, 0.6)
    SetAlpha(p.glare, a * 0.26)
    local root = self.root
    for i = 1, #p.flare do
      local f = p.flare[i]
      if not f.anc then f.t:ClearAllPoints() f.anc = true end
      f.t:SetPoint("CENTER", root, "TOPLEFT", x + (W * 0.5 - x) * f.k, -(y + (H * 0.5 - y) * f.k))
      SetAlpha(f.t, a * 0.16)
    end
  end

  -- Flash ecran
  local fl = self._flash
  if fl.a > 0.005 then
    if not p.flashOn then p.flash:Show() p.flashOn = true end
    p.flash:SetColorTexture(fl.r, fl.g, fl.b, fl.a)
  elseif p.flashOn then
    p.flash:Hide()
    p.flashOn = false
  end

  -- Fondu cinematique
  local fd = self._fade
  if fd.cur > 0.005 then
    if not p.fadeOn then p.fade:Show() p.fadeOn = true end
    p.fade:SetColorTexture(fd.r, fd.g, fd.b, fd.cur)
  elseif p.fadeOn then
    p.fade:Hide()
    p.fadeOn = false
  end
end

-- ===================== etiquettes 3D & textes flottants (degats, noms de PNJ) =====================
local function AcquireFS(e)
  local pool = e.labelPool
  local fs = pool[#pool]
  if fs then
    pool[#pool] = nil
    fs:Show()
    return fs
  end
  fs = e.fLabel:CreateFontString(nil, "OVERLAY")
  fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 14, "OUTLINE")
  fs:SetJustifyH("CENTER")
  fs:SetWidth(240)
  return fs
end

local function ReleaseFS(e, fs)
  if not fs then return end
  fs:Hide()
  e.labelPool[#e.labelPool + 1] = fs
end

-- Etiquette persistante attachee a un point ou un objet { target=o, ox, oy, alt, text, r, g, b, size, maxDist }
function E:AddLabel(opt)
  opt.r, opt.g, opt.b = opt.r or 1, opt.g or 1, opt.b or 1
  opt.size = opt.size or 14
  opt.maxDist = opt.maxDist or 380
  self.labels[#self.labels + 1] = opt
  return opt
end

function E:RemoveLabel(l)
  local L = self.labels
  for i = #L, 1, -1 do
    if L[i] == l then
      ReleaseFS(self, l._fs)
      l._fs = nil
      L[i] = L[#L]
      L[#L] = nil
      break
    end
  end
end

-- Texte flottant ephemere en 3D (degats, soins, crit, XP)
function E:FloatText(x, y, alt, text, opt)
  opt = opt or {}
  local fl = {
    x = x, y = y, alt = alt or 20,
    text = tostring(text),
    r = opt.r or 1, g = opt.g or 0.9, b = opt.b or 0.25,
    size = opt.size or 17,
    vh = opt.vh or 24,
    life = opt.life or 1.1,
    age = 0,
  }
  self.floatLabels[#self.floatLabels + 1] = fl
  return fl
end

function E:ClearLabels()
  for i = #self.labels, 1, -1 do
    ReleaseFS(self, self.labels[i]._fs)
    self.labels[i]._fs = nil
    self.labels[i] = nil
  end
  for i = #self.floatLabels, 1, -1 do
    ReleaseFS(self, self.floatLabels[i]._fs)
    self.floatLabels[i]._fs = nil
    self.floatLabels[i] = nil
  end
end

function E:TickLabels(dt)
  local root, W, H = self.root, self.W, self.H
  local font = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"

  -- Etiquettes persistantes
  local L = self.labels
  for i = 1, #L do
    local l = L[i]
    local x, y, alt
    if l.target then
      x, y = l.target.x + (l.ox or 0), l.target.y + (l.oy or 0)
      alt = (l.target.labelAlt or l.target.alt or 0) + (l.alt or ((l.target.h or 24) + 6))
    else
      x, y, alt = l.x, l.y, l.alt or 20
    end
    local sx, sy, z, vis = self:WorldToScreen(x, y, alt)
    z = z and z - self.zo
    if vis and not l.hidden and z < l.maxDist then
      local fs = l._fs
      if not fs then
        fs = AcquireFS(self)
        l._fs = fs
        fs._txt, fs._sz = nil, nil
      end
      if fs._sz ~= l.size then fs:SetFont(font, l.size, "OUTLINE") fs._sz = l.size end
      if fs._txt ~= l.text then fs:SetText(l.text) fs._txt = l.text end
      fs:SetTextColor(l.r, l.g, l.b)
      SetAlpha(fs, Clamp((l.maxDist - z) / 60) * (l.target and l.target.a or 1))
      if not fs._anc then fs:ClearAllPoints() fs._anc = true end
      fs:SetPoint("TOPLEFT", root, "TOPLEFT", sx - 120, -(sy - l.size * 0.6))
    elseif l._fs then
      ReleaseFS(self, l._fs)
      l._fs = nil
    end
  end

  -- Textes flottants ephemeres
  local F = self.floatLabels
  local i = 1
  while i <= #F do
    local fl = F[i]
    fl.age = fl.age + dt
    if fl.age >= fl.life then
      ReleaseFS(self, fl._fs)
      fl._fs = nil
      F[i] = F[#F]
      F[#F] = nil
    else
      fl.alt = fl.alt + fl.vh * dt
      fl.vh = fl.vh * max(0, 1 - dt * 1.4)
      local sx, sy, z, vis = self:WorldToScreen(fl.x, fl.y, fl.alt)
      if vis and sx >= -60 and sx <= W + 60 and sy >= -30 and sy <= H + 30 then
        local fs = fl._fs
        if not fs then
          fs = AcquireFS(self)
          fl._fs = fs
          fs:SetFont(font, fl.size, "OUTLINE")
          fs._sz = fl.size
          fs:SetText(fl.text)
          fs._txt = fl.text
          fs:SetTextColor(fl.r, fl.g, fl.b)
        end
        local k = fl.age / fl.life
        SetAlpha(fs, k < 0.15 and (k / 0.15) or (1 - (k - 0.15) / 0.85))
        if not fs._anc then fs:ClearAllPoints() fs._anc = true end
        fs:SetPoint("TOPLEFT", root, "TOPLEFT", sx - 120, -(sy - fl.size * 0.6))
      elseif fl._fs then
        ReleaseFS(self, fl._fs)
        fl._fs = nil
      end
      i = i + 1
    end
  end
end
