---@class Data
local Data = select(2, ...)
---@class BattleGroundEnemies
local BattleGroundEnemies = BattleGroundEnemies
local LSM = LibStub("LibSharedMedia-3.0")
local L = Data.L
local GetArenaOpponentIndex = BattleGroundEnemies.GetArenaOpponentIndex
local GetActiveMatchState = C_PvP.GetActiveMatchState
local PvPMatchState = Enum.PvPMatchState
local IsRetail = WOW_PROJECT_ID == WOW_PROJECT_MAINLINE
local isMopClassic = WOW_PROJECT_ID == WOW_PROJECT_MISTS_CLASSIC
local UsesClassicArenaUnits = isMopClassic or Data.IsBurningCrusade
local SupportsArena = Data.SupportsArena
local ArenaUnitExists = SupportsArena and ArenaUtil.UnitExists
local After = C_Timer.After

local PowerBarColor = PowerBarColor
local AlternatePower = Enum.PowerType.Alternate
local GetBoundArenaOpponent = BattleGroundEnemies.GetBoundArenaOpponent
local GetCanonicalUnitName = BattleGroundEnemies.GetCanonicalUnitName
local GetUnitPowerBarInfo = GetUnitPowerBarInfo
local UnitInParty = UnitInParty
local UnitInRaid = UnitInRaid
local UnitIsConnected = UnitIsConnected
local UnitPowerPercent = UnitPowerPercent
local UnitPowerType = UnitPowerType
local issecretvalue = issecretvalue
local math_random = math.random

local previewFullPower = {
  MANA = true,
  ENERGY = true,
  FOCUS = true,
}

local function isPowerUnit(playerButton, unitID)
  local arenaButton = GetBoundArenaOpponent(BattleGroundEnemies, unitID)
  if arenaButton then
    return arenaButton == playerButton
  end

  local details = playerButton.PlayerDetails
  local name = details and GetCanonicalUnitName(BattleGroundEnemies, unitID)
  return name and name == details.PlayerName
end

-- Match Blizzard's compact-frame colors for the displayed power.
local function getPowerColor(unitID, showOnRaid, powerType, powerToken, altR, altG, altB)
  if not UnitIsConnected(unitID) then
    return 0.5, 0.5, 0.5
  end
  if showOnRaid then
    return 0.7, 0.7, 0.6
  end

  local color = PowerBarColor[powerToken]
  if not color and not altR then
    color = PowerBarColor[powerType] or PowerBarColor.MANA
  end
  if color then
    return color.r, color.g, color.b
  end
  return altR, altG, altB
end

local function setPowerColor(bar, r, g, b)
  if r ~= bar.colorR or g ~= bar.colorG or b ~= bar.colorB then
    bar:SetStatusBarColor(r, g, b)
    bar.colorR, bar.colorG, bar.colorB = r, g, b
  end
end

local function updateLivePower(bar, playerButton, unitID, skipColor)
  if not unitID or not isPowerUnit(playerButton, unitID) then
    return false
  end

  local barInfo = GetUnitPowerBarInfo(unitID)
  local showOnRaid = barInfo and barInfo.showOnRaid
  local powerType, powerToken, altR, altG, altB
  if showOnRaid then
    local raidIndex = UnitInRaid(unitID)
    if UnitInParty(unitID) or (not (issecretvalue and issecretvalue(raidIndex)) and raidIndex) then
      powerType = AlternatePower
    end
  end
  if not powerType then
    powerType, powerToken, altR, altG, altB = UnitPowerType(unitID)
  end
  if not powerType then
    return false
  end

  local powerPercent = UnitPowerPercent(unitID, powerType)
  if not powerPercent then
    return false
  end

  -- The status bar can display a secret value directly.
  bar:SetValue(powerPercent)
  if not skipColor then
    setPowerColor(bar, getPowerColor(unitID, showOnRaid, powerType, powerToken, altR, altG, altB))
  end
  return true
end

local function applyPreviewPower(bar, details, specData)
  local preset = specData or (details and Data.Classes[details.PlayerClass])
  if not specData and preset then
    local spec = details.PlayerSpecName
    if not (issecretvalue and issecretvalue(spec)) and spec then
      preset = preset[spec]
    end
  end
  local powerToken = preset and preset.Ressource
  local color = PowerBarColor[powerToken]
  if color then
    setPowerColor(bar, color.r, color.g, color.b)
  end
  bar:SetValue(previewFullPower[powerToken] and 1 or 0)
  bar:Show()
end

local generalDefaults = {
  Texture = "Solid",
  Background = { 0, 0, 0, 0.66 },
  OnlyShowForHealers = false,
}

local defaultSettings = {
  Enabled = true,
  Parent = "Button",
  Height = 5,
  ActivePoints = 1,
  Points = {
    {
      Point = "TOP",
      RelativeFrame = "healthBar",
      RelativePoint = "BOTTOM",
    },
  },
  UseButtonWidthAsWidth = true,
}

local options = function(location)
  return {}
end

