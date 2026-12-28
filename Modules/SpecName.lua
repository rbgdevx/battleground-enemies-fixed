---@class BattleGroundEnemies
local BattleGroundEnemies = BattleGroundEnemies
---@class Data
local Data = select(2, ...)

local L = Data.L
local IsForever = Data.IsForever
local IsClassicEra = Data.IsClassicEra
local IsBurningCrusade = Data.IsBurningCrusade
local LSM = LibStub("LibSharedMedia-3.0")
local UpdateArenaOpponentSpecDisplay = UnitFrameUtil and UnitFrameUtil.UpdateArenaOpponentSpecDisplay
local GetArenaOpponentIndex = BattleGroundEnemies.GetArenaOpponentIndex
local IsRetail = WOW_PROJECT_ID == WOW_PROJECT_MAINLINE
local isMopClassic = WOW_PROJECT_ID == WOW_PROJECT_MISTS_CLASSIC
local LibSpec = (IsForever or isMopClassic) and LibStub("LibSpecialization", true)
local GetGroupDisplayInfoByTreeID = C_Traits.GetGroupDisplayInfoByTreeID
local IsInInstance = IsInInstance
local CanonicalName = BattleGroundEnemies.CanonicalName
local GetCanonicalUnitName = BattleGroundEnemies.GetCanonicalUnitName
local UnitTokenFromGUID = UnitTokenFromGUID
local GetArenaOpponentSpec = GetArenaOpponentSpec
local GetSpecializationInfoByID = GetSpecializationInfoByID
local GetSpecialization = isMopClassic and C_SpecializationInfo.GetSpecialization
local GetSpecializationInfo = isMopClassic and C_SpecializationInfo.GetSpecializationInfo
local GetPlayerSpecName = IsRetail and PlayerUtil.GetSpecName
local GetInspectSpecialization = isMopClassic and GetInspectSpecialization
  or (IsRetail and C_SpecializationInfo.GetInspectSpecialization)
local GetSpecializationNameForSpecID = GetSpecializationNameForSpecID
local CanInspect = CanInspect
local NotifyInspect = NotifyInspect
local ClearInspectPlayer = ClearInspectPlayer
local UnitGUID = UnitGUID
local UnitSex = UnitSex
local UnitSexBase = UnitSexBase
local GetTime = GetTime
local InCombatLockdown = InCombatLockdown
local issecretvalue = issecretvalue
local wipe = wipe
local After = C_Timer.After
local IsTestmodeActive = BattleGroundEnemies.IsTestmodeActive
local QueueForUpdateAfterCombat = BattleGroundEnemies.QueueForUpdateAfterCombat

if isMopClassic then
  GetPlayerSpecName = function()
    local index = GetSpecialization()
    if index then
      local _, name = GetSpecializationInfo(index)
      return name
    end
  end
end

local defaultSettings = {
  Enabled = true,
  Parent = "healthBar",
  ActivePoints = 1,
  Points = {
    {
      Point = "TOP",
      RelativeFrame = "Name",
      RelativePoint = "CENTER",
      OffsetX = 0,
      OffsetY = -5,
    },
  },
  UseButtonWidthAsWidth = true,
  Height = 9,
  Text = {
    FontSize = 9,
    JustifyH = "LEFT",
    JustifyV = "MIDDLE",
    WordWrap = false,
  },
}

local options = function(location)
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
      args = Data.AddTextSettingsWithColor(location.Text),
    },
  }
end

local specName = BattleGroundEnemies:NewButtonModule({
  moduleName = "SpecName",
  localizedModuleName = L.SpecName,
  defaultSettings = defaultSettings,
  options = options,
  enabledInThisExpansion = not IsClassicEra and (not IsForever or not not LibSpec),
  alliesOnly = IsForever,
  attachSettingsToButton = false,
  events = { "ArenaOpponentShown", "ArenaOpponentHidden" },
  flags = {
    SetZeroWidthWhenDisabled = true,
  },
})

local sharedSpecs = LibSpec and {}
local getForeverSharedSpecName

