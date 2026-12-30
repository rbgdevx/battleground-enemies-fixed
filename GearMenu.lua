local addonName, Data = ...
local BattleGroundEnemies = BattleGroundEnemies
local L = Data.L
local GetMatchingPlayerCountConfigs = Data.GetMatchingPlayerCountConfigs
local AceConfigRegistry = LibStub("AceConfigRegistry-3.0")

local CreateFrame = CreateFrame
local MenuResponse = _G.MenuResponse
local ipairs, pairs, tostring = ipairs, pairs, tostring
local floor, min, max = math.floor, math.min, math.max

local function setOption(group, key, value)
  group.set({ key }, value)
  AceConfigRegistry:NotifyChange(addonName)
end

local function addThemes(root, frame, config, option)
  local themes = root:CreateButton(option.name)
  themes:SetEnabled(not option.disabled())

  local function isSelected(name)
    return option.get() == name
  end

  local function selectTheme(name)
    if option.disabled() or frame.savedPlayerCountConfig ~= config then
      return
    end

    -- The test slider updates before the frame switches brackets.
    local count = frame:GetProfilePlayerCount()
    local matches = GetMatchingPlayerCountConfigs(frame.playerTypeConfig, count)
    if #matches == 1 and matches[1] == config then
      setOption(option, "Theme", name)
    end
  end

  for _, name in ipairs(option.sorting) do
    themes:CreateRadio(option.values[name], isSelected, selectTheme, name)
  end
end

local function addPlayerCount(root, option)
  root:CreateCheckbox(option.name, option.get, function()
    setOption(option, "PlayerCount", not option.get())
  end)
end

local function releaseSlider(slider)
  slider:UnregisterCallback(slider.Event.OnValueChanged, slider)
  slider:Release()
end

local function addSlider(menu, group, key, option, label)
  local function formatValue(value)
    return (label or option.name) .. "  " .. (option.step < 1 and ("%.2f"):format(value) or ("%.0f"):format(value))
  end

  local function onValueChanged(_, value)
    if not option.disabled() then
      local steps = floor((value - option.min) / option.step + 0.5)
      setOption(group, key, option.min + steps * option.step)
    end
  end

  local row = menu:CreateTemplate("MinimalSliderWithSteppersTemplate")
  row:AddInitializer(function(slider)
    -- Menu refreshes can reinitialize the same pooled slider without a reset.
    releaseSlider(slider)
    slider.Slider:SetPoint("TOPLEFT", slider, "TOPLEFT", 19, -16)
    slider.TopText:SetPoint("BOTTOM", slider.Slider, "TOP", 0, 0)
    local steps = (option.max - option.min) / option.step
    slider:Init(group.get({ key }), option.min, option.max, steps, { [slider.Label.Top] = formatValue })
    slider:SetEnabled(not option.disabled())
    slider:RegisterCallback(slider.Event.OnValueChanged, onValueChanged, slider)
    return 190, 40
  end)
  row:AddResetter(function(slider)
    releaseSlider(slider)
    slider.Slider:SetPoint("TOPLEFT", slider, "TOPLEFT", 19, 0)
    slider.TopText:SetPoint("BOTTOM", slider.Slider, "TOP", 0, -9)
  end)
end

local function addChoices(menu, group, key, option)
  local choices = menu:CreateButton(option.name)
  choices:SetEnabled(not option.disabled())

  local function isSelected(value)
    return group.get({ key }) == value
  end
  local function selectValue(value)
    if not option.disabled() then
      setOption(group, key, value)
    end
    return MenuResponse.Close
  end

  if option.values then
    for value, label in pairs(option.values) do
      choices:CreateRadio(label, isSelected, selectValue, value)
    end
  else
    for value = option.min, option.max, option.step do
      choices:CreateRadio(tostring(value), isSelected, selectValue, value)
    end
  end
end

local function addButtonSize(size, group, buttons)
  addSlider(size, group, "BarWidth", buttons.BarWidth, L.ButtonWidth)
  addSlider(size, group, "BarHeight", buttons.BarHeight, L.ButtonHeight)
end

local function addSpacing(root, group, buttons)
  local spacing = root:CreateButton(L.Spacing)
  addSlider(spacing, group, "BarVerticalSpacing", buttons.BarVerticalSpacing)
  if not buttons.BarHorizontalSpacing.hidden() then
    addSlider(spacing, group, "BarHorizontalSpacing", buttons.BarHorizontalSpacing)
  end
end

local function setupGearMenu(gear, root)
  local frame = gear:GetParent()
  if not frame:ShouldBeEnabled() then
    return
  end
  local config = frame.savedPlayerCountConfig
  local side = frame.PlayerType == "Enemies" and "EnemySettings" or "AllySettings"
  local group = BattleGroundEnemies.options.args[side].args[BattleGroundEnemies:GetPlayerCountConfigName(config)]
  local main = group.args.MainFrameSettings.args

  addPlayerCount(root, main.PlayerCount)
  if main.ThemeRow then
    addThemes(root, frame, config, main.ThemeRow.args.Theme)
  end
  local size = root:CreateButton(L.Size)
  addSlider(size, group, "Framescale", main.Framescale)
  if group.args.ButtonSettings.disabled() then
    return
  end

  local buttons = group.args.ButtonSettings.args
  addButtonSize(size, group, buttons)
  addChoices(root, group, "BarColumns", buttons.BarColumns)
  addChoices(root, group, "BarVerticalGrowdirection", buttons.BarVerticalGrowdirection)
  if not buttons.BarHorizontalGrowdirection.hidden() then
    addChoices(root, group, "BarHorizontalGrowdirection", buttons.BarHorizontalGrowdirection)
  end

  addSpacing(root, group, buttons)
end

local function updatePosition(gear, offsetX, maxColumnHeight, growDownwards)
  local frame = gear:GetParent()
  local left = frame.playerCountConfig.PlayerCount.Enabled
    and BattleGroundEnemies.db.profile.PlayerCount.Text.JustifyH == "RIGHT"
  local x = left and min(0, offsetX) or max(0, offsetX)
  -- Upward layouts can have a shorter last column than the first.
  local y = growDownwards and 0 or maxColumnHeight
  local corner = left and "LEFT" or "RIGHT"
  gear:ClearAllPoints()
  gear:SetPoint("BOTTOM" .. corner, frame, (growDownwards and "TOP" or "BOTTOM") .. corner, x, y + 2)
end

local function createGearMenu(frame)
  local gear = CreateFrame("DropdownButton", nil, frame, "UIPanelIconDropdownButtonTemplate")
  gear:Hide()
  gear.UpdatePosition = updatePosition
  gear:SetupMenu(setupGearMenu)
  -- Refresh both horizontal controls when Columns changes.
  gear:EnableRegenerateOnResponse()
  gear:RegisterEvent("PLAYER_REGEN_DISABLED")
  gear:RegisterEvent("PLAYER_REGEN_ENABLED")
  gear:SetScript("OnEvent", function(self)
    if self:IsMenuOpen() then
      self:CloseMenu()
    end
  end)
  return gear
end

BattleGroundEnemies.Allies.SettingsDropdown = createGearMenu(BattleGroundEnemies.Allies)
BattleGroundEnemies.Enemies.SettingsDropdown = createGearMenu(BattleGroundEnemies.Enemies)
