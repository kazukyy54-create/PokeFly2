-- World/Centre.lua : interieur du Centre Pokemon. On y entre par la porte (touche E) et on ressort au meme endroit.
-- Melisse (personnage original) soigne l'equipe au comptoir, un PC range les Pokemon, l'autre ouvre les duels entre joueurs de PokeFly.
local _, ns = ...
local sin, pi, min, max, abs, floor = math.sin, math.pi, math.min, math.max, math.abs, math.floor

local C = { ID = "centre" }
ns.Centre = C

-- Piece : x de -150 a 150, y de -100 a 90 autour du centre du monde ; 4 = mur
local X0, X1, Y0, Y1, MUR = -150, 150, -100, 90, 62
local terrain = {}
for j = 0, 159 do
  local y = j * 10 - 800
  if y >= Y0 and y < Y1 then terrain[j + 1] = ("4"):rep(65) .. ("3"):rep(30) .. ("4"):rep(65)
  else terrain[j + 1] = ("4"):rep(160) end
end

ns.Zones.WORLDS[C.ID] = {
  id = C.ID, ville = true, interieur = true, name = "Centre Pokémon", subtitle = "Soins, PC et duels",
  desc = "Mélisse, le PC de stockage et le PC de duel.", biome = "prairie", defaultHour = 11, seed = 4242, levelRange = { 5, 5 },
  wowZones = {}, wildWeights = {}, wildSig = {}, props = {}, trainers = {}, chests = {}, sanctuaries = {},
  depart = { 0, -66, 0 }, plan = { terrain = terrain, sorties = {}, hautes = {} },
}

local function Son(nom)
  if PlaySoundFile and ns.Audio.Enabled() then pcall(PlaySoundFile, ns.Types.SOUND_DIR .. nom .. ".ogg", "SFX") end
end
C.Son = Son

function C.Dedans() return ns.World3D.worldId == C.ID end

-- Monde dont on a pousse la porte
function C.Origine()
  local o = ns.Mon.P and ns.Mon.P.adv and ns.Mon.P.adv.centre
  if type(o) == "table" and ns.Zones.WORLDS[o.world or ""] and o.world ~= C.ID and o.x and o.y then return o end
end

