-- Battle/Battle.lua : systeme de combat PokeFly V8 complet (17 types, stats/crans, statuts,
-- effets Gen 1-3, Munja, Bluff, Mitra-Poing, Effort, Eruption, capture exacte, XP, evolutions)
-- connecte au rendu 3D MoteurFly 4.5 (BattleFX3D).
local _, ns = ...
local B = {
  active = false,
  busy = false,
  instant = false,   -- true pour simulation / tests unitaires instantanes
  timers = {},
}
ns.Battle = B

local function Hook(name, ...)
  if ns.CallCheatHook then return ns.CallCheatHook(name, ...) end
  return nil
end

local STAGE = {
  [-6] = 0.25, [-5] = 0.28, [-4] = 0.33, [-3] = 0.40, [-2] = 0.50, [-1] = 0.66, [0] = 1,
  [1] = 1.5, [2] = 2, [3] = 2.5, [4] = 3, [5] = 3.5, [6] = 4,
}
local STAT_FR = {
  atk = "l'Attaque", def = "la Défense", spe = "la Vitesse",
  spc = "le Spécial", acc = "la Précision", eva = "l'Esquive",
}

local function NewStages()
  return { atk = 0, def = 0, spe = 0, spc = 0, acc = 0, eva = 0 }
end

local function SpeedMult()
  if B.instant then return 1e6 end
  return (PokeFly2DB and PokeFly2DB.speed) or 1
end

