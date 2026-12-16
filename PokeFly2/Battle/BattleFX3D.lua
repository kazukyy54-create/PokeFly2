-- Battle/BattleFX3D.lua : mise en scene 3D de combat dans MoteurFly 4.5 (style Switch / Legends Arceus / Ecarlate).
-- Gere les 2 combattants 3D sur le terrain reel, la camera cinematique dynamique, les FX 3D des 17 types,
-- l'animation 3D de lancer/secousses de Poke Ball et la cinematique d'evolution 3D.
local _, ns = ...
local sin, cos, pi, max, min, abs, random, floor =
  math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.random, math.floor

local FX3 = {
  active = false,
  t = 0,
  dir = 0.35,
  cx = 800, cy = 800,
  me = nil, foe = nil,
  decals = {},
  lights = {},
  beams = {},
  queue = {},
  view = nil,
  shot = nil,
  kick = 0,
  ball = nil,
  evo = nil,
}
ns.BattleFX3D = FX3

-- Couleurs & textures de particules par type (17 types)
local TYPE_FX = {
  Fire     = { tex = "flamme",      p2 = "braise",       c1 = { 1.0, 0.92, 0.45 }, c2 = { 1.0, 0.25, 0.06 }, add = false, mode = "beam",  shake = 6.5 },
  Water    = { tex = "halo",        p2 = "point",        c1 = { 0.32, 0.78, 1.0 }, c2 = { 0.72, 0.96, 1.0 }, add = true,  mode = "beam",  shake = 6.0 },
  Grass    = { tex = "feuille",     p2 = "petale",       c1 = { 0.32, 0.92, 0.30 }, c2 = { 0.72, 1.0, 0.42 }, add = false, mode = "storm", shake = 5.0 },
  Electric = { tex = "etincelle",   p2 = "etoile_croix", c1 = { 1.0, 0.95, 0.22 }, c2 = { 1.0, 0.72, 0.08 }, add = true,  mode = "bolt",  shake = 7.0 },
  Ice      = { tex = "etoile_croix",p2 = "halo",         c1 = { 0.65, 0.94, 1.0 }, c2 = { 0.35, 0.76, 1.0 }, add = true,  mode = "storm", shake = 5.5 },
  Psychic  = { tex = "anneau",      p2 = "halo",         c1 = { 1.0, 0.36, 0.78 }, c2 = { 0.66, 0.30, 1.0 }, add = true,  mode = "beam",  shake = 5.5 },
  Ghost    = { tex = "brume_vol",   p2 = "halo",         c1 = { 0.56, 0.30, 0.96 }, c2 = { 0.22, 0.12, 0.46 }, add = true,  mode = "storm", shake = 6.0 },
  Dragon   = { tex = "flamme",      p2 = "etoile_croix", c1 = { 0.42, 0.34, 1.0 }, c2 = { 0.95, 0.30, 0.62 }, add = true,  mode = "beam",  shake = 8.0 },
  Dark     = { tex = "anneau",      p2 = "brume_vol",    c1 = { 0.46, 0.28, 0.62 }, c2 = { 0.18, 0.12, 0.28 }, add = false, mode = "burst", shake = 6.5 },
  Rock     = { tex = "point",       p2 = "etincelle",    c1 = { 0.78, 0.66, 0.42 }, c2 = { 0.52, 0.42, 0.24 }, add = false, mode = "drop",  shake = 8.5 },
  Ground   = { tex = "onde",        p2 = "point",        c1 = { 0.92, 0.74, 0.36 }, c2 = { 0.68, 0.44, 0.18 }, add = false, mode = "quake", shake = 9.0 },
  Fighting = { tex = "etincelle",   p2 = "anneau",       c1 = { 1.0, 0.42, 0.24 }, c2 = { 1.0, 0.82, 0.28 }, add = true,  mode = "rush",  shake = 7.5 },
  Poison   = { tex = "halo",        p2 = "point",        c1 = { 0.74, 0.24, 0.88 }, c2 = { 0.46, 0.88, 0.26 }, add = true,  mode = "storm", shake = 4.5 },
  Flying   = { tex = "petale",      p2 = "halo",         c1 = { 0.78, 0.90, 1.0 }, c2 = { 0.52, 0.76, 1.0 }, add = true,  mode = "storm", shake = 5.5 },
  Bug      = { tex = "etincelle",   p2 = "feuille",      c1 = { 0.70, 0.92, 0.22 }, c2 = { 0.44, 0.72, 0.14 }, add = true,  mode = "rush",  shake = 5.0 },
  Steel    = { tex = "etoile_croix",p2 = "etincelle",    c1 = { 0.86, 0.90, 1.0 }, c2 = { 0.58, 0.66, 0.82 }, add = true,  mode = "rush",  shake = 7.0 },
  Normal   = { tex = "etincelle",   p2 = "anneau",       c1 = { 1.0, 0.96, 0.86 }, c2 = { 0.90, 0.82, 0.62 }, add = true,  mode = "rush",  shake = 5.5 },
}

