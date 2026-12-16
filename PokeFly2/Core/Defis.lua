-- Core/Defis.lua : trois defis par jour, recoltes dans la nature et echange du jour avec un collectionneur.
local _, ns = ...
local floor = math.floor

local D = {}
ns.Defis = D

-- kind : evenement compte ; cond : condition facultative ; n : objectif
D.POOL = {
  { id = "cap3",   kind = "capture", n = 3, txt = "Capture 3 Pokémon",                         pay = 600 },
  { id = "capn",   kind = "capture", n = 1, txt = "Capture un Pokémon pendant la nuit",        pay = 700,  cond = function() return ns.Ambiance.IsNight() end },
  { id = "caps",   kind = "capture", n = 1, txt = "Capture un Pokémon endormi",                pay = 800,  cond = function(d) return d and d.sleep end },
  { id = "capq",   kind = "capture", n = 2, txt = "Réussis 2 lancers rapides",                 pay = 700,  cond = function(d) return d and d.quick end },
  { id = "win4",   kind = "win",     n = 4, txt = "Gagne 4 combats",                           pay = 700 },
  { id = "winp",   kind = "win",     n = 1, txt = "Gagne un combat sous la pluie ou l'orage",  pay = 800,
    cond = function() local w = ns.World3D.e and ns.World3D.e.weatherName return w == "pluie" or w == "orage" end },
  { id = "wint",   kind = "trainer", n = 1, txt = "Bats un dresseur ou un champion",           pay = 900 },
  { id = "voy2",   kind = "travel",  n = 2, txt = "Voyage vers 2 mondes",                      pay = 400 },
  { id = "rec4",   kind = "gather",  n = 4, txt = "Ramasse 4 récoltes dans la nature",         pay = 500 },
  { id = "troc",   kind = "trade",   n = 1, txt = "Conclus l'échange du jour",                 pay = 900 },
}
local BY = {}
for _, q in ipairs(D.POOL) do BY[q.id] = q end
D.BONUS = { { "superball", 3, "3× Super Ball" }, { "superpotion", 2, "2× Super Potion" }, { "hyperball", 2, "2× Hyper Ball" }, { "rappel", 1, "1× Rappel" } }

function D.Today()
  local ok, s = pcall(date, "%Y%m%d")
  return ok and tonumber(s) or 20260101
end

-- Petit tirage reproductible : meme jour, memes defis
local function Rng(seed)
  local s = seed % 2147483646 + 1
  for _ = 1, 5 do s = (s * 16807) % 2147483647 end
  return function(n) s = (s * 16807) % 2147483647 return s % n + 1 end
end

