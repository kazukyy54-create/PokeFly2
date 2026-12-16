-- World/PokeAnim.lua : animation procedurale des 386 Pokemon en monde ouvert.
-- Chaque Pokemon n'a qu'une image : la vie vient du cycle de pas (cale sur la distance parcourue),
-- des ressorts (ecrasement, inclinaison) et d'un demi-tour "carton" qui pince la largeur avant de changer de cote.
-- Le moteur lit sur le sprite : alt, squash (hauteur), wide (largeur), lean (inclinaison), mirror, poseTex.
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

-- Images dont le Pokemon regarde vers la DROITE (toutes les autres regardent a gauche)
PA.RIGHT = Set({
  2, 9, 18, 21, 28, 30, 38, 48, 53, 58, 64, 78, 100, 106, 115, 118, 126, 147, 150, 154, 155, 162, 169, 179, 181,
  183, 186, 194, 195, 197, 200, 211, 222, 233, 241, 247, 250, 251, 257, 265, 268, 269, 271, 282, 299, 328, 359, 364, 383,
})
PA.RIGHT_TEX = { p3d_001_f = true, p3d_004_s = true, p3d_025_f = true, p3d_133_f = true, p3d_133_s = true }

-- Battement d'ailes (les autres volants flottent)
local WINGS = Set({
  6, 12, 15, 16, 17, 18, 21, 22, 41, 42, 49, 142, 144, 145, 146, 149, 163, 164, 165, 166, 169, 176, 177, 178, 193, 198, 207,
  226, 249, 250, 267, 269, 276, 277, 278, 279, 284, 291, 329, 330, 333, 334, 357, 373, 380, 381,
})
-- Serpents, chenilles et gluants : reptation au lieu de bonds
local CRAWL = Set({
  10, 11, 13, 14, 23, 24, 88, 89, 95, 129, 132, 147, 148, 208, 218, 219, 265, 266, 268, 316, 317, 336, 349, 350,
})

function PA.Gait(sp, size, fly)
  if fly then return WINGS[sp] and "wing" or "float" end
  if CRAWL[sp] then return "crawl" end
  if size <= 27 then return "hop" end
  if size >= 37 then return "stomp" end
  return "walk"
end

-- Lissage exponentiel : meme resultat a 30 ou 144 images/s
local function Damp(rate, dt) return 1 - exp(-rate * dt) end
PA.Damp = Damp

-- Vire vers un cap avec une vitesse angulaire lissee. s.yaw = cap, s.om = vitesse angulaire
function PA.Steer(e, s, target, dt, maxTurn, gain)
  local d = e:Turn(target, s.yaw)
  local want = max(-maxTurn, min(maxTurn, d * (gain or 4)))
  s.om = (s.om or 0) + (want - (s.om or 0)) * Damp(14, dt)
  local step = s.om * dt
  -- ne depasse jamais la cible
  if d * step > 0 and abs(step) > abs(d) then step, s.om = d, 0 end
  s.yaw = (s.yaw + step) % TWO_PI
  return d
end

-- Prepare un sprite. opts.alt : hauteur de vol ; opts.fade : duree d'apparition
function PA.Attach(o, opts)
  opts = opts or {}
  local size = o.w
  local a = {
    gait = PA.Gait(o.sp, size, o.fly),
    size = size,
    baseAlt = opts.alt or (o.fly and 6 or 0),
    phase = random() * 2, breath = random() * TWO_PI, bob = random() * TWO_PI, flap = random() * TWO_PI,
    breathRate = max(1.7, 3.3 - size * 0.03),
    flapRate = max(4.2, 9.2 - size * 0.11),
    mw = 0, sq = 1, sqv = 0, ln = 0, lnv = 0,
    turn = 1, age = 0, fade = opts.fade or 0.55,
  }
  o.loco = a
  o.labelAlt = a.baseAlt
  o.alt = a.baseAlt
  o.a = 0
  return o
end

-- Pose voulue (image + miroir) selon l'angle entre le cap et la camera, avec hysteresis
local function WantedPose(o, a, ss, cc)
  -- cote regarde a l'ecran : 1 droite, -1 gauche
  local side = a.side
  if ss > 0.22 then side = 1 elseif ss < -0.22 then side = -1 end
  if not side then side = ss >= 0 and 1 or -1 end
  a.side = side
  local v, tex = o.views, nil
  if v then
    local view = a.view
    if v.s and abs(ss) > (view == "s" and 0.62 or 0.78) then view = "s"
    elseif v.s and view == "s" then view = cc > 0 and "b" or "f"
    elseif cc > 0.16 then view = "b"
    elseif cc < -0.16 then view = "f"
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

