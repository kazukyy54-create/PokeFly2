-- World/Surf.lua : le premier Pokemon de l'equipe, s'il connait Surf, porte le dresseur sur l'eau.
-- Au bord de l'eau, touche E : le Pokemon plonge, le dresseur prend son elan, s'agrippe, se hisse et s'assoit.
-- Sa place vient de Data/Surf.lua (silhouette de chaque espece) et de la taille du Pokemon ; il suit ensuite
-- chaque balancement. On descend en avancant vers la terre, ou avec E.
local _, ns = ...
local sin, cos, atan2, sqrt, pi, exp, abs, max, min, floor, random =
  math.sin, math.cos, math.atan2, math.sqrt, math.pi, math.exp, math.abs, math.max, math.min, math.floor, math.random

local SURF = 57                    -- numero de l'attaque Surf
local S = { on = false, VITESSE = 1.45 }
ns.Surf = S

-- Dresseur assis : hauteur de l'assise au-dessus de ses pieds, dans une image de 30 unites
local ASSIS, HERO = 7.6, 30
local MAXEAU = 4                   -- Pokemon sauvages sur l'eau autour de toi

local function W3() return ns.World3D end
local function Lisse(k) k = max(0, min(1, k)) return k * k * (3 - 2 * k) end
local function Son(n)
  if PlaySoundFile and ns.Audio.Enabled() then pcall(PlaySoundFile, ns.Types.SOUND_DIR .. n .. ".ogg", "SFX") end
end
local function Nom(m) return ns.Roster[m.sp] and ns.Roster[m.sp].name or "Pokémon" end

function S.Connait(m)
  for _, id in ipairs(m and m.moves or {}) do if id == SURF then return true end end
  return false
end

