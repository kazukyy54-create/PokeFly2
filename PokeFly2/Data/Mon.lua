-- v6.4 : plus aucune table globale : les modules de PokeFly vivent dans l'espace prive de l'addon (local _, ns = ...)
local _PF_ADDON, _PF_NS = ...
if type(_PF_NS) ~= "table" then _PF_NS = {} end
local PokeFlyRoster, PokeFlyData, PokeFlyWorld, PokeFlyMon = _PF_NS.Roster, _PF_NS.Data or {}, _PF_NS.World or {}, _PF_NS.Mon or {}
_PF_NS.Data = PokeFlyData
_PF_NS.World = PokeFlyWorld
_PF_NS.Mon = PokeFlyMon
-- Mon.lua : logique pure de PokeFly 5 (sauvegarde, stats gen. 1, XP, evolutions, capture, rencontres)
-- Aucune interface ici : utilise par PokeFly.lua, Panels.lua et PvP.lua (et par la simulation hors jeu).
PokeFlyMon = PokeFlyMon or {}
local M = PokeFlyMon
local D = PokeFlyData
local W = PokeFlyWorld
local R = PokeFlyRoster
M.VERSION = "2.0"
M.DBVERSION = 20

-- ========== Hasard du combat (graine partagee en PvP) ==========
-- Park-Miller (16807, 2^31-1) : identique sur les deux clients ; math.random hors PvP
local rng = nil
function M.SeedRNG(seed)
  if seed then
    seed = math.floor(seed) % 2147483646
    if seed < 1 then seed = 1 end
  end
  rng = seed
end
function M.RNGState() return rng end
function M.Rand()
  if rng then
    rng = (rng * 16807) % 2147483647
    return (rng - 1) / 2147483646
  end
  return math.random()
end
function M.Rint(a, b)
  local v = a + math.floor(M.Rand() * (b - a + 1))
  if v > b then v = b end
  return v
end

-- ========== Attaques : champs lisibles par l'UI / FX ==========
for id, d in pairs(D.moves) do
  d.id, d.name, d.type, d.power = id, d.n, d.t, d.p
end
M.SPECIAL_TYPES = { Fire = true, Water = true, Grass = true, Electric = true, Ice = true, Psychic = true, Dragon = true, Dark = true }   -- gen. 2 : Tenebres = special, Acier = physique
M.STRUGGLE = 165
M.SHEDINJA = 292            -- V8 : Munja (1 PV, Garde Mystik : seules les attaques super efficaces le touchent)
M.NINCADA, M.NINJASK = 290, 291
-- degats fixes (pas de calcul de degats) ; V8 : Effort (endeavor)
M.FIXED_K = { fix20 = true, fix40 = true, level = true, psywave = true, halfhp = true, ohko = true, endeavor = true }

function M.Info(id) return R[id] end
function M.Species(id) return D.species[id] end
function M.Move(id) return D.moves[id] end

-- ========== Courbes d'experience (gen. 1) ==========
function M.ExpFor(gr, n)
  if n <= 1 then return 0 end
  local n3 = n * n * n
  if gr == "f" then return math.floor(4 * n3 / 5) end
  if gr == "ms" then return math.max(0, math.floor(6 * n3 / 5 - 15 * n * n + 100 * n - 140)) end
  if gr == "s" then return math.floor(5 * n3 / 4) end
  -- V8 : courbes de la 3e generation (Erratique : 600 000 XP au niveau 100 ; Fluctuante : 1 640 000)
  if gr == "e" then
    if n < 50 then return math.floor(n3 * (100 - n) / 50) end
    if n < 68 then return math.floor(n3 * (150 - n) / 100) end
    if n < 98 then return math.floor(n3 * math.floor((1911 - 10 * n) / 3) / 500) end
    return math.floor(n3 * (160 - n) / 100)
  end
  if gr == "fl" then
    if n < 15 then return math.floor(n3 * (math.floor((n + 1) / 3) + 24) / 50) end
    if n < 36 then return math.floor(n3 * (n + 14) / 50) end
    return math.floor(n3 * (math.floor(n / 2) + 32) / 50)
  end
  return n3
end
M.GROWTH_FR = { f = "Rapide", mf = "Moyenne", ms = "Parabolique", s = "Lente", e = "Erratique", fl = "Fluctuante" }

-- ========== Stats (formule gen. 1, sans Stat Exp) ==========
function M.HpDV(dv)
  return (dv[1] % 2) * 8 + (dv[2] % 2) * 4 + (dv[3] % 2) * 2 + (dv[4] % 2)
