-- World/Batiments.lua : batiments et mobilier des villes. Toutes les facades regardent le sud, face au joueur.
local _, ns = ...
local sin, cos, pi, max, floor = math.sin, math.cos, math.pi, math.max, math.floor

local B = {}
ns.Batiments = B

local function S() return ns.M.Shapes end
local STONE = { r = 0.94, g = 0.96, b = 1 }

-- Maison a toit pentu ; alt : hauteur du plancher (cabanes)
local function Pentu(e, x, y, w, d, hw, hr, front, roof, alt, wall)
  local M = S()
  wall = wall or { r = 1, g = 1, b = 1 }
  local house, top = M.House(w, d, hw, hr, wall, front), M.Roof(w, d, hw, hr, roof)
  house.cast = {}
  for i = 1, 4 do house.cast[i] = house.v[i] end
  for i = 1, #top.v do house.cast[#house.cast + 1] = top.v[i] end
  e:AddMesh({ mesh = house, x = x, y = y, alt = alt, ao = not alt and { w / 2 + 11, d / 2 + 11 } or nil, static = true })
  e:AddMesh({ mesh = M.Eaves(w, d, hw, hr), x = x, y = y, alt = alt, bias = 3, shadow = false, static = true })
  e:AddMesh({ mesh = top, x = x, y = y, alt = alt, bias = -2, shadow = false, static = true })
end

-- Bloc a toit plat, avec rebord
local function Plat(e, x, y, w, d, h, front, side, h0, bias, floors)
  local M = S()
  local roof = { tex = "v_toit_plat", r = 1, g = 1, b = 1, su = w / 32, sv = d / 32 }
  e:AddMesh({ mesh = M.Bloc(w, d, h, front, side, roof, h0, floors), x = x, y = y, ao = not h0 and { w / 2 + 10, d / 2 + 10 } or nil, bias = bias, static = true })
  local rim = { r = side.r * 0.80, g = side.g * 0.80, b = side.b * 0.84 }
  -- Rebord : deux longerons et deux petits cotes
  for _, q in ipairs({ { 0, -d / 2, w + 2, 2.4 }, { 0, d / 2, w + 2, 2.4 }, { -w / 2, 0, 2.4, d }, { w / 2, 0, 2.4, d } }) do
    e:AddMesh({ mesh = M.Box(q[3], q[4], h + 3, rim, rim, nil, h - 1.5), x = x + q[1], y = y + q[2], bias = (bias or 0) - 2 - (q[2] < 0 and 2 or 0), shadow = false, static = true })
  end
end

local function Enseigne(e, x, y, alt, tex, size)
  e:AddMesh({ mesh = S().Plane(size, size, { tex = tex, r = 1, g = 1, b = 1, glow = true, two = true }, false, alt), x = x, y = y, bias = -14, shadow = false, static = true })
end

local function Cheminee(e, x, y, hr)
  local M = S()
  local st = { tex = "f_pierre", r = .95, g = .86, b = .80, su = .25, sv = .45 }
  e:AddMesh({ mesh = M.Prism(4, 4.4, 4.4, hr - 6, hr + 8, st), x = x, y = y, bias = -16, static = true })
  e:AddMesh({ mesh = M.Prism(4, 5.6, 5.6, hr + 8, hr + 10, { r = .62, g = .58, b = .55 }, { r = .30, g = .27, b = .26 }), x = x, y = y, bias = -17, shadow = false, static = true })
  ns.Ambiance.AddChimney(x, y)
end

local MAISONS = { "v_maison_a", "v_maison_b", "v_maison_c" }
local function C3(c) return { r = c[1], g = c[2], b = c[3] } end

