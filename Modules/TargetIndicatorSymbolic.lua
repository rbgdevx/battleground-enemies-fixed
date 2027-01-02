---@class Data
local Data = select(2, ...)
---@class BattleGroundEnemies
local BattleGroundEnemies = BattleGroundEnemies
local L = Data.L

local CreateFrame = CreateFrame
local horizontalDirections = Mixin({ center = L.CENTER }, Data.HorizontalDirections)

local defaultSettings = {
  Enabled = true,
  Parent = "healthBar",
  IconWidth = 8,
  IconHeight = 10,
  IconSpacing = 10,
  HorizontalGrowDirection = "center",
  ActivePoints = 1,
  Points = {
    {
      Point = "TOP",
      RelativeFrame = "healthBar",
      RelativePoint = "TOP",
      OffsetX = 0,
    },
  },
}

local options = function(location)
  return {
    IconWidth = {
      type = "range",
      name = L.Width,
      min = 1,
      max = 20,
      step = 1,
      width = "normal",
      order = 1,
    },
    IconHeight = {
      type = "range",
      name = L.Height,
      min = 1,
      max = 20,
      step = 1,
      width = "normal",
      order = 2,
    },
    IconSpacing = {
      type = "range",
      name = L.HorizontalSpacing,
      min = 1,
      max = 20,
      step = 1,
      width = "normal",
      order = 3,
    },
    HorizontalGrowDirection = {
      type = "select",
      name = L.HorizontalGrowdirection,
      values = horizontalDirections,
      order = 4,
    },
  }
end

local symbolicTargetIndicator = BattleGroundEnemies:NewButtonModule({
  moduleName = "TargetIndicatorSymbolic",
  localizedModuleName = L.TargetIndicatorSymbolic,
  flags = { HasDynamicWidth = true },
  defaultSettings = defaultSettings,
  options = options,
  events = {
    "UpdateTargetIndicators",
    "OnTestmodeEnabled",
    "OnTestmodeDisabled",
    "OnTestmodeTick",
  },
  enabledInThisExpansion = true,
  attachSettingsToButton = true,
})

function symbolicTargetIndicator:AttachToPlayerButton(playerButton)
  playerButton.TargetIndicatorSymbolic =
    CreateFrame("frame", nil, playerButton, BackdropTemplateMixin and "BackdropTemplate")
  playerButton.TargetIndicatorSymbolic:SetFrameStrata("TOOLTIP")
  playerButton.TargetIndicatorSymbolic:SetSize(0.01, 20)
  playerButton.TargetIndicatorSymbolic.Symbols = {}
  playerButton.TargetIndicatorSymbolic.visibleCount = 0

  playerButton.TargetIndicatorSymbolic.SetSizeAndPosition = function(self, count)
    local config = self.config
    if not (config and config.IconWidth and config.IconHeight) then
      return
    end
    if count == 0 then
      self:SetWidth(0.01)
      return
    end

    -- IconSpacing is the distance between neighboring square centers.
    self:SetWidth(config.IconWidth + (count - 1) * config.IconSpacing)
    for index = 1, count do
      local column
      if config.HorizontalGrowDirection == "leftwards" then
        column = count - index
      elseif config.HorizontalGrowDirection == "rightwards" then
        column = index - 1
      else
        column = math.floor(count / 2) + math.floor(index / 2) * (index % 2 == 0 and -1 or 1)
      end

      local symbol = self.Symbols[index]
      symbol:SetSize(config.IconWidth, config.IconHeight)
      symbol:SetPoint("TOPLEFT", column * config.IconSpacing, 0)
    end
  end

  -- Render exactly #colorList class-colored symbols (creating/reusing frames),
  -- then hide any extras. Shared by the live UpdateTargetIndicators path and the
  -- test-mode simulation so both look identical.
  playerButton.TargetIndicatorSymbolic.RenderSymbols = function(self, colorList)
    local i = 1
    for _, classColor in ipairs(colorList) do
      local indicator = self.Symbols[i]
      if not indicator then
        indicator =
          CreateFrame("frame", nil, playerButton.TargetIndicatorSymbolic, BackdropTemplateMixin and "BackdropTemplate")
        indicator:SetBackdrop({
          bgFile = "Interface/Buttons/WHITE8X8", --drawlayer "BACKGROUND"
          edgeFile = "Interface/Buttons/WHITE8X8", --drawlayer "BORDER"
          edgeSize = 1,
        })
        indicator:SetBackdropBorderColor(0, 0, 0, 1)
        indicator:SetFrameStrata("TOOLTIP")
        self.Symbols[i] = indicator
      end
      indicator:SetBackdropColor(classColor.r, classColor.g, classColor.b)
      indicator:Show()

      i = i + 1
    end

    local count = i - 1
    if count ~= self.visibleCount then
      self:SetSizeAndPosition(count)
      for index = i, self.visibleCount do
        self.Symbols[index]:Hide()
      end
      self.visibleCount = count
    end
  end

  function playerButton.TargetIndicatorSymbolic:UpdateTargetIndicators()
    -- Test mode drives rendering via OnTestmodeTick (fake players have no real
    -- TargetedByEnemy entries); don't let a live update blank the simulation.
    if BattleGroundEnemies:IsTestmodeActive() then
      return
    end

    -- Render-time validation: prune stale entries where the source button's
    -- .Target no longer points back to us (phantom indicators from token
    -- oscillation leaving orphaned TargetedByEnemy entries), and collect the
    -- class color of each surviving targeter in the same pass.
    local stale
    local colorList = {}
    for sourceButton in pairs(playerButton.UnitIDs.TargetedByEnemy) do
      if sourceButton.Target ~= playerButton then
        stale = stale or {}
        stale[#stale + 1] = sourceButton
      else
        colorList[#colorList + 1] = sourceButton.PlayerDetails.PlayerClassColor
      end
    end
    if stale then
      for _, key in ipairs(stale) do
        playerButton.UnitIDs.TargetedByEnemy[key] = nil
      end
    end

    self:RenderSymbols(colorList)
  end

  -- Test mode: simulate a random number of enemies targeting this player, each
  -- a random class color, so the symbolic indicator is visible/tunable outside a
  -- live BG. Mirrors how the other button modules preview themselves.
  function playerButton.TargetIndicatorSymbolic:OnTestmodeEnabled()
    self.testmodeEnabled = true
  end

  function playerButton.TargetIndicatorSymbolic:OnTestmodeDisabled()
    self.testmodeEnabled = false
    self:RenderSymbols({})
  end

  function playerButton.TargetIndicatorSymbolic:OnTestmodeTick()
    local classColors = CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS
    local colorList = {}
    for i = 1, math.random(0, 4) do
      local classToken = CLASS_SORT_ORDER[math.random(1, #CLASS_SORT_ORDER)]
      colorList[i] = classColors[classToken]
    end
    self:RenderSymbols(colorList)
  end

  playerButton.TargetIndicatorSymbolic.ApplyAllSettings = function(self)
    self:SetSizeAndPosition(self.visibleCount)
  end
  return playerButton.TargetIndicatorSymbolic
end
