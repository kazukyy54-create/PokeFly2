-- Core/Sauvegarde.lua : PokeFly et PokeFly 2.0 partagent UNE sauvegarde (Pokemon, equipe, PC, sac, argent,
-- Pokedex, badges, Ligues). Quand PokeFly est actif, PokeFly 2.0 travaille directement sur la table de PokeFly :
-- ce qui change dans l'un est aussitot vrai dans l'autre. Une copie reste dans PokeFly2CharDB, pour jouer sans
-- PokeFly ; ce qui a ete fait seul est ajoute a la sauvegarde commune au retour de PokeFly.
local _, ns = ...
local M = ns.Mon
local L = { linked = false }
ns.Sauvegarde = L
local max = math.max
local Copy = M.DeepCopy

local function PokeFlyLoaded()
  local f = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
  if f then
    local ok, v = pcall(f, "PokeFly")
    if ok and v then return true end
  end
  return type(PokeFlyCharDB) == "table"
end

-- Sauvegarde active de PokeFly (personnage ou compte), une fois qu'il l'a preparee
function L.Target()
  local p
  if type(PokeFlyDB) == "table" and PokeFlyDB.useAccount then p = PokeFlyDB.account
  elseif type(PokeFlyCharDB) == "table" then p = PokeFlyCharDB.profile end
  if type(p) == "table" and p.sid and type(p.box) == "table" and type(p.dex) == "table" and type(p.leagueH) == "table" then return p end
end

