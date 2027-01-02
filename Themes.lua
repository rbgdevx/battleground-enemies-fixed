local _, Data = ...
local copySettingsWithoutOverwrite = Data.copySettingsWithoutOverwrite
local FindInTable = _G.FindInTable
local ipairs, setmetatable = ipairs, setmetatable

-- Fixed size-tab settings, shared where the prepared layouts agree.
-- Activation, range boundaries and General stay with the destination.
local shared = {
  BarColumns = 1,
  BarVerticalGrowdirection = "downwards",
  BarHorizontalSpacing = 2,
  ButtonModules = {
    CastBar = {
      Enabled = false,
      Parent = "Button",
      ActivePoints = 1,
      Points = { { Point = "RIGHT", RelativeFrame = "SpecClassPriority", RelativePoint = "LEFT", OffsetX = -20 } },
      EnableIcon = true,
      IconScale = 1,
      Scale = 1,
      Style = "Arena",
    },
    CombatIndicator = {
      Enabled = false,
      Parent = "SpecClassPriority",
      ActivePoints = 1,
      Points = {
        { Point = "RIGHT", RelativeFrame = "SpecClassPriority", RelativePoint = "LEFT", OffsetX = 0, OffsetY = 0 },
      },
      Height = 21,
      Width = 21,
    },
    DRTracking = {
      Enabled = true,
      Parent = "Button",
      ActivePoints = 1,
      Points = { { Point = "RIGHT", RelativeFrame = "SpecClassPriority", RelativePoint = "LEFT", OffsetX = 0 } },
      Container = {
        HorizontalGrowDirection = "leftwards",
        HorizontalSpacing = 2,
        IconSize = 15,
        IconsPerRow = 10,
        UseButtonHeightAsSize = true,
        VerticalGrowdirection = "downwards",
        VerticalSpacing = 1,
      },
      Cooldown = { FontOutline = "OUTLINE", FontSize = 13, ShowDRCount = true },
      IconSize = 20,
    },
    healthBar = {
      Enabled = true,
      Texture = "Solid",
      Parent = "Button",
      ActivePoints = 1,
      Points = { { Point = "TOP", RelativeFrame = "Button", RelativePoint = "TOP", OffsetX = 0, OffsetY = 0 } },
      Height = 30,
      UseButtonWidthAsWidth = true,
      UseFactionColor = false,
    },
    healthBarText = {
      Enabled = true,
      Parent = "Button",
      ActivePoints = 1,
      Points = { { Point = "RIGHT", RelativeFrame = "healthBar", RelativePoint = "RIGHT", OffsetX = -4 } },
      FontColor = { 0.4627451300621033, 0.4627451300621033, 0.4627451300621033, 1 },
      FontSize = 17,
      HealthTextType = "perc",
      Height = false,
      JustifyH = "RIGHT",
      JustifyV = "MIDDLE",
      UseButtonHeightAsHeight = true,
      UseButtonWidthAsWidth = true,
      Width = 500,
    },
    Level = {
      Enabled = false,
      Parent = "healthBar",
      ActivePoints = 1,
      Points = { { Point = "RIGHT", RelativeFrame = "healthBar", RelativePoint = "RIGHT", OffsetX = -4, OffsetY = 0 } },
      Text = { FontSize = 18, JustifyH = "CENTER", JustifyV = "MIDDLE" },
      UseButtonHeightAsHeight = true,
      UseButtonHeightAsWidth = true,
    },
    Name = {
      Enabled = true,
      Parent = "healthBar",
      ActivePoints = 1,
      Points = { { Point = "LEFT", RelativeFrame = "Role", RelativePoint = "RIGHT", OffsetX = 4, OffsetY = 0 } },
      Height = false,
      Text = {
        ClassColor = false,
        FontOutline = "",
        FontSize = 12,
        JustifyH = "LEFT",
        JustifyV = "MIDDLE",
        WordWrap = false,
      },
      UseButtonHeightAsHeight = true,
      UseButtonWidthAsWidth = true,
    },
    ObjectiveAndRespawn = {
      Enabled = false,
      Parent = "Button",
      ActivePoints = 1,
      Points = { { Point = "LEFT", RelativeFrame = "Button", RelativePoint = "RIGHT", OffsetX = 0 } },
      Cooldown = {
        EnableShadow = true,
        FontOutline = "OUTLINE",
        FontSize = 15,
        JustifyV = "MIDDLE",
        ShadowColor = { 0, 0, 0, 0.8 },
        ShadowOffsetX = 1,
        ShadowOffsetY = -1,
      },
      Text = {
        EnableShadow = true,
        FontOutline = "OUTLINE",
        FontSize = 15,
        JustifyH = "CENTER",
        JustifyV = "MIDDLE",
        ShadowColor = { 0, 0, 0, 0.8 },
        ShadowOffsetX = 1,
        ShadowOffsetY = -1,
      },
      UseButtonHeightAsHeight = true,
      UseButtonHeightAsWidth = true,
    },
    Power = {
      Enabled = false,
      Parent = "Button",
      ActivePoints = 1,
      Points = { { Point = "TOP", RelativeFrame = "healthBar", RelativePoint = "BOTTOM", OffsetX = 0, OffsetY = 0 } },
      EnableText = false,
      Height = 5,
      PowerTextType = "perc",
      Text = { FontSize = 8, JustifyH = "CENTER", JustifyV = "MIDDLE" },
      UseButtonWidthAsWidth = true,
    },
    RaidTargetIcon = {
      Enabled = true,
      Parent = "healthBar",
      ActivePoints = 1,
      Points = { { Point = "CENTER", RelativeFrame = "healthBar", RelativePoint = "CENTER" } },
      UseButtonHeightAsHeight = false,
      UseButtonHeightAsWidth = false,
    },
    Role = {
      Enabled = true,
      Parent = "healthBar",
      ActivePoints = 1,
      Points = { { Point = "LEFT", RelativeFrame = "healthBar", RelativePoint = "LEFT", OffsetY = 0 } },
      Height = 12,
      Width = 12,
    },
    SpecClassPriority = {
      Enabled = true,
      Parent = "Button",
      ActivePoints = 1,
      Points = { { Point = "RIGHT", RelativeFrame = "Button", RelativePoint = "LEFT" } },
      Cooldown = {
        DrawSwipe = true,
        EnableShadow = false,
        FontOutline = "OUTLINE",
        FontSize = 20,
        ShadowColor = { 0, 0, 0, 1 },
        ShowNumber = true,
      },
      UseButtonHeightAsHeight = true,
      UseButtonHeightAsWidth = true,
      Width = 36,
    },
    SpecName = {
      Enabled = true,
      Parent = "healthBar",
      ActivePoints = 1,
      Points = { { Point = "TOP", RelativeFrame = "Name", RelativePoint = "CENTER", OffsetX = 0, OffsetY = -5 } },
      Height = 9,
      Text = {
        FontColor = { 0.9450981020927429, 0.847058892250061, 0.1372549086809158, 1 },
        FontSize = 10,
        JustifyH = "LEFT",
        JustifyV = "MIDDLE",
        WordWrap = false,
      },
      UseButtonWidthAsWidth = true,
    },
    TargetIndicatorNumeric = {
      Enabled = false,
      Parent = "healthBar",
      ActivePoints = 1,
      Points = { { Point = "CENTER", RelativeFrame = "healthBar", RelativePoint = "CENTER", OffsetX = 0, OffsetY = 0 } },
      Text = { FontSize = 13, JustifyH = "CENTER", JustifyV = "MIDDLE" },
    },
    TargetIndicatorSymbolic = {
      Enabled = true,
      Parent = "healthBar",
      ActivePoints = 1,
      Points = { { Point = "TOP", RelativeFrame = "healthBar", RelativePoint = "TOP" } },
      IconHeight = 8,
      IconSpacing = 10,
      IconWidth = 8,
    },
    Trinket = {
      Enabled = true,
      Parent = "Button",
      ActivePoints = 1,
      Points = { { Point = "LEFT", RelativeFrame = "ObjectiveAndRespawn", RelativePoint = "RIGHT", OffsetX = 0 } },
      Cooldown = {
        DrawSwipe = true,
        EnableShadow = false,
        FontOutline = "OUTLINE",
        FontSize = 12,
        ShadowColor = { 0, 0, 0, 1 },
        ShowNumber = true,
      },
      UseButtonHeightAsHeight = true,
      UseButtonHeightAsWidth = true,
    },
  },
}

