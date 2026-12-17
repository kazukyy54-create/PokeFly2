-- Core/Types.lua : constantes des 17 types, table d'efficacite, statuts, audio et resolveur 3D des 386 Pokemon.
local ADDON, ns = ...
local T = {}
ns.Types = T

T.ADDON = type(ADDON) == "string" and ADDON or "PokeFly2"
T.SOUND_DIR = "Interface\\AddOns\\" .. T.ADDON .. "\\Sounds\\"

T.ORDER = {
  "Normal", "Fire", "Water", "Grass", "Electric", "Ice",
  "Fighting", "Poison", "Ground", "Flying", "Psychic",
  "Bug", "Rock", "Ghost", "Dragon", "Dark", "Steel",
}

T.COLORS = {
  Normal   = { 0.66, 0.65, 0.48 },
  Fire     = { 0.94, 0.46, 0.18 },
  Water    = { 0.30, 0.60, 0.96 },
  Grass    = { 0.40, 0.78, 0.30 },
  Electric = { 0.96, 0.80, 0.14 },
  Ice      = { 0.52, 0.86, 0.92 },
  Fighting = { 0.80, 0.22, 0.18 },
  Poison   = { 0.66, 0.26, 0.68 },
  Ground   = { 0.88, 0.72, 0.38 },
  Flying   = { 0.62, 0.58, 0.96 },
  Psychic  = { 0.98, 0.34, 0.56 },
  Bug      = { 0.62, 0.76, 0.16 },
  Rock     = { 0.72, 0.62, 0.32 },
  Ghost    = { 0.48, 0.36, 0.66 },
  Dragon   = { 0.46, 0.30, 0.92 },
  Dark     = { 0.44, 0.34, 0.28 },
  Steel    = { 0.66, 0.68, 0.78 },
}

T.FR = {
  Normal = "Normal", Fire = "Feu", Water = "Eau", Grass = "Plante",
  Electric = "Électrik", Ice = "Glace", Fighting = "Combat", Poison = "Poison",
  Ground = "Sol", Flying = "Vol", Psychic = "Psy", Bug = "Insecte",
  Rock = "Roche", Ghost = "Spectre", Dragon = "Dragon", Dark = "Ténèbres", Steel = "Acier",
}

T.EFF = {
  Normal   = { Rock = 0.5, Ghost = 0, Steel = 0.5 },
  Fire     = { Fire = 0.5, Water = 0.5, Grass = 2, Ice = 2, Bug = 2, Rock = 0.5, Dragon = 0.5, Steel = 2 },
  Water    = { Fire = 2, Water = 0.5, Grass = 0.5, Ground = 2, Rock = 2, Dragon = 0.5, Steel = 0.5 },
  Grass    = { Fire = 0.5, Water = 2, Grass = 0.5, Poison = 0.5, Ground = 2, Flying = 0.5, Bug = 0.5, Rock = 2, Dragon = 0.5, Steel = 0.5 },
  Electric = { Water = 2, Electric = 0.5, Grass = 0.5, Ground = 0, Flying = 2, Dragon = 0.5, Steel = 0.5 },
  Ice      = { Fire = 0.5, Water = 0.5, Grass = 2, Ice = 0.5, Ground = 2, Flying = 2, Dragon = 2, Steel = 0.5 },
  Fighting = { Normal = 2, Ice = 2, Poison = 0.5, Flying = 0.5, Psychic = 0.5, Bug = 0.5, Rock = 2, Ghost = 0, Dark = 2, Steel = 2 },
  Poison   = { Grass = 2, Poison = 0.5, Ground = 0.5, Rock = 0.5, Ghost = 0.5, Steel = 0 },
  Ground   = { Fire = 2, Electric = 2, Grass = 0.5, Poison = 2, Flying = 0, Bug = 0.5, Rock = 2, Steel = 2 },
  Flying   = { Electric = 0.5, Grass = 2, Fighting = 2, Bug = 2, Rock = 0.5, Steel = 0.5 },
  Psychic  = { Fighting = 2, Poison = 2, Psychic = 0.5, Dark = 0, Steel = 0.5 },
  Bug      = { Fire = 0.5, Grass = 2, Fighting = 0.5, Poison = 0.5, Flying = 0.5, Psychic = 2, Ghost = 0.5, Dark = 2, Steel = 0.5 },
  Rock     = { Fire = 2, Ice = 2, Fighting = 0.5, Ground = 0.5, Flying = 2, Bug = 2, Steel = 0.5 },
  Ghost    = { Normal = 0, Psychic = 2, Ghost = 2, Dark = 0.5, Steel = 0.5 },
  Dragon   = { Dragon = 2, Steel = 0.5 },
  Dark     = { Fighting = 0.5, Psychic = 2, Ghost = 2, Dark = 0.5, Steel = 0.5 },
  Steel    = { Fire = 0.5, Water = 0.5, Electric = 0.5, Ice = 2, Rock = 2, Steel = 0.5 },
}

