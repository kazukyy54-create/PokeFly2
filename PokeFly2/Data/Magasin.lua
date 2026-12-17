-- Data/Magasin.lua : enregistre les textures pixel-art du Magasin (Poké Mart) et des Maisons dans ns.RETRO.
local _, ns = ...
for _, n in ipairs({
  "ville_magasin", "ville_magasin_2", "ville_magasin_3",
  "m_mur", "m_comptoir", "m_comptoir_ct", "m_plateau",
  "m_rayon_items", "m_rayon_ct", "m_frigo",
  "ville_maison", "ville_maison_2", "ville_maison_3",
  "h_mur", "h_tv", "h_lit", "h_cuisine",
}) do
  ns.RETRO[n] = true
end
