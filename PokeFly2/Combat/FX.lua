-- Repris de l'addon PokeFly par combat_pokefly.py : ne pas modifier ici.
-- v6.4 : plus aucune table globale : les modules de PokeFly vivent dans l'espace prive de l'addon (local _, ns = ...)
local _PF_ADDON, _PF_NS = ...
_PF_NS = _PF_NS.PF   -- espace du combat (Combat\Espace.lua)
local PokeFlyFX = _PF_NS.FX or {}
_PF_NS.FX = PokeFlyFX
-- FX.lua : frames des animations d'attaque (atlas Sprites\fx_atlasN.tga, 512x512)
-- Sprites d'attaque : planche "Pokemon attack sprites" rippee par wormintheworks (Made by Nintendo). Voir CREDITS.txt.
-- chaque frame : { atlas, gauche, droite, haut, bas (UV 0-1), largeur, hauteur (pixels atlas = 2x la planche) }
PokeFlyFX = PokeFlyFX or {}
PokeFlyFX.frames = {
  flame = { { 2, 0.113281, 0.230469, 0.113281, 0.218750, 60, 54 }, { 1, 0.500000, 0.617188, 0.765625, 0.886719, 60, 62 }, { 1, 0.746094, 0.863281, 0.378906, 0.503906, 60, 64 }, { 1, 0.542969, 0.660156, 0.640625, 0.761719, 60, 62 }, { 1, 0.500000, 0.617188, 0.253906, 0.390625, 60, 70 }, { 1, 0.789062, 0.906250, 0.625000, 0.742188, 60, 60 }, { 1, 0.789062, 0.906250, 0.746094, 0.863281, 60, 60 }, { 1, 0.621094, 0.738281, 0.765625, 0.886719, 60, 62 } },
  flame_s = { { 2, 0.226562, 0.316406, 0.414062, 0.476562, 46, 32 }, { 2, 0.003906, 0.109375, 0.128906, 0.242188, 54, 58 }, { 1, 0.003906, 0.125000, 0.769531, 0.984375, 62, 110 } },
  fireball = { { 1, 0.910156, 0.996094, 0.746094, 0.839844, 44, 48 }, { 2, 0.476562, 0.562500, 0.226562, 0.308594, 44, 42 } },
  fireburst = { { 1, 0.414062, 0.617188, 0.003906, 0.250000, 104, 126 } },
  ember = { { 1, 0.972656, 0.996094, 0.566406, 0.601562, 12, 18 }, { 1, 0.742188, 0.785156, 0.761719, 0.828125, 22, 34 }, { 2, 0.410156, 0.464844, 0.429688, 0.492188, 28, 32 } },
  bubble = { { 2, 0.691406, 0.761719, 0.304688, 0.375000, 36, 36 }, { 2, 0.589844, 0.691406, 0.113281, 0.214844, 52, 52 } },
  bubble_b = { { 1, 0.671875, 0.785156, 0.507812, 0.632812, 58, 64 } },
  splash = { { 2, 0.187500, 0.281250, 0.480469, 0.511719, 48, 16 }, { 2, 0.871094, 0.980469, 0.199219, 0.261719, 56, 32 }, { 1, 0.128906, 0.261719, 0.937500, 0.996094, 68, 30 } },
  jet = { { 2, 0.644531, 0.687500, 0.218750, 0.347656, 22, 66 }, { 2, 0.804688, 0.867188, 0.109375, 0.242188, 32, 68 }, { 2, 0.582031, 0.640625, 0.218750, 0.343750, 30, 64 }, { 2, 0.414062, 0.464844, 0.296875, 0.425781, 26, 66 } },
  drop = { { 2, 0.785156, 0.839844, 0.246094, 0.363281, 28, 60 } },
  icecube = { { 2, 0.695312, 0.781250, 0.214844, 0.300781, 44, 44 }, { 2, 0.003906, 0.109375, 0.246094, 0.351562, 54, 54 }, { 1, 0.742188, 0.863281, 0.867188, 0.980469, 62, 58 }, { 1, 0.750000, 0.882812, 0.136719, 0.253906, 68, 60 }, { 1, 0.750000, 0.882812, 0.257812, 0.375000, 68, 60 } },
  crystal = { { 1, 0.128906, 0.242188, 0.769531, 0.933594, 58, 84 }, { 1, 0.246094, 0.359375, 0.769531, 0.933594, 58, 84 } },
  sparkle = { { 2, 0.082031, 0.125000, 0.484375, 0.535156, 22, 26 }, { 2, 0.843750, 0.906250, 0.312500, 0.382812, 32, 36 }, { 2, 0.234375, 0.339844, 0.117188, 0.226562, 54, 56 } },
  bolt = { { 1, 0.003906, 0.132812, 0.003906, 0.636719, 66, 324 } },
  spark_b = { { 1, 0.910156, 0.996094, 0.625000, 0.742188, 44, 60 }, { 1, 0.867188, 0.980469, 0.867188, 0.988281, 58, 62 }, { 2, 0.468750, 0.570312, 0.312500, 0.375000, 52, 32 } },
  spark_y = { { 2, 0.109375, 0.183594, 0.417969, 0.480469, 38, 32 }, { 2, 0.113281, 0.222656, 0.332031, 0.414062, 56, 42 }, { 2, 0.871094, 0.984375, 0.132812, 0.195312, 58, 32 }, { 1, 0.265625, 0.347656, 0.937500, 0.996094, 42, 30 } },
  leaf = { { 2, 0.195312, 0.222656, 0.550781, 0.605469, 14, 28 }, { 2, 0.234375, 0.273438, 0.515625, 0.562500, 20, 24 }, { 2, 0.003906, 0.054688, 0.511719, 0.550781, 26, 20 }, { 2, 0.171875, 0.230469, 0.515625, 0.546875, 30, 16 }, { 2, 0.058594, 0.109375, 0.539062, 0.578125, 26, 20 }, { 2, 0.109375, 0.136719, 0.593750, 0.648438, 14, 28 }, { 2, 0.285156, 0.328125, 0.511719, 0.566406, 22, 28 } },
  vine = { { 2, 0.480469, 0.585938, 0.003906, 0.117188, 54, 58 }, { 1, 0.621094, 0.746094, 0.136719, 0.265625, 64, 66 }, { 1, 0.273438, 0.402344, 0.539062, 0.625000, 66, 44 }, { 1, 0.542969, 0.675781, 0.890625, 0.992188, 68, 52 }, { 1, 0.886719, 0.996094, 0.136719, 0.265625, 56, 66 } },
  powder = { { 2, 0.324219, 0.410156, 0.296875, 0.375000, 44, 40 }, { 2, 0.910156, 0.968750, 0.312500, 0.382812, 30, 36 }, { 2, 0.113281, 0.152344, 0.542969, 0.589844, 20, 24 } },
  petal = { { 2, 0.355469, 0.472656, 0.109375, 0.210938, 60, 52 } },
  fist = { { 2, 0.003906, 0.105469, 0.355469, 0.441406, 52, 44 } },
  paw = { { 1, 0.886719, 0.996094, 0.269531, 0.375000, 56, 54 } },
  psnbub = { { 2, 0.386719, 0.441406, 0.496094, 0.550781, 28, 28 }, { 2, 0.917969, 0.988281, 0.003906, 0.128906, 36, 64 } },
  psndrip = { { 2, 0.972656, 0.996094, 0.312500, 0.347656, 12, 18 }, { 2, 0.003906, 0.035156, 0.554688, 0.617188, 16, 32 }, { 1, 0.382812, 0.410156, 0.003906, 0.085938, 14, 42 }, { 2, 0.964844, 0.996094, 0.265625, 0.308594, 16, 22 }, { 2, 0.226562, 0.257812, 0.566406, 0.609375, 16, 22 }, { 2, 0.187500, 0.222656, 0.417969, 0.468750, 18, 26 }, { 2, 0.156250, 0.191406, 0.550781, 0.597656, 18, 24 }, { 2, 0.039062, 0.070312, 0.582031, 0.636719, 16, 28 } },
  rock = { { 2, 0.589844, 0.695312, 0.003906, 0.109375, 54, 54 }, { 2, 0.226562, 0.320312, 0.230469, 0.332031, 48, 52 }, { 2, 0.320312, 0.406250, 0.378906, 0.449219, 44, 36 }, { 2, 0.765625, 0.828125, 0.367188, 0.433594, 32, 34 } },
  bone = { { 2, 0.699219, 0.800781, 0.003906, 0.113281, 52, 56 }, { 2, 0.804688, 0.914062, 0.003906, 0.105469, 56, 52 }, { 2, 0.476562, 0.578125, 0.121094, 0.222656, 52, 52 }, { 2, 0.843750, 0.960938, 0.265625, 0.308594, 60, 22 } },
  gust = { { 1, 0.664062, 0.785156, 0.640625, 0.757812, 62, 60 }, { 1, 0.621094, 0.742188, 0.269531, 0.394531, 62, 64 }, { 1, 0.867188, 0.984375, 0.378906, 0.503906, 60, 64 }, { 1, 0.414062, 0.539062, 0.394531, 0.515625, 64, 62 } },
  ring = { { 1, 0.136719, 0.269531, 0.414062, 0.539062, 68, 64 }, { 1, 0.273438, 0.406250, 0.281250, 0.406250, 68, 64 }, { 1, 0.273438, 0.406250, 0.410156, 0.535156, 68, 64 }, { 1, 0.136719, 0.269531, 0.281250, 0.410156, 68, 66 } },
  ring_o = { { 1, 0.410156, 0.480469, 0.253906, 0.386719, 36, 68 } },
  needle = { { 2, 0.113281, 0.222656, 0.222656, 0.328125, 56, 54 }, { 2, 0.238281, 0.351562, 0.003906, 0.113281, 58, 56 }, { 1, 0.414062, 0.535156, 0.519531, 0.640625, 62, 62 } },
  boulder = { { 1, 0.136719, 0.250000, 0.542969, 0.632812, 58, 46 }, { 1, 0.789062, 0.914062, 0.507812, 0.621094, 64, 58 }, { 2, 0.355469, 0.476562, 0.003906, 0.105469, 62, 52 }, { 2, 0.695312, 0.777344, 0.117188, 0.210938, 42, 48 } },
  eyes = { { 1, 0.621094, 0.984375, 0.003906, 0.132812, 186, 66 } },
  mouth = { { 1, 0.003906, 0.410156, 0.640625, 0.765625, 208, 64 } },
  gflame = { { 2, 0.636719, 0.687500, 0.351562, 0.437500, 26, 44 }, { 1, 0.679688, 0.726562, 0.890625, 0.996094, 24, 54 }, { 1, 0.917969, 0.968750, 0.507812, 0.621094, 26, 58 }, { 1, 0.671875, 0.722656, 0.398438, 0.503906, 26, 54 } },
  impact = { { 2, 0.468750, 0.539062, 0.378906, 0.445312, 36, 34 }, { 2, 0.003906, 0.109375, 0.003906, 0.125000, 54, 62 }, { 2, 0.113281, 0.234375, 0.003906, 0.109375, 62, 54 } },
  star = { { 1, 0.363281, 0.496094, 0.769531, 0.902344, 68, 68 } },
  orb = { { 1, 0.414062, 0.539062, 0.644531, 0.761719, 64, 60 }, { 1, 0.539062, 0.664062, 0.519531, 0.636719, 64, 60 }, { 1, 0.542969, 0.667969, 0.398438, 0.515625, 64, 60 } },
  fangs = { { 1, 0.136719, 0.386719, 0.132812, 0.203125, 128, 36 }, { 1, 0.136719, 0.386719, 0.207031, 0.277344, 128, 36 } },
  slash = { { 2, 0.574219, 0.632812, 0.347656, 0.429688, 30, 42 }, { 2, 0.343750, 0.472656, 0.214844, 0.292969, 66, 40 }, { 1, 0.363281, 0.539062, 0.906250, 0.984375, 90, 40 }, { 1, 0.136719, 0.378906, 0.003906, 0.128906, 124, 64 } },
  notes = { { 2, 0.003906, 0.035156, 0.621094, 0.675781, 16, 28 }, { 2, 0.332031, 0.375000, 0.511719, 0.566406, 22, 28 }, { 2, 0.468750, 0.531250, 0.449219, 0.503906, 32, 28 }, { 2, 0.542969, 0.605469, 0.433594, 0.496094, 32, 32 }, { 2, 0.074219, 0.105469, 0.582031, 0.636719, 16, 28 }, { 2, 0.378906, 0.421875, 0.554688, 0.609375, 22, 28 }, { 2, 0.535156, 0.597656, 0.500000, 0.554688, 32, 28 }, { 2, 0.609375, 0.671875, 0.441406, 0.503906, 32, 32 } },
  notes_g = { { 2, 0.128906, 0.167969, 0.484375, 0.539062, 20, 28 }, { 2, 0.320312, 0.382812, 0.453125, 0.507812, 32, 28 }, { 2, 0.691406, 0.753906, 0.378906, 0.445312, 32, 34 }, { 2, 0.140625, 0.167969, 0.601562, 0.656250, 14, 28 }, { 1, 0.972656, 0.996094, 0.507812, 0.562500, 12, 28 }, { 2, 0.171875, 0.203125, 0.609375, 0.652344, 16, 22 } },
  heart = { { 2, 0.445312, 0.503906, 0.507812, 0.558594, 30, 26 }, { 2, 0.003906, 0.078125, 0.445312, 0.507812, 38, 32 }, { 2, 0.226562, 0.316406, 0.335938, 0.410156, 46, 38 } },
}

