-- World/VueDessus.lua : vue de dessus (plongee 3/4 au teleobjectif) pour l'exploration.
-- Le moteur reste le meme : on remonte l'horizon tres au-dessus de l'ecran, les facades et personnages restent droits.
-- Un melange continu relie les deux cameras, sans coupure : combat <-> exploration, et bascule avec la touche V.
local _, ns = ...
local sin, cos, atan2, pi, exp, log, max, min, floor, abs, sqrt =
  math.sin, math.cos, math.atan2, math.pi, math.exp, math.log, math.max, math.min, math.floor, math.abs, math.sqrt

local V = {
  b = 1,                 -- melange : 0 = camera 3D, 1 = vue de dessus
  zoom = 2.15, zoomT = 2.15,
  tilt = 0.86, tiltT = 0.86, -- pente : plus c'est grand, plus on regarde d'en haut
  yaw = 0, yawT = 0,
  lx = 0, ly = 0,        -- avance de la camera dans le sens de la marche
  drag = false,
}
ns.Vue = V

local DIST = 400000       -- recul : teleobjectif extreme, tout garde la meme taille du haut en bas de l'ecran
local FOV = 0.82
local ZMIN, ZMAX = 1.45, 3.60

function V.On() return (ns.World3D.worldDef and ns.World3D.worldDef.interieur) or not (PokeFly2DB and PokeFly2DB.vue == "3d") end

function V.Set(top)
  PokeFly2DB = PokeFly2DB or {}
  PokeFly2DB.vue = top and "dessus" or "3d"
  local W3 = ns.World3D
  -- Retour en 3D : la camera repasse derriere le dresseur
  W3.orbit = 0
  if top then V.yaw, V.yawT = W3.camYaw, 0 end
end

function V.Zoom(delta) V.zoomT = max(ZMIN, min(ZMAX, V.zoomT * (1 + delta * 0.09))) end

-- Clic droit maintenu : tourne autour du dresseur et change l'inclinaison ; au relachement, retour au nord le plus proche
function V.Drag(dx, dy)
  if ns.World3D.worldDef.interieur then return end -- dans une piece, le mur du fond reste au fond
  V.yawT = V.yawT + dx * 0.008
  V.yaw = V.yawT
  V.tiltT = max(0.58, min(1.25, V.tiltT - dy * 0.003))
end
function V.Release()
  local q = pi * 0.5
  V.yawT = floor(V.yawT / q + 0.5) * q
end

-- Direction voulue a l'ecran -> cap et vitesse du dresseur
function V.Steer(dt, up, right, maxSpd)
  local W3 = ns.World3D
  if up ~= 0 or right ~= 0 then
    local want = W3.camYaw + atan2(right, up)
    W3.yaw = (W3.yaw + W3.e:Turn(want, W3.yaw) * (1 - exp(-17 * dt))) % (2 * pi)
    -- Demi-tour : il pivote d'abord, sans decrire de grand cercle
    local off = abs(W3.e:Turn(want, W3.yaw))
    return maxSpd * max(0.12, cos(min(1.5, off)))
  end
  return 0
end

-- Une camera decrite par : recul, echelle au personnage, pente, hauteur du personnage a l'ecran
local function Put(e, C, x, y, yaw, dist, k, tilt, ys, tp)
  local h = tilt * dist
  C.yaw, C.pitch, C.h = yaw, 0, h
  C.fov = k * dist / e.W
  C.hy = ys - h * k
  C.ox, C.oy = sin(yaw) * dist, cos(yaw) * dist
  C.x, C.y = (x - C.ox) % e.MAP, (y - C.oy) % e.MAP
  C.zo, C.tp, C.k1 = max(0, dist - 148), tp, tp >= 1 and k or nil
end

function V.Plain(C) C.fov, C.hy, C.zo, C.ox, C.oy, C.tp, C.k1 = FOV, nil, 0, 0, 0, 0, nil end