-- Le Pokemon qui peut te porter (toujours le premier de l'equipe), ou nil et la raison
function S.Monture()
  local M = ns.Mon
  if not M.P or not M.HasStarter() then return nil, "Choisis d'abord ton premier Pokémon." end
  local L = M.TeamMons()
  local m = L[1]
  if not m then return nil, "Ton équipe est vide." end
  if S.Connait(m) then return m end
  for i = 2, #L do
    if S.Connait(L[i]) then return nil, Nom(L[i]) .. " connaît Surf : place ce Pokémon en premier dans ton équipe pour partir sur l'eau." end
  end
  return nil, "Il te faut un Pokémon qui connaît Surf, en premier dans ton équipe. La CS03 Surf se vend à la boutique."
end

-- ===================== le bord de l'eau =====================
-- Assez d'eau devant soi ? Renvoie la direction et le point de mise a l'eau
function S.Rive()
  local w = W3()
  local e, W = w.e, w.worldDef
  if S.on or not e or not W or W.interieur then return nil end
  for _, off in ipairs({ 0, 0.45, -0.45, 0.85, -0.85 }) do
    local a = w.yaw + off
    local sx, cy = sin(a), cos(a)
    for d = 8, 20, 4 do
      if e:Terrain(w.x + sx * d, w.y + cy * d) == 0 then
        local px, py = w.x + sx * (d + 13), w.y + cy * (d + 13)
        if S.Libre(px, py) and e:Terrain(w.x + sx * (d + 6), w.y + cy * (d + 6)) == 0 then return a, px, py end
        break
      end
    end
  end
end

function S.Libre(x, y)
  local e = W3().e
  return e:Terrain(x, y) == 0 and not e:CheckCollision(x, y, 5) and not S.Large(x, y)
end

-- Autour des villes, la mer s'arrete avant le bord de la carte
function S.Large(x, y)
  local w = W3()
  if not w.worldDef.ville then return false end
  local c = w.e.MAP / 2
  return abs(x - c) > 716 or abs(y - c) > 716
end

-- Texte de la boite d'action, quand il n'y a rien d'autre a faire
function S.Invite()
  if S.anim then return nil end
  if S.on then return S.Terre(W3().yaw) and "Descendre sur la rive" or nil end
  if not S.Rive() then return nil end
  local m = S.Monture()
  return m and ("Surfer sur le dos de " .. Nom(m)) or "Regarder l'eau"
end

-- Touche E sans personne a cote
function S.Action()
  if S.anim then return true end
  if S.on then
    local a, x, y = S.Terre(W3().yaw)
    if a then S.Descendre(x, y) return true end
    return false
  end
  local a, x, y = S.Rive()
  if not a then return false end
  local m, why = S.Monture()
  if not m then ns.App.Dialogue("Au bord de l'eau", { "L'eau est claire et profonde...", why }) return true end
  S.Monter(m, a, x, y)
  return true
end

-- ===================== le Pokemon dans l'eau =====================
-- Enfonce une image dans l'eau : le bas est coupe juste a la surface, meme quand elle se balance
function S.Flotter(o, fond, vague)
  local h = o.h * (o.squash or 1)
  o.alt = vague - fond
  o.cut = max(0, min(0.7, o.foot + (fond - vague) / h))
  local tc = o.tc
  if not tc then tc = { 0, 1, 0, 1 } o.tc = tc end
  tc[4] = 1 - o.cut
  o.labelAlt = 0
  -- Ecume devant, et la partie immergee qu'on devine sous la surface
  local e = W3().e
  local q = o.eau
  if not q then
    q = {
      ecume = e:AddSprite({ tex = "ecume_0", w = 10, h = 4, x = o.x, y = o.y, foot = 0.42, shadow = false, unlit = true, bias = -7 }),
      fond = e:AddSprite({ tex = o.tex, w = 10, h = 4, x = o.x, y = o.y, foot = 1, shadow = false, unlit = true, r = 0.30, g = 0.62, b = 0.74, a = 0.30, bias = 7, tc = { 0, 1, 1, 1 } }),
    }
    o.eau = q
  end
  local c, f = q.ecume, q.fond
  local larg = o.w * (o.wide or 1)
  c.x, c.y, c.w, c.h = o.x, o.y, larg * 0.80, larg * 0.80 * 0.36
  c.tex = floor((e.now or 0) * 2.5 + o.x * 0.1) % 2 == 0 and "ecume_0" or "ecume_1"
  local lum = 0.45 + 0.55 * (1 - (e.night or 0))
  c.r, c.g, c.b, c.a = lum, lum, min(1, lum + 0.08), (o.a or 1) * 0.92
  f.tex, f.x, f.y, f.w, f.h, f.mirror = o.poseTex or o.tex, o.x, o.y, larg, max(0.5, h * o.cut), o.mirror
  f.tc[3] = 1 - o.cut
  f.r, f.g, f.b, f.a = 0.30 * lum, 0.62 * lum, 0.74 * lum, (o.a or 1) * 0.30
end

-- A appeler avant de retirer une image qui flotte
function S.Secher(o)
  if not o or not o.eau then return end
  local e = W3().e
  e:Remove(o.eau.ecume)
  e:Remove(o.eau.fond)
  o.eau = nil
end

local function Vague(t, ph) return 0.75 * sin(t * 2.1 + ph) + 0.35 * sin(t * 3.4 + ph * 2) end

-- Image de la monture : sa taille reelle, agrandie juste assez pour porter quelqu'un
local function CreerMonture(m, x, y, yaw)
  local w = W3()
  local e = w.e
  local taille = ns.Types.PokeSpriteSpec(m.sp).s
  local o = w.CreatePokeSprite(e, m.sp, x, y, { shiny = m.shiny, facing = yaw, noViews = true, scale = max(33, min(60, 14 + taille * 0.95)), name = Nom(m), kindTag = "partner" })
  o.tex = string.format("Poke3D\\p%03d", m.sp)
  ns.PokeAnim.Attach(o, { alt = 0, fade = 0.12 })
  o.loco.gait, o.loco.baseAlt = "swim", 0
  o.partGrass, o.blob, o.contact = false, true, 0.50
  local a = ns.ASSISE[m.sp] or { 0.5, 0.4 }
  return { o = o, mon = m, sp0 = m.sp, u = a[1], v = a[2], dos = a[3] == 1, plein = o.w, fond = o.h * min(0.20, 0.34 * (1 - o.foot - a[2])), ph = random() * 6 }
end

-- Ou se trouve l'assise, en ce moment : decalage a l'ecran, hauteur au-dessus de l'eau
local function Assise(M)
  local o = M.o
  local h = o.h * (o.squash or 1)
  local du = (M.u - 0.5) * (o.mirror and -1 or 1)
  local haut = 1 - o.foot - M.v
  return du * o.w * (o.wide or 1) + (o.lean or 0) * h * (1 - M.v / max(0.3, 1 - (o.cut or 0))), o.alt + haut * h
end

-- Pose le dresseur par rapport a un point : decalage vers la droite de l'ecran et hauteur
local function Poser(x, y, dx, alt, devant)
  local w = W3()
  local h, yaw = w.hero, w.camYaw
  h.x, h.y = (x + cos(yaw) * dx) % w.e.MAP, (y - sin(yaw) * dx) % w.e.MAP
  h.alt = alt
  h.bias = devant and -5 or 5
end

local function Eclabousse(x, y, n, f)
  local e = W3().e
  for _ = 1, n do
    local a = random() * 2 * pi
    e:EmitPooled("point", x + sin(a) * 5, y + cos(a) * 5, 1, sin(a) * 26 * f, cos(a) * 26 * f, 30 + random() * 40 * f, 2.6, 0.7, 0.80, 0.95, 1, 0.95, true, 0, 150)
  end
  for i = 1, 2 do e:EmitDecalPooled("onde", x, y, 14 * i, 14 * i, 2.6, 0.9, 0.88, 0.98, 1, 0.75, true) end
end

-- ===================== monter =====================
function S.Monter(m, yaw, x, y)
  local w = W3()
  S.Finir()
  S.on = true
  S.bord = { x = w.x, y = w.y, yaw = w.yaw }
  local p = w.partner
  local px, py = p and p.x or w.x, p and p.y or w.y
  if p then
    if p._light then w.e:RemoveLight(p._light) end
    w.e:Remove(p)
    w.partner = nil
  end
  w.yaw, w.speed, w.keys = yaw % (2 * pi), 0, {}
  w.velX, w.velY = 0, 0
  S.m = CreerMonture(m, px, py, yaw)
  S.om = { yaw = w.yaw, om = 0 }
  S.anim = { k = "monte", t = 0, x0 = w.x, y0 = w.y, px = px, py = py, x1 = x, y1 = y }
  ns.App.promptBox:Hide()
end

local PLONGE, ELAN, SAUT, HISSE, FIN = 0.55, 0.72, 1.02, 1.42, 1.72
local function AnimMonter(dt)
  local w, A, M = W3(), S.anim, S.m
  local e, h, o = w.e, w.hero, M.o
  A.t = A.t + dt
  local t = A.t
  -- 1. le Pokemon bondit dans l'eau et grandit un peu
  if t < PLONGE then
    local k = t / PLONGE
    local q = Lisse(k)
    o.x, o.y = (A.px + e:Wrap(A.x1 - A.px) * q) % e.MAP, (A.py + e:Wrap(A.y1 - A.py) * q) % e.MAP
    local z = M.plein * (0.78 + 0.22 * q)
    o.w, o.h = z, z
    ns.PokeAnim.Step(e, o, dt, w.yaw, 0)
    o.alt, o.cut = 15 * 4 * k * (1 - k), nil
    if o.tc then o.tc[4] = 1 end
  else
    if not A.plouf then
      A.plouf, M.choc = true, 5
      o.x, o.y, o.w, o.h = A.x1 % e.MAP, A.y1 % e.MAP, M.plein, M.plein
      Eclabousse(o.x, o.y, 14, 1)
      Son("plouf")
    end
    S.Nager(dt, 0)
  end
  -- 2. le dresseur flechit, saute, s'agrippe au flanc, passe la jambe et s'assoit
  h.heading = w.yaw
  if t < PLONGE - 0.10 then
    h.tex = "lumo_0"
    Poser(A.x0, A.y0, 0, 0, true)
  elseif t < ELAN then
    h.tex = "monte_0"
    h.squash = 1 - 0.06 * Lisse((t - PLONGE + 0.10) / (ELAN - PLONGE + 0.10))
    Poser(A.x0, A.y0, 0, 0, true)
  else
    local dx, alt = Assise(M)
    alt = alt - ASSIS
    local bas = max(0.5, alt * 0.35)              -- prise : a mi-hauteur du flanc
    local cote = dx + (M.dos and 0 or (o.mirror and -1 or 1) * 1.5)
    if t < SAUT then
      local k = (t - ELAN) / (SAUT - ELAN)
      local q = Lisse(k)
      h.squash, h.tex = 1, k < 0.35 and "monte_0" or "monte_1"
      local x = A.x0 + e:Wrap(o.x - A.x0) * q
      local y = A.y0 + e:Wrap(o.y - A.y0) * q
      Poser(x, y, cote * q, bas * q + 9 * 4 * k * (1 - k), true)
      w.x, w.y = x % e.MAP, y % e.MAP
    elseif t < HISSE then
      if not A.prise then A.prise, M.choc = true, 3 Son("choc_doux") end
      local k = (t - SAUT) / (HISSE - SAUT)
      h.tex = k < 0.40 and "monte_1" or "monte_2"
      local q = Lisse((k - 0.22) / 0.78)
      Poser(o.x, o.y, cote + (dx - cote) * q, bas + (alt + 1.6 - bas) * q, true)
      w.x, w.y = o.x, o.y
    else
      if not A.assis then A.assis, M.choc = true, 4 Eclabousse(o.x, o.y, 6, 0.6) end
      local k = min(1, (t - HISSE) / (FIN - HISSE))
      h.tex = "monte_3"
      h.squash = 1 - 0.10 * sin(pi * k) * (1 - k * 0.4)
      Poser(o.x, o.y, dx, alt + 1.6 * (1 - Lisse(k * 1.6)), not M.dos)
      w.x, w.y = o.x, o.y
    end
  end
  if t >= FIN then
    S.anim, h.squash = nil, 1
    w.x, w.y = o.x, o.y
    ns.Audio.Play("surf")
    if not S.dit then S.dit = true ns.App.Toast("En route ! Avance vers la terre pour descendre de " .. Nom(M.mon) .. ".", 4) end
  end
end

-- ===================== descendre =====================
-- Terre ferme dans cette direction : renvoie la direction et l'endroit ou poser le pied
function S.Terre(yaw)
  local w = W3()
  local e = w.e
  for _, off in ipairs({ 0, 0.4, -0.4, 0.8, -0.8 }) do
    local a = yaw + off
    for d = 8, 34, 3 do
      local x, y = w.x + sin(a) * d, w.y + cos(a) * d
      local t = e:Terrain(x, y)
      if t == 4 then break end
      if t ~= 0 then
        if not e:CheckCollision(x, y, 6, true) then return a, x % e.MAP, y % e.MAP end
        if d > 28 then break end
      end
    end
  end
end

function S.Descendre(x, y)
  local w = W3()
  w.speed, w.keys, w.velX, w.velY = 0, {}, 0, 0
  w.yaw = atan2(w.e:Wrap(x - w.x), w.e:Wrap(y - w.y)) % (2 * pi)
  S.pousse = 0
  S.anim = { k = "descend", t = 0, x0 = w.hero.x, y0 = w.hero.y, alt = w.hero.alt, x1 = x, y1 = y }
  ns.App.promptBox:Hide()
end

local function AnimDescendre(dt)
  local w, A, M = W3(), S.anim, S.m
  local e, h = w.e, w.hero
  A.t = A.t + dt
  S.Nager(dt, 0)
  h.heading = w.yaw
  h.bias = -5
  if A.t < 0.16 then
    h.tex = "monte_2"
    h.x, h.y, h.alt = A.x0, A.y0, A.alt + 2 * Lisse(A.t / 0.16)
  elseif A.t < 0.52 then
    if not A.saut then A.saut, M.choc = true, 5 Eclabousse(M.o.x, M.o.y, 6, 0.6) end
    local k = (A.t - 0.16) / 0.36
    local q = Lisse(k)
    h.tex = k < 0.7 and "monte_1" or "monte_0"
    h.x, h.y = (A.x0 + e:Wrap(A.x1 - A.x0) * q) % e.MAP, (A.y0 + e:Wrap(A.y1 - A.y0) * q) % e.MAP
    h.alt = (A.alt + 2) * (1 - k) + 8 * 4 * k * (1 - k)
    w.x, w.y = h.x, h.y
  elseif A.t < 0.70 then
    if not A.sol then
      A.sol = true
      Son("choc_doux")
      for _ = 1, 4 do e:EmitPooled("fumee", A.x1, A.y1, 1.5, (random() - 0.5) * 26, (random() - 0.5) * 20, 8, 6, 0.45, 0.94, 0.88, 0.70, 0.5, false) end
    end
    h.tex, h.alt, h.x, h.y = "monte_0", 0, A.x1, A.y1
    h.squash = 1 - 0.10 * sin(pi * (A.t - 0.52) / 0.18)
    w.x, w.y = A.x1, A.y1
  else
    local x, y = A.x1, A.y1
    local ox, oy = M.o.x, M.o.y
    S.Finir()
    w.x, w.y = x, y
    w.RefreshPartner()
    if w.partner then                           -- il sort de l'eau et te rejoint en s'ebrouant
      w.partner.x, w.partner.y = ox, oy
      w.partner.mover = nil
      ns.PokeAnim.Emote(w.partner, "happy")
    end
    ns.App.Theme()
  end
end

-- Remet le dresseur a pied, sans rien attendre
function S.Finir()
  local w = W3()
  if S.m and w.e then
    S.Secher(S.m.o)
    if S.m.o._light then w.e:RemoveLight(S.m.o._light) end
    w.e:Remove(S.m.o)
  end
  local h = w.hero
  if h then h.alt, h.bias, h.squash, h.shadow, h.tex = 0, nil, 1, true, "lumo_0" end
  S.on, S.anim, S.m, S.pousse, S.bord = false, nil, nil, 0, nil
end

-- Nouveau monde : tout est deja efface par le moteur
function S.Reset() S.on, S.anim, S.m, S.pousse, S.bord, S.te = false, nil, nil, 0, nil, 0 end

-- ===================== a chaque image =====================
-- La monture : nage, vagues, gite dans les virages, enfoncement a la montee
function S.Nager(dt, v)
  local w, M = W3(), S.m
  local e, o = w.e, M.o
  M.t = (M.t or 0) + dt
  M.dy, M.vy = M.dy or 0, M.vy or 0
  if M.choc then M.vy, M.choc = M.vy - M.choc * 5, nil end
  local n = max(1, math.ceil(dt * 50))
  for _ = 1, n do
    M.vy = M.vy + (-M.dy * 90 - M.vy * 7) * dt / n
    M.dy = M.dy + M.vy * dt / n
  end
  local om = S.om
  om.yaw = (om.yaw + e:Turn(w.yaw, om.yaw) * (1 - exp(-9 * dt))) % (2 * pi)
  o.loco.idleCd, o.loco.idleKind = 9, nil       -- pas de petits sauts avec quelqu'un sur le dos
  ns.PokeAnim.Step(e, o, dt, om.yaw, v, { turnRate = e:Turn(w.yaw, om.yaw) * 4 })
  S.Flotter(o, M.fond, Vague(M.t, M.ph) + max(-M.fond * 0.8, min(4, M.dy)) + min(1.6, v * 0.014))
end

-- Le cap montre a l'ecran : jamais tout droit de dos ou de face, car la monture est dessinee de trois quarts
local function Cap()
  local w, M = W3(), S.m
  local rel = w.e:Turn(S.om.yaw, w.camYaw)
  local cote = M.o.loco.side or 1
  if abs(sin(rel)) < 0.40 then rel = cos(rel) > 0 and 0.79 * cote or (pi - 0.79) * cote end
  return w.camYaw + rel
end

local function Sillage(dt, v)
  local w, o = W3(), S.m.o
  local e = w.e
  S.ts = (S.ts or 0) - dt
  if S.ts > 0 then return end
  local sx, cy = sin(S.om.yaw), cos(S.om.yaw)
  if v > 14 then
    S.ts = 0.13
    e:EmitDecalPooled("onde", o.x - sx * o.w * 0.30, o.y - cy * o.w * 0.30, 12, 10, 1.9, 0.95, 0.92, 0.99, 1, 0.50, true)
    for s = -1, 1, 2 do
      e:EmitPooled("point", o.x + cy * s * o.w * 0.28 + sx * 4, o.y - sx * s * o.w * 0.28 + cy * 4, 0.6, cy * s * 14 - sx * v * 0.2, -sx * s * 14 - cy * v * 0.2, 16 + random() * 12, 2, 0.5, 0.86, 0.97, 1, 0.85, true, 0, 90)
    end
  else
    S.ts = 1.3
    e:EmitDecalPooled("onde", o.x, o.y, o.w * 0.7, o.w * 0.5, 1.5, 1.4, 0.90, 0.98, 1, 0.32, true)
  end
end

function S.Update(dt)
  local w = W3()
  S.Faune(dt)
  if not S.on or not S.m or dt <= 0 then return end
  w.hero.shadow = false
  if S.anim then
    if S.anim.k == "monte" then AnimMonter(dt) else AnimDescendre(dt) end
    return
  end
  local M, h = S.m, w.hero
  local o = M.o
  o.x, o.y = h.x, h.y
  local v = sqrt((w.velX or 0) ^ 2 + (w.velY or 0) ^ 2)
  S.Nager(dt, v)
  local dx, alt = Assise(M)
  S.vite = v > (S.vite and 70 or 82)
  h.tex = S.vite and "monte_4" or "monte_3"
  h.heading = Cap()
  Poser(o.x, o.y, dx, alt - ASSIS + 0.2, not M.dos)
  Sillage(dt, v)
  -- Pousser vers la rive : on descend
  if (S.pousse or 0) > 0.14 then
    S.pousse = 0
    local a, x, y = S.Terre(w.yaw)
    if a then S.Descendre(x, y) end
  end
end

-- Choc contre la rive, appele par World/Collisions.lua
function S.Choc(dt) S.pousse = (S.pousse or 0) + dt * 2 end
function S.Calme(dt) S.pousse = max(0, (S.pousse or 0) - dt) end

-- Equipe modifiee en pleine mer : un autre Pokemon qui connait Surf prend le relais, sinon la monture reste
function S.Rafraichir()
  if not S.on or not S.m then return false end
  local w = W3()
  if w.partner then
    if w.partner._light then w.e:RemoveLight(w.partner._light) end
    w.e:Remove(w.partner)
    w.partner = nil
  end
  local m = S.Monture()
  if m and (m ~= S.m.mon or m.sp ~= S.m.sp0) and not S.anim then
    local o = S.m.o
    S.Secher(o)
    local n = CreerMonture(m, o.x, o.y, w.yaw)
    if o._light then w.e:RemoveLight(o._light) end
    w.e:Remove(o)
    S.m = n
    Eclabousse(o.x, o.y, 8, 0.8)
  end
  S.m.sp0 = S.m.mon.sp
  w.partnerMon = S.m.mon
  return true
end

-- ===================== Pokemon sauvages sur l'eau =====================
local EAU = {
  { 72, 1, 4 }, { 129, 1, 5 }, { 60, 1, 3 }, { 118, 1, 3 }, { 116, 8, 2 }, { 120, 10, 2 }, { 90, 8, 1 }, { 170, 12, 2 }, { 318, 10, 2 }, { 278, 3, 3 }, { 183, 5, 2 }, { 270, 3, 1 },
  { 320, 14, 2 }, { 339, 8, 2 }, { 363, 14, 1 }, { 86, 16, 1 }, { 211, 14, 1 }, { 223, 12, 1 }, { 222, 14, 1 }, { 370, 15, 1 }, { 73, 30, 2 }, { 119, 33, 2 }, { 130, 30, 1 }, { 171, 27, 1 }, { 226, 25, 1 },
  { 319, 30, 1 }, { 340, 30, 1 }, { 279, 25, 2 }, { 117, 32, 1 }, { 121, 34, 1 }, { 367, 34, 1 }, { 368, 34, 1 }, { 369, 35, 1 }, { 131, 32, 1 }, { 321, 42, 1 },
}
function S.Tirer(lvl)
  local tot = 0
  for _, q in ipairs(EAU) do if lvl >= q[2] then tot = tot + q[3] end end
  local r = random() * tot
  for _, q in ipairs(EAU) do if lvl >= q[2] then r = r - q[3] if r <= 0 then return q[1] end end end
  return 129
end

function S.Faune(dt)
  local w = W3()
  local n = 0
  for i = #w.wilds, 1, -1 do
    local q = w.wilds[i]
    if q.eau then
      local dx, dy = w.e:Wrap(q.x - w.x), w.e:Wrap(q.y - w.y)
      if dx * dx + dy * dy > 420 * 420 then w.RemoveWild(q) else n = n + 1 end
    end
  end
  if not S.on or S.anim then return end
  S.te = (S.te or 0) - dt
  if S.te > 0 or n >= MAXEAU then return end
  S.te = 1.6
  for _ = 1, 14 do
    local a, d = random() * 2 * pi, 110 + random() * 190
    local x, y = (w.x + sin(a) * d) % w.e.MAP, (w.y + cos(a) * d) % w.e.MAP
    local ok = S.Libre(x, y)
    for k = 0, 3 do if ok and not S.Libre(x + sin(k * pi / 2) * 18, y + cos(k * pi / 2) * 18) then ok = false end end
    if ok then w.SpawnOneWild(nil, { x = x, y = y }) return end
  end
end
