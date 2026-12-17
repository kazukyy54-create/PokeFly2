-- World/Personnages.lua : donne a chaque PNJ son propre personnage (33 dessins originaux, Media\pnj_*).
-- Le choix vient du nom et du role ; dans un meme lieu, deux PNJ n'ont jamais la meme silhouette.
local _, ns = ...
local P = { pris = {} }
ns.Perso = P

-- { mot cherche dans le nom, personnages possibles du plus au moins ressemblant }
local MOTS = {
  { "Maman", "maman" }, { "Mamie", "mamie", "dame" }, { "Vieille dame", "mamie", "dame" }, { "Grand-mère", "mamie", "dame" }, { "Papi", "papi", "gentleman" },
  { "Vieil homme", "papi", "gentleman" }, { "Vieux ninja", "ninja", "papi" }, { "Vieux marin", "marin", "pecheur" }, { "Grand-père", "papi", "gentleman" },
  { "Professeur", "professeur", "savant" }, { "Professeure", "dame", "savant" }, { "Maîtresse", "dame", "maman" },
  { "Rival", "rival", "sportive" }, { "Rocket", "bandit", "motard" }, { "Aqua", "sbire_mer", "marin" }, { "Magma", "sbire_feu", "bandit" },
  { "Gamin", "gamin", "scout" }, { "Scout", "scout", "gamin" }, { "Fillette", "fillette", "ado" }, { "Jumelle", "fillette", "ado" }, { "Petit frère", "gamin", "scout" },
  { "Enfant des arbres", "scout", "fillette" }, { "Enfant", "fillette", "gamin" }, { "Écolier", "gamin", "scout" }, { "Collégien", "ado", "gamin" }, { "Sœur", "ado", "sportive" }, { "Flora", "ado", "sportive" },
  { "Jeune fille", "fillette", "ado" }, { "Pique-nique", "ado", "fillette" }, { "Campeu", "ranger", "scout" },
  { "Montagnard", "montagnard", "ranger" }, { "Grimpeur", "montagnard", "ranger" }, { "Skieur", "montagnard", "sportive" }, { "Coupeur", "montagnard", "ranger" },
  { "Pêcheur", "pecheur", "marin" }, { "Marin ", "marin", "pecheur" }, { "Docker", "marin", "ingenieur" }, { "Capitaine", "capitaine", "marin" },
  { "Nageuse", "surfeuse", "nageur" }, { "Nageur", "nageur", "surfeuse" }, { "Baigneur", "nageur", "surfeuse" }, { "Plongeu", "nageur", "surfeuse" }, { "Surfeuse", "surfeuse", "nageur" },
  { "Guitariste", "musicien", "motard" }, { "Musicienne", "ado", "musicien" }, { "Jongleur", "musicien", "ado" }, { "Motard", "motard", "bandit" },
  { "Karatéka", "karateka", "sportive" }, { "Maître du Dojo", "karateka", "papi" }, { "Ancien champion", "karateka", "papi" },
  { "Ninja", "ninja", "bandit" }, { "Scientifique", "savant", "professeur" }, { "Chercheuse", "savant", "professeur" }, { "Astronome", "savant", "professeur" }, { "Météorologue", "savant", "professeur" },
  { "Ingénieur", "ingenieur", "savant" }, { "Ingénieure", "ingenieur", "savant" }, { "Employée", "dame", "vendeur" }, { "Guide du musée", "gentleman", "professeur" }, { "Historienne", "dame", "medium" },
  { "Cuisinier", "cuisinier", "vendeur" }, { "Cracheur", "champion", "motard" }, { "Crache-Feu", "sbire_feu", "champion" }, { "Croupier", "gentleman", "vendeur" }, { "Joueur", "gentleman", "motard" },
  { "Jardini", "jardinier", "ranger" }, { "Tisserande", "jardinier", "mamie" }, { "Patronne", "cuisinier", "maman" }, { "Voisine", "jardinier", "maman" }, { "Voisin", "ranger", "pecheur" },
  { "Vendeur de vélos", "sportive", "vendeur" }, { "Roger", "sportive", "vendeur" }, { "Cycliste", "sportive", "ado" }, { "Vendeur", "vendeur", "cuisinier" }, { "Spécialiste", "savant", "dame" }, { "Présidente", "dame", "mamie" },
  { "Ranger", "ranger", "scout" }, { "Gardien", "ranger", "montagnard" }, { "Garde", "ranger", "sportive" }, { "Chasseur", "scout", "ranger" }, { "Ornithologue", "ranger", "scout" }, { "Entomologiste", "scout", "savant" }, { "Guide", "montagnard", "ranger" },
  { "Dompteu", "champion", "motard" }, { "Dracologue", "champion", "ninja" }, { "Médium", "medium", "dame" }, { "Mystimaniac", "medium", "dame" }, { "Collectionneur", "gentleman", "papi" },
  { "Gentleman", "gentleman", "papi" }, { "Dame ", "dame", "medium" }, { "Touriste", "dame", "surfeuse" }, { "Topdresseuse", "sportive", "champion" }, { "Topdresseur", "champion", "sportive" }, { "Dresseuse", "sportive", "ado" }, { "Dresseur Cool", "ado", "sportive" },
  { "Duelliste", "karateka", "champion" }, { "Boutique", "vendeur" }, { "Infirmière", "maman" }, { "Maître de la Ligue", "champion", "capitaine" },
}
-- Champions d'arene : un personnage par type d'arene
local ARENE = { Rock = "montagnard", Water = "nageur", Electric = "ingenieur", Grass = "jardinier", Poison = "ninja", Psychic = "medium", Fire = "champion", Ground = "gentleman", Fighting = "karateka", Normal = "sportive", Flying = "ranger" }
-- Si tout est pris : ceux qui passent partout
local TOUS = { "ado", "ranger", "sportive", "jardinier", "dame", "gentleman", "musicien", "surfeuse", "pecheur", "scout", "savant", "motard", "cuisinier", "marin", "montagnard", "champion", "karateka", "fillette", "gamin", "papi", "mamie", "vendeur", "ingenieur", "medium", "nageur" }
P.TOUS = TOUS

function P.Reset() P.pris = {} end

-- Nom de l'image pour ce PNJ, ou nil (soigneuse, heros...)
function P.Choisir(nom, ref)
  local pris, L = P.pris, nil
  if ref and ref.kind == "gym" and ARENE[ref.type] then L = { "", ARENE[ref.type] } end
  if not L and nom then
    for i = 1, #MOTS do if nom:find(MOTS[i][1], 1, true) then L = MOTS[i] break end end
  end
  if L then for i = 2, #L do if not pris[L[i]] then pris[L[i]] = true return "pnj_" .. L[i] end end end
  local h = 0
  for i = 1, #(nom or "") do h = (h * 31 + nom:byte(i)) % 65521 end
  for i = 0, #TOUS - 1 do
    local n = TOUS[(h + i) % #TOUS + 1]
    if not pris[n] then pris[n] = true return "pnj_" .. n end
  end
  return "pnj_" .. (L and L[2] or TOUS[h % #TOUS + 1])
end

-- Un PNJ respire et se tourne vers toi quand tu approches, puis reprend sa pose
function P.Vivre(e, o, d, dx, dy, dt, t)
  o.squash = 1 + 0.012 * math.sin(t * 2.3 + o.x)
  local but = o.cap
  if d < 62 then but = math.atan2(-dx, -dy) end
  local a = e:Turn(but, o.heading)
  if math.abs(a) > 0.02 then o.heading = (o.heading + a * (1 - math.exp(-7 * dt))) % (2 * math.pi) end
end