-- Melange la camera 3D deja posee dans C avec la vue de dessus centree sur (tx, ty).
-- dist : distance de la camera 3D au point qu'elle regarde
function V.Blend(e, C, b, tx, ty, dist, yawTop)
  if b <= 0.0005 then V.Plain(C) return end
  local s = b * b * (3 - 2 * b)
  local ysTop = e.H * 0.565
  if s > 0.9995 then
    Put(e, C, tx, ty, yawTop, DIST, V.zoom, V.tilt, ysTop, 1)
    return
  end
  local k = FOV * e.W / dist
  local hy = e.HY + math.tan(C.pitch or 0) * FOV * e.W
  local ys = hy + C.h * k
  local fx, fy = C.x + sin(C.yaw) * dist, C.y + cos(C.yaw) * dist
  fx, fy = fx + e:Wrap(tx - fx) * s, fy + e:Wrap(ty - fy) * s
  local yaw = C.yaw + e:Turn(yawTop, C.yaw) * s
  -- Le grand recul ne vient qu'a la fin, quand la camera plonge deja : avant, on verrait des kilometres d'herbe
  local far = max(0, (s - 0.75) * 4)
  local d = exp(log(dist) + (log(900) - log(dist)) * s + log(DIST / 900) * far * far)
  local kk = exp(log(k) + (log(V.zoom) - log(k)) * s)
  Put(e, C, fx, fy, yaw, d, kk, C.h / dist + (V.tilt - C.h / dist) * s, ys + (ysTop - ys) * s, s)
end

local SERVICE = {
  nurse = true, porte = true, soin = true, pc = true, pcduel = true, mart = true,
  porte_magasin = true, mart_items = true, mart_ctcs = true, sortie_magasin = true,
  porte_maison = true, sortie_maison = true, escalier = true,
  gym = true, portal = true, league = true,
}

-- Cale un point du monde sur la grille des vrais pixels de l'ecran (seulement camera en place, face a un axe)
function V.Snap(e, x, y)
  if V.b < 1 or V.yaw ~= V.yawT or V.zoom ~= V.zoomT or V.tilt ~= V.tiltT then return x, y end
  local px = e:PixelSize()
  local s, c = sin(V.yaw), cos(V.yaw)
  local gu, gv = px / V.zoom, px / (V.zoom * V.tilt)
  local u, v = x * c - y * s, x * s + y * c
  u, v = floor(u / gu + 0.5) * gu, floor(v / gv + 0.5) * gv
  return u * c + v * s, v * c - u * s
end

-- Position affichee du dresseur : un fremissement de moins d'un tiers d'unite (coince entre deux obstacles) est ignore
function V.Hero(e)
  local W3 = ns.World3D
  if not V.hx or abs(e:Wrap(W3.x - V.hx)) > 0.35 or abs(e:Wrap(W3.y - V.hy)) > 0.35 then V.hx, V.hy = W3.x, W3.y end
  return V.Snap(e, V.hx, V.hy)
end

function V.Focus(e)
  local W3 = ns.World3D
  -- Dresseur et avance de la camera cales separement : il reste parfaitement fixe a l'ecran
  local x, y = V.Hero(e)
  local lx, ly = V.Snap(e, V.lx, V.ly)
  if W3.worldDef.interieur and V.b >= 1 then
    -- Une piece tient a l'ecran : la camera la cadre en entier ; en zoom rapproche, elle suit sans montrer le vide
    local c = e.MAP / 2
    local w, h = e.W * 0.5 / V.zoom, e.H / (V.zoom * V.tilt)
    x = w >= 158 and c or c + max(w - 158, min(158 - w, x + lx - c))
    local bas, haut = 160 - h * 0.565, h * 0.435 - 108
    y = bas <= haut and c + (bas + haut) * 0.5 or c + max(haut, min(bas, y + ly - c))
    return V.Snap(e, x, y)
  end
  return x + lx, y + ly
end

