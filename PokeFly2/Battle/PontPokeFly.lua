-- Battle/PontPokeFly.lua : les combats se jouent avec le systeme et la fenetre de PokeFly (dossier Combat,
-- repris de l'addon PokeFly ; ses images et ses sons sont lus dans le dossier de PokeFly).
-- Si le dossier PokeFly n'est pas installe, l'ancien combat (Battle.lua) prend le relais.
local _, ns = ...
local B = ns.Battle
local Pont = { scale = 1.32 }
ns.Pont = Pont

local OwnStart, OwnSubmit, OwnForce = B.Start, B.SubmitAction, B.ForceEnd
local S              -- combat en cours dans PokeFly
local hooked, guard, back

function Pont.Ready()
  local U = ns.PF and ns.PF.UI
  if not (U and U.f and U.state and U.StartBattle and U.CloseWindow and U.Battle and U.Gfx and U.Gfx.OnBattleEnd) then return false end
  local info = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
  if info then
    local ok, name, _, _, _, reason = pcall(info, "PokeFly")
    if ok and (not name or reason == "MISSING") then return false end
  end
  return true
end

local function Toast(t)
  if ns.App and ns.App.Toast and ns.App.frame then ns.App.Toast(t, 4) end
end

-- Resultat annonce par PokeFly : ce que PokeFly 2.0 suit en plus (aventure, defis, rivaux)
local function OnResult(won, how)
  if not S or S.done or ns.PF.UI.Battle() ~= S.battle then return end
  S.done, S.t = true, 0
  S.sum.won, S.sum.how = won, how
  local P, o, lines = ns.Mon.P, S.opts, S.sum.lines
  if won then
    if S.kind == "wild" then
      if how ~= "caught" then P.stats.wildDefeated = (P.stats.wildDefeated or 0) + 1 end
      S.gone = true
    elseif S.kind == "trainer" then
      P.stats.trainersWon = (P.stats.trainersWon or 0) + 1
      if o.trainerId then P.adv.trainers = P.adv.trainers or {} P.adv.trainers[o.trainerId] = true end
      if o.rivalTier then P.adv.rivals = P.adv.rivals or {} P.adv.rivals[o.rivalTier] = true end
    end
    if how == "caught" then
      local _, en = ns.PF.UI.Actives()
      ns.Defis.Event("capture", { sleep = (en and en.status == "slp") or (o.wildRef and o.wildRef.sleep) })
    else
      ns.Defis.Event("win")
      if S.kind ~= "wild" and S.kind ~= "legend" then ns.Defis.Event("trainer") end
    end
  elseif won == false then
    lines[#lines + 1] = "Ton équipe a été soignée au Centre Pokémon"
  end
  for _, n in ipairs(ns.Adventure.CheckProgress() or {}) do lines[#lines + 1] = n end
end

-- Rend a PokeFly sa sauvegarde et sa fenetre, puis reprend l'exploration
local function Finish()
  local s = S
  if not s then return end
  S = nil
  if guard then guard:Hide() back:Hide() end
  B.active, B.external, B.busy = false, false, false
  if s.gone and s.opts.wildRef then ns.World3D.RemoveWild(s.opts.wildRef) end
  ns.World3D.RefreshPartner()
  local e = ns.World3D.e
  if e then e:Fade(0, 0.45) end
  if ns.App.hud then ns.App.hud:Show() end
  ns.Audio.current = nil
  if B.hooks and B.hooks.onEnd then B.hooks.onEnd(s.sum) end
end

local function Close()
  if not S then return end
  if ns.PF.UI.f:IsShown() then ns.PF.UI.CloseWindow(false) end
  Finish()
end

local function Prepare()
  local f = ns.PF.UI.f
  if not hooked then
    hooked = true
    local G = ns.PF.UI.Gfx
    local orig = G.OnBattleEnd
    G.OnBattleEnd = function(won, how, kind)
      orig(won, how, kind)
      OnResult(won, how)
    end
    -- Cache « nouveau combat sauvage » et « dresseur » : ils lanceraient un autre combat avec l'equipe pretee
    guard = CreateFrame("Frame", nil, f)
    guard:SetSize(46, 22)
    guard:SetPoint("TOPRIGHT", f, "TOPRIGHT", -31, -5)
    guard:EnableMouse(true)
    local t = guard:CreateTexture(nil, "ARTWORK")
    t:SetAllPoints(guard)
    t:SetColorTexture(0.07, 0.08, 0.11, 1)
    -- Remplace « Rejouer » et « Menu » a la fin du combat
    back = ns.Widgets.Button(f, 500, 72, "Retour à l'aventure", 0.16, 0.50, 0.30, Close)
    back:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -358)
  end
  local lvl = f:GetFrameLevel() or 1
  guard:SetFrameLevel(lvl + 12)
  back:SetFrameLevel(lvl + 12)
  guard:Show()
  back:Hide()
end

local KIND = { wild = "wild", legend = "wild", trainer = "trainer", gym = "gym", league = "league", bonus = "bonus" }

local function StartInPokeFly(opts)
  local U, MON = ns.PF.UI, ns.Mon
  if B.active then return false, "Un combat est déjà en cours." end
  if #MON.TeamMons() == 0 then return false, "Choisis d'abord ton Pokémon de départ !" end
  -- PokeFly ouvert : il a peut-etre un combat en cours avec la meme equipe
  if PokeFlyFrame and PokeFlyFrame:IsShown() and ns.Sauvegarde.linked then
    local m = "Ferme d'abord la fenêtre de PokeFly : c'est la même équipe."
    Toast(m)
    return false, m
  end
  Prepare()
  local f, kind = U.f, opts.kind or "wild"
  local po = { region = opts.region == "hoenn" and "hoenn" or nil, idx = opts.gymIdx, legend = kind == "legend" or nil }
  if KIND[kind] == "wild" then
    po.mon = opts.enemyMon
    po.cheatWildDone = opts.wildRef and opts.wildRef._cheatWildDone or nil
  elseif kind == "trainer" then
    local team = opts.enemyTeam
    -- PokeFly paie « taux x niveau du dernier adversaire » ; PokeFly 2.0 fixe parfois une somme
    local rate = ns.World.pay.trainer
    if opts.pay then rate = math.max(1, math.floor(opts.pay / math.max(1, team[#team].lvl) + 0.5)) end
    po.trainer = { name = opts.trainerName or "Dresseur", pay = rate, team = team }
  end
  S = { opts = opts, kind = kind, t = 0, sum = { kind = kind, reward = 0, lines = {}, evos = {} } }
  B.active, B.external, B.kind = true, true, kind
  ns.World3D.keys = {}
  ns.Audio.Stop()
  local ok, err = pcall(U.StartBattle, KIND[kind] or "wild", po)
  if not ok or not U.state.inBattle then
    S = nil
    if f:IsShown() or U.state.inBattle then pcall(U.CloseWindow, false) end
    guard:Hide()
    B.active, B.external = false, false
    Pont.error = tostring(err)
    if PokeFly2DB then PokeFly2DB.erreurCombat = date("%Y-%m-%d %H:%M") .. " " .. Pont.error end -- garde la cause pour pouvoir la corriger
    Toast("La fenêtre de combat PokeFly n'a pas pu s'ouvrir : ancien combat utilisé.")
    return OwnStart(opts)
  end
  S.battle = U.Battle()
  if opts.water or ns.World3D.worldId == "littoral" then S.battle.water = true end
  local root = ns.App and ns.App.frame
  local open = root and root:IsShown()
  f:ClearAllPoints()
  f:SetPoint("CENTER", open and root or UIParent, "CENTER", 0, 0)
  f:SetScale(Pont.scale * (open and root:GetScale() or 1))
  f:Show()
  f:Raise()
  if ns.App.hud then ns.App.hud:Hide() end
  local e = ns.World3D.e
  if e then
    e:Flash(1, 1, 1, 0.75, 0.35)
    e:Fade(0.55, 0.35, 0.02, 0.03, 0.06)
  end
  return true
end

function B.Start(opts)
  if Pont.Ready() then return StartInPokeFly(opts) end
  if not Pont.told then
    Pont.told = true
    Toast("Le dossier de l'addon PokeFly est introuvable : ancien combat utilisé.")
  end
  return OwnStart(opts)
end

function B.SubmitAction(act)
  if B.external then return false end
  return OwnSubmit(act)
end

function B.ForceEnd(reason)
  if B.external then Close() return end
  return OwnForce(reason)
end

-- Surveille la fenetre de PokeFly (meme si celle de PokeFly 2.0 est fermee)
local watch = CreateFrame("Frame")
watch:SetScript("OnUpdate", function(_, dt)
  if not S then return end
  local U = ns.PF.UI
  if not U.f:IsShown() then Finish() return end       -- fermee par le joueur : il quitte le combat
  if U.Battle() ~= S.battle then Close() return end   -- un autre combat a ete lance
  if not S.done then return end
  -- evolutions et nouvelles attaques d'abord, dans les ecrans de PokeFly
  if U.PanelBusy and U.PanelBusy() then S.t = 0 back:Hide() return end
  S.t = S.t + dt
  if S.t > 2 then back:Show() end
  if S.t > 8 then Close() end
end)