local function RemoveActor(e, a)
  if not a then return end
  if a._light then e:RemoveLight(a._light) end
  e:Remove(a)
end

-- Place ou remplace un combattant 3D (side = "player" ou "enemy")
function FX3.SetBattlerSprite(side, battler)
  local e = FX3.e
  if not e or not FX3.active or not battler then return end
  local k = FX3.dir
  local x, y
  if side == "player" then
    RemoveActor(e, FX3.me)
    x = (FX3.cx - sin(k) * 44 - cos(k) * 20) % e.MAP
    y = (FX3.cy - cos(k) * 44 + sin(k) * 20) % e.MAP
    local sp = ns.World3D.CreatePokeSprite(e, battler.sp, x, y, {
      back = true, shiny = battler.shiny, mult = 1.12,
      facing = k, mirror = true, noViews = true,
    })
    -- Si c'est un modele HD avec vrai dos (Bulbizarre, Tortank, Pikachu), pas besoin de miroir
    local spec = ns.Types.PokeSpriteSpec(battler.sp, true, battler.shiny)
    if spec.useBackTex then sp.mirror = false end
    sp._baseX, sp._baseY = x, y
    sp._hurtT, sp._lungeT, sp._fadeOut = 0, 0, 0
    FX3.me = sp
  else
    RemoveActor(e, FX3.foe)
    x = (FX3.cx + sin(k) * 46 + cos(k) * 20) % e.MAP
    y = (FX3.cy + cos(k) * 46 - sin(k) * 20) % e.MAP
    local sp = ns.World3D.CreatePokeSprite(e, battler.sp, x, y, {
      back = false, shiny = battler.shiny, mult = 1.12,
      facing = k + pi, noViews = true,
    })
    sp._baseX, sp._baseY = x, y
    sp._hurtT, sp._lungeT, sp._fadeOut = 0, 0, 0
    FX3.foe = sp
  end
  -- Rafale d'entree lumineuse facon Poke Ball Switch
  e:Burst({
    tex = "etoile_croix", x = x, y = y, alt = 18, count = 14,
    speed = 52, vh = 40, grav = 95, size = 10, life = 0.55,
    r = battler.shiny and 1 or 0.92, g = battler.shiny and 0.88 or 0.96, b = battler.shiny and 0.28 or 1,
    add = true,
  })
  e:EmitDecalPooled("onde", x, y, 16, 16, 2.4, 0.45,
    side == "player" and 0.35 or 1.0, side == "player" and 0.85 or 0.45, side == "player" and 1.0 or 0.25, 0.75, true)
end

-- Cherche un cap de camera degage (aucun mur/maison/arbre entre la camera et les 2 combattants)
local function PickClearBattleYaw(e, cx, cy, prefYaw)
  local solid = ns.World3D and ns.World3D.solid or {}
  local bestYaw, bestScore = prefYaw or 0.35, -1e9
  for k = 0, 11 do
    local a = (prefYaw or 0.35) + k * (pi / 6)
    local score = (k == 0) and 2 or 0
    local camX, camY = cx - sin(a) * 136, cy - cos(a) * 136
    local foeX, foeY = cx + sin(a) * 52, cy + cos(a) * 52
    for _, s in ipairs(solid) do
      if s.r and s.r >= 6 then
        for _, f in ipairs({ 0.0, 0.28, 0.56, 0.85, 1.0 }) do
          local px = camX + (foeX - camX) * f
          local py = camY + (foeY - camY) * f
          local dx, dy = e:Wrap(s.x - px), e:Wrap(s.y - py)
          local d = math.sqrt(dx * dx + dy * dy)
          if d < s.r + 36 then score = score - (s.r + 36 - d) * 3 end
        end
      end
    end
    if score > bestScore then bestScore, bestYaw = score, a end
  end
  return bestYaw
end