-- Exploration : une image
function V.Update(dt)
  local W3 = ns.World3D
  local e = W3.e
  local want = V.On() and 1 or 0
  if want > V.b then V.b = min(1, V.b + dt / 1.05)
  elseif want < V.b then V.b = max(0, V.b - dt / 1.05) end -- arrivee : elle ne bouge plus du tout
  local k = 1 - exp(-9 * dt)
  V.zoom = V.zoom + (V.zoomT - V.zoom) * k
  if abs(V.zoomT - V.zoom) < 0.002 then V.zoom = V.zoomT end
  V.tilt = V.tilt + (V.tiltT - V.tilt) * k
  if abs(V.tiltT - V.tilt) < 0.001 then V.tilt = V.tiltT end
  local off = e:Turn(V.yawT, V.yaw)
  V.yaw = abs(off) < 0.0008 and V.yawT or V.yaw + off * (1 - exp(-7 * dt))
  -- La camera devance un peu le dresseur quand il marche
  -- Vitesse d'abord moyennee : les a-coups contre un obstacle ne remuent plus l'image
  local j, f = 1 - exp(-2.6 * dt), 1 - exp(-5 * dt)
  V.vx = (V.vx or 0) + ((W3.velX or 0) - (V.vx or 0)) * f
  V.vy = (V.vy or 0) + ((W3.velY or 0) - (V.vy or 0)) * f
  V.lx = V.lx + (V.vx * 0.30 - V.lx) * j
  V.ly = V.ly + (V.vy * 0.30 - V.ly) * j
  if abs(V.lx) + abs(V.ly) < 0.02 then V.lx, V.ly = 0, 0 end
  -- Noms des sauvages : seulement ceux qui sont proches, sinon l'ecran se couvre de texte
  if V.b > 0.5 then
    for i = 1, #W3.wilds do
      local w = W3.wilds[i]
      local l = w.label
      if l then
        local dx, dy = e:Wrap(w.x - W3.x), e:Wrap(w.y - W3.y)
        l.hidden = dx * dx + dy * dy > (l.hidden and 100 * 100 or 112 * 112) and not w.mon.shiny
      end
    end
    -- Noms des lieux utiles toujours lisibles ; les autres seulement quand on s'en approche
    local L = e.labels
    for i = 1, #L do
      local l = L[i]
      local t = l.target
      local ref = t and t.entityRef or l.ref
      if not (ref and ref.kind == "wild") then
        local keep = ref and SERVICE[ref.kind]
        local dx, dy = e:Wrap((t or l).x - W3.x), e:Wrap((t or l).y - W3.y)
        local d2 = dx * dx + dy * dy
        -- Le nom de la chose avec laquelle on va interagir est deja dans la boite d'action
        l.hidden = (not keep and d2 > (l.hidden and 78 * 78 or 88 * 88)) or (ref and ref == W3.nearest) or false
      end
    end
  elseif V.wasTop then
    for i = 1, #e.labels do e.labels[i].hidden = false end
    for i = 1, #W3.wilds do local l = W3.wilds[i].label if l then l.hidden = false end end
  end
  V.wasTop = V.b > 0.5
  -- Ce avec quoi on peut interagir reste visible derriere un arbre
  e.focus2 = V.wasTop and W3.nearest and W3.nearest.sprite or nil
end

-- Arrivee dans un monde : vue directement en place, face au nord
function V.Enter()
  V.b = V.On() and 1 or 0
  V.yaw, V.yawT, V.lx, V.ly, V.vx, V.vy = 0, 0, 0, 0, 0, 0
end

-- Combat : la camera descend de la vue de dessus vers la scene 3D
function V.Battle(e, C, dt, cx, cy, dist)
  if V.b > 0 then V.b = max(0, V.b - dt / 1.15) end
  local tx, ty = V.Focus(e)
  V.Blend(e, C, V.b, tx, ty, dist, V.yaw)
end

-- ===================== mini-carte =====================
local COL = {
  nurse = { 1, 0.45, 0.62 }, porte = { 1, 0.45, 0.62 }, soin = { 1, 0.45, 0.62 }, pc = { 0.35, 0.75, 1 }, pcduel = { 1, 0.48, 0.30 },
  mart = { 0.35, 0.75, 1 }, porte_magasin = { 0.35, 0.75, 1 }, mart_items = { 0.35, 0.82, 1 }, mart_ctcs = { 0.84, 0.56, 1 },
  porte_maison = { 1, 0.80, 0.45 }, escalier = { 1, 0.80, 0.45 },
  gym = { 1, 0.80, 0.25 }, league = { 1, 0.80, 0.25 }, trainer = { 1, 0.48, 0.30 },
  prof = { 0.75, 1, 0.65 }, defis = { 0.75, 1, 0.65 }, troc = { 0.75, 1, 0.65 }, portal = { 0.70, 0.55, 1 }, chest = { 1, 0.92, 0.45 }, sanctuary = { 1, 0.50, 1 },
}
local SIZE, SPAN = 128, 560 -- cote en unites d'interface, largeur de monde montree