B.TYPES = {
  maison = function(e, b, i)
    Pentu(e, b.x, b.y, b.w, b.d, 27, 47, MAISONS[i % 3 + 1], C3(b.c))
    if i % 2 == 0 then Cheminee(e, b.x + b.w * 0.27, b.y, 47) end
  end,
  centre = function(e, b)
    Pentu(e, b.x, b.y, b.w, b.d, 32, 54, "v_centre", { r = 0.92, g = 0.25, b = 0.24 })
    Enseigne(e, b.x, b.y - b.d / 2 - 5, 36, "v_ens_soin", 17)
    e:AddLight({ x = b.x, y = b.y - b.d / 2 - 12, h = 22, r = 1, g = 0.55, b = 0.52, radius = 80, power = 0.8, dayPower = 0.1 })
  end,
  boutique = function(e, b)
    Pentu(e, b.x, b.y, b.w, b.d, 31, 52, "v_boutique", { r = 0.22, g = 0.48, b = 0.92 })
    Enseigne(e, b.x, b.y - b.d / 2 - 5, 35, "v_ens_bleu", 16)
    e:AddLight({ x = b.x, y = b.y - b.d / 2 - 12, h = 22, r = 0.45, g = 0.72, b = 1, radius = 80, power = 0.8, dayPower = 0.1 })
  end,
  arene = function(e, b)
    Pentu(e, b.x, b.y, b.w, b.d, 44, 74, "v_arene", C3(b.c))
    Enseigne(e, b.x, b.y - b.d / 2 - 5, 49, "v_ens_arene", 21)
    for s = -1, 1, 2 do
      local px = b.x + s * (b.w / 2 + 9)
      e:AddMesh({ mesh = S().Prism(6, 1.3, 1.1, 0, 52, { r = 0.82, g = 0.78, b = 0.66 }), x = px, y = b.y - b.d / 2 + 3, bias = -2, static = true })
      e:AddMesh({ mesh = S().Plane(12, 22, { r = b.c[1], g = b.c[2], b = b.c[3], two = true }, false, 28), x = px + s * 6.5, y = b.y - b.d / 2 + 3, bias = -3, shadow = false, static = true })
      e:AddBox(px, b.y - b.d / 2 + 3, 4, 4, 0, "pierre")
    end
    e:AddLight({ x = b.x, y = b.y - b.d / 2 - 14, h = 24, r = 1, g = 0.82, b = 0.42, radius = 100, power = 0.9, dayPower = 0.1 })
  end,
  labo = function(e, b)
    Plat(e, b.x, b.y, b.w, b.d, 46, "v_labo", { r = 0.88, g = 0.91, b = 0.95 })
    Plat(e, b.x - b.w * 0.20, b.y + 6, 36, 26, 58, nil, { r = 0.80, g = 0.85, b = 0.91 }, 46, -8)
    e:AddMesh({ mesh = S().Prism(12, 2.2, 13, 46, 60, { r = 0.93, g = 0.95, b = 0.98 }, { r = 0.70, g = 0.78, b = 0.88 }), x = b.x + b.w * 0.26, y = b.y + 4, bias = -10, static = true })
  end,
  musee = function(e, b) Pentu(e, b.x, b.y, b.w, b.d, 46, 66, "v_musee", C3(b.c)) end,
  ecole = function(e, b) Pentu(e, b.x, b.y, b.w, b.d, 36, 60, "v_ecole", C3(b.c)) Cheminee(e, b.x + b.w * 0.3, b.y, 60) end,
  dojo = function(e, b) Pentu(e, b.x, b.y, b.w, b.d, 36, 64, "v_dojo", C3(b.c)) end,
  jeux = function(e, b)
    Plat(e, b.x, b.y, b.w, b.d, 42, "v_jeux", { r = 0.46, g = 0.32, b = 0.60 })
    e:AddLight({ x = b.x, y = b.y - b.d / 2 - 12, h = 30, r = 1, g = 0.72, b = 0.85, radius = 90, power = 0.9, dayPower = 0.1, pulse = 3 })
  end,
  magasin = function(e, b) -- rez-de-chaussee puis trois etages
    local c = C3(b.c)
    Plat(e, b.x, b.y, b.w, b.d, 84, "v_etage", c, nil, 0, 3)
    Enseigne(e, b.x, b.y - b.d / 2 - 2, 62, "v_ens_bleu", 20)
  end,
  tour = function(e, b)
    local c = C3(b.c)
    Plat(e, b.x, b.y, b.w, b.d, 108, "v_etage", c, nil, 0, 4)
    Plat(e, b.x, b.y + 4, b.w * 0.5, b.d * 0.5, 120, nil, c, 108, -12)
    e:AddMesh({ mesh = S().Prism(6, 1.4, 0.5, 120, 142, { r = 0.85, g = 0.30, b = 0.28 }), x = b.x, y = b.y + 4, bias = -20, shadow = false, static = true })
  end,
  cabane = function(e, b, i) -- maison sur pilotis, escalier devant
    local M = S()
    local wood = { tex = "f_bois", r = 0.90, g = 0.76, b = 0.58, su = 3, sv = 1 }
    local post = { tex = "f_bois", r = 0.62, g = 0.48, b = 0.36, turns = 1, sv = 0.6 }
    e:AddMesh({ mesh = M.Box(b.w + 14, b.d + 12, 13, wood, wood, nil, 10), x = b.x, y = b.y, ao = { b.w / 2 + 12, b.d / 2 + 10 }, static = true })
    for sx = -1, 1, 2 do
      e:AddMesh({ mesh = M.Prism(6, 3, 2.6, 0, 10, post), x = b.x + sx * (b.w / 2 + 2), y = b.y - b.d / 2 - 2, bias = -1, shadow = false, static = true })
    end
    Pentu(e, b.x, b.y, b.w, b.d, 27, 48, MAISONS[i % 3 + 1], C3(b.c), 13)
    for k = 0, 2 do
      e:AddMesh({ mesh = M.Box(16, 5, 11 - k * 4, wood, wood), x = b.x, y = b.y - b.d / 2 - 9 - k * 4, bias = -3 - k, shadow = false, static = true })
    end
  end,
}

