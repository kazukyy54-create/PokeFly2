-- World/Maison.lua : intérieur chaleureux des maisons des villes (façon Game Boy).
-- « Ta maison » a un étage : l'escalier mène à ta chambre (lit, peluches, télé, console, PC).
-- Entrer et sortir joue un bruit de porte en bois (Sounds/porte_bois.ogg).
-- Dans « Ta maison », Maman soigne ton équipe gratuitement ; dans les autres maisons, l'habitant t'accueille.
local _, ns = ...
local pi, max, abs, floor = math.pi, math.max, math.abs, math.floor

local H = { ID = "maison" }
ns.Maison = H

-- Pièce : x de -130 à 130, y de -90 à 80 autour du centre du monde ; 4 = mur
local X0, X1, Y0, Y1, MUR = -130, 130, -90, 80, 60
local terrain = {}
for j = 0, 159 do
  local y = j * 10 - 800
  if y >= Y0 and y < Y1 then
    terrain[j + 1] = ("4"):rep(67) .. ("3"):rep(26) .. ("4"):rep(67)
  else
    terrain[j + 1] = ("4"):rep(160)
  end
end

ns.Zones.WORLDS[H.ID] = {
  id = H.ID, ville = true, interieur = true, name = "Maison", subtitle = "Intérieur chaleureux",
  desc = "Une maison accueillante.", biome = "prairie", defaultHour = 11, seed = 4444, levelRange = { 5, 5 },
  wowZones = {}, wildWeights = {}, wildSig = {}, props = {}, trainers = {}, chests = {}, sanctuaries = {},
  depart = { 0, -60, 0 }, plan = { terrain = terrain, sorties = {}, hautes = {} },
}

-- Ta chambre, à l'étage : même pièce, même taille
local CH = "chambre"
ns.Zones.WORLDS[CH] = {
  id = CH, ville = true, interieur = true, name = "Ta chambre", subtitle = "À l'étage de ta maison",
  desc = "Ton lit, tes peluches et ta console.", biome = "prairie", defaultHour = 11, seed = 4445, levelRange = { 5, 5 },
  wowZones = {}, wildWeights = {}, wildSig = {}, props = {}, trainers = {}, chests = {}, sanctuaries = {},
  depart = { 97, 10, pi }, plan = { terrain = terrain, sorties = {}, hautes = {} },
}

local function Son(nom)
  if PlaySoundFile and ns.Audio and ns.Audio.Enabled and ns.Audio.Enabled() then
    pcall(PlaySoundFile, ns.Types.SOUND_DIR .. nom .. ".ogg", "SFX")
  end
end
H.Son = Son

function H.Dedans() return ns.World3D.worldId == H.ID or ns.World3D.worldId == CH end

function H.Origine()
  local o = ns.Mon.P and ns.Mon.P.adv and ns.Mon.P.adv.maison
  if type(o) == "table" and ns.Zones.WORLDS[o.world or ""] and o.world ~= H.ID and o.world ~= CH and o.x and o.y then return o end
end

