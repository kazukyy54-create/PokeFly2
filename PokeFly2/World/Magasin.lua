-- World/Magasin.lua : intérieur modélisé du Magasin (Poké Mart / Grand Magasin), façon jeux Game Boy.
-- On y entre par la porte (touche E, bruit de porte automatique de supermarché) et on ressort au même endroit.
-- Comptoir gauche : Vendeur Léo (ressources basiques : Balls, Potions, Soins, Pierres, achat et revente).
-- Comptoir droit  : Spécialiste Clara (boutique de CT à usage unique et CS réutilisables à l'infini).
local _, ns = ...
local pi, max, abs, floor = math.pi, math.max, math.abs, math.floor

local M = { ID = "magasin" }
ns.Magasin = M

-- Pièce : x de -160 à 160, y de -100 à 90 autour du centre du monde ; 4 = mur
local X0, X1, Y0, Y1, MUR = -160, 160, -100, 90, 62
local terrain = {}
for j = 0, 159 do
  local y = j * 10 - 800
  if y >= Y0 and y < Y1 then
    terrain[j + 1] = ("4"):rep(64) .. ("3"):rep(32) .. ("4"):rep(64)
  else
    terrain[j + 1] = ("4"):rep(160)
  end
end

ns.Zones.WORLDS[M.ID] = {
  id = M.ID, ville = true, interieur = true, name = "Boutique Poké Mart", subtitle = "Ressources, CT & CS",
  desc = "Vendeur de ressources basiques à gauche, spécialiste CT & CS à droite.", biome = "prairie",
  defaultHour = 11, seed = 4343, levelRange = { 5, 5 },
  wowZones = {}, wildWeights = {}, wildSig = {}, props = {}, trainers = {}, chests = {}, sanctuaries = {},
  depart = { 0, -68, 0 }, plan = { terrain = terrain, sorties = {}, hautes = {} },
}

local function Son(nom)
  if PlaySoundFile and ns.Audio and ns.Audio.Enabled and ns.Audio.Enabled() then
    pcall(PlaySoundFile, ns.Types.SOUND_DIR .. nom .. ".ogg", "SFX")
  end
end
M.Son = Son

function M.Dedans() return ns.World3D.worldId == M.ID end

function M.Origine()
  local o = ns.Mon.P and ns.Mon.P.adv and ns.Mon.P.adv.magasin
  if type(o) == "table" and ns.Zones.WORLDS[o.world or ""] and o.world ~= M.ID and o.x and o.y then return o end
end

-- ===================== la porte automatique dans les villes et mondes =====================
function M.Porte(dx, dy, nom)
  local W3 = ns.World3D
  local e = W3.e
  local label = nom or "Boutique Poké Mart"
  local ref = { kind = "porte_magasin", name = label, x = dx, y = dy - 8, r = 24, near = 27 }
  e:AddLabel({ x = dx, y = dy, alt = 47, text = label, r = 0.48, g = 0.86, b = 1.0, size = 14, ref = ref })
  e:AddDecal({ tex = "cercle_sol", x = dx, y = dy - 13, w = 24, h = 24, spin = 0.55, r = 0.35, g = 0.78, b = 1.0, a = 0.48, add = true, pulse = 2.2 })
  W3.npcs[#W3.npcs + 1] = ref
  return ref
end

function M.Entrer(ref)
  local P = ns.Mon.P
  P.adv.magasin = { world = ns.World3D.worldId, x = floor(ref.x), y = floor(ref.y - 17), nom = ref.name }
  ns.Zones.WORLDS[M.ID].name = ref.name or "Boutique Poké Mart"
  Son("porte_magasin")
  ns.App.TravelTo(M.ID, true)
end

function M.Sortir()
  local o = M.Origine()
  Son("porte_magasin")
  if o then ns.App.TravelTo(o.world, true, nil, { x = o.x, y = o.y, yaw = pi })
  else ns.App.TravelTo("bourgpalette", true) end
end

-- ===================== construction de l'intérieur =====================
local function Teinte(r, g, b) return { r = r, g = g, b = b } end

local function Plante(e, x, y, Block)
  e:AddSprite({ tex = "c_plante", w = 26, h = 26, x = x, y = y, foot = 0.04, soft = true, contact = 0.4, static = true })
  Block(x, y, 8, "souche", nil, nil, nil, nil, 6)
end

local function Rayon(e, x, y, w, d, h, tex, cap, Block)
  local S = ns.M.Shapes
  e:AddMesh({
    mesh = S.Box(w, d, h, { tex = tex, r = 1.02, g = 1.02, b = 1.02, glow = true }, cap),
    x = x, y = y, ao = { w * 0.55, d * 0.65 }, shadow = false, static = true, plein = true,
  })
  Block(x, y, max(w, d) * 0.5, "pierre", nil, w, d, 0)
end

local function Visiteur(nom, lignes, x, y, cap, tint)
  local W3 = ns.World3D
  local ref = { kind = "habitant", name = nom, lines = lignes, x = x, y = y, r = 22, near = 34 }
  W3.AddNpcActor(W3.e, x, y, cap, tint, nom, { 0.90, 0.96, 1.0 }, ref)
  W3.npcs[#W3.npcs + 1] = ref
end

function M.Build(e, W, Block)
  local W3, S = ns.World3D, ns.M.Shapes
  local c = e.MAP / 2
  M.sortie = 0.6

  -- Mur du fond du supermarché Poké Mart
  e:AddMesh({ mesh = S.Plane(X1 - X0, MUR, { tex = "m_mur", r = 1, g = 1, b = 1, glow = true }, false, 0), x = c, y = c + Y1, bias = 30, shadow = false, static = true, plein = true })
  e:AddMesh({ mesh = S.Box(X1 - X0 + 14, 8, MUR + 3, Teinte(0.16, 0.34, 0.62), Teinte(0.70, 0.78, 0.88), nil, MUR), x = c, y = c + Y1 + 4, bias = 28, shadow = false, static = true, plein = true })

  local plateau = { tex = "m_plateau", r = 1, g = 1, b = 1 }

  -- ===== COMPTOIR GAUCHE : Ressources basiques (Vendeur Léo) =====
  e:AddMesh({ mesh = S.Box(112, 12, 17, { tex = "m_comptoir", r = 1.06, g = 1.06, b = 1.06, glow = true }, plateau), x = c - 92, y = c + 36, ao = { 60, 10 }, shadow = false, static = true, plein = true })
  e:AddMesh({ mesh = S.Box(11, 52, 17, Teinte(0.24, 0.52, 0.88), plateau), x = c - 36, y = c + 62, shadow = false, static = true, plein = true })
  Block(c - 92, c + 36, 14, "pierre", nil, 114, 14, 0)
  Block(c - 36, c + 62, 10, "pierre", nil, 12, 54, 0)

  -- Rayon d'articles derrière le comptoir gauche
  Rayon(e, c - 108, c + 81, 66, 12, 26, "m_rayon_items", Teinte(0.26, 0.52, 0.86), Block)

  -- PNJ 1 : Vendeur Léo (ressources basiques : Balls, Potions, Antidotes, Rappels, Pierres)
  local refItems = { kind = "mart_items", name = "Vendeur Léo (Ressources)", x = c - 92, y = c + 30, r = 28, near = 38 }
  W3.AddNpcActor(e, c - 92, c + 56, pi, { 0.76, 0.94, 1.18 }, "Vendeur Léo · Ressources", { 0.45, 0.88, 1.0 }, refItems)
  W3.npcs[#W3.npcs + 1] = refItems
  e:AddLight({ x = c - 92, y = c + 50, h = 28, r = 0.45, g = 0.80, b = 1.0, radius = 84, power = 0.36, dayPower = 0.24 })

  -- ===== COMPTOIR DROIT : Capsules CT & CS (Spécialiste Clara) =====
  e:AddMesh({ mesh = S.Box(112, 12, 17, { tex = "m_comptoir_ct", r = 1.06, g = 1.06, b = 1.06, glow = true }, plateau), x = c + 92, y = c + 36, ao = { 60, 10 }, shadow = false, static = true, plein = true })
  e:AddMesh({ mesh = S.Box(11, 52, 17, Teinte(0.46, 0.30, 0.76), plateau), x = c + 36, y = c + 62, shadow = false, static = true, plein = true })
  Block(c + 92, c + 36, 14, "pierre", nil, 114, 14, 0)
  Block(c + 36, c + 62, 10, "pierre", nil, 12, 54, 0)

  -- Présentoir lumineux de CT & CS derrière le comptoir droit
  Rayon(e, c + 108, c + 81, 66, 12, 26, "m_rayon_ct", Teinte(0.56, 0.38, 0.88), Block)

  -- PNJ 2 : Spécialiste Clara (boutique CT & CS)
  local refCT = { kind = "mart_ctcs", name = "Spécialiste Clara (CT & CS)", x = c + 92, y = c + 30, r = 28, near = 38 }
  W3.AddNpcActor(e, c + 92, c + 56, pi, { 1.06, 0.78, 1.18 }, "Spécialiste Clara · CT & CS", { 0.92, 0.70, 1.0 }, refCT)
  W3.npcs[#W3.npcs + 1] = refCT
  e:AddLight({ x = c + 92, y = c + 50, h = 28, r = 0.86, g = 0.56, b = 1.0, radius = 84, power = 0.42, dayPower = 0.28 })

  -- ===== RAYONS DU SUPERMARCHÉ (allées gauche et droite) =====
  Rayon(e, c - 98, c - 26, 68, 18, 24, "m_rayon_items", Teinte(0.32, 0.62, 0.92), Block)
  Rayon(e, c + 98, c - 26, 68, 18, 24, "m_rayon_ct", Teinte(0.58, 0.42, 0.88), Block)

  -- Réfrigérateur vitré de boissons au fond entre les comptoirs
  e:AddMesh({
    mesh = S.Box(26, 14, 34, { tex = "m_frigo", r = 1.02, g = 1.02, b = 1.02, glow = true }, Teinte(0.34, 0.58, 0.88)),
    x = c, y = c + 81, ao = { 16, 10 }, shadow = false, static = true, plein = true,
  })
  Block(c, c + 81, 15, "pierre", nil, 26, 16, 0)

  -- Plantes d'accueil dans les coins
  Plante(e, c - 144, c - 86, Block)
  Plante(e, c + 144, c - 86, Block)
  Plante(e, c - 146, c + 80, Block)
  Plante(e, c + 146, c + 80, Block)

  -- Clients / Dresseurs dans les rayons
  Visiteur("Client Thomas", {
    "À gauche, Léo vend toutes les ressources de base : Poké Balls, Potions, Antidotes, Rappels et Pierres d'évolution !",
    "Tu peux aussi lui revendre les objets dont tu n'as plus besoin à moitié prix, comme dans les vieux Poké Marts.",
  }, c - 98, c - 56, 0, { 0.86, 0.98, 0.84 })
  Visiteur("Dresseuse Léa", {
    "À droite, Clara vend des CT et des CS ! Une CT sert une seule fois, alors réfléchis bien au Pokémon choisi.",
    "Les CS comme Coupe, Vol ou Surf sont réutilisables à l'infini : achète-les une fois et elles restent dans ton sac !",
  }, c + 98, c - 56, 0, { 1.10, 0.88, 0.96 })

  -- Sortie : paillasson de porte automatique au sud
  local so = { kind = "sortie_magasin", name = "Sortir du magasin", x = c, y = c - 90, r = 22, near = 24 }
  e:AddDecal({ tex = "cercle_sol", x = c, y = c - 90, w = 26, h = 26, spin = 0.5, r = 0.45, g = 0.85, b = 1.0, a = 0.36, add = true, pulse = 2.0 })
  W3.npcs[#W3.npcs + 1] = so

  -- Éclairage lumineux de supermarché
  e:AddLight({ x = c, y = c - 14, h = 76, r = 0.96, g = 0.98, b = 1.0, radius = 240, power = 0.28, dayPower = 0.14 })
end

-- ===================== interactions =====================
M.TEXTE = {
  porte_magasin = "Entrer dans le Magasin Poké Mart",
  sortie_magasin = "Sortir du Magasin",
  mart_items = "Parler à Léo (Acheter / vendre des ressources basiques)",
  mart_ctcs = "Parler à Clara (Acheter des CT et CS)",
}

function M.Interact(ref)
  local App = ns.App
  if ref.kind == "porte_magasin" then
    M.Entrer(ref)
  elseif ref.kind == "sortie_magasin" then
    M.Sortir()
  elseif ref.kind == "mart_items" then
    App.Dialogue("Vendeur Léo", {
      "Bienvenue au Poké Mart ! Je m'occupe des Poké Balls, soins et ressources basiques.",
      "Tu peux acheter en lot ou revendre tes objets superflus !",
    }, function()
      ns.Panels.Open("bag", { shop = true })
    end)
  elseif ref.kind == "mart_ctcs" then
    App.Dialogue("Spécialiste Clara", {
      "Bienvenue au comptoir des Capsules Techniques et Secrètes !",
      "Les CT apprennent une attaque puissante (usage unique), et les CS sont réutilisables à l'infini.",
    }, function()
      ns.Panels.Open("bag", { ctcs = true })
    end)
  end
  return true, M.TEXTE[ref.kind]
end

function M.Update(dt)
  local W3 = ns.World3D
  M.sortie = max(0, (M.sortie or 0) - dt)
  local c = W3.e.MAP / 2
  if M.sortie <= 0 and W3.y - c < -90 and abs(W3.x - c) < 24 and (W3.velY or 0) < -10 then
    M.Sortir()
  end
end