-- Sizes follow the built-in playerCountConfigs order on each side.
-- Anchor identifies the edge used for both the starting and edited X when it differs from column growth.
Data.Themes = {
  {
    name = "BGE",
    settings = {
      BarWidth = 195,
      BarHeight = 30,
      BarVerticalSpacing = 2,
      ButtonModules = {
        Power = { Enabled = true },
        RaidTargetIcon = { Points = { { OffsetX = 0 } }, Height = 25, Width = 25 },
        Role = { Points = { { OffsetX = 4 } } },
        TargetIndicatorSymbolic = { Points = { { OffsetX = 0, OffsetY = 0 } } },
      },
    },
    sizes = {
      {
        positions = {
          Enemies = {
            Position_X = 750,
            Position_Y = 600,
            Framescale = 1.2,
            PlayerCount = { Enabled = false },
            Anchor = "TOPLEFT",
          },
          Allies = { Position_X = 135, Position_Y = 600, Framescale = 1.2, PlayerCount = { Enabled = false } },
        },
        settings = {
          BarVerticalSpacing = 40,
          ButtonModules = {
            CastBar = {
              Enabled = true,
              Points = { { RelativeFrame = "Button", OffsetX = 0, OffsetY = -2 } },
              Style = "Normal",
            },
            DRTracking = {
              Points = { { OffsetX = -2 } },
              Container = { IconSize = 25, UseButtonHeightAsSize = false, VerticalSpacing = 2 },
            },
            ObjectiveAndRespawn = { Height = false },
            Trinket = { Points = { { RelativeFrame = "Button" } }, Height = false },
          },
        },
        Enemies = {
          BarHorizontalGrowdirection = "leftwards",
          ButtonModules = {
            CastBar = { Points = { { Point = "TOPRIGHT", RelativePoint = "BOTTOMRIGHT" } } },
            DRTracking = { Points = { { OffsetY = 10 } } },
          },
        },
        Allies = {
          BarHorizontalGrowdirection = "rightwards",
          ButtonModules = {
            CastBar = { Points = { { Point = "TOPLEFT", RelativePoint = "BOTTOMLEFT" } } },
            SpecClassPriority = { Points = { { Point = "LEFT", RelativePoint = "RIGHT" } }, Height = false },
            Trinket = { Points = { { Point = "RIGHT", RelativePoint = "LEFT" } } },
          },
        },
      },
      {
        positions = {
          Enemies = {
            Position_X = 780,
            Position_Y = 625,
            Framescale = 1,
            PlayerCount = { Enabled = true },
            Anchor = "TOPLEFT",
          },
          Allies = { Position_X = 165, Position_Y = 625, Framescale = 1, PlayerCount = { Enabled = true } },
        },
        settings = { ButtonModules = { ObjectiveAndRespawn = { Enabled = true } } },
        Enemies = { BarHorizontalGrowdirection = "leftwards" },
        Allies = { BarHorizontalGrowdirection = "rightwards" },
      },
      {
        positions = {
          Enemies = { Position_X = 935, Position_Y = 580, Framescale = 0.65, PlayerCount = { Enabled = true } },
          Allies = { Position_X = 70, Position_Y = 580, Framescale = 0.65, PlayerCount = { Enabled = true } },
        },
        settings = { BarColumns = 3, ButtonModules = { ObjectiveAndRespawn = { Height = false } } },
        Enemies = { BarHorizontalGrowdirection = "leftwards" },
        Allies = { BarHorizontalGrowdirection = "rightwards" },
      },
    },
  },
  {
    name = "Blitz",
    settings = {
      BarWidth = 215,
      BarHeight = 35,
      BarVerticalSpacing = 2,
      ButtonModules = {
        healthBar = { Texture = "Blizzard Raid Bar" },
        healthBarText = { Enabled = false },
        Name = {
          Points = { { Point = "CENTER", RelativeFrame = "healthBar", RelativePoint = "CENTER", OffsetX = 0 } },
          Text = { JustifyH = "CENTER" },
        },
        ObjectiveAndRespawn = { Points = { { OffsetX = 1 } }, Height = false },
        RaidTargetIcon = {
          Points = { { Point = "RIGHT", RelativePoint = "RIGHT", OffsetX = -4 } },
          Height = 25,
          Width = 25,
        },
        Role = { Enabled = false, Points = { { OffsetX = 4 } } },
        SpecClassPriority = { Points = { { OffsetX = -1 } } },
        SpecName = { Points = { { OffsetY = -6 } }, Text = { JustifyH = "CENTER" } },
        TargetIndicatorSymbolic = {
          Points = { { OffsetY = 0 } },
          Height = false,
          UseButtonHeightAsHeight = true,
          UseButtonWidthAsWidth = true,
          Width = 50,
        },
      },
    },
    sizes = {
      {
        positions = {
          Enemies = {
            Position_X = 725,
            Position_Y = 555,
            Framescale = 1.2,
            PlayerCount = { Enabled = false },
            Anchor = "TOPLEFT",
          },
          Allies = { Position_X = 125, Position_Y = 555, Framescale = 1.2, PlayerCount = { Enabled = false } },
        },
        settings = {
          BarVerticalSpacing = 40,
          ButtonModules = {
            CastBar = {
              Enabled = true,
              Points = { { RelativeFrame = "Button", OffsetX = 0, OffsetY = -2 } },
              Style = "Normal",
            },
            DRTracking = {
              Points = { { OffsetX = -2 } },
              Container = { IconSize = 22, UseButtonHeightAsSize = false },
              Cooldown = { FontSize = 12, ShowDRCount = false },
            },
            SpecClassPriority = {
              Height = 32,
              UseButtonHeightAsHeight = false,
              UseButtonHeightAsWidth = false,
              Width = 32,
            },
            TargetIndicatorSymbolic = { Points = { { OffsetX = 50 } } },
            Trinket = { Points = { { RelativeFrame = "Button" } }, Height = false },
          },
        },
        Enemies = {
          BarHorizontalGrowdirection = "leftwards",
          ButtonModules = {
            CastBar = { Points = { { Point = "TOPRIGHT", RelativePoint = "BOTTOMRIGHT" } } },
            DRTracking = { Points = { { OffsetY = 0 } } },
            SpecClassPriority = { Points = { { OffsetX = -2 } } },
            Trinket = { Points = { { OffsetX = 2 } } },
          },
        },
        Allies = {
          BarHorizontalGrowdirection = "rightwards",
          ButtonModules = {
            CastBar = { Points = { { Point = "TOPLEFT", RelativePoint = "BOTTOMLEFT" } } },
            SpecClassPriority = { Points = { { Point = "LEFT", RelativePoint = "RIGHT", OffsetX = 2 } } },
            Trinket = { Points = { { Point = "RIGHT", RelativePoint = "LEFT", OffsetX = -2 } } },
          },
        },
      },
      {
        positions = {
          Enemies = {
            Position_X = 760,
            Position_Y = 655,
            Framescale = 1,
            PlayerCount = { Enabled = true },
            Anchor = "TOPLEFT",
          },
          Allies = { Position_X = 150, Position_Y = 655, Framescale = 1, PlayerCount = { Enabled = true } },
        },
        settings = {
          ButtonModules = {
            ObjectiveAndRespawn = { Enabled = true },
            SpecClassPriority = { Height = false },
            TargetIndicatorSymbolic = { Points = { { OffsetX = 40 } } },
          },
        },
        Enemies = { BarHorizontalGrowdirection = "leftwards" },
        Allies = { BarHorizontalGrowdirection = "rightwards" },
      },
      {
        positions = {
          Enemies = { Position_X = 935, Position_Y = 580, Framescale = 0.6, PlayerCount = { Enabled = true } },
          Allies = { Position_X = 65, Position_Y = 580, Framescale = 0.6, PlayerCount = { Enabled = true } },
        },
        settings = {
          BarColumns = 3,
          ButtonModules = {
            SpecClassPriority = { Enabled = false, Height = false },
            SpecName = { Points = { { OffsetY = -4 } } },
            TargetIndicatorSymbolic = { Points = { { OffsetX = 30 } } },
          },
        },
        Enemies = { BarHorizontalGrowdirection = "leftwards" },
        Allies = { BarHorizontalGrowdirection = "rightwards" },
      },
    },
  },
  {
    name = "Blizzard",
    settings = {
      BarWidth = 144,
      BarHeight = 64,
      BarVerticalSpacing = 2,
      ButtonModules = {
        healthBarText = {
          Points = { { Point = "CENTER", RelativePoint = "CENTER", OffsetX = 0, OffsetY = -5 } },
          FontSize = 24,
          HealthTextType = "health",
          JustifyH = "CENTER",
        },
        Name = { Points = { { OffsetX = 2, OffsetY = -4 } } },
        ObjectiveAndRespawn = {
          Parent = "healthBar",
          Points = { { Point = "TOPRIGHT", RelativeFrame = "healthBar", RelativePoint = "BOTTOMRIGHT", OffsetY = 16 } },
          Height = 25,
          UseButtonHeightAsHeight = false,
          UseButtonHeightAsWidth = false,
          UseButtonWidthAsWidth = false,
          Width = 25,
        },
        Power = { Enabled = true, Height = 8 },
        RaidTargetIcon = { Height = 40, Width = 40 },
        Role = { Points = { { Point = "TOPLEFT", RelativePoint = "TOPLEFT", OffsetX = 2, OffsetY = -2 } } },
        SpecName = {
          Points = { { Point = "LEFT", RelativeFrame = "Role", RelativePoint = "RIGHT", OffsetX = 2, OffsetY = -7 } },
          Text = { FontSize = 9 },
        },
        TargetIndicatorSymbolic = {
          Points = { { Point = "TOPLEFT", RelativePoint = "TOPLEFT", OffsetX = 15 } },
          IconHeight = 10,
        },
      },
    },
    sizes = {
      {
        positions = {
          Enemies = { Position_X = 900, Position_Y = 555, Framescale = 1, PlayerCount = { Enabled = false } },
          Allies = {
            Position_X = 290,
            Position_Y = 555,
            Framescale = 1,
            PlayerCount = { Enabled = false },
            Anchor = "TOPRIGHT",
          },
        },
        settings = {
          BarVerticalSpacing = 40,
          ButtonModules = {
            CastBar = {
              Enabled = true,
              Points = { { RelativeFrame = "Button", OffsetX = 0, OffsetY = -4 } },
              Style = "Small",
            },
            DRTracking = {
              Points = { { OffsetX = -4, OffsetY = 10 } },
              Container = { HorizontalSpacing = 5, IconSize = 25, UseButtonHeightAsSize = false, VerticalSpacing = 2 },
            },
            Power = { EnableText = true },
            SpecClassPriority = { Height = 36, UseButtonHeightAsHeight = false, UseButtonHeightAsWidth = false },
            Trinket = {
              Points = { { RelativeFrame = "Button" } },
              Height = 40,
              UseButtonHeightAsHeight = false,
              UseButtonHeightAsWidth = false,
              Width = 40,
            },
          },
        },
        Enemies = {
          BarHorizontalGrowdirection = "leftwards",
          ButtonModules = {
            CastBar = { Points = { { Point = "TOPRIGHT", RelativePoint = "BOTTOMRIGHT" } } },
            SpecClassPriority = { Points = { { OffsetX = -4 } } },
            Trinket = { Points = { { Point = "TOPLEFT", RelativePoint = "TOPRIGHT", OffsetX = 4 } } },
          },
        },
        Allies = {
          BarHorizontalGrowdirection = "rightwards",
          ButtonModules = {
            CastBar = { Points = { { Point = "TOPLEFT", RelativePoint = "BOTTOMLEFT" } } },
            SpecClassPriority = { Points = { { Point = "LEFT", RelativePoint = "RIGHT", OffsetX = 4 } } },
            Trinket = { Points = { { Point = "TOPRIGHT", RelativePoint = "TOPLEFT", OffsetX = -4 } } },
          },
        },
      },
      {
        positions = {
          Enemies = { Position_X = 930, Position_Y = 650, Framescale = 1, PlayerCount = { Enabled = true } },
          Allies = { Position_X = 130, Position_Y = 650, Framescale = 1, PlayerCount = { Enabled = true } },
        },
        settings = {
          BarColumns = 2,
          ButtonModules = {
            ObjectiveAndRespawn = { Enabled = true },
            SpecClassPriority = { Enabled = false, Height = false },
          },
        },
        Enemies = { BarHorizontalGrowdirection = "leftwards" },
        Allies = { BarHorizontalGrowdirection = "rightwards" },
      },
      {
        positions = {
          Enemies = { Position_X = 935, Position_Y = 580, Framescale = 0.6, PlayerCount = { Enabled = true } },
          Allies = { Position_X = 90, Position_Y = 580, Framescale = 0.6, PlayerCount = { Enabled = true } },
        },
        settings = {
          BarColumns = 4,
          ButtonModules = {
            Name = { Points = { { OffsetX = 1 } } },
            ObjectiveAndRespawn = { Enabled = true, Points = { { OffsetY = 10 } } },
            Power = { EnableText = true },
            SpecClassPriority = { Enabled = false, Height = false },
            SpecName = { Points = { { OffsetX = 1, OffsetY = -6 } } },
          },
        },
        Enemies = { BarHorizontalGrowdirection = "leftwards" },
        Allies = { BarHorizontalGrowdirection = "rightwards" },
      },
    },
  },
  {
    name = "Compact",
    settings = {
      BarWidth = 165,
      BarHeight = 30,
      BarVerticalSpacing = 1,
      ButtonModules = {
        healthBar = { UseFactionColor = true },
        healthBarText = { FontColor = { 1, 1, 1, 1 }, UseButtonWidthAsWidth = false },
        Name = { Parent = "Button", Text = { ClassColor = true, FontOutline = "OUTLINE" } },
        ObjectiveAndRespawn = { Points = { { OffsetX = 1 } }, Height = false },
        RaidTargetIcon = {
          Points = { { Point = "RIGHT", RelativeFrame = "healthBarText", RelativePoint = "LEFT", OffsetX = 0 } },
          Height = 15,
          Width = 15,
        },
        Role = { Parent = "Button", Points = { { OffsetX = 5 } } },
        SpecName = { Enabled = false },
        TargetIndicatorSymbolic = {
          Parent = "Button",
          Points = { { OffsetX = 0, OffsetY = 0 } },
          IconHeight = 6,
          IconSpacing = 8,
          IconWidth = 6,
        },
      },
    },
    sizes = {
      {
        positions = {
          Enemies = {
            Position_X = 740,
            Position_Y = 565,
            Framescale = 1.5,
            PlayerCount = { Enabled = false },
            Anchor = "TOPLEFT",
          },
          Allies = { Position_X = 140, Position_Y = 565, Framescale = 1.5, PlayerCount = { Enabled = false } },
        },
        settings = {
          BarVerticalSpacing = 35,
          ButtonModules = {
            CastBar = {
              Enabled = true,
              Points = { { RelativeFrame = "Button", OffsetX = 0, OffsetY = -2 } },
              Style = "Small",
            },
            DRTracking = {
              Points = { { OffsetX = -2 } },
              Container = { IconSize = 16, UseButtonHeightAsSize = false },
              Cooldown = { FontSize = 10, ShowDRCount = false },
            },
            healthBarText = { Width = 40 },
            SpecClassPriority = {
              Cooldown = { FontSize = 15 },
              Height = 20,
              UseButtonHeightAsHeight = false,
              UseButtonHeightAsWidth = false,
              Width = 20,
            },
            Trinket = { Points = { { RelativeFrame = "Button" } }, Height = false },
          },
        },
        Enemies = {
          BarHorizontalGrowdirection = "leftwards",
          ButtonModules = {
            CastBar = { Points = { { Point = "TOPRIGHT", RelativePoint = "BOTTOMRIGHT" } } },
            DRTracking = { Points = { { OffsetY = 10 } } },
            SpecClassPriority = { Points = { { OffsetX = -2 } } },
            Trinket = { Points = { { OffsetX = 2 } } },
          },
        },
        Allies = {
          BarHorizontalGrowdirection = "rightwards",
          ButtonModules = {
            CastBar = { Points = { { Point = "TOPLEFT", RelativePoint = "BOTTOMLEFT" } } },
            SpecClassPriority = { Points = { { Point = "LEFT", RelativePoint = "RIGHT", OffsetX = 2 } } },
            Trinket = { Points = { { Point = "RIGHT", RelativePoint = "LEFT", OffsetX = -2 } } },
          },
        },
      },
      {
        positions = {
          Enemies = {
            Position_X = 790,
            Position_Y = 565,
            Framescale = 1.1,
            PlayerCount = { Enabled = true },
            Anchor = "TOPLEFT",
          },
          Allies = { Position_X = 180, Position_Y = 565, Framescale = 1.1, PlayerCount = { Enabled = true } },
        },
        settings = {
          ButtonModules = {
            healthBarText = { Width = 50 },
            ObjectiveAndRespawn = { Enabled = true },
            SpecClassPriority = { Enabled = false, Height = false },
          },
        },
        Enemies = { BarHorizontalGrowdirection = "leftwards" },
        Allies = { BarHorizontalGrowdirection = "rightwards" },
      },
      {
        positions = {
          Enemies = { Position_X = 935, Position_Y = 580, Framescale = 0.8, PlayerCount = { Enabled = true } },
          Allies = { Position_X = 60, Position_Y = 580, Framescale = 0.8, PlayerCount = { Enabled = true } },
        },
        settings = {
          BarColumns = 3,
          BarHorizontalSpacing = 1,
          ButtonModules = { healthBarText = { Width = 55 }, SpecClassPriority = { Enabled = false, Height = false } },
        },
        Enemies = { BarHorizontalGrowdirection = "leftwards" },
        Allies = { BarHorizontalGrowdirection = "rightwards" },
      },
    },
  },
  {
    name = "Modern",
    settings = {
      BarWidth = 200,
      BarHeight = 35,
      ButtonModules = {
        healthBarText = { Enabled = false },
        Name = { Parent = "Button" },
        ObjectiveAndRespawn = { Height = false },
        RaidTargetIcon = { Points = { { OffsetX = 0 } }, Height = 18, Width = 18 },
        Role = { Parent = "Button", Points = { { Point = "TOPLEFT", RelativePoint = "TOPLEFT", OffsetX = 5 } } },
        SpecName = { Enabled = false },
        TargetIndicatorSymbolic = { Parent = "Button", Points = { { OffsetY = 2 } } },
      },
    },
    sizes = {
      {
        positions = {
          Enemies = {
            Position_X = 750,
            Position_Y = 555,
            Framescale = 1.2,
            PlayerCount = { Enabled = false },
            Anchor = "TOPLEFT",
          },
          Allies = { Position_X = 140, Position_Y = 555, Framescale = 1.2, PlayerCount = { Enabled = false } },
        },
        settings = {
          BarVerticalSpacing = 35,
          ButtonModules = {
            CastBar = {
              Enabled = true,
              Points = { { RelativeFrame = "Button", OffsetX = 0, OffsetY = -2 } },
              Scale = 0.85,
              Style = "Normal",
            },
            DRTracking = {
              Points = { { OffsetX = -3 } },
              Container = { HorizontalSpacing = 6, IconSize = 20, UseButtonHeightAsSize = false },
              Cooldown = { FontSize = 12 },
            },
            RaidTargetIcon = { Height = 20, Width = 20 },
            Role = { Points = { { OffsetY = 4 } } },
            SpecClassPriority = {
              Height = 25,
              UseButtonHeightAsHeight = false,
              UseButtonHeightAsWidth = false,
              Width = 25,
            },
            TargetIndicatorSymbolic = { Points = { { OffsetX = 50 } } },
            Trinket = { Points = { { RelativeFrame = "Button" } }, Height = false },
          },
        },
        Enemies = {
          BarHorizontalGrowdirection = "leftwards",
          ButtonModules = {
            CastBar = { Points = { { Point = "TOPRIGHT", RelativePoint = "BOTTOMRIGHT" } } },
            DRTracking = { Points = { { OffsetY = 0 } } },
            SpecClassPriority = { Points = { { OffsetX = -1 } } },
            Trinket = { Points = { { OffsetX = 1 } } },
          },
        },
        Allies = {
          BarHorizontalGrowdirection = "rightwards",
          ButtonModules = {
            CastBar = { Points = { { Point = "TOPLEFT", RelativePoint = "BOTTOMLEFT" } } },
            DRTracking = { Points = { { OffsetY = 10 } } },
            SpecClassPriority = { Points = { { Point = "LEFT", RelativePoint = "RIGHT", OffsetX = 1 } } },
            Trinket = { Points = { { Point = "RIGHT", RelativePoint = "LEFT", OffsetX = -1 } } },
          },
        },
      },
      {
        positions = {
          Enemies = {
            Position_X = 780,
            Position_Y = 625,
            Framescale = 1,
            PlayerCount = { Enabled = true },
            Anchor = "TOPLEFT",
          },
          Allies = { Position_X = 170, Position_Y = 625, Framescale = 1, PlayerCount = { Enabled = true } },
        },
        settings = {
          BarVerticalSpacing = 8,
          ButtonModules = {
            ObjectiveAndRespawn = { Enabled = true, Points = { { OffsetX = 1 } } },
            Role = { Points = { { OffsetY = 3 } } },
            SpecClassPriority = { Enabled = false, Height = false },
            TargetIndicatorSymbolic = { Points = { { OffsetX = 35 } } },
          },
        },
        Enemies = { BarHorizontalGrowdirection = "leftwards" },
        Allies = { BarHorizontalGrowdirection = "rightwards" },
      },
      {
        positions = {
          Enemies = { Position_X = 935, Position_Y = 580, Framescale = 0.6, PlayerCount = { Enabled = true } },
          Allies = { Position_X = 85, Position_Y = 580, Framescale = 0.6, PlayerCount = { Enabled = true } },
        },
        settings = {
          BarColumns = 3,
          BarVerticalSpacing = 10,
          ButtonModules = {
            Role = { Points = { { OffsetX = 4, OffsetY = 2 } } },
            SpecClassPriority = { Enabled = false, Height = false },
            TargetIndicatorSymbolic = { Points = { { OffsetX = 25, OffsetY = 1 } } },
          },
        },
        Enemies = { BarHorizontalGrowdirection = "leftwards" },
        Allies = { BarHorizontalGrowdirection = "rightwards" },
      },
    },
  },
}

