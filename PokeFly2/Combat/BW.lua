-- Repris de l'addon PokeFly par combat_pokefly.py : ne pas modifier ici.
-- v6.4 : plus aucune table globale : les modules de PokeFly vivent dans l'espace prive de l'addon (local _, ns = ...)
local _PF_ADDON, _PF_NS = ...
_PF_NS = _PF_NS.PF   -- espace du combat (Combat\Espace.lua)
local PokeFlyRoster, PokeFlySFX, PokeFlyBWData, PokeFlyBW = _PF_NS.Roster, _PF_NS.SFX or {}, _PF_NS.BWData, _PF_NS.BW or {}
_PF_NS.SFX = PokeFlySFX
_PF_NS.BW = PokeFlyBW
-- BW.lua : sprites Noir/Blanc animes (v5.2). Planches de sprites TGA (Sprites\bw\) lues image par image par SFX.lua
-- (SetTexCoord + minuteur). Source des images : Pokepedia (voir CREDITS.txt). Si une planche manque ou si l'option est
-- coupee, l'ancien sprite statique (Sprites\<nom>_front / _back) est utilise : rien d'autre ne change.
--   f = face, b = dos (cote joueur), s = chromatique de face, t = chromatique de dos (derive de la couleur du chromatique de face)
PokeFlyBW = PokeFlyBW or {}
local BW = PokeFlyBW
local R = PokeFlyRoster
local SFX = PokeFlySFX
local DATA = PokeFlyBWData or {}
local DIR = "Interface\\AddOns\\PokeFly\\Sprites\\bw\\"
local GUT = 3                     -- gouttiere transparente de chaque cellule (px, voir convert.py)
local MAXSCALE = 3
local floor, min, max = math.floor, math.min, math.max

BW.DATA = DATA
BW.GUT = GUT

local function Enabled() return not (_PF_NS.DB and _PF_NS.DB.bwSprites == false) end
BW.Enabled = Enabled

local byFile
function BW.IdFromFile(file)
  if not byFile then
    byFile = {}
    for id = 1, #R do if R[id] then byFile[R[id].file] = id end end
  end
  return byFile[file]
end

-- planche pour (espece, dos, chromatique). Renvoie rec, natif (true = la planche est deja chromatique : pas de teinte)
function BW.Rec(id, back, shiny)
  if not id or not Enabled() then return nil end
  local d = DATA[id]
  if not d then return nil end
  if back then
    if not d.b then return nil end
    if shiny and d.t then return d.t, true end
    return d.b, false
  end
  if not d.f then return nil end
  if shiny and d.s then return d.s, true end
  return d.f, false
end

-- structure calculee (une fois par planche) : coordonnees de cellules
function BW.Sheet(rec)
  local sh = rec.sh
  if sh then return sh end
  sh = {
    path = DIR .. rec[1], W = rec[2], H = rec[3], cw = rec[4], ch = rec[5], cols = rec[6], n = rec[7], dt = rec[8], seq = rec[9],
  }
  sh.nseq = #sh.seq
  sh.du, sh.dv = sh.cw / sh.W, sh.ch / sh.H
  sh.dt = (sh.dt and sh.dt > 0.02) and sh.dt or 0.12
  rec.sh = sh
  return sh
end

-- echelle d'affichage : pixel art agrandi (x3 max), tient dans la boite habituelle du sprite
function BW.Scale(rec, bw, bh)
  local cw, ch = rec[4] - 2 * GUT, rec[5] - 2 * GUT
  return min(MAXSCALE, 0.96 * min(bw, bh) / max(cw, ch, 1))
end

-- coordonnees de la cellule `cell` (1-base) sans rotation
function BW.CellUV(sh, cell)
  local c = (cell or 1) - 1
  local col, row = c % sh.cols, floor(c / sh.cols)
  return col * sh.du, row * sh.dv
end

-- applique les coordonnees de texture : cellule, decoupe du bas (crop 0..1) ou rotation (rad, autour du centre)
function BW.SetUV(t, sh, cell, crop, rot, w, h)
  local u0, v0 = BW.CellUV(sh, cell)
  local du, dv = sh.du, sh.dv
  if not rot or rot == 0 then
    t:SetTexCoord(u0, u0 + du, v0, v0 + dv * (1 - (crop or 0)))
    return
  end
  local uc, vc = u0 + du / 2, v0 + dv / 2
  local cr, sr = math.cos(rot), math.sin(rot)
  local hw, hh = w / 2, h / 2
  local function pt(x, y)
    local qx, qy = cr * x + sr * y, -sr * x + cr * y
    return uc + qx / w * du, vc - qy / h * dv
  end
  local ulx, uly = pt(-hw, hh)
  local llx, lly = pt(-hw, -hh)
  local urx, ury = pt(hw, hh)
  local lrx, lry = pt(hw, -hh)
  t:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