-- Masque temporairement tout arbre/prop pile sur la ligne de visee du combat (restaure a Stop)
local function ClearBattleLineOfSight(e)
  FX3.hiddenProps = {}
  local a = FX3.dir
  local camX, camY = FX3.cx - sin(a) * 136, FX3.cy - cos(a) * 136
  local foeX, foeY = FX3.cx + sin(a) * 56, FX3.cy + cos(a) * 56
  for _, o in ipairs(e.objs or {}) do
    if o ~= FX3.me and o ~= FX3.foe and not o.hidden and o.kind == "sprite" and not o.hero then
      for _, f in ipairs({ 0.15, 0.40, 0.65, 0.90 }) do
        local px = camX + (foeX - camX) * f
        local py = camY + (foeY - camY) * f
        local dx, dy = e:Wrap(o.x - px), e:Wrap(o.y - py)
        if dx * dx + dy * dy < 44 * 44 then
          o.hidden = true
          FX3.hiddenProps[#FX3.hiddenProps + 1] = o
          break
        end
      end
    end
  end
  -- Masque les etiquettes d'exploration (PNJ/sauvages) pendant le combat
  FX3.hiddenLabels = {}
  for _, l in ipairs(e.labels or {}) do
    if not l.hidden then
      l.hidden = true
      FX3.hiddenLabels[#FX3.hiddenLabels + 1] = l
    end
  end
end

-- Demarre la scene de combat 3D a la position actuelle dans le monde
function FX3.Start(e, pBattler, eBattler, anchorX, anchorY, yaw)
  FX3.Stop()
  FX3.e = e
  FX3.active = true
  FX3.t = 0
  FX3.cx = anchorX or ns.World3D.x or (e.MAP / 2)
  FX3.cy = anchorY or ns.World3D.y or (e.MAP / 2)
  FX3.dir = PickClearBattleYaw(e, FX3.cx, FX3.cy, yaw or ns.World3D.yaw or 0.35)
  FX3.beams = {}
  FX3.ball = nil
  FX3.evo = nil
  FX3.queue, FX3.shot, FX3.kick = {}, nil, 0
  FX3.view = { yaw = 0.62, dist = 52, h = 26, fx = 0 } -- plan d'ouverture, qui glisse vers le plan normal

  -- Cache le heros et le partenaire pendant le combat
  if ns.World3D.hero then ns.World3D.hero.hidden = true end
  if ns.World3D.partner then ns.World3D.partner.hidden = true end

  FX3.SetBattlerSprite("player", pBattler)
  FX3.SetBattlerSprite("enemy", eBattler)
  ClearBattleLineOfSight(e)

  -- Cercles lumineux d'arene au sol
  if FX3.me and FX3.foe then
    FX3.decals = {
      e:AddDecal({ tex = "cercle_sol", x = FX3.me.x, y = FX3.me.y, w = 38, h = 38, spin = 0.5, r = 0.28, g = 0.84, b = 1.0, a = 0.42, add = true }),
      e:AddDecal({ tex = "cercle_sol", x = FX3.foe.x, y = FX3.foe.y, w = 42, h = 42, spin = -0.5, r = 1.0, g = 0.42, b = 0.24, a = 0.42, add = true }),
    }
    FX3.fxLight = e:AddLight({ x = FX3.cx, y = FX3.cy, h = 24, r = 1, g = 0.8, b = 0.4, radius = 140, power = 0 })
    FX3.lights = { FX3.fxLight }
    e.focus = FX3.me
  end
  FX3.Update(0)
end

function FX3.Stop()
  local e = FX3.e
  if e then
    RemoveActor(e, FX3.me)
    RemoveActor(e, FX3.foe)
    if FX3.ball and FX3.ball.sprite then e:Remove(FX3.ball.sprite) end
    for _, d in ipairs(FX3.decals) do e:RemoveDecal(d) end
    for _, l in ipairs(FX3.lights) do e:RemoveLight(l) end
  end
  FX3.me, FX3.foe, FX3.ball, FX3.evo = nil, nil, nil, nil
  FX3.decals, FX3.lights, FX3.beams, FX3.queue = {}, {}, {}, {}
  FX3.shot, FX3.kick = nil, 0
  for _, o in ipairs(FX3.hiddenProps or {}) do o.hidden = false end
  for _, l in ipairs(FX3.hiddenLabels or {}) do l.hidden = false end
  FX3.hiddenProps, FX3.hiddenLabels = nil, nil
  FX3.active = false
  if ns.World3D.hero then
    ns.World3D.hero.hidden = false
    if e then e.focus = ns.World3D.hero end
  end
  if ns.World3D.partner then ns.World3D.partner.hidden = false end
end

-- Petites actions differees de la mise en scene (secondes)
local function After(sec, fn) FX3.queue[#FX3.queue + 1] = { t = sec, fn = fn } end

-- Mises en scene par famille d'attaque : chacune se termine sur l'impact (t = 0.52)
local STAGE_FX = {}

-- Foudre : trois eclairs tombent du ciel sur la cible
function STAGE_FX.bolt(e, a, b, fx)
  for n = 0, 2 do
    After(0.26 + n * 0.11, function()
      local x, y = b.x + (random() - 0.5) * 12, b.y + (random() - 0.5) * 12
      local jx, jy = 0, 0
      for h = 12, 1, -1 do
        e:EmitPooled(h % 3 == 0 and fx.p2 or fx.tex, x + jx, y + jy, h * 9, 0, 0, 0, 15 - h * 0.5, 0.20 + random() * 0.08,
          1, 1, 0.82, 1, true, 0.5, 0, nil, nil, 0, 0, fx.c1[1], fx.c1[2], fx.c1[3])
        jx, jy = jx + (random() - 0.5) * 9, jy + (random() - 0.5) * 9
      end
      e:EmitDecalPooled("onde", x, y, 10, 10, 2.6, 0.35, fx.c1[1], fx.c1[2], fx.c1[3], 0.8, true)
      e:Flash(1, 0.97, 0.78, n == 2 and 0.24 or 0.12, 0.12)
    end)
  end
end

-- Chute : des blocs tombent et soulevent de la poussiere
function STAGE_FX.drop(e, a, b, fx)
  for n = 0, 6 do
    After(0.05 + n * 0.06, function()
      local x, y = b.x + (random() - 0.5) * 30, b.y + (random() - 0.5) * 30
      e:EmitPooled("rocher", x, y, 96, 0, 0, -40, 17 + random() * 11, 0.80, 1, 0.94, 0.84, 1, false, 0, 420, nil, nil, random() * 6, 5, nil, nil, nil, 0.3)
      After(0.42, function()
        e:EmitPooled("fumee", x, y, 4, (random() - 0.5) * 26, (random() - 0.5) * 26, 12, 9, 0.7, 0.80, 0.72, 0.58, 0.55, false, 1.6)
      end)
    end)
  end
end

-- Seisme : l'onde court au sol de l'attaquant vers la cible
function STAGE_FX.quake(e, a, b, fx)
  local dx, dy = e:Wrap(b.x - a.x), e:Wrap(b.y - a.y)
  e:Shake(3.5, 0.5, 26)
  for n = 1, 7 do
    After(n * 0.07, function()
      local x, y = a.x + dx * n / 7, a.y + dy * n / 7
      e:EmitDecalPooled("onde", x, y, 12, 12, 2.2, 0.5, fx.c1[1], fx.c1[2], fx.c1[3], 0.85, false)
      for _ = 1, 3 do
        e:EmitPooled("rocher", x + (random() - 0.5) * 16, y + (random() - 0.5) * 16, 2, (random() - 0.5) * 20, (random() - 0.5) * 20, 48 + random() * 34, 7 + random() * 5, 0.6,
          fx.c2[1], fx.c2[2], fx.c2[3], 1, false, 0, 170)
      end
      e:EmitPooled("fumee", x, y, 4, 0, 0, 15, 11, 0.75, 0.82, 0.72, 0.54, 0.5, false, 1.5)
    end)
  end
end

-- Tempete : un tourbillon se resserre autour de la cible
function STAGE_FX.storm(e, a, b, fx)
  local turn = random() * 2 * pi
  for n = 0, 16 do
    After(n * 0.03, function()
      for arm = 0, 2 do
        local g = turn + n * 0.52 + arm * 2.094
        local rad = 30 - n * 1.15
        e:EmitPooled(arm == 0 and fx.p2 or fx.tex, b.x + sin(g) * rad, b.y + cos(g) * rad, 3 + n * 2.1,
          cos(g) * 62, -sin(g) * 62, 14, 7 + random() * 4, 0.42, fx.c1[1], fx.c1[2], fx.c1[3], 0.95, fx.add, 0.5, 0, nil, nil, g, 5, fx.c2[1], fx.c2[2], fx.c2[3])
      end
    end)
  end
end

-- Ruee : trainees rapides puis croix d'impact
function STAGE_FX.rush(e, a, b, fx)
  local dx, dy = e:Wrap(b.x - a.x), e:Wrap(b.y - a.y)
  for n = 0, 9 do
    After(0.10 + n * 0.035, function()
      for _ = 1, 2 do
        local o = (random() - 0.5) * 22
        e:EmitPooled("halo", a.x + dx * 0.2 + dy * o / 90, a.y + dy * 0.2 - dx * o / 90, 6 + random() * 24,
          dx * 2.9, dy * 2.9, 0, 3.4, 0.26, 1, 1, 1, 0.7, true, 0.4, 0, nil, nil, 0, 0, fx.c1[1], fx.c1[2], fx.c1[3])
      end
    end)
  end
  After(0.47, function()
    e:EmitPooled("etoile_croix", b.x, b.y, (b.h or 30) * 0.45, 0, 0, 0, 24, 0.30, 1, 1, 0.94, 1, true, 1.4, 0, nil, nil, 0.4, 4)
  end)
end

-- Implosion : l'ombre converge sur la cible puis eclate
function STAGE_FX.burst(e, a, b, fx)
  for n = 0, 11 do
    After(n * 0.03, function()
      for _ = 1, 3 do
        local g, rad = random() * 2 * pi, 34 + random() * 14
        e:EmitPooled(fx.p2, b.x + sin(g) * rad, b.y + cos(g) * rad, 6 + random() * 30, -sin(g) * rad * 2.5, -cos(g) * rad * 2.5, 0,
          11, 0.38, fx.c1[1], fx.c1[2], fx.c1[3], 0.9, fx.add, -0.5, 0, nil, nil, g, 3, fx.c2[1], fx.c2[2], fx.c2[3])
      end
    end)
  end
  After(0.48, function() e:EmitDecalPooled("anneau", b.x, b.y, 14, 14, 4.2, 0.45, fx.c1[1], fx.c1[2], fx.c1[3], 0.9, false) end)
end

-- Ce qui reste un instant apres l'impact, selon le type
local function Aftermath(e, d, moveType, fx)
  local h = (d.h or 30)
  local n = e.q >= 3 and 9 or 5
  for i = 1, n do
    After(0.08 + i * 0.07, function()
      local x, y = d.x + (random() - 0.5) * h * 0.5, d.y + (random() - 0.5) * h * 0.5
      if moveType == "Fire" or moveType == "Dragon" then
        e:EmitPooled("braise", x, y, 4 + random() * h * 0.4, 0, 0, 26, 5, 0.8, fx.c1[1], fx.c1[2], fx.c1[3], 1, true, -0.4, -10, 30)
      elseif moveType == "Water" then
        e:EmitPooled("point", x, y, h * 0.7, (random() - 0.5) * 16, (random() - 0.5) * 16, 6, 3.4, 0.7, 0.7, 0.92, 1, 0.9, true, 0, 110)
      elseif moveType == "Ice" then
        e:EmitPooled("flocon", x, y, h * 0.8, 0, 0, -12, 6, 1.1, 0.85, 0.96, 1, 1, true, 0, 0, 24, nil, 0, 2)
      elseif moveType == "Electric" then
        e:EmitPooled("etincelle", x, y, random() * h * 0.7, 0, 0, 0, 8, 0.16, 1, 0.96, 0.4, 1, true, 0.4, 0, nil, nil, random() * 6)
      elseif moveType == "Grass" or moveType == "Bug" then
        e:EmitPooled("feuille", x, y, h * 0.8, (random() - 0.5) * 18, (random() - 0.5) * 18, -10, 7, 1.0, 0.6, 1, 0.5, 1, false, 0, 4, 30, nil, random() * 6, 3)
      elseif moveType == "Poison" or moveType == "Ghost" or moveType == "Dark" then
        e:EmitPooled("fumee", x, y, 6, 0, 0, 15, 9, 0.9, fx.c1[1], fx.c1[2], fx.c1[3], 0.5, false, 1.2, 0, 12)
      elseif moveType == "Rock" or moveType == "Ground" then
        e:EmitPooled("fumee", x, y, 3, (random() - 0.5) * 20, (random() - 0.5) * 20, 8, 9, 0.8, 0.82, 0.74, 0.60, 0.5, false, 1.6)
      end
    end)
  end
end

-- Lance une animation 3D d'attaque pour un move (type, puissance)
function FX3.PlayAttack(attSide, move)
  local e = FX3.e
  if not e or not FX3.active then return 0.25 end
  local att = (attSide == "player") and FX3.me or FX3.foe
  local def = (attSide == "player") and FX3.foe or FX3.me
  if not att or not def then return 0.25 end

  local fx = TYPE_FX[move and move.t or "Normal"] or TYPE_FX.Normal
  local isStatus = (move and (move.p or 0) == 0)
  att._lungeT = 0.36
  FX3.beams[#FX3.beams + 1] = {
    att = att, def = def, fx = fx, status = isStatus,
    t = 0, dur = isStatus and 0.55 or 0.72, step = 0,
  }
  local strong = move and (move.p or 0) >= 90
  FX3.shot = { kind = "attack", side = attSide, t = 1.15, strong = strong }
  if not isStatus and STAGE_FX[fx.mode] then
    FX3.beams[#FX3.beams].staged = true
    STAGE_FX[fx.mode](e, att, def, fx)
  end
  -- Grosse attaque : l'attaquant concentre son energie
  if strong and not isStatus then
    e:EmitDecalPooled("cercle_sol", att.x, att.y, 34, 34, 0.5, 0.6, fx.c1[1], fx.c1[2], fx.c1[3], 0.9, true, 0, 4)
    for _ = 1, 10 do
      local g = random() * 2 * pi
      e:EmitPooled("halo", att.x + sin(g) * 24, att.y + cos(g) * 24, 4, -sin(g) * 34, -cos(g) * 34, 42, 5, 0.5, fx.c1[1], fx.c1[2], fx.c1[3], 1, true, 0)
    end
  end
  return isStatus and 0.40 or 0.52
end

-- Impact visuel sur la cible (degats flottants 3D, tremblement, flash, onde au sol)
function FX3.PlayHit(defSide, dmg, mult, crit, moveType)
  local e = FX3.e
  if not e or not FX3.active then return end
  local def = (defSide == "player") and FX3.me or FX3.foe
  if not def then return end
  local fx = TYPE_FX[moveType or "Normal"] or TYPE_FX.Normal
  def._hurtT = 0.52
  FX3.kick = min(1, (FX3.kick or 0) + (mult > 1 and 1 or (mult < 1 and 0.35 or 0.6)) * (crit and 1.3 or 1))
  if dmg and dmg > 0 then Aftermath(e, def, moveType, fx) end
  local c = fx.c1
  local str = fx.shake * (mult > 1 and 1.35 or (mult < 1 and 0.65 or 1.0)) * (crit and 1.25 or 1.0)
  e:Shake(str, 0.42, 44)
  if mult > 1 or crit then
    e:Flash(c[1], c[2], c[3], 0.26, 0.22)
  end
  e:Burst({
    tex = fx.p2 or "etincelle", x = def.x, y = def.y, alt = def.h * 0.48,
    count = (mult > 1 or crit) and 18 or 10,
    speed = 68, vh = 48, grav = 130, bounce = 0.35,
    size = 11, life = 0.62,
    r = c[1], g = c[2], b = c[3], r2 = fx.c2[1], g2 = fx.c2[2], b2 = fx.c2[3], add = true,
  })
  e:EmitDecalPooled("onde", def.x, def.y, 16, 16, mult > 1 and 3.2 or 2.4, 0.52, c[1], c[2], c[3], 0.78, true)
  if dmg and dmg > 0 and e.FloatText then
    local txt = "-" .. tostring(dmg) .. (crit and " CRIT !" or (mult > 1 and " !" or ""))
    local r, g, b = 1, 0.94, 0.82
    if crit then r, g, b = 1, 0.85, 0.16
    elseif mult > 1 then r, g, b = 0.42, 1.0, 0.52
    elseif mult < 1 then r, g, b = 0.72, 0.76, 0.86 end
    e:FloatText(def.x, def.y, def.h * 0.80, txt, { r = r, g = g, b = b, size = crit and 22 or 19, life = 1.15, vh = 18 })
  end
end

function FX3.PlayHeal(side, amount)
  local e = FX3.e
  if not e or not FX3.active then return end
  local target = (side == "player") and FX3.me or FX3.foe
  if not target then return end
  e:Burst({
    tex = "etoile_croix", x = target.x, y = target.y, alt = 10, count = 12,
    speed = 24, vh = 48, grav = -15, size = 10, life = 0.75,
    r = 0.38, g = 1.0, b = 0.58, add = true,
  })
  if amount and amount > 0 and e.FloatText then
    e:FloatText(target.x, target.y, target.h * 0.82, "+" .. amount .. " PV", { r = 0.40, g = 1.0, b = 0.55, size = 18, life = 1.0, vh = 16 })
  end
end

function FX3.PlayFaint(side)
  local target = (side == "player") and FX3.me or FX3.foe
  if target then
    target._fadeOut = 0.65
    FX3.shot = { kind = "ko", side = side, t = 1.3 }
  end
end

-- Animation 3D de lancer de Poke Ball (arc -> aspiration -> 1..3 secousses -> etoiles)
function FX3.PlayBallThrow(shakes, caught)
  local e = FX3.e
  if not e or not FX3.active or not FX3.me or not FX3.foe then return end
  if FX3.ball and FX3.ball.sprite then e:Remove(FX3.ball.sprite) end
  local bsp = e:AddSprite({
    tex = "pokeball_3d", w = 11, h = 11, x = FX3.me.x, y = FX3.me.y, alt = 18,
    foot = 0.05, contact = 0.45, is3D = true, hero = true, glow = 0.25,
  })
  FX3.ball = {
    sprite = bsp,
    x0 = FX3.me.x, y0 = FX3.me.y,
    x1 = FX3.foe.x, y1 = FX3.foe.y,
    t = 0, shakes = shakes or 1, caught = caught and true or false,
    absorbed = false, finished = false,
  }
  FX3.shot = { kind = "ball", side = "player", t = 1.1 + max(1, shakes or 1) * 0.55 }
end

-- Mise a jour par frame de la scene 3D de combat
function FX3.Update(dt)
  local e = FX3.e
  if not e or not FX3.active then return end
  FX3.t = FX3.t + dt
  local t = FX3.t

  -- Actions differees (une action peut en programmer une autre)
  local Qn = FX3.queue
  for i = #Qn, 1, -1 do
    local q = Qn[i]
    q.t = q.t - dt
    if q.t <= 0 then
      table.remove(Qn, i)
      q.fn()
    end
  end

  -- Respiration, vol, lunge d'attaque, tremblement de degats et K.O.
  for _, s in ipairs({ FX3.me, FX3.foe }) do
    if s then
      local ph = s.ph or 0
      local baseAlt = s.fly and (6 + 2.4 * sin(t * 2.8 + ph)) or 0
      if s.fly then
        s.squash = 1 + 0.032 * sin(t * 4.6 + ph)
        s.rot = 0.028 * sin(t * 2.4 + ph)
      else
        s.squash = 1 + 0.022 * sin(t * 3.0 + ph)
        s.rot = 0
      end
      -- Bond avant lors d'une attaque
      local ox, oy = 0, 0
      if s._lungeT and s._lungeT > 0 then
        s._lungeT = max(0, s._lungeT - dt)
        local p = sin((s._lungeT / 0.36) * pi)
        local dir = (s == FX3.me) and FX3.dir or (FX3.dir + pi)
        ox, oy = sin(dir) * 14 * p, cos(dir) * 14 * p
      end
      s.x = (s._baseX + ox) % e.MAP
      s.y = (s._baseY + oy) % e.MAP
      -- Impact / clignotement
      if s._hurtT and s._hurtT > 0 then
        s._hurtT = max(0, s._hurtT - dt)
        s.alt = baseAlt + abs(sin(t * 44)) * 2.2
        s.a = (floor(t * 18) % 2 == 0) and 0.65 or 1.0
      else
        s.alt = baseAlt
        s.a = 1.0
      end
      if s._fadeOut and s._fadeOut > 0 then
        s._fadeOut = max(0, s._fadeOut - dt)
        local k = s._fadeOut / 0.65
        s.a = k
        s.alt = baseAlt - (1 - k) * 14
      end
      if s._light then s._light.x, s._light.y = s.x, s.y end
    end
  end

  -- Emission des faisceaux/particules d'attaque
  if FX3.fxLight then FX3.fxLight.power = 0 end
  for i = #FX3.beams, 1, -1 do
    local bm = FX3.beams[i]
    bm.t = bm.t + dt
    bm.step = bm.step + dt
    local fx = bm.fx
    if FX3.fxLight then
      FX3.fxLight.x = (bm.att.x + bm.def.x) * 0.5
      FX3.fxLight.y = (bm.att.y + bm.def.y) * 0.5
      FX3.fxLight.r, FX3.fxLight.g, FX3.fxLight.b = fx.c1[1], fx.c1[2], fx.c1[3]
      FX3.fxLight.power = 1.1
    end
    if bm.step >= 0.032 then
      bm.step = 0
      local a, b = bm.att, bm.def
      local h0, h1 = a.h * 0.50, b.h * 0.45
      local T = 0.42
      if bm.status then
        local ang = random() * 2 * pi
        e:EmitPooled(fx.tex, b.x + sin(ang) * 16, b.y + cos(ang) * 16, h1,
          -sin(ang) * 18, -cos(ang) * 18, 22, 9 + random() * 4, 0.48,
          fx.c1[1], fx.c1[2], fx.c1[3], 1, fx.add, 1.2, 0, nil, nil, 0, 0, fx.c2[1], fx.c2[2], fx.c2[3])
      elseif not bm.staged then
        for _ = 1, 2 do
          e:EmitPooled(fx.tex,
            a.x + (b.x - a.x) * 0.15, a.y + (b.y - a.y) * 0.15, h0,
            (b.x - a.x) * 0.80 / T + (random() - 0.5) * 22,
            (b.y - a.y) * 0.80 / T + (random() - 0.5) * 22,
            (h1 - h0) / T + (random() - 0.5) * 14,
            8 + random() * 5, T,
            fx.c1[1], fx.c1[2], fx.c1[3], 1, fx.add, 1.8, 0, nil, nil, 0, 0, fx.c2[1], fx.c2[2], fx.c2[3])
        end
      end
    end
    if bm.t >= bm.dur then table.remove(FX3.beams, i) end
  end

  -- Animation 3D de la Poke Ball
  local bl = FX3.ball
  if bl and bl.sprite then
    bl.t = bl.t + dt
    local sp = bl.sprite
    if bl.t < 0.60 then
      -- Arc parabolique vers le Pokemon sauvage
      local u = bl.t / 0.60
      sp.x = bl.x0 + (bl.x1 - bl.x0) * u
      sp.y = bl.y0 + (bl.y1 - bl.y0) * u
      sp.alt = 16 + sin(u * pi) * 44
      sp.rot = bl.t * 14
    elseif bl.t < 0.85 then
      -- Flash d'aspiration + chute au sol
      if not bl.absorbed then
        bl.absorbed = true
        e:Flash(1, 0.35, 0.35, 0.32, 0.25)
        e:Burst({ tex = "etoile_croix", x = bl.x1, y = bl.y1, alt = 16, count = 14, speed = 42, vh = 30, size = 10, life = 0.5, r = 1, g = 0.45, b = 0.45, add = true })
        if FX3.foe then FX3.foe.hidden = true end
      end
      local u = (bl.t - 0.60) / 0.25
      sp.x, sp.y = bl.x1, bl.y1
      sp.alt = (1 - u) * 16 + abs(sin(u * pi)) * 6
      sp.rot = 0
    else
      local shakeDur = max(1, bl.shakes) * 0.55
      local st = bl.t - 0.85
      if st < shakeDur then
        sp.x, sp.y, sp.alt = bl.x1, bl.y1, 1.5
        sp.rot = sin(st * 11.5) * 0.45
      elseif not bl.finished then
        bl.finished = true
        sp.rot = 0
        if bl.caught then
          e:Flash(1, 0.92, 0.45, 0.35, 0.30)
          e:Burst({ tex = "etoile_croix", x = bl.x1, y = bl.y1, alt = 10, count = 22, speed = 58, vh = 55, grav = 95, size = 12, life = 0.9, r = 1, g = 0.90, b = 0.25, add = true })
        else
          -- Le Pokemon s'echappe !
          if FX3.foe then FX3.foe.hidden = false end
          e:Remove(sp)
          FX3.ball = nil
        end
      end
    end
  end

  -- Camera : plan large a l'ouverture, recadrage sur l'action, recul a l'impact, retour en douceur
  local shot, V = FX3.shot, FX3.view
  local wYaw, wDist, wH, wFx = 0, 0, 0, 0
  if shot then
    shot.t = shot.t - dt
    if shot.kind == "attack" then
      wYaw = (shot.side == "player" and 0.13 or -0.13) * (shot.strong and 1.5 or 1)
      wDist, wH, wFx = shot.strong and -12 or -7, -4, shot.side == "player" and 9 or -3
    elseif shot.kind == "ko" then
      wYaw, wDist, wH, wFx = shot.side == "enemy" and 0.10 or -0.16, -12, -6, shot.side == "enemy" and 12 or -2
    elseif shot.kind == "ball" then
      wYaw, wDist, wH, wFx = 0.16, -16, -7, 14
    end
    if shot.t <= 0 then FX3.shot = nil end
  end
  local kv = 1 - math.exp(-(t < 1.6 and 2.6 or 4.2) * dt)
  V.yaw, V.dist = V.yaw + (wYaw - V.yaw) * kv, V.dist + (wDist - V.dist) * kv
  V.h, V.fx = V.h + (wH - V.h) * kv, V.fx + (wFx - V.fx) * kv
  FX3.kick = (FX3.kick or 0) * math.exp(-7 * dt)

  local C = e.cam
  local yaw = FX3.dir + 0.11 * sin(t * 0.48) - 0.05 + V.yaw
  local dist = 136 - 7 * sin(t * 0.38) + V.dist - 9 * FX3.kick
  local fx0, fy0 = FX3.cx + sin(FX3.dir) * V.fx, FX3.cy + cos(FX3.dir) * V.fx
  C.yaw = yaw
  C.pitch = -0.02 - V.h * 0.0035
  C.x = (fx0 - sin(yaw) * dist) % e.MAP
  C.y = (fy0 - cos(yaw) * dist) % e.MAP
  C.h = 38 + V.h
  ns.Vue.Battle(e, C, dt, fx0, fy0, dist)
end