-- Pose un batiment et sa collision ; renvoie la porte
function B.Poser(e, b, i, Block)
  B.TYPES[b.t](e, b, i or 1)
  Block(b.x, b.y, max(b.w, b.d) * 0.5 + 6, "pierre", nil, b.w, b.d, 0)
  return b.x, b.y - b.d / 2
end

-- ===================== mobilier =====================
function B.Lampe(e, x, y, Block)
  local M = S()
  local iron, brass = { r = 0.20, g = 0.21, b = 0.25 }, { r = 0.62, g = 0.48, b = 0.24 }
  e:AddMesh({ mesh = M.Prism(8, 4.0, 3.2, 0, 4.5, { tex = "f_pierre", r = 0.9, g = 0.9, b = 0.9, turns = 1, sv = 0.15 }, { r = 0.7, g = 0.7, b = 0.68 }), x = x, y = y, ao = { 7, 7 }, static = true })
  e:AddMesh({ mesh = M.Prism(8, 1.5, 0.9, 4.5, 30, iron), x = x, y = y, bias = -1, static = true })
  e:AddMesh({ mesh = M.Prism(8, 1.0, 2.8, 30, 32, brass, brass), x = x, y = y, bias = -2, shadow = false, static = true })
  e:AddMesh({ mesh = M.Prism(6, 2.1, 3.3, 32, 39.5, { r = 1, g = 0.88, b = 0.58, glow = true }), x = x, y = y, bias = -3, shadow = false, static = true })
  e:AddMesh({ mesh = M.Prism(6, 4.6, 1.2, 39.5, 42.6, iron, brass), x = x, y = y, bias = -4, shadow = false, static = true })
  e:AddLight({ x = x, y = y, h = 36, r = 1, g = 0.72, b = 0.35, radius = 92, flicker = true, dayPower = 0.08, halo = 46 })
  Block(x, y, 6, "pierre", nil, nil, nil, nil, 4)
end

-- Fontaine de cristal (la meme que dans les mondes sauvages)
function B.Fontaine(e, x, y, Block)
  local M = S()
  local stone = { tex = "f_pierre", r = 0.94, g = 0.96, b = 1, turns = 4, sv = 0.28 }
  local rim = { r = 0.80, g = 0.79, b = 0.76 }
  local water = { tex = "bassin", us = 22, r = 0.92, g = 1, b = 1 }
  e:AddMesh({ mesh = M.Prism(24, 27, 27, 0, 2.2, rim, rim), x = x, y = y, ao = { 34, 34 }, static = true })
  e:AddMesh({ mesh = M.Prism(24, 24, 24, 2.2, 9, stone, water), x = x, y = y, bias = -1, static = true })
  e:AddMesh({ mesh = M.Prism(12, 5, 3.6, 8.5, 20, { tex = "f_pierre", r = 0.94, g = 0.96, b = 1, turns = 2, sv = 0.5 }, rim), x = x, y = y, bias = -4, shadow = false, static = true })
  e:AddMesh({ mesh = M.Prism(20, 5, 13, 20, 24.5, rim, water), x = x, y = y, bias = -5, static = true })
  e:AddMesh({ mesh = M.Prism(10, 2.4, 1.6, 24, 32, rim, rim), x = x, y = y, bias = -6, shadow = false, static = true })
  -- Rideaux d'eau : la texture defile dans Ambiance.Update
  local jet = M.Prism(12, 9.5, 2.0, 24.6, 33, { tex = "chute", r = 0.90, g = 1, b = 1.06, turns = 2, sv = 0.5, a = 0.62 })
  local fall = M.Prism(12, 17.5, 13.2, 9.2, 24.4, { tex = "chute", r = 0.90, g = 1, b = 1.06, turns = 4, sv = 0.8, a = 0.46 })
  e:AddMesh({ mesh = fall, x = x, y = y, bias = -7, shadow = false, static = true })
  e:AddMesh({ mesh = jet, x = x, y = y, bias = -8, shadow = false, static = true })
  ns.Ambiance.fountain = { x = x, y = y, h = 32, water = 9.4, falls = { { jet, 0.5, 1.1 }, { fall, 0.8, 1.5 } } }
  e:AddMesh({ mesh = M.Crystal(8, 14, { r = 0.36, g = 0.92, b = 1, glow = true }), x = x, y = y, alt = 44, spin = 0.9, bob = 3, bias = -6 })
  e:AddLight({ x = x, y = y, h = 44, r = 0.28, g = 0.78, b = 1, radius = 115, power = 0.9, dayPower = 0.30, pulse = 2.2, halo = 70 })
  e:AddDecal({ tex = "cercle_sol", x = x, y = y, w = 64, h = 64, spin = 0.35, r = 0.30, g = 0.82, b = 1, a = 0.32, add = true })
  Block(x, y, 28)
