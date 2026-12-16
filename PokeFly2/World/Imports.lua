-- World/Imports.lua : decor et creatures originales importes par Atelier3D-PokeFly2 (images sous 16 angles).
-- Independant du roster : rien ici ne touche aux Pokemon ni aux combats.
local _, ns = ...
local sin, cos, atan2, sqrt, pi, min, max, abs, floor, random =
  math.sin, math.cos, math.atan2, math.sqrt, math.pi, math.min, math.max, math.abs, math.floor, math.random

local I = { list = ns.IMPORTS or {}, live = {} }
ns.Imports = I

local function Tex(d, p) return "Import\\" .. d.id .. "_" .. (p or 0) end
for _, d in ipairs(I.list) do
  for p = 0, d.ph do
    ns.LOD[Tex(d, p)] = true
    if not d.crea then ns.MID[Tex(d, p)] = true end
  end
end

local function Add(e, d, x, y, yaw, Block)
  local s = e:AddSprite({
    tex = Tex(d), atlas = 4, w = d.w, h = d.w, x = x, y = y, foot = d.foot, heading = yaw,
    contact = d.contact, envShade = true, soft = true, static = not d.crea,
  })
  if d.crea then
    I.live[#I.live + 1] = { d = d, sp = s, x = x, y = y, yaw = yaw, want = yaw, v = 0, t = random() * 3, ph = 0, r = max(3, min(12, min(d.bw, d.bd) * 0.45)) }
  elseif d.solide then
    Block(x, y, max(d.bw, d.bd) * 0.5, d.mat, s, max(2, d.bw), max(2, d.bd), yaw)
  end
  return s
end

-- Appele deux fois : le decor avant les arbres (qui lui laissent la place), les creatures apres
function I.Populate(e, W, CanPlace, Rnd, Block, crea)
  if not crea then I.live, I.Block = {}, Block end
  local c = e.MAP / 2
  for _, d in ipairs(I.list) do
    if d.crea == crea and (not d.mondes or d.mondes[W.id]) then
      local gap = max(14, max(d.bw, d.bd) * 0.6 + 5)
      local n, tries = 0, 0
      while n < d.n and tries < 60 + d.n * 25 do
        tries = tries + 1
        local x, y
        if n == 0 and tries <= 60 then -- le premier exemplaire est pres du village, facile a trouver
          local a, r = Rnd() * 2 * pi, 180 + gap + Rnd() * 90
          x, y = c + sin(a) * r, c + cos(a) * r
        else
          x, y = Rnd() * e.MAP, Rnd() * e.MAP
        end
        if CanPlace(x, y, gap) then
          n = n + 1
          Add(e, d, x, y, Rnd() * 2 * pi, Block)
          if not crea then -- clairiere autour de l'objet
            local s = ns.World3D.solid
            s[#s + 1] = { x = x, y = y, r = gap + 6 }
          end
        end
      end
    end
  end
end

-- Promenade tranquille : marche, pause, demi-tour devant les obstacles
function I.Update(dt)
  local W3 = ns.World3D
  local e = W3.e
  if dt <= 0 then return end
  for _, q in ipairs(I.live) do
    local dx, dy = e:Wrap(q.x - W3.x), e:Wrap(q.y - W3.y)
    local d2 = dx * dx + dy * dy
    if d2 < 520 * 520 then
      local s, d = q.sp, q.d
      q.t = q.t - dt
      if q.t <= 0 then
        q.walk = not q.walk
        q.t = q.walk and 2 + random() * 4 or 1 + random() * 3
        if q.walk then q.want = q.yaw + (random() - 0.5) * 2.6 end
      end
      local turn = (q.want - q.yaw + pi) % (2 * pi) - pi
      q.yaw = q.yaw + max(-2.4 * dt, min(2.4 * dt, turn))
      local top = 8 + d.h * 0.45
      local goal = q.walk and top * max(0.15, 1 - abs(turn) * 0.6) or 0
      q.v = q.v + (goal - q.v) * min(1, dt * 5)
      if q.v > 0.5 then
        local hit, _, nx, ny
        q.x, q.y, hit, _, nx, ny = e:ResolveMove(q.x, q.y, q.x + sin(q.yaw) * q.v * dt, q.y + cos(q.yaw) * q.v * dt, q.r, true)
        if hit and nx then q.want = atan2(nx, ny) + (random() - 0.5) * 1.6 end
      end
      -- Contact avec toi : il cede un peu de terrain
      local rr = q.r + 5
      if d.solide and d2 < rr * rr then
        local l = sqrt(d2)
        local nx, ny = 0, 1
        if l > 0.01 then nx, ny = dx / l, dy / l end
        local k = rr - l
        q.x, q.y = e:ResolveMove(q.x, q.y, q.x + nx * k * 0.6, q.y + ny * k * 0.6, q.r, true)
        W3.x, W3.y = e:ResolveMove(W3.x, W3.y, W3.x - nx * k * 0.4, W3.y - ny * k * 0.4, 5, true)
        if e.now - (q.hit or -9) > 1.5 then
          q.hit, q.walk, q.t, q.want = e.now, true, 1.5, atan2(nx, ny)
          ns.Chocs.Impact("corps", s, (q.x + W3.x) / 2, (q.y + W3.y) / 2, nx, ny, 0.5)
        end
      end
      local go = min(1, q.v / top)
      q.ph = q.ph + dt * go * 1.5 * (q.walk and 1 or 0.7)
      if d.ph > 0 then
        s.tex = go > 0.15 and Tex(d, 1 + floor(q.ph * d.ph) % d.ph) or Tex(d)
      else -- modele sans animation : petits bonds
        local b = abs(sin(q.ph * 2 * pi)) * go
        s.alt, s.squash, s.wide = b * d.h * 0.10, 0.97 + b * 0.06, 1.02 - b * 0.04
      end
      s.heading = q.yaw
      s.x, s.y = q.x, q.y
    end
  end
end

-- /pf2 objet [nom] : liste, ou pose un exemplaire devant toi jusqu'au prochain changement de monde
function I.Command(arg)
  if #I.list == 0 then return "Aucun modèle importé. Dépose un .glb dans Atelier3D-PokeFly2 puis lance IMPORTER.bat." end
  arg = (arg or ""):lower():gsub("%s+", "_")
  local names, found = {}, nil
  for _, d in ipairs(I.list) do
    names[#names + 1] = d.id
    if arg ~= "" and (d.id == arg or (not found and d.id:find(arg, 1, true))) then found = d end
  end
  if not found then return "Modèles importés : " .. table.concat(names, ", ") .. ". Pour en voir un : /pf2 objet <nom>" end
  local W3 = ns.World3D
  local e = W3.e
  if not e or not I.Block then return "Ouvre d'abord le monde avec /pf2." end
  local size = max(found.bw, found.bd) * 0.5 + 4
  for dist = size + 30, size + 170, 10 do
    for side = 0, 3 do
      local a = W3.yaw + (side % 2 == 0 and 1 or -1) * floor((side + 1) / 2) * 0.4
      local x, y = (W3.x + sin(a) * dist) % e.MAP, (W3.y + cos(a) * dist) % e.MAP
      if e:Terrain(x, y) ~= 0 and not e:Deepest(x, y, size) then
        Add(e, found, x, y, W3.yaw + pi, I.Block)
        return found.label .. " est devant toi."
      end
    end
  end
  return "Pas assez de place ici : va dans un endroit dégagé."
end
