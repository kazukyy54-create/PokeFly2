-- World/PokeAnim.lua : animation procédurale naturelle des 386 Pokémon hors combat (monde ouvert, villes, intérieurs).
-- 10 allures adaptées à la morphologie (vol battu, lévitation, trot quadrupède, bond, marche bipède, pas lourd,
-- reptation, roulade, nage, fouissage), micro-comportements au repos (renifler, s'étirer, guetter, sommeil roulé en boule,
-- sautillement joyeux du partenaire), demi-tours adoucis et petites particules de pas ancrées au sol.
local _, ns = ...
local sin, cos, atan2, sqrt, pi, exp, abs, max, min, floor, ceil, random =
  math.sin, math.cos, math.atan2, math.sqrt, math.pi, math.exp, math.abs, math.max, math.min, math.floor, math.ceil, math.random
local TWO_PI = 2 * pi

local PA = {}
ns.PokeAnim = PA

local function Set(list)
  local s = {}
  for i = 1, #list do s[list[i]] = true end
  return s
end

-- Images dont le Pokémon regarde vers la DROITE (toutes les autres regardent à gauche)
PA.RIGHT = Set({
  2, 9, 18, 21, 28, 30, 38, 48, 53, 58, 64, 78, 100, 106, 115, 118, 126, 147, 150, 154, 155, 162, 169, 179, 181,
  183, 186, 194, 195, 197, 200, 211, 222, 233, 241, 247, 250, 251, 257, 265, 268, 269, 271, 282, 299, 328, 359, 364, 383,
})
PA.RIGHT_TEX = { p3d_001_f = true, p3d_004_s = true, p3d_025_f = true, p3d_133_f = true, p3d_133_s = true }

-- Allures par famille morphologique (Gen 1 à 3)
local WINGS = Set({
  6, 12, 15, 16, 17, 18, 21, 22, 41, 42, 49, 142, 144, 145, 146, 149, 163, 164, 165, 166, 169, 176, 177, 178, 193, 198, 207,
  226, 227, 249, 250, 267, 269, 276, 277, 278, 279, 284, 291, 329, 330, 333, 334, 357, 373, 380, 381,
})
local CRAWL = Set({
  10, 11, 13, 14, 23, 24, 88, 89, 95, 130, 132, 147, 148, 208, 218, 219, 265, 266, 268, 316, 317, 336, 349, 350, 384,
})
local ROLL = Set({
  74, 75, 76, 100, 101, 204, 205, 231, 232, 363, 364,
})
local BURROW = Set({
  27, 28, 50, 51, 328,
})
local TROT = Set({
  1, 2, 19, 20, 37, 38, 52, 53, 58, 59, 77, 78, 128, 133, 134, 135, 136, 152, 153, 154, 155, 156, 161, 162, 179, 180,
  196, 197, 203, 209, 215, 220, 221, 228, 229, 234, 241, 243, 244, 245, 261, 262, 263, 264, 300, 301, 309, 310, 322, 323, 359,
})
local HOP = Set({
  25, 29, 32, 35, 39, 43, 46, 60, 172, 173, 174, 175, 183, 184, 187, 194, 252, 255, 258, 270, 273, 285, 298, 311, 312, 325, 326, 327,
})
local STOMP = Set({
  3, 9, 31, 34, 68, 95, 111, 112, 115, 143, 208, 248, 289, 297, 306, 376, 377, 378, 379, 383,
})

function PA.Gait(sp, size, fly, swim)
  if fly then return WINGS[sp] and "wing" or "float" end
  if CRAWL[sp] then return "crawl" end
  if ROLL[sp] then return "roll" end
  if BURROW[sp] then return "burrow" end
  if STOMP[sp] or (size and size >= 38) then return "stomp" end
  if TROT[sp] then return "trot" end
  if HOP[sp] then return "hop" end
  if swim then return "swim" end
  if size and size <= 25 then return "hop" end
  return "walk"
end

-- Lissage exponentiel : résultat identique à 30, 60 ou 144 images/s
local function Damp(rate, dt) return 1 - exp(-rate * dt) end
PA.Damp = Damp

