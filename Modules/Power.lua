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
local GetBoundArenaOpponent = BattleGroundEnemies.GetBoundArenaOpponent
local GetCanonicalUnitName = BattleGroundEnemies.GetCanonicalUnitName
local MyCreateFontString = BattleGroundEnemies.MyCreateFontString
local UnitPower = UnitPower
local UnitPowerPercent = UnitPowerPercent
local UnitPowerType = UnitPowerType
local issecretvalue = issecretvalue
local math_random = math.random
local HunterPowerToken = Data.Classes.HUNTER.Ressource
local HunterPowerType = HunterPowerToken == "FOCUS" and Enum.PowerType.Focus or Enum.PowerType.Mana

local fullByDefault = {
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

local function setPowerColor(bar, color)
  local r, g, b = color.r, color.g, color.b
  if r ~= bar.colorR or g ~= bar.colorG or b ~= bar.colorB then
    bar:SetStatusBarColor(r, g, b)
    bar.colorR, bar.colorG, bar.colorB = r, g, b
  end
end

local function getPresetPowerToken(class, specData)
  local classData = Data.Classes[class]
  -- A Druid's spec does not identify its active form.
  if not classData or class == "DRUID" then
    return
  end
  if class == "HUNTER" then
    return HunterPowerToken
  end
  if specData and specData.Ressource then
    return specData.Ressource
  end

  local classPower = classData.Ressource
  for _, spec in pairs(classData) do
    if type(spec) == "table" and spec.Ressource ~= classPower then
      return
    end
  end
  return classPower
end

local function applyPresetPower(bar)
  local powerToken = bar.presetPowerToken
  local color = PowerBarColor[powerToken]
  if color then
    setPowerColor(bar, color)
  end
  if BattleGroundEnemies.states.testmodeActive and bar.config.EnableText then
    bar:UpdatePower()
  else
    bar:SetValue(color and fullByDefault[powerToken] and 1 or 0)
    bar.fs:SetText("")
  end
end

local function updateLivePower(bar, playerButton, unitID, fillOnly)
  if not unitID or not isPowerUnit(playerButton, unitID) then
    return
  end

  local powerType, powerToken = UnitPowerType(unitID)
  if not powerType then
    return
  end
  -- Hunter power is fixed by this client, even if this reading reports another type.
  if bar.isHunter then
    powerType, powerToken = HunterPowerType, HunterPowerToken
  end
  if not fillOnly or powerType ~= bar.livePowerType or powerToken ~= bar.livePowerToken then
    local color = PowerBarColor[powerToken] or PowerBarColor[powerType]
    if not color then
      return
    end
    setPowerColor(bar, color)
    bar.livePowerType, bar.livePowerToken = powerType, powerToken
  end

  local powerPercent = UnitPowerPercent(unitID, powerType)
  if type(powerPercent) ~= "nil" then
    -- Pass a possibly secret number directly to the bar.
    bar:SetValue(powerPercent)
    if bar.config.EnableText then
      if bar.config.PowerTextType == "value" then
        bar.fs:SetFormattedText("%d", UnitPower(unitID, powerType))
      elseif C_Intl then
        bar.fs:SetText(C_Intl.FormatNumber(powerPercent, Enum.NumberStyle.Percent))
      else
        bar.fs:SetText(FormatPercentage(powerPercent, true))
      end
    end
  end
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
  EnableText = false,
  PowerTextType = "perc",
  Text = {
    FontSize = 8,
    JustifyH = "CENTER",
    JustifyV = "MIDDLE",
  },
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
  return {
    EnableText = {
      type = "toggle",
      name = L.EnableText,
      order = 1,
    },
    PowerTextType = {
      type = "select",
      name = L.PowerTextType,
      values = { perc = L.PowerPercentage, value = L.PowerValue },
      order = 2,
    },
    TextSettings = {
      type = "group",
      name = L.Text,
      inline = true,
      order = 3,
      get = function(option)
        return Data.GetOption(location.Text, option)
      end,
      set = function(option, ...)
        return Data.SetOption(location.Text, option, ...)
      end,
      args = Data.AddTextSettingsWithColor(location.Text),
    },
  }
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
      playerButton.Power:UnitIdUpdate(playerButton.unitID)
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

  local fs = MyCreateFontString(playerButton.Power)
  fs:SetFontObject(GameFontNormal)
  fs:SetPoint("LEFT")
  fs:SetPoint("RIGHT")
  fs:Hide()
  playerButton.Power.fs = fs

  function playerButton.Power:UpdatePower(unitID, fillOnly)
    if BattleGroundEnemies.states.testmodeActive then
      local value = PowerBarColor[self.presetPowerToken] and math_random(0, 100) or 0
      self:SetValue(value / 100)
      if self.config.EnableText then
        fs:SetFormattedText(self.config.PowerTextType == "perc" and "%d%%" or "%d", value)
      end
      return
    end

    if not self:IsShown() then
      return
    end
    if unitID then
      updateLivePower(self, playerButton, unitID, fillOnly)
    else
      local powerToken = self.livePowerToken or self.presetPowerToken
      self:SetValue(fullByDefault[powerToken] and 1 or 0)
      fs:SetText("")
    end
  end

  function playerButton.Power:UnitIdUpdate(unitID)
    if unitID then
      self:UpdatePower(unitID)
    elseif not BattleGroundEnemies.states.testmodeActive then
      fs:SetText("")
    end
  end

  function playerButton.Power:ShouldShowInArena()
    local arenaIndex = GetArenaOpponentIndex(playerButton)
    if UsesClassicArenaUnits and arenaIndex then
      return ArenaUnitExists("arena" .. arenaIndex)
    end
    return not arenaIndex or (GetActiveMatchState() == PvPMatchState.Engaged
      and (not IsRetail or ArenaUnitExists("arena" .. arenaIndex)))
  end

  function playerButton.Power:UpdateArenaVisibility()
    local shown = not not self:ShouldShowInArena()
    if self:IsShown() ~= shown then
      self:SetShown(shown)
      playerButton:UpdateHealthBarLayout()
    end
  end

  function playerButton.Power:ApplyRoleHeight(roleID)
    local showPower = roleID == "HEALER" or not self.config.OnlyShowForHealers
    fs:SetShown(showPower and self.config.EnableText)
    if showPower then
      self:SetHeight(self.config.Height or defaultSettings.Height)
    else
      self:SetHeight(0.01)
    end
    playerButton:UpdateHealthBarLayout()
  end

  function playerButton.Power:SetPowerPreset(specData)
    local details = playerButton.PlayerDetails
    local class = details and details.PlayerClass
    if issecretvalue and issecretvalue(class) then
      class = nil
    end
    self.isHunter = class == "HUNTER"
    self.presetPowerToken = getPresetPowerToken(class, specData)
  end

  function playerButton.Power:RefreshSpecPower(specData)
    self:SetPowerPreset(specData)
    if not self.livePowerType then
      applyPresetPower(self)
    end
  end

  function playerButton.Power:Reset()
    self.livePowerType, self.livePowerToken = nil, nil
    self.presetPowerToken, self.isHunter = nil, nil
    self:SetValue(0)
    fs:SetText("")
  end

  function playerButton.Power:ApplyAllSettings()
    if not self.config then
      return
    end
    self:SetHeight(self.config.Height or defaultSettings.Height)
    self:SetStatusBarTexture(LSM:Fetch("statusbar", self.config.Texture))
    self.Background:SetVertexColor(unpack(self.config.Background))

    fs:SetShown(self.config.EnableText)
    if self.config.EnableText then
      fs:ApplyFontStringSettings(self.config.Text)
      fs:SetHeight(math.max(self:GetHeight(), self.config.Text.FontSize))
    end

    local preview = BattleGroundEnemies.states.testmodeActive
    local details = playerButton.PlayerDetails
    local specData = details and playerButton:GetSpecData()
    local currentPreset = (preview or (details and details._PlayerSpecNameSource ~= "harvest")) and specData
    self.livePowerType, self.livePowerToken = nil, nil
    self:SetPowerPreset(currentPreset)
    self:UpdateArenaVisibility()
    applyPresetPower(self)
    if not preview then
      self:UnitIdUpdate(playerButton.unitID)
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