end

-- ---------- application sur une texture ----------
-- tex : texture ; id : espece ; back/shiny : booleens ; fit = { w, h } pour une texture statique (sans animateur).
-- Renvoie true, natif si la planche est utilisee ; false si on retombe sur l'ancien sprite (la texture est alors remise
-- dans son etat d'origine, l'appelant pose l'ancien fichier).
function BW.Set(tex, id, back, shiny, fit)
  local rec, native = BW.Rec(id, back, shiny)
  local a = tex.pfsfx
  if not rec then
    BW.Clear(tex)
    return false, false
  end
  local sh = BW.Sheet(rec)
  if a then
    local sc = BW.Scale(rec, a.ow, a.oh)
    SFX.SetSheet(a, sh, sc)
    tex:SetTexture(sh.path, nil, nil, sc >= 1 and "NEAREST" or nil)
  else
    local st = tex.pfbw
    if not st then
      st = { pts = {}, w = tex:GetWidth(), h = tex:GetHeight() }
      for i = 1, (tex.GetNumPoints and tex:GetNumPoints() or 0) do st.pts[i] = { tex:GetPoint(i) } end
      tex.pfbw = st
    end
    local bw, bh = (fit and fit.w) or st.w, (fit and fit.h) or st.h
    local sc = BW.Scale(rec, bw, bh)
    local w, h = sh.cw * sc, sh.ch * sc
    tex:ClearAllPoints()
    local p1 = st.pts[1]
    if #st.pts == 2 then
      tex:SetPoint("CENTER", tex:GetParent(), "CENTER", 0, 0)
    elseif p1 then
      local pt, rel, rpt, x, y = p1[1], p1[2], p1[3], p1[4] or 0, p1[5] or 0
      local ow, oh = st.w, st.h
      if pt == "TOP" then tex:SetPoint(pt, rel, rpt, x, y - (oh - h) - GUT * sc)
      else tex:SetPoint(pt, rel, rpt, x + (ow - w) / 2, y - (oh - h) - GUT * sc) end
    end
    tex:SetSize(w, h)
    tex:SetTexture(sh.path, nil, nil, sc >= 1 and "NEAREST" or nil)
    BW.SetUV(tex, sh, sh.seq[1], 0, 0, w, h)
    st.on = true
  end
  return true, native
end

-- remet une texture dans son etat d'avant (ancien sprite)
function BW.Clear(tex)
  local a = tex.pfsfx
  if a then
    if a.sh then SFX.ClearSheet(a) end
    return
  end
  local st = tex.pfbw
  if st and st.on then
    tex:ClearAllPoints()
    for _, p in ipairs(st.pts) do tex:SetPoint(p[1], p[2], p[3], p[4] or 0, p[5] or 0) end
    tex:SetSize(st.w, st.h)
    tex:SetTexCoord(0, 1, 0, 1)
    st.on = false
  end
end

-- statistiques (/pokefly bw)
function BW.Stats()
  local f, b, s, t = 0, 0, 0, 0
  for _, d in pairs(DATA) do
    if d.f then f = f + 1 end
    if d.b then b = b + 1 end
    if d.s then s = s + 1 end
    if d.t then t = t + 1 end
  end
  return f, b, s, t
end

-- ---------- silhouette blanche (v5.3, ecran d'evolution) ----------
-- Trois copies additives blanches de la texture du sprite, memes coordonnees / meme image de planche que l'original.
-- L'original devient transparent (ext.sil) et les copies additives le remplacent par une silhouette blanche pure
-- (3 x 0,67 ~ 1,0 : le blanc additif sature meme sur les couleurs sombres du sprite).
function BW.SyncShadow(dst, src)
  local a = src.pfsfx
  if a and a.sh then
    BW.SetUV(dst, a.sh, a.sh.seq[a.shI or 1], 0, 0, src.w, src.h)
  else
    dst:SetTexCoord(0, 1, 0, 1)
  end
  local path = a and a.path
  if path and dst.pfpath ~= path then
    dst.pfpath = path
    dst:SetTexture(path, nil, nil, "NEAREST")
  end
end