local themesByName = {}
for _, theme in ipairs(Data.Themes) do
  themesByName[theme.name] = theme
end

local function getTheme(side, config)
  if not side.CustomPlayerCountConfigsEnabled then
    return themesByName[config.Theme]
  end
end
Data.GetTheme = getTheme

local function getThemeSize(theme, side, config)
  return theme.sizes[FindInTable(side.playerCountConfigs, config)]
end

local function getThemeFrameSettings(config, name, defaults, forWrite)
  local positions = config.ThemePositions
  local saved = positions and positions[name]
  if not saved and not forWrite then
    return defaults
  end
  if saved and saved.PlayerCount then
    return saved
  end

  -- Older entries contain only X and Y. Keep them when adding the other frame settings.
  local settings = {
    Position_X = saved and saved.Position_X or defaults.Position_X,
    Position_Y = saved and saved.Position_Y or defaults.Position_Y,
    Framescale = defaults.Framescale,
    PlayerCount = { Enabled = defaults.PlayerCount.Enabled },
  }
  if forWrite then
    config.ThemePositions = positions or {}
    config.ThemePositions[name] = settings
  end
  return settings
end

function Data.GetFramePosition(frame, config, forWrite)
  local side = frame.playerTypeConfig
  local theme = getTheme(side, config)
  if not theme then
    return config
  end

  local defaults = getThemeSize(theme, side, config).positions[frame.PlayerType]
  return getThemeFrameSettings(config, theme.name, defaults, forWrite), defaults.Anchor
end

function Data.GetThemeSettings(playerType, side, config)
  local theme = getTheme(side, config)
  if not theme then
    return config
  end

  local size = getThemeSize(theme, side, config)
  local frame = getThemeFrameSettings(config, theme.name, size.positions[playerType])
  local settings = { Framescale = frame.Framescale, PlayerCount = frame.PlayerCount }
  copySettingsWithoutOverwrite(size[playerType], settings)
  copySettingsWithoutOverwrite(size.settings, settings)
  copySettingsWithoutOverwrite(theme.settings, settings)
  copySettingsWithoutOverwrite(shared, settings)

  return setmetatable(settings, { __index = config })
end
