---@class BattleGroundEnemies
local BattleGroundEnemies = BattleGroundEnemies
---@class Data
local Data = select(2, ...)

local L = Data.L
local CyrillicToRomanian = Data.CyrillicToRomanian

local Transliterate = C_Intl and C_Intl.Transliterate

local generalDefaults = {
  ShowRealmnames = false,
}

local defaultSettings = {
  Enabled = true,
  Parent = "healthBar",
  ActivePoints = 1,
  Points = {
    {
      Point = "LEFT",
      RelativeFrame = "Role",
      RelativePoint = "RIGHT",
      OffsetX = 4,
      OffsetY = 0,
    },
  },
  Text = {
    FontSize = 13,
    ClassColor = false,
    JustifyH = "LEFT",
    JustifyV = "MIDDLE",
    WordWrap = false,
  },
}

local generalOptions = function(location)
  return {
    ShowRealmnames = {
      type = "toggle",
      name = L.ShowRealmnames,
      desc = L.ShowRealmnames_Desc,
      width = "normal",
      order = 2,
    },
  }
end

local options = function(location)
  local textSettings = Data.AddTextSettingsWithColor(location.Text, true)
  textSettings.FontColor.width = 0.7
  textSettings.ClassColor = {
    type = "toggle",
    name = L.ClassColor,
    width = 0.7,
    order = 6,
  }
  textSettings.FontOutline.order = 7
  textSettings.FontOutline.get = function()
    return location.Text.FontOutline or BattleGroundEnemies.db.profile.Text.FontOutline
  end

  return {
    TextSettings = {
      type = "group",
      name = L.Text,
      inline = true,
      order = 4,
      get = function(option)
        return Data.GetOption(location.Text, option)
      end,
      set = function(option, ...)
        return Data.SetOption(location.Text, option, ...)
      end,
      args = textSettings,
    },
  }
end

local name = BattleGroundEnemies:NewButtonModule({
  moduleName = "Name",
  localizedModuleName = L.Name,
  generalDefaults = generalDefaults,
  defaultSettings = defaultSettings,
  generalOptions = generalOptions,
  options = options,
  enabledInThisExpansion = true,
  attachSettingsToButton = false,
  flags = {
    SetZeroWidthWhenDisabled = true,
  },
})

local function convertCyrillicName(playerName)
  -- UTF-8 lead bytes for the Cyrillic block (U+0400–U+04FF).
  if not playerName:find("[\208-\211]") then
    return playerName
  end

  local transliterated = Transliterate and Transliterate(playerName, "Cyrillic-Latin")
  if transliterated then
    return transliterated
  end

  local converted = ""
  for i = 1, playerName:utf8len() do
    local character = playerName:utf8sub(i, i)
    local replacement = CyrillicToRomanian[character]
    if i == 1 and replacement then
      replacement = replacement:gsub("^.", string.upper)
    end
    converted = converted .. (replacement or character)
  end
  return converted
end

function name:AttachToPlayerButton(playerButton)
  local container = CreateFrame("Frame", nil, playerButton)
  container.fs = BattleGroundEnemies.MyCreateFontString(container)
  container.fs:SetAllPoints()

  container.centeredText = BattleGroundEnemies.MyCreateFontString(container)
  container.centeredText:SetAllPoints()

  function container:SetCenteredNameOffset(offset)
    self.centeredText:ClearAllPoints()
    self.centeredText:SetPoint("TOPLEFT", self, "TOPLEFT", 0, offset)
    self.centeredText:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, offset)
  end

  function container:SetSpecLineShown(hasSpec)
    self.fs:SetAlphaFromBoolean(hasSpec, 1, 0)
    self.centeredText:SetAlphaFromBoolean(hasSpec, 0, 1)
  end

  container:SetSpecLineShown(false)

  container.SetName = function(self)
    if not playerButton.PlayerDetails then
      return
    end

    -- Arena-prep buttons may carry a SecretDisplayName from UnitName("arenaN")
    -- when the unit identity is still secret. Pass it directly to :SetText()
    -- (InsecureSecretArguments) and bail — no realm strip / Cyrillic conversion.
    local playerDetails = playerButton.PlayerDetails
    local secretName = playerDetails.SecretDisplayName
    if playerDetails.PlayerName == playerDetails.PlayerArenaUnitID and type(secretName) ~= "nil" then
      self.fs:SetText(secretName)
      self.centeredText:SetText(secretName)
      self.fs.DisplayedName = nil
      return
    end

    local playerName = playerDetails.PlayerName
    if not playerName then
      return
    end

    -- Ambiguate is Blizzard's official realm-stripping helper.
    --   "short" → "Name"          (realm stripped)
    --   "none"  → "Name-Realm"    (realm preserved when present)
    -- pcall-guarded with a legacy strsplit fallback for older clients.
    local context = self.config.ShowRealmnames and "none" or "short"
    local ok, resolvedName
    if Ambiguate then
      ok, resolvedName = pcall(Ambiguate, playerName, context)
    end
    if not ok or type(resolvedName) ~= "string" then
      local bareName, realm = strsplit("-", playerName, 2)
      resolvedName = (realm and self.config.ShowRealmnames) and (bareName .. "-" .. realm) or bareName
    end

    if BattleGroundEnemies.db.profile.ConvertCyrillic then
      resolvedName = convertCyrillicName(resolvedName)
    end

    self.fs:SetText(resolvedName)
    self.centeredText:SetText(resolvedName)
    self.fs.DisplayedName = resolvedName
  end

  container.ApplyAllSettings = function(self)
    if not self.config then
      return
    end
    local config = self.config
    -- name
    for _, text in ipairs({ self.fs, self.centeredText }) do
      text:ApplyFontStringSettings(config.Text)
      text:SetMaxLines(1)
      text:SetWordWrap(false)
    end
    if config.Text.ClassColor and playerButton.PlayerDetails then
      local color = playerButton.PlayerDetails.PlayerClassColor
      local fontColor = config.Text.FontColor or BattleGroundEnemies.db.profile.Text.FontColor
      self:SetTextColor(color.r, color.g, color.b, fontColor[4])
    end
    self:SetName()
  end

  -- Forward FontString methods if needed elsewhere, but mostly BGE calls ApplyAllSettings
  container.SetTextColor = function(self, ...)
    self.fs:SetTextColor(...)
    self.centeredText:SetTextColor(...)
  end

  playerButton.Name = container
  return playerButton.Name
end
