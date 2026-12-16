-- Formes.lua : bibliotheque de maillages 3D de MoteurFly 3.0.
-- Une face = 4 sommets (haut gauche, haut droit, bas droit, bas gauche, vus de l'exterieur) ;
-- un triangle repete son sommet haut. Les volumes doivent etre convexes (pas de tri entre faces, ombre exacte) :
-- un objet complexe s'assemble avec plusieurs maillages.
-- Options d'une face : tex, r g b, a, su sv (repetition), uv (8 valeurs, memes coins), lit (texture allumee la nuit),
-- glow, two (deux cotes), nl nr (normales des bords gauche et droit : ombrage lisse).
local _, ns = ...
local M = ns.M
local sin, cos, pi, sqrt, max = math.sin, math.cos, math.pi, math.sqrt, math.max
local S = {}
M.Shapes = S

local function Mesh() return { v = {}, f = {}, radius = 0 } end
local function V(m, x, y, h)
  m.v[#m.v + 1] = { x, y, h }
  m.radius = max(m.radius, sqrt(x * x + y * y + h * h))
  return #m.v
end
local function F(m, a, b, c, d, o)
  local f = { a, b, c, d }
  if o then for k, v in pairs(o) do f[k] = v end end
  f.r, f.g, f.b = f.r or 1, f.g or 1, f.b or 1
  m.f[#m.f + 1] = f
  return f
end
S.Mesh, S.Vertex, S.Face = Mesh, V, F

-- Oriente automatiquement une face horizontale vers le haut (+h) ou le bas (-h)
local function HorizFace(m, p1, p2, p3, p4, mat, faceUp)
  local q1, q2, q3, q4 = m.v[p1], m.v[p2], m.v[p3], m.v[p4]
  local x1, y1 = q3[1] - q1[1], q3[2] - q1[2]
  local x2, y2 = q4[1] - q2[1], q4[2] - q2[2]
  local cross = x2 * y1 - y2 * x1
  local flip = faceUp and (cross < 0) or (not faceUp and cross > 0)
  if flip then return F(m, p2, p1, p4, p3, mat) end
  return F(m, p1, p2, p3, p4, mat)
end

-- prisme a n cotes, rayon bas r0, rayon haut r1 (0 = cone), entre h0 et h1. side.turns = repetition autour
function S.Prism(n, r0, r1, h0, h1, side, cap)
  local m = Mesh()
  m.convex = true
  local lo, hi = {}, {}
  for i = 1, n do
    local a = (i - 0.5) / n * 2 * pi
    lo[i] = V(m, sin(a) * r0, cos(a) * r0, h0)
    if r1 > 0 then hi[i] = V(m, sin(a) * r1, cos(a) * r1, h1) end
  end
  local tip = r1 <= 0 and V(m, 0, 0, h1)
  local sl = (r0 - r1) / max(0.1, h1 - h0)
  local function N(i)
    local a, l = (i - 0.5) / n * 2 * pi, sqrt(1 + sl * sl)
    return { sin(a) / l, cos(a) / l, sl / l }
  end
  for i = 1, n do
    local j = i % n + 1
    local f = F(m, hi[j] or tip, hi[i] or tip, lo[i], lo[j], side)
    if n > 5 then f.nl, f.nr = N(j), N(i) end
    if side.turns then
      local u0, u1, v = (n - i) / n * side.turns, (n - i + 1) / n * side.turns, side.sv or 1
      f.uv = { u0, 0, u1, 0, u1, v, u0, v }
    end
  end
  if r1 > 0 and cap then
    local c = V(m, 0, 0, h1)
    if n == 4 then F(m, hi[1], hi[2], hi[3], hi[4], cap)
    else for i = 1, n do F(m, c, c, hi[i % n + 1], hi[i], cap) end end
    local f = m.f
    for k = n + 1, #f do
      local q = f[k]
      local a, b, d, e = m.v[q[1]], m.v[q[2]], m.v[q[3]], m.v[q[4]]
      local x1, y1, x2, y2 = d[1] - a[1], d[2] - a[2], e[1] - b[1], e[2] - b[2]
      if x2 * y1 - y2 * x1 < 0 then
        q[3], q[4] = q[4], q[3]
        if n == 4 then q[1], q[2] = q[2], q[1] end
      end
      -- Dessus texture a plat (cap.us : taille d'un motif)
      if cap.us then
        local U = {}
        for p = 1, 4 do local w = m.v[q[p]] U[p * 2 - 1], U[p * 2] = w[1] / cap.us, w[2] / cap.us end
        q.uv = U
      end
    end
  end
  return m
end

-- boite 3D rectangulaire entre h0 (defaut 0) et h1 (= h si h0 omis)
function S.Box(w, d, h, side, top, bottom, h0)
  local m = Mesh()
  m.convex = true
  local x, y = w / 2, d / 2
  local z0, z1 = h0 or 0, h0 and h or h
  local a, b, c, e = V(m, -x, -y, z0), V(m, x, -y, z0), V(m, x, y, z0), V(m, -x, y, z0)
  local A, B, C, D = V(m, -x, -y, z1), V(m, x, -y, z1), V(m, x, y, z1), V(m, -x, y, z1)
  local sm = side or { r = 0.85, g = 0.82, b = 0.78 }
  F(m, A, B, b, a, sm)
  F(m, B, C, c, b, sm)
  F(m, C, D, e, c, sm)
  F(m, D, A, a, e, sm)
  if top ~= false then HorizFace(m, D, C, B, A, top or sm, true) end
  if bottom then HorizFace(m, a, b, c, e, bottom, false) end
  return m
end

-- pyramide a 4 faces (toit pavillon, obelisque, tente pointue)
function S.Pyramid(w, d, h, side, h0)
  local m = Mesh()
  m.convex = true
  local x, y, z0 = w / 2, d / 2, h0 or 0
  local a, b, c, e = V(m, -x, -y, z0), V(m, x, -y, z0), V(m, x, y, z0), V(m, -x, y, z0)
  local T = V(m, 0, 0, z0 + h)
  local sm = side or { r = 0.85, g = 0.75, b = 0.60 }
  F(m, T, T, b, a, sm)
  F(m, T, T, c, b, sm)
  F(m, T, T, e, c, sm)
  F(m, T, T, a, e, sm)
  return m
end

-- plan simple (vertical : panneau/banniere/portail ; horizontal : tapis/ponton/dalle)
function S.Plane(w, h, mat, horizontal, alt)
  local m = Mesh()
  local x = w / 2
  local o = mat or { r = 1, g = 1, b = 1, two = true }
  if horizontal then
    local y, z = h / 2, alt or 0.2
    HorizFace(m, V(m, -x, y, z), V(m, x, y, z), V(m, x, -y, z), V(m, -x, -y, z), o, true)
  else
    local z0 = alt or 0
    F(m, V(m, -x, 0, z0 + h), V(m, x, 0, z0 + h), V(m, x, 0, z0), V(m, -x, 0, z0), o)
  end
  return m
end

-- maison : murs a colombages
function S.House(w, d, hw, hr, wall, front)
  local m = Mesh()
  m.convex = true
  local x, y = w / 2, d / 2
  local a, b, c, e = V(m, -x, -y, 0), V(m, x, -y, 0), V(m, x, y, 0), V(m, -x, y, 0)
  local A, B, C, D = V(m, -x, -y, hw), V(m, x, -y, hw), V(m, x, y, hw), V(m, -x, y, hw)
  local R, T = V(m, -x, 0, hr), V(m, x, 0, hr)
  local k = 1 - hw / hr
  local function W(tex, uv) return { tex = tex, r = wall.r, g = wall.g, b = wall.b, lit = tex .. "_lum", uv = uv } end
  local low, tri = { 0, k, 1, k, 1, 1, 0, 1 }, { .5, 0, .5, 0, 1, k, 0, k }
  F(m, A, B, b, a, W(front or "f_devant"))
  F(m, C, D, e, c, W("f_arriere"))
  F(m, B, C, c, b, W("f_cote", low))
  F(m, D, A, a, e, W("f_cote", low))
  F(m, T, T, C, B, W("f_cote", tri))
  F(m, R, R, A, D, W("f_cote", tri))
  return m
end

-- bloc a toit plat : facade au sud (floors : nombre d'etages de la texture), autres murs unis
function S.Bloc(w, d, h, front, side, roof, h0, floors)
  local m = Mesh()
  m.convex = true
  local x, y, z = w / 2, d / 2, h0 or 0
  local a, b, c, e = V(m, -x, -y, z), V(m, x, -y, z), V(m, x, y, z), V(m, -x, y, z)
  local A, B, C, D = V(m, -x, -y, h), V(m, x, -y, h), V(m, x, y, h), V(m, -x, y, h)
  local up = h
  if floors and floors > 1 then
    -- Rez-de-chaussee avec l'entree, puis les etages
    up = z + (h - z) / floors
    local p, q = V(m, -x, -y, up), V(m, x, -y, up)
    local fr, fg, fb = 0.5 + 0.5 * side.r, 0.5 + 0.5 * side.g, 0.5 + 0.5 * side.b -- teinte douce : les vitres restent claires
    F(m, p, q, b, a, { tex = "v_rez", lit = "v_rez_lum", r = fr, g = fg, b = fb })
    local low1, low2 = p, q
    for i = 2, floors do
      local z2 = z + (h - z) * i / floors
      local p2, q2 = i == floors and A or V(m, -x, -y, z2), i == floors and B or V(m, x, -y, z2)
      F(m, p2, q2, low2, low1, { tex = front, lit = front .. "_lum", r = fr, g = fg, b = fb })
      low1, low2 = p2, q2
    end
  elseif front then F(m, A, B, b, a, { tex = front, lit = front .. "_lum", r = 1, g = 1, b = 1 })
  else F(m, A, B, b, a, side) end
  F(m, B, C, c, b, side)
  F(m, C, D, e, c, side)
  F(m, D, A, a, e, side)
  HorizFace(m, D, C, B, A, roof or side, true)
  return m
end

-- dessous des debords du toit
function S.Eaves(w, d, hw, hr)
  local m = Mesh()
  local x, y, up, e = w / 2 + 4, d / 2 + 4.5, 1.2, 2.2
  local s = (hr - hw) / (d / 2)
  local he, ht = hr - s * y + up, hr + up
  local under = { r = .40, g = .31, b = .25 }
  for _, sx in ipairs({ -1, 1 }) do
    for _, sy in ipairs({ -1, 1 }) do
      HorizFace(m, V(m, sx * w / 2, 0, ht - e), V(m, sx * x, 0, ht - e), V(m, sx * x, sy * y, he - e), V(m, sx * w / 2, sy * y, he - e), under, false)
      if sx == 1 then
        HorizFace(m, V(m, -x, sy * d / 2, he - e + s * (y - d / 2)), V(m, x, sy * d / 2, he - e + s * (y - d / 2)), V(m, x, sy * y, he - e), V(m, -x, sy * y, he - e), under, false)
      end
    end
  end
  return m
end

-- toit a deux pentes avec debord, rives en bois et faitiere
function S.Roof(w, d, hw, hr, roof)
  local m = Mesh()
  m.convex = true
  local x, y, up, e = w / 2 + 4, d / 2 + 4.5, 1.2, 2.2
  local s = (hr - hw) / (d / 2)
  local he, ht = hr - s * y + up, hr + up
  local A, B, C, D = V(m, -x, -y, he), V(m, x, -y, he), V(m, x, y, he), V(m, -x, y, he)
  local R, T = V(m, -x, 0, ht), V(m, x, 0, ht)
  m.noEdge = { [R] = true, [T] = true } -- le faitage les recouvre
  local a, b, c, g = V(m, -x, -y, he - e), V(m, x, -y, he - e), V(m, x, y, he - e), V(m, -x, y, he - e)
  local r, t = V(m, -x, 0, ht - e), V(m, x, 0, ht - e)
  local wood = { tex = "f_bois", r = .62, g = .50, b = .42, uv = { 0, 0, 0, 1, .12, 1, .12, 0 } }
  local rf = { tex = "f_toit", r = roof.r, g = roof.g, b = roof.b, su = 2, sv = 1 }
  F(m, R, T, B, A, rf)
  F(m, T, R, D, C, rf)
  F(m, A, B, b, a, wood)
  F(m, C, D, g, c, wood)
  F(m, B, T, t, b, wood) F(m, T, C, c, t, wood)
  F(m, D, R, r, g, wood) F(m, R, A, a, r, wood)
  local q, n = 2.6, 1
  local f1, f2, f3, f4 = V(m, -x - .4, -q, ht - s * q + n), V(m, x + .4, -q, ht - s * q + n), V(m, x + .4, q, ht - s * q + n), V(m, -x - .4, q, ht - s * q + n)
  local R2, T2 = V(m, -x - .4, 0, ht + n), V(m, x + .4, 0, ht + n)
  local cap = { r = roof.r * .62, g = roof.g * .62, b = roof.b * .62 }
  F(m, R2, T2, f2, f1, cap)
  F(m, T2, R2, f4, f3, cap)
  return m
end

-- maison complete (marquee static=true pour la grille spatiale)
function S.AddHouse(e, x, y, yaw, roof, wall)
  local w, d, hw, hr = 48, 40, 30, 56
  -- Une seule ombre pour murs + toit : pied des murs et debords du toit
  local house, top = S.House(w, d, hw, hr, wall or { r = 1, g = 1, b = 1 }), S.Roof(w, d, hw, hr, roof)
  house.cast = {}
  for i = 1, 4 do house.cast[i] = house.v[i] end
  for i = 1, #top.v do house.cast[#house.cast + 1] = top.v[i] end
  e:AddMesh({ mesh = house, x = x, y = y, yaw = yaw, ao = { w / 2 + 11, d / 2 + 11 }, static = true })
  e:AddMesh({ mesh = S.Eaves(w, d, hw, hr), x = x, y = y, yaw = yaw, bias = 3, shadow = false, static = true })
  e:AddMesh({ mesh = top, x = x, y = y, yaw = yaw, bias = -2, shadow = false, static = true })
  local cx, cy = x + cos(yaw) * 13, y - sin(yaw) * 13
  local st = { tex = "f_pierre", r = .95, g = .86, b = .80, su = .25, sv = .45 }
  e:AddMesh({ mesh = S.Prism(4, 5, 5, 51.5, 66, st), x = cx, y = cy, yaw = yaw, bias = -16, static = true })
  e:AddMesh({ mesh = S.Prism(4, 6.4, 6.4, 66, 68.5, { r = .62, g = .58, b = .55 }, { r = .30, g = .27, b = .26 }), x = cx, y = cy, yaw = yaw, bias = -17, shadow = false, static = true })
  if ns.Ambiance then ns.Ambiance.AddChimney(cx, cy) end
  return cx, cy
end

-- octaedre allonge (cristal)
function S.Crystal(r, h, c)
  local m = Mesh()
  m.convex = true
  local t, b, ring = V(m, 0, 0, h), V(m, 0, 0, -h), {}
  for i = 1, 6 do ring[i] = V(m, sin(i * pi / 3) * r, cos(i * pi / 3) * r, 0) end
  for i = 1, 6 do
    local j = i % 6 + 1
    local k = ({ 1, .78, .92, .7, .97, .84 })[i]
    F(m, t, t, ring[i], ring[j], { r = c.r * k, g = c.g * k, b = c.b * k, glow = c.glow })
    F(m, ring[j], ring[i], b, b, { r = c.r * k * 0.68, g = c.g * k * 0.68, b = c.b * k * 0.72, glow = c.glow })
  end
  return m
end

-- ailes de moulin
function S.Blades(len, w, c)
  local m = Mesh()
  for i = 0, 3 do
    local a = i * pi / 2
    local ux, uh, px, ph = sin(a), cos(a), cos(a), -sin(a)
    local function P(l, s) return V(m, ux * l + px * s, 0, uh * l + ph * s) end
    F(m, P(len, 0), P(len, w), P(len * 0.18, w), P(len * 0.18, 0), { tex = "aile", r = c.r, g = c.g, b = c.b, two = true })
    F(m, P(len, -0.9), P(len, 0.9), P(0, 0.9), P(0, -0.9), { r = .40, g = .26, b = .16, two = true })
  end
  return m
end

-- barriere en bois
function S.Fence(len, n)
  local m = Mesh()
  local w = { tex = "f_bois", r = 1, g = 1, b = 1, two = true, uv = { .14, 0, .14, 1, .24, 1, .24, 0 } }
  local p = { tex = "f_bois", r = 1, g = .95, b = .90, two = true, uv = { .14, 0, .24, 0, .24, .5, .14, .5 } }
  for _, h in ipairs({ 5.2, 10 }) do
    F(m, V(m, -len / 2, 0, h + 1.8), V(m, len / 2, 0, h + 1.8), V(m, len / 2, 0, h), V(m, -len / 2, 0, h), w)
  end
  for i = 0, n do
    local x = -len / 2 + len * i / n
    F(m, V(m, x - 1.3, 0, 14.5), V(m, x + 1.3, 0, 14.5), V(m, x + 1.3, 0, 0), V(m, x - 1.3, 0, 0), p)
  end
  return m
end

-- tente de campement / etal
function S.Tent(w, d, h, cloth, trim)
  local m = Mesh()
  local x, y, hw = w / 2, d / 2, h * 0.36
  local c = cloth or { r = 0.88, g = 0.28, b = 0.22, two = true }
  local tr = trim or { r = 0.94, g = 0.88, b = 0.72, two = true }
  local a, b, c2, e = V(m, -x, -y, 0), V(m, x, -y, 0), V(m, x, y, 0), V(m, -x, y, 0)
  local A, B, C, D = V(m, -x, -y, hw), V(m, x, -y, hw), V(m, x, y, hw), V(m, -x, y, hw)
  local R, T = V(m, -x * 0.88, 0, h), V(m, x * 0.88, 0, h)
  F(m, R, T, B, A, c)
  F(m, T, R, D, C, c)
  F(m, A, B, b, a, tr)
  F(m, C, D, e, c2, tr)
  F(m, B, C, c2, b, c)
  F(m, T, T, C, B, c)
  F(m, R, R, A, D, c)
  return m
end

-- ===================== prefabs composites 3.0 (en 1 ligne pour gros projets) =====================

-- Tour de guet / chateau : base, fut en pierre, toit conique, AO et fanal optionnel
function S.AddTower(e, x, y, opt)
  opt = opt or {}
  local r0, r1, h, rh = opt.r0 or 22, opt.r1 or 18, opt.h or 76, opt.roofH or 32
  local wall = opt.wall or { tex = "f_pierre", r = 0.92, g = 0.90, b = 0.88, turns = 4, sv = 2.4 }
  local roof = opt.roof or { tex = "f_toit", r = 0.28, g = 0.44, b = 0.74, turns = 4, sv = 1.2 }
  local parts = {}
  parts[1] = e:AddMesh({ mesh = S.Prism(12, r0 + 3, r0 + 1, 0, 12, wall), x = x, y = y, ao = { r0 + 12, r0 + 12 }, static = true })
  parts[2] = e:AddMesh({ mesh = S.Prism(12, r0, r1, 11, h, wall), x = x, y = y, bias = -1, static = true })
  parts[3] = e:AddMesh({ mesh = S.Prism(12, r1 + 5, 0, h - 1, h + rh, roof), x = x, y = y, bias = -3, static = true })
  if opt.beacon then
    local bc = opt.beaconColor or { 1, 0.78, 0.35 }
    e:AddLight({ x = x, y = y, h = h + rh + 6, r = bc[1], g = bc[2], b = bc[3], radius = opt.lightRadius or 110, halo = 52, dayPower = 0.15, pulse = 2.4 })
  end
  return parts
end

-- Arche / Portail mystique en pierre avec energie lumineuse + decal runique au sol + lumiere dynamique
function S.AddPortal(e, x, y, yaw, opt)
  opt = opt or {}
  yaw = yaw or 0
  local w, h, d = opt.w or 34, opt.h or 40, opt.d or 6.5
  local col = opt.color or { 0.32, 0.76, 1.0 }
  local st = opt.stone or { tex = "f_pierre", r = 0.76, g = 0.78, b = 0.84, su = 0.5, sv = 1.4 }
  local c, sn = cos(yaw), sin(yaw)
  local off = w * 0.42
  local p1 = e:AddMesh({ mesh = S.Box(d, d, h, st), x = x - c * off, y = y + sn * off, yaw = yaw, static = true })
  local p2 = e:AddMesh({ mesh = S.Box(d, d, h, st), x = x + c * off, y = y - sn * off, yaw = yaw, static = true })
  local top = e:AddMesh({ mesh = S.Box(w + d, d + 2, h - 1 + d, st, nil, nil, h - 1), x = x, y = y, yaw = yaw, bias = -3, static = true })
  local energy = e:AddMesh({
    mesh = S.Plane(w - d * 0.9, h - 4, { tex = "halo", r = col[1], g = col[2], b = col[3], a = 0.78, glow = true, two = true }, false, 2),
    x = x, y = y, yaw = yaw, bias = -2, shadow = false, static = true
  })
  local light = e:AddLight({ x = x, y = y, h = h * 0.52, r = col[1], g = col[2], b = col[3], radius = opt.radius or 95, power = 1.05, dayPower = 0.35, pulse = 2.8, halo = 64 })
  local decal = e.AddDecal and e:AddDecal({
    tex = "cercle_sol", x = x, y = y, w = w * 1.45, h = w * 1.45, yaw = yaw, spin = 0.45,
    r = col[1], g = col[2], b = col[3], a = 0.65, add = true, pulse = 2.4
  })
  return { pillars = { p1, p2, top }, energy = energy, light = light, decal = decal }
end

-- Feu de camp complet : cercle de pierres, buches croisees, lumiere vacillante + fonction de mise a jour flammes/braises
function S.AddCampfire(e, x, y, opt)
  opt = opt or {}
  local st = { tex = "f_pierre", r = 0.56, g = 0.52, b = 0.50, turns = 2, sv = 0.3 }
  local wood = { tex = "f_bois", r = 0.42, g = 0.25, b = 0.14 }
  e:AddMesh({ mesh = S.Prism(10, 9.5, 8.2, 0, 3.2, st, { r = 0.20, g = 0.12, b = 0.08 }), x = x, y = y, ao = { 14, 14 }, static = true })
  e:AddMesh({ mesh = S.Box(11, 2.2, 2.2, wood, nil, nil, 1.5), x = x, y = y, yaw = 0.4, bias = -2, shadow = false, static = true })
  e:AddMesh({ mesh = S.Box(11, 2.2, 2.2, wood, nil, nil, 1.8), x = x, y = y, yaw = 1.9, bias = -2, shadow = false, static = true })
  local light = e:AddLight({ x = x, y = y, h = 10, r = 1.0, g = 0.54, b = 0.18, radius = opt.radius or 95, power = 1.15, dayPower = 0.25, flicker = true, halo = 36 })
  local acc = 0
  return {
    x = x, y = y, light = light,
    tick = function(dt)
      acc = acc - dt
      if acc > 0 then return end
      acc = 0.09
      e:EmitPooled("flamme", x + (math.random() - 0.5) * 4, y + (math.random() - 0.5) * 4, 3,
        (math.random() - 0.5) * 4, (math.random() - 0.5) * 4, 14 + math.random() * 10,
        8 + math.random() * 4, 0.55, 1, 0.85, 0.35, 0.88, true, -0.35, -6, 8, nil, 0, 0, 1, 0.25, 0.05)
      if math.random() < 0.35 then
        e:EmitPooled("braise", x + (math.random() - 0.5) * 5, y + (math.random() - 0.5) * 5, 5,
          (math.random() - 0.5) * 14, (math.random() - 0.5) * 14, 22 + math.random() * 16,
          3.2, 1.1, 1, 0.72, 0.22, 0.95, true, -0.2, 4, 24, 9)
      end
    end
  }
end

-- Pont en bois ou pierre avec rambardes
function S.AddBridge(e, x, y, yaw, opt)
  opt = opt or {}
  yaw = yaw or 0
  local len, w, h = opt.len or 80, opt.w or 28, opt.h or 5
  local deck = opt.deck or { tex = "f_bois", r = 0.85, g = 0.72, b = 0.56, su = 3, sv = 1 }
  local rail = opt.rail or { tex = "f_bois", r = 0.65, g = 0.50, b = 0.36 }
  local c, sn = cos(yaw), sin(yaw)
  local parts = {}
  parts[1] = e:AddMesh({ mesh = S.Box(len, w, h, deck, deck), x = x, y = y, yaw = yaw, static = true })
  for _, side in ipairs({ -1, 1 }) do
    local off = side * (w * 0.5 - 1.2)
    parts[#parts + 1] = e:AddMesh({
      mesh = S.Box(len, 2, h + 11, rail, rail, nil, h + 8.5),
      x = x - sn * off, y = y - c * off, yaw = yaw, bias = -3, shadow = false, static = true
    })
  end
  return parts
end

-- Colonne antique avec socle et chapiteau
function S.AddPillar(e, x, y, opt)
  opt = opt or {}
  local r, h = opt.r or 5.5, opt.h or 42
  local mat = opt.mat or { tex = "f_pierre", r = 0.94, g = 0.92, b = 0.88, turns = 2, sv = 1.6 }
  local cap = opt.cap or { r = 0.88, g = 0.86, b = 0.82 }
  return {
    e:AddMesh({ mesh = S.Box(r * 2.6, r * 2.6, 5, cap, cap), x = x, y = y, ao = { r * 2, r * 2 }, static = true }),
    e:AddMesh({ mesh = S.Prism(10, r, r * 0.88, 5, h - 5, mat), x = x, y = y, bias = -1, static = true }),
    e:AddMesh({ mesh = S.Box(r * 2.7, r * 2.7, h, cap, cap, nil, h - 5), x = x, y = y, bias = -2, shadow = false, static = true }),
  }
end

-- Escalier 3D a marches
function S.AddStairs(e, x, y, yaw, opt)
  opt = opt or {}
  yaw = yaw or 0
  local w, d, h, steps = opt.w or 26, opt.d or 32, opt.h or 16, opt.steps or 6
  local mat = opt.mat or { tex = "f_pierre", r = 0.88, g = 0.86, b = 0.84, su = 1, sv = 0.4 }
  local c, sn = cos(yaw), sin(yaw)
  local parts = {}
  local sd, sh = d / steps, h / steps
  for i = 1, steps do
    local offY = -d * 0.5 + (i - 0.5) * sd
    parts[i] = e:AddMesh({
      mesh = S.Box(w, sd + 0.4, i * sh, mat, mat),
      x = x + sn * offY, y = y + c * offY, yaw = yaw, static = true
    })
  end
  return parts
end

-- Tente de campement avec AO
function S.AddTent(e, x, y, yaw, opt)
  opt = opt or {}
  local w, d, h = opt.w or 30, opt.d or 24, opt.h or 24
  return e:AddMesh({ mesh = S.Tent(w, d, h, opt.cloth, opt.trim), x = x, y = y, yaw = yaw or 0, ao = { w * 0.65, d * 0.65 }, static = true })
end

-- ===================== prefabs 4.5 (decors 3D Blender & ouvrages bois/pierre) =====================

-- Ponton en bois 3D sur pilotis (ideal au bord d'un lac ou d'un port)
function S.AddPier(e, x, y, yaw, opt)
  opt = opt or {}
  yaw = yaw or 0
  local len, w, h = opt.len or 54, opt.w or 20, opt.h or 5.5
  local wood = opt.wood or { tex = "f_bois", r = 0.96, g = 0.88, b = 0.78, su = 2.6, sv = 1.0 }
  local post = opt.post or { tex = "f_bois", r = 0.74, g = 0.64, b = 0.54, turns = 2, sv = 0.8 }
  local c, sn = cos(yaw), sin(yaw)
  local parts = {}
  -- Tablier principal au-dessus de l'eau
  parts[#parts + 1] = e:AddMesh({
    mesh = S.Box(w, len, h + 1.8, wood, wood, nil, h),
    x = x + sn * (len * 0.5), y = y + c * (len * 0.5), yaw = yaw,
    reflect = true, static = true
  })
  -- 6 pilotis d'amarrage de chaque cote
  for _, frac in ipairs({ 0.14, 0.55, 0.96 }) do
    local d = len * frac
    for _, side in ipairs({ -1, 1 }) do
      local off = side * (w * 0.5 + 0.6)
      local px = x + sn * d + c * off
      local py = y + c * d - sn * off
      parts[#parts + 1] = e:AddMesh({
        mesh = S.Prism(8, 1.8, 1.5, 0, h + 6.5, post),
        x = px, y = py, bias = -2, reflect = true, static = true
      })
    end
  end
  -- Lanterne d'amarrage optionnelle au bout du ponton
  if opt.lantern then
    local lx = x + sn * (len * 0.96) + c * (w * 0.5 + 0.6)
    local ly = y + c * (len * 0.96) - sn * (w * 0.5 + 0.6)
    parts[#parts + 1] = e:AddMesh({
      mesh = S.Prism(6, 1.6, 2.2, h + 6.2, h + 10.5, { r = 1, g = 0.84, b = 0.45, glow = true }),
      x = lx, y = ly, bias = -4, shadow = false, static = true
    })
    e:AddLight({ x = lx, y = ly, h = h + 9, r = 1, g = 0.74, b = 0.34, radius = 78, halo = 36, flicker = true, dayPower = opt.dayPower or 0 })
  end
  return parts
end

-- Banc de village 3D en bois (assise + dossier, leger et optimise)
function S.AddBench(e, x, y, yaw, opt)
  opt = opt or {}
  yaw = yaw or 0
  local w, d = opt.w or 18, opt.d or 6.5
  local wood = opt.wood or { tex = "f_bois", r = 0.96, g = 0.86, b = 0.74, su = 1.4, sv = 0.5 }
  local dark = opt.dark or { tex = "f_bois", r = 0.62, g = 0.50, b = 0.40, su = 0.5, sv = 0.5 }
  local c, sn = cos(yaw), sin(yaw)
  local md = opt.maxDist or 380
  return {
    e:AddMesh({ mesh = S.Box(w, d, 5.2, dark, wood, nil, 0), x = x, y = y, yaw = yaw, ao = { w * 0.55, d * 0.75 }, maxDist = md, static = true }),
    e:AddMesh({ mesh = S.Box(w, 1.5, 10.2, wood, wood, nil, 5.2), x = x - sn * (d * 0.40), y = y - c * (d * 0.40), yaw = yaw, bias = -1, shadow = false, maxDist = md, static = true }),
  }
end

-- Puits medieval 3D (rendu Blender Cycles) avec ombre de contact et collision optionnelle
function S.AddWell(e, x, y, opt)
  opt = opt or {}
  local sc = opt.scale or 36
  local sp = e:AddSprite({
    tex = "puit", w = sc, h = sc, x = x, y = y, foot = 0.055,
    contact = 0.95, reflect = true, static = true, maxDist = opt.maxDist or 680
  })
  if opt.collide ~= false then e:AddCollider(x, y, sc * 0.34, "well") end
  return sp
end

-- Puits en vraie 3D, assorti aux maisons : margelle de pierre, poteaux, toit d'ardoise, treuil et seau
function S.AddWell3D(e, x, y, yaw, roof)
  local stone = { tex = "f_pierre", r = 0.96, g = 0.95, b = 0.93, turns = 3, sv = 0.35 }
  local rim = { r = 0.74, g = 0.73, b = 0.70 }
  local wood = { tex = "f_bois", r = 0.80, g = 0.66, b = 0.52, su = 0.12, sv = 1 }
  local c, sn = cos(yaw), sin(yaw)
  local function Add(mesh, side, alt, bias, shadow)
    return e:AddMesh({ mesh = mesh, x = x + c * side, y = y - sn * side, alt = alt, yaw = yaw, bias = bias, shadow = shadow, static = true, maxDist = 680 })
  end
  e:AddMesh({ mesh = S.Prism(20, 10, 9.5, 0, 9.5, stone), x = x, y = y, yaw = yaw, ao = { 14, 14 }, static = true, maxDist = 680 })
  Add(S.Prism(20, 10.6, 10.6, 9.5, 11, rim, rim), 0, nil, -1, false)
  Add(S.Prism(20, 8, 8, 10.9, 11.1, rim, { r = 0.07, g = 0.13, b = 0.18 }), 0, nil, -2, false)
  Add(S.Box(1.8, 1.8, 28, wood), -9, nil, -3)
  Add(S.Box(1.8, 1.8, 28, wood), 9, nil, -3)
  Add(S.Box(17, 1.5, 22.5, { tex = "f_bois", r = 0.62, g = 0.50, b = 0.40, su = 1, sv = 0.1 }, nil, nil, 21), 0, nil, -4, false)
  Add(S.Box(0.5, 0.5, 21, { r = 0.78, g = 0.68, b = 0.48 }, nil, nil, 15.5), 0, nil, -5, false)
  Add(S.Prism(8, 1.9, 2.5, 11.8, 15.6, { r = 0.50, g = 0.36, b = 0.24 }, { r = 0.28, g = 0.20, b = 0.14 }), 0, nil, -6, false)
  Add(S.Roof(19, 15, 26, 36, roof or { r = 0.80, g = 0.34, b = 0.26 }), 0, nil, -7)
end

-- Panneau directionnel 3D (rendu Blender Cycles) avec etiquette 3D optionnelle
function S.AddSignpost(e, x, y, opt)
  opt = opt or {}
  local sc = opt.scale or 26
  local sp = e:AddSprite({
    tex = "panneau", w = sc, h = sc, x = x, y = y, foot = 0.065,
    mirror = opt.mirror, contact = 0.65, static = true, maxDist = opt.maxDist or 520
  })
  if opt.label and e.AddLabel then
    e:AddLabel({ target = sp, text = opt.label, offsetH = sc * 0.98, color = opt.labelColor or { 1, 0.94, 0.72 }, maxDist = opt.labelDist or 260 })
  end
  return sp
end

-- Amas de cristaux magiques 3D (rendu Blender Cycles) avec auto-eclairage doux et lumiere dynamique
function S.AddCrystalCluster(e, x, y, opt)
  opt = opt or {}
  local sc = opt.scale or 30
  local col = opt.color or { 0.32, 0.84, 1.0 }
  local sp = e:AddSprite({
    tex = "cristal", w = sc, h = sc, x = x, y = y, foot = 0.085,
    mirror = opt.mirror, contact = 0.85, glow = opt.glow or 0.42, reflect = true,
    static = true, maxDist = opt.maxDist or 620
  })
  local light = nil
  if opt.light ~= false then
    light = e:AddLight({
      x = x, y = y, h = sc * 0.45, r = col[1], g = col[2], b = col[3],
      radius = opt.radius or (sc * 2.6), halo = opt.halo or (sc * 1.1),
      power = opt.power or 0.85, dayPower = opt.dayPower or 0.0, pulse = 2.0
    })
  end
  if opt.collide then e:AddCollider(x, y, sc * 0.28, "crystal") end
  return sp, light
end

-- Arche de ruines anciennes moussues 3D (rendu Blender Cycles) + halo runique cyan
function S.AddRuins(e, x, y, opt)
  opt = opt or {}
  local sc = opt.scale or 62
  local sp = e:AddSprite({
    tex = "arche", w = sc, h = sc, x = x, y = y, foot = 0.055,
    mirror = opt.mirror, contact = 1.05, reflect = true, static = true, maxDist = opt.maxDist or 760
  })
  local light = nil
  if opt.light ~= false then
    light = e:AddLight({
      x = x, y = y, h = sc * 0.62, r = 0.30, g = 0.88, b = 1.0,
      radius = sc * 1.8, halo = sc * 0.42, power = 0.72, dayPower = opt.dayPower or 0.0, pulse = 1.6
    })
  end
  if opt.decal ~= false then
    e:AddDecal({ tex = "cercle_sol", x = x, y = y, w = sc * 0.85, h = sc * 0.85, spin = 0.22, r = 0.30, g = 0.86, b = 1.0, a = 0.26, add = true, pulse = 1.6 })
  end
  return sp, light
end