if IsForever then
  -- Client tree IDs for the nine playable classes. Use the client's names and art.
  local classTreeIDs = {
    DRUID = 1089,
    HUNTER = 1091,
    MAGE = 1112,
    PALADIN = 1100,
    PRIEST = 1114,
    ROGUE = 1111,
    SHAMAN = 1082,
    WARLOCK = 1116,
    WARRIOR = 1117,
  }
  local namesByGroupID = {}
  local specDataByClass = {}
  local function loadClassSpecData(class)
    local specs = {}
    local treeID = classTreeIDs[class]
    if treeID then
      for _, group in ipairs(GetGroupDisplayInfoByTreeID(treeID)) do
        namesByGroupID[group.groupID] = group.displayName
        specs[group.displayName] = { specIcon = group.icon }
      end
    end
    specDataByClass[class] = specs
    return specs
  end

  function specName:GetForeverSpecData(class, spec)
    if type(class) ~= "string" or issecretvalue(class) or type(spec) ~= "string" or issecretvalue(spec) then
      return
    end
    local specs = specDataByClass[class] or loadClassSpecData(class)
    return specs[spec]
  end

  getForeverSharedSpecName = function(groupID)
    if not namesByGroupID[groupID] then
      for class in pairs(classTreeIDs) do
        if not specDataByClass[class] then
          loadClassSpecData(class)
        end
        if namesByGroupID[groupID] then
          break
        end
      end
    end
    return namesByGroupID[groupID]
  end
end

function specName:GetSharedSpec(playerName, class, gender)
  local spec = sharedSpecs and sharedSpecs[playerName]
  if not spec then
    return
  end
  if IsForever then
    if self:GetForeverSpecData(class, spec) then
      return spec
    end
  else
    local specs = Data.Classes[class]
    local localizedSpec = specs and GetSpecializationNameForSpecID(spec, gender)
    if localizedSpec and specs[localizedSpec] then
      return localizedSpec
    end
  end
end

local function getRowSharedSpec(details, verifiedUnit)
  local name = details.PlayerName
  if not sharedSpecs or not sharedSpecs[name] then
    return
  end

  local gender
  if isMopClassic then
    local unit = verifiedUnit or details.unitID
    if unit and (verifiedUnit or (details.GUID and UnitGUID(unit) == details.GUID)) then
      gender = UnitSexBase(unit)
    end
  end
  return specName:GetSharedSpec(name, details.PlayerClass, gender)
end

local function refreshSpecPower(playerButton, spec)
  local power = playerButton.Power
  local class = playerButton.PlayerDetails.PlayerClass
  if not power.Enabled or issecretvalue(class) then
    return
  end

  local specs = Data.Classes[class]
  local specData = IsForever and specName:GetForeverSpecData(class, spec) or (specs and specs[spec])
  if specData then
    power:RefreshSpecPower(specData)
    if specData.roleID and power.config.OnlyShowForHealers then
      power:ApplyRoleHeight(specData.roleID)
    end
  end
end

local function refreshSpecDisplay(playerButton, spec)
  if playerButton.Role.Enabled then
    playerButton.Role:ApplyAllSettings()
  end
  if playerButton.SpecClassPriority.Enabled then
    playerButton.SpecClassPriority:UpdateSpecIcon()
  end
  refreshSpecPower(playerButton, spec)
end

local function receiveSharedSpec(specID, _, _, playerName)
  local _, instanceType = IsInInstance()
  if instanceType ~= "pvp" and not (isMopClassic and instanceType == "arena") then
    return
  end
  if type(playerName) ~= "string" or playerName == "" then
    return
  end

  local spec = specID
  if IsForever then
    spec = getForeverSharedSpecName(specID)
  end
  local name = CanonicalName(BattleGroundEnemies, playerName)
  if not spec or spec == "" or spec == sharedSpecs[name] then
    return
  end
  sharedSpecs[name] = spec

  -- The roster harvest creates verified entries, including when Allies is off.
  local db = BattleGroundEnemies.db
  local history = db and db.global and db.global.PlayerHistory and db.global.PlayerHistory[name]
  if history and type(history.guid) == "string" and not issecretvalue(history.guid) then
    local unit = UnitTokenFromGUID(history.guid)
    if not issecretvalue(unit) and GetCanonicalUnitName(BattleGroundEnemies, unit) == name then
      local gender = isMopClassic and UnitSexBase(unit) or nil
      local normalizedSpec = specName:GetSharedSpec(name, history.classToken, gender)
      if normalizedSpec then
        history.lastSpec = normalizedSpec
      end
    end
  end

  local playerButton = BattleGroundEnemies.Allies.Players[name] or BattleGroundEnemies.Enemies.Players[name]
  if playerButton then
    local currentSpec, fromLibrary = specName:GetCurrentSpec(playerButton)
    if fromLibrary and currentSpec then
      if playerButton.SpecName.Enabled then
        playerButton.SpecName:SetSpec()
      end
      refreshSpecDisplay(playerButton, currentSpec)
    end
  end