-- ===================== la porte en bois devant chaque maison =====================
function H.Porte(dx, dy, opts)
  opts = opts or {}
  local W3 = ns.World3D
  local e = W3.e
  local titre = opts.nom or (opts.resident and ("Maison de " .. opts.resident) or "Maison")
  local ref = {
    kind = "porte_maison",
    name = titre,
    resident = opts.resident,
    lines = opts.lines,
    isHome = opts.isHome and true or false,
    tint = opts.tint,
    x = dx, y = dy - 8, r = 22, near = 26,
  }
  e:AddDecal({ tex = "cercle_sol", x = dx, y = dy - 12, w = 20, h = 20, spin = 0.35, r = 1.0, g = 0.80, b = 0.45, a = 0.38, add = true, pulse = 1.8 })
  W3.npcs[#W3.npcs + 1] = ref
  return ref
end

function H.Entrer(ref)
  local P = ns.Mon.P
  P.adv.maison = {
    world = ns.World3D.worldId,
    x = floor(ref.x),
    y = floor(ref.y - 17),
    nom = ref.name,
    resident = ref.resident,
    lines = ref.lines,
    isHome = ref.isHome,
    tint = ref.tint,
  }
  ns.Zones.WORLDS[H.ID].name = ref.name or "Maison"
  Son("porte_bois")
  ns.App.TravelTo(H.ID, true)
end

function H.Sortir()
  local o = H.Origine()
  Son("porte_bois")
  if o then ns.App.TravelTo(o.world, true, nil, { x = o.x, y = o.y, yaw = pi })
  else ns.App.TravelTo("bourgpalette", true) end
end

-- ===================== construction de l'intérieur =====================
local BOIS = { tex = "f_bois", r = 0.92, g = 0.74, b = 0.56, su = 1, sv = 0.4 }
local function Teinte(r, g, b) return { r = r, g = g, b = b } end

function H.Build(e, W, Block)
  local W3, S = ns.World3D, ns.M.Shapes
  local c = e.MAP / 2
  H.sortie = 0.6

  local info = H.Origine() or {}

  -- Mur du fond chaleureux
  e:AddMesh({ mesh = S.Plane(X1 - X0, MUR, { tex = "h_mur", r = 1, g = 1, b = 1, glow = true }, false, 0), x = c, y = c + Y1, bias = 30, shadow = false, static = true, plein = true })
  e:AddMesh({ mesh = S.Box(X1 - X0 + 14, 8, MUR + 3, Teinte(0.42, 0.28, 0.18), Teinte(0.76, 0.64, 0.52), nil, MUR), x = c, y = c + Y1 + 4, bias = 28, shadow = false, static = true, plein = true })

  -- Cuisine / buffet à gauche contre le mur
  e:AddMesh({ mesh = S.Box(54, 16, 18, { tex = "h_cuisine", r = 1, g = 1, b = 1, glow = true }, Teinte(0.95, 0.90, 0.82)), x = c - 86, y = c + 68, ao = { 30, 11 }, shadow = false, static = true, plein = true })
  Block(c - 86, c + 68, 16, "banc", nil, 56, 18, 0)

  -- Téléviseur rétro + console au centre contre le mur (interaction amusante façon Game Boy !)
  e:AddSprite({ tex = "h_tv", w = 28, h = 28, x = c, y = c + 70, foot = 0.04, blob = true, soft = true, contact = 0.45, static = true })
  Block(c, c + 70, 12, "banc", nil, 24, 14, 0)
  local tvRef = {
    kind = "habitant", name = "Téléviseur",
    lines = { "À la télé, un monsieur vend un balai qui balaie tout seul... à condition de le tenir.", "Mieux vaut partir à l'aventure !" },
    x = c, y = c + 56, r = 20, near = 28,
  }
  W3.npcs[#W3.npcs + 1] = tvRef

  if info.isHome then
    -- L'escalier vers ta chambre, contre le mur du fond
    for k = 1, 7 do
      e:AddMesh({ mesh = S.Box(38, 7.2, k * 5, { tex = "h_marche", r = 0.94 - k * 0.02, g = 0.92 - k * 0.03, b = 0.90 - k * 0.04, su = 1, sv = 0.2 }, Teinte(0.90, 0.70, 0.48)), x = c + 97, y = c + 27 + k * 7.2, shadow = false, static = true, plein = true })
    end
    for s = -1, 1, 2 do
      e:AddMesh({ mesh = S.Box(3, 50, 14, Teinte(0.50, 0.32, 0.20), Teinte(0.70, 0.48, 0.30)), x = c + 97 + s * 20.5, y = c + 55, ao = { 4, 26 }, shadow = false, static = true, plein = true })
    end
    e:AddMesh({ mesh = S.Plane(38, 25, Teinte(0.10, 0.07, 0.08), false, 35), x = c + 97, y = c + Y1 - 0.4, bias = 26, shadow = false, static = true, plein = true })
    Block(c + 97, c + 56, 26, "banc", nil, 44, 50, 0)
    H.Escalier(c + 97, c + 24, "Monter dans ta chambre")
  else
  -- Lit douillet rouge & blanc à droite
  e:AddMesh({ mesh = S.Box(28, 38, 12, Teinte(0.68, 0.44, 0.26), { tex = "h_lit", r = 1, g = 1, b = 1, glow = true }), x = c + 96, y = c + 52, ao = { 18, 22 }, shadow = false, static = true, plein = true })
  Block(c + 96, c + 52, 18, "banc", nil, 30, 40, 0)
  end

  -- Bibliothèque à droite du mur
  e:AddMesh({ mesh = S.Box(28, 12, 26, { tex = "c_livres", r = 1, g = 1, b = 1, glow = true }, BOIS), x = c + 52, y = c + 72, shadow = false, static = true, plein = true })
  Block(c + 52, c + 72, 14, "banc", nil, 28, 14, 0)

  -- Table de salon au milieu avec deux tabourets
  e:AddMesh({ mesh = S.Box(34, 22, 10, BOIS, Teinte(0.96, 0.82, 0.64)), x = c, y = c - 4, ao = { 20, 14 }, shadow = false, static = true, plein = true })
  Block(c, c - 4, 16, "banc", nil, 36, 24, 0)
  for s = -1, 1, 2 do
    e:AddMesh({ mesh = S.Box(12, 12, 8, Teinte(0.62, 0.42, 0.26), Teinte(0.84, 0.52, 0.38)), x = c + s * 28, y = c - 4, shadow = false, static = true })
    Block(c + s * 28, c - 4, 8, "banc", nil, 13, 13, 0)
  end

  -- Plantes vertes dans les coins
  for s = -1, 1, 2 do
    e:AddSprite({ tex = "c_plante", w = 24, h = 24, x = c + s * 114, y = c - 74, foot = 0.04, soft = true, contact = 0.4, static = true })
    Block(c + s * 114, c - 74, 8, "souche", nil, nil, nil, nil, 6)
  end

  -- Habitant de la maison (Maman dans « Ta maison » soigne l'équipe !)
  local resName = info.resident or (info.isHome and "Maman" or "Habitant")
  local resLines = info.lines or { "Bienvenue chez moi ! Installe-toi confortablement." }
  local resTint = info.tint or (info.isHome and { 1.12, 0.94, 0.74 } or { 0.96, 0.92, 1.06 })
  local hRef = {
    kind = info.isHome and "nurse" or "habitant",
    name = resName,
    lines = resLines,
    x = c - 46, y = c + 24, r = 24, near = 34,
  }
  W3.AddNpcActor(e, hRef.x, hRef.y, pi * 0.85, resTint, resName, info.isHome and { 1.0, 0.62, 0.76 } or { 1.0, 0.92, 0.76 }, hRef)
  W3.npcs[#W3.npcs + 1] = hRef

  -- Sortie sur le paillasson sud
  local so = { kind = "sortie_maison", name = "Sortir de la maison", x = c, y = c - 80, r = 20, near = 22 }
  W3.npcs[#W3.npcs + 1] = so

  -- Lumière chaude d'intérieur
  e:AddLight({ x = c, y = c - 10, h = 68, r = 1.0, g = 0.90, b = 0.74, radius = 210, power = 0.30, dayPower = 0.14 })
end

-- ===================== l'étage =====================
function H.Escalier(x, y, nom)
  local W3 = ns.World3D
  local ref = { kind = "escalier", name = nom, x = x, y = y, r = 22, near = 25 }
  W3.e:AddDecal({ tex = "cercle_sol", x = x, y = y - 4, w = 24, h = 20, spin = 0.35, r = 1.0, g = 0.80, b = 0.45, a = 0.40, add = true, pulse = 1.8 })
  W3.npcs[#W3.npcs + 1] = ref
  return ref
end

-- Plusieurs répliques : une différente à chaque fois
local function Objet(x, y, nom, kind, near, dit)
  local W3 = ns.World3D
  local ref = { kind = kind, name = nom, x = x, y = y, r = 20, near = near or 26, dit = dit }
  W3.npcs[#W3.npcs + 1] = ref
  return ref
end

function H.Chambre(e, W, Block)
  local W3, S = ns.World3D, ns.M.Shapes
  local c = e.MAP / 2
  H.sortie, H.dodo, H.tele = 0.6, nil, nil
  local bois = Teinte(0.66, 0.45, 0.29)
  e:AddMesh({ mesh = S.Plane(X1 - X0, MUR, { tex = "ch_mur", r = 1, g = 1, b = 1, glow = true }, false, 0), x = c, y = c + Y1, bias = 30, shadow = false, static = true, plein = true })
  e:AddMesh({ mesh = S.Box(X1 - X0 + 14, 8, MUR + 3, Teinte(0.36, 0.24, 0.18), Teinte(0.72, 0.60, 0.50), nil, MUR), x = c, y = c + Y1 + 4, bias = 28, shadow = false, static = true, plein = true })

  -- Le lit, tête contre le mur
  e:AddMesh({ mesh = S.Box(36, 5, 25, { tex = "ch_lit_pied", r = 1, g = 1, b = 1, glow = true }, bois), x = c - 98, y = c + 74, shadow = false, static = true, plein = true })
  e:AddMesh({ mesh = S.Box(34, 50, 11, { tex = "ch_lit_pied", r = 0.94, g = 0.94, b = 0.94, glow = true }, { tex = "ch_lit", r = 1, g = 1, b = 1, glow = true }), x = c - 98, y = c + 47, ao = { 20, 27 }, shadow = false, static = true, plein = true })
  Block(c - 98, c + 49, 24, "banc", nil, 36, 54, 0)
  Objet(c - 74, c + 40, "Ton lit", "lit", 26)
  e:AddMesh({ mesh = S.Box(15, 13, 12, { tex = "ch_coffre", r = 1, g = 1, b = 1, glow = true }, Teinte(0.86, 0.64, 0.42)), x = c - 70, y = c + 72, shadow = false, static = true, plein = true })
  Block(c - 70, c + 72, 9, "banc", nil, 16, 14, 0)
  e:AddLight({ x = c - 70, y = c + 70, h = 24, r = 1, g = 0.78, b = 0.46, radius = 70, power = 0.5, dayPower = 0.30, halo = 14 })

  -- Peluches : deux sur le lit, trois sur le coffre à jouets, une géante par terre, et celle de ton premier Pokémon
  local function Peluche(tex, x, y, alt, t, mir)
    return e:AddSprite({ tex = tex, w = t, h = t, x = c + x, y = c + y, alt = alt, foot = 0.04, mirror = mir, soft = true, contact = 0.5, shadow = alt == 0, bias = alt > 0 and -8 or nil, static = true, hero = true, glow = 0.3 })
  end
  Peluche("ch_pel_0", -107, 55, 11, 14)
  Peluche("ch_pel_3", -90, 53, 11, 13, true)
  e:AddMesh({ mesh = S.Box(48, 13, 12, { tex = "ch_coffre", r = 1, g = 1, b = 1, glow = true }, Teinte(0.86, 0.64, 0.42)), x = c - 34, y = c + 71, ao = { 26, 9 }, shadow = false, static = true, plein = true })
  Block(c - 34, c + 71, 16, "banc", nil, 50, 15, 0)
  Peluche("ch_pel_1", -49, 70, 12, 15)
  Peluche("ch_pel_2", -34, 70, 12, 15)
  local st = ns.Mon.P and ns.Mon.P.starter or 25
  local spec = ns.Types.PokeSpriteSpec(st)
  e:AddSprite({ tex = string.format("Poke3D\\p%03d", st), w = 17, h = 17, x = c - 19, y = c + 70, alt = 12, foot = spec.foot, soft = true, contact = 0.5, shadow = false, bias = -8, static = true, hero = true, glow = 0.3 })
  Objet(c - 34, c + 56, "Tes peluches", "peluches", 27, {
    "Chaque peluche a un nom, une date de naissance et un dossier médical.",
    "Celle de " .. ((ns.Roster[st] or {}).name or "ton premier Pokémon") .. " est assise au milieu. C'est la cheffe.",
    "Tu recomptes tes peluches. Il en manque une. Ah non, c'est toi.",
    "La baleine a encore pris toute la place.",
  })
  Peluche("ch_pel_4", -104, -52, 0, 38)
  Block(c - 104, c - 52, 12, "souche", nil, nil, nil, nil, 9)
  Objet(c - 104, c - 52, "Peluche géante", "peluches", 28, {
    "Une peluche champignon plus lourde que toi. Personne ne sait comment elle est montée à l'étage.",
    "Tu lui fais un câlin. Ton moral remonte de 12 points.",
    "Elle te regarde. Elle te juge. Elle a raison.",
  })

  -- La télé, la console et le pouf
  H.ecran = e:AddSprite({ tex = "ch_tv_0", w = 36, h = 36, x = c + 12, y = c + 70, foot = 0.04, blob = true, soft = true, contact = 0.5, glow = true })
  Block(c + 12, c + 70, 15, "banc", nil, 30, 14, 0)
  H.lueur = e:AddLight({ x = c + 12, y = c + 56, h = 18, r = 0.45, g = 0.75, b = 1, radius = 62, power = 0.45, dayPower = 0.28 })
  e:AddSprite({ tex = "ch_console", w = 20, h = 10, x = c + 12, y = c + 48, foot = 0.08, blob = true, soft = true, contact = 0.6, glow = 0.4, static = true })
  Objet(c + 12, c + 44, "Ta console de jeux", "console", 25, {
    "Tu lances « Super Plombier du Dimanche ». Il répare une fuite, puis saute sur un champignon. Classique.",
    "Encore une partie, juste une... Il est trois heures du matin.",
    "Le dernier boss a deux barres de vie. DEUX. Tu poses la manette et tu respires.",
    "« Voulez-vous sauvegarder ? » Oui. Toujours oui.",
    "Tu souffles dans la cartouche. Personne ne sait si ça marche, mais tout le monde le fait.",
    "Le jeu te demande de sortir prendre l'air. Vexant, mais juste.",
  })
  e:AddMesh({ mesh = S.Prism(12, 9, 7.5, 0, 7, Teinte(0.84, 0.36, 0.38), Teinte(0.94, 0.48, 0.48)), x = c + 6, y = c + 8, ao = { 11, 10 }, shadow = false, static = true, plein = true })
  Block(c + 6, c + 8, 9, "corps", nil, nil, nil, nil, 7)

  -- Le PC de la chambre
  e:AddMesh({ mesh = S.Box(25, 14, 34, Teinte(0.50, 0.58, 0.72), Teinte(0.58, 0.67, 0.83)), x = c + 56, y = c + 72, ao = { 15, 10 }, shadow = false, static = true, plein = true })
  e:AddMesh({ mesh = S.Plane(25, 34, { tex = "c_pc", r = 1, g = 1, b = 1, glow = true }, false, 0), x = c + 56, y = c + 64.8, bias = -3, shadow = false, static = true, plein = true })
  Block(c + 56, c + 72, 14, "pierre", nil, 25, 16, 0)
  Objet(c + 56, c + 60, "Ton PC", "pc", 24)

  -- L'escalier qui redescend : trémie dessinée au sol, rambarde autour
  for s = -1, 1, 2 do
    e:AddMesh({ mesh = S.Box(3, 50, 13, Teinte(0.50, 0.32, 0.20), Teinte(0.74, 0.52, 0.34)), x = c + 97 + s * 21, y = c + 53, shadow = false, static = true, plein = true })
  end
  Block(c + 97, c + 54, 26, "banc", nil, 46, 52, 0)
  H.Escalier(c + 97, c + 22, "Redescendre")

  for _, q in ipairs({ { 114, -72 }, { -114, 2 } }) do
    e:AddSprite({ tex = "c_plante", w = 24, h = 24, x = c + q[1], y = c + q[2], foot = 0.04, soft = true, contact = 0.4, static = true })
    Block(c + q[1], c + q[2], 8, "souche", nil, nil, nil, nil, 6)
  end
  e:AddLight({ x = c, y = c - 10, h = 68, r = 1.0, g = 0.90, b = 0.76, radius = 210, power = 0.30, dayPower = 0.14 })
end

-- Une sieste : l'écran s'éteint, l'équipe est soignée, puis le jour revient
function H.Dormir()
  if H.dodo then return end
  H.dodo = 0
  Son("sommeil")
  ns.World3D.e:Fade(1, 0.7, 0.01, 0.01, 0.05)
  ns.App.promptBox:Hide()
end

local REVEIL = {
  "Tu as dormi comme un Ronflex. Ton équipe est en pleine forme !",
  "Encore cinq minutes... Trop tard, tes Pokémon ont déjà faim. Ils sont guéris !",
  "Tu as rêvé que tu étais un Magicarpe. Très reposant. Ton équipe est guérie !",
}

-- ===================== interactions =====================
H.TEXTE = {
  porte_maison = "Entrer dans la maison",
  sortie_maison = "Sortir de la maison",
  escalier = "Prendre l'escalier",
  lit = "Faire une sieste (soigne l'équipe)",
  console = "Jouer à la console",
  peluches = "Regarder les peluches",
}

function H.Interact(ref)
  if ref.kind == "porte_maison" then H.Entrer(ref)
  elseif ref.kind == "sortie_maison" then H.Sortir()
  elseif ref.kind == "escalier" then
    Son("porte_bois")
    local c = ns.World3D.e.MAP / 2
    ns.App.TravelTo(H.ID == ns.World3D.worldId and CH or H.ID, true, nil, { x = c + 97, y = c + 12, yaw = pi })
  elseif ref.kind == "lit" then H.Dormir()
  elseif ref.dit then
    H.n = (H.n or 0) + 1
    if ref.kind == "console" then Son("pc_on") H.tele = 6 end
    ns.App.Dialogue(ref.name, ref.dit[H.n % #ref.dit + 1])
  end
  return true, H.TEXTE[ref.kind]
end

function H.Update(dt)
  local W3 = ns.World3D
  H.sortie = max(0, (H.sortie or 0) - dt)
  local c = W3.e.MAP / 2
  if W3.worldId == CH then
    -- L'écran vit : le jeu tourne plus vite quand tu joues
    H.t = (H.t or 0) + dt * (H.tele and 2.4 or 1)
    if H.tele then H.tele = H.tele - dt if H.tele <= 0 then H.tele = nil end end
    if H.ecran then H.ecran.tex = floor(H.t * 1.8) % 2 == 0 and "ch_tv_0" or "ch_tv_1" end
    if H.dodo then
      W3.keys, W3.speed = {}, 0
      H.dodo = H.dodo + dt
      if H.dodo > 2.4 then
        H.dodo = nil
        ns.Mon.HealTeam()
        W3.RefreshPartner()
        W3.e:Fade(0, 0.8)
        ns.App.RefreshHUD()
        ns.App.Dialogue("Ton lit", REVEIL[math.random(#REVEIL)])
      end
    end
    return
  end
  if H.sortie <= 0 and W3.y - c < -80 and abs(W3.x - c) < 22 and (W3.velY or 0) < -10 then
    H.Sortir()
  end
end