-- Une image d'animation. heading : cap dans le monde, v : vitesse reelle (unites/s)
function PA.Step(e, o, dt, heading, v)
  local a = o.loco
  if not a or dt <= 0 then return end
  v = abs(v or 0)
  o.facing = heading

  -- Apparition en fondu
  if o.a then
    a.age = a.age + dt
    local k = a.age / a.fade
    o.a = k < 1 and k * k * (3 - 2 * k) or nil
  end

  -- Cap relatif a la camera
  local C = e.cam
  local ang = heading - ((C.tp or 0) > 0.5 and C.yaw or atan2(e:Wrap(o.x - C.x), e:Wrap(o.y - C.y)))
  local ss, cc = sin(ang), cos(ang)

  -- Demi-tour : la largeur se pince, l'image change au plus mince, puis se rouvre
  local tex, mir = WantedPose(o, a, ss, cc)
  if not a.posed then
    a.posed, o.poseTex, o.mirror = true, tex, mir
  elseif a.turn >= 1 and (tex ~= o.poseTex or mir ~= (o.mirror or false)) then
    a.turn, a.swapped = 0, false
  end
  local wide = 1
  if a.turn < 1 then
    a.turn = min(1, a.turn + dt / (0.22 + a.size * 0.003))
    local k = a.turn
    if k >= 0.5 and not a.swapped then
      a.swapped, o.poseTex, o.mirror = true, tex, mir
    end
    k = k * k * (3 - 2 * k)
    wide = max(0.10, abs(cos(pi * k)))
  end

  -- Intensite du mouvement (0 repos, 1 marche) : fait naitre et mourir le cycle en douceur
  local mt = min(1, v / 13)
  a.mw = a.mw + (mt - a.mw) * Damp(9, dt)
  local mw, size, gait = a.mw, a.size, a.gait

  a.breath = (a.breath + dt * a.breathRate) % TWO_PI
  local breath = sin(a.breath) * 0.020 * (1 - 0.65 * mw)

  local alt, target, sway, flapW = a.baseAlt, 1, 0, 0
  local push = 1
  if gait == "wing" or gait == "float" then
    a.bob = (a.bob + dt * (2.0 + 0.9 * mw)) % TWO_PI
    alt = alt + 2.2 * sin(a.bob)
    if gait == "wing" then
      a.flap = (a.flap + dt * a.flapRate * (0.7 + 0.5 * mw)) % TWO_PI
      flapW = (0.030 + 0.022 * mw) * sin(a.flap)
      alt = alt + 0.55 * cos(a.flap)
    end
    sway = 0.016 * sin(a.bob + 1.2)
  else
    -- La foulee s'allonge avec la vitesse : pas de moulinage quand le partenaire court
    local k = (gait == "stomp" and 0.80) or (gait == "crawl" and 0.75) or (gait == "walk" and 0.62) or 0.48
    local stride = size * k + v * 0.22
    a.phase = (a.phase + v * dt / stride) % 2
    local u = a.phase % 1
    if gait == "hop" then
      local ct = 0.26 -- part du cycle au sol
      if u < ct then
        target = 1 - 0.11 * mw * sin(pi * u / ct)
      else
        local q = (u - ct) / (1 - ct)
        alt = alt + 4 * q * (1 - q) * mw * size * (0.10 + 0.0006 * v)
        local s2 = 2 * q - 1
        target = 1 + 0.06 * mw * s2 * s2
      end
      push = 1 - 0.38 * mw * cos(TWO_PI * (u - ct * 0.5))
      sway = 0.018 * mw * sin(pi * a.phase)
    elseif gait == "walk" then
      local c2 = cos(TWO_PI * u)
      alt = alt + (1 - c2) * 0.5 * mw * size * 0.055
      target = 1 - 0.028 * mw * c2
      sway = 0.042 * mw * sin(pi * a.phase)
      push = 1 - 0.14 * mw * c2
    elseif gait == "stomp" then
      local c2 = cos(TWO_PI * u)
      alt = alt + (1 - c2) * 0.5 * mw * size * 0.028
      target = 1 - 0.034 * mw * c2
      sway = 0.034 * mw * sin(pi * a.phase)
      push = 1 - 0.20 * mw * c2
    else -- crawl : s'allonge puis se ramasse
      local s2 = sin(TWO_PI * u)
      target = 1 - 0.070 * mw * s2
      sway = 0.038 * mw * sin(pi * a.phase)
      push = 1 + 0.32 * mw * s2
    end
  end
  a.push = push

  a.sq, a.sqv = Spring(a.sq, a.sqv, target, 24, 0.62, dt)
  -- Inclinaison vers l'avant, avec leger depassement a l'arret
  local lt = max(-0.11, min(0.11, ss * v * 0.0028))
  if gait == "wing" or gait == "float" then lt = lt * 1.35 end
  a.ln, a.lnv = Spring(a.ln, a.lnv, lt, 8.5, 0.50, dt)

  local sq = a.sq + breath - flapW * 0.5
  o.alt = max(0, alt)
  o.squash = sq
  o.wide = wide * (1 / sqrt(max(0.5, a.sq + breath)) + flapW)
  o.lean = (a.ln + sway) * wide

  local L = o._light
  if L then L.x, L.y = o.x, o.y end
end
