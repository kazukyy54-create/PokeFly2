-- World/Villes.lua : les 18 villes de l'aventure (une ville de depart et une ville par badge, a Kanto puis a Hoenn).
-- Les plans (sols, batiments, routes) sont dans Data/Villes.lua ; ici : l'histoire, les habitants et les regles.
local _, ns = ...
local pi, max, min, abs, random, floor, sqrt, sin = math.pi, math.max, math.min, math.abs, math.random, math.floor, math.sqrt, math.sin

local V = { cool = 0 }
ns.Villes = V

V.ORDER = {
  kanto = { "bourgpalette", "argenta", "azuria", "carmin", "celadopole", "parmanie", "safrania", "cramoisile", "jadielle" },
  hoenn = { "bourgenvol", "merouville", "myokara", "lavandia", "vermilava", "clementi", "cimetronelle", "algatia", "atalanopolis" },
}
V.ROUTE = { N = "vers le nord", S = "vers le sud", E = "vers l'est", W = "vers l'ouest" }
V.BATEAU = { carmin = "bourgenvol", bourgenvol = "carmin" }

-- gens : un habitant par batiment sans service, dans l'ordre du plan (nom | replique | replique...)
-- dresseurs : dans l'ordre des routes du plan (nom | niveau | equipe | replique | rival)
local D = {
  bourgpalette = {
    name = "Bourg Palette", subtitle = "Là où tout commence", lv = { 2, 6 }, ciel = "plaines",
    desc = "Ta maison, le laboratoire du Prof. Chen et la première route.",
    w = { Normal = 5, Flying = 4, Bug = 2, Grass = 1 }, sig = { 16, 19, 21, 161, 163, 263, 276, 10, 13 },
    gens = { "Maman|Repose-toi un peu, mon trésor. Tu as mis un slip propre, au moins ?", "Sœur de Sacha|Sacha est parti en courant. Il a oublié ses Poké Balls, son sac et sa dignité.|Suis la route du nord : Argenta est au bout !" },
    panneau = "Bourg Palette : quatre maisons, zéro embouteillage. Au nord, Argenta et sa première arène.",
    tr = { "Rival Sacha|5||Mon Pokémon est plus fort que le tien, regarde !|1", "Gamin Hugo|4|19,16|Le short, c'est un mode de vie. Zéro genou bridé, cent pour cent liberté !" },
  },
  argenta = {
    name = "Argenta", subtitle = "La ville au pied des falaises", lv = { 5, 12 }, badge = 1, ciel = "plaines",
    desc = "Le musée des fossiles et l'arène Roche de Pierre.",
    w = { Normal = 3, Bug = 3, Rock = 3, Flying = 2, Poison = 1 }, sig = { 10, 13, 25, 27, 32, 29, 74, 46, 56 },
    gens = { "Guide du musée|Nos fossiles ont des millions d'années. Comme mon ordinateur.|À Cramois'Île, un laboratoire les étudie. Les fossiles, pas mon ordinateur.", "Grimpeur|Avant, j'étais aventurier comme toi. Puis j'ai marché pieds nus sur un Racaillou.|Les falaises du nord ? Personne n'est jamais passé.",
      "Fillette|Six-sept ! ... Quoi ? C'est le numéro de ma rue.|Et sinon, l'Eau et la Plante font très mal aux Pokémon de Pierre !", "Jardinier|Appuie sur F pour rendre hommage. Ah non, pardon : ici, F lance une Ball sans combattre !" },
    panneau = "Argenta : la ville grise comme la pierre. Sud : Bourg Palette. Est : Azuria.",
    tr = { "Scout Rémi|7|10,13,16|Mon Chenipan vaut mieux que ta voiture !", "Fillette Lila|6|39,19|Mon Rondoudou chante si bien que je n'ai jamais entendu la fin !", "Montagnard Gus|11|74,95|Mon caillou s'appelle Kevin. Kevin est en colère.", "Gamin Théo|12|21,27,56|Azuria est juste derrière moi !" },
  },
  azuria = {
    name = "Azuria", subtitle = "La ville au bord de l'eau", lv = { 10, 18 }, badge = 2, ciel = "littoral",
    desc = "Ses deux étangs, son magasin de vélos et l'arène Eau d'Ondine.",
    w = { Water = 4, Grass = 2, Normal = 2, Bug = 1, Psychic = 1 }, sig = { 43, 69, 60, 54, 118, 63, 48, 72, 283 },
    gens = { "Nageuse|Ondine s'entraîne tous les matins dans la baie.|Moi, je fais la planche. C'est aussi un sport.", "Pêcheur|J'ai attrapé 412 Magicarpe. Non, je n'ai pas de problème.|Un Pokémon Eau craint l'électricité et les plantes. Moi, je crains ma femme : il est tard.", "Vendeur de vélos|Un vélo coûte 1 000 000 P$. Je n'en ai jamais vendu un seul. Je ne comprends pas.|Maintiens plutôt Maj pour courir, c'est gratuit !" },
    panneau = "Azuria : la ville aux reflets bleus. Ouest : Argenta. Sud : Carmin sur Mer.",
    tr = { "Nageur Noé|14|72,118|L'eau est bonne, le combat aussi !", "Pique-niqueuse Anna|15|43,69,39|On m'avait promis un gâteau à la fin. Je l'attends toujours !", "Rocket Nina|16|23,41,109|Préparez-vous à... euh... C'était quoi, la suite, déjà ?", "Campeur Paul|17|27,56,58|Le port est au bout de cette route." },
  },
  carmin = {
    name = "Carmin sur Mer", subtitle = "Le port de Kanto", lv = { 14, 22 }, badge = 3, ciel = "littoral",
    desc = "Le port, le bateau pour Hoenn et l'arène Électrik de Major Bob.",
    w = { Electric = 2, Normal = 3, Water = 3, Ground = 2, Flying = 1 }, sig = { 50, 96, 52, 83, 100, 72, 98, 278, 81 },
    gens = { "Vieux marin|Le capitaine t'emmène à Hoenn dès que tu as 3 badges.|Avec un Pokémon qui connaît Surf en tête d'équipe, tu peux aussi barboter dans le port. Mets-toi au bord et appuie sur E !", "Présidente du fan-club|Mon Feunard est le plus beau du monde ! J'ai 4 000 photos. Assieds-toi, ça va durer trois heures.|... Tu es encore là ? Personne n'était jamais resté.", "Docker|Le port, c'est 10 % de muscles et 90 % de « t'as pas vu mon gant ? ».|Les Pokémon Sol ne craignent pas du tout la foudre de Major Bob." },
    panneau = "Carmin sur Mer : le port des départs. Nord : Azuria. Ouest : Céladopole. Quai : bateau pour Hoenn.",
    tr = { "Marin Yann|19|72,66,98|Six mois en mer ! J'ai oublié comment marchent les escaliers !", "Ingénieur Max|20|81,100|As-tu essayé de l'éteindre et de le rallumer ?", "Dompteur Axel|21|58,77|Mes Pokémon n'obéissent qu'à moi ! Assis ! ... Assis ! ... S'il te plaît ?", "Rocket Igor|22|24,42,110|Le Casino de Céladopole est à nous !" },
  },
  celadopole = {
    name = "Céladopole", subtitle = "La grande ville fleurie", lv = { 18, 27 }, badge = 4, ciel = "plaines",
    desc = "Le Grand Magasin, le Casino, la fontaine et l'arène Plante d'Erika.",
    w = { Grass = 3, Normal = 3, Fire = 2, Poison = 2, Psychic = 1 }, sig = { 43, 37, 58, 52, 96, 102, 114, 133, 315 },
    gens = { "Joueur|J'ai investi toutes mes économies dans des Magicarpe en or. Ça va monter. Forcément.|Au fait, un type en noir garde toujours le fond de la salle. Sûrement un fan de rideaux.",
      "Vieille dame|De mon temps, il n'y avait que 151 Pokémon, et on marchait 40 bornes pour les voir. Sous la neige. En montée. Dans les deux sens.|Erika redoute le Feu, la Glace, le Vol, le Poison et l'Insecte.", "Collégien|J'ai rendez-vous avec mon destin, mais j'ai contrôle de maths.|Un Pokémon sauvage craintif s'enfuit si tu cours vers lui. Comme moi devant les maths." },
    panneau = "Céladopole : la ville qui sent bon. Est : Carmin sur Mer. Sud : Parmanie.",
    tr = { "Rival Sacha|24||Tu as trois badges ? Moi aussi ! En garde !|2", "Jeune fille Flore|25|44,70,315|Tu aimes le parfum de mes fleurs ?", "Motard Rocco|26|109,88,110|Ma moto est en panne, alors je fais le bruit avec la bouche. VROUM !", "Rocket Lola|27|20,24,42|Tu n'as rien vu. Surtout pas le bouton derrière l'affiche. Zut." },
  },
  parmanie = {
    name = "Parmanie", subtitle = "La ville du Parc Safari", lv = { 24, 36 }, badge = 5, ciel = "foret",
    desc = "Les étangs du Parc Safari et l'arène Poison de Koga.",
    w = { Normal = 3, Bug = 2, Poison = 3, Grass = 2, Water = 1 }, sig = { 48, 111, 113, 115, 123, 127, 128, 84, 203 },
    gens = { "Vieux ninja|Je suis invisible. ... Tu me vois ? Non, tu ne me vois pas.|Koga empoisonne et disparaît. Emporte des Total Soin !", "Gardien du Safari|Interdit de nourrir les Pokémon. Interdit de nourrir les gardiens aussi, mais là, c'est négociable.|Les Pokémon endormis se laissent mieux attraper." },
    panneau = "Parmanie : la ville du poison et des fleurs. Nord : Céladopole. Est : Safrania.",
    tr = { "Jongleur Dali|30|96,64,122|Regarde bien mes mains... perdu !", "Ornithologue Luc|31|17,22,84|Le ciel est à nous !", "Ninja Aya|33|49,89,42|Je suis dans l'ombre depuis trois heures. J'ai une crampe. En garde !", "Motard Zack|34|110,89|Vroum ! Vroum ! ... Voilà, c'est tout ce que j'avais préparé." },
  },
  safrania = {
    name = "Safrania", subtitle = "La capitale de Kanto", lv = { 30, 40 }, badge = 6, ciel = "plaines",
    desc = "La tour Sylphe SARL, le Dojo et l'arène Psy de Morgane.",
    w = { Psychic = 3, Normal = 3, Electric = 2, Fighting = 2, Flying = 1 }, sig = { 64, 96, 122, 125, 53, 57, 67, 280, 307 },
    gens = { "Maître du Dojo|Mon maître ne faisait pas de pompes : il repoussait la planète.|Le corps d'abord, l'esprit ensuite, et le goûter à seize heures !", "Employée Sylphe|Nous avons inventé la Master Ball. Et la réunion de deux heures qui aurait pu être un message.|La Team Rocket rôde encore autour de la tour... Il y a un imposteur parmi nous." },
    panneau = "Safrania : la ville dorée. Ouest : Parmanie. Sud : Cramois'Île.",
    tr = { "Karatéka Ken|36|57,67,297|Bas, avant, poing ! ... Pourquoi rien ne sort de mes mains ?!", "Scientifique Édouard|37|82,101,137|Ton niveau de puissance est de... attends, mon appareil vient d'exploser.", "Rocket Boris|38|110,24,97|Le patron m'a dit : « Pas de témoins. » J'ai compris : « Pas de tétines. » Bref, en garde !", "Médium Solène|39|64,97,281|Je savais déjà que tu dirais ça. ... Tu n'as rien dit ? Je le savais aussi." },
  },
  cramoisile = {
    name = "Cramois'Île", subtitle = "L'île au volcan", lv = { 34, 44 }, badge = 7, ciel = "littoral",
    desc = "Le Labo des Fossiles, la mare de lave et l'arène Feu d'Auguste.",
    w = { Fire = 5, Water = 3, Ground = 1, Rock = 1 }, sig = { 58, 77, 126, 218, 72, 90, 116, 120, 322 },
    gens = { "Chercheuse|On ressuscite des créatures préhistoriques sur une île isolée. Qu'est-ce qui pourrait mal se passer ?|Non, sérieusement : c'est très encadré. Il y a même une barrière.", "Baigneur|Le sable fume, le volcan gronde, mes tongs fondent. Tout va très bien.|Contre Auguste : Eau, Roche et Sol." },
    panneau = "Cramois'Île : l'île au feu ardent. Nord : Safrania. Ouest : Jadielle.",
    tr = { "Nageuse Marine|40|73,119,121|J'ai nagé depuis Carmin ! Il y avait un bateau ? Comment ça, il y avait un bateau ?!", "Cracheur de feu Pyro|41|78,126|Je crache du feu depuis que j'ai goûté la sauce de ma tante !", "Scientifique Irène|42|139,141|Il a 65 millions d'années et il court plus vite que moi !", "Dresseuse Maya|43|59,62,97|Giovanni est revenu à Jadielle, on dirait..." },
  },
  jadielle = {
    name = "Jadielle", subtitle = "La dernière arène", lv = { 38, 48 }, badge = 8, ciel = "plaines",
    desc = "L'École de dresseurs et l'arène Sol de Giovanni. La Ligue est au nord.",
    w = { Normal = 3, Ground = 3, Poison = 2, Fighting = 2, Dragon = 1 }, sig = { 20, 22, 57, 34, 31, 51, 105, 112, 123 },
    gens = { "Vieil homme|On ne passe pas ! ... Enfin si, maintenant ça va, j'ai bu mon café.|Tu n'imagines pas ce que je suis capable de faire sans mon café.", "Maîtresse d'école|Silence au fond ! ... Oui, toi, qui lis ce dialogue !|Eau, Plante et Glace battent le Sol. Ce sera à l'interro.", "Écolier|Un Méga-Dracaufeu se cache sous le camion du port. C'est le cousin du voisin de mon frère qui l'a dit !|Le patron de la Team Rocket, champion d'arène ? Là, par contre, c'est n'importe quoi.",
      "Voisine|Avec tes 8 badges, prends la route du nord jusqu'à la Ligue.", "Papi|C'est risqué de partir tout seul ! Tiens, prends... ah non, ça, c'est mon sandwich.|L'arène était fermée depuis des années. Elle vient de rouvrir." },
    panneau = "Jadielle : la ville toujours verte. Est : Cramois'Île. Nord : la Ligue Pokémon.",
    tr = { "Topdresseuse Inès|46|103,59,130|Le plan était parfait. Puis mon coéquipier a foncé tout seul en criant son prénom.", "Rocket d'élite Sven|47|34,112,110|Personne n'approche le patron ! Il essaie sa nouvelle perruque... Oublie ce que je viens de dire.", "Rival Sacha|49||Plus qu'une étape avant la Ligue. Montre-moi tout !|3", "Topdresseur Marc|50|65,68,143|Voici la dernière épreuve avant la Ligue !" },
  },
  bourgenvol = {
    name = "Bourg-en-Vol", subtitle = "Le départ de Hoenn", lv = { 4, 9 }, ciel = "plaines",
    desc = "Le laboratoire du Prof. Seko et le quai du bateau pour Kanto.",
    w = { Normal = 4, Bug = 3, Water = 2, Dark = 1 }, sig = { 261, 263, 265, 270, 273, 276, 278, 283 },
    gens = { "Maman|On est passés par le camion de déménagement, tu te souviens ? Tu étais dans un carton.|Repose-toi un peu, mon trésor.", "Flora|Papa étudie les Pokémon dans la nature. Surtout quand ils le poursuivent.|Si tu l'entends crier dans les buissons, c'est normal, c'est mardi.", "Voisin|Ici, il y a beaucoup d'eau. Certains disent même : trop d'eau. Sept sur dix.|La route du nord mène à Mérouville et à la première arène de Hoenn." },
    panneau = "Bourg-en-Vol : la ville aux couleurs douces. Au nord, Mérouville. Quai : bateau pour Kanto.",
    tr = { "Flora|8|270,273,255|Je vais te montrer comment on se bat à Hoenn !", "Gamin Tim|8|263,276|J'ai couru tout le chemin en criant ! Maman dit que c'est un talent !" },
  },
  merouville = {
    name = "Mérouville", subtitle = "La ville de la nature", lv = { 7, 14 }, badge = 1, ciel = "plaines",
    desc = "L'École de Dresseurs, Devon SARL et l'arène Roche de Roxanne.",
    w = { Bug = 3, Grass = 3, Normal = 3, Flying = 1 }, sig = { 265, 285, 276, 287, 290, 293, 273, 299 },
    gens = { "Professeure|Roxanne a été ma meilleure élève. Elle corrigeait MES copies.|Plante et Eau : deux leçons suffisent contre la Roche.", "Coupeur de bois|J'ai parlé à un arbre, ce matin. Il ne m'a pas coupé la parole. Moi, par contre...|La forêt est trop dense, reste sur la route.", "Grand-père|Beau Pokémon. Très brillant. Beaucoup rare. Ouah.|Si tu vois la marque [SHINY], ne le laisse surtout pas filer !", "Ingénieure Devon|La Team Aqua a tenté de voler nos plans ! Heureusement, ils ont pris le menu de la cantine." },
    panneau = "Mérouville : la nature et la science. Sud : Bourg-en-Vol. Est : Myokara.",
    tr = { "Scout Zoé|10|265,290|Tous en formation ! Non, Chenipotte, la formation, pas la collation !", "Écolier Jules|11|280,263|J'ai révisé toute la nuit ! ... Le mauvais chapitre.", "Sbire Aqua|13|261,318|Nous allons agrandir la mer ! Pourquoi ? ... Personne n'a jamais posé la question !", "Pêcheur Ivo|14|129,129,130|Magicarpe ! Magicarpe ! Et pour finir... surprise !" },
  },
  myokara = {
    name = "Myokara", subtitle = "L'île des pêcheurs", lv = { 11, 18 }, badge = 2, ciel = "littoral",
    desc = "Les plages, le ponton et l'arène Combat de Bastien.",
    w = { Water = 5, Fighting = 2, Rock = 1, Flying = 1 }, sig = { 72, 278, 296, 304, 302, 303, 116, 120, 320 },
    gens = { "Surfeuse|La vague, tu ne la prends pas : c'est elle qui te prend. Puis elle te recrache, avec du sable partout.|Avec Surf sur ton premier Pokémon, va au bord de l'eau et appuie sur E. Frisson garanti !", "Pêcheur|Donne un Magicarpe à quelqu'un, il mangera un jour. Enfin non : c'est surtout des arêtes.|Contre Bastien, prends du Vol ou du Psy." },
    panneau = "Myokara : une île dans le bleu. Ouest : Mérouville. Nord : Lavandia.",
    tr = { "Nageur Tom|15|72,129,278|J'ai de l'eau dans l'oreille depuis 2004 !", "Karatéka Ryu|16|66,296|Mes poings parlent pour moi ! Ils ont un léger accent !", "Sbire Aqua|18|318,261,41|Laisse passer la Team Aqua !", "Touriste Emma|18|298,300,333|J'ai perdu mon groupe, ma carte et mon chapeau. Meilleures vacances de ma vie !" },
  },
  lavandia = {
    name = "Lavandia", subtitle = "La ville lumière", lv = { 15, 22 }, badge = 3, ciel = "plaines",
    desc = "Le Casino, les Cycles Roger, la fontaine et l'arène Électrik de Voltère.",
    w = { Electric = 4, Normal = 3, Poison = 2, Grass = 1 }, sig = { 81, 100, 309, 311, 312, 316, 263, 315, 43 },
    gens = { "Croupier|La maison gagne toujours. Sauf ma maison à moi : là, c'est le chat.|Passe au Centre avant l'arène, la chance sourit aux équipes soignées.", "Roger|Mes vélos sont si rapides qu'ils arrivent avant d'être partis !|Pédale, pédale ! Ou maintiens Maj pour courir.", "Musicienne|Je ne te laisserai jamais tomber. Enfin... sauf si tu joues faux.|Voltère rit même quand il perd. Ça arrive si tu as un Pokémon Sol !", "Enfant|Tu viens de penser au Jeu. Moi aussi. On a perdu tous les deux.|Et j'ai vu un Dynavolt dans les herbes du nord !", "Cuisinier|Ma recette secrète ? Du beurre. Puis du beurre. Et pour l'équilibre : du beurre.|Sud : la mer. Nord : la montagne et le feu." },
    panneau = "Lavandia : la ville où la lumière ne s'éteint jamais. Sud : Myokara. Nord : Vermilava.",
    tr = { "Guitariste Kirk|19|309,100|Écoute ce riff ! ... Attends, je branche. ... Attends, je m'accorde.", "Cycliste Anaïs|20|309,276|Personne ne me dépasse ! Normal, je roule au milieu !", "Sbire Magma|22|322,261,109|Aqua veut plus de mer, nous, plus de terre. On aurait pu se mettre d'accord sur une plage...", "Campeuse Jade|22|325,285,27|La route monte, prends des forces." },
  },
  vermilava = {
    name = "Vermilava", subtitle = "Les sources chaudes", lv = { 19, 27 }, badge = 4, ciel = "volcan2",
    desc = "Les bains chauds de la montagne et l'arène Feu d'Adriane.",
    w = { Fire = 4, Rock = 3, Ground = 3, Fighting = 1 }, sig = { 322, 324, 74, 66, 218, 325, 327, 331, 88 },
    gens = { "Patronne de la pension|Bain chaud : 10 P$. Bain tiède : 15 P$. L'eau tiède, ici, c'est un produit de luxe.|Les sources soignent la fatigue. Pas les courbatures de l'ego.", "Mamie|Je suis dans ce bain depuis 1987. Mes doigts ont la forme de raisins secs.|Adriane brûle fort. L'Eau et le Sol l'éteignent." },
    panneau = "Vermilava : la ville des sources chaudes. Sud : Lavandia. Ouest : Clémenti-Ville.",
    tr = { "Montagnard Léon|23|74,66,304|La montagne, ça vous gagne ! Moi, elle m'a surtout gagné les genoux !", "Sbire Magma|25|322,323,42|Chut ! Le volcan dort. ... AU COMBAT ! ... Oups.", "Dompteuse Olga|26|327,228|Saute, Spinda ! ... À gauche ! ... L'autre gauche !", "Ranger Éric|27|332,324,207|Le désert n'est pas loin. Bois de l'eau !" },
  },
  clementi = {
    name = "Clémenti-Ville", subtitle = "La ville tranquille", lv = { 22, 30 }, badge = 5, ciel = "foret",
    desc = "Ses deux étangs et l'arène Normal de Norman.",
    w = { Normal = 4, Grass = 2, Water = 2, Bug = 2 }, sig = { 263, 264, 270, 283, 288, 183, 300, 293, 161 },
    gens = { "Jardinière|Je parle à mes tomates tous les jours. Hier, l'une d'elles a répondu. C'était un Mystherbe.|Les étangs attirent les Pokémon Eau.", "Ancien champion|Avant, tout ça, c'était des champs. Et c'est toujours des champs, d'ailleurs.|Norman est patient. Un bon Pokémon Combat change tout.", "Petit frère|Quand je serai grand, je serai un Ronflex. C'est décidé.|Ou aussi fort que Norman. On verra." },
    panneau = "Clémenti-Ville : un pas vers l'harmonie. Est : Vermilava. Nord : Cimetronelle.",
    tr = { "Gentleman Henri|27|262,209|Un duel, avec élégance. Tenez donc ma canne. Non, l'autre bout.", "Ornithologue Cléa|28|277,279|Est-ce que c'est... un papillon ? Ah non, c'est un Goélise.", "Entomologiste Max|29|267,269,291|J'ai 800 insectes dans ma chambre. Je dors dans le couloir.", "Ranger Nadia|30|286,272|La forêt te jauge." },
  },
  cimetronelle = {
    name = "Cimetronelle", subtitle = "Les cabanes dans la jungle", lv = { 25, 34 }, badge = 6, ciel = "jungle",
    desc = "Des maisons sur pilotis, l'Institut Météo et l'arène Vol d'Alizée.",
    w = { Grass = 4, Flying = 3, Bug = 3, Water = 1 }, sig = { 357, 352, 273, 274, 43, 44, 285, 333, 214 },
    gens = { "Enfant des arbres|J'habite dans un arbre. Quand il y a du vent, c'est gratuit, j'ai le manège.|On dort mieux à l'abri des hautes herbes !", "Tisserande|Alizée vole avec ses Pokémon. La foudre et la glace les font tomber.", "Chasseur|J'ai cherché un Kecleon pendant huit jours. Il était sur mon chapeau.", "Grand-mère|J'ai fait le ménage dans ma cabane : j'ai retrouvé 1998.|La pluie ? Elle ne dure jamais, ici.", "Guide|Est : la côte, puis Algatia.", "Météorologue|Demain : soleil, ou pluie, ou les deux, ou rien. Je suis sûre de moi à cent pour cent.|Nous suivons Morphéo, qui change avec le temps." },
    panneau = "Cimetronelle : la ville dans les arbres. Sud : Clémenti-Ville. Est : Algatia.",
    tr = { "Ranger Samuel|31|274,331,286|Marche sans bruit. ... CRAC. ... Bon. Tant pis pour l'effet de surprise.", "Ninja Kenji|32|291,89|Je suis là depuis le début. Du jeu. Personne ne m'a jamais parlé.", "Sbire Aqua|33|319,262,42|L'Institut Météo sera à nous !", "Ornithologue Ella|34|279,227,277|Le vent tourne en ma faveur ! Aïe, ma coiffure !" },
  },
  algatia = {
    name = "Algatia", subtitle = "Vers les étoiles", lv = { 30, 41 }, badge = 7, ciel = "littoral",
    desc = "Le Centre Spatial et sa fusée, et l'arène Psy de Lévy et Tatia.",
    w = { Water = 3, Psychic = 3, Electric = 1, Flying = 2, Steel = 1 }, sig = { 72, 278, 279, 320, 343, 337, 338, 177, 302 },
    gens = { "Astronome|J'ai calculé le sens de la vie : 42. Malheureusement, j'ai perdu la feuille avec la question.|Lunatone et Solaroc, eux, seraient tombés du ciel.", "Jumelle|Avec ma sœur, on finit toujours les phrases de... ... Ah. Elle est partie aux toilettes.|Lévy et Tatia craignent les Ténèbres et les Spectres.", "Ingénieur spatial|Allô, la Terre ? On a un problème : quelqu'un a garé un Ronflex sur le pas de tir.|Décollage dans... un certain temps." },
    panneau = "Algatia : plus près des étoiles. Ouest : Cimetronelle. Sud : Atalanopolis.",
    tr = { "Nageuse Rosa|38|73,320,279|Deux heures que je nage ! ... Je cherchais juste les vestiaires.", "Scientifique Guy|39|82,344|3, 2, 1... Attends, on part à zéro ou à un ?", "Sbire Magma d'élite|40|323,262,110|On voulait voler la fusée. Mais il faut le permis.", "Plongeur Raph|41|171,321|La cité d'Atalanopolis est plus bas." },
  },
  atalanopolis = {
    name = "Atalanopolis", subtitle = "La cité dans le cratère", lv = { 34, 45 }, badge = 8, ciel = "celeste",
    desc = "L'arbre sacré, la Caverne Originelle et l'arène Eau de Marc.",
    w = { Water = 4, Psychic = 2, Rock = 2, Dragon = 1, Ice = 1 }, sig = { 73, 320, 321, 370, 369, 366, 117, 184, 349 },
    gens = { "Historienne|La cité est née d'une dispute entre Groudon et Kyogre. Comme quoi, crier, ça construit.|... Non, en fait, en général, ça ne marche pas.", "Plongeuse|Sous l'eau, personne ne t'entend éternuer.|Le champion est un artiste. Plante et Électrik gâchent son spectacle !", "Gardien de la caverne|Tu ne passeras pas ! ... Désolé, j'ai toujours rêvé de le dire.|La Caverne Originelle dort. À l'est, la route mène à la Ligue." },
    panneau = "Atalanopolis : la cité blanche née de la mer. Nord : Algatia. Est : la Ligue Pokémon.",
    tr = { "Nageur Ulysse|42|73,130,319|Le cratère cache bien des secrets. Et mes clés, aussi.", "Dame Élise|43|350,184|Inclinez-vous ! ... Plus bas. ... Voilà, j'ai retrouvé ma boucle d'oreille.", "Topdresseur Alex|44|282,330,306|J'ai mes 8 badges. Et un neuvième que j'ai fabriqué en pâte à sel !", "Topdresseuse Lina|45|373,334,350|La Ligue est juste derrière moi !" },
  },
}
V.DATA = D