local generalOptions = function(location)
  return {
    Texture = {
      type = "select",
      name = L.BarTexture,
      desc = L.HealthBar_Texture_Desc,
      dialogControl = "LSM30_Statusbar",
      values = AceGUIWidgetLSMlists.statusbar,
      width = "normal",
      order = 1,
    },
    Background = {
      type = "color",
      name = L.BarBackground,
      desc = L.PowerBar_Background_Desc,
      hasAlpha = true,
      width = "normal",
      order = 2,
    },
    OnlyShowForHealers = {
      type = "toggle",
      name = L.OnlyShowForHealers,
      desc = L.PowerBar_OnlyShowForHealers_Desc,
      width = "normal",
      order = 3,
    },
  }
end

local flags = {
  SetZeroHeightWhenDisabled = true,
}

local power = BattleGroundEnemies:NewButtonModule({
  moduleName = "Power",
  localizedModuleName = L.PowerBar,
  flags = flags,
  defaultSettings = defaultSettings,
  generalDefaults = generalDefaults,
  options = options,
  generalOptions = generalOptions,
  events = { "UnitIdUpdate", "UpdatePower" },
  enabledInThisExpansion = true,
  attachSettingsToButton = false,
})

local function refreshArenaPowerVisibility(unitID)
  for _, playerButton in ipairs(BattleGroundEnemies.Enemies.PlayerList) do
    local arenaIndex = GetArenaOpponentIndex(playerButton)
    if arenaIndex and unitID == "arena" .. arenaIndex and playerButton.Power.Enabled then
      playerButton.Power:UpdateArenaVisibility()
    end
  end
end

if SupportsArena then
  power:RegisterEvent("ARENA_OPPONENT_UPDATE")
  power:SetScript("OnEvent", function(_, _, unitID)
    -- Let Blizzard's ArenaUtil process its unseen override before reading it.
    After(0, function()
      refreshArenaPowerVisibility(unitID)
    end)
  end)
end

function power:AttachToPlayerButton(playerButton)
  playerButton.Power = CreateFrame("StatusBar", nil, playerButton)
  playerButton.Power:SetMinMaxValues(0, 1)

  --playerButton.Power.Background = playerButton.Power:CreateTexture(nil, 'BACKGROUND', nil, 2)
  playerButton.Power.Background = playerButton.Power:CreateTexture(nil, "BACKGROUND", nil, 2)
  playerButton.Power.Background:SetAllPoints()
  playerButton.Power.Background:SetTexture("Interface/Buttons/WHITE8X8")

  function playerButton.Power:UpdatePower(unitID, fillOnly)
    if BattleGroundEnemies.states.testmodeActive then
      self:SetValue(math_random(0, 100) / 100)
      return
    end

    local wasShown = self:IsShown()
    local visible = false
    if self:ShouldShowInArena() then
      -- Recolor when a previously hidden bar receives a usable reading.
      local skipColor = fillOnly and wasShown and self.colorR ~= nil
      visible = updateLivePower(self, playerButton, unitID, skipColor)
    end
    if wasShown ~= visible then
      self:SetShown(visible)
      playerButton:UpdateHealthBarLayout()
    end
  end

  playerButton.Power.UnitIdUpdate = playerButton.Power.UpdatePower

  function playerButton.Power:ShouldShowInArena()
    local arenaIndex = GetArenaOpponentIndex(playerButton)
    if UsesClassicArenaUnits and arenaIndex then
      return ArenaUnitExists("arena" .. arenaIndex)
    end
    return not arenaIndex or (GetActiveMatchState() == PvPMatchState.Engaged
      and (not IsRetail or ArenaUnitExists("arena" .. arenaIndex)))
  end

  function playerButton.Power:UpdateArenaVisibility()
    self:UpdatePower(playerButton.unitID)
  end

  function playerButton.Power:ApplyRoleHeight(roleID)
    if roleID == "HEALER" or not self.config.OnlyShowForHealers then
      self:SetHeight(self.config.Height or 0.01)
    else
      self:SetHeight(0.01)
    end
    playerButton:UpdateHealthBarLayout()
  end

  function playerButton.Power:ApplyAllSettings()
    if not self.config then
      return
    end
    self:SetHeight(self.config.Height or 0.01)
    self:SetStatusBarTexture(LSM:Fetch("statusbar", self.config.Texture))
    self.Background:SetVertexColor(unpack(self.config.Background))
    self.colorR, self.colorG, self.colorB = nil, nil, nil

    local preview = BattleGroundEnemies.states.testmodeActive
    local details = playerButton.PlayerDetails
    local specData = details and (preview or self.config.OnlyShowForHealers) and playerButton:GetSpecData()
    if preview then
      applyPreviewPower(self, details, specData)
    else
      self:UpdatePower(playerButton.unitID)
    end

    local roleID = (specData and specData.roleID) or (details and details.PlayerRole)
    if not (issecretvalue and issecretvalue(roleID)) and roleID then
      self:ApplyRoleHeight(roleID)
    else
      playerButton:UpdateHealthBarLayout()
    end
  end

  return playerButton.Power
end