end

if LibSpec then
  LibSpec.RegisterGroup(specName, receiveSharedSpec)

  function specName:ClearSharedSpecs()
    wipe(sharedSpecs)
  end
end

-- Friendly arena inspection results belong only to this instance and roster.
local friendlySpecs = {}
local inspectQueue = {}
local pendingInspect
local nextInspectCheck = 0
local layoutRefreshQueued = false

local function isFriendlyArenaRow(playerButton)
  return (IsRetail or isMopClassic) and BattleGroundEnemies.states.real.isInArena
    and not IsTestmodeActive(BattleGroundEnemies) and not playerButton.PlayerIsEnemy
end

local function getFriendlyArenaUnit(playerButton)
  if not BattleGroundEnemies.enabled or not isFriendlyArenaRow(playerButton)
    or not playerButton.SpecName.Enabled then
    return nil
  end
  local details = playerButton.PlayerDetails
  local unit = details and details.unitID
  if not unit or (unit ~= "player" and not unit:match("^party%d+$") and not unit:match("^raid%d+$")) then
    return nil
  end
  local guid = UnitGUID(unit)
  if issecretvalue(guid) or not guid or guid ~= details.GUID then
    return nil
  end
  return unit, guid
end

local function findFriendlyArenaUnit(guid)
  for _, playerButton in ipairs(BattleGroundEnemies.Allies.PlayerList) do
    local unit, currentGUID = getFriendlyArenaUnit(playerButton)
    if currentGUID == guid then
      return unit, playerButton
    end
  end
end

local function refreshFriendlySpecNames()
  for _, playerButton in ipairs(BattleGroundEnemies.Allies.PlayerList) do
    local display = playerButton.SpecName
    if display.Enabled then
      display:SetSpec()
    end
  end
end

function specName:RefreshFriendlyLayout()
  if not BattleGroundEnemies.enabled or not BattleGroundEnemies.states.real.isInArena
    or IsTestmodeActive(BattleGroundEnemies) then
    return
  end
  if InCombatLockdown() then
    QueueForUpdateAfterCombat(BattleGroundEnemies, self, "RefreshFriendlyLayout")
    return
  end
  refreshFriendlySpecNames()
  BattleGroundEnemies.Allies:SortPlayers(true)
end

local function queueFriendlyLayoutRefresh()
  if InCombatLockdown() then
    QueueForUpdateAfterCombat(BattleGroundEnemies, specName, "RefreshFriendlyLayout")
  elseif not layoutRefreshQueued then
    layoutRefreshQueued = true
    After(0, function()
      layoutRefreshQueued = false
      specName:RefreshFriendlyLayout()
    end)
  end
end

local function resetFriendlyInspections()
  wipe(friendlySpecs)
  wipe(inspectQueue)
  pendingInspect = nil
  nextInspectCheck = 0
  specName:SetScript("OnUpdate", nil)
end

local function findNextFriendlyInspection(now)
  local candidateGUID, candidateUnit, candidateState
  local waiting = false
  for guid, state in pairs(inspectQueue) do
    local unit = findFriendlyArenaUnit(guid)
    if not unit then
      inspectQueue[guid] = nil
    elseif state.attempts < 3 then
      waiting = true
      if now >= state.nextAttempt and CanInspect(unit)
        and (not candidateState or state.attempts < candidateState.attempts) then
        candidateGUID, candidateUnit, candidateState = guid, unit, state
      end
    end
  end
  return candidateGUID, candidateUnit, candidateState, waiting
end

local function processFriendlyInspections(self)
  if not BattleGroundEnemies.enabled or not BattleGroundEnemies.states.real.isInArena
    or IsTestmodeActive(BattleGroundEnemies) then
    resetFriendlyInspections()
    return
  end
  local now = GetTime()
  if now < nextInspectCheck then
    return
  end
  nextInspectCheck = now + 1.5
  if pendingInspect and not findFriendlyArenaUnit(pendingInspect.guid) then
    inspectQueue[pendingInspect.guid] = nil
    pendingInspect = nil
  end
  if pendingInspect then
    if now - pendingInspect.started < 10 then
      return
    end
    pendingInspect = nil
  end
  if InCombatLockdown() or (InspectFrame and InspectFrame.unit)
    or (PlayerSpellsFrame and PlayerSpellsFrame:IsInspecting()) then
    return
  end
  local candidateGUID, candidateUnit, candidateState, waiting = findNextFriendlyInspection(now)
  if candidateUnit then
    candidateState.attempts = candidateState.attempts + 1
    candidateState.nextAttempt = now + 13
    pendingInspect = { guid = candidateGUID, started = now }
    NotifyInspect(candidateUnit)
  elseif not waiting then
    self:SetScript("OnUpdate", nil)
  end
