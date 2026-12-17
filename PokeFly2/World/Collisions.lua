-- World/Collisions.lua : corps mobiles, camera qui n'entre plus dans les murs, et effets d'impact.
-- Les formes (cercles, boites orientees) et la glissade contre les obstacles sont dans Engine/Moteur.lua.
local _, ns = ...
local sin, cos, atan2, sqrt, pi, exp, abs, max, min, random =
  math.sin, math.cos, math.atan2, math.sqrt, math.pi, math.exp, math.abs, math.max, math.min, math.random

local K = { wob = {}, seen = {}, t = 0, bush = 1, camK = 1 }
ns.Chocs = K
local HERO_R, NPC_R = 5, 6

function K.Reset()
  K.wob, K.seen, K.bush, K.camK, K.camOff, K.camSide = {}, {}, 1, 1, 0, 0
end

local function Son(name)
  if K.t < (K.sonT or 0) or not PlaySoundFile or not ns.Audio.Enabled() then return end
  K.sonT = K.t + 0.12
  pcall(PlaySoundFile, ns.Types.SOUND_DIR .. "choc_" .. name .. ".ogg", "SFX")
end

local SONS = { arbre = "bois", souche = "bois", panneau = "bois", banc = "bois", cristal = "cristal", eau = "eau", corps = "doux" }

