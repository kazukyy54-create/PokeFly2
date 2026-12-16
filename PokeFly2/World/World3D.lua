-- World/World3D.lua : construction et simulation temps reel des 8 Mondes 3D ouverts de PokeFly 2.0
-- (MoteurFly 4.5 + Pokemon 3D sauvages en liberte + partenaire suiveur + villages, arenes, dresseurs, sanctuaires, coffres).
local _, ns = ...
local sin, cos, atan2, sqrt, pi, random, max, min, floor, abs, exp =
  math.sin, math.cos, math.atan2, math.sqrt, math.pi, math.random, math.max, math.min, math.floor, math.abs, math.exp
local PA = ns.PokeAnim

local W3 = {
  worldId = nil,
  worldDef = nil,
  wowZone = "",
  wowSub = "",
  x = 800, y = 735, yaw = 0, camYaw = 0, orbit = 0, pitch = -0.04,
  dist = 148, height = 44, speed = 0, step = 0, walk = 0,
  keys = {},
  wilds = {},
  pets = {},
  npcs = {},
  chests = {},
  campfires = {},
  smoke = {},
  solid = {},
  nearest = nil,
  spawnTimer = 0,
  shinySparkTimer = 0,
  encCooldown = 0,
  timeSync = true,
  customHour = nil,
}
ns.World3D = W3

-- PRNG deterministe pour que chaque monde garde une architecture coherente
local function MakeRng(seed)
  local s = (seed or 77) % 2147483647
  if s < 1 then s = 77 end
  return function()
    s = (s * 16807) % 2147483647
    return s / 2147483647
  end
end