-- Vire vers un cap avec une vitesse angulaire lissée. s.yaw = cap, s.om = vitesse angulaire
function PA.Steer(e, s, target, dt, maxTurn, gain)
  local d = e:Turn(target, s.yaw)
  local want = max(-maxTurn, min(maxTurn, d * (gain or 4)))
  s.om = (s.om or 0) + (want - (s.om or 0)) * Damp(12, dt)
  local step = s.om * dt
  if d * step > 0 and abs(step) > abs(d) then step, s.om = d, 0 end
  s.yaw = (s.yaw + step) % TWO_PI
  return d
end

-- Prépare un sprite Pokémon avec ses paramètres d'animation naturelle
function PA.Attach(o, opts)
  opts = opts or {}
  local size = o.w or 26
  local gait = PA.Gait(o.sp, size, o.fly, o.swim)
  local a = {
    gait = gait,
    size = size,
    baseAlt = opts.alt or (o.fly and (gait == "wing" and 8 or 6) or 0),
    phase = random() * 2,
    breath = random() * TWO_PI,
    bob = random() * TWO_PI,
    flap = random() * TWO_PI,
    breathRate = max(1.5, 3.0 - size * 0.026),
    flapRate = max(4.0, 8.8 - size * 0.10),
    mw = 0, sq = 1, sqv = 0, ln = 0, lnv = 0,
    turn = 1, age = 0, fade = opts.fade or 0.55,
    -- Micro-comportements au repos (naturels, asynchrones)
    idleCd = 2.2 + random() * 4.0,
    idleKind = nil,
    idleT = 0,
    idleDur = 0,
    idleDir = 1,
    sleepBlend = 0,
    stepSign = 1,
    dustCd = 0,
  }
  o.loco = a
  o.labelAlt = a.baseAlt
  o.alt = a.baseAlt
  o.a = 0
  return o
end

-- Déclenche une petite réaction joyeuse ou alerte sur un Pokémon (ex: partenaire content, sauvage surpris)
function PA.Emote(o, kind)
  local a = o and o.loco
  if not a then return end
  if kind == "happy" then
    a.idleKind, a.idleT, a.idleDur = "hop_happy", 0, 0.72
    a.sqv = a.sqv - 1.6
  elseif kind == "alert" then
    a.idleKind, a.idleT, a.idleDur = "perk", 0, 0.45
    a.sqv = a.sqv + 2.2
  end
end

-- Pose voulue (image + miroir) selon l'angle entre le cap et la caméra, avec hystérésis douce
local function WantedPose(o, a, ss, cc)
  local side = a.side
  if ss > 0.24 then side = 1 elseif ss < -0.24 then side = -1 end
  if not side then side = ss >= 0 and 1 or -1 end
  a.side = side
  local v, tex = o.views, nil
  if v then
    local view = a.view
    if v.s and abs(ss) > (view == "s" and 0.60 or 0.78) then view = "s"
    elseif v.s and view == "s" then view = cc > 0 and "b" or "f"
    elseif cc > 0.18 then view = "b"
    elseif cc < -0.18 then view = "f"
    end
    view = view or (cc > 0 and "b" or "f")
    a.view = view
    tex = v[view] or v.f
  end
  local art
  if tex then art = PA.RIGHT_TEX[tex] and 1 or -1
  else art = PA.RIGHT[o.sp] and 1 or -1 end
  return tex, art ~= side
end

local function Spring(x, v, target, w, z, dt)
  local n = ceil(dt * 50)
  if n < 1 then return x, v end
  local h = dt / n
  for _ = 1, n do
    v = v + ((target - x) * w * w - 2 * z * w * v) * h
    x = x + v * h
  end
  return x, v
end

local function PickIdle(a)
  if a.gait == "wing" then
    return random() < 0.55 and "wing_flutter" or "look", 0.9 + random() * 0.6
  elseif a.gait == "float" then
    return random() < 0.50 and "float_twirl" or "look", 1.2 + random() * 0.7
  end
  local r = random()
  if r < 0.34 then return "sniff", 1.15 + random() * 0.45
  elseif r < 0.62 then return "look", 1.0 + random() * 0.6
  elseif r < 0.84 then return "stretch", 1.10 + random() * 0.35
  else return "hop_happy", 0.68 end
end

