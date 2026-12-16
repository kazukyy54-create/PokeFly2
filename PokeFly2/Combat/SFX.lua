-- Repris de l'addon PokeFly par combat_pokefly.py : ne pas modifier ici.
-- v6.4 : plus aucune table globale : les modules de PokeFly vivent dans l'espace prive de l'addon (local _, ns = ...)
local _PF_ADDON, _PF_NS = ...
_PF_NS = _PF_NS.PF   -- espace du combat (Combat\Espace.lua)
local PokeFlyRoster, PokeFlyData, PokeFlySFX, PokeFlyBW = _PF_NS.Roster, _PF_NS.Data or {}, _PF_NS.SFX or {}, _PF_NS.BW or {}
_PF_NS.Data = PokeFlyData
_PF_NS.SFX = PokeFlySFX
_PF_NS.BW = PokeFlyBW
-- SFX.lua : animations des sprites Pokemon (v5.1, planches animees v5.2)
-- Transformations procedurales sur les textures de sprites existantes : decalage, echelle (ecrasement / etirement
-- ancres aux pieds), rotation, transparence, teinte et calque de lueur additive. Aucune texture n'est ajoutee,
-- sauf la lueur (meme sprite en mode ADD) et de petits points / lettres "Z" crees a la demande.
-- Un seul OnUpdate est utilise : celui du "watcher" de PokeFly.lua appelle SFX.Tick tant que la fenetre est visible.
-- Les animations d'attaque (projectiles, impacts) restent dans FX.lua ; secousse / bond de contact / clignotement
-- de la cible restent dans PokeFly.lua (AnimSprite) et se combinent avec ces transformations.
PokeFlySFX = PokeFlySFX or {}
local SFX = PokeFlySFX
SFX.enabled = true

local sin, cos, floor, min, max, abs, pi = math.sin, math.cos, math.floor, math.min, math.max, math.abs, math.pi
local R = PokeFlyRoster
local D = PokeFlyData

local anims = {}
local profiles = {}

-- ---------- profils par espece : rythme, amplitude, vol stationnaire ----------
local HOVER = { [81] = true, [82] = true, [92] = true, [93] = true, [94] = true, [109] = true, [110] = true }
local NOHOVER = { [130] = true }   -- Leviator (Vol) rampe plutot qu'il ne vole
local DEFAULT = { w = 2.6, amp = 2.6, br = 0.025, hover = 0, ph = 0 }

local function Profile(sp)
  if not sp then return nil end
  local p = profiles[sp]
  if p then return p end
  local d = D.species[sp]
  local wt = d and d.wt or 300           -- hectogrammes
  local spe = d and d.s[4] or 60
  local hv = min(1, max(0, (math.log(wt + 1) / math.log(10)) / 3.3))   -- 0 = plume, 1 = tres lourd
  local period = (1.6 + 1.7 * hv) * (1.12 - 0.30 * min(spe, 150) / 150)
  local amp = 3.4 - 1.6 * hv
  local br = 0.018 + 0.016 * hv
  local hover = 0
  local types = R[sp] and R[sp].types or {}
  local fly = HOVER[sp]
  for _, t in ipairs(types) do if t == "Flying" or t == "Ghost" then fly = true end end
  if NOHOVER[sp] then fly = false end
  if fly then
    hover = 6
    amp = amp + 1.6
    period = period * 0.85
  end
  p = { w = 2 * pi / period, amp = amp, br = br, hover = hover, ph = ((sp * 0.61803398875) % 1) * 2 * pi, hop = (sp == 129) }
  profiles[sp] = p
  return p
end
SFX.Profile = Profile

-- ---------- utilitaires ----------
local function eob(x)   -- easeOutBack : depasse un peu puis se pose
  local c1 = 1.70158
  x = x - 1
  return 1 + (c1 + 1) * x * x * x + c1 * x * x
end
local function lerp(a, b, k) return a + (b - a) * k end