end

local function getPlayerOrInspectedSpec(unit, guid)
  if unit == "player" then
    return GetPlayerSpecName()
  elseif unit then
    return friendlySpecs[guid]
  end
end

local function getScoreboardSpec(playerButton)
  local details = playerButton.PlayerDetails
  local spec = details.PlayerSpecNameScoreboard
  if type(spec) ~= "string" or (not issecretvalue(spec) and spec == "") then
    return
  end
  if not IsForever or specName:GetForeverSpecData(details.PlayerClass, spec) then
    return spec
  end
end

function specName:GetBurningCrusadeArenaSpec(playerButton)
  local arenaIndex = GetArenaOpponentIndex(playerButton)
  if arenaIndex then
    local specID, gender = GetArenaOpponentSpec(arenaIndex)
    if specID and specID > 0 then
      local _, name, _, icon, role = GetSpecializationInfoByID(specID, gender)
      return name, icon, role
    end
  end
end

-- MoP and Forever share the same live source order for text and icons.
function specName:GetCurrentSpec(playerButton)
  local details = playerButton.PlayerDetails
  if IsTestmodeActive(BattleGroundEnemies) then
    return getScoreboardSpec(playerButton)
  end

  if isMopClassic then
    local spec
    if details.unitID == "player" and not playerButton.PlayerIsEnemy then
      spec = GetPlayerSpecName()
    elseif isFriendlyArenaRow(playerButton) then
      spec = getPlayerOrInspectedSpec(getFriendlyArenaUnit(playerButton))
    else
      local arenaIndex = GetArenaOpponentIndex(playerButton)
      if arenaIndex then
        local specID, gender = GetArenaOpponentSpec(arenaIndex)
        if specID and specID > 0 then
          local _, name = GetSpecializationInfoByID(specID, gender)
          spec = name
        end
      end
    end
    if spec and spec ~= "" then
      return spec
    end
  end

  return getRowSharedSpec(details), true
end

local function setFriendlyArenaSpec(display, playerButton)
  if not isFriendlyArenaRow(playerButton) then
    return false
  end
  local unit, guid = getFriendlyArenaUnit(playerButton)
  local spec = getPlayerOrInspectedSpec(unit, guid)
  if spec and spec ~= "" then
    display:SetCurrentText(spec)
  else
    local details = playerButton.PlayerDetails
    local scoreboardSpec = IsRetail and getScoreboardSpec(playerButton)
    local hasScoreboardSpec = type(scoreboardSpec) == "string"
    if hasScoreboardSpec then
      display:SetCurrentText(scoreboardSpec)
    else
      local sharedSpec = isMopClassic and getRowSharedSpec(details, unit)
      display:SetCurrentText(sharedSpec)
    end
    if unit and unit ~= "player" and not hasScoreboardSpec then
      local state = inspectQueue[guid]
      if not state then
        state = { attempts = 0, nextAttempt = 0 }
        inspectQueue[guid] = state
      end
      if state.attempts < 3 then
        specName:SetScript("OnUpdate", processFriendlyInspections)
      end
    end
  end
  return true
end

local function receiveFriendlyInspection(guid)
  local unit, playerButton = findFriendlyArenaUnit(guid)
  local resolved = false
  if unit then
    local specID = GetInspectSpecialization(unit)
    if specID and not issecretvalue(specID) and specID > 0 then
      local name = GetSpecializationNameForSpecID(specID, UnitSex(unit))
      if name and name ~= "" then
        friendlySpecs[guid] = name
        resolved = true
      end
    end
  end
  if resolved then
    inspectQueue[guid] = nil
    playerButton.SpecName:SetSpec()
    if isMopClassic then
      refreshSpecDisplay(playerButton, friendlySpecs[guid])
    else
      refreshSpecPower(playerButton, friendlySpecs[guid])
    end
  elseif inspectQueue[guid] then
    inspectQueue[guid].nextAttempt = GetTime() + 3
  end
  if pendingInspect and pendingInspect.guid == guid then
    if not (InspectFrame and InspectFrame.unit)
      and not (PlayerSpellsFrame and PlayerSpellsFrame:IsInspecting()) then
      ClearInspectPlayer()
    end
    pendingInspect = nil
  end
