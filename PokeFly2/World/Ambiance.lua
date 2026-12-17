-- World/Ambiance.lua : cycle jour / nuit, meteo changeante en fondu, lucioles, fumee des cheminees et jets d'eau.
-- Reglage : PokeFly2DB.temps = "cycle" (defaut, 24 h en 24 min), "reel" (heure du PC) ou "fixe" (heure du monde).
local _, ns = ...
local sin, cos, pi, random, max, min, floor = math.sin, math.cos, math.pi, math.random, math.max, math.min, math.floor

local A = { clock = 9.5, t = 0, wait = 0, flies = 0, smokeT = 0, waterT = 0, chimneys = {}, next = nil, phase = nil, k = 1 }
ns.Ambiance = A

local SPEED = 24 / (24 * 60) -- heures de jeu par seconde
local FIXED = { fantome = true, volcan = true } -- mondes a l'heure figee

-- Meteos possibles par monde : { nom, poids } ; false = ciel degage
local SKY = {
  plaines  = { { false, 6 }, { "pluie", 2 }, { "petales", 1.5 }, { "brume", 0.8 }, { "orage", 0.7 } },
  foret    = { { "feuilles", 5 }, { "pluie", 2 }, { "brume", 1.5 } },
  littoral = { { false, 5 }, { "pluie", 2 }, { "orage", 1.3 }, { "brume", 0.7 } },
  desert   = { { false, 1 } },
  neige    = { { "neige", 5 }, { false, 2 }, { "brume", 1 } },
  volcan   = { { "braises", 1 } },
  fantome  = { { "brume", 4 }, { "orage", 1.5 }, { "pluie", 1 } },
  volcan2  = { { false, 4 }, { "brume", 1.5 } },
  jungle   = { { false, 3 }, { "pluie", 3 }, { "brume", 1 } },
  celeste  = { { "petales", 5 }, { false, 2 }, { "pluie", 0.8 } },
}
A.NAMES = { pluie = "Pluie", orage = "Orage", neige = "Neige", feuilles = "Feuilles au vent", petales = "Pétales", braises = "Braises", brume = "Brume" }

function A.Mode() return (PokeFly2DB and PokeFly2DB.temps) or "cycle" end

local function RealHour()
  local ok, s = pcall(date, "%H:%M")
  local h, m = tostring(ok and s or ""):match("^(%d+):(%d+)")
  return h and (tonumber(h) + tonumber(m) / 60) or 12
end

function A.Hour()
  local W3 = ns.World3D
  local W = W3.worldDef
  if W3.customHour then return W3.customHour end
  if W and W.interieur then return 11 end -- lumiere du plafond
  if W and (FIXED[W.id] or A.Mode() == "fixe") then return W.id == "volcan" and 17.6 or (W.defaultHour or 11) end
  if A.Mode() == "reel" then return RealHour() end
  return A.clock
end

function A.IsNight()
  local e = ns.World3D.e
  return e and (e.night or 0) > 0.55 or false
end

-- Texte court pour l'interface : "14 h · Pluie"
function A.Label()
  if ns.World3D.worldDef and ns.World3D.worldDef.interieur then return "À l'abri" end
  local e = ns.World3D.e
  local n = e and e.weatherName
  return floor(A.Hour()) .. " h · " .. (n and A.NAMES[n] or (A.IsNight() and "Nuit claire" or "Ciel dégagé"))
end

-- Appele a la construction d'un monde (le moteur vient d'etre vide)
function A.Enter(e, W)
  A.wait = 90 + random() * 90
  A.phase, A.next, A.k = nil, nil, 1
  A.t = 0
  A.chimneys = {}
  A.fountain = nil
  e:SetHour(A.Hour())
end