-- Point de depart leger : sert a ne reporter que ce qui a change depuis
function L.Base(p)
  local b = { sid = p.sid, nextUid = p.nextUid, money = p.money, bag = Copy(p.bag), stats = Copy(p.stats), mons = {},
    league = { wins = p.league.wins, hall = #p.league.hall }, leagueH = { wins = p.leagueH.wins, hall = #p.leagueH.hall } }
  for _, m in ipairs(p.box) do b.mons[m.uid] = m.sig or "?" end
  return b
end

local function Union(d, s) for k, v in pairs(s or {}) do if v and not d[k] then d[k] = Copy(v) end end end

-- Ajoute a « d » ce que « s » a gagne depuis « b »
function L.Merge(d, s, b)
  local map, n = {}, 0
  local same = b.sid ~= nil and b.sid == d.sid
  local byUid = {}
  for i, m in ipairs(d.box) do byUid[m.uid] = m end
  local kept = {}
  for _, m in ipairs(s.box) do
    local was = same and b.mons[m.uid]
    if was then
      kept[m.uid] = true
      map[m.uid] = m.uid
      local o = byUid[m.uid]
      if o and (m.sig or "?") ~= was and ((o.sig or "?") == was or (m.xp or 0) > (o.xp or 0)) then
        for k in pairs(o) do o[k] = nil end
        for k, v in pairs(m) do o[k] = Copy(v) end
      end
    else
      -- nouveau numero ; seul un Pokemon deja verifie dans sa sauvegarde est signe dans l'autre
      local ok = M.MonOK(m, s)
      local c = Copy(m)
      c.uid = d.nextUid
      d.nextUid = d.nextUid + 1
      c.sig = nil
      if ok then M.Sign(c, d) end
      d.box[#d.box + 1] = c
      if #d.team < 6 then d.team[#d.team + 1] = c.uid end
      map[m.uid] = c.uid
      n = n + 1
    end
  end
  if same then   -- relaches ou echanges pendant la partie jouee seule
    for i = #d.box, 1, -1 do
      local m = d.box[i]
      local was = b.mons[m.uid]
      if was and not kept[m.uid] and (m.sig or "?") == was and #d.box > 1 then
        table.remove(d.box, i)
        for t = #d.team, 1, -1 do if d.team[t] == m.uid then table.remove(d.team, t) end end
      end
    end
    if #d.team == 0 and d.box[1] then d.team[1] = d.box[1].uid end
  end
  d.money = max(0, (d.money or 0) + (s.money or 0) - (b.money or 0))
  local keys = {}
  for k in pairs(s.bag) do keys[k] = true end
  for k in pairs(b.bag) do keys[k] = true end
  for k in pairs(keys) do
    local v = max(0, (d.bag[k] or 0) + (s.bag[k] or 0) - (b.bag[k] or 0))
    d.bag[k] = v > 0 and v or nil
  end
  for k, v in pairs(s.stats) do
    if type(v) == "number" then d.stats[k] = max(0, (d.stats[k] or 0) + v - (b.stats[k] or 0)) end
  end
  for _, k in ipairs({ "seen", "caught", "shiny" }) do Union(d.dex[k], s.dex[k]) end
  d.shinyCaught = d.shinyCaught or {}
  Union(d.shinyCaught, s.shinyCaught)
  for _, k in ipairs({ "badges", "badgesH", "bonusH" }) do d[k] = d[k] or {} Union(d[k], s[k]) end
  for _, k in ipairs({ "league", "leagueH" }) do
    local x, y, z = d[k], s[k], b[k]
    x.step = max(x.step or 0, y.step or 0)
    x.wins = max(0, (x.wins or 0) + (y.wins or 0) - (z.wins or 0))
    for i = z.hall + 1, #y.hall do x.hall[#x.hall + 1] = Copy(y.hall[i]) end
  end
  for _, e in ipairs(s.pending or {}) do
    if map[e.uid] then
      local c, dup = Copy(e), false
      c.uid = map[e.uid]
      for _, o in ipairs(d.pending) do if o.uid == c.uid and o.k == c.k and o.to == c.to and o.move == c.move then dup = true end end
      if not dup then d.pending[#d.pending + 1] = c end
    end
  end
  if not d.starter then d.starter = s.starter end
  if type(s.adv) == "table" then
    d.adv = Copy(s.adv)
    d.adv.partnerUid = map[s.adv.partnerUid or 0]
  end
  return n
end

-- Relie (ou delie) les deux sauvegardes ; rend true si la sauvegarde active a change
function L.Link()
  local c = PokeFly2CharDB
  if type(c) ~= "table" or not M.P then return false end
  local T = L.Target()
  if not T then
    -- PokeFly desactive : on joue sur la copie et on note d'ou on part
    if c.lien and not c.solo and not PokeFlyLoaded() then c.solo = L.Base(M.P) end
    L.linked = false
    return false
  end
  if M.P == T then L.linked = true return false end
  local own, added = M.P, nil
  if own ~= T then
    if c.solo then
      added = L.Merge(T, own, c.solo)
    elseif not c.lien or (#T.box == 0 and #own.box > 0) then
      c.avantFusion = { pokefly = Copy(T), pokefly2 = Copy(own), date = date and date("%Y-%m-%d %H:%M") or nil }
      local zero = L.Base(M.NewProfile())
      zero.money, zero.bag = 0, {}     -- premiere reunion : argent et objets des deux parties s'additionnent
      added = L.Merge(T, own, zero)
      L.first = true
    elseif c.lien.sid ~= T.sid then
      c.ecartee = Copy(own)   -- autre sauvegarde choisie dans PokeFly (/pokefly compte) : rien n'est melange
    end
  end
  c.solo, c.lien = nil, { sid = T.sid }
  PokeFly2DB.useAccount = false
  c.profile = T
  M.P = T
  local v = T.v
  M.FixProfile(T)
  M.SecureProfile(T)
  T.v = v            -- PokeFly garde son propre numero de version
  L.linked, L.added = true, added
  return true
end

local Use = M.UseProfile
function M.UseProfile()
  Use()
  L.Link()
  return M.P
end

-- Empreinte legere : PokeFly a-t-il change quelque chose ?
function L.Stamp()
  local P = M.P
  local s = (P.money or 0) .. "/" .. #P.box
  for i = 1, #P.team do
    local m = M.ByUid(P.team[i])
    if m then s = s .. "/" .. m.uid .. "." .. m.sp .. "." .. m.lvl .. "." .. (m.hp or 0) end
  end
  return s
end

-- Appele regulierement par l'interface
function L.Check()
  if not M.P or ns.Battle.active then return false end
  local changed = L.Link()
  local s = L.Stamp()
  if s ~= L.stamp then L.stamp = s changed = true end
  return changed
end

function L.Text()
  local n = #M.P.box
  if L.linked then return "Sauvegarde commune avec PokeFly : " .. n .. " Pokémon, " .. (M.P.money or 0) .. " P$." end
  return "PokeFly est désactivé : PokeFly 2.0 joue sur sa copie (" .. n .. " Pokémon). Tout sera réuni quand PokeFly sera réactivé."
end