function B.Later(sec, fn)
  if B.instant or sec <= 0 then
    fn()
    return
  end
  B.timers[#B.timers + 1] = { t = sec / SpeedMult(), fn = fn }
end

function B.TickTimers(dt)
  if #B.timers == 0 then return end
  local i = 1
  while i <= #B.timers do
    local tm = B.timers[i]
    tm.t = tm.t - dt
    if tm.t <= 0 then
      table.remove(B.timers, i)
      tm.fn()
    else
      i = i + 1
    end
  end
end

local function Emit(cbName, ...)
  if B.hooks and B.hooks[cbName] then B.hooks[cbName](...) end
end

local function Log(txt)
  B.lastLog = txt
  B.logHistory = B.logHistory or {}
  B.logHistory[#B.logHistory + 1] = txt
  while #B.logHistory > 40 do table.remove(B.logHistory, 1) end
  Emit("onLog", txt)
end

local function RefreshUI()
  Emit("onState", B)
end

function B.MakeBattler(src, side, owned)
  local MON, MOVES = ns.Mon, ns.Data.moves
  local info = MON.Info(src.sp)
  local st = src.stats or MON.Stats(src)
  local maxhp = src.maxhp or st.hp
  local b = {
    sp = src.sp, file = info.file, name = info.name, types = info.types, level = src.lvl,
    maxhp = maxhp, hp = math.min(src.hp or maxhp, maxhp),
    stats = { atk = st.atk, def = st.def, spe = st.spe, spc = st.spc },
    moveIds = src.moves, pp = src.pp, status = src.st, sleepTurns = src.slp or 0,
    shiny = src.shiny, side = side, mon = owned and src or nil, src = src,
    stages = NewStages(), cnf = 0, acts = 0,
  }
  if not b.pp then
    b.pp = {}
    for i = 1, #b.moveIds do b.pp[i] = MOVES[b.moveIds[i]].pp end
  end
  if b.status == "slp" and b.sleepTurns <= 0 then b.sleepTurns = 1 end
  return b
end

local function ResetVolatile(b)
  if not b then return end
  b.stages = NewStages()
  b.cnf, b.seed, b.flinch, b.recharge, b.reflect, b.lscreen = 0, nil, nil, nil, nil, nil
  b.acts, b.hitTurn = 0, nil
  if b.orig then
    b.types, b.stats, b.moveIds, b.pp, b.file = b.orig.types, b.orig.stats, b.orig.moveIds, b.orig.pp, b.orig.file
    b.orig = nil
  end
end

local function SyncTeam()
  if not B.playerTeam then return end
  for _, b in ipairs(B.playerTeam) do
    if b.mon then
      ResetVolatile(b)
      b.mon.hp = b.hp
      b.mon.st = b.status
      b.mon.slp = (b.status == "slp") and b.sleepTurns or nil
    end
  end
end

local function CountAlive(team)
  local n = 0
  for i = 1, #(team or {}) do if team[i].hp > 0 then n = n + 1 end end
  return n
end

local function NextLiving(team)
  for i = 1, #(team or {}) do if team[i].hp > 0 then return i end end
  return nil
end

local function HasPP(b)
  for i = 1, #b.moveIds do if (b.pp[i] or 0) > 0 then return true end end
  return false
end

local function Eff(v, stage) return math.max(1, math.floor(v * STAGE[stage or 0])) end
local function EffSpeed(b)
  local s = Eff(b.stats.spe, b.stages.spe)
  if b.status == "par" then s = math.max(1, math.floor(s / 4)) end
  local hs = Hook("Speed", b, s)
  if type(hs) == "number" then s = math.max(1, math.floor(hs)) end
  return s
end

local function DName(p)
  if p.side == "enemy" then
    if B.kind == "wild" or B.kind == "legend" then return p.name .. " sauvage" end
    return p.name .. " adverse"
  end
  return p.name
end

-- Formule de degats PokeFly exacte (Gen 1/2/3 hybride avec STAB, crits, crans, ecran lumiere / protection, brulure)
function B.CalcDamage(att, def, move, typeless)
  local T, MON = ns.Types, ns.Mon
  local mult = typeless and 1 or T.Mult(move.t, def.types)
  if mult == 0 then
    if not typeless and Hook("Pierce", att, def) then
      mult = 1
    else
      return 0, 0, false
    end
  end
  local special = (not typeless) and MON.SPECIAL_TYPES[move.t]
  local crit = false
  if not typeless then
    local th = math.floor(MON.Species(att.sp).s[4] / 2)
    if move.hc then th = math.min(255, th * 8) end
    crit = (MON.Rint(0, 255) < th) or (Hook("Crit", att) and true or false)
  end
  local L = att.level
  if crit then L = L * 2 end
  local A, Dd
  if special then A, Dd = att.stats.spc, def.stats.spc else A, Dd = att.stats.atk, def.stats.def end
  if not crit then
    A = Eff(A, att.stages[special and "spc" or "atk"])
    Dd = Eff(Dd, def.stages[special and "spc" or "def"])
    if (special and def.lscreen) or ((not special) and def.reflect) then Dd = Dd * 2 end
    if (not special) and att.status == "brn" then A = math.max(1, math.floor(A / 2)) end
  end
  if A > 255 or Dd > 255 then
    A = math.max(1, math.floor(A / 4))
    Dd = math.max(1, math.floor(Dd / 4))
  end
  local dmg = math.floor(math.floor(math.floor(2 * L / 5 + 2) * A * move.p / Dd) / 50)
  dmg = math.min(dmg, 997) + 2
  if (not typeless) and T.HasType(att.types, move.t) then dmg = math.floor(dmg * 1.5) end
  dmg = math.floor(dmg * mult)
  if dmg > 1 and not typeless then dmg = math.floor(dmg * MON.Rint(217, 255) / 255) end
  dmg = math.max(1, dmg)
  if not typeless then
    local hd = Hook("Damage", att, def, dmg, move)
    if type(hd) == "number" then dmg = math.max(0, math.floor(hd)) end
  end
  return dmg, mult, crit
end

local function Hits(att, def, move)
  local hh = Hook("Hit", att, def)
  if hh ~= nil then return hh and true or false end
  if not move.a then return true end
  local acc = math.floor(move.a * 255 / 100)
  acc = math.floor(acc * STAGE[att.stages.acc] * STAGE[-def.stages.eva])
  if acc > 255 then acc = 255 elseif acc < 1 then acc = 1 end
  return ns.Mon.Rint(0, 255) < acc
end

local function SetStatus(p, st)
  p.status = st
  if st == "slp" then p.sleepTurns = ns.Mon.Rint(1, 5) else p.sleepTurns = 0 end
  RefreshUI()
end

local function TryInflict(def, move, pure)
  local MON, T = ns.Mon, ns.Types
  local st = move.st
  if not st or def.hp <= 0 then return end
  if Hook("Status", def) then
    if pure then Log("Mais cela échoue !") end
    return
  end
  local chance = move.ch or 100
  if st == "cnf" then
    if def.cnf > 0 then if pure then Log(DName(def) .. " est déjà confus !") end return end
    if MON.Rint(0, 99) >= chance then if pure then Log("Mais cela échoue !") end return end
    def.cnf = MON.Rint(2, 5)
    Log(DName(def) .. " devient confus !")
    return
  end
  if st == "seed" then
    if def.seed or T.HasType(def.types, "Grass") then Log("Mais cela échoue !") return end
    def.seed = true
    Log(DName(def) .. " est infecté par Vampigraine !")
    return
  end
  if def.status then if pure then Log("Mais cela échoue !") end return end
  local imm = T.STATUS_IMMUNE[st]
  if imm and T.HasType(def.types, imm) then
    if pure then Log("Ça n'affecte pas " .. DName(def) .. "...") end
    return
  end
  if MON.Rint(0, 99) >= chance then if pure then Log("Mais cela échoue !") end return end
  SetStatus(def, st)
  Log(DName(def) .. (T.STATUS_INFO[st] and T.STATUS_INFO[st].msg or " subit un statut !"))
end

local function ApplyStages(target, sc, pure)
  for _, c in ipairs(sc) do
    local key, d = c[1], c[2]
    local cur = target.stages[key] or 0
    local nv = math.max(-6, math.min(6, cur + d))
    if nv == cur then
      if pure then Log("Rien ne se passe ! (" .. STAT_FR[key] .. " ne bouge plus)") end
    else
      target.stages[key] = nv
      local verb = (d > 0) and " augmente" or " baisse"
      if math.abs(d) >= 2 then verb = verb .. " beaucoup" end
      Log(STAT_FR[key]:gsub("^%l", string.upper) .. " de " .. DName(target) .. verb .. " !")
    end
  end
end

local function CanAct(p)
  local MON = ns.Mon
  if p.status == "frz" then
    if MON.Rint(0, 99) < 15 then
      SetStatus(p, nil)
      Log(DName(p) .. " n'est plus gelé !")
      return true
    end
    Log(DName(p) .. " est gelé, il ne peut pas bouger !")
    return false
  end
  if p.status == "slp" then
    if (p.sleepTurns or 0) > 0 then
      p.sleepTurns = p.sleepTurns - 1
      Log(DName(p) .. " dort profondément.")
      return false
    end
    SetStatus(p, nil)
    Log(DName(p) .. " se réveille !")
    return true
  end
  if p.flinch then
    p.flinch = nil
    Log(DName(p) .. " a peur, il ne peut pas attaquer !")
    return false
  end
  if (p.cnf or 0) > 0 then
    p.cnf = p.cnf - 1
    if p.cnf <= 0 then
      Log(DName(p) .. " n'est plus confus !")
    else
      Log(DName(p) .. " est confus...")
      if MON.Rint(0, 1) == 0 then
        local d = B.CalcDamage(p, p, { p = 40, t = "Normal" }, true)
        p.hp = math.max(0, p.hp - d)
        ns.BattleFX3D.PlayHit(p.side, d, 1, false, "Normal")
        Log("Il se blesse dans sa confusion !")
        RefreshUI()
        return false
      end
    end
  end
  if p.status == "par" and MON.Rint(0, 255) < 63 then
    Log(DName(p) .. " est paralysé, il ne peut pas attaquer !")
    return false
  end
  return true
end

local function Residual(p, other)
  if p.hp <= 0 then return false end
  local did = false
  if p.status == "psn" or p.status == "brn" then
    local d = math.max(1, math.floor(p.maxhp / 16))
    if Hook("Status", p) then d = 0 end
    if d > 0 then
      p.hp = math.max(0, p.hp - d)
      ns.BattleFX3D.PlayHit(p.side, d, 1, false, p.status == "brn" and "Fire" or "Poison")
      Log(DName(p) .. (p.status == "psn" and " souffre du poison !" or " souffre de sa brûlure !"))
      did = true
    end
  end
  if p.seed and p.hp > 0 and not Hook("Status", p) then
    local d = math.min(p.hp, math.max(1, math.floor(p.maxhp / 16)))
    p.hp = p.hp - d
    if other and other.hp > 0 then
      other.hp = math.min(other.maxhp, other.hp + d)
      ns.BattleFX3D.PlayHeal(other.side, d)
    end
    Log("Vampigraine draine l'énergie de " .. DName(p) .. " !")
    did = true
  end
  if did then RefreshUI() end
  return did
end

local function HitCount(move)
  if not move.h1 then return 1 end
  if move.h1 == move.h2 then return move.h1 end
  local r = ns.Mon.Rint(0, 7)
  if r <= 2 then return 2 elseif r <= 5 then return 3 elseif r == 6 then return 4 end
  return 5
end

local function ApplyMove(att, def, move)
  local MON, T = ns.Mon, ns.Types
  local k = move.k
  if k == "none" or k == "splash" then Log("Mais rien ne se passe !") return end
  if k == "flee" then
    if B.kind == "wild" or (att.side == "player" and Hook("Run")) then
      B.fled = true
      Log(att.side == "enemy" and (DName(att) .. " s'enfuit !") or "Tu prends la fuite !")
    else
      Log("Mais cela échoue !")
    end
    return
  end
  if k == "haze" then
    B.player.stages, B.enemy.stages = NewStages(), NewStages()
    B.player.cnf, B.enemy.cnf = 0, 0
    Log("Toutes les modifications de stats sont annulées !")
    return
  end
  if k == "reflect" or k == "lightscreen" then
    if k == "reflect" then att.reflect = true else att.lscreen = true end
    Log(DName(att) .. " est protégé par " .. move.n .. " !")
    return
  end
  if k == "rest" then
    if att.hp >= att.maxhp then Log("Mais cela échoue !") return end
    local gain = att.maxhp - att.hp
    att.hp, att.status, att.sleepTurns = att.maxhp, "slp", 2
    ns.BattleFX3D.PlayHeal(att.side, gain)
    Log(DName(att) .. " s'endort et récupère tous ses PV !")
    return
  end
  if k == "transform" then
    if att.orig then Log("Mais cela échoue !") return end
    att.orig = { types = att.types, stats = att.stats, moveIds = att.moveIds, pp = att.pp, file = att.file }
    att.types = def.types
    att.stats = { atk = def.stats.atk, def = def.stats.def, spe = def.stats.spe, spc = def.stats.spc }
    att.moveIds, att.pp = {}, {}
    for i = 1, #def.moveIds do att.moveIds[i] = def.moveIds[i] att.pp[i] = 5 end
    att.file = def.file
    for sk, sv in pairs(def.stages) do att.stages[sk] = sv end
    Log(DName(att) .. " se métamorphose en " .. def.name .. " !")
    return
  end
  if k == "bellydrum" then
    local cost = math.floor(att.maxhp / 2)
    if att.hp <= cost or (att.stages.atk or 0) >= 6 then Log("Mais cela échoue !") return end
    att.hp = att.hp - cost
    att.stages.atk = 6
    Log(DName(att) .. " sacrifie la moitié de ses PV et monte son Attaque au maximum !")
    return
  end
  if k == "psychup" then
    for sk, sv in pairs(def.stages) do att.stages[sk] = sv end
    Log(DName(att) .. " copie les changements de stats de " .. DName(def) .. " !")
    return
  end
  if k == "refresh" then
    if att.status == "psn" or att.status == "brn" or att.status == "par" then
      SetStatus(att, nil)
      Log(DName(att) .. " retrouve un état normal !")
    else
      Log("Mais cela échoue !")
    end
    return
  end
  if k == "healbell" then
    local n = 0
    local tm = (att.side == "player") and B.playerTeam or B.enemyTeam
    for _, b in ipairs(tm or { att }) do
      if b.status and b.hp > 0 then b.status, b.sleepTurns = nil, 0 n = n + 1 end
    end
    Log(n > 0 and "Les statuts de l'équipe sont soignés !" or "Mais rien ne se passe !")
    return
  end
  if k == "focuspunch" and att.hitTurn == B.turn then
    Log(DName(att) .. " perd sa concentration et ne peut pas attaquer !")
    return
  end
  if k == "fakeout" and (att.acts or 0) > 1 then
    Log("Mais cela échoue !")
    return
  end
  if move.hl and move.p == 0 then
    if att.hp >= att.maxhp then Log("Mais cela échoue !") return end
    local gain = math.min(att.maxhp - att.hp, math.floor(att.maxhp * move.hl / 100))
    att.hp = att.hp + gain
    ns.BattleFX3D.PlayHeal(att.side, gain)
    Log(DName(att) .. " récupère des PV !")
    return
  end
  if k == "dreameater" and def.status ~= "slp" then Log("Mais cela échoue !") return end
  if k == "ohko" and EffSpeed(att) < EffSpeed(def) then Log("Mais cela échoue !") return end
  if not Hits(att, def, move) then
    Log(move.p == 0 and "Mais cela échoue !" or (DName(att) .. " rate son attaque !"))
    if k == "explode" then att.hp = 0 end
    return
  end

  local selfTarget = move.self == 1
  if move.p == 0 and not MON.FIXED_K[k] then
    if move.st then
      if move.t == "Electric" and T.Mult(move.t, def.types) == 0 then
        Log("Ça n'affecte pas " .. DName(def) .. "...")
      else
        TryInflict(def, move, true)
      end
    elseif move.sc then
      ApplyStages(selfTarget and att or def, move.sc, true)
    else
      Log("Mais rien ne se passe !")
    end
    return
  end

  -- Garde Mystik (Munja #292)
  if def.sp == MON.SHEDINJA and not def.orig and not Hook("Pierce", att, def) then
    local tm = T.Mult(move.t, def.types)
    if tm > 0 and tm <= 1 then
      Log("Garde Mystik protège " .. DName(def) .. " !")
      if k == "explode" then att.hp = 0 end
      return
    end
  end

  if k == "hppower" then
    move = setmetatable({ p = math.max(1, math.floor(move.p * att.hp / att.maxhp)) }, { __index = move })
  end

  local dmg, mult, crit, hits = 0, 1, false, 1
  if MON.FIXED_K[k] then
    mult = T.Mult(move.t, def.types)
    if mult == 0 and Hook("Pierce", att, def) then mult = 1 end
    if k == "endeavor" and mult ~= 0 and def.hp <= att.hp then Log("Mais cela échoue !") return end
    if mult ~= 0 then
      if k == "endeavor" then dmg = def.hp - att.hp
      elseif k == "fix20" then dmg = 20
      elseif k == "fix40" then dmg = 40
      elseif k == "level" then dmg = att.level
      elseif k == "psywave" then dmg = MON.Rint(1, math.max(1, math.floor(att.level * 1.5)))
      elseif k == "halfhp" then dmg = math.max(1, math.floor(def.hp / 2))
      else dmg = def.hp Log("K.O. en un coup !") end
      mult = 1
      local hd = Hook("Damage", att, def, dmg, move)
      if type(hd) == "number" then dmg = math.max(0, math.floor(hd)) end
    end
  else
    hits = HitCount(move)
    local n = 0
    for _ = 1, hits do
      local d, m, c = B.CalcDamage(att, def, move)
      mult = m
      if m == 0 then break end
      n = n + 1
      dmg = dmg + d
      if c then crit = true end
      if def.hp - dmg <= 0 then break end
    end
    hits = n
  end

  if mult == 0 then
    Log("Ça n'affecte pas " .. DName(def) .. "...")
    if k == "explode" then att.hp = 0 end
    return
  end

  dmg = math.min(dmg, def.hp)
  def.hp = def.hp - dmg
  def.hitTurn = B.turn
  ns.BattleFX3D.PlayHit(def.side, dmg, mult, crit, move.t)

  if crit then Log("Coup critique !") end
  if mult > 1 then Log("C'est super efficace !")
  elseif mult < 1 then Log("Ce n'est pas très efficace...") end
  if hits > 1 then Log("Touché " .. hits .. " fois !") end

  if move.t == "Fire" and def.status == "frz" and def.hp > 0 then
    SetStatus(def, nil)
    Log(DName(def) .. " n'est plus gelé !")
  end
  if move.dr and dmg > 0 then
    if move.dr > 0 then
      local h = math.max(1, math.floor(dmg * move.dr / 100))
      att.hp = math.min(att.maxhp, att.hp + h)
      ns.BattleFX3D.PlayHeal(att.side, h)
      Log(DName(def) .. " perd de l'énergie !")
    else
      local h = math.max(1, math.floor(dmg * (-move.dr) / 100))
      att.hp = math.max(0, att.hp - h)
      Log(DName(att) .. " se blesse en frappant !")
    end
  end
  if k == "explode" then att.hp = 0 end
  if k == "recharge" and def.hp > 0 then att.recharge = true end
  if def.hp > 0 then
    if move.st then TryInflict(def, move, false) end
    if move.fl and MON.Rint(0, 99) < move.fl then def.flinch = true end
    if move.sc and move.sch and MON.Rint(0, 99) < move.sch then
      ApplyStages(selfTarget and att or def, move.sc, false)
    end
  end
end

local function MoveIdFor(b, slot)
  local MON = ns.Mon
  if not HasPP(b) then return MON.STRUGGLE end
  local id = b.moveIds[slot or 1]
  if not id or (b.pp[slot] or 0) <= 0 then
    for i = 1, #b.moveIds do
      if (b.pp[i] or 0) > 0 then return b.moveIds[i], i end
    end
    return MON.STRUGGLE
  end
  return id, slot
end

local function ChooseEnemyMove(att, def)
  local MOVES, MON, T = ns.Data.moves, ns.Mon, ns.Types
  if not HasPP(att) then return 1 end
  local total, weights = 0, {}
  for i = 1, #att.moveIds do
    local mv = MOVES[att.moveIds[i]]
    local w
    if (att.pp[i] or 0) <= 0 then w = 0
    elseif mv.p == 0 then
      local imm = mv.st and T.STATUS_IMMUNE[mv.st]
      if mv.st and (def.status or (imm and T.HasType(def.types, imm)) or (mv.t == "Electric" and T.Mult(mv.t, def.types) == 0)) then w = 0.03
      elseif mv.st == "cnf" and def.cnf > 0 then w = 0.03
      elseif mv.k == "none" or mv.k == "splash" then w = 0.05
      elseif mv.k == "flee" then w = (B.kind == "wild") and 0.12 or 0.01
      elseif (mv.k == "refresh" or mv.k == "healbell") and not att.status then w = 0.03
      else w = mv.st and 1.7 or 0.8 end
    else
      local mult = T.Mult(mv.t, def.types)
      if mult == 0 then w = 0.05
      elseif mult >= 4 then w = 8
      elseif mult >= 2 then w = 4
      elseif mult <= 0.25 then w = 0.25
      elseif mult < 1 then w = 0.45
      else w = 1 end
      w = w * (0.65 + 0.35 * (mv.p / 90))
      if mv.k == "fakeout" then w = ((att.acts or 0) == 0) and 3 or 0.02 end
      if def.sp == MON.SHEDINJA and mult > 0 and mult <= 1 then w = 0.02 end
    end
    weights[i] = w
    total = total + w
  end
  if total <= 0 then return 1 end
  local r = math.random() * total
  for i = 1, #weights do
    r = r - weights[i]
    if r <= 0 then return i end
  end
  return 1
end

-- Gain d'XP + niveaux + nouvelles attaques + evolutions en attente
local function AwardExp(foe)
  local MON = ns.Mon
  local parts = {}
  for _, b in ipairs(B.playerTeam) do
    if b.mon and b.hp > 0 and B.participants[b] then parts[#parts + 1] = b end
  end
  if #parts == 0 and B.player and B.player.mon and B.player.hp > 0 then
    parts[1] = B.player
  end
  local xp = MON.ExpYield(foe.sp, foe.level, #parts, B.kind ~= "wild" and B.kind ~= "legend")
  local hxp = Hook("Exp", xp)
  if type(hxp) == "number" then xp = math.max(1, math.floor(hxp)) end
  for _, b in ipairs(parts) do
    local oldMax = b.maxhp
    b.mon.hp = b.hp
    b.mon.st = b.status
    b.mon.slp = (b.status == "slp") and b.sleepTurns or nil
    Hook("BeforeExp", b.mon)
    local ev = {}
    MON.GainExp(b.mon, xp, ev)
    Log(b.name .. " gagne " .. xp .. " pts d'EXP !")
    local st = MON.Stats(b.mon)
    b.level, b.maxhp, b.stats = b.mon.lvl, st.hp, { atk = st.atk, def = st.def, spe = st.spe, spc = st.spc }
    b.hp = math.min(b.maxhp, b.hp + math.max(0, b.maxhp - oldMax))
    b.mon.hp = b.hp
    for _, e in ipairs(ev) do
      if e.k == "lvl" then
        B.leveledMons[b.mon] = true
        Log(b.name .. " passe au niveau " .. e.lvl .. " !")
      elseif e.k == "learn" then
        Log(b.name .. " apprend " .. ns.Data.moves[e.move].n .. " !")
      elseif e.k == "ask" then
        Log(b.name .. " veut apprendre " .. ns.Data.moves[e.move].n .. " !")
      end
    end
  end
  RefreshUI()
end

local FinishBattle

local function EndTurn()
  local MON = ns.Mon
  if B.fled then FinishBattle(false, "flee") return end
  if B.caught then FinishBattle(true, "caught") return end

  if B.enemy.hp <= 0 then
    ns.BattleFX3D.PlayFaint("enemy")
    Log(DName(B.enemy) .. " est K.O. !")
    AwardExp(B.enemy)
    local nxt = NextLiving(B.enemyTeam)
    if nxt then
      B.Later(0.95, function()
        B.enemyIndex = nxt
        B.enemy = B.enemyTeam[nxt]
        B.participants = {}
        if B.player and B.player.hp > 0 then B.participants[B.player] = true end
        MON.SetSeen(B.enemy.sp)
        ns.BattleFX3D.SetBattlerSprite("enemy", B.enemy)
        Log((B.trainerName or "L'adversaire") .. " envoie " .. B.enemy.name .. " !")
        B.busy = false
        RefreshUI()
      end)
    else
      B.Later(0.85, function() FinishBattle(true, "ko") end)
    end
    return
  end

  if B.player.hp <= 0 then
    ns.BattleFX3D.PlayFaint("player")
    if B.player.mon then MON.AddHappy(B.player.mon, MON.HAPPY_KO) end
    Log(B.player.name .. " est K.O. !")
    local nxt = NextLiving(B.playerTeam)
    if nxt then
      B.Later(0.85, function()
        B.playerIndex = nxt
        B.player = B.playerTeam[nxt]
        B.participants[B.player] = true
        ns.BattleFX3D.SetBattlerSprite("player", B.player)
        Log("Go ! " .. B.player.name .. " !")
        B.busy = false
        RefreshUI()
      end)
    else
      B.Later(0.85, function() FinishBattle(false, "ko") end)
    end
    return
  end

  B.turn = B.turn + 1
  B.busy = false
  RefreshUI()
end

local function DoAttack(att, def, slot, cb)
  local MON, MOVES = ns.Mon, ns.Data.moves
  att.acts = (att.acts or 0) + 1
  if att.recharge then
    att.recharge = nil
    Log(DName(att) .. " doit se reposer !")
    B.Later(0.65, cb)
    return
  end
  if not CanAct(att) then
    B.Later(0.65, cb)
    return
  end
  local id, used = MoveIdFor(att, slot)
  if id ~= MON.STRUGGLE and used and not Hook("KeepPP", att) then
    att.pp[used] = math.max(0, (att.pp[used] or 0) - 1)
  end
  local move = MOVES[id]
  if move.k == "metronome" then
    Log(DName(att) .. " utilise Métronome !")
    local pick
    repeat pick = MON.Rint(1, 164) until pick ~= 118 and pick ~= MON.STRUGGLE
    move = MOVES[pick]
  end
  Log(DName(att) .. " utilise " .. move.n .. " !")
  RefreshUI()
  local hitAt = ns.BattleFX3D.PlayAttack(att.side, move)
  B.Later(hitAt, function()
    ApplyMove(att, def, move)
    RefreshUI()
    B.Later(0.70, function()
      if def.hp > 0 and Residual(att, def) then
        B.Later(0.65, cb)
      else
        cb()
      end
    end)
  end)
end

local function ExecAction(side, act, cb)
  local MON = ns.Mon
  local att = (side == "player") and B.player or B.enemy
  local def = (side == "player") and B.enemy or B.player
  if att.hp <= 0 or def.hp <= 0 or B.fled or B.caught then cb() return end

  if act.k == "move" then
    DoAttack(att, def, act.slot, cb)
  elseif act.k == "switch" then
    ResetVolatile(B.player)
    B.playerIndex = act.slot
    B.player = B.playerTeam[act.slot]
    B.participants[B.player] = true
    ns.BattleFX3D.SetBattlerSprite("player", B.player)
    Log("Reviens ! En avant " .. B.player.name .. " !")
    RefreshUI()
    B.Later(0.65, cb)
  elseif act.k == "ball" then
    local it = MON.ItemByKey(act.key)
    if not it or MON.BagCount(act.key) <= 0 then Log("Plus de " .. (it and it.name or "Ball") .. " !") cb() return end
    if B.kind ~= "wild" and B.kind ~= "legend" then Log("Impossible de capturer le Pokémon d'un dresseur !") cb() return end
    if not Hook("KeepBall") then MON.BagAdd(act.key, -1) end
    local effBall = MON.BallFor(it, { sp = B.enemy.sp, level = B.enemy.level, turn = B.turn, water = B.water })
    local forceCatch = Hook("Catch", B.enemy, act.key)
    local caught, shakes
    if forceCatch then
      caught, shakes = true, 3
    else
      caught, shakes = MON.TryCatch(effBall, B.enemy.maxhp, B.enemy.hp, B.enemy.status, MON.Species(B.enemy.sp).cr)
    end
    Log("Tu lances une " .. it.name .. " !")
    ns.BattleFX3D.PlayBallThrow(shakes, caught)
    RefreshUI()
    B.Later(1.0 + math.max(1, shakes) * 0.55, function()
      if caught then
        B.caught = true
        local captured = MON.NewMon(B.enemy.sp, B.enemy.level, {
          dv = B.enemy.src and B.enemy.src.dv or nil,
          shiny = B.enemy.shiny,
          met = (B.enemy.src and B.enemy.src.met) or (ns.World3D.worldDef and ns.World3D.worldDef.name) or "Aventure",
        })
        captured.hp = math.max(1, B.enemy.hp)
        captured.st = B.enemy.status
        Hook("BeforeCatch", captured)
        MON.AddMon(captured)
        MON.P.stats.caught = (MON.P.stats.caught or 0) + 1
        if captured.shiny then MON.P.stats.shinies = (MON.P.stats.shinies or 0) + 1 end
        Log("Bravo ! " .. B.enemy.name .. " est capturé !")
      else
        Log("Oh non ! " .. B.enemy.name .. " s'est échappé de la Ball !")
      end
      RefreshUI()
      B.Later(0.60, cb)
    end)
  elseif act.k == "item" then
    local it = MON.ItemByKey(act.key)
    local target = B.playerTeam[act.slot or B.playerIndex]
    if it and target and MON.BagCount(act.key) > 0 then
      local txt = MON.ItemEffect(it, target)
      if txt then
        MON.BagAdd(act.key, -1)
        if it.kind == "heal" and target == B.player then ns.BattleFX3D.PlayHeal("player", it.heal) end
        Log(target.name .. " " .. txt .. " !")
        RefreshUI()
      else
        Log("Ça n'a aucun effet !")
      end
    end
    B.Later(0.60, cb)
  elseif act.k == "run" then
    if B.kind == "wild" or B.kind == "legend" or Hook("Run") then
      B.fled = true
      Log("Tu prends la fuite sans encombre !")
    else
      Log("Impossible de fuir face à un dresseur !")
    end
    B.Later(0.50, cb)
  else
    cb()
  end
end

local function PriorityOf(side, act)
  if act.k ~= "move" then return 6 end
  local b = (side == "player") and B.player or B.enemy
  local id = MoveIdFor(b, act.slot)
  local mv = ns.Data.moves[id]
  return (mv and mv.pr) or 0
end

-- Execute un tour complet (action joueur + action adversaire triees par priorite & vitesse)
function B.SubmitAction(pAct)
  if not B.active or B.busy then return false end
  B.busy = true
  local eAct = { k = "move", slot = ChooseEnemyMove(B.enemy, B.player) }

  local pp, ep = PriorityOf("player", pAct), PriorityOf("enemy", eAct)
  local pFirst
  if pp ~= ep then
    pFirst = pp > ep
  else
    local ps, es = EffSpeed(B.player), EffSpeed(B.enemy)
    pFirst = (ps > es) or (ps == es and math.random(0, 1) == 0)
  end

  local order = pFirst
    and { { side = "player", act = pAct }, { side = "enemy", act = eAct } }
    or  { { side = "enemy", act = eAct },  { side = "player", act = pAct } }

  ExecAction(order[1].side, order[1].act, function()
    if B.fled or B.caught or B.player.hp <= 0 or B.enemy.hp <= 0 then
      EndTurn()
    else
      ExecAction(order[2].side, order[2].act, EndTurn)
    end
  end)
  return true
end

FinishBattle = function(won, how)
  local MON = ns.Mon
  SyncTeam()
  local summary = { won = won, how = how, kind = B.kind, reward = 0, lines = {}, evos = {} }

  if won then
    MON.P.stats.wins = (MON.P.stats.wins or 0) + 1
    for _, b in ipairs(B.playerTeam) do
      if b.mon and b.hp > 0 then MON.AddHappy(b.mon, MON.HAPPY_PER_WIN) end
    end
    if B.kind == "wild" then
      MON.P.stats.wildDefeated = (MON.P.stats.wildDefeated or 0) + 1
      summary.reward = (B.enemy.level or 5) * ns.World.pay.wild
      if B.wildRef then ns.World3D.RemoveWild(B.wildRef) end
    elseif B.kind == "legend" then
      summary.reward = (B.enemy.level or 50) * 40
    elseif B.kind == "trainer" then
      MON.P.stats.trainersWon = (MON.P.stats.trainersWon or 0) + 1
      summary.reward = B.pay or ((B.enemy.level or 10) * ns.World.pay.trainer)
      if B.trainerId and MON.P.adv then
        MON.P.adv.trainers = MON.P.adv.trainers or {}
        MON.P.adv.trainers[B.trainerId] = true
      end
      if B.rivalTier and MON.P.adv then
        MON.P.adv.rivals = MON.P.adv.rivals or {}
        MON.P.adv.rivals[B.rivalTier] = true
      end
    elseif B.kind == "gym" or B.kind == "league" or B.kind == "bonus" then
      summary.reward = (B.enemy.level or 20) * ns.World.pay.gym
      local teamSp = {}
      for _, m in ipairs(MON.TeamMons()) do teamSp[#teamSp + 1] = m.sp end
      local lines = MON.RecordGymWin(B.kind, B.gymIdx, B.region == "hoenn" and "hoenn" or nil, teamSp)
      for _, l in ipairs(lines) do summary.lines[#summary.lines + 1] = l end
    end
    if how == "caught" then
      ns.Defis.Event("capture", { sleep = B.enemy.status == "slp" or (B.wildRef and B.wildRef.sleep) })
    else
      ns.Defis.Event("win")
      if B.kind ~= "wild" and B.kind ~= "legend" then ns.Defis.Event("trainer") end
    end
    if summary.reward > 0 then
      local hm = Hook("Money", summary.reward)
      if type(hm) == "number" then summary.reward = math.max(0, math.floor(hm)) end
      if summary.reward > 0 then
        MON.P.money = (MON.P.money or 0) + summary.reward
        summary.lines[#summary.lines + 1] = "+" .. summary.reward .. " P$ gagnés !"
      end
    end
    -- Met en file les evolutions par niveau/bonheur
    local lvList = {}
    for m in pairs(B.leveledMons or {}) do lvList[#lvList + 1] = m end
    MON.QueueLevelEvos(lvList)
    ns.Audio.Play("victory")
  elseif how ~= "flee" then
    MON.P.stats.losses = (MON.P.stats.losses or 0) + 1
    if B.kind == "league" then MON.RecordGymLoss("league", B.region == "hoenn" and "hoenn" or nil) end
    -- Soigne l'equipe au retour au Centre Pokemon
    MON.HealTeam()
    summary.lines[#summary.lines + 1] = "Tu retournes vite au Centre Pokémon : ton équipe est soignée !"
    ns.Audio.Play("defeat")
  end

  Hook("AfterBattle")

  B.active = false
  B.busy = false
  B.timers = {}
  ns.BattleFX3D.Stop()
  ns.World3D.RefreshPartner()
  if ns.Adventure and ns.Adventure.CheckProgress then
    local advNotes = ns.Adventure.CheckProgress()
    for _, note in ipairs(advNotes or {}) do summary.lines[#summary.lines + 1] = note end
  end
  Emit("onEnd", summary)
end

-- Demarre un combat complet (kind : "wild", "legend", "trainer", "gym", "league", "bonus")
function B.Start(opts)
  local MON = ns.Mon
  if B.active then return false, "Un combat est déjà en cours." end
  local myTeam = MON.TeamMons()
  if #myTeam == 0 then return false, "Choisis d'abord ton Pokémon de départ !" end
  local aliveIdx = nil
  for i, m in ipairs(myTeam) do if m.hp > 0 then aliveIdx = i break end end
  if not aliveIdx then
    MON.HealTeam()
    aliveIdx = 1
  end

  B.playerTeam = {}
  for i, m in ipairs(myTeam) do B.playerTeam[i] = B.MakeBattler(m, "player", true) end
  B.playerIndex = aliveIdx
  B.player = B.playerTeam[aliveIdx]

  local kind = opts.kind or "wild"
  local enemyMon = opts.enemyMon
  if kind == "wild" and enemyMon and not opts.cheatWildDone and not opts._wildHooked then
    local hm = Hook("Wild", enemyMon)
    if type(hm) == "table" and hm.sp then enemyMon = hm end
  end

  B.enemyTeam = {}
  local eMons = opts.enemyTeam or { enemyMon }
  for i, m in ipairs(eMons) do B.enemyTeam[i] = B.MakeBattler(m, "enemy", false) end
  B.enemyIndex = 1
  B.enemy = B.enemyTeam[1]

  B.kind = kind
  B.trainerName = opts.trainerName
  B.trainerId = opts.trainerId
  B.rivalTier = opts.rivalTier
  B.gymIdx = opts.gymIdx
  B.region = opts.region
  B.pay = opts.pay
  B.wildRef = opts.wildRef
  B.water = opts.water or (ns.World3D.worldId == "littoral")
  B.turn = 1
  B.fled = false
  B.caught = false
  B.active = true
  B.busy = false
  B.timers = {}
  B.participants = { [B.player] = true }
  B.leveledMons = {}
  B.logHistory = {}

  MON.SetSeen(B.enemy.sp)

  -- Lance la scene 3D dans MoteurFly 4.5 (si le moteur existe)
  if ns.World3D.e then
    ns.BattleFX3D.Start(ns.World3D.e, B.player, B.enemy, ns.World3D.x, ns.World3D.y, ns.World3D.yaw)
  end

  if B.kind == "wild" then
    Log("Un " .. B.enemy.name .. (B.enemy.shiny and " CHROMATIQUE" or "") .. " sauvage (N." .. B.enemy.level .. ") apparaît !")
    ns.Audio.Play("battle")
  elseif B.kind == "legend" then
    Log("Le Pokémon Légendaire " .. B.enemy.name .. " (N." .. B.enemy.level .. ") surgit du sanctuaire !")
    ns.Audio.Play("boss")
  else
    Log((B.trainerName or "Un dresseur") .. " engage le combat avec " .. B.enemy.name .. " (N." .. B.enemy.level .. ") !")
    ns.Audio.Play((B.kind == "gym" or B.kind == "league" or B.kind == "bonus") and "boss" or "battle")
  end
  RefreshUI()
  return true
end

function B.ForceEnd(reason)
  if B.active then FinishBattle(false, reason or "flee") end
end