-- ========== Definitions des animations ==========
-- Couche (layer) : fx = nom de la sequence de frames ci-dessus
--   mode  : "proj" (du lanceur vers la cible), "at" (sur la cible), "self" (sur le lanceur),
--           "fall" (tombe sur la cible), "rise" (monte depuis la cible), "drain" (de la cible vers le lanceur)
--   t0/t1 : debut / fin (secondes depuis le lancement)   fps : images par seconde   loop : boucle la sequence
--   scale -> s1 : taille (1 = pixels de l'atlas)          x0,y0 -> x1,y1 : decalage en pixels (x inverse si l'ennemi attaque)
--   n / stagger / jitter : n copies decalees dans le temps / dispersion aleatoire (pixels)
--   arc : courbe du projectile    face = "left"/"right" : orientation native du dessin (miroir automatique)
--   tint = { r, g, b }   blink = clignote   fade = part finale en fondu (0-1)   fadein = part initiale
-- Animation : dur = duree totale, hit = moment des degats (synchro avec le message), lunge = le lanceur bondit
local A = {}
PokeFlyFX.anims = A

-- Impacts / Normal
A.impact = { dur = 0.6, hit = 0.25, layers = {
  { fx = "impact", mode = "at", t0 = 0.05, t1 = 0.45, fps = 10, loop = false, scale = 1.1 },
  { fx = "star", mode = "at", t0 = 0.2, t1 = 0.55, scale = 0.5, s1 = 1.1, fade = 0.5 },
} }
A.tackle = { dur = 0.8, hit = 0.45, lunge = true, layers = {
  { fx = "impact", mode = "at", t0 = 0.3, t1 = 0.7, fps = 10, loop = false, scale = 1.2 },
  { fx = "star", mode = "at", t0 = 0.4, t1 = 0.75, scale = 0.5, s1 = 1.2, fade = 0.5 },
} }
A.multihit = { dur = 1.0, hit = 0.6, lunge = true, layers = {
  { fx = "impact", mode = "at", t0 = 0.2, t1 = 0.45, fps = 12, loop = false, n = 3, stagger = 0.18, jitter = 26 },
  { fx = "star", mode = "at", t0 = 0.6, t1 = 0.95, scale = 0.5, s1 = 1.1, fade = 0.5 },
} }
A.hyperbeam = { dur = 1.25, hit = 0.75, layers = {
  { fx = "orb", mode = "self", t0 = 0, t1 = 0.35, fps = 12, scale = 0.4, s1 = 1.0, x0 = 30, y0 = -10 },
  { fx = "orb", mode = "proj", t0 = 0.3, t1 = 0.7, fps = 16, scale = 0.9, n = 6, stagger = 0.04, fade = 0.1 },
  { fx = "star", mode = "at", t0 = 0.68, t1 = 1.15, scale = 0.6, s1 = 1.8, fade = 0.6 },
  { fx = "impact", mode = "at", t0 = 0.7, t1 = 1.1, fps = 10, loop = false, scale = 1.4 },
} }
A.bite = { dur = 0.9, hit = 0.5, layers = {
  { fx = "fangs", frame = 1, mode = "at", t0 = 0.1, t1 = 0.6, y0 = -45, y1 = -10, scale = 0.9, fadein = 0.2, fade = 0.2 },
  { fx = "fangs", frame = 2, mode = "at", t0 = 0.1, t1 = 0.6, y0 = 45, y1 = 12, scale = 0.9, fadein = 0.2, fade = 0.2 },
  { fx = "impact", mode = "at", t0 = 0.5, t1 = 0.85, fps = 10, loop = false },
} }
A.slash = { dur = 0.8, hit = 0.45, lunge = true, layers = {
  { fx = "slash", mode = "at", t0 = 0.15, t1 = 0.6, fps = 10, loop = false, scale = 1.1, face = "right" },
  { fx = "impact", mode = "at", t0 = 0.45, t1 = 0.75, fps = 10, loop = false, scale = 0.9 },
} }
A.horn = { dur = 0.8, hit = 0.45, lunge = true, layers = {
  { fx = "needle", frame = 3, mode = "proj", t0 = 0.05, t1 = 0.4, scale = 0.9, face = "left" },
  { fx = "impact", mode = "at", t0 = 0.4, t1 = 0.75, fps = 10, loop = false, scale = 1.1 },
} }
A.swift = { dur = 1.0, hit = 0.65, layers = {
  { fx = "star", mode = "proj", t0 = 0, t1 = 0.55, scale = 0.45, n = 5, stagger = 0.08, arc = 30, jitter = 10 },
  { fx = "impact", mode = "at", t0 = 0.6, t1 = 0.95, fps = 10, loop = false },
} }
A.lullaby = { dur = 1.4, hit = 1.05, layers = {
  { fx = "notes", mode = "proj", t0 = 0, t1 = 0.9, fps = 8, scale = 1.1, n = 6, stagger = 0.1, arc = 40, jitter = 14 },
  { fx = "notes", mode = "rise", t0 = 0.95, t1 = 1.4, fps = 8, scale = 1.1, n = 3, stagger = 0.08, jitter = 28 },
} }
A.kiss = { dur = 1.1, hit = 0.8, layers = {
  { fx = "heart", mode = "proj", t0 = 0, t1 = 0.6, fps = 6, scale = 1.0, n = 3, stagger = 0.12, arc = 25 },
  { fx = "heart", mode = "rise", t0 = 0.65, t1 = 1.1, fps = 6, scale = 1.0, n = 3, stagger = 0.08, jitter = 26 },
} }
A.glare = { dur = 1.1, hit = 0.8, layers = {
  { fx = "eyes", mode = "self", t0 = 0, t1 = 0.6, scale = 0.5, s1 = 0.8, y0 = -20, fadein = 0.3, fade = 0.3, tint = { 1, 0.9, 0.3 } },
  { fx = "spark_y", mode = "at", t0 = 0.55, t1 = 1.1, fps = 10, scale = 1.4 },
} }

-- Feu
A.flamethrower = { dur = 1.3, hit = 0.7, layers = {
  { fx = "fireball", mode = "proj", t0 = 0, t1 = 0.45, fps = 10, scale = 1.0, n = 4, stagger = 0.08, face = "left", fade = 0.05 },
  { fx = "flame", mode = "at", t0 = 0.45, t1 = 1.3, fps = 14, scale = 1.2, y0 = 6 },
} }
A.fireblast = { dur = 1.4, hit = 0.75, layers = {
  { fx = "fireball", mode = "proj", t0 = 0, t1 = 0.45, fps = 10, scale = 1.4, face = "left", fade = 0.05 },
  { fx = "fireburst", mode = "at", t0 = 0.4, t1 = 0.8, scale = 0.4, s1 = 1.2, fade = 0.4, face = "left" },
  { fx = "flame", mode = "at", t0 = 0.6, t1 = 1.4, fps = 14, scale = 1.0, n = 3, stagger = 0.06, jitter = 34 },
} }
A.ember = { dur = 1.0, hit = 0.6, layers = {
  { fx = "fireball", frame = 1, mode = "proj", t0 = 0, t1 = 0.4, scale = 0.7, n = 2, stagger = 0.1, face = "left" },
  { fx = "flame_s", mode = "at", t0 = 0.4, t1 = 1.0, fps = 8, loop = false, scale = 1.2, y0 = -6 },
} }
A.firepunch = { dur = 1.0, hit = 0.5, lunge = true, layers = {
  { fx = "fist", mode = "at", t0 = 0.1, t1 = 0.5, scale = 0.6, s1 = 1.2, fade = 0.3, face = "left" },
  { fx = "flame", mode = "at", t0 = 0.45, t1 = 1.0, fps = 14, scale = 1.0 },
} }

-- Eau
A.watergun = { dur = 1.1, hit = 0.65, layers = {
  { fx = "bubble", mode = "proj", t0 = 0, t1 = 0.5, fps = 8, scale = 0.9, n = 5, stagger = 0.06, jitter = 6 },
  { fx = "splash", mode = "at", t0 = 0.55, t1 = 1.1, fps = 8, loop = false, scale = 1.4, y0 = 28 },
} }
A.hydropump = { dur = 1.4, hit = 0.75, layers = {
  { fx = "bubble", mode = "proj", t0 = 0, t1 = 0.45, fps = 10, scale = 1.0, n = 7, stagger = 0.05, jitter = 8 },
  { fx = "jet", mode = "at", t0 = 0.5, t1 = 1.3, fps = 14, scale = 1.4, n = 3, stagger = 0.05, jitter = 30 },
  { fx = "splash", mode = "at", t0 = 0.7, t1 = 1.4, fps = 8, loop = false, scale = 1.6, y0 = 30 },
} }
A.surf = { dur = 1.4, hit = 0.8, layers = {
  { fx = "splash", mode = "proj", t0 = 0, t1 = 0.7, fps = 8, scale = 1.8, y0 = 30, y1 = 30 },
  { fx = "bubble_b", mode = "rise", t0 = 0.6, t1 = 1.4, scale = 0.7, n = 4, stagger = 0.1, jitter = 34 },
  { fx = "splash", mode = "at", t0 = 0.7, t1 = 1.3, fps = 8, loop = false, scale = 1.8, y0 = 28 },
} }
A.bubbles = { dur = 1.2, hit = 0.75, layers = {
  { fx = "bubble", frame = 2, mode = "proj", t0 = 0, t1 = 0.7, scale = 0.8, n = 5, stagger = 0.08, arc = 22, jitter = 14 },
  { fx = "bubble_b", mode = "at", t0 = 0.7, t1 = 1.2, scale = 0.8, s1 = 1.3, fade = 0.4 },
} }

-- Glace
A.icebeam = { dur = 1.4, hit = 0.8, layers = {
  { fx = "sparkle", mode = "proj", t0 = 0, t1 = 0.5, fps = 12, scale = 1.0, n = 5, stagger = 0.06, jitter = 6 },
  { fx = "icecube", mode = "at", t0 = 0.5, t1 = 1.4, fps = 9, loop = false, scale = 1.4, fade = 0.2 },
} }
A.blizzard = { dur = 1.5, hit = 0.85, layers = {
  { fx = "sparkle", mode = "fall", t0 = 0, t1 = 0.6, fps = 12, scale = 1.0, n = 8, stagger = 0.06, jitter = 50 },
  { fx = "crystal", mode = "at", t0 = 0.6, t1 = 1.5, fps = 6, scale = 0.6, s1 = 1.3, fade = 0.3 },
} }

-- Electrik
A.thunder = { dur = 1.2, hit = 0.55, layers = {
  { fx = "bolt", mode = "at", t0 = 0.05, t1 = 0.75, scale = 0.55, y0 = -40, y1 = -10, blink = true },
  { fx = "spark_b", mode = "at", t0 = 0.45, t1 = 1.2, fps = 12, scale = 1.4, n = 2, stagger = 0.1, jitter = 26 },
} }
A.thunderwave = { dur = 1.1, hit = 0.7, layers = {
  { fx = "spark_y", mode = "proj", t0 = 0, t1 = 0.5, fps = 12, scale = 1.0, n = 3, stagger = 0.07, arc = -10 },
  { fx = "spark_y", mode = "at", t0 = 0.5, t1 = 1.1, fps = 12, scale = 1.6 },
} }
A.thunderpunch = { dur = 1.0, hit = 0.5, lunge = true, layers = {
  { fx = "fist", mode = "at", t0 = 0.1, t1 = 0.5, scale = 0.6, s1 = 1.2, fade = 0.3, face = "left" },
  { fx = "spark_b", mode = "at", t0 = 0.45, t1 = 1.0, fps = 12, scale = 1.4 },
} }