local function EmitFootDust(e, o, a)
  if not e or e.interieur or not e.EmitPooled then return end
  if a.dustCd > 0 or (o._z and e.zo and o._z - e.zo > 320) then return end
  a.dustCd = a.gait == "stomp" and 0.42 or 0.32
  local ter = e:Terrain(o.x, o.y)
  local r, g, b = 0.82, 0.86, 0.72
  if ter == 1 then r, g, b = 0.96, 0.86, 0.62
  elseif ter == 0 then r, g, b = 0.72, 0.90, 1.0
  elseif ter == 3 then r, g, b = 0.84, 0.76, 0.64 end
  local cnt = a.gait == "stomp" and 3 or 1
  for _ = 1, cnt do
    e:EmitPooled("fumee", o.x + (random() - 0.5) * 6, o.y + (random() - 0.5) * 6, 1.5,
      (random() - 0.5) * 10, (random() - 0.5) * 10, 6 + random() * 6,
      a.gait == "stomp" and 6.5 or 4.5, 0.38, r, g, b, 0.42, false)
  end
end

-- Une image d'animation. heading : cap dans le monde, v : vitesse réelle (unités/s), state : table optionnelle { sleep, turnRate }
function PA.Step(e, o, dt, heading, v, state)
  local a = o.loco
  if not a or dt <= 0 then return end
  v = abs(v or 0)
  o.facing = heading
  if a.dustCd > 0 then a.dustCd = max(0, a.dustCd - dt) end

  -- Apparition en fondu doux
  if o.a then
    a.age = a.age + dt
    local k = a.age / a.fade
    o.a = k < 1 and k * k * (3 - 2 * k) or nil
  end

  -- Transition douce vers le sommeil (roulé / posé)
  local sleeping = state and state.sleep and true or false
  a.sleepBlend = a.sleepBlend + ((sleeping and 1 or 0) - a.sleepBlend) * Damp(3.2, dt)

  -- Cap relatif à la caméra
  local C = e.cam
  local ang = heading - ((C.tp or 0) > 0.5 and C.yaw or atan2(e:Wrap(o.x - C.x), e:Wrap(o.y - C.y)))
  local ss, cc = sin(ang), cos(ang)

  -- Demi-tour adouci : plus de feuille de papier ultra-fine ; léger petit pas de pivot
  local tex, mir = WantedPose(o, a, ss, cc)
  if not a.posed then
    a.posed, o.poseTex, o.mirror = true, tex, mir
  elseif a.turn >= 1 and (tex ~= o.poseTex or mir ~= (o.mirror or false)) then
    a.turn, a.swapped = 0, false
  end
  local wide, turnHop = 1, 0
  if a.turn < 1 then
    a.turn = min(1, a.turn + dt / (0.20 + a.size * 0.0028))
    local k = a.turn
    if k >= 0.5 and not a.swapped then
      a.swapped, o.poseTex, o.mirror = true, tex, mir
    end
    local s = k * k * (3 - 2 * k)
    wide = 0.24 + 0.76 * abs(cos(pi * s))
    turnHop = sin(pi * s) * (a.gait == "stomp" and 0.6 or 1.4)
  end

  -- Intensité du mouvement (0 repos, 1 marche/course)
  local mt = min(1, v / 12)
  a.mw = a.mw + (mt - a.mw) * Damp(8.5, dt)
  local mw, size, gait = a.mw, a.size, a.gait

  -- Respiration naturelle asymétrique (inspiration un peu plus vive, expiration douce)
  local bRate = a.breathRate * (1 - 0.55 * a.sleepBlend)
  a.breath = (a.breath + dt * bRate) % TWO_PI
  local bRaw = sin(a.breath) + 0.22 * sin(2 * a.breath - 0.6)
  local breath = bRaw * (0.022 + 0.014 * a.sleepBlend) * (1 - 0.60 * mw)

  -- Micro-comportements au repos (uniquement quand calme et éveillé)
  local idleAlt, idleSq, idleLean, idleWide = 0, 0, 0, 0
  if mw < 0.14 and a.sleepBlend < 0.25 then
    if a.idleKind then
      a.idleT = a.idleT + dt
      local p = min(1, a.idleT / max(0.05, a.idleDur))
      local env = sin(pi * p)
      if a.idleKind == "sniff" then
        local bob2 = sin(p * TWO_PI * 2)
        idleSq = -0.055 * env + 0.025 * bob2 * env
        idleLean = 0.055 * env * a.idleDir
      elseif a.idleKind == "look" then
        idleLean = 0.042 * sin(p * TWO_PI) * a.idleDir
        idleWide = -0.04 * env
      elseif a.idleKind == "stretch" then
        idleSq = 0.075 * sin(p * pi) - 0.025 * sin(p * TWO_PI)
        idleLean = -0.025 * env
      elseif a.idleKind == "hop_happy" then
        local h2 = abs(sin(p * TWO_PI))
        idleAlt = h2 * min(6.5, size * 0.18)
        idleSq = (h2 > 0.2 and 0.055 or -0.085) * env
      elseif a.idleKind == "perk" then
        idleAlt = sin(p * pi) * min(5.0, size * 0.14)
        idleSq = 0.08 * sin(p * pi)
      elseif a.idleKind == "wing_flutter" then
        idleAlt = 1.4 * sin(p * TWO_PI * 2) * env
        idleWide = 0.06 * sin(p * TWO_PI * 3) * env
      elseif a.idleKind == "float_twirl" then
        idleAlt = 1.8 * sin(p * TWO_PI)
        idleLean = 0.06 * sin(p * TWO_PI) * a.idleDir
      end
      if p >= 1 then
        a.idleKind = nil
        a.idleCd = 2.8 + random() * 4.5
      end
    else
      a.idleCd = a.idleCd - dt
      if a.idleCd <= 0 then
        a.idleKind, a.idleDur = PickIdle(a)
        a.idleT = 0
        a.idleDir = random() < 0.5 and 1 or -1
      end
    end
  elseif a.idleKind and a.idleKind ~= "perk" then
    a.idleKind = nil
  end

  -- Locomotion par allure spécifique
  local baseAlt = a.baseAlt * (1 - 0.65 * a.sleepBlend)
  local alt, target, sway, flapW = baseAlt + turnHop + idleAlt, 1, 0, 0
  local push = 1
  local prevPhase = a.phase

  if gait == "wing" or gait == "float" then
    a.bob = (a.bob + dt * (1.85 + 0.95 * mw) * (1 - 0.45 * a.sleepBlend)) % TWO_PI
    local amp = (gait == "float" and 2.6 or 2.0) * (1 - 0.65 * a.sleepBlend)
    alt = alt + amp * sin(a.bob)
    if gait == "wing" then
      -- Alternance naturelle de battements et de court vol plané en croisière
      local glide = mw > 0.35 and (0.68 + 0.32 * sin(a.bob * 0.5)) or 1
      a.flap = (a.flap + dt * a.flapRate * (0.65 + 0.55 * mw) * (1 - 0.5 * a.sleepBlend)) % TWO_PI
      flapW = (0.032 + 0.026 * mw) * sin(a.flap) * glide * (1 - 0.6 * a.sleepBlend)
      alt = alt + 0.70 * cos(a.flap) * glide * (1 - 0.6 * a.sleepBlend)
      sway = 0.022 * sin(a.bob + 0.9)
    else
      -- Lévitation douce en 8 (Spectre / Psy / Magnéti)
      sway = 0.032 * sin(a.bob * 0.5 + 0.7) * (1 - 0.5 * a.sleepBlend)
      flapW = 0.018 * cos(a.bob) * (1 - 0.5 * a.sleepBlend)
    end
  else
    local kStride = (gait == "stomp" and 0.86) or (gait == "crawl" and 0.76) or (gait == "trot" and 0.56) or (gait == "roll" and 0.64) or (gait == "swim" and 0.72) or (gait == "walk" and 0.62) or 0.48
    local stride = size * kStride + v * 0.22
    a.phase = (a.phase + v * dt / stride) % 2
    local u = a.phase % 1

    if gait == "hop" then
      local ct = 0.28
      if u < ct then
        target = 1 - 0.12 * mw * sin(pi * u / ct)
      else
        local q = (u - ct) / (1 - ct)
        alt = alt + 4 * q * (1 - q) * mw * size * (0.11 + 0.0007 * v)
        local s2 = 2 * q - 1
        target = 1 + 0.065 * mw * s2 * s2
      end
      push = 1 - 0.34 * mw * cos(TWO_PI * (u - ct * 0.5))
      sway = 0.022 * mw * sin(pi * a.phase)
      if mw > 0.55 and floor(a.phase) ~= floor(prevPhase) then EmitFootDust(e, o, a) end
    elseif gait == "trot" then
      -- Trot quadrupède fluide : double impulsion légère et inclinaison souple
      local c2 = cos(TWO_PI * u)
      local s2 = sin(TWO_PI * u)
      alt = alt + max(0, -s2) * mw * size * 0.072
      target = 1 - 0.042 * mw * c2
      sway = 0.030 * mw * sin(pi * a.phase)
      push = 1 + 0.18 * mw * s2
      if mw > 0.65 and floor(a.phase) ~= floor(prevPhase) then EmitFootDust(e, o, a) end
    elseif gait == "stomp" then
      local c2 = cos(TWO_PI * u)
      alt = alt + (1 - c2) * 0.5 * mw * size * 0.032
      target = 1 - 0.046 * mw * c2
      sway = 0.038 * mw * sin(pi * a.phase)
      push = 1 - 0.22 * mw * c2
      if mw > 0.35 and floor(a.phase) ~= floor(prevPhase) then EmitFootDust(e, o, a) end
    elseif gait == "roll" then
      local c2 = cos(TWO_PI * u)
      alt = alt + abs(sin(pi * u)) * mw * size * 0.06
      target = 1 - 0.065 * mw * c2
      sway = 0.075 * mw * sin(TWO_PI * u)
      push = 1 + 0.16 * mw * sin(TWO_PI * u)
    elseif gait == "swim" then
      -- Glisse ondulante fluide
      local s2 = sin(TWO_PI * u)
      alt = alt + (1 - cos(TWO_PI * u)) * 0.5 * mw * size * 0.040
      target = 1 - 0.035 * mw * s2
      sway = 0.048 * mw * sin(pi * a.phase)
      push = 1 + 0.22 * mw * s2
    elseif gait == "burrow" then
      -- Course ras du sol avec petit sursaut d'observation
      local s2 = sin(TWO_PI * u)
      target = 1 - 0.095 * mw * (0.5 + 0.5 * s2)
      sway = 0.026 * mw * sin(TWO_PI * u)
      push = 1 + 0.18 * mw * s2
      if mw > 0.45 and floor(a.phase) ~= floor(prevPhase) then EmitFootDust(e, o, a) end
    elseif gait == "crawl" then
      local s2 = sin(TWO_PI * u)
      target = 1 - 0.078 * mw * s2
      sway = 0.046 * mw * sin(pi * a.phase)
      push = 1 + 0.34 * mw * s2
    else -- walk bipède naturel
      local c2 = cos(TWO_PI * u)
      alt = alt + (1 - c2) * 0.5 * mw * size * 0.056
      target = 1 - 0.032 * mw * c2
      sway = 0.044 * mw * sin(pi * a.phase)
      push = 1 - 0.14 * mw * c2
    end
  end
  a.push = push

  -- Posture roulée en boule pendant le sommeil
  local sleepSq = 1 - 0.12 * a.sleepBlend
  target = target * sleepSq + idleSq

  a.sq, a.sqv = Spring(a.sq, a.sqv, target, 22, 0.64, dt)
  -- Inclinaison vers l'avant + roulis doux dans les virages
  local bank = (state and state.turnRate or 0) * (gait == "wing" and 0.032 or 0.014)
  local lt = max(-0.13, min(0.13, ss * v * 0.0028 + bank + idleLean))
  if gait == "wing" or gait == "float" then lt = lt * 1.25 end
  a.ln, a.lnv = Spring(a.ln, a.lnv, lt, 8.2, 0.54, dt)

  local sq = max(0.72, a.sq + breath - flapW * 0.5)
  o.alt = max(0, alt)
  o.squash = sq
  local sleepWide = 1 + 0.08 * a.sleepBlend
  o.wide = wide * sleepWide * (1 / sqrt(max(0.55, a.sq + breath)) + flapW + idleWide)
  o.lean = (a.ln + sway) * wide

  local L = o._light
  if L then L.x, L.y = o.x, o.y end
end
