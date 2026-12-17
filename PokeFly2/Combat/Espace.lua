-- Combat/Espace.lua : espace de travail du combat repris de l'addon PokeFly. Il utilise les donnees de
-- PokeFly 2.0 (memes especes, attaques et regles) et donc la sauvegarde active (Core\Sauvegarde.lua).
local _, ns = ...
ns.PF = { Roster = ns.Roster, Data = ns.Data, World = ns.World, Mon = ns.Mon, DB = {}, Racine = ns }