-- Fait trembler une image (arbre, panneau, PNJ) autour de son pied
function K.Shake(sp, amp)
  if not sp or sp.kind ~= "sprite" then return end
  for _, w in ipairs(K.wob) do
    if w.sp == sp then w.t, w.amp = 0, max(amp, w.amp * exp(-4 * w.t)) return end
  end
  K.wob[#K.wob + 1] = { sp = sp, t = 0, amp = amp }
end

-- Les particules partent le long de l'obstacle (et un peu derriere), jamais vers le dresseur :
-- rien ne doit passer devant lui et le faire clignoter
local TX, TY, BX, BY = 1, 0, 0, 0
local function Angle()
  local s = random() < 0.5 and -1 or 1
  local k = random() * 0.9
  return atan2(TX * s + BX * k, TY * s + BY * k)
end

local function Poussiere(e, x, y, n, f, r, g, b)
  for _ = 1, n do
    local a = Angle()
    e:EmitPooled("fumee", x, y, 2 + random() * 4, sin(a) * 16 * f, cos(a) * 16 * f, 8, 7 + random() * 4, 0.6, r or 0.84, g or 0.78, b or 0.66, 0.5, false, 1.6)
  end
end

local function Eclats(e, x, y, alt, n, f, tex, size, r, g, b, nx, ny)
  for _ = 1, n do
    local a = Angle()
    e:EmitPooled(tex, x, y, alt + random() * 6, sin(a) * 34 * f, cos(a) * 34 * f, 34 + random() * 36, size * (0.7 + random() * 0.6), 0.7,
      r, g, b, 1, false, 0, 170, nil, nil, random() * 6, 6, nil, nil, nil, 0.35)
  end
end

-- Un impact au point (x, y), de normale (nx, ny), force f entre 0 et 1.5
function K.Impact(...)
  local e = ns.World3D.e
  e.shy = true -- ces particules s'effacent devant le dresseur
  K.Effets(...)
  e.shy = nil
end

function K.Effets(tag, sp, x, y, nx, ny, f)
  local e = ns.World3D.e
  local snow = ns.World3D.worldId == "neige"
  local n = e.q >= 3 and 1 or 0.5
  TX, TY, BX, BY = ny, -nx, -nx, -ny
  if nx == 0 and ny == 0 then TX = 1 end
  if tag == "arbre" then
    K.Shake(sp, 0.05 + 0.05 * f)
    local top = (sp and sp.h or 90) * 0.62
    local tex = sp and sp.tex or ""
    local cx, cy = sp and sp.x or x, sp and sp.y or y
    for _ = 1, (6 + 12 * f) * n do
      local a, d = random() * 2 * pi, random() * top * 0.42
      local px, py, alt = cx + sin(a) * d, cy + cos(a) * d, top * (0.75 + random() * 0.6)
      if snow then
        e:EmitPooled("fumee", px, py, alt, 0, 0, -18, 5 + random() * 5, 1.5, 1, 1, 1, 0.75, false, 0.5, 26)
      elseif tex == "cerisier" then
        e:EmitPooled("petale", px, py, alt, 0, 0, -10, 4.5, 2.6, 1, 0.80, 0.90, 1, false, 0, 5, 22, nil, random() * 6, 3)
      else
        local v = 0.75 + random() * 0.35
        e:EmitPooled("feuille", px, py, alt, 0, 0, -12, 5.5, 2.4, (tex == "bouleau" and 1.1 or 0.55) * v, 0.95 * v, 0.40 * v, 1, false, 0, 6, 24, nil, random() * 6, 3)
      end
    end
    Poussiere(e, x, y, 3 * n, f)
    Son("bois")
  elseif tag == "souche" or tag == "panneau" or tag == "banc" then
    K.Shake(sp, 0.05 * f)
    Eclats(e, x, y, 6, (3 + 5 * f) * n, f, "point", 2.2, 0.62, 0.44, 0.27, nx, ny)
    Poussiere(e, x, y, 2 * n, f)
    Son("bois")
  elseif tag == "cristal" then
    for _ = 1, (5 + 8 * f) * n do
      local a = Angle()
      e:EmitPooled("etincelle", x, y, 6 + random() * 14, sin(a) * 34, cos(a) * 34, 20 + random() * 24, 7, 0.6, 0.5, 0.95, 1, 1, true, 0.2, 40, nil, nil, random() * 6)
    end
    e:EmitDecalPooled("anneau", x, y, 12, 12, 3, 0.5, 0.4, 0.9, 1, 0.8, true)
    Son("cristal")
  elseif tag == "eau" then
    for _ = 1, (5 + 9 * f) * n do
      local a = Angle()
      e:EmitPooled("point", x, y, 1, sin(a) * 22 * f, cos(a) * 22 * f, 40 + random() * 34, 2.4, 0.65, 0.75, 0.93, 1, 0.9, true, 0, 150)
    end
    e:EmitDecalPooled("onde", x, y, 12, 12, 2.6, 0.8, 0.85, 0.97, 1, 0.7, true)
    Son("eau")
    return
  elseif tag == "buisson" then
    K.Shake(sp, 0.09)
    for _ = 1, 5 * n do
      e:EmitPooled(snow and "fumee" or "feuille", x + (random() - 0.5) * 18, y + (random() - 0.5) * 18, 6 + random() * 12, (random() - 0.5) * 30, (random() - 0.5) * 30, 22, 4.5, 1.1,
        snow and 1 or 0.5, snow and 1 or 0.9, snow and 1 or 0.4, 1, false, 0, 40, 14, nil, random() * 6, 4)
    end
    Son("feuilles")
    return
  elseif tag == "corps" then
    Poussiere(e, x, y, 3 * n, f)
    Son("doux")
    return
  elseif tag == "lisiere" then
    Poussiere(e, x, y, 3 * n, f)
    Son("feuilles")
  else -- pierre : maisons, rochers, fontaine, puits, portail
    Eclats(e, x, y, 8, (3 + 6 * f) * n, f, "point", 2.4, 0.66, 0.65, 0.62, nx, ny)
    Poussiere(e, x, y, 3 * n, f, 0.8, 0.79, 0.77)
    Son("pierre")
  end
end

-- Deplacement du dresseur : glissade, puis effets si le choc est nouveau. Son image n'est jamais touchee.
function K.MoveHero(dt)
  local W3, e = ns.World3D, ns.World3D.e
  local v = W3.speed * K.bush
  local vx, vy = sin(W3.yaw) * v, cos(W3.yaw) * v
  W3.velX, W3.velY = 0, 0
  if dt <= 0 then return end
  if abs(vx) + abs(vy) < 0.5 then return end
  local rx, ry, hit, col, nx, ny = e:ResolveMove(W3.x, W3.y, W3.x + vx * dt, W3.y + vy * dt, HERO_R, true)
  W3.velX, W3.velY = e:Wrap(rx - W3.x) / dt, e:Wrap(ry - W3.y) / dt
  W3.x, W3.y = rx, ry
  if ns.Surf.on then
    if hit and not col then ns.Surf.Choc(dt) return end -- la rive : on va descendre
    ns.Surf.Calme(dt)
    if ns.Surf.Large(rx, ry) then
      local c = e.MAP / 2
      W3.x, W3.y = max(c - 715, min(c + 715, rx)), max(c - 715, min(c + 715, ry))
      if K.t - (K.large or -9) > 6 then K.large = K.t ns.App.Toast("Le courant est trop fort pour aller plus loin.", 2.6) end
    end
  end
  if not hit or not nx then return end
  local into = -(vx * nx + vy * ny) -- vitesse perdue dans l'obstacle
  if into < 30 then return end
  local id = col or "eau"
  local fresh = K.t - (K.seen[id] or -9) > 0.9
  K.seen[id] = K.t
  local tag = col and (col.tag or "pierre")
  if not col then tag = e:Terrain(W3.x - nx * 14, W3.y - ny * 14) == 0 and "eau" or "lisiere" end
  if fresh then K.HeroHit(tag, col and col.sp, nx, ny, into) end
end

function K.HeroHit(tag, sp, nx, ny, into)
  local W3 = ns.World3D
  local f = min(1.4, into / 70)
  -- Obstacle entre la camera et lui (marche arriere) : l'objet tremble, sans particules devant le dresseur
  local e = W3.e
  if nx * sin(e.cam.yaw) + ny * cos(e.cam.yaw) > 0.35 then
    if sp and tag ~= "corps" then K.Shake(sp, 0.05) end
    Son(SONS[tag] or "pierre")
  else
    K.Impact(tag, sp, W3.x - nx * (HERO_R + 3), W3.y - ny * (HERO_R + 3), nx, ny, f)
  end
end


-- Ecarte deux corps ; renvoie la normale (du second vers le premier) et l'enfoncement
local function Overlap(e, ax, ay, bx, by, r)
  local dx, dy = e:Wrap(ax - bx), e:Wrap(ay - by)
  local d2 = dx * dx + dy * dy
  if d2 >= r * r then return nil end
  local d = sqrt(d2)
  if d < 0.01 then return 0, 1, r end
  return dx / d, dy / d, r - d
end

local function WildR(w)
  local s = w.sprite
  if not s or (s.alt or 0) > 13 then return nil end -- les volants passent au-dessus
  return max(4, min(9, s.w * 0.17))
end

function K.PushWild(w, nx, ny, d)
  local e = ns.World3D.e
  local nage = e.nage
  e.nage = w.eau or nil
  w.x, w.y = e:ResolveMove(w.x, w.y, w.x + nx * d, w.y + ny * d, 5, true)
  e.nage = nage
end

function K.Bodies(dt)
  local W3, e = ns.World3D, ns.World3D.e
  local run = sqrt(W3.velX * W3.velX + W3.velY * W3.velY)
  -- PNJ : solides, ils vacillent et se tournent vers toi
  for _, n in ipairs(W3.npcs) do
    local s = n.sprite
    if s and s.hero and not s.is3D and n.kind ~= "recolte" then
      local nx, ny, d = Overlap(e, W3.x, W3.y, s.x, s.y, HERO_R + NPC_R)
      if nx then
        W3.x, W3.y = e:ResolveMove(W3.x, W3.y, W3.x + nx * d, W3.y + ny * d, HERO_R, true)
        local into = -(W3.velX * nx + W3.velY * ny)
        if into > 30 and K.t - (K.seen[s] or -9) > 0.9 then
          K.HeroHit("corps", s, nx, ny, into)
          K.Shake(s, 0.07)
          s.heading = atan2(nx, ny)
        end
        if into > 30 then K.seen[s] = K.t end
      end
    end
  end
  for _, q in ipairs(W3.pets) do
    local s = q.sprite
    local nx, ny, d = Overlap(e, W3.x, W3.y, s.x, s.y, HERO_R + 5)
    if nx then W3.x, W3.y = e:ResolveMove(W3.x, W3.y, W3.x + nx * d, W3.y + ny * d, HERO_R, true) end
  end
  -- Sauvages : on les pousse, ils sursautent ; entre eux ils s'ecartent
  local L = W3.wilds
  for i = 1, #L do
    local w = L[i]
    local r = WildR(w)
    if r then
      local nx, ny, d = Overlap(e, w.x, w.y, W3.x, W3.y, r + HERO_R)
      if nx then
        K.PushWild(w, nx, ny, d * 0.7)
        W3.x, W3.y = e:ResolveMove(W3.x, W3.y, W3.x - nx * d * 0.3, W3.y - ny * d * 0.3, HERO_R, true)
        if run > 30 and K.t - (K.seen[w] or -9) > 1.2 then
          K.seen[w] = K.t
          K.Impact("corps", w.sprite, (w.x + W3.x) / 2, (w.y + W3.y) / 2, nx, ny, min(1.2, run / 70))
          w.sleep = nil
          w.kx, w.ky = nx * run * 0.9, ny * run * 0.9
          if w.temper ~= 3 then w.flee = max(w.flee or 0, 1.2) end
          e:FloatText(w.x, w.y, w.sprite.h * 0.9, "!", { r = 1, g = 0.85, b = 0.3, size = 20, life = 0.7, vh = 12 })
        end
      end
      for j = i + 1, #L do
        local o = L[j]
        local ro = WildR(o)
        if ro then
          local ox, oy, od = Overlap(e, w.x, w.y, o.x, o.y, r + ro)
          if ox then
            local k = min(od * 0.5, 40 * dt)
            K.PushWild(w, ox, oy, k)
            K.PushWild(o, -ox, -oy, k)
          end
        end
      end
      if w.kx then
        K.PushWild(w, 1, 0, w.kx * dt)
        K.PushWild(w, 0, 1, w.ky * dt)
        local q = exp(-7 * dt)
        w.kx, w.ky = w.kx * q, w.ky * q
        if abs(w.kx) + abs(w.ky) < 2 then w.kx, w.ky = nil, nil end
      end
    end
  end
  -- Buissons : on passe au travers, ralenti, et ils bruissent
  local b = e:SoftAt(W3.x, W3.y, HERO_R)
  K.bush = K.bush + ((b and 0.62 or 1) - K.bush) * min(1, dt * 10)
  if b and run > 12 and K.t - (K.seen[b] or -9) > 0.55 then
    K.seen[b] = K.t
    K.Impact("buisson", b.sp, W3.x + sin(e.cam.yaw) * 13, W3.y + cos(e.cam.yaw) * 13, 0, 0, 0.5)
  end
end

-- Un sauvage en fuite percute un obstacle
function K.WildHit(w, col, nx, ny)
  if not nx or w.v < 34 or K.t - (K.seen[w] or -9) < 1.2 then return end
  K.seen[w] = K.t
  local W3, e = ns.World3D, ns.World3D.e
  local dx, dy = e:Wrap(w.x - W3.x), e:Wrap(w.y - W3.y)
  if dx * dx + dy * dy < 260 * 260 then K.Impact(col and col.tag or (col and "pierre" or "eau"), col and col.sp, w.x - nx * 5, w.y - ny * 5, nx, ny, 0.5) end
end

-- Camera : part du recul libre derriere le dresseur (batiments seulement), de 0 a 1
local function Free(e, x, y, yaw, dist)
  for i = 2, 12 do
    local d = dist * i / 12
    if e:TallAt(x - sin(yaw) * d, y - cos(yaw) * d, 12) then return max(0, (i - 1.6) / 12) end
  end
  return 1
end
-- Un mur juste derriere : la camera se decale sur le cote plutot que d'entrer dedans
local SIDE = { 0.45, -0.45, 0.9, -0.9, 1.35, -1.35, 1.9, -1.9, 2.5, -2.5, pi }
function K.CameraFree(yaw, dist, dt)
  local W3, e = ns.World3D, ns.World3D.e
  local want, off = Free(e, W3.x, W3.y, yaw, dist), 0
  if want < 0.6 then
    -- garde d'abord le cote deja choisi, pour ne pas osciller
    local keep = K.camSide or 0
    local k = keep ~= 0 and Free(e, W3.x, W3.y, yaw + keep, dist) or 0
    if k >= 0.6 then want, off = k, keep
    else
      for i = 1, #SIDE do
        k = Free(e, W3.x, W3.y, yaw + SIDE[i], dist)
        if k > want then want, off = k, SIDE[i] end
        if k >= 0.6 then break end
      end
    end
  end
  K.camSide = off
  K.camOff = K.camOff or 0
  if not dt or dt <= 0 then K.camK, K.camOff = want, off
  else
    K.camOff = K.camOff + (off - K.camOff) * (1 - exp(-5 * dt))
    -- pendant le decalage, la limite est celle de l'angle reellement affiche
    local now = min(want, Free(e, W3.x, W3.y, yaw + K.camOff, dist))
    K.camK = K.camK + (now - K.camK) * (1 - exp(-(now < K.camK and 10 or 2.6) * dt))
  end
  return max(0.16, K.camK), K.camOff
end

-- Tremblement des objets percutes
function K.Update(dt)
  K.t = K.t + dt
  for i = #K.wob, 1, -1 do
    local w = K.wob[i]
    w.t = w.t + dt
    if w.t > 1.3 then
      w.sp.lean = nil
      table.remove(K.wob, i)
    else
      w.sp.lean = w.amp * sin(w.t * 21) * exp(-4 * w.t)
    end
  end
end