function V.BuildMap(parent)
  local p = ns.Widgets.Panel(parent, SIZE + 8, SIZE + 8, 0.05, 0.08, 0.14, 0.90, 0.30, 0.68, 1.0, 0.65)
  p:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 12, 10)
  local f = CreateFrame("Frame", nil, p)
  f:SetSize(SIZE, SIZE)
  f:SetPoint("CENTER", p, "CENTER", 0, 0)
  if f.SetClipsChildren then f:SetClipsChildren(true) end
  local water = f:CreateTexture(nil, "BACKGROUND")
  water:SetAllPoints(f)
  water:SetColorTexture(0.12, 0.42, 0.62, 1)
  local ground = f:CreateTexture(nil, "BORDER")
  ground:SetAllPoints(f)
  local m = { f = f, panel = p, ground = ground, dots = {}, t = 0 }
  local a = f:CreateTexture(nil, "OVERLAY", nil, 3)
  a:SetTexture(ns.Path("point"))
  a:SetSize(10, 10)
  a:SetPoint("CENTER", f, "CENTER", 0, 0)
  m.me = a
  local n = f:CreateTexture(nil, "OVERLAY", nil, 2)
  n:SetTexture(ns.Path("halo"))
  n:SetSize(12, 12)
  n:SetVertexColor(1, 0.95, 0.4)
  m.nose = n
  V.map = m
end

local function Dot(m, i)
  local d = m.dots[i]
  if not d then
    d = m.f:CreateTexture(nil, "ARTWORK")
    d:SetTexture(ns.Path("point"))
    m.dots[i] = d
  end
  return d
end

function V.UpdateMap(dt)
  local m, W3 = V.map, ns.World3D
  local e = W3.e
  if not m or not e then return end
  m.t = m.t - dt
  if m.t > 0 then return end
  m.t = 0.05
  local file = e.mapLv[3]
  if m.file ~= file then m.file = file ns.Repeat(m.ground, file) end
  local cu, cv, r = W3.x / e.MAP, W3.y / e.MAP, SPAN * 0.5 / e.MAP
  -- La carte tourne avec la camera : le haut de la carte est toujours le haut de l'ecran
  local s, c = sin(W3.camYaw), cos(W3.camYaw)
  local function At(x, y) return cu + (x * c + y * s) * r, cv + (y * c - x * s) * r end
  local ax, ay = At(-1, 1)
  local bx, by = At(-1, -1)
  local dx, dy = At(1, 1)
  local ex, ey = At(1, -1)
  m.ground:SetTexCoord(ax, ay, bx, by, dx, dy, ex, ey)
  local g = 0.35 + 0.65 * (1 - (e.night or 0))
  m.ground:SetVertexColor(g, g, min(1, g + 0.12))
  local n, half, sc = 0, SIZE * 0.5 - 4, SIZE / SPAN
  local function Put2(x, y, col, size)
    local qx, qy = e:Wrap(x - W3.x), e:Wrap(y - W3.y)
    local px, py = (qx * c - qy * s) * sc, (qx * s + qy * c) * sc
    if abs(px) > half or abs(py) > half then return end
    n = n + 1
    local d = Dot(m, n)
    d:SetSize(size, size)
    d:SetVertexColor(col[1], col[2], col[3])
    d:ClearAllPoints()
    d:SetPoint("CENTER", m.f, "CENTER", px, py)
    d:Show()
  end
  for i = 1, #W3.wilds do
    local w = W3.wilds[i]
    Put2(w.x, w.y, w.mon.shiny and COL.chest or { 0.92, 0.96, 0.92 }, w.mon.shiny and 8 or 4)
  end
  for i = 1, #W3.npcs do
    local q = W3.npcs[i]
    local col = COL[q.kind]
    if col then Put2(q.x, q.y, col, 8) end
  end
  for i = n + 1, #m.dots do m.dots[i]:Hide() end
  local h = W3.yaw - W3.camYaw
  m.nose:ClearAllPoints()
  m.nose:SetPoint("CENTER", m.f, "CENTER", sin(h) * 7, cos(h) * 7)
end