local STATUS_COL = {
  psn = { 0.72, 0.35, 0.92 }, brn = { 1.00, 0.40, 0.20 }, par = { 1.00, 1.00, 0.30 },
  slp = { 0.70, 0.78, 1.00 }, frz = { 0.55, 0.85, 1.00 },
}

-- ---------- creation / liaison ----------
function SFX.Attach(tex, o)
  local a = {
    tex = tex, frame = o.frame or tex:GetParent(), rel = o.rel, relPt = o.relPt or "BOTTOM",
    bx = o.x or 0, by = o.y or 0, bw = o.w, bh = o.h, real = o.real and true or false, side = o.side or 0,
    t = 0, tint = { 1, 1, 1 }, prof = DEFAULT, ph = 0, ext = {}, sm = 0, parts = {}, nparts = 0,
  }
  a.ow, a.oh, a.oby = a.bw, a.bh, a.by     -- boite d'origine (sprite statique) ; BW.lua peut la changer (planches animees)
  tex.pfsfx = a
  local ovc, ost = tex.SetVertexColor, tex.SetTexture
  a.ovc = ovc
  tex.SetVertexColor = function(self, r, g, b)
    a.tint[1], a.tint[2], a.tint[3] = r, g, b
    a.lcol = nil
    ovc(self, r, g, b)
  end
  tex.SetTexture = function(self, path, ...)
    a.path = path
    a.gpath = nil
    return ost(self, path, ...)
  end
  a.ost = ost
  anims[#anims + 1] = a
  tex:ClearAllPoints()
  tex:SetPoint("BOTTOM", a.rel, a.relPt, a.bx, a.by)
  tex:SetSize(a.bw, a.bh)
  return a
end

local function HideExtras(a)
  if a.g1 then a.g1:Hide() a.g2:Hide() end
  if a.zz then for i = 1, 3 do a.zz[i]:Hide() end end
  for i = 1, a.nparts do a.pool[i]:Hide() end
  a.nparts = 0
  a.parts = {}
  a.glowOn = false
end

-- pose neutre (animations coupees ou fenetre rouverte)
local function Reset(a)
  local tex = a.tex
  tex:ClearAllPoints()
  tex:SetPoint("BOTTOM", a.rel, a.relPt, a.bx, a.by)
  tex:SetSize(a.bw, a.bh)
  tex:SetAlpha(1)
  a.ovc(tex, a.tint[1], a.tint[2], a.tint[3])
  if a.sh then
    -- planche animee : image 1 (figee), sans decoupe ni rotation
    a.shI, a.shT = 1, 0
    PokeFlyBW.SetUV(tex, a.sh, a.sh.seq[1], 0, 0, a.bw, a.bh)
    if a.g1 then
      PokeFlyBW.SetUV(a.g1, a.sh, a.sh.seq[1], 0, 0, a.bw, a.bh)
      PokeFlyBW.SetUV(a.g2, a.sh, a.sh.seq[1], 0, 0, a.bw, a.bh)
    end
  else
    if a.lcrop and a.lcrop > 0 then tex:SetTexCoord(0, 1, 0, 1) end
    if tex.SetRotation and a.lrot and a.lrot ~= 0 then tex:SetRotation(0) end
  end
  HideExtras(a)
  a.l = nil
  a.lcol, a.lcrop, a.lrot = nil, nil, nil
end

-- ---------- planches animees (BW.lua) ----------
-- sh = BW.Sheet(rec), sc = echelle d'affichage. La texture prend la taille d'une cellule x echelle, ancree aux pieds.
function SFX.SetSheet(a, sh, sc)
  if not a then return end
  if a.tex.SetRotation and a.lrot and a.lrot ~= 0 then a.tex:SetRotation(0) if a.g1 then a.g1:SetRotation(0) a.g2:SetRotation(0) end end
  a.sh = sh
  a.bw, a.bh = sh.cw * sc, sh.ch * sc
  a.by = a.oby - PokeFlyBW.GUT * sc
  a.shI, a.shT = 1, 0
  a.gpath = nil
  a.lrot, a.lcrop = 0, 0
  Reset(a)
end

-- retour a l'ancien sprite statique
function SFX.ClearSheet(a)
  if not a or not a.sh then return end
  a.sh = nil
  a.bw, a.bh, a.by = a.ow, a.oh, a.oby
  a.tex:SetTexCoord(0, 1, 0, 1)
  if a.g1 then a.g1:SetTexCoord(0, 1, 0, 1) a.g2:SetTexCoord(0, 1, 0, 1) end
  a.gpath = nil
  a.lrot, a.lcrop = 0, 0
  Reset(a)
end

function SFX.Bind(a, sp, mon, enter, delay)
  if not a then return end
  a.mon = mon
  a.prof = Profile(sp) or DEFAULT
  a.static = false
  a.ph = a.prof.ph + a.side * 1.9
  a.t = 0
  a.sm, a.scol = 0, nil
  a.atk, a.hit, a.faint, a.absorb, a.hidden = nil, nil, nil, nil, nil
  a.ext = {}
  a.enter = enter and { t = -(delay or 0), dur = 0.6, shiny = mon and mon.shiny, burst = true } or nil
  HideExtras(a)
  if SFX.enabled then SFX.Step(a, 0, 0) else Reset(a) end
end

-- change l'espece affichee sans remettre a zero les animations en cours (Pokedex, PC, evolution)
function SFX.SetSpecies(a, sp)
  if not a then return end
  a.prof = Profile(sp) or DEFAULT
  a.static = (sp == nil)
  a.ph = a.prof.ph + a.side * 1.9
end

function SFX.Enter(a, dur, noBurst)
  if not a or not SFX.enabled then return end
  a.hidden = nil
  a.enter = { t = 0, dur = dur or 0.5, burst = not noBurst, shiny = a.mon and a.mon.shiny }
end

-- ---------- evenements ----------
-- bond d'attaque : dir = +1 (vers la droite) / -1 ; contact = true si PokeFly.lua bondit deja le cadre entier
function SFX.Attack(a, dir, contact, self_)
  if not a or not SFX.enabled then return end
  a.atk = { t = 0, dir = dir or 1, reach = contact and 0 or 7, self_ = self_ }
end

-- str : 0,5 peu efficace, 1 normal, 1,6 super efficace ; dir : sens du recul
function SFX.Hit(a, str, dir)
  if not a or not SFX.enabled then return end
  a.hit = { t = 0, str = str or 1, dir = dir or 0 }
end

function SFX.Faint(a)
  if not a or not SFX.enabled then return false end
  a.faint = 0
  return true
end

function SFX.Absorb(a)
  if not a or not SFX.enabled then return false end
  a.absorb = 0
  a.hidden = nil
  return true
end

function SFX.Release(a)
  if not a or not SFX.enabled then return false end
  a.absorb = nil
  a.hidden = nil
  a.enter = { t = 0, dur = 0.45, burst = false }
  return true
end

local function MakePool(a)
  a.pool = a.pool or {}
end

function SFX.Burst(a, n, r, g, b)
  if not a or not SFX.enabled then return end
  if _PF_NS.DB and _PF_NS.DB.compact then n = floor(n / 2) end
  MakePool(a)
  for i = 1, n do
    if a.nparts >= 12 then break end
    a.nparts = a.nparts + 1
    local tx = a.pool[a.nparts]
    if not tx then
      tx = a.frame:CreateTexture(nil, "OVERLAY", nil, 4)
      tx:SetColorTexture(1, 1, 1, 1)
      if tx.SetBlendMode then tx:SetBlendMode("ADD") end
      a.pool[a.nparts] = tx
    end
    local ang = math.random() * 2 * pi
    local sp = 18 + math.random() * 34
    a.parts[a.nparts] = {
      x = (math.random() - 0.5) * a.bw * 0.5, y = a.bh * (0.2 + math.random() * 0.55),
      vx = cos(ang) * sp, vy = sin(ang) * sp * 0.8 + 14, age = 0, life = 0.6 + math.random() * 0.5,
      size = 3 + floor(math.random() * 3), r = r, g = g, b = b,
    }
    tx:SetColorTexture(r, g, b, 1)
  end
end

-- ---------- calcul de la pose ----------
local function Glows(a)
  if not a.g1 then
    local fr = a.frame
    a.g1 = fr:CreateTexture(nil, "OVERLAY", nil, 3)
    a.g2 = fr:CreateTexture(nil, "OVERLAY", nil, 3)
    for _, g in ipairs({ a.g1, a.g2 }) do
      if g.SetBlendMode then g:SetBlendMode("ADD") end
      g:SetAllPoints(a.tex)
    end
  end
end

local function Zzz(a, on, t)
  if not on then
    if a.zz and a.zzOn then for i = 1, 3 do a.zz[i]:Hide() end a.zzOn = false end
    return
  end
  if not a.zz then
    a.zz = {}
    for i = 1, 3 do
      local fs = a.frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
      fs:SetText(i == 1 and "z" or "Z")
      fs:SetTextColor(0.75, 0.85, 1)
      a.zz[i] = fs
    end
  end
  a.zzOn = true
  for i = 1, 3 do
    local ph = (t * 0.42 + (i - 1) / 3) % 1
    local fs = a.zz[i]
    fs:ClearAllPoints()
    fs:SetPoint("CENTER", a.frame, "BOTTOM", a.bw * (0.16 + ph * 0.2), a.bh * (0.68 + ph * 0.3))
    fs:SetAlpha(sin(ph * pi))
    fs:Show()
  end
end

function SFX.Step(a, dt, idt)
  local P = a.prof
  local mon = a.mon
  local st = mon and mon.status
  a.t = a.t + idt
  local t = a.t
  local sh = a.sh
  if sh and not (st == "frz" or a.faint or a.absorb or a.hidden or a.static) then
    -- image suivante de la planche (repos : le rythme du sprite lui-meme ; sommeil : deux fois plus lent)
    a.shT = a.shT + idt * ((st == "slp") and 0.5 or 1)
    a.shI = floor(a.shT / sh.dt) % sh.nseq + 1
  end
  local dx, dy, sx, sy, rot, al = 0, 0, 1, 1, 0, 1
  local gl, glr, glg, glb, crop = 0, 1, 1, 1, 0
  local tr, tg, tb = 1, 1, 1          -- multiplicateur de teinte

  -- ----- repos : respiration + flottement -----
  local still = a.static or st == "frz" or a.faint or a.absorb or a.hidden
  if not still then
    local wm = (st == "slp") and 0.55 or 1
    local w = t * P.w * wm + a.ph
    local br = sin(w - 0.6)
    dy = P.hover + sin(w) * P.amp
    sy = 1 + br * P.br * ((st == "slp") and 1.8 or 1)
    sx = 1 - br * P.br * 0.5
    if P.hop then
      local hp = (t * 0.55 + a.ph) % 1
      if hp < 0.3 then dy = dy + sin(hp / 0.3 * pi) * 11 end
    end
  elseif a.static then
    dy = 0
  end

  -- ----- statut : teinte et mouvement en boucle -----
  local target = (st and STATUS_COL[st]) and 1 or 0
  if st and STATUS_COL[st] then a.scol = st end
  a.sm = a.sm + (target - a.sm) * min(1, (idt + 0.001) * 8)
  if target == 0 and a.sm < 0.02 then a.sm = 0 a.scol = nil end
  local sk = a.scol
  if sk and a.sm > 0 then
    local c = STATUS_COL[sk]
    local m
    if sk == "psn" then
      m = 0.35 + 0.25 * sin(t * 3.2)
      dy = dy - 0.6 * (0.5 + 0.5 * sin(t * 3.2))
    elseif sk == "brn" then
      m = 0.30 + 0.20 * sin(t * 19) + 0.15 * sin(t * 7.3)
      dy = dy + 0.9 * sin(t * 23)
    elseif sk == "par" then
      local burst = (t % 1.3) < 0.28
      m = burst and 0.85 or 0.12
      if burst then dx = dx + ((floor(t * 60) % 2) * 2 - 1) * 1.8 end
    elseif sk == "slp" then
      m = 0.45
      rot = sin(t * 1.7) * 0.07
      dx = dx + sin(t * 1.7) * 2.5
    else   -- frz
      m = 0.55 + 0.1 * sin(t * 5)
    end
    m = max(0, min(1, m)) * a.sm
    tr, tg, tb = lerp(1, c[1], m), lerp(1, c[2], m), lerp(1, c[3], m)
  end
  Zzz(a, a.frame and sk == "slp" and a.sm > 0.3 and not a.faint and not a.hidden, t)

  -- ----- entree : pop depuis la Ball, eclair, etincelles si chromatique -----
  local en = a.enter
  if en then
    en.t = en.t + dt
    if en.t < 0 then
      al = 0
    else
      local k = min(1, en.t / en.dur)
      local s = max(0.02, eob(k))
      sx, sy = sx * s, sy * s
      al = al * min(1, k * 3.5)
      dy = dy + (1 - k) * 8
      local g = (1 - k) * (1 - k) * 0.9
      if en.shiny then glr, glg, glb = 1, 0.85, 0.4 g = g * 1.1 end
      if g > gl then gl = g end
      if en.burst and en.shiny and en.t >= 0.12 then
        en.burst = false
        SFX.Burst(a, 9, 1, 0.9, 0.45)
      end
      if k >= 1 then a.enter = nil end
    end
  end

  -- ----- attaque : preparation, bond, retour -----
  local at = a.atk
  if at then
    at.t = at.t + dt
    local u = at.t
    if at.self_ then
      if u >= 0.45 then a.atk = nil else
        local p = u / 0.45
        dy = dy + sin(p * pi) * 9
        local q = max(0, (p - 0.7) / 0.3)
        sy = sy * (1 - 0.08 * sin(q * pi))
        sx = sx * (1 + 0.06 * sin(q * pi))
        local g = 0.35 * sin(p * pi)
        if g > gl then gl = g glr, glg, glb = 1, 1, 0.8 end
      end
    elseif u >= 0.6 then
      a.atk = nil
    else
      local d = at.dir
      if u < 0.12 then
        local p = u / 0.12
        sy, sx = sy * (1 - 0.12 * p), sx * (1 + 0.08 * p)
        dx = dx - d * 3 * p
      elseif u < 0.30 then
        local p = (u - 0.12) / 0.18
        local e = 1 - (1 - p) * (1 - p)
        dx = dx + d * lerp(-3, at.reach, e)
        dy = dy + sin(p * pi) * (at.reach > 0 and 5 or 0)
        sy, sx = sy * lerp(0.88, 1.10, e), sx * lerp(1.08, 0.94, e)
      else
        local p = (u - 0.30) / 0.30
        local e = p * p * (3 - 2 * p)
        dx = dx + d * at.reach * (1 - e)
        sy, sx = sy * lerp(1.10, 1, e), sx * lerp(0.94, 1, e)
      end
    end
  end

  -- ----- coup recu : eclair blanc, teinte rouge, recul, ecrasement -----
  local h = a.hit
  if h then
    h.t = h.t + dt
    local u = h.t / 0.55
    if u >= 1 then a.hit = nil else
      local str = h.str
      if h.t < 0.09 and str >= 1 then
        if 0.9 > gl then gl = 0.9 glr, glg, glb = 1, 1, 1 end
      end
      local rk = max(0, 1 - h.t / 0.45) * min(1, str)
      tg, tb = lerp(tg, 0.25, rk * 0.9), lerp(tb, 0.25, rk * 0.9)
      dx = dx + h.dir * 7 * str * sin(min(1, u * 1.6) * pi) * (1 - u)
      local sq = (1 - u) * (1 - u) * 0.11 * str
      sx, sy = sx * (1 + sq), sy * (1 - sq)
    end
  end

  -- ----- K.O. : le Pokemon s'enfonce dans le sol en s'estompant -----
  if a.faint then
    a.faint = a.faint + dt
    local k = min(1, a.faint / 0.9)
    crop = k ^ 1.4
    al = al * (1 - k * k)
    tg, tb = lerp(tg, 0.6, 1 - k), lerp(tb, 0.6, 1 - k)
    if k >= 1 then a.hidden = true a.faint = nil end
  end

  -- ----- capture : le Pokemon est aspire dans la Ball -----
  if a.absorb then
    a.absorb = a.absorb + dt
    local k = min(1, a.absorb / 0.35)
    local s = max(0.02, (1 - k) * (1 - k))
    sx, sy = sx * s, sy * s
    dy = dy + k * 18
    local g = sin(k * pi)
    if g > gl then gl = g glr, glg, glb = 1, 1, 1 end
    if k >= 1 then a.hidden = true end
  end
  if a.hidden then al = 0 end

  -- ----- parametres imposes de l'exterieur (ecran d'evolution) -----
  local ex = a.ext
  if ex.glow and ex.glow > gl then gl = ex.glow glr, glg, glb = 1, 1, 1 end
  if ex.pulse then sx, sy = sx * (1 + ex.pulse), sy * (1 + ex.pulse) end
  if ex.sil then al = al * (1 - ex.sil) end        -- silhouette blanche : la vraie couleur disparait sous les copies blanches

  -- ----- application -----
  local tint = a.tint
  local r, g, b = tint[1] * tr, tint[2] * tg, tint[3] * tb
  SFX.Apply(a, dx, dy, sx, sy, rot, al, r, g, b, gl, glr, glg, glb, crop)

  -- ----- etincelles -----
  local np = a.nparts
  if np > 0 then
    local i = 1
    while i <= a.nparts do
      local p = a.parts[i]
      p.age = p.age + dt
      local tx = a.pool[i]
      if p.age >= p.life then
        -- retire en echangeant avec le dernier
        local last = a.nparts
        a.pool[i], a.pool[last] = a.pool[last], a.pool[i]
        a.parts[i] = a.parts[last]
        a.parts[last] = nil
        a.nparts = last - 1
        tx:Hide()
      else
        local k = p.age / p.life
        tx:ClearAllPoints()
        tx:SetPoint("CENTER", a.frame, "BOTTOM", p.x + p.vx * p.age, p.y + p.vy * p.age - 20 * p.age * p.age)
        tx:SetSize(p.size, p.size)
        tx:SetAlpha(1 - k)
        tx:Show()
        i = i + 1
      end
    end
  end
