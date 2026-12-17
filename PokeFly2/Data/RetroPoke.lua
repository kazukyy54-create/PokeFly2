-- Data/RetroPoke.lua : enregistre les 386 sprites Pokémon pixel-art (Media\Retro\Poke3D\p001..386)
-- et les vues HD multi-angles p3d_* dans ns.RETRO pour un fondu naturel dans le monde.
local _, ns = ...
local R = ns.RETRO
for i = 1, 386 do
  R[string.format("Poke3D\\p%03d", i)] = true
end
for _, n in ipairs({ "p3d_001_b", "p3d_001_f", "p3d_004_f", "p3d_004_s", "p3d_006_f", "p3d_009_b", "p3d_025_b", "p3d_025_f", "p3d_133_f", "p3d_133_s", "p3d_143_f" }) do R[n] = true end