end

-- Statue : socle et Ball de pierre
function B.Statue(e, x, y, Block)
  local M = S()
  local st = { tex = "f_pierre", r = 0.90, g = 0.89, b = 0.86, su = 1, sv = 0.4 }
  local cap = { r = 0.80, g = 0.79, b = 0.76 }
  e:AddMesh({ mesh = M.Box(34, 30, 4, cap, cap), x = x, y = y, ao = { 22, 20 }, static = true })
  e:AddMesh({ mesh = M.Box(22, 18, 19, st, cap, nil, 4), x = x, y = y, bias = -2, static = true })
  e:AddSprite({ tex = "pokeball_3d", w = 23, h = 23, x = x, y = y, alt = 18.5, foot = 0.05, glow = 0.15, static = true, bias = -8 })
  Block(x, y, 20, "pierre", nil, 34, 30, 0)
end

function B.Cloture(e, x0, x1, y)
  local n = max(1, floor((x1 - x0) / 34 + 0.5))
  local l = (x1 - x0) / n
  for i = 1, n do
    local x = x0 + (i - 0.5) * l
    e:AddMesh({ mesh = S().Fence(l, 2), x = x, y = y, shadow = false, static = true })
    e:AddBox(x, y, l, 3, 0, "banc")
  end
end

function B.Banc(e, x, y)
  S().AddBench(e, x, y, pi) -- dossier au nord, on le voit de face
  e:AddBox(x, y, 18, 6.5, 0, "banc")
end

function B.Bateau(e, x, y)
  local M = S()
  local red, white = { r = 0.80, g = 0.24, b = 0.22 }, { r = 0.96, g = 0.96, b = 0.98 }
  local deck = { tex = "f_bois", r = 0.95, g = 0.82, b = 0.64, su = 4, sv = 1 }
  e:AddMesh({ mesh = M.Box(86, 26, 7, red, red), x = x, y = y, reflect = true, static = true })
  e:AddMesh({ mesh = M.Box(92, 30, 13, white, deck, nil, 7), x = x, y = y, bias = -2, shadow = false, static = true })
  e:AddMesh({ mesh = M.Bloc(44, 16, 27, "v_etage", white, white, 13), x = x - 8, y = y + 2, bias = -6, shadow = false, static = true })
  for i = 0, 1 do
    e:AddMesh({ mesh = M.Prism(10, 4, 3.6, 27, 41, red, { r = 0.2, g = 0.2, b = 0.22 }), x = x - 18 + i * 18, y = y + 2, bias = -9, shadow = false, static = true })
  end
end

function B.Fusee(e, x, y, Block)
  local M = S()
  local w, r = { r = 0.96, g = 0.97, b = 1 }, { r = 0.88, g = 0.28, b = 0.26 }
  local st = { tex = "f_pierre", r = 0.8, g = 0.82, b = 0.86, turns = 3, sv = 0.3 }
  e:AddMesh({ mesh = M.Prism(12, 19, 18, 0, 5, st, { r = 0.62, g = 0.64, b = 0.70 }), x = x, y = y, ao = { 24, 24 }, static = true })
  for k = 0, 1 do e:AddMesh({ mesh = M.Box(30, 2.4, 22, r, r, nil, 6), x = x, y = y, yaw = k * pi / 2, bias = -1, shadow = false, static = true }) end
  e:AddMesh({ mesh = M.Prism(12, 9, 9, 10, 62, w), x = x, y = y, bias = -3, static = true })
  e:AddMesh({ mesh = M.Prism(12, 9.2, 9.2, 44, 50, r), x = x, y = y, bias = -4, shadow = false, static = true })
  e:AddMesh({ mesh = M.Prism(12, 9, 0, 62, 82, r), x = x, y = y, bias = -5, shadow = false, static = true })
  Block(x, y, 20, "pierre")
end