-- Plante
A.razorleaf = { dur = 1.1, hit = 0.6, layers = {
  { fx = "leaf", mode = "proj", t0 = 0, t1 = 0.5, fps = 14, scale = 1.4, n = 6, stagger = 0.06, arc = 30, jitter = 16 },
  { fx = "impact", mode = "at", t0 = 0.55, t1 = 0.95, fps = 10, loop = false },
} }
A.vinewhip = { dur = 1.0, hit = 0.55, layers = {
  { fx = "vine", mode = "at", t0 = 0.05, t1 = 0.65, fps = 9, loop = false, scale = 1.4, face = "right" },
  { fx = "impact", mode = "at", t0 = 0.5, t1 = 0.9, fps = 10, loop = false },
} }
A.powder = { dur = 1.3, hit = 0.9, layers = {
  { fx = "powder", mode = "fall", t0 = 0, t1 = 0.9, fps = 6, scale = 1.2, n = 5, stagger = 0.1, jitter = 40 },
} }
A.drain = { dur = 1.3, hit = 0.45, layers = {
  { fx = "impact", mode = "at", t0 = 0.1, t1 = 0.45, fps = 10, loop = false },
  { fx = "psnbub", frame = 1, mode = "drain", t0 = 0.45, t1 = 1.25, scale = 0.9, n = 5, stagger = 0.08, arc = 25, jitter = 10, tint = { 0.45, 1, 0.45 } },
} }
A.petals = { dur = 1.2, hit = 0.75, layers = {
  { fx = "petal", mode = "proj", t0 = 0, t1 = 0.6, scale = 0.7, n = 5, stagger = 0.08, arc = 35, jitter = 18 },
  { fx = "petal", mode = "at", t0 = 0.65, t1 = 1.2, scale = 0.8, s1 = 1.5, fade = 0.5, n = 2, stagger = 0.1, jitter = 20 },
} }

-- Combat
A.punch = { dur = 0.9, hit = 0.45, lunge = true, layers = {
  { fx = "fist", mode = "at", t0 = 0.1, t1 = 0.5, scale = 0.6, s1 = 1.3, fade = 0.3, face = "left" },
  { fx = "impact", mode = "at", t0 = 0.4, t1 = 0.8, fps = 10, loop = false, scale = 1.3 },
} }
A.kick = { dur = 0.9, hit = 0.45, lunge = true, layers = {
  { fx = "paw", mode = "at", t0 = 0.1, t1 = 0.5, scale = 0.6, s1 = 1.3, fade = 0.3 },
  { fx = "impact", mode = "at", t0 = 0.4, t1 = 0.8, fps = 10, loop = false, scale = 1.3 },
} }

-- Poison
A.toxic = { dur = 1.4, hit = 1.0, layers = {
  { fx = "psnbub", frame = 1, mode = "proj", t0 = 0, t1 = 0.5, scale = 1.0, n = 3, stagger = 0.08, arc = 30 },
  { fx = "psndrip", mode = "at", t0 = 0.5, t1 = 1.4, fps = 12, scale = 1.6, n = 3, stagger = 0.08, jitter = 30 },
  { fx = "psnbub", mode = "rise", t0 = 0.7, t1 = 1.4, fps = 4, scale = 1.0, n = 4, stagger = 0.08, jitter = 30 },
} }
A.sludge = { dur = 1.2, hit = 0.65, layers = {
  { fx = "psnbub", frame = 1, mode = "proj", t0 = 0, t1 = 0.55, scale = 1.1, n = 4, stagger = 0.07, arc = 35, jitter = 8 },
  { fx = "psnbub", frame = 2, mode = "at", t0 = 0.6, t1 = 1.2, scale = 1.0, s1 = 1.6, fade = 0.5 },
} }
A.poisonsting = { dur = 1.0, hit = 0.55, layers = {
  { fx = "needle", mode = "proj", t0 = 0, t1 = 0.45, fps = 10, scale = 0.9, face = "left", tint = { 0.85, 0.5, 1 } },
  { fx = "psnbub", mode = "rise", t0 = 0.5, t1 = 1.0, fps = 4, scale = 0.9, n = 3, stagger = 0.08, jitter = 24 },
} }

-- Sol
A.earthquake = { dur = 1.3, hit = 0.6, shake = true, layers = {
  { fx = "rock", mode = "rise", t0 = 0.1, t1 = 0.7, fps = 6, scale = 1.0, y0 = 50, n = 5, stagger = 0.07, jitter = 50 },
  { fx = "impact", mode = "at", t0 = 0.55, t1 = 1.0, fps = 10, loop = false, scale = 1.3, y0 = 30 },
} }
A.dig = { dur = 1.2, hit = 0.65, lunge = true, layers = {
  { fx = "rock", mode = "at", t0 = 0.4, t1 = 1.0, scale = 0.8, n = 4, stagger = 0.05, jitter = 40, y0 = 40, y1 = 0, fade = 0.4 },
  { fx = "impact", mode = "at", t0 = 0.6, t1 = 1.0, fps = 10, loop = false, scale = 1.3 },
} }
A.bone = { dur = 1.1, hit = 0.6, layers = {
  { fx = "bone", mode = "proj", t0 = 0, t1 = 0.55, fps = 14, scale = 1.2, arc = 30 },
  { fx = "impact", mode = "at", t0 = 0.55, t1 = 0.95, fps = 10, loop = false },
} }

-- Vol
A.gust = { dur = 1.0, hit = 0.6, layers = {
  { fx = "gust", mode = "proj", t0 = 0, t1 = 0.55, fps = 12, scale = 1.0, n = 2, stagger = 0.1 },
  { fx = "impact", mode = "at", t0 = 0.55, t1 = 0.95, fps = 10, loop = false },
} }
A.peck = { dur = 0.9, hit = 0.5, lunge = true, layers = {
  { fx = "impact", mode = "at", t0 = 0.15, t1 = 0.4, fps = 14, loop = false, n = 3, stagger = 0.1, jitter = 20, scale = 0.8 },
  { fx = "star", mode = "at", t0 = 0.5, t1 = 0.85, scale = 0.4, s1 = 0.9, fade = 0.5 },
} }

-- Psy
A.psychic = { dur = 1.4, hit = 0.8, layers = {
  { fx = "ring", frame = 4, mode = "at", t0 = 0.05, t1 = 0.75, scale = 0.3, s1 = 1.8, fade = 0.4, n = 3, stagger = 0.2, tint = { 1, 0.45, 0.85 } },
  { fx = "ring", frame = 3, mode = "at", t0 = 0.75, t1 = 1.4, scale = 1.6, s1 = 0.2, fade = 0.3, tint = { 0.8, 0.4, 1 } },
} }
A.psybeam = { dur = 1.2, hit = 0.7, layers = {
  { fx = "ring", frame = 4, mode = "proj", t0 = 0, t1 = 0.6, scale = 0.6, s1 = 1.0, n = 5, stagger = 0.06, tint = { 1, 0.5, 0.9 } },
  { fx = "ring", frame = 4, mode = "at", t0 = 0.65, t1 = 1.2, scale = 0.5, s1 = 1.6, fade = 0.5, tint = { 1, 0.5, 0.9 } },
} }
A.confusion = { dur = 1.1, hit = 0.6, layers = {
  { fx = "ring", frame = 4, mode = "at", t0 = 0.05, t1 = 0.6, scale = 1.6, s1 = 0.3, fade = 0.2, n = 2, stagger = 0.15, tint = { 1, 0.45, 0.85 } },
  { fx = "star", mode = "at", t0 = 0.6, t1 = 1.0, scale = 0.4, s1 = 1.0, fade = 0.5, tint = { 1, 0.6, 0.9 } },
} }
A.hypnosis = { dur = 1.4, hit = 1.0, layers = {
  { fx = "ring_o", mode = "proj", t0 = 0, t1 = 0.8, scale = 1.0, s1 = 1.6, n = 4, stagger = 0.12, tint = { 1, 0.6, 1 } },
  { fx = "notes_g", mode = "rise", t0 = 0.9, t1 = 1.4, fps = 6, scale = 1.2, n = 2, stagger = 0.1, jitter = 26 },
} }

-- Insecte
A.pinmissile = { dur = 1.1, hit = 0.65, layers = {
  { fx = "needle", mode = "proj", t0 = 0, t1 = 0.4, fps = 10, scale = 0.8, n = 4, stagger = 0.08, jitter = 18, face = "left" },
  { fx = "impact", mode = "at", t0 = 0.45, t1 = 0.65, fps = 14, loop = false, n = 3, stagger = 0.12, jitter = 22, scale = 0.8 },
} }
A.leech = { dur = 1.3, hit = 0.45, layers = {
  { fx = "impact", mode = "at", t0 = 0.1, t1 = 0.45, fps = 10, loop = false },
  { fx = "psnbub", frame = 1, mode = "drain", t0 = 0.45, t1 = 1.25, scale = 0.9, n = 4, stagger = 0.1, arc = 25, jitter = 10, tint = { 1, 0.4, 0.4 } },
} }

-- Roche
A.rockslide = { dur = 1.3, hit = 0.7, layers = {
  { fx = "boulder", mode = "fall", t0 = 0, t1 = 0.6, fps = 4, scale = 1.0, n = 5, stagger = 0.09, jitter = 46 },
  { fx = "impact", mode = "at", t0 = 0.6, t1 = 1.0, fps = 10, loop = false, scale = 1.2, y0 = 20 },
} }
A.rockthrow = { dur = 1.1, hit = 0.6, layers = {
  { fx = "rock", mode = "proj", t0 = 0, t1 = 0.55, fps = 8, scale = 1.0, n = 2, stagger = 0.1, arc = 45 },
  { fx = "impact", mode = "at", t0 = 0.55, t1 = 0.95, fps = 10, loop = false },
} }

-- Spectre
A.lick = { dur = 1.4, hit = 0.9, layers = {
  { fx = "eyes", mode = "at", t0 = 0, t1 = 1.1, scale = 0.7, y0 = -30, fadein = 0.25, fade = 0.25, blink = false },
  { fx = "mouth", mode = "at", t0 = 0.35, t1 = 1.1, scale = 0.55, y0 = 22, fadein = 0.2, fade = 0.3 },
  { fx = "gflame", mode = "at", t0 = 0.6, t1 = 1.4, fps = 10, scale = 1.2, n = 3, stagger = 0.08, jitter = 50 },
} }
A.shadow = { dur = 1.3, hit = 0.75, layers = {
  { fx = "gflame", mode = "proj", t0 = 0, t1 = 0.6, fps = 10, scale = 1.4, n = 3, stagger = 0.08, arc = 20 },
  { fx = "eyes", mode = "at", t0 = 0.55, t1 = 1.3, scale = 0.6, fadein = 0.3, fade = 0.3 },
} }

-- Dragon
A.dragonrage = { dur = 1.4, hit = 0.75, layers = {
  { fx = "fireball", mode = "proj", t0 = 0, t1 = 0.45, fps = 10, scale = 1.2, n = 3, stagger = 0.08, face = "left", tint = { 0.7, 0.45, 1 } },
  { fx = "fireburst", mode = "at", t0 = 0.4, t1 = 0.85, scale = 0.4, s1 = 1.2, fade = 0.4, face = "left", tint = { 0.7, 0.45, 1 } },
  { fx = "flame", mode = "at", t0 = 0.6, t1 = 1.4, fps = 14, scale = 1.1, tint = { 0.65, 0.5, 1 } },
} }

-- Statuts (sur le Pokemon touche)
A.st_psn = { dur = 1.0, hit = 0, layers = {
  { fx = "psnbub", mode = "rise", t0 = 0, t1 = 0.9, fps = 4, scale = 0.9, n = 4, stagger = 0.12, jitter = 34 },
} }
A.st_slp = { dur = 1.2, hit = 0, layers = {
  { fx = "notes_g", mode = "rise", t0 = 0, t1 = 1.0, fps = 6, scale = 1.3, n = 3, stagger = 0.15, jitter = 30, x0 = 20 },
} }
A.st_brn = { dur = 1.0, hit = 0, layers = {
  { fx = "ember", mode = "at", t0 = 0, t1 = 0.9, fps = 10, scale = 1.6, n = 3, stagger = 0.1, jitter = 36, y0 = 20 },
} }
A.st_par = { dur = 0.9, hit = 0, layers = {
  { fx = "spark_y", mode = "at", t0 = 0, t1 = 0.8, fps = 12, scale = 1.5, blink = true },
} }