end
function M.CalcStats(sp, lvl, dv)
  local b = D.species[sp].s
  local function st(base, d) return math.floor((base + d) * 2 * lvl / 100) + 5 end
  return {
    -- V8 : Munja (#292) a toujours 1 PV (comme dans les jeux)
    hp = (sp == M.SHEDINJA) and 1 or (math.floor((b[1] + M.HpDV(dv)) * 2 * lvl / 100) + lvl + 10),
    atk = st(b[2], dv[1]), def = st(b[3], dv[2]), spe = st(b[4], dv[3]), spc = st(b[5], dv[4]),
  }
end
function M.Stats(mon) return M.CalcStats(mon.sp, mon.lvl, mon.dv) end

-- ========== Attaques apprises ==========
function M.MovesAt(sp, lvl)
  local learn = D.species[sp].learn
  local list = {}
  for i = 1, #learn, 2 do
    if learn[i] <= lvl then
      local id = learn[i + 1]
      for k = #list, 1, -1 do if list[k] == id then table.remove(list, k) end end
      list[#list + 1] = id
    end
  end
  while #list > 4 do table.remove(list, 1) end
  return list
end
function M.LearnedAt(sp, lvl)
  local learn = D.species[sp].learn
  local r = {}
  for i = 1, #learn, 2 do
    if learn[i] == lvl then r[#r + 1] = learn[i + 1] end
  end
  return r
end
function M.Knows(mon, id)
  for i = 1, #mon.moves do if mon.moves[i] == id then return true end end
  return false
end

-- ========== Evolutions ==========
-- niveau minimal pour rencontrer une espece evoluee (pierre = 30, echange = 40)
M.minLvl = {}
for id = 1, #R do
  for _, e in ipairs(D.species[id].evo) do
    local need = e.lvl or (e.shed and 20) or 30
    if e.trade then need = 40 end
    if e.item and not e.trade then need = 30 end
    if not M.minLvl[e.to] or need < M.minLvl[e.to] then M.minLvl[e.to] = need end
  end
end
-- ========== Heure locale (horloge de l'addon + evolutions jour / nuit) ==========
-- Une seule source : l'heure locale du PC (date), pour que l'icone de l'horloge et Mentali / Noctali concordent.
-- Jour : 6 h - 17 h 59 ; nuit : 18 h - 5 h 59.
function M.ClockHM()
  local ok, s = pcall(date, "%H:%M")
  if ok and type(s) == "string" then return s end
  return "--:--"
end
function M.LocalHour()
  local ok, s = pcall(date, "%H")
  local h = ok and tonumber(s) or nil
  return h or 12
end
function M.IsNight()
  local h = M.LocalHour()
  return h < 6 or h >= 18
end
function M.TimeOfDay() return M.IsNight() and "night" or "day" end

-- ========== Bonheur (evolutions par bonheur, gen. 2) ==========
-- Compteur 0-255 par Pokemon (m.happy), 70 au depart comme en gen. 2.
-- +3 par niveau gagne (GainExp : tout gain d'XP, combats pendant les vols compris ; pas de Super Bonbon dans PokeFly),
-- +2 par combat gagne (sauvage / dresseur / arene / ligue) pour chaque membre de l'equipe non K.O., -1 quand il est K.O. Hors PvP.
M.HAPPY_START = 70
M.HAPPY_PER_LEVEL = 3      -- +3 par niveau gagne
M.HAPPY_PER_WIN = 2        -- +2 par combat gagne (equipe non K.O.)
M.HAPPY_KO = -1            -- -1 quand le Pokemon est K.O.
M.HAPPY_MARK = 220         -- repere de la jauge (seuil d'Evoli -> Mentali / Noctali et de Pichu)
function M.Happy(m) return m.happy or M.HAPPY_START end
function M.AddHappy(m, n)
  if not m then return end
  local ok = m.sig ~= nil and M.MonOK and M.MonOK(m)
  m.happy = math.max(0, math.min(255, M.Happy(m) + n))
  if ok then M.Sign(m) end
end


-- Pokemon possede de cette espece ayant le plus de bonheur (Pokedex) ; nil si aucun
function M.BestOwned(sp)
  local best
  for _, m in ipairs(M.P.box) do
    if m.sp == sp and (not best or M.Happy(m) > M.Happy(best)) then best = m end
  end
  return best
end

-- humeur (textes facon jeux)
function M.HappyMood(h)
  if h >= 255 then return "Il vous adore !"
  elseif h >= 200 then return "Il est très heureux"
  elseif h >= 150 then return "Il est heureux"
  elseif h >= 100 then return "Il t'apprécie"
  elseif h >= 50 then return "Il est neutre"
  else return "Il ne t'aime pas trop" end
end
-- couleur de la jauge : gris < 150, rose 150-219, dore 220+
function M.HappyColor(h)
  if h >= 220 then return 1.00, 0.82, 0.25
  elseif h >= 150 then return 1.00, 0.50, 0.70
  else return 0.55, 0.55, 0.60 end
end
-- seuil de bonheur de la premiere evolution par bonheur de l'espece (nil si aucune)
function M.HappyNeed(sp)
  local ev = D.species[sp] and D.species[sp].evo
  local best
  for _, e in ipairs(ev or {}) do
    if e.happy and (not best or e.happy < best) then best = e.happy end
  end
  return best
end

-- une evolution "e" est-elle possible maintenant pour ce Pokemon ?
local function EvoOk(e, mon, leveled)
  if e.trade then
    -- echange : remplace par le niveau 40 (le Fil de Liaison est un objet)
    return mon.lvl >= (e.lvl or 40)
  end
  if e.item and not e.lvl then return false end          -- pierre : objet uniquement
  if e.shed then return false end                        -- V8 : Munja nait de l'evolution de Ningale (M.ShedCheck)
  if e.happy then
    if M.Happy(mon) < e.happy then return false end
    if e.time and e.time ~= M.TimeOfDay() then return false end
    return true
  end
  if e.lvl then
    if mon.lvl < e.lvl then return false end
    -- V8 : Chenipotte -> Armulys (split 0) ou Blindalys (split 1) selon la parite de la somme des DV (fixe pour un Pokemon)
    if e.split and M.SplitOf(mon) ~= e.split then return false end
    if e.stat then
      local st = M.Stats(mon)
      if e.stat == "atk" and not (st.atk > st.def) then return false end
      if e.stat == "def" and not (st.atk < st.def) then return false end
      if e.stat == "eq" and st.atk ~= st.def then return false end
    end
    return true
  end
  return false
end
M.EvoOk = EvoOk
function M.SplitOf(mon)
  local dv = mon.dv or { 0, 0, 0, 0 }
  return ((dv[1] or 0) + (dv[2] or 0) + (dv[3] or 0) + (dv[4] or 0)) % 2
end

-- evolution par niveau (echange : niveau 40 ; bonheur ; Debugant selon Attaque / Defense)
-- leveled = true si le Pokemon vient de gagner un niveau (les evolutions par bonheur ne sont proposees qu'a ce moment-la,
-- comme en gen. 2, et apres une annulation seulement au niveau suivant)
function M.LevelEvo(mon, leveled)
  for _, e in ipairs(D.species[mon.sp].evo) do
    if EvoOk(e, mon) then
      return e.to
    end
  end
  return nil
end
function M.ItemEvo(mon, key)
  for _, e in ipairs(D.species[mon.sp].evo) do
    if e.item == key then return e.to end
  end
  return nil
end
local STAT_EVO_FR = { atk = "Attaque > Défense", def = "Attaque < Défense", eq = "Attaque = Défense" }
function M.EvoText(sp)
  local ev = D.species[sp].evo
  if #ev == 0 then return "Pas d'évolution" end
  local parts = {}
  for _, e in ipairs(ev) do
    local name = R[e.to].name
    if e.shed then
      parts[#parts + 1] = name .. " (en plus, à l'évolution : place libre dans l'équipe + une Poké Ball)"
    elseif e.split then
      parts[#parts + 1] = name .. " (niv. " .. e.lvl .. ", selon les DV)"
    elseif e.trade then
      parts[#parts + 1] = name .. " (échange : niv. 40 ou Fil de Liaison)"
    elseif e.happy then
      parts[#parts + 1] = name .. " (bonheur " .. e.happy .. (e.time == "day" and ", de jour" or (e.time == "night" and ", de nuit" or "")) .. ", en montant de niveau)"
    elseif e.stat then
      parts[#parts + 1] = name .. " (niv. " .. e.lvl .. ", " .. STAT_EVO_FR[e.stat] .. ")"
    elseif e.item then
      parts[#parts + 1] = name .. " (" .. (M.ItemByKey(e.item) or {}).name .. ")"
    else
      parts[#parts + 1] = name .. " (niv. " .. e.lvl .. ")"
    end
  end
  return "Évolue en " .. table.concat(parts, ", ")
end

-- ========== Objets ==========
M.itemByKey = {}
for _, it in ipairs(W.items) do M.itemByKey[it.key] = it end
function M.ItemByKey(k) return M.itemByKey[k] end

-- ========== Profil / sauvegarde ==========
local function DeepCopy(t)
  if type(t) ~= "table" then return t end
  local r = {}
  for k, v in pairs(t) do r[k] = DeepCopy(v) end
  return r
end
M.DeepCopy = DeepCopy

function M.NewProfile()
  return {
    v = M.DBVERSION, box = {}, team = {}, nextUid = 1, money = 3000,
    dex = { seen = {}, caught = {}, shiny = {} },
    bag = { pokeball = 5, potion = 3 },
    badges = {}, league = { step = 0, wins = 0, hall = {} },
    -- V8 : Hoenn (badges et Ligue separes) et version jouee (rubis / saphir / emeraude)
    badgesH = {}, leagueH = { step = 0, wins = 0, hall = {} }, version = "emeraude", bonusH = {},
    stats = { wins = 0, losses = 0, caught = 0, evolved = 0, pvpWins = 0, pvpLosses = 0, shinies = 0, wildDefeated = 0, trainersWon = 0 },
    pending = {},
    adv = {
      chapter = 1,
      world = "bourgpalette",
      autoSync = true,
      trainers = {},
      chests = {},
      rivals = {},
      claimedRanks = {},
      partnerUid = nil,
      pos = {},
      starterChosen = false,
      visited = { bourgpalette = true },
      quickCatch = 0,
    },
  }
end

local function FixMon(m)
  m.lvl = math.max(1, math.min(100, tonumber(m.lvl) or 5))
  m.dv = m.dv or { 8, 8, 8, 8 }
  m.moves = m.moves or M.MovesAt(m.sp, m.lvl)
  m.pp = m.pp or {}
  for i = 1, #m.moves do
    local d = D.moves[m.moves[i]]
    if m.pp[i] == nil and d then m.pp[i] = d.pp end
  end
  local st = M.Stats(m)
  if m.hp == nil or m.hp > st.hp then m.hp = st.hp end
  m.xp = m.xp or M.ExpFor(D.species[m.sp].gr, m.lvl)
end

function M.FixProfile(p)
  local n = M.NewProfile()
  for k, v in pairs(n) do
    if p[k] == nil then p[k] = v end
  end
  for k, v in pairs(n.dex) do if p.dex[k] == nil then p.dex[k] = v end end
  for k, v in pairs(n.league) do if p.league[k] == nil then p.league[k] = v end end
  if type(p.leagueH) ~= "table" then p.leagueH = DeepCopy(n.leagueH) end
  for k, v in pairs(n.leagueH) do if p.leagueH[k] == nil then p.leagueH[k] = DeepCopy(v) end end
  if type(p.badgesH) ~= "table" then p.badgesH = {} end
  if type(p.bonusH) ~= "table" then p.bonusH = {} end
  if not M.VersionName(p.version) then p.version = "emeraude" end
  for k, v in pairs(n.stats) do if p.stats[k] == nil then p.stats[k] = v end end
  local valid = {}
  for i = #p.box, 1, -1 do
    local m = p.box[i]
    if type(m) ~= "table" or not D.species[m.sp or 0] then
      table.remove(p.box, i)
    else
      FixMon(m)
      if not m.uid then m.uid = p.nextUid p.nextUid = p.nextUid + 1 end
      if m.uid >= p.nextUid then p.nextUid = m.uid + 1 end
      valid[m.uid] = true
    end
  end
  for i = #p.team, 1, -1 do
    if not valid[p.team[i]] then table.remove(p.team, i) end
  end
  while #p.team > 6 do table.remove(p.team) end
  -- v6.0 : shinyCaught[id] = especes capturees en chromatique ; reprise depuis l'ancien dex.shiny et les chromatiques possedes
  p.shinyCaught = p.shinyCaught or {}
  for id, v in pairs(p.dex.shiny or {}) do if v then p.shinyCaught[id] = true end end
  for _, m in ipairs(p.box) do if m.shiny then p.shinyCaught[m.sp] = true end end
  -- v6.1 : bonheur borne 0-255 ; une evolution par bonheur en attente (proposee par la v6.0 sans niveau gagne, ou
  -- Evoli -> Mentali / Noctali dont le seuil passe de 160 a 220) est retiree si ses conditions ne sont plus remplies.
  local byUid = {}
  for _, m in ipairs(p.box) do
    if m.happy ~= nil then m.happy = math.max(0, math.min(255, math.floor(m.happy))) end
    byUid[m.uid] = m
  end
  p.pending = p.pending or {}
  for i = #p.pending, 1, -1 do
    local e = p.pending[i]
    if e.k == "evo" then
      local m = byUid[e.uid]
      if m then
        local entry
        for _, x in ipairs(D.species[m.sp].evo) do if x.to == e.to then entry = x end end
        if not entry then table.remove(p.pending, i)
        elseif entry.happy and M.Happy(m) < entry.happy then table.remove(p.pending, i) end
      end
    end
  end
  if type(p.adv) ~= "table" then p.adv = DeepCopy(n.adv) end
  for k, v in pairs(n.adv) do if p.adv[k] == nil then p.adv[k] = DeepCopy(v) end end
  if #p.box > 0 then p.adv.starterChosen = true end
  p.v = M.DBVERSION
  return p
end

-- Charge / migre les SavedVariables propres a PokeFly 2.0 (le lien avec PokeFly est dans Core\Sauvegarde.lua)
function M.Init()
  if type(PokeFly2DB) ~= "table" then PokeFly2DB = {} end
  if type(PokeFly2CharDB) ~= "table" then PokeFly2CharDB = {} end
  local db = PokeFly2DB
  if not db.v then db.v = M.DBVERSION end
  if db.speed ~= 1 and db.speed ~= 2 and db.speed ~= 4 then db.speed = 1 end
  if db.quality ~= 1 and db.quality ~= 2 and db.quality ~= 3 and db.quality ~= 4 then db.quality = 3 end
  if db.autoTaxi == nil then db.autoTaxi = true end
  if db.musicOn == nil then db.musicOn = true end
  if type(PokeFly2CharDB.profile) ~= "table" then PokeFly2CharDB.profile = M.NewProfile() end
  M.FixProfile(PokeFly2CharDB.profile)
  M.SecureProfile(PokeFly2CharDB.profile)
  if type(db.account) == "table" then M.FixProfile(db.account) M.SecureProfile(db.account) end
  M.UseProfile()
  return M.P
end

function M.UseProfile()
  if PokeFly2DB.useAccount then
    if type(PokeFly2DB.account) ~= "table" then
      PokeFly2DB.account = M.FixProfile(DeepCopy(PokeFly2CharDB.profile))
      M.SecureProfile(PokeFly2DB.account)
    end
    M.P = PokeFly2DB.account
  else
    M.P = PokeFly2CharDB.profile
  end
  return M.P
end

-- bascule sauvegarde par personnage <-> compte (rien n'est supprime)
function M.SetAccountWide(on)
  PokeFly2DB.useAccount = on and true or false
  return M.UseProfile()
end

function M.HasStarter() return #M.P.box > 0 end

function M.ByUid(uid)
  for _, m in ipairs(M.P.box) do if m.uid == uid then return m end end
  return nil
end
function M.TeamMons()
  local r = {}
  for _, uid in ipairs(M.P.team) do
    local m = M.ByUid(uid)
    if m then r[#r + 1] = m end
  end
  return r
end
function M.InTeam(uid)
  for i, u in ipairs(M.P.team) do if u == uid then return i end end
  return nil
end
function M.TeamAvg()
  local t = M.TeamMons()
  if #t == 0 then return 5 end
  local s = 0
  for _, m in ipairs(t) do s = s + m.lvl end
  return s / #t
end
function M.TeamMax()
  local mx = 1
  for _, m in ipairs(M.TeamMons()) do if m.lvl > mx then mx = m.lvl end end
  return mx
end

function M.SetSeen(id) M.P.dex.seen[id] = true end
function M.SetCaught(id, shiny)
  M.P.dex.seen[id] = true
  M.P.dex.caught[id] = true
  if shiny then
    M.P.dex.shiny[id] = true
    M.P.shinyCaught = M.P.shinyCaught or {}
    M.P.shinyCaught[id] = true
  end
end
-- v6.0 : espece deja capturee en chromatique (etoile du Pokedex)
function M.ShinyCaught(id)
  local P = M.P
  if not P then return false end
  return ((P.shinyCaught and P.shinyCaught[id]) or (P.dex and P.dex.shiny and P.dex.shiny[id])) and true or false
end
function M.DexCount()
  local s, c = 0, 0
  for i = 1, #R do
    if M.P.dex.seen[i] then s = s + 1 end
    if M.P.dex.caught[i] then c = c + 1 end
  end
  return s, c
end

-- nouveau Pokemon (dv = DV gen. 1 0-15 ; dresseurs : 9/8/8/8 comme en gen. 1)
function M.NewMon(sp, lvl, opts)
  opts = opts or {}
  local dv = opts.dv
  if not dv then dv = { math.random(0, 15), math.random(0, 15), math.random(0, 15), math.random(0, 15) } end
  local m = { sp = sp, lvl = lvl, dv = dv, shiny = opts.shiny or nil, xp = M.ExpFor(D.species[sp].gr, lvl) }
  m.moves = M.MovesAt(sp, lvl)
  m.pp = {}
  for i = 1, #m.moves do m.pp[i] = D.moves[m.moves[i]].pp end
  m.hp = M.Stats(m).hp
  m.met = opts.met
  if time then m.t = time() end
  return m
end

-- ajoute au PC (et a l'equipe s'il reste une place)
function M.AddMon(m)
  local P = M.P
  m.uid = P.nextUid
  P.nextUid = P.nextUid + 1
  P.box[#P.box + 1] = m
  if #P.team < 6 then P.team[#P.team + 1] = m.uid end
  M.SetCaught(m.sp, m.shiny)
  -- v6.4 : signature (Pokemon cree par le jeu ; un Pokemon marque « Code secret » ou impossible n'est jamais signe)
  if not M.Implausible(m) then M.Sign(m, P) else m.sig = nil end
  return m
end

-- ========== v6.4 : integrite des Pokemon (anti-triche) ==========
-- Chaque Pokemon cree ou modifie par le jeu recoit une signature (m.sig) : empreinte a cle secrete (privee, dans l'addon)
-- sur espece, niveau, XP, DV, attaques, chromatique, bonheur, numero (uid) et identifiant de la sauvegarde (p.sid).
-- Un Pokemon ajoute ou retouche hors du jeu (addon, /run, fichier SavedVariables) n'a pas de signature valide :
-- il est « non vérifié » (marque dans le PC, interdit en PvP). Les changements legitimes (capture, starter, XP / niveaux,
-- attaques, evolution, bonheur) re-signent le Pokemon, seulement s'il etait deja valide (un Pokemon trafique ne se « blanchit » pas).
M.SIGV = 1
-- fonctions de base copiees au chargement : un addon ou un /run qui les remplacerait ensuite ne voit pas passer la cle
local sbyte, sformat, schar, tconcat, mfloor = string.byte, string.format, string.char, table.concat, math.floor
local SIGK = (function()
  local t, s = { 83, 17, 201, 66, 140, 9, 250, 33, 118, 77, 5, 190, 61, 222, 144, 39, 92, 171, 13, 230 }, {}
  for i = 1, #t do s[i] = schar((t[i] * 13 + i * 29 + 101) % 256) end
  return tconcat(s)
end)()
-- empreinte 2 x 31 bits (produits < 2^53 : exact en Lua 5.1, sans bibliotheque bit)
local function Digest(s)
  local a, b = 1234567, 7654321
  for i = 1, #s do
    local c = sbyte(s, i)
    a = (a * 1664525 + c + i) % 2147483629
    b = (b * 2097143 + c * 31 + 7) % 2147483587
  end
  return sformat("%08x%08x", a, b)
end
local function SigPayload(sp, lvl, xp, dv, moves, shiny, happy, uid, sid)
  return tconcat({ "PF64", tostring(sid), tostring(uid), tostring(sp), tostring(lvl), tostring(xp),
    tostring(dv and dv[1]), tostring(dv and dv[2]), tostring(dv and dv[3]), tostring(dv and dv[4]),
    tconcat(moves or {}, "."), shiny and "1" or "0", tostring(happy or M.HAPPY_START) }, "|")
end
local function SigOf(sp, lvl, xp, dv, moves, shiny, happy, uid, sid)
  local pl = SigPayload(sp, lvl, xp, dv, moves, shiny, happy, uid, sid)
  return Digest(SIGK .. pl .. SIGK .. Digest(pl .. SIGK))
end
M.SigOf = SigOf

local dupMon = setmetatable({}, { __mode = "k" })   -- Pokemon dont le numero (uid) existe deja (copie)
local function NewSid()
  local t = (time and time()) or 0
  return sformat("%x%04x%04x", t, math.random(0, 65535), math.random(0, 65535))
end

local function IsInt(x) return type(x) == "number" and x == mfloor(x) end
-- valeurs impossibles ou marques de triche ; renvoie le motif (texte) ou nil
function M.Implausible(m)
  if type(m) ~= "table" then return "donnée invalide" end
  if m.cheat or m.met == "Code secret" then return "marqué « Code secret » (addon de triche)" end
  local sd = D.species[m.sp]
  if not IsInt(m.sp) or not sd then return "espèce inconnue" end
  if not IsInt(m.lvl) or m.lvl < 1 or m.lvl > 100 then return "niveau impossible (" .. tostring(m.lvl) .. ")" end
  if type(m.dv) ~= "table" then return "DV absents" end
  for i = 1, 4 do
    local d = m.dv[i]
    if not IsInt(d) or d < 0 or d > 15 then return "DV impossibles" end
  end
  if type(m.moves) ~= "table" or #m.moves < 1 or #m.moves > 4 then return "attaques impossibles" end
  local seen = {}
  for i = 1, #m.moves do
    local id = m.moves[i]
    if not D.moves[id] or seen[id] then return "attaques impossibles" end
    seen[id] = true
  end
  local xp = m.xp
  if type(xp) ~= "number" or xp < 0 or xp > M.ExpFor(sd.gr, 100) then return "XP impossible" end
  if m.lvl > 2 and xp < M.ExpFor(sd.gr, m.lvl - 1) then return "XP trop basse pour le niveau " .. m.lvl end
  if m.happy ~= nil and (type(m.happy) ~= "number" or m.happy < 0 or m.happy > 255) then return "bonheur impossible" end
  if not IsInt(m.uid) then return "numéro absent" end
  return nil
end

-- signe m (Pokemon de la sauvegarde p, active par defaut)
function M.Sign(m, p)
  p = p or M.P
  if not p or not p.sid then return end
  m.sig = SigOf(m.sp, m.lvl, m.xp, m.dv, m.moves, m.shiny, m.happy, m.uid, p.sid)
end
local function Sign(m, p) M.Sign(m, p) end

-- nil = verifie ; sinon motif « non vérifié »
function M.MonProblem(m, p)
  p = p or M.P
  local bad = M.Implausible(m)
  if bad then return bad end
  if not p or not p.sid or m.sig ~= SigOf(m.sp, m.lvl, m.xp, m.dv, m.moves, m.shiny, m.happy, m.uid, p.sid) then
    return "signature invalide (ajouté ou modifié hors du jeu)"
  end
  if dupMon[m] then return "doublon d'un autre Pokémon" end
  return nil
end
function M.MonOK(m, p) return M.MonProblem(m, p) == nil end

-- chargement : identifiant de sauvegarde, migration 6.3 -> 6.4 (signature une seule fois), doublons
function M.SecureProfile(p)
  local migrate = (p.sigv == nil)
  if migrate then
    -- une sauvegarde deja signee dont on a efface la marque de migration : on ne re-signe rien (tentative de blanchiment)
    for _, m in ipairs(p.box) do if type(m) == "table" and m.sig then migrate = false p.sigTamper = true end end
  end
  if not p.sid then p.sid = NewSid() end
  local byUid = {}
  local flagged = 0
  for _, m in ipairs(p.box) do
    if byUid[m.uid] then dupMon[m] = true end
    byUid[m.uid] = true
    if migrate and not M.Implausible(m) and not dupMon[m] then Sign(m, p) end
    if M.MonProblem(m, p) then flagged = flagged + 1 end
  end
  if migrate then p.migrated64 = (time and time()) or 0 end
  p.sigv = M.SIGV
  p.flagged = flagged
  return flagged
end

-- equipe : liste des Pokemon non verifies { { m =, why = } }
function M.TeamProblems()
  local r = {}
  for _, m in ipairs(M.TeamMons()) do
    local why = M.MonProblem(m)
    if why then r[#r + 1] = { m = m, why = why } end
  end
  return r
end

-- ===== Validation d'un Pokemon recu en PvP (calcul local, rien n'est cru sur parole) =====
-- attaques permises : apprises par l'espece ou une pre-evolution jusqu'a ce niveau
function M.MoveLegal(sp, lvl, id)
  local guard, cur = 0, sp
  while cur and D.species[cur] and guard < 5 do
    local learn = D.species[cur].learn
    for i = 1, #learn, 2 do
      if learn[i + 1] == id and learn[i] <= lvl then return true end
    end
    cur = D.species[cur].from
    guard = guard + 1
  end
  return false
end
-- niveau maximal plausible selon les badges : 0 badge -> 70, +4 par badge, 8 badges -> 100 (large : on peut monter
-- de niveau pendant les vols sans faire les arenes ; le vrai controle est la signature)
function M.PvPLevelCap(badges)
  badges = math.max(0, math.min(8, tonumber(badges) or 0))
  return math.min(100, 70 + 4 * badges)
end
-- x = { sp, lvl, dv, moves, shiny, xp, happy, uid, sid, sig } ; renvoie le motif ou nil
function M.ValidateRemote(x, badges)
  local bad = M.Implausible({ sp = x.sp, lvl = x.lvl, dv = x.dv, moves = x.moves, xp = x.xp, happy = x.happy, uid = x.uid })
  if bad then return bad end
  local cap = M.PvPLevelCap(badges)
  if x.lvl > cap then return "niveau " .. x.lvl .. " impossible avec " .. tostring(badges or 0) .. " badge(s) (max " .. cap .. ")" end
  for _, id in ipairs(x.moves) do
    if not M.MoveLegal(x.sp, x.lvl, id) then
      return "attaque « " .. tostring(D.moves[id] and D.moves[id].n or id) .. " » impossible pour cette espèce au niveau " .. x.lvl
    end
  end
  if type(x.sid) ~= "string" or x.sig ~= SigOf(x.sp, x.lvl, x.xp, x.dv, x.moves, x.shiny, x.happy, x.uid, x.sid) then
    return "signature invalide (Pokémon créé ou modifié hors du jeu)"
  end
  return nil
end

-- PvP v6.4 : « espece,niveau,dv1.dv2.dv3.dv4,a1.a2.a3.a4,chromatique,xp,bonheur,uid,sid,signature »
-- (plus aucune stat envoyee : le receveur les recalcule a partir de l'espece, du niveau et des DV)
function M.PackMon(m)
  return table.concat({ m.sp, m.lvl, table.concat(m.dv, "."), table.concat(m.moves, "."), m.shiny and 1 or 0,
    m.xp, m.happy or M.HAPPY_START, m.uid, M.P.sid, m.sig or "-" }, ",")
end
function M.UnpackMon(s)
  local f = {}
  for x in string.gmatch(s or "", "[^,]+") do f[#f + 1] = x end
  if #f < 10 then return nil end
  local dv, moves = {}, {}
  for x in string.gmatch(f[3], "[^%.]+") do dv[#dv + 1] = tonumber(x) end
  for x in string.gmatch(f[4], "[^%.]+") do moves[#moves + 1] = tonumber(x) end
  return { sp = tonumber(f[1]), lvl = tonumber(f[2]), dv = dv, moves = moves, shiny = f[5] == "1",
    xp = tonumber(f[6]), happy = tonumber(f[7]), uid = tonumber(f[8]), sid = f[9], sig = f[10] }
end

function M.GiveStarter(sp)
  if M.HasStarter() then return nil end
  local m = M.NewMon(sp, 5, { met = "Starter" })
  M.AddMon(m)
  M.P.starter = sp
  return m
end

function M.HealMon(m)
  local st = M.Stats(m)
  m.hp = st.hp
  m.st = nil
  m.slp = nil
  for i = 1, #m.moves do m.pp[i] = D.moves[m.moves[i]].pp end
end
function M.HealTeam()
  for _, m in ipairs(M.TeamMons()) do M.HealMon(m) end
end

-- ========== XP / niveaux / attaques ==========
-- ev = liste d'evenements { k = "lvl" | "learn" | "ask" | "full", ... } (journal de combat)
function M.LearnMove(m, id, slot, ev)
  local d = D.moves[id]
  if M.Knows(m, id) then return end
  if not slot and #m.moves < 4 then slot = #m.moves + 1 end
  if slot then
    local ok = M.MonOK(m)
    m.moves[slot] = id
    m.pp[slot] = d.pp
    if ok then M.Sign(m) end
    if ev then ev[#ev + 1] = { k = "learn", mon = m, move = id } end
  else
    M.P.pending[#M.P.pending + 1] = { k = "learn", uid = m.uid, move = id }
    if ev then ev[#ev + 1] = { k = "ask", mon = m, move = id } end
  end
end

function M.GainExp(m, amount, ev)
  local ok = M.MonOK(m)
  M.GainExpRaw(m, amount, ev)
  if ok then M.Sign(m) end
end
function M.GainExpRaw(m, amount, ev)
  local gr = D.species[m.sp].gr
  m.xp = m.xp + amount
  local cap = M.ExpFor(gr, 100)
  if m.xp > cap then m.xp = cap end
  while m.lvl < 100 and m.xp >= M.ExpFor(gr, m.lvl + 1) do
    local old = M.Stats(m)
    m.lvl = m.lvl + 1
    local h0 = M.Happy(m)
    M.AddHappy(m, M.HAPPY_PER_LEVEL)
    local new = M.Stats(m)
    if m.hp > 0 then m.hp = math.min(new.hp, m.hp + (new.hp - old.hp)) end
    if ev then ev[#ev + 1] = { k = "lvl", mon = m, lvl = m.lvl, happy = M.Happy(m) - h0 } end
    for _, id in ipairs(M.LearnedAt(m.sp, m.lvl)) do M.LearnMove(m, id, nil, ev) end
  end
end

-- XP gen. 1 : floor(base * niveau / 7) / participants, x1,5 contre un dresseur ; puis le coup de pouce de PokeFly 2.0
M.XP_TAUX = 3
function M.ExpYield(sp, lvl, n, trainer)
  local e = math.floor(D.species[sp].xp * lvl / 7)
  e = math.floor(e / math.max(1, n or 1))
  if trainer then e = math.floor(e * 1.5) end
  return math.max(1, e) * M.XP_TAUX
end

-- evolue m en "to" (garde les degats ; nouvelles attaques du niveau actuel)
function M.Evolve(m, to, ev)
  local ok = M.MonOK(m)
  local from = m.sp
  M.EvolveRaw(m, to, ev)
  if ok then M.Sign(m) end
  return M.ShedCheck(m, from, to, ok)
end
-- V8 : Ningale -> Ninjask fait aussi naitre Munja si l'equipe a une place libre et le sac une Poke Ball (consommee),
-- comme dans les jeux. Munja reprend le niveau et les DV de Ningale ; il n'est signe que si Ningale etait verifie.
function M.ShedCheck(m, from, to, ok)
  if from ~= M.NINCADA or to ~= M.NINJASK then return nil end
  if #M.P.team >= 6 or M.BagCount("pokeball") <= 0 then return nil end
  M.BagAdd("pokeball", -1)
  local s = M.NewMon(M.SHEDINJA, m.lvl, { dv = { m.dv[1], m.dv[2], m.dv[3], m.dv[4] }, met = "Mue de " .. R[from].name, shiny = m.shiny })
  s.xp = m.xp
  if m.cheat then s.cheat = true end
  if m.cheatEdit then s.cheatEdit = true end
  M.AddMon(s)
  if not ok or s.cheat or s.cheatEdit then s.sig = nil end
  return s
end
function M.EvolveRaw(m, to, ev)
  local old = M.Stats(m)
  m.sp = to
  local new = M.Stats(m)
  if m.hp > 0 then m.hp = math.min(new.hp, m.hp + (new.hp - old.hp)) end
  M.SetCaught(to, m.shiny)
  M.P.stats.evolved = M.P.stats.evolved + 1
  for _, id in ipairs(M.LearnedAt(to, m.lvl)) do M.LearnMove(m, id, nil, ev) end
end

-- evolutions en attente apres un combat (une par Pokemon)
-- mons = Pokemon ayant gagne un niveau pendant le combat. v6.1 : les evolutions par bonheur (Evoli -> Mentali / Noctali, bebes...)
-- ne sont proposees qu'a ce moment-la, comme en gen. 2 (montee de niveau) ; jamais en fin de combat sans niveau gagne.
function M.QueueLevelEvos(mons)
  local list = {}
  for _, m in ipairs(mons or {}) do list[#list + 1] = m end
  for _, m in ipairs(list) do
    local to = M.LevelEvo(m)
    -- v5.3 : evolution annulee -> reportee jusqu'au prochain niveau gagne (m.evoDeferLvl = niveau au moment de l'annulation)
    if to and m.evoDeferLvl and m.lvl <= m.evoDeferLvl then to = nil end
    if to and m.uid then
      local dup = false
      for _, p in ipairs(M.P.pending) do if p.k == "evo" and p.uid == m.uid then dup = true end end
      if not dup then table.insert(M.P.pending, 1, { k = "evo", uid = m.uid, to = to }) end
    end
  end
end

-- ========== Capture (formule gen. 1, Rouge / Bleu) ==========
-- renvoie capture (bool), secousses (0-3)
function M.TryCatch(ball, maxhp, hp, status, cr)
  if ball.master then return true, 3 end
  local N = M.Rint(0, ball.ballMax)
  local S = 0
  if status == "slp" or status == "frz" then S = 25 elseif status then S = 12 end
  local f = math.floor(math.floor(maxhp * 255 / ball.ballF) / math.max(1, math.floor(hp / 4)))
  if f > 255 then f = 255 end
  if N < S then return true, 3 end
  if N - S <= cr then
    if f >= M.Rint(0, 255) then return true, 3 end
  end
  -- secousses (affichage) : X = cr * 100 / ballMax ; Y = X * f / 255 + bonus statut
  local X = math.floor(cr * 100 / ball.ballMax)
  local Y = math.floor(X * f / 255)
  if status == "slp" or status == "frz" then Y = Y + 10 elseif status then Y = Y + 5 end
  local shakes = 3
  if Y < 10 then shakes = 0 elseif Y < 30 then shakes = 1 elseif Y < 70 then shakes = 2 end
  return false, shakes
end

-- ========== Zones et rencontres ==========
local ACC = {
  ["à"] = "a", ["â"] = "a", ["ä"] = "a", ["é"] = "e", ["è"] = "e", ["ê"] = "e", ["ë"] = "e", ["î"] = "i", ["ï"] = "i",
  ["ô"] = "o", ["ö"] = "o", ["ù"] = "u", ["û"] = "u", ["ü"] = "u", ["ç"] = "c", ["À"] = "a", ["Â"] = "a", ["É"] = "e",
  ["È"] = "e", ["Ê"] = "e", ["Î"] = "i", ["Ô"] = "o", ["Û"] = "u", ["Ç"] = "c",
}
function M.Norm(s)
  s = tostring(s or "")
  s = s:gsub("[\195][\128-\191]", function(c) return ACC[c] or "" end)
  s = s:gsub("\226\128[\152\153]", " ")
  s = string.lower(s)
  s = s:gsub("[^%w]+", " ")
  s = s:gsub("^ +", ""):gsub(" +$", "")
  return s
end
local zoneCache = {}
function M.ZoneFor(name)
  local n = M.Norm(name)
  if zoneCache[n] then return zoneCache[n] end
  local best = W.defaultZone
  if n ~= "" then
    for _, z in ipairs(W.zones) do
      for _, k in ipairs(z.keys) do
        if string.find(n, k, 1, true) then best = z break end
      end
      if best ~= W.defaultZone then break end
    end
  end
  zoneCache[n] = best
  return best
end
function M.IsWaterSub(sub)
  local n = " " .. M.Norm(sub) .. " "
  if n == "  " then return false end
  for _, w in ipairs(W.waterWords) do
    if string.find(n, " " .. w .. " ", 1, true) then return true end
  end
  return false
end

-- poids de chaque espece pour une zone
function M.ZoneWeights(zone, water, lvl)
  local wts, total = {}, 0
  local sig = {}
  for _, id in ipairs(zone.sig or {}) do sig[id] = true end
  for id = 1, #R do
    local w = 0
    for _, t in ipairs(R[id].types) do
      local x = zone.w[t] or 0.15
      if water and t == "Water" then x = math.max(x, 3) * 1.6 end
      if x > w then w = x end
    end
    if sig[id] then w = w * 4 end
    if W.rare[id] then w = w * 0.25 end
    if W.legend[id] then
      w = 0
    end
    for _, lid in ipairs(W.legend2 or {}) do if lid == id then w = 0 end end
    for _, lid in ipairs(W.legend3 or {}) do if lid == id then w = 0 end end
    if W.nowild and W.nowild[id] then w = 0 end
    wts[id] = w
    total = total + w
  end
  return wts, total
end

-- ramene a une pre-evolution si le niveau est trop bas (ex. Dracaufeu niv. 12 -> Salameche)
function M.Devolve(id, lvl)
  local guard = 0
  while M.minLvl[id] and lvl < M.minLvl[id] and D.species[id].from and D.species[D.species[id].from] and guard < 4 do
    id = D.species[id].from
    guard = guard + 1
  end
  return id
end

-- tirage d'un Pokemon sauvage ; renvoie mon, zone
function M.BaseTotal(sp)
  local t = 0
  for _, v in ipairs(D.species[sp].s) do t = t + v end
  return t
end

function M.PickWild(zoneName, subName, opts)
  opts = opts or {}
  local zone = M.ZoneFor(zoneName)
  local water = zone.water and M.IsWaterSub(subName) or M.IsWaterSub(subName)
  local avg = opts.level or M.TeamAvg()
  local lvl = math.floor(avg + 0.5) + math.random(-3, avg < 12 and 0 or 1)
  if lvl < 2 then lvl = 2 elseif lvl > 100 then lvl = 100 end
  local id
  local roam = M.Roamer()
  if roam and lvl >= 30 and not opts.level and math.random(1, 150) == 1 then
    -- V8 : Latios / Latias errant (apres la Ligue de Hoenn, tant qu'il n'est pas capture), toujours niveau 40
    local m = M.NewMon(roam, 40, { shiny = opts.shiny or (math.random(1, 512) == 1), met = zone.label })
    return m, zone, water
  elseif lvl >= 50 and W.legend2 and math.random(1, 600) == 1 then
    local L = W.legend2   -- Raikou, Entei, Suicune, Lugia, Ho-Oh, Celebi
    id = L[math.random(1, #L)]
  elseif lvl >= 45 and math.random(1, 300) == 1 then
    local L = { 144, 145, 146, 150, 151 }
    id = L[math.random(1, #L)]
  else
    local wts, total = M.ZoneWeights(zone, water, lvl)
    -- en debut d'aventure, un Pokemon tres fort (Tauros, Insecateur...) est retire une fois
    for try = 1, 2 do
      local r = math.random() * total
      id = 151
      for i = 1, #R do
        r = r - wts[i]
        if r <= 0 and wts[i] > 0 then id = i break end
      end
      id = M.Devolve(id, lvl)
      if lvl >= 20 or M.BaseTotal(id) <= 430 then break end
    end
  end
  local shiny = opts.shiny or (math.random(1, 512) == 1)
  local m = M.NewMon(id, lvl, { shiny = shiny, met = zone.label })
  return m, zone, water
end

-- dresseur aleatoire : equipe de n Pokemon autour du niveau de l'equipe
function M.RandomTrainer(n, zoneName)
  local zone = M.ZoneFor(zoneName)
  local avg = M.TeamAvg()
  local wts, total = M.ZoneWeights(zone, false, avg)
  local team = {}
  for i = 1, n do
    local lvl = math.max(2, math.min(100, math.floor(avg + 0.5) + math.random(-2, 1)))
    local r = math.random() * total
    local id = 19
    for k = 1, #R do
      r = r - wts[k]
      if r <= 0 and wts[k] > 0 then id = k break end
    end
    team[i] = M.NewMon(M.Devolve(id, lvl), lvl, { dv = { 9, 8, 8, 8 } })
  end
  local name = W.trainerNames[math.random(1, #W.trainerNames)]
  return { name = name, team = team, pay = W.pay.trainer }
end

-- equipe d'un champion / du Conseil 4 a partir d'une liste { espece, niveau, ... }
function M.TrainerTeam(list)
  local team = {}
  for i = 1, #list, 2 do
    team[#team + 1] = M.NewMon(list[i], list[i + 1], { dv = { 9, 8, 8, 8 } })
  end
  return team
end
-- V8 : region = nil (Kanto) ou "hoenn" ; kind = gym / league / bonus (Hoenn : Pierre Rochard en Emeraude)
local hoennCache = {}
local function HoennEntry(list, idx, ver)
  local src = list and list[idx]
  if not src then return nil end
  local key = tostring(list) .. idx .. ver
  if hoennCache[key] then return hoennCache[key] end
  local part = (ver == "emeraude") and (src.e or src.rs) or (src.rs or src.e)
  local g = {}
  for k, v in pairs(src) do if k ~= "rs" and k ~= "e" then g[k] = v end end
  for k, v in pairs(part or {}) do g[k] = v end
  g.region = "hoenn"
  hoennCache[key] = g
  return g
end
function M.GymInfo(kind, idx, region)
  if region == "hoenn" then
    local H = W.hoenn
    local list = (kind == "gym" and H.gyms) or (kind == "bonus" and H.bonus) or H.league
    return HoennEntry(list, idx, M.Version())
  end
  if kind == "gym" then return W.gyms[idx] end
  return W.league[idx]
end
function M.GymTeamList(kind, idx, region)
  local g = M.GymInfo(kind, idx, region)
  if g.teams then
    return g.teams[M.P.starter or 1] or g.teams[1]
  end
  return g.team
end
function M.BadgeCount()
  local n = 0
  for i = 1, 8 do if M.P.badges[i] then n = n + 1 end end
  return n
end
function M.BadgeCountH()
  local n = 0
  for i = 1, 8 do if M.P.badgesH and M.P.badgesH[i] then n = n + 1 end end
  return n
end
-- badges annonces en PvP (plafond de niveau) : la meilleure des deux regions
function M.PvPBadges() return math.max(M.BadgeCount(), M.BadgeCountH()) end
function M.Badges(region) return region == "hoenn" and M.P.badgesH or M.P.badges end
function M.League(region) return region == "hoenn" and M.P.leagueH or M.P.league end
-- arene accessible : badge precedent obtenu ; Ligue : 8 badges
function M.GymUnlocked(i, region)
  if i == 1 then return true end
  return M.Badges(region)[i - 1] and true or false
end
-- ===== V8 : version jouee (Rubis / Saphir / Emeraude) =====
function M.VersionName(v)
  for _, x in ipairs(W.versions or {}) do if x.key == v then return x.name end end
  return nil
end
function M.Version()
  local v = M.P and M.P.version
  return M.VersionName(v) and v or "emeraude"
end
function M.SetVersion(v)
  if not M.VersionName(v) then return false end
  M.P.version = v
  return true
end
-- victoire contre un champion / la Ligue / le defi bonus ; renvoie les lignes du journal
function M.RecordGymWin(kind, idx, region, teamSp)
  local P, out = M.P, {}
  local g = M.GymInfo(kind, idx, region)
  if kind == "gym" then
    local B = M.Badges(region)
    if not B[idx] then out[#out + 1] = "Tu obtiens le " .. g.badge .. (region == "hoenn" and " (Hoenn)" or "") .. " !" end
    B[idx] = true
  elseif kind == "bonus" then
    P.bonusH[idx] = (P.bonusH[idx] or 0) + 1
    out[#out + 1] = "Tu as triomphé de " .. g.name .. " !"
  elseif kind == "league" then
    local L = M.League(region)
    local list = region == "hoenn" and W.hoenn.league or W.league
    if g.champion then
      local first = (L.wins or 0) == 0
      L.wins = (L.wins or 0) + 1
      L.step = 0
      local names = {}
      for _, sp in ipairs(teamSp or {}) do names[#names + 1] = sp end
      table.insert(L.hall, 1, { t = time and time() or 0, team = names, v = region == "hoenn" and M.Version() or nil })
      while #L.hall > 10 do table.remove(L.hall) end
      if region == "hoenn" then
        out[#out + 1] = "Tu es le nouveau Maître de la Ligue de Hoenn !"
        if first then
          M.BagAdd("masterball", 1)
          out[#out + 1] = "Tu reçois une Master Ball !"
        end
      else
        out[#out + 1] = "Tu es le nouveau Maître de la Ligue Pokémon !"
      end
    else
      L.step = idx
      out[#out + 1] = "Prochain : " .. M.GymInfo("league", idx + 1, region).name .. "."
    end
  end
  return out
end
function M.RecordGymLoss(kind, region)
  if kind == "league" then M.League(region).step = 0 end
end
-- ===== V8 : legendaires de Hoenn (sanctuaires) =====
local function Caught(sp) return M.P.dex.caught[sp] and true or false end
local LEG_NEED = {
  badges7 = function() return M.BadgeCountH() >= 7, "7 badges de Hoenn" end,
  league = function() return (M.P.leagueH.wins or 0) > 0, "Maître de la Ligue de Hoenn" end,
  regis = function()
    return (M.P.leagueH.wins or 0) > 0 and Caught(321) and Caught(369), "Ligue de Hoenn + Wailord et Relicanth capturés"
  end,
  trio = function()
    return (M.P.leagueH.wins or 0) > 0 and Caught(377) and Caught(378) and Caught(379), "Ligue de Hoenn + Regirock, Regice et Registeel"
  end,
}
-- liste des sanctuaires de la version jouee : { idx, sp, lvl, place, open, why, caught }
function M.LegendList()
  local ver, r = M.Version(), {}
  for i, L in ipairs(W.hoenn.legends) do
    local lvl = L.versions[ver]
    if lvl then
      local ok, why = LEG_NEED[L.need]()
      if ok and L.night and not M.IsNight() then ok, why = false, "seulement la nuit" end
      r[#r + 1] = { idx = i, sp = L.sp, lvl = lvl, place = L.place, open = ok and not Caught(L.sp), why = why, caught = Caught(L.sp), night = L.night }
    end
  end
  return r
end
-- Pokemon du sanctuaire i (nil si ferme dans cette version)
function M.LegendMon(i)
  local L = W.hoenn.legends[i]
  if not L then return nil end
  for _, x in ipairs(M.LegendList()) do
    if x.idx == i and x.open then return M.NewMon(L.sp, x.lvl, { shiny = math.random(1, 512) == 1, met = L.place }) end
  end
  return nil
end
-- Pokemon errant (Latios / Latias) : apres la Ligue de Hoenn, tant qu'il n'est pas capture
function M.Roamer()
  if not M.P or not M.P.leagueH or (M.P.leagueH.wins or 0) == 0 then return nil end
  local sp = W.hoenn.roamer[M.Version()]
  if not sp or Caught(sp) then return nil end
  return sp
end
-- ===== V8 : Balls de la 3e generation =====
-- renvoie la table de Ball a utiliser (ballMax / ballF) selon la situation ; ctx = { sp, level, turn, water }
local BOOST = { ballMax = 150, ballF = 8 }
local MID = { ballMax = 200, ballF = 8 }
function M.BallFor(it, ctx)
  if not it or not it.boost then return it end
  ctx = ctx or {}
  local sp = ctx.sp and R[ctx.sp]
  local b = it.boost
  local good, mid = false, false
  if b == "net" and sp then
    for _, t in ipairs(sp.types) do if t == "Water" or t == "Bug" then good = true end end
  elseif b == "nest" then
    local l = ctx.level or 100
    good, mid = l < 20, l < 30
  elseif b == "repeat" then
    good = ctx.sp and Caught(ctx.sp)
  elseif b == "timer" then
    local t = ctx.turn or 1
    good, mid = t >= 10, t >= 5
  elseif b == "dive" then
    good = ctx.water and true or false
  end
  local src = good and BOOST or (mid and MID or it)
  return { key = it.key, name = it.name, kind = "ball", ballMax = src.ballMax, ballF = src.ballF, boosted = good or mid }
end

-- ========== Sac / boutique ==========
function M.BagCount(k) return M.P.bag[k] or 0 end
function M.BagAdd(k, n)
  M.P.bag[k] = (M.P.bag[k] or 0) + (n or 1)
  if M.P.bag[k] <= 0 then M.P.bag[k] = nil end
end
function M.Buy(k, qty)
  local it = M.itemByKey[k]
  qty = qty or 1
  if not it then return false, "Objet inconnu." end
  local cost = it.price * qty
  if M.P.money < cost then return false, "Pas assez de Poké Dollars." end
  M.P.money = M.P.money - cost
  M.BagAdd(k, qty)
  return true
end

-- objet de soin sur un Pokemon (hors combat ou combat) ; o = { hp, maxhp, status } ; renvoie texte ou nil (inutile)
function M.ItemEffect(it, o)
  if it.kind == "heal" then
    if o.hp <= 0 or o.hp >= o.maxhp then return nil end
    local before = o.hp
    o.hp = math.min(o.maxhp, o.hp + it.heal)
    return "récupère " .. (o.hp - before) .. " PV"
  elseif it.kind == "revive" then
    if o.hp > 0 then return nil end
    o.hp = math.max(1, math.floor(o.maxhp / 2))
    o.status = nil
    return "est ranimé"
  elseif it.kind == "cure" then
    if not o.status then return nil end
    o.status = nil
    return "est soigné de son statut"
  end
  return nil
end
-- hors combat : applique a un Pokemon sauvegarde
function M.UseItemOnMon(k, m)
  local it = M.itemByKey[k]
  if not it or M.BagCount(k) <= 0 then return false, "Tu n'en as plus." end
  if it.kind == "stone" then
    local to = M.ItemEvo(m, k)
    if not to then return false, "Ça n'a aucun effet." end
    M.BagAdd(k, -1)
    return true, "evo", to
  end
  if it.kind == "ball" then return false, "À utiliser en combat sauvage." end
  local o = { hp = m.hp, maxhp = M.Stats(m).hp, status = m.st }
  local txt = M.ItemEffect(it, o)
  if not txt then return false, "Ça n'a aucun effet." end
  m.hp, m.st = o.hp, o.status
  if not m.st then m.slp = nil end
  M.BagAdd(k, -1)
  return true, txt
end

-- ========== Equipe / PC ==========
function M.TeamAdd(uid)
  if M.InTeam(uid) or #M.P.team >= 6 then return false end
  M.P.team[#M.P.team + 1] = uid
  return true
end
function M.TeamRemove(uid)
  local i = M.InTeam(uid)
  if not i or #M.P.team <= 1 then return false end
  table.remove(M.P.team, i)
  return true
end
function M.TeamMove(uid, dir)
  local i = M.InTeam(uid)
  if not i then return false end
  local j = i + dir
  if j < 1 or j > #M.P.team then return false end
  M.P.team[i], M.P.team[j] = M.P.team[j], M.P.team[i]
  return true
end
function M.TeamSwap(uidIn, uidOut)
  local i = M.InTeam(uidOut)
  if not i or M.InTeam(uidIn) then return false end
  M.P.team[i] = uidIn
  return true
end

-- ========== PvP : Pokemon serialise (1 message) ==========
-- "espece,niveau,pvmax,atk,def,vit,spe,m1.m2.m3.m4,chromatique"
function M.Pack(b)
  local ids = {}
  for i = 1, #b.moveIds do ids[i] = b.moveIds[i] end
  return table.concat({ b.sp, b.level, b.maxhp, b.stats.atk, b.stats.def, b.stats.spe, b.stats.spc, table.concat(ids, "."), b.shiny and 1 or 0 }, ",")
end
function M.Unpack(s)
  local f = {}
  for x in string.gmatch(s, "[^,]+") do f[#f + 1] = x end
  if #f < 9 then return nil end
  local sp = tonumber(f[1])
  if not sp or not D.species[sp] then return nil end
  local moves = {}
  for x in string.gmatch(f[8], "[^%.]+") do
    local id = tonumber(x)
    if id and D.moves[id] then moves[#moves + 1] = id end
  end
  if #moves == 0 then moves[1] = 33 end
  local lvl = math.max(1, math.min(100, tonumber(f[2]) or 50))
  return { sp = sp, lvl = lvl, maxhp = tonumber(f[3]) or 50,
    stats = { atk = tonumber(f[4]) or 50, def = tonumber(f[5]) or 50, spe = tonumber(f[6]) or 50, spc = tonumber(f[7]) or 50 },
    moves = moves, shiny = f[9] == "1" }
end

-- ========== v5.4 : prochaine evolution (ligne au-dessus du nom en combat) ==========
-- Renvoie texte, pret (bool). texte = nil si l'espece n'evolue plus.
--   niveau   : "→ Herbizarre (N.16)"
--   pierre   : "→ Raichu (Pierre Foudre)"
--   echange  : "→ Alakazam (Échange N.40 / Fil)"   (Fil de Liaison remplace l'echange dans PokeFly)
--   plusieurs: "→ Aquali / Voltali / Pyroli (Pierres)"
-- pret : le niveau requis est atteint ET l'evolution a ete annulee (reportee, m.evoDeferLvl)
function M.NextEvoInfo(sp, mon)
  local ev = D.species[sp] and D.species[sp].evo
  if not ev or #ev == 0 then return nil, false end
  local lvl = mon and mon.lvl or 0
  local names, conds, ready = {}, {}, false
  local allStones = true
  local happyReady = false
  for _, e in ipairs(ev) do
    if e.shed or (e.split and mon and mon.dv and M.SplitOf(mon) ~= e.split) then
      -- V8 : Munja n'est pas une evolution a part (il nait avec Ninjask) ; Chenipotte : seule l'evolution de ses DV
    else
    names[#names + 1] = R[e.to].name
    if e.trade then
      conds[#conds + 1] = "Échange N." .. (e.lvl or 40) .. " / Fil"
      allStones = false
      if e.lvl and lvl >= e.lvl then ready = true end
    elseif e.happy then
      -- v6.1 : « Bonheur 220 + jour, niveau » (l'evolution se fait en montant de niveau)
      conds[#conds + 1] = "Bonheur " .. e.happy .. (e.time == "day" and " + jour" or (e.time == "night" and " + nuit" or "")) .. ", niveau"
      allStones = false
      if mon and mon.lvl and EvoOk(e, mon) then happyReady = true end
    elseif e.item then
      conds[#conds + 1] = (M.ItemByKey(e.item) or {}).name or e.item
    else
      conds[#conds + 1] = "N." .. e.lvl
      allStones = false
      if lvl >= e.lvl and (not e.split or not mon or not mon.dv or M.SplitOf(mon) == e.split) then ready = true end
    end
    end
  end
  local cond
  -- v6.1 : Evoli : pierres regroupees et Mentali / Noctali regroupes pour que la ligne tienne dans la scene (500 px)
  local grouped = false
  local nStone, nHappy = 0, 0
  for _, e in ipairs(ev) do
    if e.item and not e.trade and not e.lvl then nStone = nStone + 1 elseif e.happy then nHappy = nHappy + 1 end
  end
  if #ev > 1 and nStone >= 2 and nHappy >= 1 and nStone + nHappy == #ev then
    names, conds = {}, {}
    local sn, hn, hs = {}, {}, {}
    for _, e in ipairs(ev) do
      if e.happy then
        hn[#hn + 1] = R[e.to].name
        hs[#hs + 1] = (e.time == "day" and "jour" or (e.time == "night" and "nuit" or ""))
        cond = "Bonheur " .. e.happy
      else sn[#sn + 1] = R[e.to].name end
    end
    grouped = true
    names[1] = table.concat(sn, " / ") .. " (Pierres)"
    names[2] = table.concat(hn, " / ") .. " (" .. (cond or "Bonheur") .. " + " .. table.concat(hs, " / ") .. ", niveau)"
    cond = nil
  elseif #ev > 1 and allStones then cond = "Pierres"
  else
    local seen, u = {}, {}
    for _, c in ipairs(conds) do if not seen[c] then seen[c] = true u[#u + 1] = c end end
    cond = table.concat(u, " / ")
  end
  local postponed = mon and mon.evoDeferLvl ~= nil
  -- « pret ! » : evolution de niveau atteinte et reportee, OU evolution par bonheur dont le bonheur (et l'heure) sont bons
  local body = table.concat(names, grouped and " · " or " / ")
  if cond then body = body .. " (" .. cond .. ")" end
  return "→ " .. body, ((ready and postponed) or happyReady) and true or false
end