-- Objets des routes, selon l'avancee
local LOT = {
  { { "pokeball", 3, "3× Poké Ball" }, { "potion", 2, "2× Potion" } },
  { { "superball", 3, "3× Super Ball" }, { "superpotion", 2, "2× Super Potion" }, { "rappel", 1, "Rappel" }, { "filetball", 3, "3× Filet Ball" } },
  { { "hyperball", 2, "2× Hyper Ball" }, { "hyperpotion", 2, "2× Hyper Potion" }, { "totalsoin", 2, "2× Total Soin" }, { "chronoball", 2, "2× Chrono Ball" } },
  { { "hyperball", 4, "4× Hyper Ball" }, { "hyperpotion", 3, "3× Hyper Potion" }, { "rappel", 2, "2× Rappel" }, { "liaison", 1, "Fil de Liaison" } },
}
local PIERRES = { { "eau", 1, "Pierre Eau" }, { "foudre", 1, "Pierre Foudre" }, { "plante", 1, "Pierre Plante" }, { "lune", 1, "Pierre Lune" }, { "feu", 1, "Pierre Feu" }, { "soleil", 1, "Pierre Soleil" } }

local function Split(s, sep)
  local t = {}
  for p in (s .. sep):gmatch("(.-)" .. sep) do t[#t + 1] = p end
  return t
end

-- Chaque ville devient un monde du moteur
for region, list in pairs(V.ORDER) do
  for i, id in ipairs(list) do
    local d, p = D[id], ns.VillePlans[id]
    local W = {
      id = id, ville = true, region = region, rang = i, badge = d.badge, ciel = d.ciel, plan = p,
      name = d.name, subtitle = d.subtitle, desc = d.desc, biome = p.palmiers and "littoral" or "prairie", defaultHour = 11,
      seed = 900 + i * 7 + (region == "hoenn" and 100 or 0), levelRange = d.lv, wowZones = {},
      wildWeights = d.w, wildSig = d.sig, props = { bushes = p.palmiers and 6 or 22 }, trainers = {}, chests = {}, sanctuaries = {},
    }
    for k, s in ipairs(d.tr) do
      local q, pos = Split(s, "|"), p.dresseurs[k]
      if pos then
        local team = {}
        for n in q[3]:gmatch("%d+") do team[#team + 1] = tonumber(n) end
        local lvl = tonumber(q[2])
        W.trainers[k] = { id = "v_" .. id .. "_" .. k, name = q[1], lvl = lvl, team = #team > 0 and team or nil, line = q[4], rival = tonumber(q[5]), pay = lvl * 40, dx = pos[2], dy = pos[3] }
      end
    end
    local tier = i <= 1 and 1 or (i <= 4 and 2 or (i <= 7 and 3 or 4))
    for k, o in ipairs(p.objets) do
      local L = LOT[tier]
      local it = (k == 2 and i > 2 and PIERRES[(i + (region == "hoenn" and 3 or 0)) % #PIERRES + 1]) or L[(i + k) % #L + 1]
      W.chests[k] = { id = "v_" .. id .. "_o" .. k, dx = o[2], dy = o[3], item = it[1], qty = it[2], label = it[3] }
    end
    -- On arrive devant chez soi, ou devant le Centre Pokemon
    for _, b in ipairs(p.bat) do
      if b.t == "centre" or (not d.badge and b.t == "maison" and not W.depart) then W.depart = { b.x, b.y - b.d / 2 - 34 } end
    end
    ns.Zones.WORLDS[id] = W
  end
end

-- ===================== regles d'acces =====================
function V.Ouverte(id)
  local W, MON = ns.Zones.WORLDS[id], ns.Mon
  if not W or not W.ville or W.interieur then return true end
  local P = MON.P
  if P.adv.visited and P.adv.visited[id] then return true end
  local hoenn = W.region == "hoenn"
  local b = MON.Badges(hoenn and "hoenn" or nil) or {}
  if hoenn and MON.BadgeCount() < 3 and MON.BadgeCountH() == 0 and not (P.adv.visited and P.adv.visited.bourgenvol) then
    return false, "Gagne 3 badges de Kanto, puis prends le bateau à Carmin sur Mer."
  end
  if W.rang <= 2 then return true end
  for k = W.rang - 2, 8 do if b[k] then return true end end
  local g = MON.GymInfo("gym", W.rang - 2, hoenn and "hoenn" or nil)
  return false, "Gagne d'abord le " .. g.badge .. " (" .. ns.Zones.WORLDS[V.ORDER[W.region][W.rang - 1]].name .. ")."
end

-- Ce qu'il faut faire maintenant, dans la ville ou l'on est
function V.Objectif()
  local W, MON = ns.World3D.worldDef, ns.Mon
  if W and W.interieur then
    local o = (W.id == "magasin" and ns.Magasin.Origine()) or ((W.id == "maison" or W.id == "chambre") and ns.Maison.Origine()) or ns.Centre.Origine()
    W = o and ns.Zones.WORLDS[o.world]
  end
  if not W or not W.ville or not MON.HasStarter() then return nil end
  local b = MON.Badges(W.region == "hoenn" and "hoenn" or nil)
  if W.badge and not b[W.badge] then
    local g = MON.GymInfo("gym", W.badge, W.region == "hoenn" and "hoenn" or nil)
    local l = MON.GymTeamList("gym", W.badge, W.region == "hoenn" and "hoenn" or nil)
    return { title = "Arène " .. (W.name:find("^A") and "d'" or "de ") .. W.name, goal = "Bats " .. g.name .. " devant l'arène (Pokémon jusqu'au niveau " .. l[#l] .. ") pour gagner le " .. g.badge .. "." }
  end
  local nxt = V.ORDER[W.region][W.rang + 1] or "celeste"
  for _, s in ipairs(W.plan.sorties) do
    if s[2] == nxt then
      local n = nxt == "celeste" and "la Ligue Pokémon" or ns.Zones.WORLDS[nxt].name
      return { title = "Direction " .. n, goal = "Prends la route " .. V.ROUTE[s[1]] .. " jusqu'à " .. n .. "." }
    end
  end
end

-- ===================== construction =====================
function V.Sol(e, W)
  local W3 = ns.World3D
  W3.grid0 = W3.grid0 or e.grid
  local m = "ville_" .. W.id
  e.groundSuffix = nil
  e:SetGround(W.plan.palmiers and "_sable" or nil)
  e:SetTerrain(W.plan.terrain, { m, m, m .. "_2", m .. "_3" })
  e.groundSuffix = "ville"
end

local function DansHerbe(p, x, y)
  for _, q in ipairs(p.hautes) do if x > q[1] and x < q[3] and y > q[2] and y < q[4] then return true end end
end

function V.Herbe(e, W)
  if W.interieur then e:SetGrass({ cell = 9, density = function() return 0, 0 end }) return end
  local c, p, solid = e.MAP / 2, W.plan, ns.World3D.solid
  e:SetGrass({ cell = 9, tint = p.palmiers and { 1.30, 1.06, 0.80 } or nil, density = function(x, y)
    if DansHerbe(p, x - c, y - c) then return 1, 0, 1.45 end
    for _, s in ipairs(solid) do if (s.x - x) ^ 2 + (s.y - y) ^ 2 < (s.r * 0.92) ^ 2 then return 0, 0 end end
    return p.palmiers and 0.03 or 0.16, 0.22
  end })
end

-- Point au hasard dans les hautes herbes : la ou vivent les Pokemon sauvages
function V.Haute(W)
  local x, y
  for _ = 1, 12 do
    local q = W.plan.hautes[random(#W.plan.hautes)]
    x, y = 800 + q[1] + 8 + random() * (q[3] - q[1] - 16), 800 + q[2] + 8 + random() * (q[4] - q[2] - 16)
    if not ns.World3D.e:Barre(x, y) then break end
  end
  return x, y
end

local function Parleur(name, lines, x, y, tint)
  local W3 = ns.World3D
  local ref = { kind = "habitant", name = name, lines = lines, x = x, y = y, r = 24 }
  W3.AddNpcActor(W3.e, x, y, pi, tint, name, { 0.90, 0.95, 1 }, ref)
  W3.npcs[#W3.npcs + 1] = ref
  return ref
end

local TEINTES = { { 1.08, 0.92, 0.80 }, { 0.82, 1.02, 0.86 }, { 0.86, 0.92, 1.12 }, { 1.12, 0.86, 1.02 }, { 1.06, 1.04, 0.72 }, { 0.92, 0.92, 0.94 } }

local function Arene(e, W, dx, dy)
  local W3, MON, T = ns.World3D, ns.Mon, ns.Types
  local reg = W.region == "hoenn" and "hoenn" or nil
  local g = MON.GymInfo("gym", W.badge, reg)
  local col = T.COLORS[g.type] or { 0.9, 0.7, 0.3 }
  local won = MON.Badges(reg)[W.badge]
  local x, y = dx + 25, dy - 16
  e:AddDecal({ tex = "cercle_sol", x = x, y = y, w = 36, h = 36, spin = 0.55, r = col[1], g = col[2], b = col[3], a = 0.50, add = true, pulse = 2.2 })
  local ref = { kind = "gym", region = W.region, idx = W.badge, name = g.name, title = g.title, badge = g.badge, type = g.type, x = x, y = y, r = 28 }
  W3.AddNpcActor(e, x, y, pi, { 0.7 + col[1] * 0.45, 0.7 + col[2] * 0.45, 0.7 + col[3] * 0.45 }, g.name .. (won and " (badge gagné)" or ""), won and { 0.45, 1, 0.55 } or { 1, 0.85, 0.30 }, ref)
  W3.npcs[#W3.npcs + 1] = ref
  local l = MON.GymTeamList("gym", W.badge, reg)
  W3.AddPet(W3.CreatePokeSprite(e, l[#l - 1], x + 24, y + 1, { hero = false, mult = 0.85 }), pi)
end

function V.Build(e, W, Block)
  if W.interieur then
    if W.id == "magasin" then return ns.Magasin.Build(e, W, Block) end
    if W.id == "maison" then return ns.Maison.Build(e, W, Block) end
    if W.id == "chambre" then return ns.Maison.Chambre(e, W, Block) end
    return ns.Centre.Build(e, W, Block)
  end
  local W3, B, S, p, d = ns.World3D, ns.Batiments, ns.M.Shapes, W.plan, D[W.id]
  local c = e.MAP / 2
  V.duel, V.sortie = nil, nil
  V.cool = 1.0
  local gi = 0
  for i, b0 in ipairs(p.bat) do
    local b = {}
    for k, v in pairs(b0) do b[k] = v end
    b.x, b.y = b.x + c, b.y + c
    local dx, dy = B.Poser(e, b, i, Block)
    if b.t == "cabane" then dy = dy - 14 end -- devant l'escalier
    if b.t == "centre" then ns.Centre.Porte(dx, dy)
    elseif b.t == "boutique" or b.t == "magasin" then ns.Magasin.Porte(dx, dy, b.n or (b.t == "magasin" and "Grand Magasin" or "Boutique Poké Mart"))
    elseif b.t == "arene" then Arene(e, W, dx, dy)
    elseif b.t == "labo" and not W.badge then
      local n = W.region == "hoenn" and "Professeur Seko" or "Professeur Chen"
      local ref = { kind = "prof", name = n, x = dx + 24, y = dy - 14, r = 26 }
      W3.AddNpcActor(e, ref.x, ref.y, pi, { 1.1, 1.1, 1.1 }, n, { 0.6, 1, 0.8 }, ref)
      W3.npcs[#W3.npcs + 1] = ref
    else
      gi = gi + 1
      local g = d.gens[gi] and Split(d.gens[gi], "|")
      local tint = TEINTES[(gi + W.seed) % #TEINTES + 1]
      if b.t == "maison" or b.t == "cabane" then
        local resName = g and table.remove(g, 1) or nil
        ns.Maison.Porte(dx, dy, { nom = b.n, resident = resName, lines = g, isHome = (resName == "Maman"), tint = tint })
      elseif g and g[1] == "Maman" then W3.AddService("nurse", dx, dy, "Maman")
      elseif g then Parleur(table.remove(g, 1), g, dx + 22, dy - 14, tint) end
    end
    if b.n then e:AddLabel({ x = b.x, y = dy, alt = b.t == "maison" and 36 or 50, text = b.n, r = 1, g = 0.94, b = 0.78, size = 13, maxDist = 230 }) end
  end

  for _, q in ipairs(p.clot) do B.Cloture(e, c + q[1], c + q[3], c + q[2]) end
  for _, q in ipairs(p.lampes) do B.Lampe(e, c + q[1], c + q[2], Block) end
  for _, q in ipairs(p.bancs) do B.Banc(e, c + q[1], c + q[2]) end
  if p.fontaine then B.Fontaine(e, c + p.fontaine[1], c + p.fontaine[2], Block) end
  if p.statue then B.Statue(e, c + p.statue[1], c + p.statue[2], Block) end
  if p.fusee then B.Fusee(e, c + p.fusee[1], c + p.fusee[2], Block) end
  for _, q in ipairs(p.tonneaux) do
    local x, y = c + q[1], c + q[2]
    e:AddMesh({ mesh = S.Prism(10, 4.4, 4.4, 0, 10, { tex = "f_bois", r = 0.86, g = 0.66, b = 0.46, turns = 2, sv = 0.7 }, { r = 0.52, g = 0.38, b = 0.26 }), x = x, y = y, ao = { 7, 7 }, static = true })
    Block(x, y, 6, "souche", nil, nil, nil, nil, 5)
  end

  -- Arbres et rochers du plan
  local rnd = W.seed
  local function R() rnd = (rnd * 16807) % 2147483647 return rnd / 2147483647 end
  local function Arbre(x, y, k)
    local tex = p.palmiers and "v_palmier" or (R() < 0.45 and "arbre" or (R() < 0.6 and "arbre_b" or "sapin"))
    local s = (p.palmiers and 62 or 82) * (0.92 + R() * 0.18) * (k or 1)
    local v = 0.92 + R() * 0.1
    local sp = e:AddSprite({ tex = tex, w = s, h = s, x = x, y = y, foot = 0.04, mirror = R() < 0.5, sway = 0.011, r = v, g = v, b = v, static = true })
    Block(x, y, 9, "arbre", sp, nil, nil, nil, max(4, s * 0.055))
  end
  local function Rocher(x, y, k)
    local s = 38 * (0.85 + R() * 0.45) * (k or 1)
    local sp = e:AddSprite({ tex = "rocher", w = s, h = s, x = x, y = y, foot = 0.05, mirror = R() < 0.5, static = true })
    Block(x, y, 13, "pierre", sp, nil, nil, nil, s * 0.30)
  end
  for _, q in ipairs(p.arbres) do Arbre(c + q[1], c + q[2], 0.92) end
  for _, q in ipairs(p.rochers) do Rocher(c + q[1], c + q[2]) end
  for _, q in ipairs(p.lisiere) do if q[3] == 2 then Rocher(c + q[1], c + q[2], 1.25) else Arbre(c + q[1], c + q[2]) end end
  if p.arbresacre then
    local x, y = c + p.arbresacre[1], c + p.arbresacre[2]
    local sp = e:AddSprite({ tex = "cerisier", w = 124, h = 124, x = x, y = y, foot = 0.04, sway = 0.009, static = true })
    Block(x, y, 16, "arbre", sp, nil, nil, nil, 8)
    e:AddDecal({ tex = "cercle_sol", x = x, y = y, w = 76, h = 76, spin = 0.25, r = 1, g = 0.72, b = 0.86, a = 0.34, add = true, pulse = 2.4 })
    e:AddLight({ x = x, y = y, h = 60, r = 1, g = 0.66, b = 0.82, radius = 130, power = 0.8, dayPower = 0.15, pulse = 2 })
  end

  -- Panneau de la ville
  local px, py = c + p.pann[1][1], c + p.pann[1][2]
  S.AddSignpost(e, px, py, { scale = 26, label = W.name })
  Block(px, py, 5, "panneau", nil, nil, nil, nil, 3)
  W3.npcs[#W3.npcs + 1] = { kind = "habitant", name = "Panneau", lines = { d.panneau }, x = px, y = py, r = 18, panneau = true }

  W3.AddPortail(c + p.portail[1], c + p.portail[2])

  -- Port : ponton, bateau et capitaine
  if p.quai then
    local qx, qy = c + p.quai[1], c + p.quai[2]
    local y0 = qy + 60
    while e:Terrain(qx, y0) ~= 0 and y0 > qy - 60 do y0 = y0 - 4 end
    S.AddPier(e, qx, y0 + 8, pi, { len = 62, w = 22, lantern = true })
    B.Bateau(e, c + p.bateau[1], min(c + p.bateau[2], y0 - 26))
    Block(qx, y0 - 23, 14, "pierre", nil, 24, 62, 0) -- seulement utile en surfant : le ponton et la coque sont solides
    Block(c + p.bateau[1], min(c + p.bateau[2], y0 - 26), 46, "pierre", nil, 92, 30, 0)
    local to = V.BATEAU[W.id]
    if to then
      local ref = { kind = "bateau", name = "Capitaine Briny", to = to, x = qx - 20, y = y0 + 20, r = 26 }
      W3.AddNpcActor(e, ref.x, ref.y, pi, { 0.78, 0.88, 1.16 }, "Bateau pour " .. (W.region == "kanto" and "Hoenn" or "Kanto"), { 0.5, 0.9, 1 }, ref)
      W3.npcs[#W3.npcs + 1] = ref
    end
  end

  -- Sorties : une fleche au sol et le nom de la ville voisine
  for _, s in ipairs(p.sorties) do
    local ver = s[1] == "N" or s[1] == "S"
    local sg = (s[1] == "N" or s[1] == "E") and 1 or -1
    local n = s[2] == "celeste" and "la Ligue Pokémon" or ns.Zones.WORLDS[s[2]].name
    local lx, ly = c + s[3] - (ver and 0 or sg * 26), c + s[4] - (ver and sg * 26 or 0)
    e:AddDecal({ tex = "cercle_sol", x = lx, y = ly, w = 46, h = 46, spin = 0.5, r = 0.45, g = 0.9, b = 1, a = 0.42, add = true, pulse = 2.4 })
    e:AddLabel({ x = lx, y = ly, alt = 26, text = "Vers " .. n, r = 0.6, g = 0.95, b = 1, size = 15, maxDist = 300 })
  end
end

-- Place le dresseur a l'entree par laquelle il arrive
function V.Arrive(e, W, from)
  local W3, c, p = ns.World3D, e.MAP / 2, W.plan
  if V.BATEAU[W.id] == from and p.quai then
    W3.x, W3.y, W3.yaw = c + p.quai[1] + 12, c + p.quai[2] + 72, 0
    return
  end
  for _, s in ipairs(p.sorties) do
    if s[2] == from then
      local ver = s[1] == "N" or s[1] == "S"
      local k = 690 / 742
      W3.x, W3.y = c + s[3] * (ver and 1 or k), c + s[4] * (ver and k or 1)
      W3.yaw = ({ N = pi, S = 0, E = -pi / 2, W = pi / 2 })[s[1]]
      return
    end
  end
end

-- ===================== a chaque image =====================
local function EnForme()
  for _, m in ipairs(ns.Mon.TeamMons()) do if m.hp > 0 then return true end end
end

function V.Update(dt)
  local wd = ns.World3D.worldDef
  if wd and wd.interieur then
    if wd.id == "magasin" then return ns.Magasin.Update(dt) end
    if wd.id == "maison" or wd.id == "chambre" then return ns.Maison.Update(dt) end
    return ns.Centre.Update(dt)
  end
  local W3, App = ns.World3D, ns.App
  local e, W = W3.e, W3.worldDef
  local c = e.MAP / 2
  V.cool = max(0, V.cool - dt)

  -- Un dresseur t'a vu : petit temps d'arret, puis le combat
  if V.duel then
    W3.keys, W3.speed = {}, 0
    V.duel.t = V.duel.t - dt
    if V.duel.t <= 0 then
      local ref = V.duel.ref
      V.duel = nil
      ns.Adventure.Interact(ref, App.uiHooks)
    end
    return
  end
  if V.cool > 0 or ns.Battle.active or not ns.Mon.HasStarter() then return end

  local beaten = ns.Mon.P.adv.trainers or {}
  for _, n in ipairs(W3.npcs) do
    if n.kind == "trainer" and not n.vu and not beaten[n.id] then
      local dx, dy = W3.x - n.x, W3.y - n.y
      if dx * dx + dy * dy < 44 * 44 and EnForme() then
        n.vu = true -- une seule fois par visite : on peut souffler apres une defaite
        e:FloatText(n.x, n.y, 34, "!", { r = 1, g = 0.35, b = 0.25, size = 30, life = 0.8, vh = 10 })
        V.duel = { ref = n, t = 0.75 }
        return
      end
    end
  end

  -- Au bout d'une route : on passe dans la ville voisine, si elle est ouverte
  local x, y = W3.x - c, W3.y - c
  for _, s in ipairs(W.plan.sorties) do
    local d = (s[1] == "N" and y) or (s[1] == "S" and -y) or (s[1] == "E" and x) or -x
    local l = (s[1] == "N" or s[1] == "S") and abs(x - s[3]) or abs(y - s[4])
    if d > 730 and l < 170 then
      local ok, why = V.Ouverte(s[2])
      if ok then
        ns.Mon.P.adv.pos[W.id] = nil
        App.TravelTo(s[2], false, W.id)
      else
        local k = 705
        if s[1] == "N" then W3.y = c + k elseif s[1] == "S" then W3.y = c - k elseif s[1] == "E" then W3.x = c + k else W3.x = c - k end
        W3.speed, W3.keys = 0, {}
        App.Dialogue("Garde de la route", { "Halte ! On ne passe pas. J'ai une chaise, un thermos et toute la journée.", why })
      end
      V.cool = 0.8
      return
    end
  end
end