-- ===================== V8 : nouvelles animations =====================
-- Construites avec les memes images de l'atlas (teintes, trajectoires, tailles) : Tenebres, Acier, soins, bonus / malus,
-- et une animation propre a la plupart des attaques des generations 1 a 3 (avant la V8, toutes les attaques montraient
-- l'impact generique : FX.ForMove lisait move.name / move.type alors que les attaques ont n / t).
local DARK, STEEL, DRAGON, PSY = { 0.55, 0.30, 0.75 }, { 0.80, 0.86, 0.96 }, { 0.62, 0.45, 1 }, { 1, 0.55, 0.85 }
local function hitL(t0, sc, tint) return { fx = "impact", mode = "at", t0 = t0, t1 = t0 + 0.32, fps = 10, loop = false, scale = sc or 1.1, tint = tint } end
local function starL(t0, sc, tint) return { fx = "star", mode = "at", t0 = t0, t1 = t0 + 0.35, scale = 0.5, s1 = sc or 1.2, fade = 0.5, tint = tint } end
-- Normal / Combat
A.slap = { dur = 0.8, hit = 0.4, lunge = true, layers = { { fx = "paw", mode = "at", t0 = 0.1, t1 = 0.45, scale = 0.7, s1 = 1.1, x0 = -20, x1 = 10, fade = 0.3 }, hitL(0.35, 1.0) } }
A.chop = { dur = 0.8, hit = 0.45, lunge = true, layers = { { fx = "fist", mode = "at", t0 = 0.05, t1 = 0.45, y0 = -50, y1 = -5, scale = 0.9, face = "left" }, hitL(0.4, 1.2), starL(0.45) } }
A.stomp = { dur = 0.9, hit = 0.5, lunge = true, layers = { { fx = "paw", mode = "fall", t0 = 0.05, t1 = 0.45, scale = 1.2 }, hitL(0.45, 1.3), { fx = "splash", mode = "at", t0 = 0.5, t1 = 0.85, fps = 8, loop = false, scale = 1.2, y0 = 30, tint = { 0.75, 0.65, 0.5 } } } }
A.headbutt = { dur = 0.8, hit = 0.42, lunge = true, layers = { hitL(0.3, 1.4), starL(0.38, 1.5), { fx = "star", mode = "rise", t0 = 0.45, t1 = 0.8, scale = 0.35, n = 3, stagger = 0.05, jitter = 24 } } }
A.quickattack = { dur = 0.6, hit = 0.28, lunge = true, layers = { { fx = "gust", mode = "proj", t0 = 0, t1 = 0.25, fps = 16, scale = 0.7, n = 3, stagger = 0.03, fade = 0.4, tint = { 1, 1, 1 } }, hitL(0.22, 1.0) } }
A.needles = { dur = 1.0, hit = 0.6, layers = { { fx = "needle", frame = 1, mode = "proj", t0 = 0, t1 = 0.4, scale = 0.6, n = 5, stagger = 0.06, jitter = 12, face = "left" }, hitL(0.5, 0.9) } }
A.eggbomb = { dur = 1.1, hit = 0.65, layers = { { fx = "orb", frame = 1, mode = "proj", t0 = 0, t1 = 0.55, scale = 0.6, arc = 60, tint = { 1, 0.97, 0.85 } }, { fx = "fireburst", mode = "at", t0 = 0.55, t1 = 1.0, scale = 0.4, s1 = 1.0, fade = 0.5, tint = { 1, 0.9, 0.7 } } } }
A.explosion = { dur = 1.4, hit = 0.6, layers = {
  { fx = "fireburst", mode = "self", t0 = 0, t1 = 0.7, scale = 0.5, s1 = 2.2, fade = 0.5 },
  { fx = "fireburst", mode = "at", t0 = 0.35, t1 = 1.1, scale = 0.6, s1 = 1.8, fade = 0.5 },
  { fx = "flame", mode = "at", t0 = 0.5, t1 = 1.4, fps = 14, scale = 1.0, n = 4, stagger = 0.05, jitter = 50 },
  { fx = "star", mode = "at", t0 = 0.55, t1 = 1.2, scale = 0.6, s1 = 2.2, fade = 0.6 } } }
A.heartbeat = { dur = 1.0, hit = 0.55, lunge = true, layers = { { fx = "heart", mode = "self", t0 = 0, t1 = 0.4, fps = 6, scale = 0.8, s1 = 1.3, fade = 0.4 }, hitL(0.45, 1.2), starL(0.5) } }
A.present = { dur = 1.1, hit = 0.7, layers = { { fx = "boulder", frame = 2, mode = "proj", t0 = 0, t1 = 0.55, scale = 0.6, arc = 50, tint = { 1, 0.6, 0.7 } }, { fx = "fireburst", mode = "at", t0 = 0.55, t1 = 1.05, scale = 0.4, s1 = 1.1, fade = 0.5, tint = { 1, 0.85, 0.6 } } } }
A.spin = { dur = 0.9, hit = 0.5, lunge = true, layers = { { fx = "ring", mode = "self", t0 = 0, t1 = 0.5, fps = 16, scale = 1.2, tint = { 1, 1, 1 } }, hitL(0.45, 1.0) } }
A.orbshot = { dur = 1.0, hit = 0.6, layers = { { fx = "orb", mode = "proj", t0 = 0, t1 = 0.5, fps = 14, scale = 0.7, n = 2, stagger = 0.08 }, hitL(0.55, 1.1), starL(0.6) } }
A.roar = { dur = 1.0, hit = 0.55, layers = { { fx = "ring_o", mode = "proj", t0 = 0, t1 = 0.6, scale = 0.6, s1 = 1.6, n = 3, stagger = 0.1, fade = 0.4, tint = { 1, 0.95, 0.8 } }, { fx = "notes", mode = "rise", t0 = 0.4, t1 = 0.95, fps = 8, scale = 0.9, n = 2, stagger = 0.08, jitter = 26 } } }
A.quickpunch = { dur = 0.6, hit = 0.3, lunge = true, layers = { { fx = "fist", mode = "proj", t0 = 0, t1 = 0.25, scale = 0.7, face = "left" }, hitL(0.25, 1.0) } }
A.dynamicpunch = { dur = 1.2, hit = 0.55, lunge = true, layers = { { fx = "fist", mode = "at", t0 = 0.1, t1 = 0.5, scale = 0.6, s1 = 1.5, fade = 0.3, face = "left" }, { fx = "fireburst", mode = "at", t0 = 0.5, t1 = 1.1, scale = 0.5, s1 = 1.4, fade = 0.5, tint = { 1, 0.75, 0.4 } }, starL(0.55, 1.6) } }
A.rocksmash = { dur = 0.9, hit = 0.45, lunge = true, layers = { { fx = "fist", mode = "at", t0 = 0.1, t1 = 0.45, scale = 0.7, s1 = 1.1, face = "left" }, { fx = "rock", mode = "at", t0 = 0.45, t1 = 0.9, fps = 10, scale = 0.6, n = 4, stagger = 0.03, jitter = 40 } } }
A.focuspunch = { dur = 1.4, hit = 0.85, lunge = true, layers = {
  { fx = "ring", mode = "self", t0 = 0, t1 = 0.6, fps = 12, scale = 1.4, s1 = 0.5, fade = 0.2, tint = { 1, 0.85, 0.4 } },
  { fx = "fist", mode = "at", t0 = 0.55, t1 = 0.9, scale = 0.8, s1 = 1.7, fade = 0.3, face = "left" }, hitL(0.85, 1.6), starL(0.9, 2.0) } }
A.superpower = { dur = 1.3, hit = 0.75, lunge = true, layers = {
  { fx = "ring_o", mode = "self", t0 = 0, t1 = 0.5, scale = 0.8, s1 = 1.6, y0 = 30, y1 = -20, fade = 0.4, tint = { 1, 0.45, 0.3 } },
  { fx = "fist", mode = "at", t0 = 0.5, t1 = 0.8, scale = 1.0, s1 = 1.6, fade = 0.3, face = "left", tint = { 1, 0.7, 0.6 } }, hitL(0.75, 1.6), starL(0.8, 1.8) } }
A.skyuppercut = { dur = 1.0, hit = 0.55, lunge = true, layers = { { fx = "fist", mode = "at", t0 = 0.1, t1 = 0.55, y0 = 40, y1 = -30, scale = 1.0, face = "left" }, hitL(0.5, 1.2), { fx = "star", mode = "rise", t0 = 0.55, t1 = 1.0, scale = 0.4, n = 3, stagger = 0.05, jitter = 22 } } }
A.seismic = { dur = 1.3, hit = 0.8, layers = { { fx = "ring", mode = "at", t0 = 0, t1 = 0.6, fps = 16, scale = 1.0, s1 = 1.4 }, { fx = "boulder", mode = "fall", t0 = 0.4, t1 = 0.8, scale = 0.7 }, hitL(0.8, 1.5), starL(0.85, 1.8) } }
-- Feu
A.firespin = { dur = 1.4, hit = 0.6, layers = { { fx = "fireball", mode = "proj", t0 = 0, t1 = 0.4, scale = 0.7, face = "left" }, { fx = "gflame", mode = "at", t0 = 0.4, t1 = 1.4, fps = 12, scale = 1.3, n = 4, stagger = 0.08, jitter = 40 } } }
A.flamewheel = { dur = 1.0, hit = 0.55, lunge = true, layers = { { fx = "ring", mode = "self", t0 = 0, t1 = 0.45, fps = 16, scale = 1.1, tint = { 1, 0.55, 0.2 } }, { fx = "flame", mode = "at", t0 = 0.45, t1 = 1.0, fps = 14, scale = 1.0 } } }
A.sacredfire = { dur = 1.5, hit = 0.85, layers = { { fx = "flame", mode = "fall", t0 = 0, t1 = 0.6, fps = 14, scale = 1.2, n = 3, stagger = 0.08, jitter = 30, tint = { 1, 0.85, 0.5 } }, { fx = "fireburst", mode = "at", t0 = 0.6, t1 = 1.2, scale = 0.6, s1 = 1.6, fade = 0.5, tint = { 1, 0.8, 0.5 } }, { fx = "sparkle", mode = "rise", t0 = 0.9, t1 = 1.5, fps = 10, n = 3, stagger = 0.06, jitter = 30, tint = { 1, 0.9, 0.5 } } } }
A.overheat = { dur = 1.5, hit = 0.8, layers = { { fx = "fireburst", mode = "self", t0 = 0, t1 = 0.4, scale = 0.4, s1 = 1.0, fade = 0.4, tint = { 1, 0.95, 0.8 } }, { fx = "fireball", mode = "proj", t0 = 0.3, t1 = 0.75, scale = 1.6, face = "left", tint = { 1, 0.9, 0.75 } }, { fx = "fireburst", mode = "at", t0 = 0.75, t1 = 1.3, scale = 0.6, s1 = 1.8, fade = 0.5 }, { fx = "flame", mode = "at", t0 = 0.85, t1 = 1.5, fps = 14, n = 3, stagger = 0.05, jitter = 40 } } }
A.eruption = { dur = 1.7, hit = 1.05, layers = {
  { fx = "fireburst", mode = "self", t0 = 0, t1 = 0.6, scale = 0.6, s1 = 1.6, y0 = -20, fade = 0.5 },
  { fx = "fireball", mode = "self", t0 = 0.2, t1 = 0.7, scale = 0.9, n = 3, stagger = 0.06, jitter = 30, y0 = -10, y1 = -110, fade = 0.4 },
  { fx = "fireball", mode = "fall", t0 = 0.7, t1 = 1.1, scale = 1.1, n = 4, stagger = 0.06, jitter = 46, face = "left" },
  { fx = "flame", mode = "at", t0 = 1.0, t1 = 1.7, fps = 14, scale = 1.1, n = 3, stagger = 0.05, jitter = 40 } } }
A.blazekick = { dur = 1.0, hit = 0.5, lunge = true, layers = { { fx = "paw", mode = "at", t0 = 0.1, t1 = 0.45, scale = 0.8, s1 = 1.2, tint = { 1, 0.6, 0.3 } }, { fx = "flame", mode = "at", t0 = 0.45, t1 = 1.0, fps = 14, scale = 1.0 } } }
A.willowisp = { dur = 1.2, hit = 0.8, layers = { { fx = "gflame", mode = "proj", t0 = 0, t1 = 0.7, fps = 10, scale = 1.0, n = 3, stagger = 0.1, arc = 35, jitter = 14, tint = { 0.55, 0.65, 1 } }, { fx = "gflame", mode = "at", t0 = 0.75, t1 = 1.2, fps = 10, scale = 1.1, tint = { 0.55, 0.7, 1 } } } }
-- Eau
A.whirlpool = { dur = 1.3, hit = 0.6, layers = { { fx = "ring", mode = "at", t0 = 0.1, t1 = 1.2, fps = 16, scale = 1.3, tint = { 0.4, 0.7, 1 } }, { fx = "bubble", mode = "rise", t0 = 0.3, t1 = 1.2, fps = 8, scale = 0.8, n = 4, stagger = 0.08, jitter = 30 } } }
A.octazooka = { dur = 1.2, hit = 0.65, layers = { { fx = "orb", mode = "proj", t0 = 0, t1 = 0.55, fps = 12, scale = 0.8, tint = { 0.25, 0.25, 0.35 } }, { fx = "psndrip", mode = "at", t0 = 0.6, t1 = 1.2, fps = 10, scale = 1.3, n = 3, stagger = 0.05, jitter = 30, tint = { 0.2, 0.2, 0.3 } } } }
A.waterspout = { dur = 1.7, hit = 1.05, layers = {
  { fx = "jet", mode = "self", t0 = 0, t1 = 0.6, fps = 12, scale = 1.4, y0 = 10, y1 = -60, fade = 0.3 },
  { fx = "drop", mode = "fall", t0 = 0.6, t1 = 1.1, scale = 1.0, n = 5, stagger = 0.05, jitter = 50 },
  { fx = "splash", mode = "at", t0 = 1.0, t1 = 1.6, fps = 8, loop = false, scale = 1.6, y0 = 28 } } }
-- Glace / Electrik
A.icepunch = { dur = 1.0, hit = 0.5, lunge = true, layers = { { fx = "fist", mode = "at", t0 = 0.1, t1 = 0.5, scale = 0.6, s1 = 1.2, fade = 0.3, face = "left", tint = { 0.7, 0.9, 1 } }, { fx = "icecube", mode = "at", t0 = 0.45, t1 = 1.0, fps = 10, loop = false, scale = 1.0 } } }
A.aurorabeam = { dur = 1.3, hit = 0.7, layers = { { fx = "ring", mode = "proj", t0 = 0, t1 = 0.6, fps = 14, scale = 0.6, n = 6, stagger = 0.05, tint = { 0.6, 1, 0.85 } }, { fx = "crystal", mode = "at", t0 = 0.65, t1 = 1.3, fps = 6, scale = 0.8, tint = { 1, 0.8, 1 } } } }
A.powdersnow = { dur = 1.2, hit = 0.7, layers = { { fx = "sparkle", mode = "proj", t0 = 0, t1 = 0.6, fps = 10, scale = 0.7, n = 6, stagger = 0.05, jitter = 20, arc = 20, tint = { 0.85, 0.95, 1 } }, { fx = "icecube", frame = 1, mode = "at", t0 = 0.65, t1 = 1.1, scale = 0.8, n = 2, stagger = 0.06, jitter = 26 } } }
A.icywind = { dur = 1.2, hit = 0.7, layers = { { fx = "gust", mode = "proj", t0 = 0, t1 = 0.6, fps = 12, scale = 0.9, n = 3, stagger = 0.08, tint = { 0.7, 0.9, 1 } }, { fx = "icecube", mode = "at", t0 = 0.6, t1 = 1.2, fps = 10, loop = false, scale = 0.9 } } }
A.iceball = { dur = 1.0, hit = 0.6, layers = { { fx = "icecube", frame = 2, mode = "proj", t0 = 0, t1 = 0.5, scale = 0.8, arc = 30 }, { fx = "crystal", mode = "at", t0 = 0.55, t1 = 1.0, fps = 8, scale = 0.7 } } }
A.sheercold = { dur = 1.6, hit = 1.0, layers = { { fx = "crystal", mode = "at", t0 = 0, t1 = 1.2, fps = 4, scale = 0.6, s1 = 1.3, n = 3, stagger = 0.15, jitter = 34 }, { fx = "icecube", mode = "at", t0 = 0.9, t1 = 1.6, fps = 8, loop = false, scale = 1.4 } } }
A.mist = { dur = 1.2, hit = 0.6, layers = { { fx = "powder", mode = "self", t0 = 0, t1 = 1.1, fps = 6, scale = 1.4, n = 4, stagger = 0.1, jitter = 40, tint = { 0.85, 0.95, 1 } } } }
A.thundershock = { dur = 1.0, hit = 0.55, layers = { { fx = "spark_y", mode = "proj", t0 = 0, t1 = 0.45, fps = 14, scale = 0.9 }, { fx = "spark_b", mode = "at", t0 = 0.45, t1 = 1.0, fps = 12, scale = 1.3, blink = true } } }
A.zapcannon = { dur = 1.4, hit = 0.85, layers = { { fx = "orb", mode = "self", t0 = 0, t1 = 0.4, fps = 12, scale = 0.4, s1 = 1.1, tint = { 1, 1, 0.5 } }, { fx = "orb", mode = "proj", t0 = 0.35, t1 = 0.85, fps = 14, scale = 1.1, tint = { 1, 1, 0.5 } }, { fx = "bolt", mode = "at", t0 = 0.8, t1 = 1.3, scale = 0.45, blink = true }, { fx = "spark_y", mode = "at", t0 = 0.85, t1 = 1.4, fps = 12, scale = 1.5 } } }
A.spark = { dur = 0.9, hit = 0.45, lunge = true, layers = { { fx = "spark_y", mode = "self", t0 = 0, t1 = 0.35, fps = 14, scale = 1.2 }, { fx = "spark_b", mode = "at", t0 = 0.4, t1 = 0.9, fps = 12, scale = 1.3, blink = true } } }
A.charge = { dur = 1.1, hit = 0.6, layers = { { fx = "spark_y", mode = "self", t0 = 0, t1 = 1.0, fps = 12, scale = 1.2, n = 3, stagger = 0.1, jitter = 30, blink = true }, { fx = "ring", mode = "self", t0 = 0.2, t1 = 0.8, scale = 1.4, s1 = 0.6, fade = 0.3, tint = { 1, 1, 0.5 } } } }
-- Plante
A.solarbeam = { dur = 1.6, hit = 1.0, layers = {
  { fx = "sparkle", mode = "self", t0 = 0, t1 = 0.55, fps = 10, scale = 1.0, n = 4, stagger = 0.06, jitter = 34, tint = { 1, 1, 0.6 } },
  { fx = "orb", mode = "proj", t0 = 0.5, t1 = 1.0, fps = 16, scale = 1.0, n = 7, stagger = 0.03, fade = 0.1, tint = { 0.85, 1, 0.5 } },
  { fx = "star", mode = "at", t0 = 0.95, t1 = 1.5, scale = 0.6, s1 = 2.0, fade = 0.6, tint = { 1, 1, 0.6 } } } }
A.needlearm = { dur = 1.0, hit = 0.5, lunge = true, layers = { { fx = "fist", mode = "at", t0 = 0.1, t1 = 0.5, scale = 0.6, s1 = 1.2, face = "left", tint = { 0.6, 1, 0.5 } }, { fx = "needle", frame = 1, mode = "at", t0 = 0.45, t1 = 0.9, scale = 0.5, n = 4, stagger = 0.03, jitter = 34 } } }
A.magicalleaf = { dur = 1.2, hit = 0.75, layers = { { fx = "leaf", mode = "proj", t0 = 0, t1 = 0.7, fps = 12, scale = 1.2, n = 5, stagger = 0.06, arc = 45, jitter = 18, tint = { 0.6, 1, 0.8 } }, { fx = "sparkle", mode = "at", t0 = 0.7, t1 = 1.2, fps = 10, scale = 1.0, n = 2, stagger = 0.06, jitter = 26 } } }
A.leafblade = { dur = 0.9, hit = 0.45, lunge = true, layers = { { fx = "slash", mode = "at", t0 = 0.1, t1 = 0.55, fps = 10, loop = false, scale = 1.3, face = "right", tint = { 0.5, 1, 0.45 } }, { fx = "leaf", mode = "at", t0 = 0.4, t1 = 0.9, fps = 12, scale = 1.1, n = 4, stagger = 0.03, jitter = 40 } } }
A.leechseed = { dur = 1.2, hit = 0.7, layers = { { fx = "boulder", frame = 4, mode = "proj", t0 = 0, t1 = 0.55, scale = 0.4, n = 3, stagger = 0.06, arc = 40, tint = { 0.5, 0.8, 0.3 } }, { fx = "vine", mode = "at", t0 = 0.6, t1 = 1.2, fps = 10, scale = 0.9 } } }
-- Psy / Spectre / Tenebres
A.dreameater = { dur = 1.5, hit = 0.6, layers = { { fx = "notes_g", mode = "at", t0 = 0, t1 = 0.6, fps = 6, scale = 1.2, n = 2, stagger = 0.1, jitter = 26 }, { fx = "orb", mode = "drain", t0 = 0.5, t1 = 1.3, fps = 12, scale = 0.6, n = 4, stagger = 0.08, tint = PSY } } }
A.psywave = { dur = 1.3, hit = 0.8, layers = { { fx = "ring", mode = "proj", t0 = 0, t1 = 0.8, fps = 14, scale = 0.8, n = 5, stagger = 0.08, arc = 12, tint = PSY } } }
A.futuresight = { dur = 1.5, hit = 1.0, layers = { { fx = "eyes", mode = "self", t0 = 0, t1 = 0.6, scale = 0.5, s1 = 0.8, y0 = -20, fadein = 0.3, fade = 0.3, tint = PSY }, { fx = "orb", mode = "fall", t0 = 0.6, t1 = 1.0, fps = 12, scale = 1.0, tint = PSY }, { fx = "star", mode = "at", t0 = 0.95, t1 = 1.5, scale = 0.6, s1 = 1.8, fade = 0.6, tint = PSY } } }
A.lusterpurge = { dur = 1.4, hit = 0.85, layers = { { fx = "orb", mode = "self", t0 = 0, t1 = 0.4, scale = 0.5, s1 = 1.2, tint = { 0.6, 0.8, 1 } }, { fx = "orb", mode = "proj", t0 = 0.35, t1 = 0.85, fps = 14, scale = 1.0, n = 5, stagger = 0.04, tint = { 0.6, 0.8, 1 } }, { fx = "star", mode = "at", t0 = 0.85, t1 = 1.4, scale = 0.6, s1 = 2.0, fade = 0.6, tint = { 0.7, 0.85, 1 } } } }
A.mistball = { dur = 1.4, hit = 0.85, layers = { { fx = "powder", mode = "self", t0 = 0, t1 = 0.5, fps = 6, scale = 1.2, n = 2, jitter = 30, tint = { 1, 0.7, 0.85 } }, { fx = "orb", mode = "proj", t0 = 0.3, t1 = 0.85, fps = 12, scale = 1.1, tint = { 1, 0.65, 0.85 } }, { fx = "powder", mode = "at", t0 = 0.85, t1 = 1.4, fps = 6, scale = 1.4, n = 3, stagger = 0.05, jitter = 34, tint = { 1, 0.75, 0.9 } } } }
A.confuse = { dur = 1.2, hit = 0.75, layers = { { fx = "ring", mode = "at", t0 = 0.05, t1 = 0.8, fps = 14, scale = 1.0, tint = { 1, 1, 0.5 } }, { fx = "star", mode = "rise", t0 = 0.5, t1 = 1.2, scale = 0.35, n = 3, stagger = 0.08, jitter = 28, tint = { 1, 1, 0.6 } } } }
A.astonish = { dur = 0.9, hit = 0.5, layers = { { fx = "eyes", mode = "at", t0 = 0, t1 = 0.5, scale = 0.5, s1 = 0.7, fadein = 0.3, fade = 0.3, tint = DARK }, hitL(0.45, 1.0, DARK) } }
A.shadowpunch = { dur = 1.1, hit = 0.6, layers = { { fx = "fist", mode = "proj", t0 = 0, t1 = 0.55, scale = 0.9, face = "left", tint = { 0.4, 0.25, 0.55 }, fadein = 0.4 }, hitL(0.55, 1.2, DARK), starL(0.6, 1.3, DARK) } }
A.darkhit = { dur = 0.9, hit = 0.5, lunge = true, layers = { { fx = "slash", mode = "at", t0 = 0.1, t1 = 0.5, fps = 10, loop = false, scale = 1.1, face = "right", tint = DARK }, hitL(0.45, 1.1, DARK) } }
A.crunch = { dur = 1.0, hit = 0.55, layers = {
  { fx = "fangs", frame = 1, mode = "at", t0 = 0.1, t1 = 0.6, y0 = -50, y1 = -8, scale = 1.1, fadein = 0.2, fade = 0.2, tint = { 0.75, 0.6, 0.9 } },
  { fx = "fangs", frame = 2, mode = "at", t0 = 0.1, t1 = 0.6, y0 = 50, y1 = 10, scale = 1.1, fadein = 0.2, fade = 0.2, tint = { 0.75, 0.6, 0.9 } }, hitL(0.55, 1.3, DARK) } }
A.darkpulse = { dur = 1.2, hit = 0.7, layers = {
  { fx = "ring", mode = "self", t0 = 0, t1 = 0.4, fps = 12, scale = 0.6, s1 = 1.3, fade = 0.5, tint = DARK },
  { fx = "orb", mode = "proj", t0 = 0.25, t1 = 0.7, fps = 14, scale = 0.8, n = 3, stagger = 0.06, tint = { 0.35, 0.15, 0.45 } },
  { fx = "ring", mode = "at", t0 = 0.65, t1 = 1.15, fps = 12, scale = 0.7, s1 = 1.6, fade = 0.6, tint = DARK }, hitL(0.7, 1.0, DARK) } }
-- Acier
A.metalclaw = { dur = 0.9, hit = 0.5, lunge = true, layers = { { fx = "slash", mode = "at", t0 = 0.15, t1 = 0.6, fps = 10, loop = false, scale = 1.2, face = "right", tint = STEEL }, { fx = "sparkle", mode = "at", t0 = 0.4, t1 = 0.85, fps = 10, scale = 1.0, n = 3, stagger = 0.06, jitter = 26, tint = STEEL }, hitL(0.45, 1.0, STEEL) } }
A.steelwing = { dur = 0.9, hit = 0.5, lunge = true, layers = { { fx = "gust", mode = "at", t0 = 0.1, t1 = 0.5, fps = 14, scale = 1.0, tint = STEEL }, hitL(0.45, 1.1, STEEL), { fx = "sparkle", mode = "at", t0 = 0.5, t1 = 0.9, fps = 10, n = 2, stagger = 0.05, jitter = 24, tint = STEEL } } }
A.irontail = { dur = 1.0, hit = 0.55, lunge = true, layers = { { fx = "slash", mode = "at", t0 = 0.15, t1 = 0.6, fps = 10, loop = false, scale = 1.4, face = "left", tint = STEEL }, hitL(0.5, 1.4, STEEL), starL(0.55, 1.4, STEEL) } }
A.meteormash = { dur = 1.3, hit = 0.8, lunge = true, layers = { { fx = "star", mode = "fall", t0 = 0, t1 = 0.6, scale = 0.6, n = 3, stagger = 0.08, jitter = 30, tint = STEEL }, { fx = "fist", mode = "at", t0 = 0.45, t1 = 0.85, scale = 0.7, s1 = 1.5, fade = 0.3, face = "left", tint = STEEL }, hitL(0.8, 1.5, STEEL), starL(0.85, 1.8, { 1, 1, 0.8 }) } }
A.doomdesire = { dur = 1.6, hit = 1.05, layers = { { fx = "orb", mode = "self", t0 = 0, t1 = 0.5, scale = 0.4, s1 = 1.2, tint = STEEL }, { fx = "star", mode = "fall", t0 = 0.5, t1 = 1.05, scale = 0.8, n = 4, stagger = 0.06, jitter = 40, tint = { 1, 1, 0.8 } }, { fx = "fireburst", mode = "at", t0 = 1.0, t1 = 1.6, scale = 0.6, s1 = 1.8, fade = 0.5, tint = { 0.85, 0.9, 1 } } } }
A.screech = { dur = 1.0, hit = 0.6, layers = { { fx = "ring_o", mode = "proj", t0 = 0, t1 = 0.6, scale = 0.7, s1 = 1.4, n = 4, stagger = 0.06, fade = 0.4, tint = STEEL }, { fx = "notes", mode = "at", t0 = 0.5, t1 = 1.0, fps = 10, scale = 1.0, n = 2, jitter = 24, blink = true } } }
-- Dragon
A.outrage = { dur = 1.3, hit = 0.7, lunge = true, layers = { { fx = "flame", mode = "self", t0 = 0, t1 = 0.5, fps = 14, scale = 1.0, tint = DRAGON }, hitL(0.55, 1.3, DRAGON), hitL(0.75, 1.1, DRAGON), starL(0.7, 1.5, DRAGON) } }
A.dragonbreath = { dur = 1.3, hit = 0.7, layers = { { fx = "gflame", mode = "proj", t0 = 0, t1 = 0.6, fps = 12, scale = 1.1, n = 4, stagger = 0.06, tint = { 0.5, 1, 0.6 } }, { fx = "flame", mode = "at", t0 = 0.6, t1 = 1.3, fps = 14, scale = 1.0, tint = { 0.55, 1, 0.65 } } } }
A.twister = { dur = 1.3, hit = 0.7, layers = { { fx = "gust", mode = "at", t0 = 0, t1 = 1.2, fps = 14, scale = 1.2, n = 3, stagger = 0.1, jitter = 26, tint = DRAGON } } }
A.dragonclaw = { dur = 1.0, hit = 0.5, lunge = true, layers = { { fx = "slash", mode = "at", t0 = 0.1, t1 = 0.55, fps = 10, loop = false, scale = 1.4, face = "right", tint = DRAGON }, { fx = "flame_s", mode = "at", t0 = 0.45, t1 = 1.0, fps = 8, loop = false, scale = 1.0, tint = DRAGON } } }
A.dragondance = { dur = 1.3, hit = 0.7, layers = { { fx = "flame", mode = "self", t0 = 0, t1 = 1.2, fps = 12, scale = 0.8, n = 3, stagger = 0.12, jitter = 40, tint = DRAGON }, { fx = "ring_o", mode = "self", t0 = 0.3, t1 = 1.0, scale = 0.8, s1 = 1.6, y0 = 30, y1 = -30, fade = 0.5, tint = DRAGON } } }
-- Insecte / Roche / Sol / Poison / Vol
A.furycutter = { dur = 0.9, hit = 0.5, lunge = true, layers = { { fx = "slash", mode = "at", t0 = 0.1, t1 = 0.5, fps = 12, loop = false, scale = 0.9, n = 2, stagger = 0.1, face = "right", tint = { 0.75, 1, 0.5 } }, hitL(0.5, 0.9) } }
A.megahorn = { dur = 1.1, hit = 0.6, lunge = true, layers = { { fx = "needle", frame = 3, mode = "proj", t0 = 0, t1 = 0.45, scale = 1.3, face = "left", tint = { 0.8, 1, 0.6 } }, hitL(0.5, 1.5), starL(0.55, 1.7) } }
A.silverwind = { dur = 1.2, hit = 0.7, layers = { { fx = "gust", mode = "proj", t0 = 0, t1 = 0.6, fps = 14, scale = 1.0, n = 3, stagger = 0.06, tint = STEEL }, { fx = "sparkle", mode = "at", t0 = 0.6, t1 = 1.2, fps = 10, n = 4, stagger = 0.05, jitter = 36, tint = { 0.9, 0.95, 1 } } } }
A.signalbeam = { dur = 1.2, hit = 0.7, layers = { { fx = "orb", mode = "proj", t0 = 0, t1 = 0.6, fps = 16, scale = 0.6, n = 6, stagger = 0.04, tint = { 1, 0.7, 0.9 } }, { fx = "ring", mode = "at", t0 = 0.6, t1 = 1.2, fps = 14, scale = 1.0, tint = { 0.7, 1, 0.9 } } } }
A.stringshot = { dur = 1.0, hit = 0.6, layers = { { fx = "jet", mode = "proj", t0 = 0, t1 = 0.55, fps = 12, scale = 0.6, n = 3, stagger = 0.05, tint = { 1, 1, 1 } }, { fx = "vine", mode = "at", t0 = 0.55, t1 = 1.0, fps = 8, scale = 0.8, tint = { 1, 1, 1 } } } }
A.rollout = { dur = 0.9, hit = 0.5, lunge = true, layers = { { fx = "boulder", frame = 2, mode = "proj", t0 = 0, t1 = 0.45, scale = 0.8 }, hitL(0.45, 1.3), starL(0.5) } }
A.ancientpower = { dur = 1.4, hit = 0.85, layers = { { fx = "rock", mode = "self", t0 = 0, t1 = 0.5, fps = 8, scale = 0.6, n = 4, stagger = 0.05, jitter = 40, y0 = 20, y1 = -40 }, { fx = "rock", mode = "proj", t0 = 0.45, t1 = 0.85, fps = 8, scale = 0.7, n = 4, stagger = 0.04, jitter = 20 }, hitL(0.85, 1.2) } }
A.rocktomb = { dur = 1.3, hit = 0.8, layers = { { fx = "boulder", mode = "fall", t0 = 0, t1 = 0.6, scale = 0.9, n = 3, stagger = 0.1, jitter = 36 }, { fx = "rock", mode = "at", t0 = 0.75, t1 = 1.3, fps = 8, scale = 0.7, n = 3, stagger = 0.04, jitter = 40 } } }
A.mudslap = { dur = 1.0, hit = 0.55, layers = { { fx = "psndrip", mode = "proj", t0 = 0, t1 = 0.5, fps = 10, scale = 1.0, n = 3, stagger = 0.06, arc = 25, tint = { 0.55, 0.4, 0.25 } }, { fx = "splash", mode = "at", t0 = 0.5, t1 = 1.0, fps = 8, loop = false, scale = 1.2, tint = { 0.55, 0.4, 0.25 } } } }
A.mudshot = { dur = 1.1, hit = 0.6, layers = { { fx = "orb", mode = "proj", t0 = 0, t1 = 0.55, fps = 14, scale = 0.7, n = 4, stagger = 0.05, tint = { 0.6, 0.45, 0.25 } }, { fx = "splash", mode = "at", t0 = 0.55, t1 = 1.1, fps = 8, loop = false, scale = 1.4, y0 = 20, tint = { 0.6, 0.45, 0.25 } } } }
A.sandtomb = { dur = 1.4, hit = 0.7, layers = { { fx = "gust", mode = "at", t0 = 0, t1 = 1.3, fps = 14, scale = 1.2, n = 3, stagger = 0.1, jitter = 26, tint = { 0.95, 0.8, 0.5 } }, { fx = "powder", mode = "at", t0 = 0.4, t1 = 1.3, fps = 6, scale = 1.3, n = 3, jitter = 40, tint = { 0.95, 0.8, 0.5 } } } }
A.poisonfang = { dur = 1.0, hit = 0.55, layers = {
  { fx = "fangs", frame = 1, mode = "at", t0 = 0.1, t1 = 0.6, y0 = -45, y1 = -10, scale = 0.9, fadein = 0.2, fade = 0.2, tint = { 0.85, 0.55, 1 } },
  { fx = "fangs", frame = 2, mode = "at", t0 = 0.1, t1 = 0.6, y0 = 45, y1 = 12, scale = 0.9, fadein = 0.2, fade = 0.2, tint = { 0.85, 0.55, 1 } },
  { fx = "psnbub", mode = "rise", t0 = 0.5, t1 = 1.0, fps = 4, scale = 0.8, n = 3, stagger = 0.08, jitter = 26 } } }
A.skyattack = { dur = 1.6, hit = 1.0, lunge = true, layers = { { fx = "sparkle", mode = "self", t0 = 0, t1 = 0.6, fps = 10, n = 4, stagger = 0.05, jitter = 36, tint = { 1, 1, 0.7 } }, { fx = "gust", mode = "proj", t0 = 0.55, t1 = 0.95, fps = 16, scale = 1.3, tint = { 1, 0.95, 0.7 } }, hitL(0.95, 1.5), starL(1.0, 2.0, { 1, 1, 0.7 }) } }
A.aeroblast = { dur = 1.4, hit = 0.8, layers = { { fx = "ring", mode = "proj", t0 = 0, t1 = 0.75, fps = 16, scale = 0.8, s1 = 1.4, n = 6, stagger = 0.04, tint = { 0.8, 0.85, 1 } }, { fx = "star", mode = "at", t0 = 0.75, t1 = 1.3, scale = 0.6, s1 = 1.9, fade = 0.6, tint = { 0.85, 0.9, 1 } } } }
A.aerialace = { dur = 0.8, hit = 0.4, lunge = true, layers = { { fx = "slash", mode = "at", t0 = 0.05, t1 = 0.45, fps = 12, loop = false, scale = 1.2, face = "left", tint = { 0.85, 0.95, 1 } }, { fx = "sparkle", mode = "at", t0 = 0.35, t1 = 0.8, fps = 10, n = 2, jitter = 24 } } }
A.bounce = { dur = 1.2, hit = 0.75, layers = { { fx = "star", mode = "fall", t0 = 0, t1 = 0.7, scale = 0.6, tint = { 1, 0.9, 0.6 } }, hitL(0.7, 1.4), { fx = "spark_y", mode = "at", t0 = 0.75, t1 = 1.2, fps = 12, scale = 1.0 } } }
-- Soins / bonus / malus
A.heal = { dur = 1.2, hit = 0.65, layers = {
  { fx = "sparkle", mode = "self", t0 = 0, t1 = 1.1, fps = 8, scale = 1.0, n = 5, stagger = 0.1, jitter = 34, y0 = 25, y1 = -40, tint = { 0.65, 1, 0.7 } },
  { fx = "ring", mode = "self", t0 = 0.1, t1 = 0.8, scale = 0.5, s1 = 1.5, fade = 0.6, tint = { 0.55, 1, 0.65 } } } }
A.rest = { dur = 1.3, hit = 0.7, layers = { { fx = "notes_g", mode = "self", t0 = 0, t1 = 1.2, fps = 6, scale = 1.2, n = 3, stagger = 0.15, jitter = 30, y0 = 0, y1 = -45 }, { fx = "ring", mode = "self", t0 = 0.3, t1 = 1.1, scale = 0.5, s1 = 1.4, fade = 0.6, tint = { 0.55, 1, 0.65 } } } }
A.wish = { dur = 1.4, hit = 0.85, layers = { { fx = "star", mode = "fall", t0 = 0, t1 = 0.7, scale = 0.45, tint = { 1, 1, 0.6 } }, { fx = "sparkle", mode = "self", t0 = 0.6, t1 = 1.4, fps = 8, n = 4, stagger = 0.08, jitter = 30, y0 = 20, y1 = -30, tint = { 1, 1, 0.7 } } } }
A.healbell = { dur = 1.3, hit = 0.7, layers = { { fx = "notes", mode = "self", t0 = 0, t1 = 1.2, fps = 8, scale = 1.0, n = 5, stagger = 0.1, jitter = 44, y0 = 10, y1 = -50, tint = { 1, 0.95, 0.6 } }, { fx = "ring", mode = "self", t0 = 0.2, t1 = 0.9, scale = 0.6, s1 = 1.6, fade = 0.6, tint = { 1, 0.95, 0.6 } } } }
A.aromatherapy = { dur = 1.3, hit = 0.7, layers = { { fx = "petal", mode = "self", t0 = 0, t1 = 1.2, scale = 0.5, n = 5, stagger = 0.1, jitter = 44, y0 = 20, y1 = -40 }, { fx = "sparkle", mode = "self", t0 = 0.4, t1 = 1.2, fps = 8, n = 3, stagger = 0.08, jitter = 30, tint = { 0.7, 1, 0.7 } } } }
A.buff = { dur = 1.0, hit = 0.55, layers = {
  { fx = "ring_o", mode = "self", t0 = 0, t1 = 0.6, scale = 0.8, s1 = 1.6, y0 = 30, y1 = -30, fade = 0.5, tint = { 1, 0.6, 0.35 } },
  { fx = "sparkle", mode = "self", t0 = 0.15, t1 = 0.95, fps = 10, scale = 0.9, n = 4, stagger = 0.08, jitter = 30, y0 = 25, y1 = -35, tint = { 1, 0.82, 0.45 } } } }
A.agility = { dur = 0.9, hit = 0.5, layers = { { fx = "gust", mode = "self", t0 = 0, t1 = 0.8, fps = 18, scale = 0.9, n = 3, stagger = 0.08, jitter = 30, tint = { 0.8, 0.9, 1 } } } }
A.bellydrum = { dur = 1.2, hit = 0.7, layers = { { fx = "impact", mode = "self", t0 = 0, t1 = 0.3, fps = 12, loop = false, scale = 0.8 }, { fx = "impact", mode = "self", t0 = 0.3, t1 = 0.6, fps = 12, loop = false, scale = 0.9 }, { fx = "ring_o", mode = "self", t0 = 0.55, t1 = 1.2, scale = 0.8, s1 = 1.8, y0 = 30, y1 = -30, fade = 0.5, tint = { 1, 0.35, 0.3 } } } }
A.tailglow = { dur = 1.2, hit = 0.7, layers = { { fx = "orb", mode = "self", t0 = 0, t1 = 1.1, fps = 12, scale = 0.6, s1 = 1.2, y0 = 20, tint = { 1, 1, 0.55 }, blink = true }, { fx = "sparkle", mode = "self", t0 = 0.3, t1 = 1.1, fps = 10, n = 4, stagger = 0.08, jitter = 30, tint = { 1, 1, 0.6 } } } }
A.cosmicpower = { dur = 1.3, hit = 0.75, layers = { { fx = "star", mode = "fall", t0 = 0, t1 = 0.7, scale = 0.35, n = 4, stagger = 0.08, jitter = 40, tint = { 0.75, 0.7, 1 } }, { fx = "ring", mode = "self", t0 = 0.5, t1 = 1.2, scale = 0.6, s1 = 1.5, fade = 0.6, tint = { 0.7, 0.65, 1 } } } }
A.bulkup = { dur = 1.0, hit = 0.55, layers = { { fx = "ring_o", mode = "self", t0 = 0, t1 = 0.6, scale = 1.4, s1 = 0.7, fade = 0.3, tint = { 1, 0.5, 0.35 } }, { fx = "fist", mode = "self", t0 = 0.4, t1 = 0.95, scale = 0.4, s1 = 0.8, y0 = -30, y1 = -50, fade = 0.4, face = "left" } } }
A.calmmind = { dur = 1.2, hit = 0.7, layers = { { fx = "ring", mode = "self", t0 = 0, t1 = 1.1, fps = 6, scale = 1.4, s1 = 0.6, fade = 0.3, tint = PSY }, { fx = "sparkle", mode = "self", t0 = 0.4, t1 = 1.1, fps = 8, n = 3, stagger = 0.08, jitter = 26, tint = PSY } } }
A.barrier = { dur = 1.1, hit = 0.6, layers = { { fx = "crystal", mode = "self", t0 = 0, t1 = 1.0, fps = 4, scale = 0.9, x0 = 34, fadein = 0.2, fade = 0.4, tint = { 0.75, 0.9, 1 } } } }
A.debuff = { dur = 1.0, hit = 0.55, layers = { { fx = "ring", mode = "at", t0 = 0.05, t1 = 0.7, fps = 10, scale = 1.4, s1 = 0.6, fade = 0.4, tint = { 0.45, 0.6, 1 } }, { fx = "drop", mode = "at", t0 = 0.4, t1 = 0.95, scale = 0.5, n = 3, stagger = 0.06, jitter = 26, y0 = -20, y1 = 20, tint = { 0.5, 0.65, 1 } } } }
A.sandattack = { dur = 1.0, hit = 0.6, layers = { { fx = "powder", mode = "proj", t0 = 0, t1 = 0.55, fps = 8, scale = 1.0, n = 3, stagger = 0.06, arc = 20, tint = { 0.95, 0.82, 0.5 } }, { fx = "powder", mode = "at", t0 = 0.55, t1 = 1.0, fps = 8, scale = 1.2, tint = { 0.95, 0.82, 0.5 } } } }
A.leer = { dur = 1.0, hit = 0.65, layers = { { fx = "eyes", mode = "self", t0 = 0, t1 = 0.6, scale = 0.5, s1 = 0.75, y0 = -20, fadein = 0.3, fade = 0.3 }, { fx = "ring", mode = "at", t0 = 0.55, t1 = 1.0, scale = 1.2, s1 = 0.6, fade = 0.4, tint = { 0.5, 0.6, 1 } } } }
A.growl = { dur = 1.0, hit = 0.6, layers = { { fx = "ring_o", mode = "proj", t0 = 0, t1 = 0.6, scale = 0.6, s1 = 1.2, n = 3, stagger = 0.1, fade = 0.4 }, { fx = "notes", mode = "at", t0 = 0.5, t1 = 1.0, fps = 10, scale = 1.0, n = 2, stagger = 0.06, jitter = 24 } } }
A.flash = { dur = 0.9, hit = 0.5, layers = { { fx = "star", mode = "self", t0 = 0, t1 = 0.6, scale = 0.6, s1 = 2.4, fade = 0.6, tint = { 1, 1, 0.85 } }, { fx = "sparkle", mode = "at", t0 = 0.3, t1 = 0.9, fps = 10, n = 3, jitter = 28 } } }
A.charm = { dur = 1.1, hit = 0.7, layers = { { fx = "heart", mode = "self", t0 = 0, t1 = 0.7, fps = 6, scale = 0.9, n = 3, stagger = 0.1, jitter = 30, y0 = 0, y1 = -30 }, { fx = "heart", mode = "at", t0 = 0.6, t1 = 1.1, fps = 6, scale = 0.8, n = 2, stagger = 0.08, jitter = 26 } } }
A.sweetscent = { dur = 1.2, hit = 0.75, layers = { { fx = "petal", mode = "proj", t0 = 0, t1 = 0.7, scale = 0.45, n = 5, stagger = 0.06, arc = 30, jitter = 18 }, { fx = "powder", mode = "at", t0 = 0.6, t1 = 1.2, fps = 6, scale = 1.2, tint = { 1, 0.75, 0.9 } } } }
A.faketears = { dur = 1.1, hit = 0.7, layers = { { fx = "drop", mode = "self", t0 = 0, t1 = 0.7, scale = 0.45, n = 4, stagger = 0.08, jitter = 20, y0 = -20, y1 = 20, tint = { 0.6, 0.8, 1 } }, { fx = "ring", mode = "at", t0 = 0.6, t1 = 1.1, scale = 1.2, s1 = 0.6, fade = 0.4, tint = { 0.5, 0.65, 1 } } } }

-- Attaque -> animation (sinon type -> animation, sinon impact generique)
PokeFlyFX.byMove = {
  ["Lance-Flammes"] = "flamethrower", ["Déflagration"] = "fireblast", ["Flammèche"] = "ember", ["Poing Feu"] = "firepunch",
  ["Hydrocanon"] = "hydropump", ["Surf"] = "surf", ["Bulles d’O"] = "bubbles", ["Cascade"] = "hydropump", ["Pince-Masse"] = "bite",
  ["Laser Glace"] = "icebeam", ["Blizzard"] = "blizzard",
  ["Tonnerre"] = "thunder", ["Fatal-Foudre"] = "thunder", ["Cage Éclair"] = "thunderwave", ["Poing Éclair"] = "thunderpunch",
  ["Tranch’Herbe"] = "razorleaf", ["Fouet Lianes"] = "vinewhip", ["Poudre Dodo"] = "powder", ["Spore"] = "powder",
  ["Méga-Sangsue"] = "drain", ["Vole-Vie"] = "drain", ["Danse Fleurs"] = "petals",
  ["Balayage"] = "kick", ["Pied Sauté"] = "kick", ["Pied Voltige"] = "kick", ["Sacrifice"] = "punch", ["Ultimawashi"] = "punch",
  ["Toxik"] = "toxic", ["Poudre Toxik"] = "toxic", ["Acide"] = "sludge", ["Détritus"] = "sludge", ["Purédpois"] = "sludge", ["Dard-Venin"] = "poisonsting",
  ["Séisme"] = "earthquake", ["Tunnel"] = "dig", ["Massd’Os"] = "bone", ["Osmerang"] = "bone",
  ["Vol"] = "gust", ["Cru-Ailes"] = "gust", ["Bec Vrille"] = "peck", ["Picpic"] = "peck",
  ["Psyko"] = "psychic", ["Rafale Psy"] = "psybeam", ["Choc Mental"] = "confusion", ["Hypnose"] = "hypnosis",
  ["Dard-Nuée"] = "pinmissile", ["Double Dard"] = "pinmissile", ["Vampirisme"] = "leech",
  ["Éboulement"] = "rockslide", ["Jet-Pierres"] = "rockthrow",
  ["Léchouille"] = "lick", ["Ball’Ombre"] = "shadow", ["Ombre Nocturne"] = "shadow", ["Regard Médusant"] = "glare",
  ["Draco-Rage"] = "dragonrage",
  ["Ultralaser"] = "hyperbeam", ["Morsure"] = "bite", ["Croc de Mort"] = "bite", ["Tranche"] = "slash", ["Koud’Korne"] = "horn",
  ["Météores"] = "swift", ["Triplattaque"] = "swift", ["Frénésie"] = "multihit", ["Mania"] = "multihit",
  ["Berceuse"] = "lullaby", ["Grobisou"] = "kiss",
  -- V8 : generations 1 a 3 (noms exacts de Data.lua / Gen3.lua)
  ["Écras’Face"] = "slap",
  ["Poing Karaté"] = "chop",
  ["Torgnoles"] = "slap",
  ["Poing Comète"] = "multihit",
  ["Ultimapoing"] = "punch",
  ["Poing Glace"] = "icepunch",
  ["Griffe"] = "slash",
  ["Force Poigne"] = "slash",
  ["Coupe-Vent"] = "slash",
  ["Danse Lames"] = "buff",
  ["Coupe"] = "slash",
  ["Tornade"] = "gust",
  ["Souplesse"] = "slap",
  ["Écrasement"] = "stomp",
  ["Double Pied"] = "kick",
  ["Mawashi Geri"] = "kick",
  ["Jet de Sable"] = "sandattack",
  ["Coup d’Boule"] = "headbutt",
  ["Furie"] = "multihit",
  ["Charge"] = "tackle",
  ["Plaquage"] = "tackle",
  ["Bélier"] = "tackle",
  ["Damoclès"] = "tackle",
  ["Mimi-Queue"] = "debuff",
  ["Groz’Yeux"] = "leer",
  ["Rugissement"] = "growl",
  ["Ultrason"] = "growl",
  ["Brume"] = "mist",
  ["Pistolet à O"] = "watergun",
  ["Onde Boréale"] = "aurorabeam",
  ["Frappe Atlas"] = "seismic",
  ["Vampigraine"] = "leechseed",
  ["Croissance"] = "buff",
  ["Lance-Soleil"] = "solarbeam",
  ["Para-Spore"] = "powder",
  ["Sécrétion"] = "stringshot",
  ["Danse Flammes"] = "firespin",
  ["Éclair"] = "thundershock",
  ["Yoga"] = "buff",
  ["Hâte"] = "agility",
  ["Vive-Attaque"] = "quickattack",
  ["Grincement"] = "screech",
  ["Reflet"] = "buff",
  ["Soin"] = "heal",
  ["Armure"] = "buff",
  ["Lilliput"] = "buff",
  ["Brouillard"] = "debuff",
  ["Onde Folie"] = "confuse",
  ["Repli"] = "buff",
  ["Boul’Armure"] = "buff",
  ["Bouclier"] = "buff",
  ["Mur Lumière"] = "barrier",
  ["Protection"] = "barrier",
  ["Destruction"] = "explosion",
  ["Bombe Œuf"] = "eggbomb",
  ["Claquoir"] = "whirlpool",
  ["Coud’Krâne"] = "headbutt",
  ["Picanon"] = "needles",
  ["Amnésie"] = "buff",
  ["E-Coque"] = "heal",
  ["Dévorêve"] = "dreameater",
  ["Gaz Toxik"] = "toxic",
  ["Pilonnage"] = "multihit",
  ["Piqué"] = "skyattack",
  ["Écume"] = "bubbles",
  ["Uppercut"] = "punch",
  ["Flash"] = "flash",
  ["Vague Psy"] = "psywave",
  ["Acidarmure"] = "buff",
  ["Explosion"] = "explosion",
  ["Combo-Griffe"] = "slash",
  ["Repos"] = "rest",
  ["Affûtage"] = "buff",
  ["Tranche"] = "slash",
  ["Triple Pied"] = "kick",
  ["Larcin"] = "darkhit",
  ["Roue de Feu"] = "flamewheel",
  ["Ronflement"] = "roar",
  ["Gigotage"] = "tackle",
  ["Aéroblast"] = "aeroblast",
  ["Spore Coton"] = "powder",
  ["Contre"] = "kick",
  ["Poudreuse"] = "powdersnow",
  ["Mach Punch"] = "quickpunch",
  ["Grimace"] = "leer",
  ["Feinte"] = "darkhit",
  ["Doux Baiser"] = "kiss",
  ["Cognobidon"] = "bellydrum",
  ["Bombe Beurk"] = "sludge",
  ["Coud’Boue"] = "mudslap",
  ["Octazooka"] = "octazooka",
  ["Élecanon"] = "zapcannon",
  ["Vent Glace"] = "icywind",
  ["Charge Os"] = "bone",
  ["Colère"] = "outrage",
  ["Giga-Sangsue"] = "drain",
  ["Charme"] = "charm",
  ["Roulade"] = "rollout",
  ["Faux-Chage"] = "slash",
  ["Vantardise"] = "confuse",
  ["Lait à Boire"] = "heal",
  ["Étincelle"] = "spark",
  ["Taillade"] = "furycutter",
  ["Ailes d’Acier"] = "steelwing",
  ["Glas de Soin"] = "healbell",
  ["Retour"] = "heartbeat",
  ["Cadeau"] = "present",
  ["Frustration"] = "darkhit",
  ["Feu Sacré"] = "sacredfire",
  ["Ampleur"] = "earthquake",
  ["Dynamo-Poing"] = "dynamicpunch",
  ["Mégacorne"] = "megahorn",
  ["Draco-Souffle"] = "dragonbreath",
  ["Poursuite"] = "darkhit",
  ["Tour Rapide"] = "spin",
  ["Doux Parfum"] = "sweetscent",
  ["Queue de Fer"] = "irontail",
  ["Griffe Acier"] = "metalclaw",
  ["Corps Perdu"] = "tackle",
  ["Aurore"] = "heal",
  ["Synthèse"] = "heal",
  ["Rayon Lune"] = "heal",
  ["Puissance Cachée"] = "orbshot",
  ["Coup Croix"] = "chop",
  ["Ouragan"] = "twister",
  ["Mâchouille"] = "crunch",
  ["Boost"] = "buff",
  ["Vitesse Extrême"] = "quickattack",
  ["Pouvoir Antique"] = "ancientpower",
  ["Prescience"] = "futuresight",
  ["Éclate-Roc"] = "rocksmash",
  ["Siphon"] = "whirlpool",
  ["Baston"] = "darkhit",
  ["Bluff"] = "slap",
  ["Brouhaha"] = "roar",
  ["Stockage"] = "buff",
  ["Relâche"] = "orbshot",
  ["Avale"] = "heal",
  ["Canicule"] = "overheat",
  ["Flatterie"] = "confuse",
  ["Feu Follet"] = "willowisp",
  ["Mitra-Poing"] = "focuspunch",
  ["Stimulant"] = "quickattack",
  ["Force Nature"] = "swift",
  ["Chargeur"] = "charge",
  ["Vœu"] = "wish",
  ["Surpuissance"] = "superpower",
  ["Sabotage"] = "darkhit",
  ["Éruption"] = "eruption",
  ["Régénération"] = "heal",
  ["Cogne"] = "multihit",
  ["Lumi-Queue"] = "tailglow",
  ["Lumi-Éclat"] = "lusterpurge",
  ["Ball’Brume"] = "mistball",
  ["Danse Folle"] = "confuse",
  ["Pied Brûleur"] = "blazekick",
  ["Ball’Glace"] = "iceball",
  ["Poing Dard"] = "needlearm",
  ["Paresse"] = "heal",
  ["Mégaphone"] = "roar",
  ["Crochet Venin"] = "poisonfang",
  ["Éclate Griffe"] = "slash",
  ["Poing Météore"] = "meteormash",
  ["Étonnement"] = "astonish",
  ["Ball’Météo"] = "orbshot",
  ["Aromathérapie"] = "aromatherapy",
  ["Croco Larme"] = "faketears",
  ["Tomberoche"] = "rocktomb",
  ["Vent Argenté"] = "silverwind",
  ["Strido-Son"] = "screech",
  ["Siffl’Herbe"] = "lullaby",
  ["Chatouille"] = "debuff",
  ["Force Cosmique"] = "cosmicpower",
  ["Giclédo"] = "waterspout",
  ["Rayon Signal"] = "signalbeam",
  ["Poing Ombre"] = "shadowpunch",
  ["Extrasenseur"] = "psychic",
  ["Stratopercut"] = "skyuppercut",
  ["Tourbi-Sable"] = "sandtomb",
  ["Glaciation"] = "sheercold",
  ["Ocroupi"] = "surf",
  ["Aéropique"] = "aerialace",
  ["Mur de Fer"] = "buff",
  ["Grondement"] = "growl",
  ["Draco-Griffe"] = "dragonclaw",
  ["Gonflette"] = "bulkup",
  ["Rebond"] = "bounce",
  ["Tir de Boue"] = "mudshot",
  ["Queue-Poison"] = "poisonsting",
  ["Implore"] = "tackle",
  ["Feuille Magik"] = "magicalleaf",
  ["Plénitude"] = "calmmind",
  ["Lame Feuille"] = "leafblade",
  ["Danse Draco"] = "dragondance",
  ["Boule Roc"] = "rockthrow",
  ["Vibraqua"] = "bubbles",
  ["Vœu Destructeur"] = "doomdesire",
}
PokeFlyFX.byType = {
  Normal = "tackle", Fire = "flamethrower", Water = "watergun", Grass = "razorleaf", Electric = "thunder",
  Ice = "icebeam", Fighting = "punch", Poison = "sludge", Ground = "earthquake", Flying = "gust",
  Psychic = "psychic", Bug = "pinmissile", Rock = "rockslide", Ghost = "lick", Dragon = "dragonrage",
  Dark = "darkpulse", Steel = "metalclaw",   -- V8
}
-- V8 : attaques de statut sans animation propre : d'apres leur effet
PokeFlyFX.byStatusMove = { slp = "hypnosis", par = "thunderwave", psn = "toxic", brn = "willowisp", frz = "icebeam", cnf = "confuse", seed = "leechseed" }
PokeFlyFX.byStatus = { psn = "st_psn", slp = "st_slp", brn = "st_brn", par = "st_par" }

-- V8 : correction : les attaques de Data.lua ont n (nom) et t (type) ; name / type restent acceptes (ancien format du Roster)
function PokeFlyFX.ForMove(move)
  if not move then return A.impact end
  local name, ty = move.n or move.name, move.t or move.type
  local k = PokeFlyFX.byMove[name]
  if not k and (move.p or move.power or 1) == 0 then
    if move.hl or move.k == "rest" or move.k == "refresh" or move.k == "healbell" then k = "heal"
    elseif move.self == 1 or move.k == "bellydrum" or move.k == "psychup" or move.k == "reflect" or move.k == "lightscreen" then k = "buff"
    elseif move.st then k = PokeFlyFX.byStatusMove[move.st]
    elseif move.sc then k = "debuff" end
  end
  k = k or PokeFlyFX.byType[ty]
  return A[k] or A.impact
end

-- ========== Calcul pur d'une image (utilise par l'addon et par l'apercu) ==========
-- att / def = { x, y } centres dans la scene (origine en haut a gauche, y vers le bas)
-- renvoie une liste de { frame = {atlas,l,r,t,b,w,h}, x, y, w, h, flip, alpha, tint }
local function hash(i, j)
  local v = math.sin(i * 12.9898 + j * 78.233) * 43758.5453
  return (v - math.floor(v)) * 2 - 1
end

function PokeFlyFX.Eval(anim, t, att, def, out)
  out = out or {}
  local n = 0
  local dir = (def.x >= att.x) and 1 or -1
  local frames = PokeFlyFX.frames
  for li, L in ipairs(anim.layers) do
    local seq = frames[L.fx]
    local copies = L.n or 1
    for c = 1, copies do
      local t0 = L.t0 + (c - 1) * (L.stagger or 0)
      local t1 = L.t1 + (c - 1) * (L.stagger or 0)
      if seq and t >= t0 and t < t1 then
        local p = (t - t0) / (t1 - t0)
        local fi
        if L.frame then
          fi = L.frame
        else
          local k = math.floor((t - t0) * (L.fps or 10))
          if L.loop == false then fi = math.min(#seq, k + 1) else fi = (k % #seq) + 1 end
        end
        local fr = seq[fi]
        local jx = (L.jitter or 0) * hash(li, c)
        local jy = (L.jitter or 0) * hash(c, li + 7) * 0.6
        local ox = ((L.x0 or 0) + ((L.x1 or L.x0 or 0) - (L.x0 or 0)) * p) * dir
        local oy = (L.y0 or 0) + ((L.y1 or L.y0 or 0) - (L.y0 or 0)) * p
        local mode = L.mode or "at"
        local x, y
        if mode == "proj" or mode == "drain" then
          local a, b = att, def
          if mode == "drain" then a, b = def, att end
          x = a.x + (b.x - a.x) * p + jx * 0.4
          y = a.y + (b.y - a.y) * p - math.sin(p * math.pi) * (L.arc or 0) + jy * 0.4
        elseif mode == "self" then
          x, y = att.x + jx, att.y + jy
        elseif mode == "fall" then
          x = def.x + jx
          y = def.y - 130 * (1 - p) + jy * 0.3
        elseif mode == "rise" then
          x = def.x + jx + math.sin(p * 6 + c) * 6
          y = def.y + jy * 0.3 - 55 * p
        else
          x, y = def.x + jx, def.y + jy
        end
        x, y = x + ox, y + oy
        local s = (L.scale or 1) + ((L.s1 or L.scale or 1) - (L.scale or 1)) * p
        local alpha = 1
        local fade = L.fade or 0.2
        if fade > 0 and p > 1 - fade then alpha = (1 - p) / fade end
        if L.fadein and p < L.fadein then alpha = math.min(alpha, p / L.fadein) end
        if L.blink and math.floor(t * 24) % 3 == 0 then alpha = alpha * 0.35 end
        local flip = false
        if L.face == "left" then flip = (dir == 1) elseif L.face == "right" then flip = (dir == -1) end
        n = n + 1
        local o = out[n] or {}
        out[n] = o
        o.frame, o.x, o.y, o.w, o.h, o.flip, o.alpha, o.tint = fr, x, y, fr[6] * s, fr[7] * s, flip, alpha, L.tint
      end
    end
  end
  for i = n + 1, #out do out[i] = nil end
  return out, n
end

-- duree reelle (copies decalees comprises)
function PokeFlyFX.Duration(anim)
  local d = anim.dur or 1
  for _, L in ipairs(anim.layers) do
    local e = L.t1 + ((L.n or 1) - 1) * (L.stagger or 0)
    if e > d then d = e end
  end
  return d
end