end

local function pruneFriendlyInspections()
  for guid in pairs(friendlySpecs) do
    if not findFriendlyArenaUnit(guid) then
      friendlySpecs[guid] = nil
    end
  end
  for guid in pairs(inspectQueue) do
    if not findFriendlyArenaUnit(guid) then
      inspectQueue[guid] = nil
    end
  end
end

if IsRetail or isMopClassic then
  specName:RegisterEvent("INSPECT_READY")
  specName:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED")
  specName:RegisterEvent("PLAYER_ENTERING_WORLD")
  specName:RegisterEvent("GROUP_ROSTER_UPDATE")
  specName:SetScript("OnEvent", function(_, event, unitOrGUID)
    if event == "PLAYER_ENTERING_WORLD" then
      resetFriendlyInspections()
      if BattleGroundEnemies.states.real.isInArena then
        refreshFriendlySpecNames()
      end
    elseif not BattleGroundEnemies.enabled or not BattleGroundEnemies.states.real.isInArena
      or IsTestmodeActive(BattleGroundEnemies) then
      return
    elseif event == "GROUP_ROSTER_UPDATE" then
      pruneFriendlyInspections()
      refreshFriendlySpecNames()
    elseif event == "INSPECT_READY" then
      receiveFriendlyInspection(unitOrGUID)
    else
      local guid = UnitGUID(unitOrGUID)
      if not issecretvalue(guid) and guid then
        friendlySpecs[guid] = nil
        inspectQueue[guid] = nil
        refreshFriendlySpecNames()
      end
    end
  end)
end

-- Extra button height to reserve for the spec-name line when the module is
-- enabled, so the spec name has dedicated vertical room without forcing every
-- user to raise their BarHeight. Real spec names are SecretInActivePvPMatch, so
-- their own fontstring's height can't be measured without tainting. Instead we
-- measure a HIDDEN, NON-SECRET sample ("Ag", spanning a full ascender+descender)
-- set to the SAME font / size / outline the module renders with — a single
-- line's height is glyph-independent, so the sample equals the real spec's line
-- height. Returns 0 when the module is disabled. Deterministic for a given
-- config, so the button layout (row spacing) and ApplyButtonSettings (button
-- height) both call it and stay in lockstep — otherwise taller buttons overlap.
local measureFontString
function BattleGroundEnemies:GetSpecNameReservedHeight(playerCountConfig, playerType, playerButton)
  if IsBurningCrusade and (not self.states.real.isInArena or playerType == self.consts.PlayerTypes.Allies) then
    return 0
  end
  if not playerCountConfig then
    return 0
  end
  local moduleConfig = playerCountConfig.ButtonModules and playerCountConfig.ButtonModules.SpecName
  if not (moduleConfig and moduleConfig.Enabled) then
    return 0
  end
  if not self:IsModuleEnabledOnThisExpansion("SpecName", playerType) then
    return 0
  end
  if playerButton and isFriendlyArenaRow(playerButton) and not playerButton.SpecName.hasSpecNameLine then
    return 0
  end

  local textConfig = moduleConfig.Text or {}
  local globalText = (self.db and self.db.profile and self.db.profile.Text) or {}
  local fontPath = LSM:Fetch("font", textConfig.Font or globalText.Font)
  local fontSize = textConfig.FontSize or globalText.FontSize or 9
  local outline = textConfig.FontOutline
  if outline == nil then
    outline = globalText.FontOutline
  end

  if not fontPath then
    return fontSize -- LSM miss: point size is a reasonable height estimate
  end

  if not measureFontString then
    measureFontString = UIParent:CreateFontString(nil, "OVERLAY")
    measureFontString:Hide()
  end
  measureFontString:SetFont(fontPath, fontSize, outline)
  measureFontString:SetText("Ag")
  local height = measureFontString:GetStringHeight()
  if not height or height <= 0 then
    return fontSize
  end
  return height
end