T.STATUS_INFO = {
  psn = { tag = "PSN", color = { 0.66, 0.26, 0.68 }, msg = " est empoisonné !" },
  slp = { tag = "SOM", color = { 0.45, 0.52, 0.68 }, msg = " s'endort !" },
  brn = { tag = "BRU", color = { 0.94, 0.40, 0.14 }, msg = " est brûlé !" },
  par = { tag = "PAR", color = { 0.88, 0.72, 0.08 }, msg = " est paralysé ! Il aura du mal à attaquer." },
  frz = { tag = "GEL", color = { 0.36, 0.74, 0.94 }, msg = " est gelé !" },
}
T.STATUS_IMMUNE = { psn = "Poison", brn = "Fire", par = "Electric", frz = "Ice" }

function T.Mult(atkType, defTypes)
  local mult = 1
  local row = T.EFF[atkType]
  if row and defTypes then
    for i = 1, #defTypes do
      local m = row[defTypes[i]]
      if m ~= nil then mult = mult * m end
    end
  end
  return mult
end

function T.FormatEff(mult)
  if not mult or mult == 1 then return nil end
  if mult == 0 then return "×0" end
  if mult == 4 then return "×4" end
  if mult == 2 then return "×2" end
  if mult == 0.5 then return "×½" end
  if mult == 0.25 then return "×¼" end
  return "×" .. string.format("%.2f", mult)
end

function T.HasType(types, ty)
  if not types then return false end
  for i = 1, #types do
    if types[i] == ty then return true end
  end
  return false
end

-- ===== Resolveur 3D pour les 386 Pokemon (#001 a #386) =====
-- Utilise en priorite les modeles PBR 512x512 multi-vues (p3d_*) lorsqu'ils existent,
-- et les 386 modeles 3D HOME harmonises Cycles (Poke3D\pNNN) avec LOD _p, brume _b, ombre _o.
function T.PokeSpriteSpec(sp, back, shiny)
  local meta = ns.PokeMeta and ns.PokeMeta[sp]
  local tex = meta and meta.tex or string.format("Poke3D\\p%03d", sp or 25)
  local views = nil
  local useBackTex = false
  if meta and meta.hd then
    if back and meta.hd.b then
      tex = meta.hd.b
      useBackTex = true
    elseif not back and meta.hd.f then
      tex = meta.hd.f
    end
    views = meta.hd.views
  end
  local r, g, b = 1, 1, 1
  if shiny and meta and meta.sh then
    r, g, b = meta.sh[1], meta.sh[2], meta.sh[3]
  end
  return {
    tex = tex,
    views = views,
    useBackTex = useBackTex,
    s = (meta and meta.s) or 26,
    foot = (meta and meta.foot) or 0.058,
    contact = (meta and meta.contact) or 0.72,
    fly = meta and meta.fly or false,
    flame = meta and meta.flame or false,
    spark = meta and meta.spark or false,
    swim = meta and meta.swim or false,
    r = r, g = g, b = b,
  }
end

-- ===== Audio MP3 (musiques chiptune de PokeFly) =====
local Audio = { current = nil }
ns.Audio = Audio

local MUSIC_FILES = {
  menu = "menu.mp3",
  explore = "menu.mp3",
  centre = "centre.mp3",
  surf = "surf.mp3",
  battle = "battle.mp3",
  boss = "battle6.mp3",
  victory = "victory.mp3",
  defeat = "defeat.mp3",
  evolution = "evolution.mp3",
}

function Audio.Enabled()
  return not (PokeFly2DB and PokeFly2DB.musicOn == false)
end

function Audio.Stop()
  Audio.current = nil
  if StopMusic then pcall(StopMusic) end
end

function Audio.Play(kind)
  if not Audio.Enabled() then return end
  local f = MUSIC_FILES[kind]
  if not f then return end
  if Audio.current == kind then return end
  Audio.current = kind
  if PlayMusic then pcall(PlayMusic, T.SOUND_DIR .. f) end
end

function Audio.Toggle()
  if not PokeFly2DB then PokeFly2DB = {} end
  PokeFly2DB.musicOn = not Audio.Enabled()
  if not PokeFly2DB.musicOn then
    Audio.Stop()
  elseif Audio.current then
    local k = Audio.current
    Audio.current = nil
    Audio.Play(k)
  end
  return PokeFly2DB.musicOn
end