end

function SFX.Apply(a, dx, dy, sx, sy, rot, al, r, g, b, gl, glr, glg, glb, crop)
  local tex = a.tex
  local l = a.l
  if not l then l = {} a.l = l tex:ClearAllPoints() end
  if l.dx ~= dx or l.dy ~= dy then
    tex:SetPoint("BOTTOM", a.rel, a.relPt, a.bx + dx, a.by + dy)
    l.dx, l.dy = dx, dy
  end
  local w, h = a.bw * sx, a.bh * sy * (1 - crop)
  if w < 1 then w = 1 end
  if h < 1 then h = 1 end
  if l.w ~= w or l.h ~= h then tex:SetSize(w, h) l.w, l.h = w, h end
  if l.al ~= al then tex:SetAlpha(al) l.al = al end
  if l.r ~= r or l.g ~= g or l.b ~= b then a.ovc(tex, r, g, b) l.r, l.g, l.b = r, g, b end
  local sh = a.sh
  local cell
  if sh then
    -- planche animee : SetTexCoord (cellule + decoupe + rotation en 8 valeurs) ; rotation limitee a la gouttiere
    cell = sh.seq[a.shI or 1]
    local lim = 2.5 / (max(sh.cw, sh.ch) / 2)
    if rot > lim then rot = lim elseif rot < -lim then rot = -lim end
    if crop > 0 then rot = 0 end
    if l.cell ~= cell or (l.crop or 0) ~= crop or (l.srot or 0) ~= rot or (rot ~= 0 and (l.uvw ~= w or l.uvh ~= h)) then
      PokeFlyBW.SetUV(tex, sh, cell, crop, rot, w, h / (1 - crop))
      l.cell, l.crop, l.srot, l.uvw, l.uvh = cell, crop, rot, w, h
    end
    a.lcrop = 0
    a.lrot = 0
  else
    if (l.crop or 0) ~= crop then
      if crop > 0 then tex:SetTexCoord(0, 1, 0, 1 - crop) elseif l.crop and l.crop > 0 then tex:SetTexCoord(0, 1, 0, 1) l.rot = nil end
      l.crop = crop
    end
    if tex.SetRotation and crop == 0 and (l.rot or 0) ~= rot then tex:SetRotation(rot) l.rot = rot end
    a.lcrop = crop
    a.lrot = rot
  end
  -- lueur additive (meme sprite, memes coordonnees)
  if gl > 0.01 and al > 0.01 and tex:IsVisible() then
    Glows(a)
    if a.gpath ~= a.path then
      a.ost(a.g1, a.path, nil, nil, "NEAREST")
      a.ost(a.g2, a.path, nil, nil, "NEAREST")
      a.gpath = a.path
    end
    if sh then
      if l.gcell ~= cell or l.gcrop ~= crop or l.gsrot ~= rot or (rot ~= 0 and (l.guvw ~= w or l.guvh ~= h)) then
        PokeFlyBW.SetUV(a.g1, sh, cell, crop, rot, w, h / (1 - crop))
        PokeFlyBW.SetUV(a.g2, sh, cell, crop, rot, w, h / (1 - crop))
        l.gcell, l.gcrop, l.gsrot, l.guvw, l.guvh = cell, crop, rot, w, h
      end
    else
      if crop > 0 then a.g1:SetTexCoord(0, 1, 0, 1 - crop) a.g2:SetTexCoord(0, 1, 0, 1 - crop) a.gcrop = true
      elseif a.gcrop then a.g1:SetTexCoord(0, 1, 0, 1) a.g2:SetTexCoord(0, 1, 0, 1) a.gcrop = false end
      if a.g1.SetRotation and crop == 0 and (l.grot or 0) ~= rot then a.g1:SetRotation(rot) a.g2:SetRotation(rot) l.grot = rot end
    end
    a.g1:SetVertexColor(glr, glg, glb)
    a.g2:SetVertexColor(glr, glg, glb)
    local ga = min(1, gl) * al
    a.g1:SetAlpha(ga)
    a.g2:SetAlpha(ga)
    a.g1:Show() a.g2:Show()
    a.glowOn = true
  elseif a.glowOn then

    a.g1:Hide() a.g2:Hide()
    a.glowOn = false
    l.gcell = nil
  end
end

-- appele une fois par image par le "watcher" de PokeFly.lua (uniquement fenetre visible)
-- real = temps reel ; dt = temps multiplie par la vitesse d'animation ; speed = 1 / 2 / 4
function SFX.Tick(real, dt, speed)
  if not SFX.enabled then
    if SFX.wasOn then
      for i = 1, #anims do Reset(anims[i]) end
      SFX.wasOn = false
    end
    return
  end
  SFX.wasOn = true
  local idle = real * (1 + ((speed or 1) - 1) * 0.25)   -- le repos accelere a peine : x4 ne doit pas agiter les sprites
  for i = 1, #anims do
    local a = anims[i]
    if a.tex:IsVisible() then
      if a.real then SFX.Step(a, real, real) else SFX.Step(a, dt, idle) end
    end
  end
end

function SFX.SetEnabled(on)
  SFX.enabled = on and true or false
  if not SFX.enabled then
    for i = 1, #anims do Reset(anims[i]) end
    SFX.wasOn = false
  end
end

function SFX.Count() return #anims end