-- Vertical nudge (offsetY units, positive = up) to add to the Name module's
-- anchor so the Name + Spec Name PAIR stays centered on whatever Name lines up
-- with (e.g. the Role icon) once Spec Name is tucked underneath it.
--
-- Geometry: Name sits at its anchor line; Spec Name's center drops below Name's
-- center by (reservedHeight - specOffsetY) — reservedHeight is how far Spec Name
-- extends down, specOffsetY (negative = down) is the gap the user set. The pair's
-- midpoint is therefore half that drop below the line, so shifting Name UP by half
-- the drop puts the midpoint back on the line: reservedHeight/4 - specOffsetY/2.
-- Returns 0 when Spec Name is disabled, so Name is left exactly as configured.
function BattleGroundEnemies:GetNameSpecNameYAdjust(playerCountConfig, playerButton)
  local reserved = self:GetSpecNameReservedHeight(playerCountConfig, playerButton.PlayerType, playerButton)
  if reserved == 0 then
    return 0
  end
  local specConfig = playerCountConfig and playerCountConfig.ButtonModules and playerCountConfig.ButtonModules.SpecName
  local points = specConfig and specConfig.Points
  local specOffsetY = (points and points[1] and points[1].OffsetY) or 0
  -- -1 empirical correction: the "Ag" sample includes descender space most spec
  -- names lack, so the geometric calc lands the pair slightly high; nudge it down.
  return reserved / 4 - specOffsetY / 2 - 1
end

function specName:AttachToPlayerButton(playerButton)
  local container = CreateFrame("Frame", nil, playerButton)
  container.fs = BattleGroundEnemies.MyCreateFontString(container)
  container.fs:SetAllPoints()

  if IsRetail and playerButton.PlayerIsEnemy and UpdateArenaOpponentSpecDisplay then
    container.specNameText = BattleGroundEnemies.MyCreateFontString(container)
    container.specNameText:SetAllPoints()
  end

  function container:SetCurrentText(spec)
    if type(spec) ~= "string" then
      spec = ""
    end
    local hasSpec = issecretvalue(spec) or spec ~= ""
    if isFriendlyArenaRow(playerButton) and self.hasSpecNameLine ~= hasSpec then
      if InCombatLockdown() then
        queueFriendlyLayoutRefresh()
        if hasSpec then
          return
        end
      else
        self.hasSpecNameLine = hasSpec
        queueFriendlyLayoutRefresh()
      end
    end
    self.fs:SetText(spec)
    if self.specNameText then
      local index = GetArenaOpponentIndex(playerButton)
      local hasArenaSpec = false
      if index then
        hasArenaSpec = UpdateArenaOpponentSpecDisplay(self, index)
      else
        self.specNameText:SetText("")
      end
      self.fs:SetAlphaFromBoolean(hasArenaSpec, 0, 1)
      hasSpec = hasSpec or hasArenaSpec
    end
    playerButton.Name:SetSpecLineShown(hasSpec)
  end

  container.SetSpec = function(self)
    local details = playerButton.PlayerDetails
    if not details then
      return
    end

    if IsRetail and details.unitID == "player" and not IsTestmodeActive(BattleGroundEnemies) then
      local name = GetPlayerSpecName()
      if name and name ~= "" then
        self:SetCurrentText(name)
        return
      end
    end
    if setFriendlyArenaSpec(self, playerButton) then
      return
    end

    if IsBurningCrusade then
      self:SetCurrentText(specName:GetBurningCrusadeArenaSpec(playerButton))
      return
    end

    if isMopClassic or IsForever then
      local spec = specName:GetCurrentSpec(playerButton)
      if IsForever and details.unitID == "player" and not IsTestmodeActive(BattleGroundEnemies) and not spec then
        local groupID = LibSpec.MySpecialization()
        if groupID then
          spec = getForeverSharedSpecName(groupID)
        end
      end
      self:SetCurrentText(spec)
      return
    end

    -- Display only the live scoreboard field. PlayerSpecName can contain a historical spec.
    self:SetCurrentText(details.PlayerSpecNameScoreboard)
  end

  container.ArenaOpponentShown = container.SetSpec
  container.ArenaOpponentHidden = container.SetSpec

  container.ApplyAllSettings = function(self)
    if not self.config then
      return
    end
    self.fs:ApplyFontStringSettings(self.config.Text)
    if self.specNameText then
      self.specNameText:ApplyFontStringSettings(self.config.Text)
    end
    self:SetSpec()
  end

  container.SetTextColor = function(self, ...)
    self.fs:SetTextColor(...)
    if self.specNameText then
      self.specNameText:SetTextColor(...)
    end
  end

  playerButton.SpecName = container
  return playerButton.SpecName
end