local function TradeOffer(r)
  local Z = ns.Zones
  local want = Z.WORLDS.plaines.wildSig
  local id = Z.ORDER[r(#Z.ORDER)]
  local give = Z.WORLDS[id].wildSig
  local a = want[r(#want)]
  local b = give[r(#give)]
  for _ = 1, 20 do
    if b ~= a and ns.Mon.Species(b) then break end
    b = give[r(#give)]
  end
  return { want = a, give = b, done = false }
end

function D.State()
  local P = ns.Mon and ns.Mon.P
  if not P or not P.adv then return nil end
  local day = D.Today()
  local s = P.adv.defis
  if type(s) ~= "table" or s.day ~= day or type(s.list) ~= "table" then
    local r = Rng(day)
    local list, used = {}, {}
    while #list < 3 do
      local q = D.POOL[r(#D.POOL)]
      if not used[q.id] then
        used[q.id] = true
        list[#list + 1] = { id = q.id, v = 0 }
      end
    end
    s = { day = day, list = list, bonus = false, trade = TradeOffer(r), total = type(s) == "table" and s.total or 0 }
    P.adv.defis = s
  end
  return s
end

local function Toast(msg, sec)
  local cb = ns.App and ns.App.Toast
  if cb then cb(msg, sec) end
end

function D.Event(kind, data)
  local s = D.State()
  if not s then return end
  local P, all, got = ns.Mon.P, true, nil
  for _, c in ipairs(s.list) do
    local q = BY[c.id]
    if q and not c.done and q.kind == kind and (not q.cond or q.cond(data)) then
      c.v = c.v + 1
      if c.v >= q.n then
        c.done = true
        s.total = (s.total or 0) + 1
        P.money = (P.money or 0) + q.pay
        got = "Défi réussi : " .. q.txt .. " (+" .. q.pay .. " P$) !"
      end
    end
    if not c.done then all = false end
  end
  if all and not s.bonus then
    s.bonus = true
    local b = D.BONUS[s.day % #D.BONUS + 1]
    ns.Mon.BagAdd(b[1], b[2])
    got = (got and got .. " " or "") .. "Les 3 défis du jour sont terminés : " .. b[3] .. " !"
  end
  if got then Toast(got, 5) end
  return got
end

function D.Lines()
  local s, out = D.State(), {}
  if not s then return out end
  for i, c in ipairs(s.list) do
    local q = BY[c.id]
    out[i] = { txt = q and q.txt or "?", v = math.min(c.v, q and q.n or 1), n = q and q.n or 1, done = c.done and true or false, pay = q and q.pay or 0 }
  end
  return out
end

-- ===== Echange du jour =====
-- Candidat : jamais un chromatique, jamais le dernier de l'equipe ; le plus bas niveau d'abord
function D.TradeCandidate()
  local s = D.State()
  local MON = ns.Mon
  if not s or s.trade.done or #MON.P.box < 2 then return nil end
  local best
  for _, m in ipairs(MON.P.box) do
    if m.sp == s.trade.want and not m.shiny and (not MON.InTeam(m.uid) or #MON.P.team > 1) and (not best or m.lvl < best.lvl) then best = m end
  end
  return best
end

function D.DoTrade()
  local s, MON, P = D.State(), ns.Mon, ns.Mon.P
  local old = D.TradeCandidate()
  if ns.Battle.active then return false, "Termine d'abord le combat." end
  if not old then return false, "Il te manque le Pokémon demandé." end
  local slot = MON.InTeam(old.uid)
  for i = #P.box, 1, -1 do if P.box[i] == old then table.remove(P.box, i) break end end
  if slot then table.remove(P.team, slot) end
  local new = MON.NewMon(s.trade.give, math.max(5, old.lvl), { met = "Échange" })
  MON.AddMon(new)
  -- Reprend la place exacte de l'ancien dans l'equipe
  local at = MON.InTeam(new.uid)
  if slot and at and at ~= slot then
    table.remove(P.team, at)
    table.insert(P.team, slot, new.uid)
  end
  s.trade.done = true
  ns.World3D.RefreshPartner()
  D.Event("trade")
  ns.Adventure.CheckProgress()
  return true, "Échange conclu : " .. MON.Info(new.sp).name .. " N." .. new.lvl .. " rejoint ton aventure !"
end

-- ===== Recoltes =====
local LOOT = {
  { "potion", 1, "1× Potion", 30 }, { "pokeball", 2, "2× Poké Ball", 30 }, { "superball", 1, "1× Super Ball", 16 },
  { "superpotion", 1, "1× Super Potion", 12 }, { "totalsoin", 1, "1× Total Soin", 7 }, { "rappel", 1, "1× Rappel", 5 },
}
function D.Gather(ref)
  local r, tot = math.random() * 100, 0
  local pick = LOOT[1]
  for _, l in ipairs(LOOT) do
    tot = tot + l[4]
    if r <= tot then pick = l break end
  end
  ns.Mon.BagAdd(pick[1], pick[2])
  local e = ns.World3D.e
  if e then
    e:Burst({ tex = "feuille", x = ref.x, y = ref.y, alt = 8, count = 10, speed = 30, vh = 40, size = 7, life = 0.8, r = 0.6, g = 1, b = 0.5, add = false, spin = 6 })
    e:FloatText(ref.x, ref.y, 22, "+ " .. pick[3], { r = 0.7, g = 1, b = 0.5, size = 16, life = 1.3, vh = 18 })
  end
  ns.World3D.RemoveChest(ref)
  D.Event("gather")
  return true, "Récolte : " .. pick[3]
end