function A.AddChimney(x, y) A.chimneys[#A.chimneys + 1] = { x = x, y = y } end

function A.Pick(worldId, current)
  local W = ns.Zones.WORLDS[worldId]
  local L = SKY[W and W.ciel or worldId] or SKY.plaines
  local tot = 0
  for _, s in ipairs(L) do if (s[1] or nil) ~= current then tot = tot + s[2] end end
  if tot <= 0 then return current, false end
  local r = random() * tot
  for _, s in ipairs(L) do
    if (s[1] or nil) ~= current then
      r = r - s[2]
      if r <= 0 then return s[1] or nil, true end
    end
  end
  return current, false
end

-- Change la meteo en fondu : l'ancien ciel s'efface, puis le nouveau s'installe
function A.ChangeWeather(name)
  A.next, A.phase, A.k = name or false, "out", 1
end

local function Strength(e, k)
  local c = e.weather
  e.overcastStrength = (c and c.oc or 0.72) * k
end

function A.Update(dt)
  local W3 = ns.World3D
  local e, W = W3.e, W3.worldDef
  if not e or not W then return end
  A.clock = (A.clock + dt * SPEED) % 24
  if W.interieur then return end

  -- Meteo
  A.wait = A.wait - dt
  if A.wait <= 0 and not A.phase then
    A.wait = 110 + random() * 130
    local n, changed = A.Pick(W.id, e.weatherName)
    if changed then A.ChangeWeather(n) end
  end
  if A.phase == "out" then
    A.k = e.overcast and max(0, A.k - dt / 3) or 0
    if A.k <= 0 then
      A.phase = "in"
      e:SetWeather(A.next or nil)
      Strength(e, 0)
      A.t = 0
    end
  elseif A.phase == "in" then
    A.k = min(1, A.k + dt / 4)
    if A.k >= 1 then A.phase = nil end
  end

  -- Lumiere : deux reglages par seconde suffisent, dix pendant un changement de temps
  A.t = A.t - dt
  if A.t <= 0 then
    A.t = A.phase and 0.1 or 0.5
    Strength(e, A.k)
    e:SetHour(A.Hour())
  end
  if e.q < 2 then return end

  -- Lucioles, la nuit et au sec
  if A.IsNight() and W.id ~= "neige" and W.id ~= "volcan" and W.id ~= "desert" and e.weatherName ~= "pluie" and e.weatherName ~= "orage" then
    A.flies = A.flies - dt
    if A.flies <= 0 then
      A.flies = 0.16
      local a, d = random() * 2 * pi, 30 + random() * 130
      e:EmitPooled("halo", (W3.x + sin(a) * d) % e.MAP, (W3.y + cos(a) * d) % e.MAP, 5 + random() * 22,
        (random() - 0.5) * 8, (random() - 0.5) * 8, 1.5, 3.2, 3.4, 0.80, 1.0, 0.36, 0.9, true, 0, 0, 34, 5 + random() * 3)
    end
  end

  -- Fumee des cheminees
  A.smokeT = A.smokeT - dt
  if A.smokeT <= 0 then
    A.smokeT = 0.42
    for i = 1, #A.chimneys do
      local c = A.chimneys[i]
      local dx, dy = e:Wrap(c.x - W3.x), e:Wrap(c.y - W3.y)
      if dx * dx + dy * dy < 330 * 330 then
        e:EmitPooled("fumee", c.x, c.y, 70, 3 + random() * 3, (random() - 0.5) * 3, 10 + random() * 4, 7, 3.0, 0.86, 0.86, 0.90, 0.34, false, 2.0, 0, 8)
      end
    end
  end

  -- Jets de la fontaine
  local f = A.fountain
  if f then
    local dx, dy = e:Wrap(f.x - W3.x), e:Wrap(f.y - W3.y)
    if dx * dx + dy * dy < 240 * 240 then
      -- L'eau coule : on fait glisser la texture des rideaux vers le bas
      A.flow = ((A.flow or 0) + dt) % 600
      for _, w in ipairs(f.falls) do
        local v = 1 - (A.flow * w[3]) % 1
        for _, q in ipairs(w[1].f) do
          q.uv[2], q.uv[4], q.uv[6], q.uv[8] = v, v, v + w[2], v + w[2]
        end
      end
      -- Ecume et ronds la ou l'eau retombe
      A.waterT = A.waterT - dt
      if A.waterT <= 0 then
        A.waterT = 0.09
        local a = random() * 2 * pi
        local x, y = f.x + sin(a) * 18, f.y + cos(a) * 18
        e:EmitPooled("fumee", x, y, f.water + 0.6, sin(a) * 3, cos(a) * 3, 3, 3.2, 0.6, 0.92, 0.98, 1, 0.5, false, 1.2)
        if random() < 0.5 then
          e:EmitDecalPooled("onde", x, y, 4, 4, 1.4, 0.7, 0.85, 0.97, 1, 0.4, true, nil, nil, f.water)
        end
      end
    end
  end
end