-- Place un sprite 3D de Pokemon (#1..#386) dans le moteur MoteurFly 4.5
function W3.CreatePokeSprite(e, sp, x, y, opts)
  opts = opts or {}
  local spec = ns.Types.PokeSpriteSpec(sp, opts.back, opts.shiny)
  local sc = (opts.scale or spec.s) * (opts.mult or 1.0)
  local o = {
    tex = spec.tex,
    views = (not opts.noViews) and spec.views or nil,
    facing = opts.facing or 0,
    w = sc, h = sc,
    x = x, y = y,
    alt = spec.fly and (opts.flyAlt or 6) or 0,
    foot = spec.foot,
    contact = spec.contact,
    soft = true,
    is3D = true,
    hero = opts.hero ~= false,
    reflect = true,
    partGrass = not spec.fly,
    fly = spec.fly,
    flame = spec.flame,
    spark = spec.spark,
    swim = spec.swim,
    r = spec.r, g = spec.g, b = spec.b,
    mirror = opts.mirror,
    ph = random() * 6.28,
    sp = sp,
    name = opts.name or (ns.Roster[sp] and ns.Roster[sp].name) or ("#" .. tostring(sp)),
    kindTag = opts.kindTag,
    entityRef = opts.entityRef,
  }
  e:AddSprite(o)
  if spec.flame and not opts.noLight then
    o._light = e:AddLight({
      x = x, y = y, h = sc * 0.4,
      r = 1, g = 0.52, b = 0.16,
      radius = sc * 2.0, power = 0.42, dayPower = 0.55, flicker = true,
    })
  elseif opts.shiny and not opts.noLight then
    o._light = e:AddLight({
      x = x, y = y, h = sc * 0.5,
      r = 1, g = 0.88, b = 0.35,
      radius = sc * 2.2, power = 0.55, dayPower = 0.65, pulse = 3.2,
    })
  end
  return o
end

-- Pokemon fixes (compagnons des PNJ, champions, legendaires) : respirent et se tournent vers la camera
local function AddPet(o, heading, alt)
  PA.Attach(o, { alt = alt })
  W3.pets[#W3.pets + 1] = { sprite = o, yaw = heading }
  return o
end

-- Partenaire : vise une place derriere le dresseur, accelere et freine en douceur
function W3.UpdatePartner(dt)
  local e, p = W3.e, W3.partner
  if not p then return end
  local s = p.mover
  if not s then s = { yaw = p.facing or W3.yaw, vx = 0, vy = 0, om = 0 } p.mover = s end
  -- s.x, s.y : le corps, qui subit les chocs ; l'image le suit avec un leger amorti
  if not s.x or abs(e:Wrap(s.x - p.x)) + abs(e:Wrap(s.y - p.y)) > 60 then s.x, s.y = p.x, p.y end
  local hs, hc = sin(W3.yaw), cos(W3.yaw)
  local dx = e:Wrap(W3.x - hs * 26 + hc * 14 - s.x)
  local dy = e:Wrap(W3.y - hc * 26 - hs * 14 - s.y)
  local d = sqrt(dx * dx + dy * dy)
  if d > 180 then
    s.x, s.y = (s.x + dx) % e.MAP, (s.y + dy) % e.MAP
    p.x, p.y = s.x, s.y
    s.vx, s.vy, d = 0, 0, 0
  end
  -- Vitesse reelle du dresseur (nulle s'il est bloque par un mur)
  local hvx, hvy = W3.velX or 0, W3.velY or 0
  local hero = sqrt(hvx * hvx + hvy * hvy)
  if s.go then s.go = hero > 4 or d > 4 else s.go = hero > 4 or d > 15 end
  local wx, wy = 0, 0
  if s.go then
    wx, wy = hvx + dx * 2.6, hvy + dy * 2.6
    local cap, w = max(64, hero * 1.45), sqrt(wx * wx + wy * wy)
    if w > cap then wx, wy = wx / w * cap, wy / w * cap end
  end
  local k = PA.Damp(s.go and 9 or 7, dt)
  s.vx, s.vy = s.vx + (wx - s.vx) * k, s.vy + (wy - s.vy) * k
  -- Il contourne les obstacles ; s'il reste coince loin de toi, il te rejoint a travers
  local tx, ty = s.x + s.vx * dt, s.y + s.vy * dt
  if d > 60 then s.lost = (s.lost or 0) + dt elseif d < 24 then s.lost = 0 end
  if (s.lost or 0) > 1.2 or (p.alt or 0) > 13 then s.x, s.y = tx % e.MAP, ty % e.MAP
  else
    local hit, _, nx, ny
    s.x, s.y, hit, _, nx, ny = e:ResolveMove(s.x, s.y, tx, ty, 4)
    -- l'elan vers l'obstacle est perdu, celui le long du mur est garde
    local into = hit and nx and s.vx * nx + s.vy * ny or 0
    if into < 0 then s.vx, s.vy = s.vx - nx * into, s.vy - ny * into end
  end
  local f = PA.Damp(16, dt)
  p.x, p.y = (p.x + e:Wrap(s.x - p.x) * f) % e.MAP, (p.y + e:Wrap(s.y - p.y) * f) % e.MAP
  local v = sqrt(s.vx * s.vx + s.vy * s.vy)
  PA.Steer(e, s, v > 7 and atan2(s.vx, s.vy) or (s.go and s.yaw or W3.yaw), dt, 7, 5)
  PA.Step(e, p, dt, s.yaw, v)
end

-- Pokemon sauvage : flanerie continue, contournement des obstacles, retour vers son territoire
local FEEL = { 0.7, -0.7, 1.4, -1.4, 2.3, -2.3, pi }
local function Steering(w)
  local e = W3.e
  w.tYaw = w.tYaw + (random() - 0.5) * 0.55
  local hx, hy = e:Wrap(w.homeX - w.x), e:Wrap(w.homeY - w.y)
  if hx * hx + hy * hy > 130 * 130 then
    w.tYaw = w.tYaw + e:Turn(atan2(hx, hy), w.tYaw) * 0.30
  end
  for i = 1, #W3.wilds do
    local o = W3.wilds[i]
    if o ~= w then
      local dx, dy = e:Wrap(w.x - o.x), e:Wrap(w.y - o.y)
      if dx * dx + dy * dy < 30 * 30 then
        w.tYaw = w.tYaw + e:Turn(atan2(dx, dy), w.tYaw) * 0.45
        break
      end
    end
  end
  -- Les membres d'un groupe restent pres de leur meneur
  local L = w.leader
  if L then
    if L.gone then w.leader = nil
    else
      local dx, dy = e:Wrap(L.x - w.x), e:Wrap(L.y - w.y)
      if dx * dx + dy * dy > 46 * 46 then w.tYaw = w.tYaw + e:Turn(atan2(dx, dy), w.tYaw) * 0.55 end
    end
  end
  local look = 12 + w.v * 0.9
  if e:CheckCollision(w.x + sin(w.tYaw) * look, w.y + cos(w.tYaw) * look, 6, true) then
    for i = 1, #FEEL do
      local y = w.tYaw + FEEL[i] * w.hand
      if not e:CheckCollision(w.x + sin(y) * look, w.y + cos(y) * look, 6, true) then w.tYaw = y return end
    end
  end
end

-- Temperament : 1 craintif (fuit si tu cours), 2 curieux (vient te voir), 3 tranquille
local NIGHT_OWL = { Ghost = true, Dark = true, Poison = true }
local function IsSleeper(sp)
  local info = ns.Roster[sp]
  local owl = false
  for _, ty in ipairs((info and info.types) or {}) do if NIGHT_OWL[ty] then owl = true end end
  return owl ~= ns.Ambiance.IsNight()
end

-- Reactions au dresseur : renvoie la vitesse voulue, ou nil pour la flanerie normale
local function React(w, dt)
  local e = W3.e
  local dx, dy = e:Wrap(W3.x - w.x), e:Wrap(W3.y - w.y)
  local d = sqrt(dx * dx + dy * dy)
  local run = abs(W3.speed)
  local sp = w.sprite
  if w.sleep then
    if (d < 62 and run > 75) or not IsSleeper(w.mon.sp) then
      w.sleep = nil
      if d < 62 and sp then e:FloatText(w.x, w.y, sp.h * 0.9, "!", { r = 1, g = 0.85, b = 0.3, size = 20, life = 0.8, vh = 12 }) end
      if d < 62 then w.flee = 2.2 end
    else
      w.zz = (w.zz or random() * 2) - dt
      if w.zz <= 0 and sp then
        w.zz = 2.3
        if d < 190 then e:FloatText(w.x, w.y, sp.h * 0.8, "Zz", { r = 0.75, g = 0.85, b = 1, size = 13, life = 1.8, vh = 9 }) end
      end
      return 0
    end
  end
  if w.temper == 1 and not w.flee and d < 78 and run > 75 then
    w.flee = 2.0 + random()
    if sp then e:FloatText(w.x, w.y, sp.h * 0.9, "!", { r = 1, g = 0.85, b = 0.3, size = 20, life = 0.8, vh = 12 }) end
  end
  if w.flee then
    w.flee = w.flee - dt
    if w.flee <= 0 then
      w.flee, w.homeX, w.homeY = nil, w.x, w.y -- il s'installe la ou il s'est refugie
      return nil
    end
    w.tYaw = atan2(-dx, -dy)
    local look = 18 + w.v * 0.6
    if e:CheckCollision(w.x + sin(w.tYaw) * look, w.y + cos(w.tYaw) * look, 6, true) then
      for i = 1, #FEEL do
        local y = w.tYaw + FEEL[i] * w.hand
        if not e:CheckCollision(w.x + sin(y) * look, w.y + cos(y) * look, 6, true) then w.tYaw = y break end
      end
    end
    return min(62, w.speed * 2.6)
  end
  if w.temper == 2 and run < 1 and d < 150 then
    w.tYaw = atan2(dx, dy)
    return d > 48 and w.speed * 0.8 or 0
  end
  return nil
end

function W3.MoveWild(w, dt)
  local e = W3.e
  local react = React(w, dt)
  w.timer = w.timer - dt
  if w.timer <= 0 then
    w.moving = not w.moving
    w.timer = w.moving and (2.6 + random() * 4.2) or (1.2 + random() * 2.6)
    if w.moving then
      w.tYaw = w.yaw + (random() - 0.5) * 3.6
      w.hand = random() < 0.5 and 1 or -1
      w.think = 0
    end
  end
  local want = 0
  if react then
    if react > 0 or not w.sleep then
      local off = PA.Steer(e, w, w.tYaw, dt, w.flee and 3.6 or 2.4, w.flee and 5 or 3.2)
      want = react * max(0.25, cos(max(-1.4, min(1.4, off))))
    else
      PA.Steer(e, w, w.yaw, dt, 2.6, 3.4)
    end
  elseif w.moving then
    w.think = w.think - dt
    if w.think <= 0 then
      w.think = 0.16 + random() * 0.08
      Steering(w)
    end
    local off = PA.Steer(e, w, w.tYaw, dt, 2.6, 3.4)
    -- Ralentit dans les virages serres
    want = w.speed * max(0.25, cos(max(-1.4, min(1.4, off))))
  else
    PA.Steer(e, w, w.yaw, dt, 2.6, 3.4)
  end
  w.v = w.v + (want - w.v) * PA.Damp(w.moving and 3.0 or 4.2, dt)
  if w.v < 0.05 then w.v = 0 end
  if w.v > 0 then
    local step = w.v * (w.sprite and w.sprite.loco.push or 1) * dt
    local nx, ny = (w.x + sin(w.yaw) * step) % e.MAP, (w.y + cos(w.yaw) * step) % e.MAP
    local rx, ry, hit, col, hx, hy = e:ResolveMove(w.x, w.y, nx, ny, 5, true)
    if hit then
      ns.Chocs.WildHit(w, col, hx, hy)
      if e:Terrain(nx, ny) ~= 0 and e:CheckCollision(w.x, w.y, 5) then
        rx, ry = nx, ny -- ne dans un obstacle : il en sort librement
      else
        w.v = w.v * exp(-6 * dt)
        w.think = min(w.think, 0.05)
      end
    end
    w.x, w.y = rx, ry
  end
  local sp = w.sprite
  if sp then
    -- L'image suit la position reelle avec un leger amorti : frotter un obstacle ne saccade plus
    local k = PA.Damp(13, dt)
    sp.x = (sp.x + e:Wrap(w.x - sp.x) * k) % e.MAP
    sp.y = (sp.y + e:Wrap(w.y - sp.y) * k) % e.MAP
    PA.Step(e, sp, dt, w.yaw, w.v)
  end
end

-- Pendant un combat : personne n'avance, mais le monde continue de respirer
function W3.Ambient(dt)
  local e = W3.e
  if not e then return end
  ns.Ambiance.Update(dt)
  for i = 1, #W3.pets do
    local q = W3.pets[i]
    PA.Step(e, q.sprite, dt, q.yaw, 0)
  end
  if not ns.Battle.active then return end
  for i = 1, #W3.wilds do
    local w = W3.wilds[i]
    w.v = w.v * exp(-5 * dt)
    if w.sprite then PA.Step(e, w.sprite, dt, w.yaw, w.v) end
  end
end

-- Place un PNJ humain 3D (base Lumo 16 directions teinte selon le role : Infirmiere, Marchand, Champion, Rival, Dresseur)
local function AddNpcActor(e, x, y, yaw, tint, labelText, labelCol, ref)
  local o = {
    tex = "lumo_0", atlas = 4,
    w = 30, h = 30, x = x, y = y, foot = 0.038,
    heading = yaw or pi, hero = true, reflect = true, soft = true, contact = 0.42,
    r = tint[1], g = tint[2], b = tint[3],
    name = ref.name or labelText,
    kindTag = ref.kind,
    entityRef = ref,
  }
  e:AddSprite(o)
  ref.sprite = o
  if labelText and e.AddLabel then
    ref.label = e:AddLabel({
      target = o,
      text = labelText:gsub(" %[E%]$", ""),
      r = labelCol[1], g = labelCol[2], b = labelCol[3],
      size = 14, offH = 6,
    })
  end
  return o
end

-- Calcule l'equipe du Rival selon le starter du joueur et le palier (1, 2, 3)
function W3.BuildRivalTeam(tier, lvl)
  local MON = ns.Mon
  local st = (MON.P and MON.P.starter) or 1
  local counterMap = {
    [1] = { 4, 5, 6 }, [4] = { 7, 8, 9 }, [7] = { 1, 2, 3 },
    [152] = { 155, 156, 157 }, [155] = { 158, 159, 160 }, [158] = { 152, 153, 154 },
    [252] = { 255, 256, 257 }, [255] = { 258, 259, 260 }, [258] = { 252, 253, 254 },
  }
  local line = counterMap[st] or { 4, 5, 6 }
  local ace = line[min(3, max(1, tier or 1))]
  local list
  if tier == 1 then
    list = { 16, lvl - 2, 25, lvl - 1, ace, lvl }
  elseif tier == 2 then
    list = { 17, lvl - 2, 133, lvl - 1, 281, lvl - 1, ace, lvl + 1 }
  else
    list = { 18, lvl - 3, 65, lvl - 2, 130, lvl - 2, 282, lvl - 1, 376, lvl, ace, lvl + 2 }
  end
  return MON.TrainerTeam(list)
end

-- Verifie si un sanctuaire legendaire est debloque
function W3.SanctuaryOpen(san)
  local MON = ns.Mon
  if not MON or not MON.P then return false, "Profil non prêt" end
  if MON.P.dex and MON.P.dex.caught and MON.P.dex.caught[san.sp] then
    return false, "Déjà capturé !"
  end
  local bK = MON.BadgeCount()
  local bH = MON.BadgeCountH()
  local bTot = bK + bH
  if san.needLeague == "kanto" and (MON.P.league.wins or 0) <= 0 then
    return false, "Requiert la victoire à la Ligue de Kanto"
  end
  if san.needLeague == "hoenn" and (MON.P.leagueH.wins or 0) <= 0 then
    return false, "Requiert la victoire à la Ligue de Hoenn"
  end
  if san.needBadges and bTot < san.needBadges then
    return false, "Requiert " .. san.needBadges .. " badges au total (actuel : " .. bTot .. ")"
  end
  return true, "Sanctuaire ouvert"
end

-- Construit un des 8 Mondes 3D complets dans le moteur MoteurFly 4.5
function W3.LoadWorld(e, worldId, opts)
  opts = opts or {}
  local Z = ns.Zones
  local W = Z.WORLDS[worldId] or Z.WORLDS.plaines
  local S = ns.M.Shapes
  local MON = ns.Mon
  local T = ns.Types

  W3.e = e
  W3.worldId = W.id
  W3.worldDef = W
  W3.wilds, W3.npcs, W3.chests, W3.campfires, W3.smoke, W3.solid = {}, {}, {}, {}, {}, {}
  W3.pets = {}
  W3.partner = nil
  W3.nearest = nil
  W3.encCooldown = 1.2

  e:ClearWorld()
  e:SetBiome(W.biome)
  e.noSmooth = PokeFly2DB and PokeFly2DB.lissage == false
  local snow = W.id == "neige"
  e:SetGround(({ neige = "_neige", desert = "_sable", volcan = "_cendre" })[W.id])
  e:SetWeather(W.weather)

  local hr = W3.customHour
  if not hr then
    if W3.timeSync and MON and MON.LocalHour then
      -- Conserve une lisibilite agreable : nuit forcee pour la Foret Fantome, sinon heure locale douce
      if W.id == "fantome" then hr = W.defaultHour
      elseif W.id == "volcan" then hr = 17.6
      else hr = W.defaultHour end
    else
      hr = W.defaultHour or 11.0
    end
  end
  e:SetHour(hr)
  ns.Ambiance.Enter(e, W)

  local c = e.MAP / 2
  local Rnd = MakeRng(W.seed)
  local solid = W3.solid
  ns.Chocs.Reset()
  -- r = emprise (herbe, decor) ; la forme solide est un disque de rayon cr, ou une boite w x d tournee de yaw
  local function Block(x, y, r, tag, sp, w, d, yaw, cr)
    solid[#solid + 1] = { x = x, y = y, r = r }
    local s = w and e:AddBox(x, y, w, d, yaw, tag) or e:AddCollider(x, y, cr or r, tag)
    s.sp, s.tall = sp, w and w > 40 or nil
    return s
  end

  -- ===== 1. Place centrale du Village Pokemon (Centre Pokemon + Poke Mart + Portail + Repere) =====
  -- Centre Pokemon (toit rouge vif) a gauche de la place
  local pcx, pcy = c - 78, c + 44
  S.AddHouse(e, pcx, pcy, 2.35, snow and { r = 1.12, g = 0.96, b = 1.0 } or { r = 0.94, g = 0.22, b = 0.22 })
  e:AddLight({ x = pcx + 22, y = pcy - 22, h = 28, r = 1.0, g = 0.45, b = 0.55, radius = 90, power = 0.8, dayPower = 0.25, halo = 42 })
  e:AddDecal({ tex = "cercle_sol", x = pcx + 34, y = pcy - 34, w = 32, h = 32, spin = 0.5, r = 1.0, g = 0.45, b = 0.65, a = 0.42, add = true, pulse = 2.0 })
  Block(pcx, pcy, 33, "pierre", nil, 49, 41, 2.35)

  -- Infirmiere Joelle + Leveinard 3D devant le Centre Pokemon
  local nurseRef = { kind = "nurse", name = "Infirmière Joëlle", x = pcx + 34, y = pcy - 34, r = 26 }
  AddNpcActor(e, nurseRef.x, nurseRef.y, 2.35, { 1.12, 0.78, 0.92 }, "Centre Pokémon [E]", { 1, 0.55, 0.72 }, nurseRef)
  AddPet(W3.CreatePokeSprite(e, 113, nurseRef.x - 18, nurseRef.y - 8, { scale = 21, hero = false, noLight = true }), 2.35)
  W3.npcs[#W3.npcs + 1] = nurseRef

  -- Poke Mart (toit bleu azur) a droite de la place
  local pmx, pmy = c + 78, c + 44
  S.AddHouse(e, pmx, pmy, -2.35, snow and { r = 0.98, g = 1.06, b = 1.18 } or { r = 0.20, g = 0.56, b = 0.96 })
  e:AddLight({ x = pmx - 22, y = pmy - 22, h = 28, r = 0.35, g = 0.78, b = 1.0, radius = 85, power = 0.75, dayPower = 0.22, halo = 38 })
  e:AddDecal({ tex = "cercle_sol", x = pmx - 34, y = pmy - 34, w = 30, h = 30, spin = -0.5, r = 0.30, g = 0.80, b = 1.0, a = 0.40, add = true })
  Block(pmx, pmy, 33, "pierre", nil, 49, 41, -2.35)

  local martRef = { kind = "mart", name = "Vendeur Poké Mart", x = pmx - 34, y = pmy - 34, r = 26 }
  AddNpcActor(e, martRef.x, martRef.y, -2.35, { 0.76, 0.94, 1.15 }, "Poké Mart [E]", { 0.45, 0.88, 1.0 }, martRef)
  W3.npcs[#W3.npcs + 1] = martRef

  -- Monument central selon le style du monde
  if W.id == "celeste" then
    -- Palais / Tour de la Ligue Pokemon a gauche de l'allee centrale (degage la vue vers le Pilier Celeste !)
    local txL, tyL = c - 98, c + 122
    S.AddTower(e, txL, tyL, { h = 104, roofH = 40, beacon = true })
    e:AddDecal({ tex = "cercle_sol", x = txL + 26, y = tyL - 44, w = 54, h = 54, spin = 0.4, r = 0.95, g = 0.78, b = 0.32, a = 0.48, add = true, pulse = 2.4 })
    Block(txL, tyL, 34, "pierre").tall = true
    local lkRef = { kind = "league", region = "kanto", name = "Maître de la Ligue (Kanto)", x = txL + 8, y = tyL - 42, r = 28 }
    AddNpcActor(e, lkRef.x, lkRef.y, pi, { 1.15, 0.88, 0.45 }, "Ligue Kanto [E]", { 1, 0.86, 0.32 }, lkRef)
    W3.npcs[#W3.npcs + 1] = lkRef
    local lhRef = { kind = "league", region = "hoenn", name = "Maître de la Ligue (Hoenn)", x = txL + 46, y = tyL - 42, r = 28 }
    AddNpcActor(e, lhRef.x, lhRef.y, pi, { 0.55, 0.98, 0.75 }, "Ligue Hoenn [E]", { 0.45, 1.0, 0.72 }, lhRef)
    W3.npcs[#W3.npcs + 1] = lhRef
  elseif W.id == "desert" then
    S.AddTent(e, c, c + 92, pi)
    S.AddCampfire(e, c, c + 22)
    Block(c, c + 92, 26)
  elseif W.id == "neige" or W.id == "volcan" then
    W3.campfires[#W3.campfires + 1] = S.AddCampfire(e, c, c + 6)
    S.AddCrystalCluster(e, c - 28, c + 24, { scale = 30 })
    S.AddCrystalCluster(e, c + 28, c + 24, { scale = 28, mirror = true })
    Block(c, c + 6, 14, "pierre", nil, nil, nil, nil, 10)
  elseif W.id == "fantome" then
    S.AddRuins(e, c, c + 76, { scale = 72, decal = true })
    e:AddLight({ x = c, y = c + 76, h = 44, r = 0.68, g = 0.32, b = 1.0, radius = 140, power = 1.1, dayPower = 0.8, pulse = 2.6, halo = 76 })
    Block(c, c + 76, 22)
  else
    -- Fontaine de cristal lumineuse + bancs + puits
    local stone = { tex = "f_pierre", r = 0.94, g = 0.96, b = 1, turns = 4, sv = 0.28 }
    local rim = { r = 0.80, g = 0.79, b = 0.76 }
    local water = { tex = "bassin", us = 22, r = 0.92, g = 1, b = 1 }
    e:AddMesh({ mesh = S.Prism(24, 27, 27, 0, 2.2, rim, rim), x = c, y = c, ao = { 34, 34 }, static = true })
    e:AddMesh({ mesh = S.Prism(24, 24, 24, 2.2, 9, stone, water), x = c, y = c, bias = -1, static = true })
    e:AddMesh({ mesh = S.Prism(12, 5, 3.6, 8.5, 20, { tex = "f_pierre", r = 0.94, g = 0.96, b = 1, turns = 2, sv = 0.5 }, rim), x = c, y = c, bias = -4, shadow = false, static = true })
    e:AddMesh({ mesh = S.Prism(20, 5, 13, 20, 24.5, rim, water), x = c, y = c, bias = -5, static = true })
    e:AddMesh({ mesh = S.Prism(10, 2.4, 1.6, 24, 32, rim, rim), x = c, y = c, bias = -6, shadow = false, static = true })
    -- Rideaux d'eau : la texture defile dans Ambiance.Update
    local jet = S.Prism(12, 9.5, 2.0, 24.6, 33, { tex = "chute", r = 0.90, g = 1, b = 1.06, turns = 2, sv = 0.5, a = 0.62 })
    local fall = S.Prism(12, 17.5, 13.2, 9.2, 24.4, { tex = "chute", r = 0.90, g = 1, b = 1.06, turns = 4, sv = 0.8, a = 0.46 })
    e:AddMesh({ mesh = fall, x = c, y = c, bias = -7, shadow = false, static = true })
    e:AddMesh({ mesh = jet, x = c, y = c, bias = -8, shadow = false, static = true })
    ns.Ambiance.fountain = { x = c, y = c, h = 32, water = 9.4, falls = { { jet, 0.5, 1.1 }, { fall, 0.8, 1.5 } } }
    e:AddMesh({ mesh = S.Crystal(8, 14, { r = 0.36, g = 0.92, b = 1, glow = true }), x = c, y = c, alt = 44, spin = 0.9, bob = 3, bias = -6 })
    e:AddLight({ x = c, y = c, h = 44, r = 0.28, g = 0.78, b = 1, radius = 115, power = 0.9, dayPower = 0.30, pulse = 2.2, halo = 70 })
    e:AddDecal({ tex = "cercle_sol", x = c, y = c, w = 64, h = 64, spin = 0.35, r = 0.30, g = 0.82, b = 1, a = 0.32, add = true })
    Block(c, c, 28)
    S.AddBench(e, c - 44, c - 14, 1.15)
    S.AddBench(e, c + 44, c - 14, -1.15)
    e:AddBox(c - 44, c - 14, 18, 6.5, 1.15, "banc")
    e:AddBox(c + 44, c - 14, 18, 6.5, -1.15, "banc")
  end

  -- Professeur Chen & Seko dans les Plaines d'Emeraude (sur le cote est pour degager la vue centrale)
  if W.id == "plaines" then
    S.AddHouse(e, c + 92, c - 78, -0.75, snow and { r = 1.06, g = 1.04, b = 1.08 } or { r = 0.95, g = 0.68, b = 0.24 })
    Block(c + 92, c - 78, 32, "pierre", nil, 49, 41, -0.75)
    local profRef = { kind = "prof", name = "Professeur Chen", x = c + 62, y = c - 46, r = 26 }
    AddNpcActor(e, profRef.x, profRef.y, -0.75, { 1.05, 1.02, 0.95 }, "Prof. Chen (Quêtes) [E]", { 1, 0.92, 0.45 }, profRef)
    W3.npcs[#W3.npcs + 1] = profRef
    S.AddWell3D(e, c - 52, c - 44, 0.35)
    Block(c - 52, c - 44, 12, "pierre", nil, nil, nil, nil, 10.8)
  end

  -- Portail de Voyage Rapide vers les 8 Mondes (au sud-ouest de la place)
  local px, py = c - 78, c - 64
  S.AddPortal(e, px, py, 0.6, { color = { 0.35, 0.88, 1.0 } })
  -- Deux piliers : on peut passer sous l'arche
  solid[#solid + 1] = { x = px, y = py, r = 14 }
  for s = -1, 1, 2 do e:AddBox(px + cos(0.6) * 14.3 * s, py - sin(0.6) * 14.3 * s, 6.5, 6.5, 0.6, "pierre") end
  local portRef = { kind = "portal", name = "Portail des Mondes", x = px + 18, y = py + 12, r = 26 }
  if e.AddLabel then
    portRef.label = e:AddLabel({ x = px, y = py, alt = 50, text = "Voyager", r = 0.45, g = 0.94, b = 1.0, size = 14 })
  end
  W3.npcs[#W3.npcs + 1] = portRef

  S.AddSignpost(e, c + 42, c - 62, { scale = 26, label = W.name })
  Block(c + 42, c - 62, 5, "panneau", nil, nil, nil, nil, 3)

  -- Garde des defis et collectionneur (echange du jour)
  local gdRef = { kind = "defis", name = "Garde Maëlle", x = c - 34, y = c - 92, r = 24 }
  AddNpcActor(e, gdRef.x, gdRef.y, 0.35, { 0.72, 1.08, 0.74 }, "Défis du jour [E]", { 0.62, 1.0, 0.55 }, gdRef)
  W3.npcs[#W3.npcs + 1] = gdRef
  local trRef = { kind = "troc", name = "Collectionneur Anselme", x = c + 20, y = c - 106, r = 24 }
  AddNpcActor(e, trRef.x, trRef.y, -0.2, { 1.08, 0.90, 0.62 }, "Échange du jour [E]", { 1.0, 0.80, 0.45 }, trRef)
  W3.npcs[#W3.npcs + 1] = trRef

  -- ===== 2. Arenes 3D & Champions (Kanto + Hoenn) =====
  for _, gspec in ipairs(W.gyms or {}) do
    local gInfo = MON.GymInfo("gym", gspec.idx, gspec.region == "hoenn" and "hoenn" or nil)
    if gInfo then
      local gx, gy = c + gspec.dx, c + gspec.dy
      local col = T.COLORS[gInfo.type] or { 0.9, 0.7, 0.3 }
      local yawToCenter = atan2(c - gx, c - gy)
      S.AddHouse(e, gx, gy, yawToCenter, snow and { r = 1.06, g = 1.04, b = 1.08 } or { r = col[1], g = col[2], b = col[3] })
      Block(gx, gy, 34, "pierre", nil, 49, 41, yawToCenter)
      local nx, ny = gx + sin(yawToCenter) * 40, gy + cos(yawToCenter) * 40
      e:AddDecal({ tex = "cercle_sol", x = nx, y = ny, w = 38, h = 38, spin = 0.55, r = col[1], g = col[2], b = col[3], a = 0.50, add = true, pulse = 2.2 })
      local regionTag = gspec.region == "hoenn" and "Hoenn" or "Kanto"
      local won = MON.Badges(gspec.region == "hoenn" and "hoenn" or nil)[gspec.idx]
      local badgeMark = won and " [OK]" or ""
      local gymRef = {
        kind = "gym", region = gspec.region, idx = gspec.idx,
        name = gInfo.name, title = gInfo.title, badge = gInfo.badge, type = gInfo.type,
        x = nx, y = ny, r = 28,
      }
      AddNpcActor(e, nx, ny, yawToCenter, { 0.7 + col[1] * 0.45, 0.7 + col[2] * 0.45, 0.7 + col[3] * 0.45 },
        "Arène " .. regionTag .. " : " .. gInfo.name .. badgeMark .. " [E]",
        won and { 0.45, 1.0, 0.55 } or { 1.0, 0.85, 0.30 }, gymRef)
      -- Place le Pokemon signature du Champion en 3D a cote de lui !
      local teamList = MON.GymTeamList("gym", gspec.idx, gspec.region == "hoenn" and "hoenn" or nil)
      if teamList and #teamList >= 2 then
        local aceSp = teamList[#teamList - 1]
        AddPet(W3.CreatePokeSprite(e, aceSp, nx + cos(yawToCenter) * 20, ny - sin(yawToCenter) * 20, { hero = false, mult = 0.92 }), yawToCenter)
      end
      W3.npcs[#W3.npcs + 1] = gymRef
    end
  end

  -- ===== 3. Dresseurs de route & Rival =====
  local beaten = (MON.P and MON.P.adv and MON.P.adv.trainers) or {}
  for _, tr in ipairs(W.trainers or {}) do
    local tx, ty = c + tr.dx, c + tr.dy
    local done = beaten[tr.id] and true or false
    local ref = {
      kind = "trainer", id = tr.id, name = tr.name, lvl = tr.lvl,
      teamIds = tr.team, rival = tr.rival, line = tr.line, pay = tr.pay,
      done = done, x = tx, y = ty, r = 28,
    }
    local tint = tr.rival and { 1.15, 0.65, 0.65 } or { 0.95, 0.95, 0.85 }
    local lbl = tr.name .. (done and " (Vaincu) [E]" or " (N." .. tr.lvl .. ") [E]")
    AddNpcActor(e, tx, ty, atan2(c - tx, c - ty), tint, lbl, done and { 0.65, 0.85, 0.65 } or { 1.0, 0.68, 0.30 }, ref)
    local petSp = tr.team and tr.team[#tr.team] or 25
    AddPet(W3.CreatePokeSprite(e, petSp, tx + 18, ty + 6, { hero = false, mult = 0.82 }), atan2(c - tx, c - ty))
    W3.npcs[#W3.npcs + 1] = ref
  end

  -- ===== 4. Coffres / Poke Balls 3D a ramasser =====
  local opened = (MON.P and MON.P.adv and MON.P.adv.chests) or {}
  for _, ch in ipairs(W.chests or {}) do
    if not opened[ch.id] then
      local cx, cy = c + ch.dx, c + ch.dy
      local cRef = {
        kind = "chest", id = ch.id, item = ch.item, qty = ch.qty, labelTxt = ch.label,
        x = cx, y = cy, r = 24,
      }
      local sp = e:AddSprite({
        tex = "pokeball_3d", w = 13, h = 13, x = cx, y = cy, alt = 2,
        foot = 0.05, contact = 0.55, is3D = true, hero = true, glow = 0.35,
        name = "Objet : " .. ch.label, kindTag = "chest", entityRef = cRef,
      })
      cRef.sprite = sp
      cRef.decal = e:AddDecal({ tex = "cercle_sol", x = cx, y = cy, w = 22, h = 22, spin = 1.2, r = 1, g = 0.82, b = 0.22, a = 0.48, add = true, pulse = 3.0 })
      cRef.light = e:AddLight({ x = cx, y = cy, h = 10, r = 1, g = 0.82, b = 0.25, radius = 55, power = 0.65, dayPower = 0.45, pulse = 3.0 })
      if e.AddLabel then
        cRef.label = e:AddLabel({ target = sp, text = "Objet", r = 1, g = 0.90, b = 0.38, size = 13, offH = 6 })
      end
      W3.chests[#W3.chests + 1] = cRef
      W3.npcs[#W3.npcs + 1] = cRef
    end
  end

  -- ===== 5. Sanctuaires Legendaires 3D =====
  for _, san in ipairs(W.sanctuaries or {}) do
    local sx, sy = c + san.dx, c + san.dy
    local open, why = W3.SanctuaryOpen(san)
    local spName = (ns.Roster[san.sp] and ns.Roster[san.sp].name) or "Légendaire"
    S.AddRuins(e, sx, sy, { scale = 72, decal = true })
    S.AddCrystalCluster(e, sx - 32, sy - 12, { scale = 30, mirror = true })
    S.AddCrystalCluster(e, sx + 32, sy - 12, { scale = 30 })
    Block(sx, sy + 18, 18)

    local sRef = {
      kind = "sanctuary", id = san.id, sp = san.sp, lvl = san.lvl, place = san.place,
      name = spName, open = open, why = why,
      x = sx, y = sy - 16, r = 34,
    }
    if open then
      local pokeSp = W3.CreatePokeSprite(e, san.sp, sx, sy - 14, { mult = 1.18, flyAlt = 10, name = spName .. " (Légendaire)", kindTag = "sanctuary", entityRef = sRef })
      sRef.sprite = pokeSp
      AddPet(pokeSp, pi, pokeSp.fly and 10 or nil)
      e:AddLight({ x = sx, y = sy + 4, h = 58, r = 0.95, g = 0.84, b = 0.38, radius = 125, power = 0.72, dayPower = 0.34, pulse = 2.6, halo = 46 })
      e:AddDecal({ tex = "cercle_sol", x = sx, y = sy - 14, w = 52, h = 52, spin = -0.7, r = 1, g = 0.84, b = 0.25, a = 0.56, add = true, pulse = 2.6 })
      if e.AddLabel then
        sRef.label = e:AddLabel({ target = pokeSp, text = "* " .. spName .. " N." .. san.lvl, r = 1, g = 0.90, b = 0.30, size = 14, offH = 8 })
      end
    else
      if e.AddLabel then
        sRef.label = e:AddLabel({ x = sx, y = sy - 10, alt = 42, text = "Sanctuaire : " .. spName .. " (" .. why .. ")", r = 0.72, g = 0.74, b = 0.82, size = 11 })
      end
    end
    W3.npcs[#W3.npcs + 1] = sRef
  end

  -- ===== 6. Lampadaires & Decors 3D specifiques au biome (tous static = true -> Grille Spatiale) =====
  for i = 0, 7 do
    local a = i / 8 * 2 * pi + 0.35
    local r = 128
    local lx, ly = c + sin(a) * r, c + cos(a) * r
    local ok = e:Terrain(lx, ly) ~= 0
    for _, p in ipairs(solid) do if (p.x - lx) ^ 2 + (p.y - ly) ^ 2 < (p.r + 14) ^ 2 then ok = false break end end
    if ok then
      -- Reverbere : socle de pierre, fut en fonte, anneau, lanterne vitree, chapeau et fleuron
      local iron = { r = 0.20, g = 0.21, b = 0.25 }
      local brass = { r = 0.62, g = 0.48, b = 0.24 }
      e:AddMesh({ mesh = S.Prism(8, 4.0, 3.2, 0, 4.5, { tex = "f_pierre", r = 0.9, g = 0.9, b = 0.9, turns = 1, sv = 0.15 }, { r = 0.7, g = 0.7, b = 0.68 }), x = lx, y = ly, ao = { 7, 7 }, static = true })
      e:AddMesh({ mesh = S.Prism(8, 1.5, 0.9, 4.5, 30, iron), x = lx, y = ly, bias = -1, static = true })
      e:AddMesh({ mesh = S.Prism(8, 1.0, 2.8, 30, 32, brass, brass), x = lx, y = ly, bias = -2, shadow = false, static = true })
      e:AddMesh({ mesh = S.Prism(6, 2.1, 3.3, 32, 39.5, { r = 1, g = 0.88, b = 0.58, glow = true }), x = lx, y = ly, bias = -3, shadow = false, static = true })
      e:AddMesh({ mesh = S.Prism(6, 4.6, 1.2, 39.5, 42.6, iron, brass), x = lx, y = ly, bias = -4, shadow = false, static = true })
      e:AddMesh({ mesh = S.Prism(6, 0.9, 0, 42.6, 45.4, brass), x = lx, y = ly, bias = -5, shadow = false, static = true })
      e:AddLight({ x = lx, y = ly, h = 36, r = 1, g = 0.72, b = 0.35, radius = 92, flicker = true, dayPower = 0.08, halo = 46 })
      Block(lx, ly, 6, "pierre", nil, nil, nil, nil, 4)
    end
  end

  local props = W.props or {}
  local placed = {}
  local function CanPlace(x, y, gap, wantTerrain)
    local t = e:Terrain(x, y)
    if wantTerrain and t ~= wantTerrain then return false end
    if not wantTerrain and (t == 0 or t == 3) then return false end
    if (x - c) ^ 2 + (y - c) ^ 2 < 175 * 175 then return false end
    -- Degage l'allee d'honneur nord vers les sanctuaires legendaires (aucun arbre en plein milieu)
    if abs(x - c) < 58 and y > c + 120 and y < c + 340 then return false end
    for _, p in ipairs(solid) do if (p.x - x) ^ 2 + (p.y - y) ^ 2 < (p.r + gap) ^ 2 then return false end end
    for _, n in ipairs(W3.npcs) do if (n.x - x) ^ 2 + (n.y - y) ^ 2 < (n.r + gap + 14) ^ 2 then return false end end
    for _, p in ipairs(placed) do if (p.x - x) ^ 2 + (p.y - y) ^ 2 < (gap + p.g) ^ 2 * 0.45 then return false end end
    return true
  end

  -- Atelier 3D : son propre tirage, pour ne pas deplacer le reste du monde
  local RndI = MakeRng(W.seed + 77)
  ns.Imports.Populate(e, W, CanPlace, RndI, Block, false)

  -- Arbres du biome
  for _, tr in ipairs(props.trees or {}) do
    local tex, baseW, count = tr[1], tr[2], tr[3]
    if snow and tex == "sapin" then tex = "sapin_neige" end
    local n, tries = 0, 0
    while n < count and tries < count * 12 do
      tries = tries + 1
      local x, y = Rnd() * e.MAP, Rnd() * e.MAP
      if CanPlace(x, y, 26, 2) then
        n = n + 1
        local s = (0.82 + Rnd() * 0.42) * baseW
        local v = 0.88 + Rnd() * 0.14
        local sp = e:AddSprite({
          tex = tex, w = s, h = s, x = x, y = y,
          foot = 0.04, mirror = Rnd() < 0.5, sway = 0.011,
          r = v, g = v, b = v, static = true,
        })
        placed[#placed + 1] = { x = x, y = y, g = 24 }
        Block(x, y, 9, "arbre", sp, nil, nil, nil, max(4, s * 0.055))
      end
    end
  end

  -- Rochers, buissons, champignons, souches, cristaux
  local extras = {
    { tex = snow and "rocher_neige" or "rocher", w = 42, n = props.rocks or 45, gap = 20, block = 13, k = 0.30, tag = "pierre", sway = false },
    { tex = "buisson", w = 32, n = props.bushes or 70, gap = 16, sway = 0.02, minQ = 2, maxDist = 480, soft = true, tag = "buisson" },
    { tex = "champi", w = 18, n = props.mushrooms or 24, gap = 12, minQ = 2, maxDist = 330 },
    { tex = "souche", w = 28, n = props.stumps or 18, gap = 16, block = 8, k = 0.26, tag = "souche", minQ = 2, maxDist = 420 },
    { tex = "cristal", w = 30, n = props.crystals or 10, gap = 18, glow = 0.42, block = 8, k = 0.27, tag = "cristal" },
  }
  for _, ex in ipairs(extras) do
    local n, tries = 0, 0
    while n < ex.n and tries < ex.n * 10 do
      tries = tries + 1
      local x, y = Rnd() * e.MAP, Rnd() * e.MAP
      if CanPlace(x, y, ex.gap) then
        n = n + 1
        local s = (0.80 + Rnd() * 0.40) * ex.w
        local sp = e:AddSprite({
          tex = ex.tex, w = s, h = s, x = x, y = y,
          foot = 0.05, mirror = Rnd() < 0.5, sway = ex.sway,
          glow = ex.glow, minQ = ex.minQ, maxDist = ex.maxDist,
          static = true,
        })
        placed[#placed + 1] = { x = x, y = y, g = ex.gap * 0.7 }
        if ex.block then Block(x, y, ex.block, ex.tag, sp, nil, nil, nil, ex.k and s * ex.k) end
        if ex.soft then
          local b = e:AddCollider(x, y, s * 0.30, ex.tag)
          b.soft, b.sp = true, sp
        end
      end
    end
  end

  ns.Imports.Populate(e, W, CanPlace, RndI, Block, true)

  -- Recoltes : quelques plants brillants, differents a chaque visite
  for _ = 1, 6 do
    for _ = 1, 25 do
      local a, d = random() * 2 * pi, 190 + random() * 330
      local x, y = c + sin(a) * d, c + cos(a) * d
      if CanPlace(x, y, 14) then
        local ref = { kind = "recolte", name = "Récolte", x = x, y = y, r = 22 }
        ref.sprite = e:AddSprite({ tex = "champi", w = 15, h = 15, x = x, y = y, foot = 0.16, glow = 0.25, mirror = random() < 0.5 })
        ref.decal = e:AddDecal({ tex = "cercle_sol", x = x, y = y, w = 18, h = 18, spin = 0.8, r = 0.5, g = 1, b = 0.45, a = 0.40, add = true, pulse = 2.4 })
        W3.chests[#W3.chests + 1] = ref
        W3.npcs[#W3.npcs + 1] = ref
        break
      end
    end
  end

  -- Nénuphars et roseaux sur les rivages (surtout Littoral & Plaines)
  local nReeds = props.reeds or 40
  for _ = 1, nReeds * 5 do
    if nReeds <= 0 then break end
    local x, y = Rnd() * e.MAP, Rnd() * e.MAP
    if e:Terrain(x, y) == 1 then
      nReeds = nReeds - 1
      local s = 22 + Rnd() * 12
      e:AddSprite({ tex = "roseau", w = s, h = s, x = x, y = y, foot = 0.05, sway = 0.024, static = true, maxDist = 420, minQ = 2 })
    end
  end
  local nLilies = props.lilies or 30
  for _ = 1, nLilies * 5 do
    if nLilies <= 0 then break end
    local x, y = Rnd() * e.MAP, Rnd() * e.MAP
    if e:Terrain(x, y) == 0 then
      nLilies = nLilies - 1
      local s = 20 + Rnd() * 10
      e:AddSprite({ tex = "nenuphar", w = s, h = s, x = x, y = y, foot = 0.05, static = true, maxDist = 420, minQ = 2 })
    end
  end

  -- ===== 7. Herbe 3D adaptee au biome + Heros 3D (Lumo 7 phases x 16 angles) + Partenaire 3D =====
  local grassMult = (W.id == "desert" or W.id == "volcan") and 0.16 or ((W.id == "neige") and 0.30 or 1.0)
  e:SetGrass({ cell = 9, tex = snow and "herbes_neige" or nil,
    tint = ({ desert = { 1.75, 1.08, 0.80 }, volcan = { 0.80, 0.62, 0.60 } })[W.id], density = function(gx, gy)
    for _, p in ipairs(solid) do if (p.x - gx) ^ 2 + (p.y - gy) ^ 2 < (p.r * 0.92) ^ 2 and p.r > 12 then return 0, 0 end end
    local d = sqrt((gx - c) ^ 2 + (gy - c) ^ 2)
    local m = sin(gx / e.MAP * 2 * pi * 9 + 2) + sin(gy / e.MAP * 2 * pi * 8) + 0.8 * sin((gx - gy) / e.MAP * 2 * pi * 5)
    if d < 165 then return 0.38 * grassMult, 0 end
    local dens = (m > 0.2 and 0.95 or 0.65) * grassMult
    local flw = (W.id == "plaines" or W.id == "celeste" or W.id == "foret") and (m > 0.32 and 0.80 or 0.08) or 0
    return dens, flw
  end })

  -- Pre-chargement silencieux des 7 poses de marche de Lumo (evite tout stutter en jeu)
  if not W3.keepLumo then
    W3.keepLumo = {}
    for i = 0, 6 do
      local t = e.root:CreateTexture(nil, "BACKGROUND", nil, -8)
      -- Seulement la taille qui servira : grande image sur grand ecran, moyenne sinon
      t:SetTexture(ns.Path("lumo_" .. i .. (186 / e:PixelSize() < 290 and "_m" or "")))
      t:SetSize(1, 1)
      t:SetPoint("TOPLEFT", e.root, "TOPLEFT", 0, 0)
      t:SetAlpha(0)
      W3.keepLumo[i] = t
    end
  end

  local savedPos = MON.P and MON.P.adv and MON.P.adv.pos and MON.P.adv.pos[W.id]
  if savedPos and not opts.resetPos then
    W3.x, W3.y, W3.yaw = savedPos.x or c, savedPos.y or (c - 48), savedPos.yaw or 0
  else
    W3.x, W3.y, W3.yaw = c, c - 48, 0
  end
  ns.Vue.Enter()
  W3.camYaw = ns.Vue.On() and 0 or W3.yaw

  W3.hero = e:AddSprite({
    tex = "lumo_0", atlas = 4,
    w = 30, h = 30, x = W3.x, y = W3.y, foot = 0.038,
    heading = W3.yaw, hero = true, restZ = W3.dist, reflect = true, soft = true, contact = 0.42, partGrass = true,
  })
  e.focus = W3.hero
  -- Ses 7 poses restent en memoire : WoW n'a plus a les recharger en pleine course
  for i = 0, 6 do e:Hold("lumo_" .. i, W3.hero) end
  W3.RefreshPartner()

  -- ===== 8. Spawn initial de 14 Pokemon sauvages 3D vivants autour du monde =====
  W3.SpawnWildBatch(14)

  -- Enregistre le monde visite
  if MON.P and MON.P.adv then
    MON.P.adv.world = W.id
    MON.P.adv.visited = MON.P.adv.visited or {}
    MON.P.adv.visited[W.id] = true
  end

  -- Synchronise la camera immediatement
  W3.UpdateCamera(0)
  return W
end

-- Met a jour / cree le Pokemon Partenaire 3D qui suit le joueur (facon Switch Ecarlate/Violet)
function W3.RefreshPartner()
  local e = W3.e
  if not e then return end
  if W3.partner then
    if W3.partner._light then e:RemoveLight(W3.partner._light) end
    e:Remove(W3.partner)
    W3.partner = nil
  end
  local MON = ns.Mon
  if not MON or not MON.P then return end
  local team = MON.TeamMons()
  local mon = nil
  for _, m in ipairs(team) do
    if m.hp > 0 then mon = m break end
  end
  mon = mon or team[1]
  if not mon then return end

  local px = (W3.x - sin(W3.yaw) * 24 + cos(W3.yaw) * 14) % e.MAP
  local py = (W3.y - cos(W3.yaw) * 24 - sin(W3.yaw) * 14) % e.MAP
  W3.partner = W3.CreatePokeSprite(e, mon.sp, px, py, {
    shiny = mon.shiny, mult = 0.85,
    facing = W3.yaw,
    name = (ns.Roster[mon.sp] and ns.Roster[mon.sp].name or "Partenaire") .. " (Partenaire)",
    kindTag = "partner",
  })
  PA.Attach(W3.partner, { fade = 0.25 })
  W3.partnerMon = mon
end

-- Ajoute un Pokemon sauvage 3D errant dans le monde actuel
function W3.SpawnOneWild(leader)
  local e = W3.e
  if not e or not W3.worldDef then return nil end
  local c = e.MAP / 2
  local x, y
  for _ = 1, 30 do
    local a = random() * 2 * pi
    local dist = 125 + random() * 340
    local ox, oy = W3.x, W3.y
    if leader then ox, oy, dist = leader.x, leader.y, 24 + random() * 22 end
    local tx = (ox + sin(a) * dist) % e.MAP
    local ty = (oy + cos(a) * dist) % e.MAP
    local ter = e:Terrain(tx, ty)
    local dCenter = sqrt((tx - c) ^ 2 + (ty - c) ^ 2)
    if ter ~= 0 and dCenter > 135 and not e:CheckCollision(tx, ty, 8, true) then
      x, y = tx, ty
      break
    end
  end
  if not x then return nil end

  local mon = ns.Zones.PickWildForWorld(W3.worldId, W3.wowZone, W3.wowSub)
  if not mon then return nil end
  if leader then mon = ns.Mon.NewMon(leader.mon.sp, max(2, leader.mon.lvl - random(0, 2)), { met = leader.mon.met }) end
  local info = ns.Roster[mon.sp]
  local wObj = {
    kind = "wild",
    mon = mon,
    x = x, y = y,
    homeX = x, homeY = y,
    yaw = random() * 2 * pi,
    speed = 10 + random() * 14,
    v = 0, om = 0, think = 0, hand = 1,
    timer = 1 + random() * 4,
    moving = random() < 0.65,
    r = 22,
  }
  local sp = W3.CreatePokeSprite(e, mon.sp, x, y, {
    shiny = mon.shiny,
    facing = wObj.yaw,
    name = info.name,
    kindTag = "wild",
    entityRef = wObj,
  })
  wObj.tYaw = wObj.yaw
  local tp = random()
  wObj.temper = tp < 0.36 and 1 or (tp < 0.56 and 2 or 3)
  wObj.leader = leader
  if leader then wObj.homeX, wObj.homeY, wObj.temper = leader.homeX, leader.homeY, leader.temper end
  if random() < 0.42 and IsSleeper(mon.sp) and not leader then wObj.sleep = true end
  wObj.sprite = PA.Attach(sp)
  if e.AddLabel then
    local lblTxt = (mon.shiny and "[SHINY] " or "") .. info.name .. " N." .. mon.lvl
    wObj.label = e:AddLabel({
      target = sp, text = lblTxt,
      r = mon.shiny and 1.0 or 0.96,
      g = mon.shiny and 0.88 or 0.98,
      b = mon.shiny and 0.25 or 0.92,
      size = 11, offH = 4,
    })
  end
  W3.wilds[#W3.wilds + 1] = wObj
  -- Une espece sur quatre vit en petit groupe
  if not leader and not wObj.sleep and random() < 0.25 then
    for _ = 1, random(1, 2) do if #W3.wilds < 14 then W3.SpawnOneWild(wObj) end end
  end
  return wObj
end

function W3.SpawnWildBatch(count)
  for _ = 1, count do if #W3.wilds < count then W3.SpawnOneWild() end end
end

function W3.RemoveWild(wObj)
  local e = W3.e
  if not e or not wObj then return end
  wObj.gone = true
  for i = #W3.wilds, 1, -1 do
    if W3.wilds[i] == wObj then
      table.remove(W3.wilds, i)
      break
    end
  end
  if wObj.sprite then
    if wObj.sprite._light then e:RemoveLight(wObj.sprite._light) end
    e:Remove(wObj.sprite)
  end
  if wObj.label and e.RemoveLabel then e:RemoveLabel(wObj.label) end
end

function W3.RemoveChest(cRef)
  local e = W3.e
  if not e or not cRef then return end
  for i = #W3.chests, 1, -1 do if W3.chests[i] == cRef then table.remove(W3.chests, i) break end end
  for i = #W3.npcs, 1, -1 do if W3.npcs[i] == cRef then table.remove(W3.npcs, i) break end end
  if cRef.sprite then e:Remove(cRef.sprite) end
  if cRef.decal then e:RemoveDecal(cRef.decal) end
  if cRef.light then e:RemoveLight(cRef.light) end
  if cRef.label and e.RemoveLabel then e:RemoveLabel(cRef.label) end
end

function W3.UpdateCamera(dt)
  local e = W3.e
  if not e then return end
  if dt and dt > 0 then
    if W3.speed > 5 then
      W3.camYaw = W3.camYaw + e:Turn(W3.yaw + W3.orbit, W3.camYaw) * min(1, dt * 4.5)
    else
      W3.camYaw = W3.camYaw + e:Turn(W3.yaw + W3.orbit, W3.camYaw) * min(1, dt * 2.8)
    end
  end
  local V = ns.Vue
  V.Update(dt or 0)
  local C = e.cam
  if V.b >= 1 then
    -- Vue de dessus en place : le cap de la camera ne depend plus de celui du dresseur
    W3.camYaw = V.yaw
    local fx, fy = V.Focus(e)
    V.Blend(e, C, 1, fx, fy, W3.dist, V.yaw)
    return
  end
  C.yaw = W3.camYaw
  C.pitch = W3.pitch
  local k, off = ns.Chocs.CameraFree(W3.camYaw, W3.dist, dt)
  C.yaw = W3.camYaw + off
  C.x = (W3.x - sin(C.yaw) * W3.dist * k) % e.MAP
  C.y = (W3.y - cos(C.yaw) * W3.dist * k) % e.MAP
  C.h = W3.height * k
  local fx, fy = V.Focus(e)
  V.Blend(e, C, V.b, fx, fy, W3.dist * k, V.yaw)
end

-- Mise a jour par frame en mode Exploration
function W3.Update(dt)
  local e = W3.e
  if not e then return end
  local now = e.now or 0
  if W3.encCooldown > 0 then W3.encCooldown = max(0, W3.encCooldown - dt) end

  -- 1. Deplacement du dresseur (ZQSD / WASD / Fleches)
  local K = W3.keys
  local fwd = ((K.W or K.Z or K.UP) and 1 or 0) - ((K.S or K.DOWN) and 1 or 0)
  local turn = ((K.D or K.RIGHT) and 1 or 0) - ((K.A or K.Q or K.LEFT) and 1 or 0)

  local top = ns.Vue.On()
  if turn ~= 0 and not top then
    W3.yaw = (W3.yaw + turn * 2.25 * dt) % (2 * pi)
  end

  local sprint = K.LSHIFT or K.RSHIFT
  local maxSpd = sprint and 96 or 62
  local targetSpd = top and ns.Vue.Steer(dt, fwd, turn, maxSpd * 1.12) or fwd * maxSpd
  W3.speed = W3.speed + (targetSpd - W3.speed) * min(1, dt * 10)
  if abs(W3.speed) < 0.8 then W3.speed = 0 end

  local px, py = W3.x, W3.y
  ns.Chocs.MoveHero(dt)
  ns.Chocs.Bodies(dt)
  ns.Imports.Update(dt)
  ns.Chocs.Update(dt)

  -- Animation 7 phases de marche du heros 3D (lumo_0 au repos, lumo_1..lumo_6 en marche)
  if W3.hero then
    W3.hero.x, W3.hero.y, W3.hero.heading = W3.x, W3.y, W3.yaw
    -- Vitesse REELLE : contre un mur il s'arrete au lieu de courir sur place (deux seuils : pas d'hesitation)
    if dt > 0 then
      local mx, my = e:Wrap(W3.x - px), e:Wrap(W3.y - py)
      local v = min(110, sqrt(mx * mx + my * my) / dt)
      W3.pace = (W3.pace or 0) + (v - (W3.pace or 0)) * min(1, dt * 14)
    end
    local absSpd = W3.pace or 0
    W3.walking = absSpd > (W3.walking and 5 or 11)
    if W3.walking then
      W3.walk = (W3.walk + dt * (absSpd / 11)) % 6
      W3.hero.tex = "lumo_" .. (1 + floor(W3.walk))
    else
      W3.hero.tex = "lumo_0"
    end
  end

  -- 2. Suivi organique du Pokemon Partenaire 3D
  W3.UpdatePartner(dt)

  -- 3. Animation & IA des Pokemon sauvages 3D
  W3.shinySparkTimer = W3.shinySparkTimer + dt
  local doSpark = false
  if W3.shinySparkTimer >= 0.45 then
    W3.shinySparkTimer = 0
    doSpark = true
  end

  local bestDist = 52
  local bestRef = nil

  for i = #W3.wilds, 1, -1 do
    local w = W3.wilds[i]
    W3.MoveWild(w, dt)
    local sp = w.sprite
    if sp then
      if w.mon.shiny and doSpark then
        e:EmitPooled("etoile_croix", w.x + (random() - 0.5) * 14, w.y + (random() - 0.5) * 14, sp.h * 0.5,
          0, 0, 14, 11, 0.7, 1, 0.92, 0.35, 1, true)
      end
    end

    -- Distance au joueur
    local ddx, ddy = e:Wrap(w.x - W3.x), e:Wrap(w.y - W3.y)
    local dist = sqrt(ddx * ddx + ddy * ddy)
    if dist > 640 then
      W3.RemoveWild(w)
    elseif dist < bestDist then
      bestDist = dist
      bestRef = w
    end
  end

  -- Maintien a 14 creatures sauvages actives
  W3.spawnTimer = W3.spawnTimer + dt
  if W3.spawnTimer >= 2.2 then
    W3.spawnTimer = 0
    if #W3.wilds < 14 then W3.SpawnOneWild() end
  end

  -- 4. Proximite PNJ / Coffres / Arenes / Sanctuaires (priorite sur les sauvages si proche)
  local npcBest = 46
  for _, n in ipairs(W3.npcs) do
    local ddx, ddy = e:Wrap(n.x - W3.x), e:Wrap(n.y - W3.y)
    local d = sqrt(ddx * ddx + ddy * ddy)
    if d < npcBest then
      npcBest = d
      bestRef = n
    end
    if n.kind == "chest" and n.sprite then
      n.sprite.alt = 2.5 + 1.5 * sin(now * 3.5)
    end
  end
  W3.nearest = bestRef

  -- 5. Feux de camp & Sauvegarde douce de position
  for _, cf in ipairs(W3.campfires) do
    if cf.tick then cf.tick(dt) end
  end
  if ns.Mon and ns.Mon.P and ns.Mon.P.adv and W3.worldId then
    ns.Mon.P.adv.pos = ns.Mon.P.adv.pos or {}
    ns.Mon.P.adv.pos[W3.worldId] = { x = floor(W3.x), y = floor(W3.y), yaw = floor(W3.yaw * 100) / 100 }
  end

  W3.Ambient(dt)
  W3.UpdateCamera(dt)
end