-- ===================== la porte, dans les villes et les mondes =====================
function C.Porte(dx, dy)
  local W3 = ns.World3D
  local e = W3.e
  local ref = { kind = "porte", name = "Centre Pokémon", x = dx, y = dy - 8, r = 24, near = 27 }
  e:AddLabel({ x = dx, y = dy, alt = 47, text = "Centre Pokémon", r = 1, g = 0.62, b = 0.74, size = 14, ref = ref })
  e:AddDecal({ tex = "cercle_sol", x = dx, y = dy - 13, w = 24, h = 24, spin = 0.5, r = 1, g = 0.50, b = 0.56, a = 0.45, add = true, pulse = 2.2 })
  W3.npcs[#W3.npcs + 1] = ref
  return ref
end

function C.Entrer(ref)
  local P = ns.Mon.P
  P.adv.centre = { world = ns.World3D.worldId, x = floor(ref.x), y = floor(ref.y - 17) }
  Son("porte")
  ns.App.TravelTo(C.ID, true)
end

function C.Sortir()
  local o = C.Origine()
  Son("porte")
  if o then ns.App.TravelTo(o.world, true, nil, { x = o.x, y = o.y, yaw = pi })
  else ns.App.TravelTo("bourgpalette", true) end
end

-- ===================== construction =====================
local BOIS = { tex = "f_bois", r = 0.92, g = 0.74, b = 0.56, su = 1, sv = 0.4 }
local function Teinte(r, g, b) return { r = r, g = g, b = b } end

local function Fauteuil(e, x, y, sens, Block)
  local M = ns.M.Shapes
  local a, b = Teinte(0.26, 0.54, 0.54), Teinte(0.40, 0.70, 0.66)
  e:AddMesh({ mesh = M.Box(18, 18, 8, a, b), x = x, y = y, ao = { 12, 12 }, shadow = false, static = true })
  e:AddMesh({ mesh = M.Box(5, 18, 17, a, b), x = x - sens * 8, y = y, bias = -1, shadow = false, static = true })
  for s = -1, 1, 2 do e:AddMesh({ mesh = M.Box(15, 3.4, 12, a, b), x = x + sens * 1.5, y = y + s * 8.4, bias = s < 0 and -3 or -1, shadow = false, static = true }) end
  Block(x, y, 12, "banc", nil, 20, 20, 0)
end

local function Plante(e, x, y, Block)
  e:AddSprite({ tex = "c_plante", w = 28, h = 28, x = x, y = y, foot = 0.04, soft = true, contact = 0.4, static = true })
  Block(x, y, 8, "souche", nil, nil, nil, nil, 6)
end

local function Visiteur(nom, lignes, x, y, cap, t)
  local W3 = ns.World3D
  local ref = { kind = "habitant", name = nom, lines = lignes, x = x, y = y, r = 22, near = 34 }
  W3.AddNpcActor(W3.e, x, y, cap, t, nom, { 0.90, 0.95, 1 }, ref)
  W3.npcs[#W3.npcs + 1] = ref
end

-- Bassin de soin : une lueur par Pokemon, en ronde au-dessus de l'eau
local MX, MY = -35, 78
local LUEURS = { { 1, 0.80, 0.35 }, { 0.50, 1, 0.60 }, { 0.50, 0.80, 1 }, { 1, 0.60, 0.50 }, { 0.80, 0.62, 1 }, { 0.60, 1, 0.95 } }
local function Placer(b, i, n, t, haut)
  local a = t * 1.5 + i / n * 2 * pi
  local c = ns.World3D.e.MAP / 2
  b.x, b.y, b.alt = c + MX + sin(a) * 11, c + MY + sin(a + pi / 2) * 6, 17 + haut + 2 * sin(t * 3 + i)
end

function C.Build(e, W, Block)
  local W3, M = ns.World3D, ns.M.Shapes
  local c = e.MAP / 2
  C.soin, C.duel, C.lueurs, C.sortie = nil, nil, {}, 0.6

  -- Mur du fond
  e:AddMesh({ mesh = M.Plane(X1 - X0, MUR, { tex = "c_mur", r = 1, g = 1, b = 1, glow = true }, false, 0), x = c, y = c + Y1, bias = 30, shadow = false, static = true, plein = true })
  e:AddMesh({ mesh = M.Box(X1 - X0 + 14, 8, MUR + 3, Teinte(0.16, 0.42, 0.42), Teinte(0.80, 0.72, 0.72), nil, MUR), x = c, y = c + Y1 + 4, bias = 28, shadow = false, static = true, plein = true })

  -- Comptoir en U
  local blanc = Teinte(0.98, 0.94, 0.91)
  local plateau = { tex = "c_plateau", r = 1, g = 1, b = 1 }
  for s = -1, 1, 2 do
    e:AddMesh({ mesh = M.Box(11, 40, 17, Teinte(0.30, 0.62, 0.58), blanc), x = c + s * 60, y = c + 70, shadow = false, static = true, plein = true })
    Block(c + s * 60, c + 66, 10, "pierre", nil, 11, 56, 0)
  end
  e:AddMesh({ mesh = M.Box(131, 12, 17, { tex = "c_comptoir", r = 1.1, g = 1.1, b = 1.1, glow = true }, plateau), x = c, y = c + 44, ao = { 70, 10 }, shadow = false, static = true, plein = true })
  Block(c, c + 44, 14, "pierre", nil, 131, 12, 0)

  -- Machine de soin et son ecran
  e:AddMesh({ mesh = M.Box(38, 20, 15, { tex = "c_machine", r = 1, g = 1, b = 1, glow = true }, { tex = "c_machine_haut", r = 1, g = 1, b = 1 }), x = c + MX, y = c + MY, shadow = false, static = true, plein = true })
  C.lampe = e:AddLight({ x = c + MX, y = c + MY - 4, h = 20, r = 0.45, g = 1, b = 0.70, radius = 60, power = 0.12, dayPower = 0.12 })
  C.halo = e:AddDecal({ tex = "cercle_sol", x = c + MX, y = c + MY, w = 46, h = 30, spin = 1.4, r = 0.45, g = 1, b = 0.72, a = 0.9, add = true, alt = 15.6 })
  C.halo.hidden = true

  -- Melisse, derriere le comptoir
  local ref = { kind = "soin", name = "Mélisse la soigneuse", x = c, y = c + 47, r = 26, near = 34 }
  local sp = W3.AddNpcActor(e, c + 8, c + 63, pi, { 1, 1, 1 }, "Mélisse la soigneuse", { 1, 0.62, 0.78 }, ref)
  sp.tex = "soigneuse_0"
  C.soigneuse, C.ref = sp, ref
  W3.npcs[#W3.npcs + 1] = ref

  -- Les deux ordinateurs
  local function Ordi(x, tex, dos, kind, nom, l)
    e:AddMesh({ mesh = M.Box(25, 14, 37, dos, Teinte(dos.r * 1.15, dos.g * 1.15, dos.b * 1.15)), x = c + x, y = c + 81, ao = { 15, 10 }, shadow = false, static = true, plein = true })
    e:AddMesh({ mesh = M.Plane(25, 37, { tex = tex, r = 1, g = 1, b = 1, glow = true }, false, 0), x = c + x, y = c + 73.8, bias = -3, shadow = false, static = true, plein = true })
    e:AddLight({ x = c + x, y = c + 66, h = 24, r = l[1], g = l[2], b = l[3], radius = 46, power = 0.5, dayPower = 0.35, pulse = 2.4 })
    Block(c + x, c + 81, 14, "pierre", nil, 25, 15, 0)
    local q = { kind = kind, name = nom, x = c + x, y = c + 70, r = 22, near = 30 }
    e:AddLabel({ x = c + x, y = c + 74, alt = 38, text = nom, r = 0.7 + l[1] * 0.3, g = 0.7 + l[2] * 0.3, b = 0.7 + l[3] * 0.3, size = 14, ref = q })
    W3.npcs[#W3.npcs + 1] = q
  end
  Ordi(95, "c_pc", Teinte(0.50, 0.58, 0.72), "pc", "PC de stockage", { 0.40, 0.70, 1 })
  Ordi(-95, "c_pc_duel", Teinte(0.70, 0.50, 0.40), "pcduel", "PC de duel", { 1, 0.45, 0.40 })

  -- Meubles
  for s = -1, 1, 2 do
    e:AddMesh({ mesh = M.Box(30, 11, 25, { tex = "c_livres", r = 1, g = 1, b = 1, glow = true }, BOIS), x = c + s * 131, y = c + 84, shadow = false, static = true, plein = true })
    Block(c + s * 131, c + 84, 14, "banc", nil, 30, 12, 0)
    Plante(e, c + s * 74, c + 80, Block)
    Plante(e, c + s * 139, c - 88, Block)
    local tx, ty = c + s * 95.5, c - 47
    e:AddMesh({ mesh = M.Box(25, 19, 9, BOIS, Teinte(0.96, 0.80, 0.60)), x = tx, y = ty, ao = { 15, 12 }, shadow = false, static = true, plein = true })
    Block(tx, ty, 13, "banc", nil, 25, 19, 0)
    Fauteuil(e, tx - 26, ty, 1, Block)
    Fauteuil(e, tx + 26, ty, -1, Block)
  end

  -- Visiteurs
  Visiteur("Duelliste Romain", { "Le PC orange sert aux duels entre joueurs !", "Tu écris le nom d'un joueur, ou tu le prends pour cible, puis tu le défies. Il lui faut aussi l'addon PokeFly." }, c - 128, c + 38, pi * 0.75, { 1.12, 0.86, 0.72 })
  Visiteur("Mamie Odette", { "Mélisse connaît toutes les plantes de la région.", "Le PC bleu garde tous les Pokémon qui ne tiennent pas dans ton équipe. Je m'y perds un peu !" }, c + 95, c - 22, pi, { 0.96, 0.90, 1.10 })

  -- Sortie
  local so = { kind = "sortie", name = "Sortie", x = c, y = c - 90, r = 20, near = 22 }
  W3.npcs[#W3.npcs + 1] = so
  e:AddLight({ x = c, y = c - 20, h = 70, r = 1, g = 0.96, b = 0.90, radius = 220, power = 0.25, dayPower = 0.10 })
end

-- ===================== le soin =====================
local PAS = 0.42            -- temps entre deux lueurs
local ATTENTE = 2.5         -- duree de la melodie

local function Nettoyer()
  local e = ns.World3D.e
  for _, b in ipairs(C.lueurs or {}) do e:Remove(b) end
  C.lueurs = {}
  if C.halo then C.halo.hidden = true end
  if C.lampe then C.lampe.power, C.lampe.dayPower = 0.12, 0.12 end
end

function C.Soigner()
  if C.soin then return end
  C.soin = { t = 0, n = 0, total = #ns.Mon.TeamMons() }
  local W3 = ns.World3D
  local p = W3.partner
  if p then -- ton compagnon part se reposer dans le bassin
    W3.e:Burst({ tex = "etoile_croix", x = p.x, y = p.y, alt = 10, count = 10, speed = 26, vh = 26, size = 8, life = 0.5, r = 0.5, g = 1, b = 0.85, add = true })
    p.hidden = true
  end
end

local function Soin(dt)
  local W3, App, s = ns.World3D, ns.App, C.soin
  local e, c, j = W3.e, W3.e.MAP / 2, C.soigneuse
  W3.keys, W3.speed, W3.nearest = {}, 0, nil
  if W3.partner and s.t < 90 then W3.partner.hidden = true end
  s.t = s.t + dt
  local depart, arrivee = 0.55, 0.55 + s.total * PAS
  if s.t < depart then -- elle va au bassin
    local k = s.t / depart
    j.x, j.y, j.heading = c + 8 - 22 * k, c + 63 + 7 * k, -pi / 2
    return
  end
  local fin = arrivee + 0.25 + ATTENTE
  if s.t < fin then
    j.x, j.y, j.heading = c - 14, c + 70, -pi / 2 + 0.2
    while s.n < s.total and s.t >= depart + s.n * PAS do
      s.n = s.n + 1
      local q = LUEURS[(s.n - 1) % 6 + 1]
      local b = e:AddSprite({ tex = "etoile_croix", w = 15, h = 15, x = c + MX, y = c + MY, alt = 16, foot = 0.5, r = q[1], g = q[2], b = q[3], add = true, unlit = true, bias = -16 })
      b.ne = s.t
      C.lueurs[s.n] = b
      Son("soin_note")
    end
    local monte = max(0, s.t - arrivee - 0.25) / ATTENTE
    for i, b in ipairs(C.lueurs) do -- elles naissent dans l'eau, tournent, puis s'elevent ensemble
      local k = min(1, (s.t - b.ne) / 0.35)
      Placer(b, i, s.total, s.t, -8 + 8 * k + 16 * monte * monte)
      b.w, b.h = 15 * k, 15 * k
    end
    if s.t >= arrivee + 0.25 then
      if not s.joue then s.joue = true Son("soin_fini") end
      local u = s.t - arrivee - 0.25
      local k = 0.5 + 0.5 * sin(u * 2 * pi * 2.2 - pi / 2) -- le bassin respire
      C.halo.hidden = false
      C.halo.a = 0.25 + 0.65 * k
      C.lampe.power, C.lampe.dayPower = 0.3 + 1.1 * k, 0.3 + 0.9 * k
    end
    return
  end
  if not s.fini then -- l'equipe est vraiment soignee ici
    s.fini = true
    ns.Mon.HealTeam()
    Nettoyer()
    W3.RefreshPartner()
    e:Burst({ tex = "etoile_croix", x = W3.x, y = W3.y, alt = 18, count = 18, speed = 34, vh = 40, size = 10, life = 0.9, r = 0.5, g = 1, b = 0.75, add = true })
    e:FloatText(W3.x, W3.y, 36, "Équipe soignée !", { r = 0.42, g = 1, b = 0.60, size = 18, life = 1.6, vh = 14 })
    App.RefreshHUD()
  end
  if W3.partner then W3.partner.hidden = nil end
  local u = s.t - fin
  if u < 0.5 then
    local k = u / 0.5
    j.x, j.y, j.heading = c - 14 + 22 * k, c + 70 - 7 * k, pi / 2
  elseif u < 1.5 then
    j.x, j.y, j.heading, j.tex = c + 8, c + 63, pi, "soigneuse_1" -- elle salue
  else
    j.tex = "soigneuse_0"
    C.soin = nil
    App.Dialogue("Mélisse la soigneuse", { "Et voilà, frais comme la rosée ! Ton équipe est prête.", "Bonne route, et reviens quand tu veux." })
  end
end

-- ===================== le PC de duel : le PvP de PokeFly, sans rien y changer =====================
local function PokeFlyActif()
  local f = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
  local ok, v
  if f then ok, v = pcall(f, "PokeFly") end
  return ok and v and SlashCmdList and SlashCmdList["POKEFLY"] and PokeFlyFrame and true or false
end

function C.DuelOuvert() return C.duel and PokeFlyFrame and PokeFlyFrame:IsShown() and true or false end

function C.Duel()
  if C.DuelOuvert() then return true end
  if not PokeFlyActif() then
    ns.App.Dialogue("PC de duel", { "Connexion impossible...", "Les duels passent par l'addon PokeFly. Installe-le ou active-le dans la liste des addons, puis relance WoW." })
    return false
  end
  Son("pc_on")
  ns.Audio.Stop()
  SlashCmdList["POKEFLY"]("defi")
  if not PokeFlyFrame:IsShown() then ns.App.Theme() return false end
  C.duel = true
  if not (InCombatLockdown and InCombatLockdown()) then
    PokeFlyFrame:ClearAllPoints()
    PokeFlyFrame:SetPoint("CENTER", ns.App.frame or UIParent, "CENTER", 0, 0)
  end
  PokeFlyFrame:Raise()
  return true
end

-- ===================== interactions =====================
C.TEXTE = {
  porte = "Entrer dans le Centre Pokémon", sortie = "Sortir du Centre Pokémon", soin = "Parler à Mélisse (soigner l'équipe)",
  pc = "Allumer le PC de stockage", pcduel = "Allumer le PC de duel (joueur contre joueur)",
}

function C.Interact(ref)
  local App = ns.App
  if C.soin then return false, "Mélisse s'occupe de ton équipe." end
  if ref.kind == "porte" then C.Entrer(ref)
  elseif ref.kind == "sortie" then C.Sortir()
  elseif ref.kind == "soin" then
    App.Dialogue("Mélisse la soigneuse", { "Entre, pose ton sac et souffle un peu !", "Tes Pokémon vont faire un petit tour dans le bassin de lumière." }, C.Soigner)
  elseif ref.kind == "pc" then
    Son("pc_on")
    ns.Panels.Open("team", { pc = true })
  elseif ref.kind == "pcduel" then
    C.Duel()
  end
  return true, C.TEXTE[ref.kind]
end

-- ===================== a chaque image =====================
function C.Update(dt)
  local W3 = ns.World3D
  if C.duel and not C.DuelOuvert() then C.duel = nil ns.App.Theme() end
  if C.soin then Soin(dt) return end
  C.sortie = max(0, (C.sortie or 0) - dt)
  -- On sort en marchant sur le paillasson, vers le bas
  local c = W3.e.MAP / 2
  if C.sortie <= 0 and W3.y - c < -90 and abs(W3.x - c) < 22 and (W3.velY or 0) < -10 then C.Sortir() end
end
