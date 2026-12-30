#Requires AutoHotkey v2.0
#SingleInstance Force
;@Ahk2Exe-SetName Bee Swarm Farm
;@Ahk2Exe-SetDescription Bee Swarm Farm
;@Ahk2Exe-SetVersion 5.2.1
; Bee Swarm Farm: a field macro for Bee Swarm Simulator (AutoHotkey v2, Windows).
; It only presses keys and clicks. It never touches Roblox's files or memory.
; Settings and routes are kept in %AppData%\BeeSwarmFarm
;
; The automatic cannon and walking paths, and the hive and cannon checks, are adapted from Natro Macro,
; Copyright (c) Natro Team, https://github.com/NatroTeam/NatroMacro (paths by zaappiix, noobyguy, dully176 and others).
; Changed here: camera turns became diagonal walking, and the checks were rewritten without Gdip.
; Because of that, this whole program is free software under the GNU General Public License v3 or later:
; you may share and change it under the same licence. It comes with no warranty. https://www.gnu.org/licenses/gpl-3.0.html

; ---------- constants ----------
VERSION := "5.2.1"
; Where new versions are looked for. Empty means it only notices when this file itself has been replaced
UPDATEFROM := "https://raw.githubusercontent.com/quallly/bee-swarm-farm/main"
APPDIR := A_AppData "\BeeSwarmFarm"
DirCreate APPDIR "\routes"
INI := APPDIR "\settings.ini"
ROBLOX := "ahk_exe RobloxPlayerBeta.exe"
KEYS := Map("w", "sc011", "a", "sc01E", "s", "sc01F", "d", "sc020", "space", "sc039", "e", "sc012")
PATTERNS := ["Zigzag", "Up and down", "Big square", "Four squares", "Figure 8", "Diamond", "Star", "Stand still", "Collect tokens"]
SLOTMODES := ["Off", "Every X minutes", "On reaching a field"]
CLICKMODES := ["Hold click", "Click fast", "Don't click"]

FIELDNAMES := ["Sunflower", "Dandelion", "Mushroom", "Blue Flower", "Clover", "Strawberry", "Spider", "Bamboo"
    , "Pineapple Patch", "Stump", "Cactus", "Pumpkin Patch", "Pine Tree Forest", "Rose", "Mountain Top", "Coconut", "Pepper Patch"]
; name, minutes between visits
JOBDEFS := [["Wealth Clock", 60], ["Honey Dispenser", 60], ["Treat Dispenser", 60], ["Blueberry Dispenser", 240]
    , ["Strawberry Dispenser", 240], ["Coconut Dispenser", 240], ["Royal Jelly Dispenser", 1320], ["Glue Dispenser", 1320]
    , ["Free Ant Pass", 120], ["Red Field Booster", 45], ["Blue Field Booster", 45], ["Mountain Top Booster", 45]
    , ["Beesmas stop 1", 60], ["Beesmas stop 2", 60], ["Beesmas stop 3", 60], ["Custom stop", 60]]

; Route builder steps: name, kind, keys. "hold" lasts for the seconds you set, "tap" is instant
ACTIONS := [["Walk forward", "hold", "w"], ["Walk back", "hold", "s"], ["Walk left", "hold", "a"], ["Walk right", "hold", "d"]
    , ["Walk forward + left", "hold", "wa"], ["Walk forward + right", "hold", "wd"]
    , ["Walk back + left", "hold", "sa"], ["Walk back + right", "hold", "sd"]
    , ["Walk forward and jump", "jump", "w"], ["Walk left and jump", "jump", "a"], ["Walk right and jump", "jump", "d"]
    , ["Jump", "tap", "space"], ["Press E (cannon, dispenser)", "tap", "e"], ["Open glider (jump twice)", "glide", ""]
    , ["Wait", "wait", ""]]
; What a new route starts with. Nothing is ticked: {action number, seconds}
STARTER := [[1, 2], [3, 2], [4, 2], [9, 1], [13, 0], [15, 1], [14, 0], [1, 2], [3, 1], [4, 1], [15, 2], [13, 0]]

; ---------- automatic routes (adapted from Natro Macro, GPLv3) ----------
; R = walk from hive to the ramp, C = find the cannon, +x / -x = hold / let go of a key, =n = wait n ms
; Tn = keep going for n tiles, Wn:keys = walk n tiles, g = open glider, j = close glider
AUTOPATHS := Map(
    "Sunflower", "R W9:s W6.75:sd W29:s",
    "Dandelion", "R W39:sa W14:a",
    "Mushroom", "R W36:sa W31.5:s",
    "Blue Flower", "R C +e =100 -e +a =675 g =2000 -a =1250 j =1000",
    "Clover", "R C +e +w +a =100 -e =1100 g -w -a =3767 j =1500",
    "Strawberry", "R C +e =100 -e +d +s =700 g =1700 -d -s j =2000",
    "Spider", "R C +e +s =100 -e =1075 g -s =300 j =2000",
    "Bamboo", "R C +e =100 -e +a =1250 g =1000 -a =1200 j =2000",
    "Pineapple Patch", "R C +e =100 -e +a =1850 g =2750 -a +s =1150 -s j =2000",
    "Stump", "R C +e =100 -e +a =1850 g =2750 +s =900 -s =1650 -a j =1000",
    "Cactus", "R C +e +s +d =100 -e =967 g -s -d =2600 j =1500",
    "Pumpkin Patch", "R C +e =100 -e +d +s =950 g =2700 -d =500 -s =600 j =1500",
    "Pine Tree Forest", "R C +e =100 -e +d +s =925 g =4500 -s =500 -d j =2000",
    "Rose", "R C +e +d =100 -e =580 g -d =3050 j =2000",
    "Mountain Top", "R C +e =100 -e =2800 W6:w W1:d",
    "Coconut", COCO := "R +space +d =100 -space T2 +w T1.8 -w T30 -d +space =300 -space W4:d W5:w W3:d +space =300 -space"
        . " W6:w W2:aw W8:w +w +d T11 +space -d =200 -space =1100 +space =200 -space T18 -w W13.5:a",
    "Pepper Patch", StrReplace(COCO, " -w W13.5:a") " +space =200 -space T20 +d T9 +space =300 -space T1 -w T33 +space =300 -space T4 -d W9:d W1.5:s")
; Size of each field in flowers: side to side, then up and down, as seen from the hive.
; Sizes are from the Bee Swarm Simulator Wiki, and which way round they sit is from Natro Macro
FIELDSIZE := Map("Sunflower", [20, 33], "Dandelion", [36, 18], "Mushroom", [32, 23], "Blue Flower", [43, 17], "Clover", [26, 29]
    , "Strawberry", [22, 26], "Spider", [26, 26], "Bamboo", [39, 18], "Pineapple Patch", [33, 23], "Stump", [24, 24]
    , "Cactus", [33, 18], "Pumpkin Patch", [33, 17], "Pine Tree Forest", [23, 31], "Rose", [31, 20], "Mountain Top", [24, 28]
    , "Coconut", [30, 21], "Pepper Patch", [21, 27])
; Colours of the hive platform (day, night, gifted and so on)
HIVECOLOURS := [0xd28f0c, 0xc08200, 0x916507, 0x845c00, 0xb97e03, 0xaa7400, 0xffb325, 0x694a00, 0xe39d1f, 0xa28645]
; Shapes and colours for reading speed boosts off the screen (from Natro Macro, GPLv3)
; Numbers on the buff icons, 12 x 14. # = white, . = black outline, space = could be anything
DIGITS := Map(1, [".........   ", ".......##   ", "......###   ", "...... ##   ", ".##....##   ", " # ....##   ", "# .....##   ", "#......##   ", "#......##   ", "# .....##   ", " # .  .##   ", ".##....##   ", ". ##...##   ", "..... ...   "]
    , 2, ["  .  ##  .  ", " . ###### . ", "  ## .. # . ", " .  . ..##. ", "     .. # . ", "    .  ##.  ", "   . ## ..  ", "  . ## ..   ", " . ##..     ", " . # ...... ", "..########. ", "  ########. ", "........... ", "            "]
    , 3, ["  ....      ", " .  #  .    ", "  ##### .   ", "   ...##.   ", " .....##.   ", " ... ## .   ", " ... ## .   ", " ..... #    ", " ..... #    ", ".  ... #    ", " ##...##    ", ". ##### .   ", " . ### .    ", "  ....      "]
    , 4, ["      ....  ", "     . ##.  ", "    . ###.  ", "   ..####.  ", "  .. # ##.  ", "  . # .##.  ", " . ##..##.  ", "  ##...# .  ", ". ##   ## . ", "  ########  ", ".......# .. ", ".     .##.  ", "      .##.  ", ".     ....  "]
    , 5, [" .........  ", " .#######.  ", " .#######.  ", " .# ......  ", " .## ## . ##", " .###### . #", " . # ..##  #", "      . #  #", "   ## . #  #", "      . #  #", " . ... ##. #", ". ######   #", "   ### .  ##", ". ....   ###"]
    , 6, [" ###    ####", " ## .   ####", " # . ## ####", "  . #   ####", "   ##. #####", " . # ..  ###", " .#####   ##", ". ###### . #", ". # ... #  #", "  # . . #  #", "  # ... #  #", ".. ######  #", "    ###   ##", " #  ...  ###"]
    , 7, [" ......... #", "  #######  #", "  #######  #", " ......##  #", "  ###. # . #", "   # .##. ##", "   #  # .###", "   #. #  ###", "  # .##. ###", "###  # .####", " ##  #  ####", " ##. #  ####", " ## ##  ####", " ## . .#####"]
    , 8, ["... ....    ", ".... ##  .  ", "... #####   ", ".  # .. # . ", ".  # .. # . ", "... ##### . ", "...###### . ", ".. # .. ##. ", ".. #.... #  ", ".. #.... #  ", ".  # .. ##. ", "... ##### . ", ".... ##  .  ", ".  .....    "]
    , 9, ["    ...     ", "  . ### .   ", " . ##### .  ", "  # ... #   ", "  # . . #   ", "  # ... #   ", " . ######   ", "  . #####.  ", "    .. # .  ", "     .##    ", "    . # .   ", "     # .    ", "      .     ", "            "]
    , 0, [" ...........", "#     ......", " ##  ....  .", " #   ### ...", ". . ##### ..", ".. # ...##..", ".. # ... # .", "..##.... # .", "..##.....# .", "..##.....# .", "..##.... # .", "..##.... # .", ".  ##.. ##..", ". .###### .."])
BOOSTS := [["plus", 0, [0xEDDB4C, 0xEDDB4C, 0xEDDB4C, 0xEDDB4C, 0xEDDB4C, 0xEDDB4C, 0xEDDB4C, 0xEDDB4C, 0xEDDB4C, 0xEDDB4C, 0xEDDB4C, 0xEDDB4C, 0xEDDB4C, 0xEDDB4C, 0xEDDB4C, 0xEDDB4C, 0xEDDB4C, 0xEDDB4C, 0xEDDB4C, 0xEDDB4C]]
    , ["oil", 4, [0xFEC650, 0xFEC650, 0xFCC44F, 0xD6A745, 0xAD893D, 0x836B38, 0x735F35, 0x60543B, 0x4D4639, 0x4A4439, 0x4A4439, 0x4A4439, 0x574D3A, 0x705E38, 0x796436, 0x9E7E3B, 0xC69B42, 0xECB84B, 0xFEC650, 0xFEC650]]
    , ["smoothie", 4, [0xFEC650, 0xFAC34F, 0xE8B54A, 0xA4833C, 0x796337, 0x63563B, 0x4A4539, 0x4A4439, 0x4A4439, 0x4A4439, 0x4A4439, 0x4A4439, 0x4A4439, 0x4A4439, 0x4A4439, 0x584E3A, 0x6F5E38, 0x756035, 0x766135, 0x8D7239, 0xB08B3D, 0xCFA244, 0xF4BE4D, 0xFEC650]]
    , ["bear", 8, [0xA17D55, 0xA17D55, 0xD0BCA4, 0xB3A596, 0x524C48, 0x302E2D, 0x302E2D, 0x524C48, 0xB3A596, 0xD0BCA4, 0xA17D55, 0xA17D55]]
    , ["bear", 8, [0x656C73, 0x666D73, 0x797A75, 0xD0B982, 0xB9A171, 0x534C3F, 0x302E2D, 0x302E2D, 0x534C3F, 0xB9A171, 0xD0B982, 0x797A75, 0x666D73, 0x656C73]]
    , ["bear", 8, [0xC0BDB6, 0xBFBCB5, 0xCFCDC5, 0xE0DDD7, 0xEAE8E5, 0xBDBBB9, 0x555351, 0x302E2D, 0x302E2D, 0x555351, 0xBDBBB9, 0xEAE8E5, 0xE0DDD7, 0xCFCDC5, 0xBFBCB5, 0xC0BDB6]]
    , ["bear", 8, [0xDCDCDB, 0xDCDCDB, 0xD8D9D9, 0xB4BCC6, 0x8E959C, 0x49494A, 0x302E2D, 0x302E2D, 0x49494A, 0x8E959C, 0xB4BCC6, 0xD8D9D9, 0xDCDCDB, 0xDCDCDB]]
    , ["bear", 8, [0xA2B1DF, 0xA1B2DF, 0x9CB4DB, 0x98A6B1, 0x83ACA5, 0x45C89E, 0x31CF9B, 0x31CF9B, 0x45C89E, 0x83ACA5, 0x98A6B1, 0x9CB4DB, 0xA1B2DF, 0xA2B1DF]]
    , ["bear", 8, [0xB38D4C, 0xB48E4C, 0xBC9755, 0xDEBE7C, 0xB9A171, 0x534C3F, 0x302E2D, 0x302E2D, 0x534C3F, 0xB9A171, 0xDEBE7C, 0xBC9755, 0xB48E4C, 0xB38D4C]]
    , ["bear", 8, [0xBDAF6D, 0xBDAF6D, 0xBEB06E, 0xD1C384, 0xE6D99E, 0xDED096, 0x7C6F46, 0x43371B, 0x413519, 0x534627, 0xAFA06E, 0xE4D79D, 0xD0C383, 0xBEB06E, 0xBDAF6D, 0xBDAF6D]]]
; The word "died" in the message at the bottom right. 0 = blue background, F = white letters
DIEDWORD := ["00000069009B0000000000000006900000"
    , "000002FA009C000000000000002FA03FA0"
    , "000002FA0000000000000000002FA03FA0"
    , "007DEAFA00450008EE900007DEAFA03FA0"
    , "06FFFFFA00DF008FFFF8006FFFFFA03FA0"
    , "0DF518FA00DF01EE32DE00DF518FA02F90"
    , "1FC002FA00DF03F9007F31FC002FA01F80"
    , "2FA002FA00DF05FFFFFF52FA002FA00F70"
    , "1FC002FA00DF04FFFFFF61FC002FA00E60"
    , "0DF418FA00DF01FB12A600DF418FA00620"
    , "08FFFFFA00DF009FFFFB008FFFFFA01D70"
    , "008EEAA700DF0009EEA10008EEAA701D70"
    , "0000000000000000000000000000000000"]
MAXSTAY := 20      ; minutes
; Walking home from anywhere in a field to the ramp by the hives (from Natro Macro, GPLv3)
HOMEPATHS := Map(
    "Sunflower", "W13.5:d W45:w W2.25:s W25:wa W13.5:w W1.5:s W10:d W2.7:s",
    "Dandelion", "W13.5:w W42:d W28:w W1.5:s W35:d W2.7:s",
    "Mushroom", "W13.5:s W27:d W11.5:a W72:w W1.5:s W35:d W2.7:s",
    "Blue Flower", "W18:w W8:s W65:a W10:w W4:d W3:s =200 +e =50 -e =1500 W5:d W2:a W5:sa W22:a W3:d W8:s W10:a W10:d W5:w"
        . " W4:s",
    "Clover", "W18:w W36:d W4.5:s W50.5:d W36:w W1.5:s W35:d W2.7:s",
    "Strawberry", "W12:s W15:sa W18:a W15:w W6:a W95:w W1.5:s W35:d W2.7:s",
    "Spider", "W22.5:s W27:d W64:w W5.5:wd W36:w W1.5:s W35:d W2.7:s",
    "Bamboo", "W15:s W25:a W7:w W5:d W15:w W3:a W17:w W8:s W8:w W45:a W10:w W4:d W3:s =200 +e =50 -e =1500 W5:d W2:a"
        . " W5:sa W22:a W3:d W8:s W10:a W10:d W5:w W4:s",
    "Pineapple Patch", "W18:s W31.5:a W4:d W10:w W4:a W60:w W5.5:s W10:d W12:w W8:d +d +space =200 -space -d W30:d W3:a W30:w"
        . " W4.5:s W40.5:d W40.5:w W34.5:d W27:w W1.5:s W35:d W2.7:s",
    "Stump", "W40.5:w W22.5:d W22.5:s W13:d W40.5:w W5.5:s W10:d W12:w W8:d +d +space =200 -space -d W30:d W3:a W30:w"
        . " W4.5:s W40.5:d W40.5:w W34.5:d W27:w W1.5:s W35:d W2.7:s",
    "Cactus", "W8:s W10:sa W14.5:s W28:a W36:w W3:d W4:w W4:a W27:w W2.75:wa W90:w W1.5:s W35:d W2.7:s",
    "Pumpkin Patch", "W9:a W9:s +s +a =2000 +space =200 -space =2000 -s -a W36:w W4.5:wd W4.5:wa W27:w W3:wa W85.5:w W1.5:s"
        . " W35:d W2.7:s",
    "Pine Tree Forest", "W31:s W75:a =50 W20:w W3:wa W18:w W6:wd W10:d W2:a +w T6 +space =200 -space T108 -w W1.5:s W35:d W2.7:s",
    "Rose", "W12:d W20:w W8:s W35:a W41:w W9:a W28:w W8:a W6:wa W6:w W1.5:s W35:d W2.7:s",
    "Mountain Top", "W3:s W1:a W3:s W1:a W3:s W1:a W3:s W1:a W3:s W1:a W3:s W1:a W3:s W1:a W3:s W1:a W3:s W1:a W3:s W1:a W3:s"
        . " W1:a W3:s W1:a W3:s W1:a W3:s W1:a W3:s W1:a W36:wd W100:w W32:d W37:w W1.5:s W35:d W2.7:s",
    "Coconut", "W20.25:d +s T22.5 +space =50 -space T31.5 -s W33.75:a W13.5:w W1.5:s W10:d W2.7:s",
    "Pepper Patch", "W42:s W45:a W50:s W49:a W13.5:w W1.5:s W10:d W2.7:s")
; Parts of the "Make Honey" and "Collect Pollen" messages that show at your own hive
HONEYWORD := ["###...................###"
    , "###...................###"
    , "###...................###"
    , "###....##########.....###"
    , "###......########.....###"
    , "###......######.......###"
    , "###.......#####.......###"
    , "###........##.........###"
    , "###........##.........###"
    , "###........##.........###"
    , "###........##.........###"
    , "###.........#.........###"
    , "###...................###"
    , "###...................###"]
POLLENPROMPT := ["...........................##########....."
    , "...........................#.............#"
    , "...........................#.............#"
    , "...........................#.............#"
    , "...........................#.............#"
    , "##############.............#.............#"
    , "#.....###.....#............#.............#"
    , "#......#......#............#######.......#"
    , "#......#......#............#.............#"
    , "#......#......#............#.............#"
    , "#......#......#............#.............#"
    , "#......#......#............#.............#"
    , "#......#......#............#.............#"
    , "#......#......#............#.............#"
    , "#......#......#............#.............#"
    , "#......#......#............#.............#"
    , "#......#......#............#.............#"]
UsesCannon(name) => InStr(AUTOPATHS[name], " C ")

; The Shift Lock padlock in the bottom left corner of the game
LOCKICON := [".........+#######+........."
    , ".......+###########+......."
    , ".....+####+++#+++####+....."
    , "....+###+....+....+###+...."
    , "...+##+.............+##+..."
    , "..+##+...............+##+.."
    , "..##+.......++........+##.."
    , ".+##......+#####.......##+."
    , ".##+......###+###......+##."
    , "+##......+#+...+#+......##+"
    , "##+......##.....##......+##"
    , "##+....+###########+....+##"
    , "##+....#############....+##"
    , "###+...##.........##...+###"
    , "##+....##.........##....+##"
    , "##+....##.........##....+##"
    , "##+....##.........##....+##"
    , "+##....##.........##....##+"
    , ".##+...#############...+##."
    , ".+##...+###########+...##+."
    , "..##+.................+##.."
    , "..+##+...............+##+.."
    , "...+##+.............+##+..."
    , "....+###+....+....+###+...."
    , ".....+####+++#+++####+....."
    , ".......+###########+......."
    , ".........+#######+........."]
; Bees you need to get into each field. Fields not in here are open to everyone
BEESNEEDED := Map("Strawberry", 5, "Spider", 5, "Bamboo", 5, "Pineapple Patch", 10, "Stump", 10, "Cactus", 15, "Pumpkin Patch", 15
    , "Pine Tree Forest", 15, "Rose", 15, "Mountain Top", 25, "Coconut", 35, "Pepper Patch", 35)

; ---------- look ----------
; Colours: warm charcoal, honey for anything you can act on, green for on
SHADE := {bg: 0x191713, side: 0x12100D, card: 0x24211B, raised: 0x322E26, line: 0x3D382E, hover: 0x3E392F
    , text: 0xF5EFE0, muted: 0xA79F8C, honey: 0xFFC233, honeyHot: 0xFFD36B, ink: 0x2A1E00, green: 0x5FBF77, red: 0xE8705F, off: 0x4A443A, dim: 0x7D7667, light: false, art: "hex"}

; What colour flowers each field has, for the little flower next to its name
FLOWERS := Map("Sunflower", [0xFFD23F], "Dandelion", [0xF7F3E8], "Mushroom", [0xE05A4E], "Blue Flower", [0x5A9BF0], "Clover", [0x62B56B]
    , "Strawberry", [0xE05A4E], "Spider", [0xF7F3E8], "Bamboo", [0x5A9BF0], "Pineapple Patch", [0xFFD23F], "Stump", [0x5A9BF0]
    , "Cactus", [0xE05A4E, 0x5A9BF0], "Pumpkin Patch", [0xF08C3A], "Pine Tree Forest", [0x5A9BF0], "Rose", [0xE05A4E]
    , "Mountain Top", [0xE05A4E, 0x5A9BF0], "Coconut", [0xF7F3E8], "Pepper Patch", [0xE05A4E])
PAGES := ["Home", "Fields", "My bees", "Extra stops", "Hotbar", "Options", "Themes", "Results", "Log", "Help"]


; What the numbers on the honey bar look like: 8 across, 12 down, then how wide each is for its height
HONEYDIGITS := Map("0", ["02AEEA101DFFFFD17FF44FF7BFA00AFBEF8008FEFF7007FFFF7007FFEF8008FEBFB00BFB6FF44FF60CFFFFC001AEEA10", 0.689]
    , "1", ["028EFA009FFFFA008DDFFA00005FFA00005FFA00005FFA00005FFA00005FFA00005FFA00337FFB33FFFFFFFFFFFFFFFF", 0.638]
    , "2", ["06CFE9109FFFFFC07E639FF402002FF600002FF500009FE10004FF70002EFB0002DFC1003EFE5555DFFFFFFFEFFFFFFF", 0.699]
    , "3", ["06CFEB406FFFFFF31C725FF900000EF900139FF4008FFE50007DFFD300002DFC010009FF6E635EFDBFFFFFF617CFEB40", 0.696]
    , "4", ["0006FFC0001EFFC0007FDFC001EF8FC009FA7FC02FF27FC0AF907FC0FFFFFFFFFFFFFFFF22228FC200007FC000007FC0", 0.764]
    , "5", ["0CFFFFF70DFFFFF70EF955520FF500001FFBB9301FFFFFF406736EFC00000AFF02000AFE7E747FFBBFFFFFE307CFEB30", 0.707]
    , "6", ["006CED8109FFFFF94FFA35B1AFD00000DF826510FFBFFFE3FFF98EFBEF9007FEBFA006FF6FF41CFC0CFFFFF4019EFC40", 0.686]
    , "7", ["FFFFFFFFFFFFFFFF55556FF600009FB00003FF20000AFA00001FF500006FF10000AFE00000DFC00000EFA00001FF9000", 0.697]
    , "8", ["03BEFB402EFEEFE28FD11CF79FC009F84FF82DF308FFFF601BFDFFD2AF805EFBFF4008FFEF900BFD7FFEEFF606CFFC50", 0.677]
    , "9", ["04CFE9104FFFFFC0CFC14FF6FF600AFBEF7009FEBFE8AFFF3EFFFBFF015628FD00000DF91B539FF49FFFFF9018DFD600", 0.688])

; Every bee: name, colour, how rare, the tokens it drops, and how many seconds the quickest one stays on the ground (0 = none).
; From the Bee Swarm Simulator Wiki
BEES := []
Loop Parse, "Basic|w|Common||0`n"
    . "Bomber|w|Rare|Buzz Bomb|4`n"
    . "Brave|w|Rare||0`n"
    . "Bumble|b|Rare|Blue Bomb|4`n"
    . "Cool|b|Rare|Blue Boost|4`n"
    . "Hasty|w|Rare|Haste|4`n"
    . "Looker|w|Rare|Focus|4`n"
    . "Rad|r|Rare|Red Boost|4`n"
    . "Rascal|r|Rare|Red Bomb|4`n"
    . "Stubborn|w|Rare|Pollen Mark|8`n"
    . "Bubble|b|Epic|Blue Bomb|4`n"
    . "Bucko|b|Epic|Blue Boost|4`n"
    . "Commander|w|Epic|Focus, Buzz Bomb|4`n"
    . "Demo|w|Epic|Buzz Bomb+|4`n"
    . "Exhausted|w|Epic|Token Link, Buzz Bomb|4`n"
    . "Fire|r|Epic|Red Bomb+|4`n"
    . "Frosty|b|Epic|Blue Boost, Blue Bomb+|4`n"
    . "Honey|w|Epic|Honey Gift, Honey Mark|8`n"
    . "Rage|r|Epic|Token Link, Rage|4`n"
    . "Riley|r|Epic|Red Boost|4`n"
    . "Shocked|w|Epic|Haste, Token Link|4`n"
    . "Baby|w|Legendary|Baby Love|8`n"
    . "Carpenter|w|Legendary|Honey Mark+, Pollen Mark|8`n"
    . "Demon|r|Legendary|Red Bomb, Red Bomb+|4`n"
    . "Diamond|b|Legendary|Blue Boost, Honey Gift+|4`n"
    . "Lion|w|Legendary|Buzz Bomb+|4`n"
    . "Music|w|Legendary|Melody, Focus, Token Link|4`n"
    . "Ninja|b|Legendary|Haste, Blue Bomb+|4`n"
    . "Shy|r|Legendary|Red Boost, Red Bomb|4`n"
    . "Buoyant|b|Mythic|Blue Bomb, Inflate Balloons|4`n"
    . "Fuzzy|w|Mythic|Fuzz Bombs, Buzz Bomb+|4`n"
    . "Precise|r|Mythic|Target Practice|8`n"
    . "Spicy|r|Mythic|Inferno, Rage|4`n"
    . "Tadpole|b|Mythic|Blue Boost, Summon Frog|4`n"
    . "Vector|w|Mythic|Triangulate, Pollen Mark+|4`n"
    . "Bear|w|Event|Bear Morph|0`n"
    . "Cobalt|b|Event|Blue Pulse, Bomb Sync|12`n"
    . "Crimson|r|Event|Red Pulse, Bomb Sync|12`n"
    . "Digital|w|Event|Glitch, Mind Hack|12`n"
    . "Festive|r|Event|Festive Gift, Red Bomb+|4`n"
    . "Gummy|w|Event|Glob, Gumdrop Barrage|8`n"
    . "Photon|w|Event|Haste, Beamstorm|4`n"
    . "Puppy|w|Event|Puppy Love, Fetch|8`n"
    . "Tabby|w|Event|Tabby Love, Scratch|12`n"
    . "Vicious|b|Event|Blue Bomb+, Impale|4`n"
    . "Windy|w|Event|White Boost, Rain Cloud|4", "`n" {
    b := StrSplit(A_LoopField, "|")
    BEES.Push({name: b[1], col: b[2], rare: b[3], drops: b[4], life: Integer(b[5])})
}
; Themes: name, light or not, background, cards, writing, main colour, the picture on the Home page. The rest is mixed from these
THEMES := []
Loop Parse, "Honeycomb|0|191713|24211B|F5EFE0|FFC233|hex`n"
    . "Midnight|0|0E1320|172033|E6ECFA|6FA8FF|stars`n"
    . "Pitch Black|0|000000|121212|F2F2F2|FFC233|hex`n"
    . "Rose Field|0|1D1113|2B191C|FBEBEA|F2695C|flowers`n"
    . "Blue Flower|0|0F1726|1A263C|E9F0FC|5FA8F5|flowers`n"
    . "Clover|0|101A13|1A291E|EAF6EC|68CB7B|flowers`n"
    . "Bamboo|0|13190E|202A17|F0F5E3|A8CF52|stripes`n"
    . "Pine Forest|0|0D1A19|172927|E4F3F0|45BFA8|stripes`n"
    . "Spider|0|15141A|22212A|EFEDF7|C9C3E6|stars`n"
    . "Pumpkin|0|1C130B|2C1F13|FBEFE1|F58F2E|bubbles`n"
    . "Cactus|0|17180F|262819|F4F3E0|E0604F|stripes`n"
    . "Mountain Top|0|151520|232334|EFEFFC|9A8CF5|stars`n"
    . "Pepper|0|1C0E0B|2D1713|FCEAE4|FF5A36|bubbles`n"
    . "Stump|0|1B1512|2A211C|F6ECE3|C98F5E|stripes`n"
    . "Ant Field|0|1A1210|291D19|F8ECE6|D9774F|hex`n"
    . "Mythic|0|170F1F|251932|F4EAFD|C77DFF|stars`n"
    . "Diamond|0|0D1A21|172A34|E5F6FC|5AD7F2|hex`n"
    . "Supreme|0|0C1626|16233A|FFF6DC|FFCF4A|stars`n"
    . "Tadpole|0|0C1C1D|162D2E|E2F7F5|3FD0C9|bubbles`n"
    . "Ocean|0|0A1822|132735|E2F1FA|35A9E0|bubbles`n"
    . "Vaporwave|0|1B1030|2A1A47|F6ECFF|FF6FD0|stripes`n"
    . "Candy|0|21121C|331D2C|FDEAF5|FF85BF|bubbles`n"
    . "Lavender|0|17151F|252231|F0EDFA|B49AFA|flowers`n"
    . "Matcha|0|161A12|242A1D|F1F5E6|B5C96A|bubbles`n"
    . "Gingerbread|0|1E130C|2F2016|FBF0E3|E0A062|snow`n"
    . "Beesmas|0|0F1B14|1B2C21|F8F4EA|F0574C|snow`n"
    . "Frosty|0|101A24|1C2A38|EAF4FC|9AD4FA|snow`n"
    . "Slate|0|15181C|21262C|EBEEF2|8FA9C4|hex`n"
    . "Sunflower|1|FFF6D9|FFFDF3|3B2F0E|A66600|flowers`n"
    . "Dandelion|1|F4F4EC|FFFFFF|2F3127|7A8420|flowers`n"
    . "Strawberry Milk|1|FDECEF|FFF9FA|43212A|D13F63|bubbles`n"
    . "Snow|1|EDF3F8|FFFFFF|1F2D3A|2577B8|snow`n"
    . "Royal Jelly|1|F5EEFB|FEFBFF|33234A|8444C4|hex`n"
    . "Coconut|1|F3EEE6|FFFCF7|38291C|96592A|bubbles`n"
    . "Mint|1|E8F6EF|FAFFFC|173528|1E8560|stripes`n"
    . "Peach|1|FFEFE4|FFFAF6|432A1B|C4551C|bubbles", "`n" {
    b := StrSplit(A_LoopField, "|")
    THEMES.Push({name: b[1], light: b[2] = "1", bg: Integer("0x" b[3]), card: Integer("0x" b[4]), text: Integer("0x" b[5]), main: Integer("0x" b[6]), art: b[7]})
}

; ---------- state ----------
running := false, paused := false, recording := false, busy := false, mouseHeld := false
fields := [], jobs := [], slots := [], opt := Map()
startedAt := 0, lastJump := 0, visits := 0, selField := 1, selJob := 1, loadingUI := false
grow := 1, statusText := "Ready", ui := 0, routeWin := 0, ses := 0, track := [], speedSeen := 1, bagStuck := false, stuckRef := -1, stuckAt := 0, stuckSeen := 0, update := {state: "", ver: "", news: "", ahk: "", exe: ""}, myFile := "", history := [], seeing := 1, c := Map(), pageParts := Map(), curPage := "", building := "", camTurns := 0, failWhy := "", userWin := 0, walkErr := Map("x", 0, "y", 0), watchBag := false, watchStuck := false, bagIsFull := false, bagReads := 0, bagLast := 0, watchDeath := false, died := false, resetAt := 0, camAligned := false, lastField := ""

DEFAULTS := Map("convert", 1, "convertSecs", 120, "respawnSecs", 9, "sprSlot", 1, "sprCount", 1, "sprApart", 8
    , "click", 1, "jump", 0, "jumpSecs", 20, "speed", 100, "stopOn", 0, "stopHours", 8, "closeRoblox", 0
    , "minimise", 1, "overlay", 1, "beep", 1, "random", 0, "hive", 1, "speedNow", 28, "facing", 1, "bg", 0, "haste", 1, "recentre", 0, "recentreMins", 5, "bagFull", 1, "bagPct", 95, "diedBack", 1, "tuned", 0, "walkHome", 1, "results", 1, "bees", 50, "hiveTurn", -1, "myBees", "", "beeTokens", 1, "accent", 0, "theme", "", "anim", 1
    , "hkStart", "F1", "hkStop", "F2", "hkPause", "F3", "hkRec", "F4")

SendMode "Event"
SetKeyDelay -1, -1
CoordMode "Mouse", "Screen"
CoordMode "ToolTip", "Screen"
CoordMode "Pixel", "Screen"
LoadAll()
if (opt["theme"] = "")     ; an app colour picked before there were themes becomes the closest one
    opt["theme"] := ["Honeycomb", "Rose Field", "Blue Flower", "Clover", "Candy", "Lavender"][Clamp(opt["accent"], 1, 6)]
UseTheme()
if (!opt["tuned"]) {     ; first run of this version: stop the timed resets and pull patterns in from the edges
    opt["tuned"] := 1, opt["recentre"] := 0
    for f in fields
        f.w := Min(f.w, 60), f.l := Min(f.l, 60)
    SaveAll()
}
BuildUI()
SetHotkeys()
OnExit Quit
SetTimer Tick, 500
SetTimer Ambient, 40
StartUpdater()

; ==================== updates ====================
StartUpdater() {
    global myFile := FileStamp()
    SetTimer(FileWatch, 5000)
    if (UPDATEFROM != "") {
        SetTimer(CheckOnline.Bind(false), -1500)
        SetTimer(CheckOnline.Bind(false), 6 * 3600000)
    }
}
FileStamp() {
    try
        return FileGetTime(A_ScriptFullPath, "M") "|" FileGetSize(A_ScriptFullPath)
    return ""
}
; Notices when a newer file has been put in this one's place
FileWatch() {
    if (A_IsCompiled && FileExist(A_ScriptFullPath ".old"))       ; tidy up after the last update
        try FileDelete A_ScriptFullPath ".old"
    now := FileStamp()
    if (A_IsCompiled || now = "" || now = myFile || update.state = "file")
        return
    ver := ""
    try if RegExMatch(FileRead(A_ScriptFullPath, "UTF-8"), 'VERSION := "([\d.]+)"', &m)
        ver := m[1]
    SetUpdate("file", ver)
}
SetUpdate(state, ver := "") {
    update.state := state
    if (ver != "")
        update.ver := ver
    c["update"].Paint()
}
DrawUpdate(cv, me) {
    ready := update.state = "file" || update.state = "ready"
    if (ready) {
        cv.Box(10, 4, 156, 72, 10, me.hover ? SHADE.honeyHot : SHADE.honey)
        cv.Text("Update ready", 22, 12, 136, 24, 15, SHADE.ink, true)
        cv.Text(busy ? "Stop the macro first" : "Click for " (update.ver != "" ? "version " update.ver : "the newest"), 22, 38, 140, 24, 12, SHADE.ink)
        return
    }
    t := update.state = "checking" ? "Checking for updates..." : update.state = "loading" ? "Downloading..." : update.state = "newest" ? "You're up to date" : update.state = "offline" ? "Couldn't check for updates" : ""
    cv.Text(t, 22, 36, 150, 18, 11, SHADE.muted)
    cv.Text("Version " VERSION, 22, 54, 150, 18, 11, me.hover && UPDATEFROM != "" ? SHADE.honeyHot : SHADE.muted)
}
ClickUpdate(*) {
    if (update.state = "loading" || update.state = "checking")
        return
    if (update.state = "file" || update.state = "ready") {
        if (busy) {
            MsgBox "Stop the macro first, then update.", "Bee Swarm Farm", "Icon! Owner" ui.Hwnd
            return
        }
        if (update.state = "file") {
            SaveAll()
            if (!GoodScript(A_ScriptFullPath)) {
                MsgBox "The new version doesn't open properly, so I've stayed on this one.", "Bee Swarm Farm", "Icon! Owner" ui.Hwnd
                return
            }
            Run '"' A_AhkPath '" "' A_ScriptFullPath '"'
            ExitApp
        }
        if (MsgBox("Update from " VERSION " to " update.ver "?" (update.news != "" ? "`n`nWhat's new:`n" update.news : "") "`n`nYour settings, routes and results are kept.", "Bee Swarm Farm", "YesNo Iconi Owner" ui.Hwnd) = "Yes")
            InstallUpdate()
        return
    }
    if (UPDATEFROM != "")
        CheckOnline(true)
}
; Asks the update page for the newest version number. asked := true shows it on screen even if nothing's new.
; The page has the version, a check code for the .ahk, one for the .exe, then what's new
CheckOnline(asked := false) {
    static web := 0
    if (update.state = "ready" || update.state = "file" || update.state = "loading" || web)
        return
    if (asked)
        SetUpdate("checking")
    try {
        web := ComObject("WinHttp.WinHttpRequest.5.1")
        web.SetTimeouts(5000, 5000, 5000, 10000)
        web.Open("GET", UPDATEFROM "/latest.txt?" A_Now, true)
        web.Send()
    } catch {
        web := 0
        SetUpdate(asked ? "offline" : "")
        return
    }
    tries := 0
    SetTimer(Look, 200)
    Look() {
        tries += 1
        got := 0
        try got := web.Status       ; gives an error until the answer has arrived
        if (!got && tries < 60)
            return
        SetTimer(Look, 0)
        text := ""
        if (got = 200)
            try text := web.ResponseText
        web := 0
        rows := StrSplit(StrReplace(text, "`r"), "`n", , 4)
        if (rows.Length < 3 || !RegExMatch(rows[1], "^\d+(\.\d+)+$") || !RegExMatch(rows[2] rows[3], "i)^[0-9a-f]{128}$")) {
            SetUpdate(asked ? "offline" : "")
            return
        }
        if (VerCompare(rows[1], VERSION) <= 0) {
            SetUpdate(asked ? "newest" : "")
            return
        }
        update.ahk := rows[2], update.exe := rows[3], update.news := rows.Length > 3 ? Trim(rows[4], "`n ") : ""
        SetUpdate("ready", rows[1])
    }
}
; Downloads the new version, makes sure it arrived in one piece, swaps it in and opens it.
; If anything goes wrong the version you have stays where it is
InstallUpdate() {
    kind := A_IsCompiled ? "exe" : "ahk", fresh := APPDIR "\new version." kind, wrong := ""
    SetUpdate("loading"), SaveAll()
    try {
        Download UPDATEFROM "/BeeSwarmFarm." kind "?" update.%kind%, fresh
        if (FileHash(fresh) != StrLower(update.%kind%))
            wrong := "The download didn't match. Try again in a few minutes."
        else if (kind = "ahk" && !GoodScript(fresh))
            wrong := "The new version doesn't open properly."
    } catch
        wrong := "Couldn't download it. Check your internet and try again."
    if (wrong = "")
        try {
            if (A_IsCompiled) {     ; an open .exe can't be replaced, but it can be renamed
                FileMove A_ScriptFullPath, A_ScriptFullPath ".old", 1
                try
                    FileMove fresh, A_ScriptFullPath
                catch {
                    FileMove A_ScriptFullPath ".old", A_ScriptFullPath
                    throw Error("move")
                }
                Run '"' A_ScriptFullPath '"'
            } else {
                FileCopy A_ScriptFullPath, APPDIR "\version before.ahk", 1
                FileMove fresh, A_ScriptFullPath, 1
                Run '"' A_AhkPath '" "' A_ScriptFullPath '"'
            }
            ExitApp
        } catch
            wrong := "Couldn't replace the old version. Move the app out of the zip into a normal folder, then try again."
    try FileDelete fresh
    SetUpdate("ready")
    MsgBox wrong "`n`nYou're still on version " VERSION ".", "Bee Swarm Farm", "Icon! Owner" ui.Hwnd
}
GoodScript(file) {
    try
        return RunWait('"' A_AhkPath '" /ErrorStdOut /validate "' file '"', , "Hide") = 0
    return false
}
; SHA-256 of a file
FileHash(file) {
    data := FileRead(file, "RAW"), out := Buffer(32), hex := ""
    DllCall("bcrypt\BCryptOpenAlgorithmProvider", "Ptr*", &alg := 0, "Str", "SHA256", "Ptr", 0, "UInt", 0)
    DllCall("bcrypt\BCryptCreateHash", "Ptr", alg, "Ptr*", &job := 0, "Ptr", 0, "UInt", 0, "Ptr", 0, "UInt", 0, "UInt", 0)
    DllCall("bcrypt\BCryptHashData", "Ptr", job, "Ptr", data, "UInt", data.Size, "UInt", 0)
    DllCall("bcrypt\BCryptFinishHash", "Ptr", job, "Ptr", out, "UInt", 32, "UInt", 0)
    DllCall("bcrypt\BCryptDestroyHash", "Ptr", job), DllCall("bcrypt\BCryptCloseAlgorithmProvider", "Ptr", alg, "UInt", 0)
    Loop 32
        hex .= Format("{:02x}", NumGet(out, A_Index - 1, "UChar"))
    return hex
}

; ==================== saving ====================
LoadAll() {
    for k, v in DEFAULTS
        opt[k] := IsNumber(v) ? Num(IniRead(INI, "options", k, v), v) : IniRead(INI, "options", k, v)
    order := StrSplit(IniRead(INI, "options", "order", ""), "|")
    names := []
    for n in order
        if (Has(FIELDNAMES, n) && !Has(names, n))
            names.Push(n)
    for n in FIELDNAMES
        if (!Has(names, n))
            names.Push(n)
    for n in names {
        s := "field " n
        fields.Push({name: n, on: Num(IniRead(INI, s, "on", 0), 0), mins: Num(IniRead(INI, s, "mins", 10), 10)
            , pat: Clamp(Num(IniRead(INI, s, "pat", 1), 1), 1, PATTERNS.Length), w: Clamp(Num(IniRead(INI, s, "across", 60), 60), 10, 100)
            , l: Clamp(Num(IniRead(INI, s, "updown", 60), 60), 10, 100), rows: Num(IniRead(INI, s, "rows", 3), 3)
            , spr: Num(IniRead(INI, s, "spr", 1), 1)
            , go: Clamp(Num(IniRead(INI, s, "go", HasRoute("field", n) ? 2 : 1), 1), 1, 3)})
    }
    for d in JOBDEFS {
        s := "stop " d[1]
        jobs.Push({name: d[1], on: Num(IniRead(INI, s, "on", 0), 0), mins: Num(IniRead(INI, s, "mins", d[2]), d[2]), next: 0})
    }
    Loop 7 {
        s := "slot " A_Index
        slots.Push({mode: Clamp(Num(IniRead(INI, s, "mode", 1), 1), 1, 3), mins: Num(IniRead(INI, s, "mins", 10), 10), next: 0})
    }
}

SaveAll() {
    for k in DEFAULTS
        IniWrite opt[k], INI, "options", k
    order := ""
    for f in fields {
        order .= (order = "" ? "" : "|") f.name
        IniWrite "on=" f.on "`nmins=" f.mins "`npat=" f.pat "`nacross=" f.w "`nupdown=" f.l "`nrows=" f.rows "`nspr=" f.spr "`ngo=" f.go, INI, "field " f.name
    }
    IniWrite order, INI, "options", "order"
    for j in jobs
        IniWrite "on=" j.on "`nmins=" j.mins, INI, "stop " j.name
    for i, s in slots
        IniWrite "mode=" s.mode "`nmins=" s.mins, INI, "slot " i
}
SaveSoon() => SetTimer(SaveAll, -400)
Quit(*) {
    SaveAll()
    try EndSession("You closed the app")
    ReleaseAll()
}

Num(v, d) => IsNumber(v) ? Number(v) : d
Clamp(v, lo, hi) => v < lo ? lo : v > hi ? hi : v
Has(arr, v) {
    for x in arr
        if (x = v)
            return true
    return false
}
RouteFile(kind, name) => APPDIR "\routes\" kind " " name ".txt"
HasRoute(kind, name) => FileExist(RouteFile(kind, name)) ? true : false

; ==================== drawing ====================
; Paints one control's picture. Everything on it (shapes and words) is drawn here
class Canvas {
    static token := 0, fonts := Map()
    static Start() {
        if (Canvas.token)
            return
        DllCall("LoadLibrary", "Str", "gdiplus")
        si := Buffer(24, 0), NumPut("UInt", 1, si)
        DllCall("gdiplus\GdiplusStartup", "Ptr*", &t := 0, "Ptr", si, "Ptr", 0)
        Canvas.token := t
    }
    __New(w, h, back) {
        Canvas.Start()
        this.k := A_ScreenDPI / 96, this.pw := Round(w * this.k), this.ph := Round(h * this.k)
        bi := Buffer(40, 0)
        NumPut("UInt", 40, "Int", this.pw, "Int", -this.ph, "UShort", 1, "UShort", 24, bi)
        this.dc := DllCall("CreateCompatibleDC", "Ptr", 0, "Ptr")
        this.bmp := DllCall("CreateDIBSection", "Ptr", 0, "Ptr", bi, "UInt", 0, "Ptr*", &bits := 0, "Ptr", 0, "UInt", 0, "Ptr")
        this.old := DllCall("SelectObject", "Ptr", this.dc, "Ptr", this.bmp, "Ptr")
        DllCall("gdiplus\GdipCreateFromHDC", "Ptr", this.dc, "Ptr*", &g := 0), this.g := g
        DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", g, "Int", 4)
        DllCall("gdiplus\GdipSetTextRenderingHint", "Ptr", g, "Int", 5)
        DllCall("gdiplus\GdipGraphicsClear", "Ptr", g, "UInt", 0xFF000000 | back)
        DllCall("gdiplus\GdipScaleWorldTransform", "Ptr", g, "Float", this.k, "Float", this.k, "Int", 0)
    }
    ; Hands the finished bitmap over and tidies up
    Done() {
        DllCall("gdiplus\GdipDeleteGraphics", "Ptr", this.g)
        DllCall("SelectObject", "Ptr", this.dc, "Ptr", this.old), DllCall("DeleteDC", "Ptr", this.dc)
        return this.bmp
    }
    Brush(col, fn) {
        DllCall("gdiplus\GdipCreateSolidFill", "UInt", 0xFF000000 | col, "Ptr*", &b := 0)
        fn(b)
        DllCall("gdiplus\GdipDeleteBrush", "Ptr", b)
    }
    Pen(col, width, fn) {
        DllCall("gdiplus\GdipCreatePen1", "UInt", 0xFF000000 | col, "Float", width, "Int", 0, "Ptr*", &p := 0)
        DllCall("gdiplus\GdipSetPenLineJoin", "Ptr", p, "Int", 2)
        DllCall("gdiplus\GdipSetPenStartCap", "Ptr", p, "Int", 2), DllCall("gdiplus\GdipSetPenEndCap", "Ptr", p, "Int", 2)
        fn(p)
        DllCall("gdiplus\GdipDeletePen", "Ptr", p)
    }
    ; Rounded box, filled, with an optional outline
    Box(x, y, w, h, r, col, edge := -1) {
        r := Min(r, w / 2, h / 2), d := Max(r * 2, 0.1)
        if (edge >= 0)
            x += 0.5, y += 0.5, w -= 1, h -= 1
        DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", &path := 0)
        for a in [[x, y, 180], [x + w - d, y, 270], [x + w - d, y + h - d, 0], [x, y + h - d, 90]]
            DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", a[1], "Float", a[2], "Float", d, "Float", d, "Float", a[3], "Float", 90)
        DllCall("gdiplus\GdipClosePathFigure", "Ptr", path)
        if (col >= 0)
            this.Brush(col, (b) => DllCall("gdiplus\GdipFillPath", "Ptr", this.g, "Ptr", b, "Ptr", path))
        if (edge >= 0)
            this.Pen(edge, 1, (p) => DllCall("gdiplus\GdipDrawPath", "Ptr", this.g, "Ptr", p, "Ptr", path))
        DllCall("gdiplus\GdipDeletePath", "Ptr", path)
    }
    ; Only draw inside this box. Nothing given = everywhere again
    Clip(x := 0, y := 0, w := 0, h := 0) {
        if (w)
            DllCall("gdiplus\GdipSetClipRect", "Ptr", this.g, "Float", x, "Float", y, "Float", w, "Float", h, "Int", 0)
        else
            DllCall("gdiplus\GdipResetClip", "Ptr", this.g)
    }
    Dot(x, y, r, col) => this.Brush(col, (b) => DllCall("gdiplus\GdipFillEllipse", "Ptr", this.g, "Ptr", b, "Float", x - r, "Float", y - r, "Float", r * 2, "Float", r * 2))
    static Points(pts) {
        buf := Buffer(pts.Length * 8)
        for i, p in pts
            NumPut("Float", p[1], "Float", p[2], buf, (i - 1) * 8)
        return buf
    }
    Poly(pts, col, edge := -1, width := 1.5) {
        buf := Canvas.Points(pts)
        if (col >= 0)
            this.Brush(col, (b) => DllCall("gdiplus\GdipFillPolygon", "Ptr", this.g, "Ptr", b, "Ptr", buf, "Int", pts.Length, "Int", 0))
        if (edge >= 0)
            this.Pen(edge, width, (p) => DllCall("gdiplus\GdipDrawPolygon", "Ptr", this.g, "Ptr", p, "Ptr", buf, "Int", pts.Length))
    }
    Line(pts, col, width := 1.6) {
        buf := Canvas.Points(pts)
        this.Pen(col, width, (p) => DllCall("gdiplus\GdipDrawLines", "Ptr", this.g, "Ptr", p, "Ptr", buf, "Int", pts.Length))
    }
    Hexagon(x, y, r, col, edge := -1, width := 1.5) {
        pts := []
        Loop 6
            pts.Push([x + r * Cos((A_Index * 60 - 30) * 0.0174533), y + r * Sin((A_Index * 60 - 30) * 0.0174533)])
        this.Poly(pts, col, edge, width)
    }
    static Font(size, bold) {
        id := size "|" bold
        if (Canvas.fonts.Has(id))
            return Canvas.fonts[id]
        fam := 0, style := 0
        for name in bold ? ["Segoe UI Semibold", "Segoe UI", "Open Sans", "Tahoma"] : ["Segoe UI", "Open Sans", "Tahoma"] {
            style := bold && A_Index > 1 ? 1 : 0
            if (!DllCall("gdiplus\GdipCreateFontFamilyFromName", "Str", name, "Ptr", 0, "Ptr*", &fam) && fam)
                break
        }
        DllCall("gdiplus\GdipCreateFont", "Ptr", fam, "Float", size, "Int", style, "Int", 2, "Ptr*", &f := 0)
        return Canvas.fonts[id] := f
    }
    ; align: 0 left, 1 centre, 2 right. Always centred up and down; wrap lets it use more than one line
    Text(t, x, y, w, h, size, col, bold := false, align := 0, wrap := false) {
        DllCall("gdiplus\GdipCreateStringFormat", "Int", wrap ? 0 : 0x1000, "Int", 0, "Ptr*", &f := 0)
        DllCall("gdiplus\GdipSetStringFormatAlign", "Ptr", f, "Int", align)
        DllCall("gdiplus\GdipSetStringFormatLineAlign", "Ptr", f, "Int", wrap ? 0 : 1)
        DllCall("gdiplus\GdipSetStringFormatTrimming", "Ptr", f, "Int", 3)
        rc := Buffer(16), NumPut("Float", x, "Float", y, "Float", w, "Float", h, rc)
        this.Brush(col, (b) => DllCall("gdiplus\GdipDrawString", "Ptr", this.g, "Str", t, "Int", -1, "Ptr", Canvas.Font(size, bold), "Ptr", rc, "Ptr", f, "Ptr", b))
        DllCall("gdiplus\GdipDeleteStringFormat", "Ptr", f)
    }
}

; Runs small movements. step gets 0 to 1, slowing down at the end. Starting one with the same name replaces the old one
class Anim {
    static jobs := Map(), going := false
    static Run(id, ms, step, done := 0) {
        if (!opt["anim"] || !ui || A_TickCount < Anim.readyAt) {
            Anim.jobs.Has(id) ? Anim.jobs.Delete(id) : 0
            try step(1)
            done ? done() : 0
            return
        }
        held := Critical("On")
        Anim.jobs[id] := {at: A_TickCount, ms: ms, step: step, done: done}
        if (!Anim.going)
            Anim.going := true, SetTimer(AnimTick, 15)
        Critical held
    }
    static readyAt := A_TickCount + 1500
}
AnimTick() {
    Critical        ; nothing may start in the middle of this, or it would be left hanging until that finished
    for id, job in Anim.jobs.Clone() {
        t := Min(1, (A_TickCount - job.at) / job.ms)
        if (t >= 1 && Anim.jobs.Has(id) && Anim.jobs[id] = job)
            Anim.jobs.Delete(id)
        step := job.step, done := job.done
        try step(1 - (1 - t) ** 3)       ; the window it belongs to may have closed
        if (t >= 1 && done)
            try done()
    }
    if (!Anim.jobs.Count)
        Anim.going := false, SetTimer(AnimTick, 0)
}
; Where a switch's knob is on its way across, 0 to 1
SwitchAt(me, on) {
    to := on ? 1 : 0
    if (!me.HasProp("sw"))
        me.sw := to, me.swTo := to
    if (me.swTo != to) {
        me.swTo := to, from := me.sw
        SetTimer(() => Anim.Run("sw" me.ctl.Hwnd, 190, (t) => (me.sw := from + (to - from) * t, me.Paint())), -1)
    }
    return me.sw
}
; A picture of part of the window that fades away, so whatever changed underneath fades in. One window, used every time
class Fader {
    static win := 0, dc := 0, bmp := 0, was := 0, place := [0, 0, 1, 1]
    static Over(x, y, w, h, ms) {
        if (!opt["anim"] || !ui || !WinActive(ui) || WinGetMinMax(ui) = -1)
            return
        k := A_ScreenDPI / 96, x := Round(x * k), y := Round(y * k), w := Round(w * k), h := Round(h * k)
        if (!Fader.win) {
            Fader.win := Gui("+Owner" ui.Hwnd " -Caption +ToolWindow -DPIScale +E0x08080020")      ; see-through to clicks, never takes the focus
            Fader.win.BackColor := Hex(SHADE.bg)
        }
        Fader.Hide()
        sdc := DllCall("GetDC", "Ptr", ui.Hwnd, "Ptr")
        Fader.dc := DllCall("CreateCompatibleDC", "Ptr", sdc, "Ptr"), Fader.bmp := DllCall("CreateCompatibleBitmap", "Ptr", sdc, "Int", w, "Int", h, "Ptr")
        Fader.was := DllCall("SelectObject", "Ptr", Fader.dc, "Ptr", Fader.bmp, "Ptr")
        DllCall("BitBlt", "Ptr", Fader.dc, "Int", 0, "Int", 0, "Int", w, "Int", h, "Ptr", sdc, "Int", x, "Int", y, "UInt", 0xCC0020)
        DllCall("ReleaseDC", "Ptr", ui.Hwnd, "Ptr", sdc)
        pt := Buffer(8, 0), DllCall("ClientToScreen", "Ptr", ui.Hwnd, "Ptr", pt)
        Fader.place := [NumGet(pt, 0, "Int") + x, NumGet(pt, 4, "Int") + y, w, h]
        Fader.See(255)
        DllCall("SetWindowPos", "Ptr", Fader.win.Hwnd, "Ptr", 0, "Int", Fader.place[1], "Int", Fader.place[2], "Int", w, "Int", h, "UInt", 0x50)     ; show it without taking the focus
        Anim.Run("fade", ms, (t) => Fader.See(Round(255 * (1 - t))), (*) => Fader.Hide())
    }
    ; Sets the picture and how solid it is in one go
    static See(much) {
        size := Buffer(8), NumPut("Int", Fader.place[3], "Int", Fader.place[4], size), from := Buffer(8, 0)
        DllCall("UpdateLayeredWindow", "Ptr", Fader.win.Hwnd, "Ptr", 0, "Ptr", 0, "Ptr", size, "Ptr", Fader.dc, "Ptr", from, "UInt", 0, "UInt*", much << 16, "UInt", 2)
    }
    static Hide() {
        if (!Fader.dc)
            return
        Fader.See(0)        ; see-through and off the screen, which is quicker than hiding it
        DllCall("SetWindowPos", "Ptr", Fader.win.Hwnd, "Ptr", 0, "Int", -32000, "Int", -32000, "Int", 0, "Int", 0, "UInt", 0x15)
        DllCall("SelectObject", "Ptr", Fader.dc, "Ptr", Fader.was), DllCall("DeleteDC", "Ptr", Fader.dc), DllCall("DeleteObject", "Ptr", Fader.bmp)
        Fader.dc := 0
    }
}
; Things that keep moving: the Home page picture, the bee, the light sliding over Start
Ambient() {
    Critical
    static slowAt := 0, wasRunning := false
    if (!opt["anim"] || !ui || WinGetMinMax(ui) = -1 || !DllCall("IsWindowVisible", "Ptr", ui.Hwnd))
        return
    front := WinActive(ui) ? true : false
    if (!front) {       ; while the game's in front, only a slow Home page
        if (!running || curPage != "Home" || A_TickCount - slowAt < 220)
            return
        slowAt := A_TickCount
    }
    if (curPage = "Home")
        c["hero"].Paint()
    if (!front)
        return
    if (!running && Sheen() >= 0)
        c["start"].Paint()
    if (running && !paused)
        c["status"].Paint()
}
; 0 to 1 while the light crosses the Start button, every 5 seconds. -1 in between
Sheen() {
    t := Mod(A_TickCount, 5000)
    return t < 1000 ? t / 950 : -1
}
; Which of the theme's colours this is
ShadeName(col) {
    for id in ["bg", "side", "card", "text", "muted", "honey", "red", "raised", "dim"]
        if (SHADE.%id% = col)
            return id
    return "text"
}
; A control that draws itself. draw(canvas, widget) paints it, click(widget, x, y) handles clicks
class Widget {
    static all := Map(), hot := 0
    __New(owner, x, y, w, h, draw, click := 0, back := -1) {
        this.w := w, this.h := h, this.draw := draw, this.onClick := click, this.hover := false, this.on := true
        this.back := ShadeName(back < 0 ? SHADE.bg : back), this.owner := owner, this.pic := 0, this.glow := 0, this.press := 0
        this.ctl := owner.AddText("x" x " y" y " w" w " h" h " +0x400000E")     ; shows a bitmap, doesn't paint over neighbours
        if (click) {
            this.ctl.OnEvent("Click", ObjBindMethod(this, "Clicked"))
            this.ctl.OnEvent("DoubleClick", ObjBindMethod(this, "Clicked"))
        }
        Widget.all[this.ctl.Hwnd] := this
        this.Paint()
    }
    Paint() {
        cv := Canvas(this.w, this.h, SHADE.%this.back%)
        this.draw.Call(cv, this)
        if (this.pic) {     ; draw over the picture it already has, which doesn't flicker
            DllCall("gdiplus\GdipFlush", "Ptr", cv.g, "Int", 1)
            dc := DllCall("GetDC", "Ptr", this.ctl.Hwnd, "Ptr")
            DllCall("BitBlt", "Ptr", dc, "Int", 0, "Int", 0, "Int", cv.pw, "Int", cv.ph, "Ptr", cv.dc, "Int", 0, "Int", 0, "UInt", 0xCC0020)
            DllCall("ReleaseDC", "Ptr", this.ctl.Hwnd, "Ptr", dc)
            mdc := DllCall("CreateCompatibleDC", "Ptr", 0, "Ptr"), was := DllCall("SelectObject", "Ptr", mdc, "Ptr", this.pic, "Ptr")
            DllCall("BitBlt", "Ptr", mdc, "Int", 0, "Int", 0, "Int", cv.pw, "Int", cv.ph, "Ptr", cv.dc, "Int", 0, "Int", 0, "UInt", 0xCC0020)
            DllCall("SelectObject", "Ptr", mdc, "Ptr", was), DllCall("DeleteDC", "Ptr", mdc)
            DllCall("DeleteObject", "Ptr", cv.Done())
            return
        }
        this.pic := new := cv.Done()
        old := SendMessage(0x172, 0, new, this.ctl)
        if (old && old != new)
            DllCall("DeleteObject", "Ptr", old)
    }
    ; Fades the highlight in or out
    Light(on) {
        this.hover := on
        from := this.glow, to := on ? 1 : 0
        Anim.Run("light" this.ctl.Hwnd, on ? 110 : 190, (t) => (this.glow := from + (to - from) * t, this.Paint()))
    }
    Clicked(*) {
        if (!this.on)
            return
        if (this is PushButton)
            Anim.Run("press" this.ctl.Hwnd, 200, (t) => (this.press := 1 - t, this.Paint()))
        pt := Buffer(8), DllCall("GetCursorPos", "Ptr", pt), DllCall("ScreenToClient", "Ptr", this.ctl.Hwnd, "Ptr", pt)
        k := A_ScreenDPI / 96
        this.onClick.Call(this, NumGet(pt, 0, "Int") / k, NumGet(pt, 4, "Int") / k)
    }
    Visible {
        set => this.ctl.Visible := value
    }
    ; Light up whatever the mouse is over
    static Moved(wp, lp, msg, hwnd) {
        now := Widget.all.Has(hwnd) && Widget.all[hwnd].onClick && Widget.all[hwnd].on ? Widget.all[hwnd] : 0
        if (now = Widget.hot)
            return
        was := Widget.hot, Widget.hot := now
        if (was)
            was.Light(false)
        if (now) {
            now.Light(true)
            SetTimer(WatchMouse, 120)
        }
    }
    ; A window is closing, so drop its controls
    static Forget(owner) {
        gone := []
        for h, me in Widget.all
            if (me.owner = owner)
                gone.Push(h)
        for h in gone
            Widget.all.Delete(h)
        for ctl in Recolour.boxes.Clone()
            if (ctl.Gui = owner)
                Recolour.boxes.Delete(ctl), Recolour.fits.Has(ctl) ? Recolour.fits.Delete(ctl) : 0
        if (Widget.hot && Widget.hot.owner = owner)
            Widget.hot := 0
        owner.Destroy()
    }
    static Cursor(wp, lp, msg, hwnd) {
        if (Widget.all.Has(wp) && Widget.all[wp].onClick && Widget.all[wp].on) {
            DllCall("SetCursor", "Ptr", DllCall("LoadCursor", "Ptr", 0, "Ptr", 32649, "Ptr"))
            return true
        }
    }
}
WatchMouse() {
    try MouseGetPos , , , &h, 2
    catch
        h := 0
    if (!Widget.hot || h = Widget.hot.ctl.Hwnd)
        return
    was := Widget.hot, Widget.hot := 0
    was.Light(false)
    SetTimer(WatchMouse, 0)
}

; ==================== building blocks ====================
; kind: main (honey), plain, quiet (no fill), danger
class PushButton extends Widget {
    __New(owner, x, y, w, h, label, kind, fn, back := -1) {
        this.label := label, this.kind := kind
        super.__New(owner, x, y, w, h, ObjBindMethod(this, "Look"), (*) => fn(), back)
    }
    Text {
        get => this.label
        set {
            if (this.label != value)
                this.label := value, this.Paint()
        }
    }
    Kind2(kind) {
        if (this.kind != kind)
            this.kind := kind, this.Paint()
    }
    Look(cv, me) {
        g := this.glow
        switch this.kind {
            case "main": fill := Blend(SHADE.honey, SHADE.honeyHot, g), ink := SHADE.ink
            case "danger": fill := Blend(SHADE.card, SHADE.red, 0.17 + 0.13 * g), ink := SHADE.red
            case "quiet": fill := g ? Blend(SHADE.%this.back%, SHADE.raised, g) : -1, ink := Blend(SHADE.muted, SHADE.text, g)
            default: fill := Blend(SHADE.raised, SHADE.hover, g), ink := SHADE.text
        }
        sink := 2.5 * this.press       ; sinks in when you click it
        cv.Box(sink, sink, this.w - 2 * sink, this.h - 2 * sink, 8, fill)
        if (this.kind = "main" && this.w > 200 && opt["anim"] && (at := Sheen()) >= 0 && !running) {
            x := -60 + at * (this.w + 120)
            for q in [[26, 0.13], [13, 0.2]]
                cv.Clip(5, 1, this.w - 10, this.h - 2), cv.Poly([[x - q[1] + 9, 0], [x + q[1] + 9, 0], [x + q[1] - 9, this.h], [x - q[1] - 9, this.h]], Blend(fill, 0xFFFFFF, q[2]))
            cv.Clip()
        }
        cv.Text(this.label, 4, 0, this.w - 8, this.h - 1, this.h > 36 ? 15 : 13, ink, this.kind = "main" || this.h > 36, 1)
    }
}
; A line of words with an on/off switch at the end
class Switch2 extends Widget {
    __New(owner, x, y, w, label, val, fn, back := -1) {
        this.label := label, this.val := val ? 1 : 0, this.fn := fn
        super.__New(owner, x, y, w, 28, ObjBindMethod(this, "Look"), ObjBindMethod(this, "Flip"), back)
    }
    Value {
        get => this.val
        set => (this.val := value ? 1 : 0, this.Paint())
    }
    Flip(*) {
        this.Value := !this.val
        this.fn.Call(this.val)
    }
    Look(cv, me) {
        if (this.label != "")
            cv.Text(this.label, 0, 0, this.w - 46, 27, 13, this.hover ? SHADE.honeyHot : SHADE.text)
        DrawSwitch(cv, this.w - 38, 4, this.val, SwitchAt(this, this.val))
    }
}
DrawSwitch(cv, x, y, on, at := -1) {
    if (at < 0)
        at := on ? 1 : 0
    cv.Box(x, y, 36, 20, 10, Blend(SHADE.off, SHADE.green, at))
    sq := 2.4 * 4 * at * (1 - at)       ; stretches a little on the way across
    cv.Box(x + 3 + 16 * at - sq, y + 3, 14 + 2 * sq, 14, 7, at > 0.5 || SHADE.light ? 0xFFFFFF : Blend(SHADE.off, SHADE.text, 0.6))
}
Label(owner, x, y, w, h, t, size := 13, col := -1, bold := false, align := 0, back := -1, wrap := false) {
    id := ShadeName(col < 0 ? SHADE.text : col)
    return Widget(owner, x, y, w, h, (cv, me) => cv.Text(me.HasProp("t") ? me.t : t, 0, 0, w, h - 1, size, SHADE.%id%, bold, align, wrap), 0, back)
}
; Number box with - and + ends. Hold them down to go faster, or type a number
class Stepper {
    __New(owner, x, y, w, val, lo, hi, fn, step := 1, dec := 0, back := -1) {
        this.lo := lo, this.hi := hi, this.step := step, this.dec := dec, this.fn := fn, this.quiet := true, this.enabledNow := true
        this.minus := Widget(owner, x, y, 28, 28, ObjBindMethod(this, "Look", -1), ObjBindMethod(this, "Push", -1), back)
        this.edit := owner.AddEdit("x" (x + 28) " y" y " w" (w - 56) " h28 Multi Center -E0x200 -VScroll -HScroll -WantReturn Background" Hex(SHADE.raised) " c" Hex(SHADE.text))
        this.plus := Widget(owner, x + w - 28, y, 28, 28, ObjBindMethod(this, "Look", 1), ObjBindMethod(this, "Push", 1), back)
        this.edit.SetFont("s10", "Segoe UI")
        Recolour.boxes[this.edit] := "raised"
        this.edit.GetPos(, , &ew, &eh)
        k := A_ScreenDPI / 96, rc := Buffer(16), NumPut("Int", 0, "Int", Round(5 * k), "Int", Round(ew * k), "Int", Round(eh * k), rc)
        SendMessage(0xB3, 0, rc, this.edit)
        Recolour.fits[this.edit] := rc
        this.Value := val
        this.edit.OnEvent("Change", ObjBindMethod(this, "Typed"))
        this.edit.OnEvent("LoseFocus", (*) => this.Value := this.val)
        this.parts := [this.minus, this.edit, this.plus]
    }
    Look(dir, cv, me) {
        cv.Box(dir < 0 ? 0 : -10, 0, 38, 28, 8, Blend(SHADE.raised, SHADE.hover, me.glow))
        ink := Blend(SHADE.muted, SHADE.honey, me.glow)
        cv.Line([[10, 14], [18, 14]], ink)
        if (dir > 0)
            cv.Line([[14, 10], [14, 18]], ink)
    }
    Value {
        get => this.val
        set {
            this.val := Clamp(Num(value, this.lo), this.lo, this.hi)
            this.quiet := true
            this.edit.Value := this.dec ? Round(this.val, this.dec) : Round(this.val)
            this.quiet := false
        }
    }
    Typed(*) {
        if (this.quiet || !IsNumber(this.edit.Value))
            return
        this.val := Clamp(this.dec ? Round(Number(this.edit.Value), this.dec) : Round(Number(this.edit.Value)), this.lo, this.hi)
        this.fn.Call(this.val)
    }
    Push(dir, *) {
        if (!this.enabledNow)
            return
        wait := 380
        loop {
            this.Value := Round(this.val + dir * this.step, this.dec)
            this.fn.Call(this.val)
            until0 := A_TickCount + wait, wait := 55
            while (A_TickCount < until0)
                if (!GetKeyState("LButton"))
                    return
                else
                    Sleep 10
        }
    }
    Enabled {
        get => this.enabledNow
        set => (this.enabledNow := value ? true : false, this.edit.Enabled := this.enabledNow)
    }
    Visible {
        set {
            for p in this.parts
                p.Visible := value
        }
    }
}
Hex(col) => Format("{:06X}", col)
; Shows the choice, click for the list
class Picker extends Widget {
    __New(owner, x, y, w, items, sel, fn, back := -1) {
        this.items := items, this.sel := sel, this.fn := fn
        super.__New(owner, x, y, w, 28, ObjBindMethod(this, "Look"), ObjBindMethod(this, "Drop"), back)
    }
    Look(cv, me) {
        cv.Box(0, 0, this.w, 28, 8, Blend(SHADE.raised, SHADE.hover, this.glow))
        cv.Text(this.Text, 10, 0, this.w - 32, 27, 13, this.on ? SHADE.text : SHADE.muted)
        x := this.w - 17
        cv.Line([[x - 4, 12], [x, 16], [x + 4, 12]], this.hover ? SHADE.honey : SHADE.muted)
    }
    Drop(*) {
        if (!this.items.Length)
            return
        m := Menu()
        for i, t in this.items {
            m.Add(t, ObjBindMethod(this, "Took", i))
            if (i = this.sel)
                m.Check(t)
        }
        WinGetPos &x, &y, , &h, this.ctl
        m.Show(x, y + h + 2)
    }
    Took(i, *) {
        this.Choose(i)
        this.fn.Call(this)
    }
    Choose(i) {
        this.sel := i
        this.Paint()
    }
    Value => this.sel
    Text {
        get => this.sel >= 1 && this.sel <= this.items.Length ? this.items[this.sel] : ""
        set {
            for i, t in this.items
                if (t = value)
                    this.Choose(i)
        }
    }
    Enabled {
        get => this.on
        set => (this.on := value ? true : false, this.Paint())
    }
}
; A card sits behind other controls
Card(owner, x, y, w, h, title := "") {
    me := Widget(owner, x, y, w, h, (cv, me) => (cv.Box(0, 0, w, h, 12, SHADE.card), title != "" ? cv.Text(title, 14, 8, w - 28, 24, 14, SHADE.text, true) : 0))
    DllCall("SetWindowPos", "Ptr", me.ctl.Hwnd, "Ptr", 1, "Int", 0, "Int", 0, "Int", 0, "Int", 0, "UInt", 0x13)
    return me
}
; Dark title bar, menus and scroll bars, where Windows supports them
DarkApp() {
    try {
        ux := DllCall("LoadLibrary", "Str", "uxtheme", "Ptr")
        DllCall(DllCall("GetProcAddress", "Ptr", ux, "Ptr", 135, "Ptr"), "Int", SHADE.light ? 3 : 2)
        DllCall(DllCall("GetProcAddress", "Ptr", ux, "Ptr", 136, "Ptr"))
    }
}
DarkWindow(g) {
    try DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", g.Hwnd, "Int", 20, "Int*", SHADE.light ? 0 : 1, "Int", 4)
    try DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", g.Hwnd, "Int", 35, "Int*", (SHADE.side & 255) << 16 | (SHADE.side & 0xFF00) | SHADE.side >> 16, "Int", 4)
}
DarkBars(ctl) {
    try DllCall("uxtheme\SetWindowTheme", "Ptr", ctl.Hwnd, "Str", SHADE.light ? "Explorer" : "DarkMode_Explorer", "Ptr", 0)
}

; ==================== window ====================
BuildUI() {
    global ui, c := Map(), pageParts := Map(), curPage := "", building := ""
    DarkApp()
    CoordMode "Menu", "Screen"
    ui := Gui("-MaximizeBox", "Bee Swarm Farm")
    ui.BackColor := Hex(SHADE.bg)
    ui.MarginX := 0, ui.MarginY := 0
    ui.SetFont("s10 c" Hex(SHADE.text), "Segoe UI")
    DarkWindow(ui)
    OnMessage(0x200, ObjBindMethod(Widget, "Moved"))
    OnMessage(0x20, ObjBindMethod(Widget, "Cursor"))

    ; --- side menu
    ui.AddText("x0 y0 w0 h0")
    c["logo"] := Widget(ui, 0, 0, 176, 86, DrawLogo, 0, SHADE.side)
    c["nav"] := Map()
    for i, name in PAGES
        c["nav"][name] := Widget(ui, 0, 86 + (i - 1) * 33, 176, 33, DrawNav.Bind(name), ((n, *) => OpenPage(n)).Bind(name), SHADE.side)
    c["update"] := Widget(ui, 0, 414, 176, 82, DrawUpdate, ClickUpdate, SHADE.side)
    c["status"] := Widget(ui, 0, 496, 176, 160, DrawStatus, 0, SHADE.side)


    BuildHome(), BuildFields(), BuildBees(), BuildStops(), BuildHotbar(), BuildOptions(), BuildThemes(), BuildResults(), BuildText()

    ; --- start, pause, stop
    building := ""
    c["start"] := PushButton(ui, 196, 598, 330, 42, "Start", "main", DoStart)
    c["pause"] := PushButton(ui, 538, 598, 182, 42, "Pause", "plain", DoPause)
    c["stop"] := PushButton(ui, 732, 598, 188, 42, "Stop", "plain", DoStop)
    ui.OnEvent("Close", (*) => ExitApp())
    FillFields(), FillJobs()
    OpenPage("Home")
    ui.Show("w940 h656")
    c["start"].ctl.Focus()
}
; Puts a control on the page being built
On(part) {
    pageParts[building].Push(part)
    return part
}
NewPage(name, hint) {
    global building := name
    pageParts[name] := []
    On(Label(ui, 196, 16, 300, 34, name, 22, -1, true))
    if (hint != "")
        On(Label(ui, 196, 48, 720, 22, hint, 13, SHADE.muted))
}
OpenPage(name) {
    global curPage
    if (name = curPage)
        return
    if (curPage != "")
        Fader.Over(178, 0, 762, 592, 230)
    if (name = "Home")
        PaintHome()
    SendMessage(0xB, 0, 0, ui)
    for p, parts in pageParts
        for part in parts
            part.Visible := p = name
    was := curPage, curPage := name
    SendMessage(0xB, 1, 0, ui)
    DllCall("RedrawWindow", "Ptr", ui.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x185)
    if (was != "")
        c["nav"][was].Paint()
    c["nav"][name].Paint()
    if (name = "Home" || name = "Results")
        CountUp()
}
; Numbers and graphs grow from nothing when you open their page
CountUp() {
    global grow := 0
    ids := curPage = "Home" ? ["htiles", "hgraph"] : ["rbig", "rnums", "rfields"]
    Anim.Run("grow", 800, GrowStep)
    GrowStep(t) {
        global grow := t
        for id in ids
            c[id].Paint()
    }
}

DrawLogo(cv, me) {
    cv.Hexagon(38, 42, 20, SHADE.honey)
    for q in [[38, 33.5], [30.5, 46.5], [45.5, 46.5]]
        cv.Hexagon(q[1], q[2], 6.8, Mix(SHADE.honey, SHADE.ink))
    cv.Text("Bee Swarm", 68, 20, 104, 22, 16, SHADE.text, true)
    cv.Text("Farm", 68, 40, 104, 22, 16, SHADE.honey, true)
}
; --- Home
BuildHome() {
    global building := "Home"
    pageParts["Home"] := []
    c["hero"] := On(Widget(ui, 196, 16, 724, 148, DrawHero))
    c["htiles"] := On(Widget(ui, 196, 174, 724, 76, DrawHomeTiles))
    c["hgraph"] := On(Widget(ui, 196, 260, 460, 320, DrawHoneyGraph))
    c["hnext"] := On(Widget(ui, 666, 260, 254, 320, DrawPlan, (*) => OpenPage("Fields")))
}
PaintHome() {
    for id in ["hero", "htiles", "hgraph", "hnext"]
        c[id].Paint()
}
PickedFields() {
    out := []
    for f in fields
        if (f.on)
            out.Push(f)
    return out
}
DrawHero(cv, me) {
    cv.Box(0, 0, 724, 148, 14, SHADE.card)
    cv.Clip(1, 3, 722, 142)
    DrawArt(cv, 440, 0, 284, 148, opt["anim"] ? A_TickCount / 1000 : 12.4)
    cv.Clip()
    big := paused ? "Paused" : recording ? "Recording your route" : running ? statusText : "Ready to farm"
    cv.Text(big, 24, 18, 484, 36, StrLen(big) > 34 ? 18 : 25, SHADE.text, true)
    on := PickedFields()
    if (running)
        t := "Running for " RunTime()
    else if (!on.Length)
        t := "Switch on a field on the Fields page, then press Start."
    else
        t := on.Length = 1 ? on[1].name " is switched on. Press Start when you're in the game." : on.Length " fields switched on. Press Start when you're in the game."
    cv.Text(t, 24, 54, 484, 22, 13, SHADE.muted)
    bag := running ? Max(0, bagLast) : 0
    since := me.HasProp("bagAt") ? A_TickCount - me.bagAt : 9999, me.bagAt := A_TickCount
    me.bag := me.HasProp("bag") && opt["anim"] ? me.bag + (bag - me.bag) * (1 - Exp(-since / 300)) : bag       ; glides to the new amount
    cv.Text("Bag", 24, 98, 40, 22, 13, SHADE.muted)
    cv.Box(62, 101, 340, 16, 8, SHADE.raised)
    if (me.bag > 1) {
        full := Max(16, 3.4 * me.bag), tone := bag >= opt["bagPct"] ? SHADE.red : SHADE.honey
        cv.Box(62, 101, full, 16, 8, tone)
        if (opt["anim"]) {
            x := 62 + Mod(A_TickCount / 9, full + 90) - 45
            cv.Clip(66, 102, Max(1, full - 8), 14)
            cv.Poly([[x - 12, 101], [x + 14, 101], [x + 4, 117], [x - 22, 117]], Blend(tone, 0xFFFFFF, 0.28))
            cv.Clip()
        }
    }
    cv.Text(running ? bag "%" : "-", 412, 98, 50, 22, 13, SHADE.text, true)
    ; the bee follows the end of the bag bar while it farms, and wanders about when it's waiting
    if (opt["anim"]) {
        t := A_TickCount / 1000
        if (running && !paused)
            bx := 66 + Max(16, 3.4 * me.bag) + 5 * Sin(t * 1.7), by := 91 + 4 * Sin(t * 3.1), left := false
        else
            bx := 590 + 74 * Sin(t * 0.62), by := 74 + 26 * Sin(t * 1.24) + 4 * Sin(t * 3.3), left := Cos(t * 0.62) < 0
        DrawFlyingBee(cv, bx, by, left, paused ? 0 : t)
    }
}
DrawFlyingBee(cv, x, y, left, t) {
    d := left ? -1 : 1, flap := Abs(Sin(t * 26))
    ink := 0x2B2118, wing := Blend(SHADE.card, 0xFFFFFF, SHADE.light ? 0.2 : 0.75)
    cv.Line([[x + d * 11, y - 5], [x + d * 15, y - 11]], SHADE.light ? ink : SHADE.muted, 1.4), cv.Dot(x + d * 15, y - 11, 1.7, SHADE.light ? ink : SHADE.muted)
    for q in [-3.5, 3]
        cv.Poly([[x + q, y - 6], [x + q - d * 7, y - 9 - 11 * flap], [x + q - d * 1, y - 12 - 9 * flap], [x + q + d * 4, y - 8]], wing, SHADE.light ? SHADE.muted : -1, 1)
    cv.Poly([[x - d * 12, y - 2], [x - d * 17, y], [x - d * 12, y + 2]], ink)
    cv.Box(x - 13, y - 8, 26, 16, 8, 0xFFC93C)
    cv.Box(x - d * 5 - 2, y - 7.6, 4.2, 15.2, 1, ink), cv.Box(x + d * 2 - 2, y - 8, 4.2, 16, 1, ink)
    cv.Dot(x + d * 8.4, y - 1.6, 1.9, ink)
}
; k = 0 gives a, k = 1 gives b
Blend(a, b, k) {
    k := Clamp(k, 0, 1)
    return Round((a >> 16) + ((b >> 16) - (a >> 16)) * k) << 16 | Round((a >> 8 & 255) + ((b >> 8 & 255) - (a >> 8 & 255)) * k) << 8 | Round((a & 255) + ((b & 255) - (a & 255)) * k)
}
DrawHomeTiles(cv, me) {
    went := ses ? A_TickCount - ses.began - ses.idle - (ses.pausedAt ? A_TickCount - ses.pausedAt : 0) : 0
    known := ses && ses.now >= 0
    list := [["Honey this session", known ? "+" Short(ses.made * grow) : "-", true], ["Honey an hour", known && went > 60000 ? Short(ses.made / went * 3600000 * grow) : "-", false]
        , ["Hive trips", ses ? ses.trips : "-", false], ["Your speed", ses ? "x" Round(speedSeen, 1) : "-", false]]
    for i, d in list {
        x := (i - 1) * 183.5
        cv.Box(x, 0, 173.5, 76, 10, SHADE.card)
        cv.Text(d[1], x + 16, 10, 150, 20, 12, SHADE.muted)
        cv.Text(d[2], x + 16, 32, 150, 34, 21, d[3] ? SHADE.honey : SHADE.text, true)
    }
}
; Honey made since you pressed Start
DrawHoneyGraph(cv, me) {
    cv.Box(0, 0, 460, 320, 12, SHADE.card)
    cv.Text("Honey made", 18, 10, 200, 24, 14, SHADE.text, true)
    if (track.Length < 2) {
        cv.Text(ses ? "Collecting the first few minutes..." : "Your honey shows up here while it runs.", 18, 36, 420, 22, 13, SHADE.muted)
        for k in [0, 1, 2, 3]
            cv.Line([[18, 100 + k * 60], [442, 100 + k * 60]], SHADE.raised, 1)
        return
    }
    last := track[track.Length], most := Max(1, last[2]), long := Max(1, last[1])
    cv.Text("+" Short(last[2]), 242, 10, 200, 24, 16, SHADE.honey, true, 2)
    for k in [0, 1, 2, 3] {
        cv.Line([[18, 100 + k * 60], [390, 100 + k * 60]], SHADE.raised, 1)
        cv.Text(Short(most * (3 - k) / 3), 392, 90 + k * 60, 52, 20, 11, SHADE.muted, false, 2)
    }
    pts := []
    for q in track
        pts.Push([18 + q[1] / long * 372, 280 - q[2] / most * 180 * grow])
    under := pts.Clone(), under.Push([pts[pts.Length][1], 280]), under.InsertAt(1, [18, 280])
    cv.Poly(under, Blend(SHADE.card, SHADE.honey, 0.16))
    cv.Line(pts, SHADE.honey, 2.4)
    cv.Dot(pts[pts.Length][1], pts[pts.Length][2], 4.5, SHADE.honey)
    cv.Text("Start", 18, 288, 80, 20, 11, SHADE.muted)
    cv.Text(LongTime(long), 290, 288, 100, 20, 11, SHADE.muted, false, 2)
}
DrawPlan(cv, me) {
    cv.Box(0, 0, 254, 320, 12, SHADE.card)
    cv.Text("Your fields", 18, 10, 150, 24, 14, SHADE.text, true)
    cv.Text("Change", 166, 10, 70, 24, 12, me.hover ? SHADE.honeyHot : SHADE.honey, false, 2)
    on := PickedFields()
    if (!on.Length)
        return cv.Text("None switched on yet. Click here to pick some.", 18, 42, 218, 50, 13, SHADE.muted, false, 0, true)
    for i, f in on {
        y := 42 + (i - 1) * 38
        if (i > 7) {
            cv.Text("and " (on.Length - 7) " more", 50, 304 - 24, 180, 22, 12, SHADE.muted)
            break
        }
        now := running && ses && ses.field = f.name
        if (now)
            cv.Box(8, y, 238, 34, 8, SHADE.raised)
        DrawFlower(cv, 30, y + 17, FLOWERS[f.name])
        cv.Text(f.name, 50, y, 130, 33, 13, SHADE.text, now)
        cv.Text(EnoughBees(f.name) ? f.mins "m" : BEESNEEDED[f.name] " bees", 166, y, 70, 33, 12, EnoughBees(f.name) ? SHADE.muted : SHADE.red, false, 2)
    }
}
ThemeNow() {
    for t in THEMES
        if (t.name = opt["theme"])
            return t
    return THEMES[1]
}
UseTheme() {
    m := ThemeColours(ThemeNow())
    for id, v in m.OwnProps()
        SHADE.%id% := v
}
; Mixes every colour the app uses from the few a theme gives
ThemeColours(t) {
    m := {bg: t.bg, card: t.card, text: t.text, honey: t.main, light: t.light, art: t.art}
    m.side := Blend(t.bg, t.light ? t.text : 0, t.light ? 0.05 : 0.28)
    m.raised := Blend(t.card, t.text, 0.075), m.hover := Blend(t.card, t.text, 0.135), m.line := Blend(t.card, t.text, 0.12)
    m.muted := Blend(t.bg, t.text, t.light ? 0.7 : 0.65), m.dim := Blend(t.card, t.text, t.light ? 0.58 : 0.45), m.off := Blend(t.card, t.text, t.light ? 0.28 : 0.2)
    m.honeyHot := Blend(t.main, t.light ? 0 : 0xFFFFFF, t.light ? 0.14 : 0.25)
    m.ink := t.light ? 0xFFFFFF : Blend(t.main, 0, 0.84)
    m.green := t.light ? 0x3C9A58 : 0x5FBF77, m.red := t.light ? 0xC23A2C : 0xF07A69
    return m
}
SetTheme(name) {
    Fader.Over(0, 0, 940, 656, 420)
    SetOpt("theme", name)
    UseTheme()
    DarkApp()
    for g in [ui, routeWin]
        if (g)
            g.BackColor := Hex(SHADE.bg), DarkWindow(g)
    for ctl, back in Recolour.boxes
        try ctl.Opt("Background" Hex(SHADE.%back%)), ctl.SetFont("c" Hex(SHADE.text))
    ; changing the font resets where the numbers sit
    for ctl, rc in Recolour.fits
        try SendMessage(0xB3, 0, rc, ctl)
    DarkBars(c["log"]), DarkBars(c["help"])
    ; what you're looking at first, then the rest
    here := Map()
    for part in pageParts[curPage]
        if (part is Widget)
            here[part.ctl.Hwnd] := 1, part.Paint()
    for h, me in Widget.all.Clone()
        if (!here.Has(h))
            try me.Paint()
    DllCall("RedrawWindow", "Ptr", ui.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x185)
}
; Edit boxes and lists, which Windows draws, and which of the app's colours sits behind them
class Recolour {
    static boxes := Map(), fits := Map()
}

; --- Themes
BuildThemes() {
    NewPage("Themes", "Click one to use it. " THEMES.Length " to pick from.")

    On(PushButton(ui, 790, 12, 130, 34, "Surprise me", "plain", RandomTheme))
    c["anim"] := On(Switch2(ui, 620, 15, 150, "Animations", opt["anim"], (v) => SetOpt("anim", v)))
    c["tchip"] := []
    for i, t in THEMES
        c["tchip"].Push(On(Widget(ui, 196 + Mod(i - 1, 4) * 182.6, 82 + (i - 1) // 4 * 55.6, 176, 50, DrawTheme.Bind(i), PickTheme.Bind(i))))
}
; Each one is drawn in its own colours, like a tiny copy of the app
DrawTheme(i, cv, me) {
    t := THEMES[i], m := ThemeColours(t), mine := t.name = ThemeNow().name
    cv.Box(0, 0, 176, 50, 10, mine ? SHADE.text : Blend(SHADE.line, SHADE.muted, me.glow))
    e := mine ? 2.5 : 1
    cv.Box(e, e, 176 - 2 * e, 50 - 2 * e, 9, m.bg)
    cv.Box(e, e, 34, 50 - 2 * e, 9, m.side)
    cv.Hexagon(18, 16, 7, m.honey)
    cv.Box(11, 29, 14, 3, 1.5, m.dim), cv.Box(11, 36, 10, 3, 1.5, m.dim)
    cv.Box(42, 7, 127, 36, 6, m.card)
    cv.Text(t.name, 51, 8, 116, 19, 12, m.text, true)
    cv.Box(51, 31, 42, 6, 3, m.honey), cv.Box(97, 31, 26, 6, 3, m.raised), cv.Box(127, 31, 16, 6, 3, m.off)
    if (mine)
        cv.Dot(157, 34, 6.5, m.honey), cv.Line([[154, 34], [156.3, 36.4], [160.2, 31.8]], m.ink, 1.7)
}
PickTheme(i, *) => SetTheme(THEMES[i].name)
RandomTheme() {
    loop
        t := THEMES[Random(1, THEMES.Length)]
    until (t.name != ThemeNow().name)
    SetTheme(t.name)
}
; The picture on the right of the Home page. k fades it out towards the middle
DrawArt(cv, x0, y0, w, h, T) {
    ; brighter towards the right, so it stays out of the way of the words
    Tone(x, k) => Blend(SHADE.card, SHADE.honey, k * Clamp((x - x0) / w, 0.06, 1))
    Rnd(n) => Mod(Abs(Sin(n * 12.9898) * 43758.5453), 1)       ; the same "random" numbers every time
    Turned(x, y, r, a) => [x + r * Cos(a), y + r * Sin(a)]
    switch SHADE.art {
        case "hex":
            Loop 8 {
                cl := A_Index - 1
                Loop 5 {
                    hx := x0 + w - 24 - cl * 39, hy := y0 + (A_Index - 1) * 45 + (Mod(cl, 2) ? 22 : 0) - 8
                    wave := 0.5 + 0.5 * Sin(T * 1.5 + cl * 0.8 - A_Index * 0.9)
                    cv.Hexagon(hx, hy, 19 + 2 * wave, Tone(hx, 0.12 + 0.34 * wave))
                }
            }
        case "flowers":
            Loop 9 {
                n := A_Index, x := x0 + 26 + (n - 1) * (w - 40) / 8, y := y0 + 28 + 92 * Rnd(n + 4) + 4 * Sin(T * 0.9 + n), q := 11 + 10 * Rnd(n + 20), a := 0.35 * Sin(T * 0.7 + n * 1.7)
                Loop 5
                    pt := Turned(x, y, q * 0.72, a + (A_Index * 72 - 90) * 0.0174533), cv.Dot(pt[1], pt[2], q * 0.52, Tone(x, 0.52))
                cv.Dot(x, y, q * 0.42, Tone(x, 0.24))
            }
        case "bubbles":
            Loop 15 {
                n := A_Index, q := 5 + 20 * Rnd(n + 7) ** 1.6, span := h + 2 * q
                x := x0 + 12 + Rnd(n) * (w - 28) + 6 * Sin(T * 0.8 + n * 2), y := y0 + h + q - Mod(T * (9 + 16 * Rnd(n + 31)) + Rnd(n + 60) * span, span)
                cv.Dot(x, y, q, Tone(x, 0.24 + 0.2 * Rnd(n + 44))), cv.Dot(x - q * 0.32, y - q * 0.34, q * 0.2, Tone(x, 0.75))
            }
        case "stripes":
            Loop 13
                x := x0 + 8 + (A_Index - 1) * 21.5, bh := (h - 28) * (0.22 + 0.74 * (0.5 + 0.5 * Sin(T * (1.1 + 0.9 * Rnd(A_Index)) + A_Index * 1.3))), cv.Box(x, y0 + h - 14 - bh, 13, bh, 6.5, Tone(x, 0.5))
        case "stars":
            Loop 34 {
                n := A_Index, x := x0 + w - Mod(Rnd(n) * w + T * (2 + 5 * Rnd(n + 12)), w), y := y0 + 8 + Rnd(n + 50) * (h - 16)
                q := (1 + 4.6 * Rnd(n + 90) ** 2) * (0.75 + 0.25 * Sin(T * (1.4 + 2 * Rnd(n + 5)) + n))
                cv.Poly([[x, y - q * 2], [x + q * 0.5, y - q * 0.5], [x + q * 2, y], [x + q * 0.5, y + q * 0.5], [x, y + q * 2], [x - q * 0.5, y + q * 0.5], [x - q * 2, y], [x - q * 0.5, y - q * 0.5]], Tone(x, 0.45 + 0.4 * Sin(T * 2 + n * 1.9)))
            }
        case "snow":
            Loop 12 {
                n := A_Index, q := 5 + 14 * Rnd(n + 7) ** 1.5, span := h + 2 * q
                x := x0 + 10 + Rnd(n) * (w - 24) + 9 * Sin(T * 0.6 + n * 2), y := y0 - q + Mod(T * (8 + 13 * Rnd(n + 31)) + Rnd(n + 60) * span, span), spin := T * 0.35 * (Mod(n, 2) ? 1 : -1) + n
                tint := Tone(x, 0.62)
                Loop 6 {
                    a := spin + A_Index * 1.0472, tip := Turned(x, y, q, a)
                    cv.Line([[x, y], tip], tint, q > 11 ? 1.9 : 1.4)
                    if (q > 8)
                        base := Turned(x, y, q * 0.55, a), cv.Line([Turned(base[1], base[2], q * 0.32, a + 0.7), base, Turned(base[1], base[2], q * 0.32, a - 0.7)], tint, 1.4)
                }
            }
    }
}

; --- My bees
BuildBees() {
    NewPage("My bees", "Click the bees you have. It loops back over the flowers in time to grab the tokens they drop.")
    c["bchip"] := []
    for i, b in BEES
        c["bchip"].Push(On(Widget(ui, 196 + Mod(i - 1, 5) * 146, 80 + (i - 1) // 5 * 42, 140, 38, DrawBee.Bind(i), ClickBee.Bind(i))))
    c["binfo"] := On(Widget(ui, 210, 512, 420, 60, DrawBeeInfo, 0, SHADE.card))
    c["beeTokens"] := On(Switch2(ui, 646, 516, 260, "Collect tokens while farming", opt["beeTokens"], (v) => (SetOpt("beeTokens", v), BeesChanged()), SHADE.card))
    On(PushButton(ui, 806, 546, 100, 28, "Clear", "quiet", ClearBees, SHADE.card))
    On(Card(ui, 196, 504, 724, 76))
}
HasBee(name) => InStr("|" opt["myBees"] "|", "|" name "|") ? true : false
DrawBee(i, cv, me) {
    b := BEES[i], mine := HasBee(b.name)
    tint := b.col = "r" ? 0xE05A4E : b.col = "b" ? 0x5A9BF0 : 0xE9DFC4
    cv.Box(0, 0, 140, 38, 9, Blend(mine ? SHADE.raised : SHADE.card, SHADE.hover, me.glow), mine ? SHADE.honey : -1)
    cv.Hexagon(18, 19, 9.5, mine ? tint : Blend(SHADE.card, tint, 0.35))
    if (mine)
        cv.Line([[14, 19], [17, 22.5], [22.5, 15.5]], b.col = "w" ? 0x3A3020 : 0xFFFFFF, 2)
    cv.Text(b.name, 34, 3, 102, 18, 13, mine ? SHADE.text : SHADE.muted, mine)
    cv.Text(b.drops = "" ? "no tokens" : b.drops, 34, 19, 104, 15, 10, mine ? SHADE.muted : SHADE.dim)
}
ClickBee(i, me, *) {
    name := BEES[i].name, out := ""
    for b in BEES
        if (b.name = name ? !HasBee(name) : HasBee(b.name))
            out .= (out = "" ? "" : "|") b.name
    SetOpt("myBees", out)
    me.Paint(), BeesChanged()
}
ClearBees() {
    SetOpt("myBees", "")
    for chip in c["bchip"]
        chip.Paint()
    BeesChanged()
}
BeesChanged() {
    c["binfo"].Paint(), c["fmap"].Paint()
}
; Seconds until the quickest token your bees drop is gone, or 0 if there's nothing to loop back for
TokenLife() {
    if (!opt["beeTokens"])
        return 0
    best := 0
    for b in BEES
        if (b.life && HasBee(b.name) && (!best || b.life < best))
            best := b.life
    return best
}
DrawBeeInfo(cv, me) {
    n := 0, quick := "", life := TokenLife()
    for b in BEES
        if (HasBee(b.name)) {
            n += 1
            if (b.life && b.life = life && StrLen(quick) < 50)
                quick .= (quick = "" ? "" : ", ") b.name
        }
    cv.Text(n ? n (n = 1 ? " kind of bee picked" : " kinds of bee picked") : "No bees picked yet", 0, 2, 420, 22, 14, SHADE.text, true)
    t := !n ? "It walks its normal pattern until you pick some." : !opt["beeTokens"] ? "Token collecting is off, so it walks its normal pattern."
        : !life ? "These don't drop tokens to loop back for." : "Quickest tokens last " life " seconds, so it goes back over each bit within that time."
    cv.Text(t, 0, 25, 420, 34, 12, SHADE.muted, false, 0, true)
}
; Turns one straight walk into short loops: along, a little to the side, back, across, and along again. Every flower gets
; passed again before the tokens dropped there are gone. at = where you are, in ms of walking from the middle of the field
TokenLoops(st, at) {
    life := TokenLife(), way := st[1], left := st[2]
    static step := Map("w", [0, 1], "s", [0, -1], "d", [1, 0], "a", [-1, 0]), back := Map("w", "s", "s", "w", "a", "d", "d", "a", "wd", "sa", "sa", "wd", "wa", "sd", "sd", "wa")
    out := []
    if (!life || way = "" || !back.Has(way)) {
        out.Push(st)
    } else {
        fast := Clamp(speedSeen, 1, 2.5)
        side := StrLen(way) = 1 ? Tiles(2.5) : 0
        leg := Max(Tiles(3), life * 400 * fast - side)       ; there and back in 80% of the time
        if (way = "w" || way = "s")
            over := at[1] > 0 ? "a" : "d"
        else
            over := at[2] > 0 ? "s" : "w"
        while (left > 1) {
            go := left < leg * 1.4 ? left : leg
            out.Push([way, go])
            if (go >= Tiles(3)) {
                if (side)
                    out.Push([over, side])
                out.Push([back[way], go])
                if (side)
                    out.Push([back[over], side])
                out.Push([way, go])
            }
            left -= go
        }
    }
    k := StrLen(way) = 2 ? 0.707 : 1
    Loop Parse, way
        at[1] += step[A_LoopField][1] * st[2] * k, at[2] += step[A_LoopField][2] * st[2] * k
    return out
}
DrawNav(name, cv, me) {
    here := name = curPage
    if (here || me.glow)
        cv.Box(10, 1, 156, 31, 8, here ? SHADE.raised : Blend(SHADE.side, SHADE.text, 0.06 * me.glow))
    if (here)
        cv.Box(10, 8, 3, 17, 1.5, SHADE.honey)
    DrawIcon(cv, name, 30 + (here ? 0 : 2 * me.glow), 16.5, here ? SHADE.honey : Blend(SHADE.muted, SHADE.honey, me.glow * 0.8))
    cv.Text(name, 50 + (here ? 0 : 3 * me.glow), 0, 114, 32, 14, here ? SHADE.text : SHADE.muted, here)
}
; Little line drawings for the menu, about 16 across, centred on x, y
DrawIcon(cv, name, x, y, col2) {
    P(list*) {
        out := []
        Loop list.Length // 2
            out.Push([x + list[A_Index * 2 - 1], y + list[A_Index * 2]])
        return out
    }
    switch name {
        case "Home": cv.Line(P(-7, 0, 0, -7, 7, 0), col2), cv.Line(P(-5, -1, -5, 7, 5, 7, 5, -1), col2)
        case "Fields":
            Loop 5
                cv.Dot(x + 4.8 * Cos((A_Index * 72 - 90) * 0.0174533), y + 4.8 * Sin((A_Index * 72 - 90) * 0.0174533), 3, col2)
            cv.Dot(x, y, 2.4, SHADE.side)
        case "My bees":
            cv.Dot(x - 3.5, y - 4, 3.2, col2), cv.Dot(x + 3.5, y - 4, 3.2, col2)
            cv.Box(x - 7, y - 2, 14, 9, 4.5, col2)
            cv.Box(x - 2.8, y - 2, 2, 9, 0.5, SHADE.side), cv.Box(x + 1.6, y - 2, 2, 9, 0.5, SHADE.side)
        case "Extra stops": cv.Dot(x, y - 2, 5.5, col2), cv.Poly(P(-4.6, 1, 4.6, 1, 0, 8), col2), cv.Dot(x, y - 2, 2, SHADE.side)
        case "Hotbar":
            for dx in [-6, 0, 6]
                cv.Box(x + dx - 2.4, y - 3, 5, 6.5, 1.5, dx = -6 ? col2 : -1, col2)
        case "Options":
            for k, dx in [-3, 3, -1]
                cv.Line(P(-7, (k - 2) * 5, 7, (k - 2) * 5), col2, 1.5), cv.Dot(x + dx, y + (k - 2) * 5, 2.4, col2)
        case "Themes":
            cv.Dot(x, y, 7.5, col2)
            for q in [[-3.2, -2.6], [1.2, -4], [4, -0.6]]
                cv.Dot(x + q[1], y + q[2], 1.5, SHADE.side)
            cv.Dot(x + 1.8, y + 4.2, 2.6, SHADE.side)
        case "Results": cv.Box(x - 7, y, 4, 7, 1, col2), cv.Box(x - 2, y - 7, 4, 14, 1, col2), cv.Box(x + 3, y - 3, 4, 10, 1, col2)
        case "Log":
            for k, wide in [7, 3, 6]
                cv.Line(P(-7, (k - 2) * 5, wide, (k - 2) * 5), col2, 1.7)
        case "Help": cv.Dot(x, y, 7.5, col2), cv.Text("?", x - 8, y - 9, 16, 18, 12, SHADE.side, true, 1)
    }
}
DrawStatus(cv, me) {
    light := paused ? SHADE.honey : running ? SHADE.green : SHADE.off
    cv.Box(10, 6, 156, 142, 10, SHADE.card)
    if (running && !paused && opt["anim"]) {      ; a ring that spreads out
        t := Mod(A_TickCount, 1600) / 1600
        cv.Dot(27, 26, 5 + 6 * t, Blend(SHADE.card, light, 0.55 * (1 - t)))
    }
    cv.Dot(27, 26, 5, light)
    cv.Text(paused ? "Paused" : recording ? "Recording" : running ? "Running" : "Not running", 40, 14, 120, 24, 13, SHADE.text, true)
    cv.Text(statusText, 22, 42, 136, 74, 12, SHADE.muted, false, 0, true)
    if (running && startedAt)
        cv.Text(RunTime(), 22, 118, 136, 22, 14, SHADE.honey, true)
}
RunTime() {
    s := (A_TickCount - startedAt) // 1000
    return Format("{}:{:02}:{:02}", s // 3600, Mod(s // 60, 60), Mod(s, 60))
}
DrawFlower(cv, x, y, cols, dim := false) {
    if (SHADE.light && !dim)      ; an edge, so white flowers show up on white
        Loop 5
            cv.Dot(x + 5 * Cos((A_Index * 72 - 90) * 0.0174533), y + 5 * Sin((A_Index * 72 - 90) * 0.0174533), 4.6, SHADE.off)
    Loop 5 {
        a := (A_Index * 72 - 90) * 0.0174533
        cv.Dot(x + 5 * Cos(a), y + 5 * Sin(a), 3.7, dim ? SHADE.dim : cols[Mod(A_Index, cols.Length) + 1])
    }
    cv.Dot(x, y, 2.9, dim ? SHADE.off : 0xFFE9A8)
}

; --- Fields
BuildFields() {
    NewPage("Fields", "")
    On(Label(ui, 196, 48, 318, 22, "Click a field to change it. Flick its switch to farm it.", 13, SHADE.muted))
    ; which hive is yours, in the order you see them when facing the hives
    c["hive"] := On(Widget(ui, 520, 10, 232, 62, DrawHives, PickHive))
    On(Label(ui, 768, 12, 152, 20, "Movement speed", 12, SHADE.muted))
    c["speedNow"] := On(Stepper(ui, 768, 34, 152, opt["speedNow"], 10, 100, (v) => SetOpt("speedNow", v), 0.1, 1))

    c["fchip"] := []
    Loop fields.Length {
        i := A_Index
        c["fchip"].Push(On(Widget(ui, 196 + Mod(i - 1, 2) * 202, 84 + (i - 1) // 2 * 50, 196, 46, DrawFieldChip.Bind(i), ClickField.Bind(i))))
    }
    On(PushButton(ui, 398, 486, 95, 42, "Tick all", "quiet", () => TickFields(1)))
    On(PushButton(ui, 499, 486, 95, 42, "Untick all", "quiet", () => TickFields(0)))
    On(PushButton(ui, 196, 542, 196, 34, "Move earlier", "quiet", () => MoveField(-1)))
    On(PushButton(ui, 398, 542, 196, 34, "Move later", "quiet", () => MoveField(1)))

    ; the field you clicked
    k := SHADE.card
    c["fhead"] := On(Widget(ui, 622, 92, 284, 34, (cv, me) => (DrawFlower(cv, 10, 17, FLOWERS[fields[selField].name]), cv.Text(fields[selField].name, 26, 0, 256, 33, 17, SHADE.text, true)), 0, k))
    c["fmap"] := On(Widget(ui, 622, 130, 284, 122, DrawFieldMap, 0, k))
    Row(n, t) => On(Label(ui, 622, 262 + n * 34, 116, 28, t, 13, SHADE.muted, false, 0, k))
    Row(0, "Get there by"), c["fgo"] := On(Picker(ui, 742, 262, 164, [""], 1, FieldEdited, k))
    Row(1, "Minutes in field"), c["fmins"] := On(Stepper(ui, 786, 296, 120, 10, 1, 600, FieldEdited, 1, 0, k))
    Row(2, "Pattern"), c["fpat"] := On(Picker(ui, 742, 330, 164, PATTERNS, 1, FieldEdited, k))
    Row(3, "Side to side %"), c["fw"] := On(Stepper(ui, 786, 364, 120, 60, 10, 100, FieldEdited, 5, 0, k))
    Row(4, "Up and down %"), c["fl"] := On(Stepper(ui, 786, 398, 120, 60, 10, 100, FieldEdited, 5, 0, k))
    Row(5, "Rows"), c["frows"] := On(Stepper(ui, 786, 432, 120, 3, 1, 12, FieldEdited, 1, 0, k))
    c["fspr"] := On(Switch2(ui, 622, 466, 284, "Place sprinkler here", 1, FieldEdited, k))
    On(PushButton(ui, 622, 502, 138, 32, "Test getting there", "plain", () => StartTest("field", fields[selField].name), k))
    c["fown"] := On(PushButton(ui, 768, 502, 138, 32, "My own route...", "plain", OwnRouteMenu, k))
    On(PushButton(ui, 622, 540, 284, 30, "Use this pattern and size for every field", "quiet", CopyToAll, k))
    On(Card(ui, 608, 84, 312, 496))
}
DrawHives(cv, me) {
    cv.Text("Your hive, as you face them", 0, 0, 232, 18, 12, SHADE.muted)
    Loop 6 {
        n := 7 - A_Index, x := 17 + (A_Index - 1) * 31, mine := opt["hive"] = n
        cv.Hexagon(x, 42, 16, mine ? SHADE.honey : Blend(SHADE.raised, SHADE.hover, me.glow))
        cv.Text(n, x - 15, 31, 30, 22, 13, mine ? SHADE.ink : SHADE.muted, mine, 1)
    }
    cv.Text("cannon", 190, 31, 44, 21, 11, SHADE.muted)
}
PickHive(me, x, y) {
    if (y < 24 || x > 188)
        return
    SetOpt("hive", 7 - Clamp(Floor((x - 1.5) / 31) + 1, 1, 6))
    me.Paint()
}
DrawFieldChip(i, cv, me) {
    f := fields[i], here := i = selField
    cv.Box(0, 0, 196, 46, 10, Blend(here ? SHADE.raised : SHADE.card, SHADE.hover, me.glow), here ? SHADE.honey : -1)
    DrawFlower(cv, 20, 23, FLOWERS[f.name], !f.on)
    cv.Text(f.name, 37, 5, 116, 20, 13, f.on ? SHADE.text : SHADE.muted, f.on)
    if (EnoughBees(f.name))
        cv.Text(ByText(f) ", " f.mins " min", 37, 23, 116, 17, 11, SHADE.muted)
    else
        cv.Text("Needs " BEESNEEDED[f.name] " bees", 37, 23, 116, 17, 11, SHADE.red)
    DrawSwitch(cv, 152, 13, f.on, SwitchAt(me, f.on))
}
ClickField(i, me, x, y) {
    global selField
    if (x > 146) {
        fields[i].on := !fields[i].on
        SaveSoon()
    }
    was := selField, selField := i
    c["fchip"][was].Paint(), me.Paint()
    if (was != i)
        ShowField()
}
; The field from above with the path it will walk
DrawFieldMap(cv, me) {
    f := fields[selField], size := FIELDSIZE[f.name]
    k := Min(264 / size[1], 104 / size[2]), w := size[1] * k, h := size[2] * k
    x0 := (284 - w) / 2, y0 := (122 - h) / 2
    cv.Box(x0, y0, w, h, 6, 0x2F4A2C)
    ; flowers
    cols := FLOWERS[f.name], step := Max(3 * k, 9), n := 0
    yy := y0 + step / 2
    while (yy < y0 + h - 2) {
        xx := x0 + step / 2
        while (xx < x0 + w - 2) {
            cv.Dot(xx, yy, 1.5, Mix(cols[Mod(n, cols.Length) + 1], 0x2F4A2C)), n += 1
            xx += step
        }
        yy += step
    }
    unit := Tiles(1), across := size[1] * f.w / 100, updown := size[2] * f.l / 100
    x := size[1] / 2, y := size[2] / 2
    if (f.pat <= 3 || f.pat = 9)
        x += across / 2, y -= updown / 2
    pts := [[x0 + x * k, y0 + y * k]]
    corner := f.pat <= 3 || f.pat = 9, at := corner ? [across * unit / 2, updown * unit / 2] : [0, 0], all := []
    for whole in PatternSteps(f.pat, across * unit, updown * unit, f.rows)
        all.Push(TokenLoops(whole, at)*)
    for st in all {
        d := st[2] / unit * (StrLen(st[1]) = 2 ? 0.707 : 1)
        Loop Parse, st[1]
            switch A_LoopField {
                case "w": y -= d
                case "s": y += d
                case "a": x -= d
                case "d": x += d
            }
        pts.Push([x0 + x * k, y0 + y * k])
    }
    if (opt["bg"])
        pts := [[x0 + w / 2, y0 + h / 2]]
    if (pts.Length > 1 && f.pat != 8)
        cv.Line(pts, SHADE.light ? 0xFFD257 : SHADE.honey, 1.8)
    if (f.spr && opt["sprSlot"] && opt["sprCount"] > 1)
        for spot in SprinklerSpots(f.name) {
            sx := x0 + (size[1] / 2 + spot[1]) * k, sy := y0 + (size[2] / 2 - spot[2]) * k
            cv.Dot(sx, sy, 6, SHADE.ink), cv.Dot(sx, sy, 4.5, 0x5FC8F5)
        }
    cv.Dot(x0 + w / 2, y0 + h / 2, 5, 0xFFFFFF)
    cv.Dot(x0 + w / 2, y0 + h / 2, 3, SHADE.ink)
}
Mix(a, b) => ((a >> 16) + (b >> 16)) // 2 << 16 | ((a >> 8 & 255) + (b >> 8 & 255)) // 2 << 8 | ((a & 255) + (b & 255)) // 2

SetOpt(key, v) {
    opt[key] := v
    SaveSoon()
}
GoNames(name) => [UsesCannon(name) ? "Cannon + glider" : "Auto walk", "My own route", "I'm standing there"]
EnoughBees(name) => !BEESNEEDED.Has(name) || opt["bees"] >= BEESNEEDED[name]
ByText(f) => f.go = 1 ? (UsesCannon(f.name) ? "Cannon" : "Auto walk") : f.go = 3 ? "Stay there" : HasRoute("field", f.name) ? "My route" : "No route yet"
FillFields() {
    for chip in c["fchip"]
        chip.Paint()
    ShowField()
}
ShowField() {
    global loadingUI := true
    f := fields[selField]
    c["fgo"].items := GoNames(f.name), c["fgo"].Choose(f.go)
    c["fmins"].Value := f.mins, c["fpat"].Choose(f.pat), c["fw"].Value := f.w
    c["fl"].Value := f.l, c["frows"].Value := f.rows, c["fspr"].Value := f.spr
    loadingUI := false
    c["fhead"].Paint(), c["fmap"].Paint()
}
FieldEdited(*) {
    if (loadingUI)
        return
    f := fields[selField]
    f.go := c["fgo"].Value, f.mins := c["fmins"].Value, f.pat := c["fpat"].Value, f.w := c["fw"].Value
    f.l := c["fl"].Value, f.rows := c["frows"].Value, f.spr := c["fspr"].Value
    c["fchip"][selField].Paint(), c["fmap"].Paint()
    SaveSoon()
}
OwnRouteMenu() {
    name := fields[selField].name, m := Menu()
    m.Add("Build it from steps", (*) => OpenBuilder("field", name))
    m.Add("Record me walking it", (*) => StartRecord("field", name))
    m.Add("Delete my route", (*) => DeleteRoute("field", name))
    if (!HasRoute("field", name))
        m.Disable("Delete my route")
    WinGetPos &x, &y, , &h, c["fown"].ctl
    m.Show(x, y + h + 2)
}
CopyToAll() {
    f := fields[selField]
    for g in fields
        g.pat := f.pat, g.w := f.w, g.l := f.l, g.rows := f.rows
    FillFields()
    SaveSoon()
}
MoveField(dir) {
    global selField
    to := selField + dir
    if (busy || to < 1 || to > fields.Length)
        return
    tmp := fields[selField], fields[selField] := fields[to], fields[to] := tmp
    selField := to
    FillFields()
    SaveSoon()
}
TickFields(v) {
    for f in fields
        f.on := v
    FillFields()
    SaveSoon()
}

; --- Extra stops
BuildStops() {
    NewPage("Extra stops", "Places to visit between fields. Each one needs a route that ends with pressing E.")
    c["jchip"] := []
    Loop jobs.Length {
        i := A_Index
        c["jchip"].Push(On(Widget(ui, 196 + Mod(i - 1, 2) * 202, 84 + (i - 1) // 2 * 50, 196, 46, DrawStopChip.Bind(i), ClickStop.Bind(i))))
    }
    k := SHADE.card
    c["jhead"] := On(Widget(ui, 622, 92, 284, 34, (cv, me) => cv.Text(jobs[selJob].name, 0, 0, 284, 33, 17, SHADE.text, true), 0, k))
    On(Label(ui, 622, 134, 150, 28, "Visit every (minutes)", 13, SHADE.muted, false, 0, k))
    c["jmins"] := On(Stepper(ui, 786, 134, 120, 60, 1, 5000, JobEdited, 5, 0, k))
    On(PushButton(ui, 622, 174, 138, 34, "Build route", "plain", () => OpenBuilder("stop", jobs[selJob].name), k))
    On(PushButton(ui, 768, 174, 138, 34, "Record route", "plain", () => StartRecord("stop", jobs[selJob].name), k))
    On(PushButton(ui, 622, 216, 138, 34, "Test route", "plain", () => StartTest("stop", jobs[selJob].name), k))
    On(PushButton(ui, 768, 216, 138, 34, "Delete route", "quiet", () => DeleteRoute("stop", jobs[selJob].name), k))
    On(Card(ui, 608, 84, 312, 182))
    On(Label(ui, 622, 284, 290, 130, "The Beesmas and custom stops can be anything you want to walk to and press E on.`n`nCheck the times against the cooldowns in the game and change any that are off.", 13, SHADE.muted, false, 0, -1, true))
}
DrawStopChip(i, cv, me) {
    j := jobs[i], here := i = selJob, ready := HasRoute("stop", j.name)
    cv.Box(0, 0, 196, 46, 10, Blend(here ? SHADE.raised : SHADE.card, SHADE.hover, me.glow), here ? SHADE.honey : -1)
    cv.Text(j.name, 14, 5, 138, 20, 12, j.on ? SHADE.text : SHADE.muted, j.on)
    cv.Text(ready ? "Every " j.mins " min" : "No route yet", 14, 23, 136, 17, 11, ready ? SHADE.muted : Blend(SHADE.card, SHADE.honey, SHADE.light ? 0.85 : 0.6))
    DrawSwitch(cv, 152, 13, j.on, SwitchAt(me, j.on))
}
ClickStop(i, me, x, y) {
    global selJob
    if (x > 146) {
        jobs[i].on := !jobs[i].on
        SaveSoon()
    }
    was := selJob, selJob := i
    c["jchip"][was].Paint(), me.Paint()
    ShowJob()
}
FillJobs() {
    for chip in c["jchip"]
        chip.Paint()
    ShowJob()
}
ShowJob() {
    c["jmins"].Value := jobs[selJob].mins
    c["jhead"].Paint()
}
JobEdited(v) {
    jobs[selJob].mins := v
    c["jchip"][selJob].Paint()
    SaveSoon()
}

; --- Hotbar
BuildHotbar() {
    NewPage("Hotbar", "Use hotbar items by themselves. Leave a slot off to keep its item safe.")
    k := SHADE.card
    Loop 7 {
        i := A_Index, y := 92 + (i - 1) * 46
        On(Widget(ui, 210, y, 36, 36, DrawSlot.Bind(i), 0, k))
        c["smode" i] := On(Picker(ui, 262, y + 4, 190, SLOTMODES, slots[i].mode, SlotEdited, k))
        c["smins" i] := On(Stepper(ui, 466, y + 4, 120, slots[i].mins, 1, 5000, SlotEdited, 1, 0, k))
        On(Label(ui, 596, y + 4, 60, 28, "minutes", 13, SHADE.muted, false, 0, k))
    }
    On(Card(ui, 196, 84, 460, 336))
    On(Label(ui, 686, 126, 110, 28, "Hotbar slot", 13, -1, false, 0, k))
    c["sprSlot"] := On(Stepper(ui, 806, 126, 100, opt["sprSlot"], 0, 7, SprEdited.Bind("sprSlot"), 1, 0, k))
    On(Label(ui, 686, 162, 110, 28, "How many", 13, -1, false, 0, k))
    c["sprCount"] := On(Stepper(ui, 806, 162, 100, opt["sprCount"], 1, 4, SprEdited.Bind("sprCount"), 1, 0, k))
    On(Label(ui, 686, 198, 116, 28, "Flowers apart", 13, -1, false, 0, k))
    c["sprApart"] := On(Stepper(ui, 806, 198, 100, opt["sprApart"], 1, 30, SprEdited.Bind("sprApart"), 1, 0, k))
    On(Label(ui, 686, 236, 222, 120, "Placed each time you reach a field, so leave its slot off on the left. Slot 0 means no sprinkler.`n`nPlacing more than 1 needs a better sprinkler, like Silver Soakers for 2. The blue dots on the field map show where they go.", 12, SHADE.muted, false, 0, k, true))
    On(Card(ui, 672, 84, 248, 280, "Sprinklers"))
}
DrawSlot(i, cv, me) {
    spr := opt["sprSlot"] = i, on := slots[i].mode > 1
    cv.Box(0, 0, 36, 36, 9, SHADE.bg, spr || on ? SHADE.honey : SHADE.line)
    cv.Text(i, 0, 0, 36, 35, 15, spr || on ? SHADE.honey : SHADE.muted, true, 1)
}
SprEdited(key, v) {
    SetOpt(key, v)
    for part in pageParts["Hotbar"]
        if (part is Widget)
            part.Paint()
    c["fmap"].Paint()
}
SlotEdited(*) {
    if (!c.Has("smins7"))
        return
    Loop 7
        slots[A_Index].mode := c["smode" A_Index].Value, slots[A_Index].mins := c["smins" A_Index].Value
    for part in pageParts["Hotbar"]
        if (part is Widget && part.w = 36)
            part.Paint()
    SaveSoon()
}

; --- Options
BuildOptions() {
    NewPage("Options", "Everything saves by itself.")
    k := SHADE.card
    x := 0, w := 0, y := 0
    Begin2(cx, cy, cw) => (x := cx + 14, y := cy + 36, w := cw - 28)
    Flick(key, t, short := 0) => (c[key] := On(Switch2(ui, x, y, w - short, t, opt[key], (v) => (SetOpt(key, v), key = "bg" ? c["fmap"].Paint() : 0), k)), y += 29)
    Both(key, t, nkey, lo, hi, step := 1) => (c[nkey] := On(Stepper(ui, x + w - 142, y, 96, opt[nkey], lo, hi, (v) => SetOpt(nkey, v), step, 0, k)), On(Label(ui, x, y, w - 146, 28, t, 13, -1, false, 0, k))
        , c[key] := On(Switch2(ui, x + w - 40, y, 40, "", opt[key], (v) => SetOpt(key, v), k)), y += 29)
    Count(key, t, lo, hi, step := 1) => (On(Label(ui, x, y, w - 116, 28, t, 13, -1, false, 0, k)), c[key] := On(Stepper(ui, x + w - 112, y, 112, opt[key], lo, hi, (v) => (SetOpt(key, v), key = "bees" ? FillFields() : 0), step, 0, k)), y += 29)
    Choice(key, t, list) => (On(Label(ui, x, y, w - 156, 28, t, 13, -1, false, 0, k)), c[key] := On(Picker(ui, x + w - 152, y, 152, list, Clamp(opt[key], 1, list.Length), (p) => SetOpt(key, p.Value), k)), y += 29)

    Begin2(196, 78, 356)
    Count("bees", "How many bees you have", 1, 50)
    Flick("convert", "Make honey between fields")
    Both("bagFull", "Go when bag is this % full", "bagPct", 50, 100, 5)
    Flick("walkHome", "Walk to the hive, don't reset")
    Count("convertSecs", "Honey seconds if unsure", 1, 3600, 10)
    Flick("diedBack", "Go back to the field if I die")
    Count("respawnSecs", "Seconds to respawn", 3, 60)
    On(Card(ui, 196, 78, 356, 246, "Hive"))

    Begin2(196, 332, 356)
    Both("stopOn", "Stop after this many hours", "stopHours", 1, 72)
    Flick("closeRoblox", "Close Roblox when the time is up")
    Flick("bg", "Background mode (stand still, see Help)")
    Flick("minimise", "Hide this window when it starts")
    Flick("overlay", "Show status in the corner of the screen")
    Flick("beep", "Beep on start and stop")
    Flick("results", "Show my results when it stops")
    On(Card(ui, 196, 332, 356, 246, "Running"))

    Begin2(564, 78, 356)
    Choice("click", "Collecting", CLICKMODES)
    Choice("facing", "Finding the hive", ["Check the screen", "Always turn around", "Don't turn"])
    Flick("haste", "Adjust for haste")
    Flick("random", "Visit fields in a random order")
    Both("jump", "Jump every few seconds", "jumpSecs", 2, 3600)
    Both("recentre", "Reset to the middle (mins)", "recentreMins", 1, 120)
    Count("speed", "My own routes: speed %", 50, 200, 5)
    On(Card(ui, 564, 78, 356, 246, "In the field"))

    Begin2(564, 332, 356)
    keyList := []
    Loop 12
        keyList.Push("F" A_Index)
    for i, d in [["hkStart", "Start"], ["hkStop", "Stop"], ["hkPause", "Pause"], ["hkRec", "Finish recording"]] {
        On(Label(ui, x, y, 180, 28, d[2], 13, -1, false, 0, k))
        c[d[1]] := On(Picker(ui, x + w - 90, y, 90, keyList, 1, KeyChanged.Bind(d[1]), k))
        c[d[1]].Text := opt[d[1]]
        y += 29
    }
    On(Card(ui, 564, 332, 356, 160, "Keys"))
    On(Label(ui, 578, 508, 130, 30, "Theme", 13, -1, false, 0, k))
    On(PushButton(ui, 742, 509, 164, 28, "Pick a theme", "plain", () => OpenPage("Themes"), k))
    On(Card(ui, 564, 500, 356, 46))
    On(PushButton(ui, 564, 550, 356, 28, "Reset all settings", "quiet", ResetSettings))
}

; --- Results
BuildResults() {
    LoadHistory()
    NewPage("Results", "")
    c["rwhy"] := On(Widget(ui, 196, 48, 720, 22, DrawWhy))
    c["rbig"] := On(Widget(ui, 196, 84, 460, 118, DrawHoneyMade))
    c["rnums"] := On(Widget(ui, 196, 212, 460, 72, DrawNumbers))
    c["rfields"] := On(Widget(ui, 196, 294, 460, 286, DrawByField))
    c["rrows"] := []
    Loop 9
        c["rrows"].Push(On(Widget(ui, 680, 120 + (A_Index - 1) * 50, 232, 46, DrawOldSession.Bind(A_Index), SeeSession.Bind(A_Index), SHADE.card)))
    On(Card(ui, 672, 84, 248, 496, "Your sessions"))
    ShowResults()
}
; Draws the page again for the session that's picked
ShowResults() {
    for id in ["rwhy", "rbig", "rnums", "rfields"]
        c[id].Paint()
    for i, me in c["rrows"]
        me.on := i <= history.Length, me.Paint()
}
SeeSession(i, *) {
    global seeing := i
    ShowResults()
    CountUp()
}
Seen() => seeing <= history.Length ? history[seeing] : 0
DrawWhy(cv, me) {
    h := Seen()
    cv.Text(h ? WhenText(h.at) ".  " h.why : "Nothing here yet. Press Start, and your results show up when it stops.", 0, 0, 720, 21, 13, SHADE.muted)
}
DrawHoneyMade(cv, me) {
    h := Seen()
    cv.Box(0, 0, 460, 118, 12, SHADE.card)
    cv.Text("Honey made", 18, 10, 300, 24, 14, SHADE.text, true)
    if (!h)
        return cv.Text("-", 18, 34, 420, 48, 36, SHADE.muted, true)
    if (h.now < 0) {
        cv.Text("Couldn't see it", 18, 34, 420, 48, 30, SHADE.muted, true)
        cv.Text("The honey bar at the top of the game was covered.", 18, 86, 424, 22, 12, SHADE.muted)
        return
    }
    cv.Text("+" Commas(h.made * grow), 18, 34, 424, 48, 36, SHADE.honey, true)
    cv.Text("You had " Commas(h.from) " and now have " Commas(h.now) (h.bag > 0 ? ".  Bag still " h.bag "% full" : ""), 18, 86, 432, 22, 12, SHADE.muted)
}
DrawNumbers(cv, me) {
    h := Seen()
    hours := h ? h.ms / 3600000 : 0
    list := [["Time", h ? LongTime(h.ms) : "-"], ["Honey an hour", h && h.now >= 0 && h.ms >= 60000 ? Short(h.made / hours * grow) : "-"]
        , ["Hive trips", h ? h.trips : "-"], ["Deaths", h ? h.deaths : "-"]]
    for i, d in list {
        x := (i - 1) * 117
        cv.Box(x, 0, 109, 72, 10, SHADE.card)
        cv.Text(d[1], x + 12, 9, 94, 20, 12, SHADE.muted)
        cv.Text(d[2], x + 12, 31, 94, 30, 18, SHADE.text, true)
    }
}
DrawByField(cv, me) {
    h := Seen()
    cv.Box(0, 0, 460, 286, 12, SHADE.card)
    cv.Text("By field", 18, 8, 200, 24, 14, SHADE.text, true)
    if (!h || !h.fields.Length)
        return cv.Text(h ? "It stopped before it got to a field." : "", 18, 40, 420, 24, 13, SHADE.muted)
    byHoney := h.now >= 0, most := 1
    for f in h.fields
        most := Max(most, byHoney ? f.honey : f.ms)
    cv.Text(byHoney ? "honey" : "", 262, 8, 96, 24, 12, SHADE.muted, false, 2)
    cv.Text("time", 366, 8, 76, 24, 12, SHADE.muted, false, 2)
    for i, f in h.fields {
        if (i > 6)
            break
        y := 38 + (i - 1) * 40
        DrawFlower(cv, 28, y + 14, FLOWERS.Has(f.name) ? FLOWERS[f.name] : [SHADE.honey])
        cv.Text(f.name, 46, y, 210, 26, 13, SHADE.text)
        if (byHoney)
            cv.Text("+" Short(f.honey), 262, y, 96, 26, 13, SHADE.honey, true, 2)
        cv.Text(LongTime(f.ms), 366, y, 76, 26, 13, SHADE.text, false, 2)
        cv.Box(46, y + 27, 396, 5, 2.5, SHADE.raised)
        wide := 396 * (byHoney ? f.honey : f.ms) / most * grow
        if (wide >= 5)
            cv.Box(46, y + 27, wide, 5, 2.5, SHADE.honey)
    }
}
DrawOldSession(i, cv, me) {
    if (i > history.Length)
        return
    h := history[i], here := i = seeing
    if (here || me.hover)
        cv.Box(0, 0, 232, 46, 8, here ? SHADE.raised : SHADE.hover)
    cv.Text(WhenText(h.at), 10, 4, 130, 20, 13, SHADE.text, here)
    cv.Text(LongTime(h.ms), 10, 22, 130, 18, 11, SHADE.muted)
    cv.Text(h.now < 0 ? "?" : "+" Short(h.made), 132, 0, 90, 45, 14, h.now < 0 ? SHADE.muted : SHADE.honey, true, 2)
}
WhenText(at) {
    day := SubStr(at, 1, 8), clock := FormatTime(at, "HH:mm")
    if (day = FormatTime(, "yyyyMMdd"))
        return "Today, " clock
    return (day = FormatTime(DateAdd(A_Now, -1, "Days"), "yyyyMMdd") ? "Yesterday" : FormatTime(at, "d MMM")) ", " clock
}
LongTime(ms) {
    m := Round(ms / 60000)
    return ms < 60000 ? Round(ms / 1000) "s" : m < 60 ? m "m" : m // 60 "h " Mod(m, 60) "m"
}
Commas(n) => RegExReplace(Round(n), "\d(?=(\d{3})+$)", "$0,")
Short(n) {
    for d in [[1000000000000, "t"], [1000000000, "b"], [1000000, "m"], [1000, "k"]]
        if (n >= d[1])
            return Round(n / d[1], n >= d[1] * 100 ? 0 : n >= d[1] * 10 ? 1 : 2) d[2]
    return Round(n)
}

; --- Log and Help
BuildText() {
    for d in [["Log", "What it's been doing, newest first.", ""], ["Help", "How everything works.", HelpText()]] {
        NewPage(d[1], d[2])
        e := ui.AddEdit("x210 y94 w704 h476 ReadOnly +VScroll -E0x200 Background" Hex(SHADE.card) " c" Hex(SHADE.text), d[3])
        e.SetFont("s10", "Segoe UI")
        DarkBars(e), Recolour.boxes[e] := "card"
        c[d[1] = "Log" ? "log" : "help"] := On(e)
        On(Card(ui, 196, 84, 724, 496))
    }
}

DeleteRoute(kind, name) {
    if (busy || !HasRoute(kind, name))
        return
    if (MsgBox("Delete the route to " name "?", "Bee Swarm Farm", "YesNo Icon?") = "Yes") {
        FileDelete RouteFile(kind, name)
        if FileExist(StepsFile(kind, name))
            FileDelete StepsFile(kind, name)
        if (kind = "field")
            for f in fields
                if (f.name = name)
                    f.go := 1
        SaveSoon()
        FillFields(), FillJobs()
    }
}
ResetSettings() {
    if (busy || MsgBox("Put every setting back to normal? Your recorded routes are kept.", "Bee Swarm Farm", "YesNo Icon?") != "Yes")
        return
    SetTimer(SaveAll, 0)
    OnExit Quit, 0
    try FileDelete INI
    Reload
}

KeyChanged(which, ctl, *) {
    for k in ["hkStart", "hkStop", "hkPause", "hkRec"]
        if (k != which && opt[k] = ctl.Text) {
            MsgBox ctl.Text " is already used for something else.", "Bee Swarm Farm", "Icon!"
            ctl.Text := opt[which]
            return
        }
    Hotkey opt[which], "Off"
    opt[which] := ctl.Text
    SetHotkeys()
    SaveSoon()
}
SetHotkeys() {
    Hotkey opt["hkStart"], (*) => DoStart(), "On"
    Hotkey opt["hkStop"], (*) => DoStop(), "On"
    Hotkey opt["hkPause"], (*) => DoPause(), "On"
    Hotkey opt["hkRec"], (*) => FinishRecord(), "On"
    c["start"].Text := "Start (" opt["hkStart"] ")"
    c["pause"].Text := "Pause (" opt["hkPause"] ")"
    c["stop"].Text := "Stop (" opt["hkStop"] ")"
}

; Keeps a log on disk too, so problems can be looked into later
LogLine(t) {
    try {
        file := APPDIR "\log.txt"
        if (FileExist(file) && FileGetSize(file) > 300000)
            FileMove file, APPDIR "\log old.txt", 1
        FileAppend FormatTime(, "yyyy-MM-dd HH:mm:ss") "  " t "`n", file
    }
}
Status(t, log := true) {
    global statusText := t
    if (log) {
        LogLine(t)
        old := c["log"].Value
        c["log"].Value := FormatTime(, "HH:mm:ss") "  " t "`r`n" SubStr(old, 1, 20000)
    }
    Tick()
}
Tick() {
    Critical        ; so farming never starts on top of this and freezes it
    static seen := ""
    t := (paused ? "Paused - " : "") statusText (running && startedAt ? "   " RunTime() : "")
    if (seen != t running recording) {
        seen := t running recording
        c["status"].Paint(), c["update"].Paint()
        c["start"].Kind2(running ? "plain" : "main"), c["stop"].Kind2(running ? "danger" : "plain")
    }
    static homeAt := 0, homeSeen := ""
    if (curPage = "Home" && !WinGetMinMax(ui) && (homeSeen != running paused recording busy || (running && A_TickCount - homeAt > 2000)))
        homeSeen := running paused recording busy, homeAt := A_TickCount, PaintHome()
    if (opt["overlay"] && busy)
        ToolTip t, 10, 10
    else
        ToolTip
}
Alert(t) {
    ui.Show()
    MsgBox t, "Bee Swarm Farm", "Icon! Owner" ui.Hwnd
}

; ==================== background mode ====================
; Roblox only takes keys while it's the front window. So this borrows the screen for hive trips and
; gives it back while your bees collect or make honey
Grab() {
    global userWin
    if (!opt["bg"] || paused || !running || WinActive(ROBLOX) || !WinExist(ROBLOX))
        return
    SoundBeep 700, 150
    Loop 5 {
        ToolTip "Bee Swarm needs the screen in " (6 - A_Index) "...", 10, 40, 2
        Wait(1000)
    }
    ToolTip , , , 2
    if (!running || paused)
        return
    front := WinExist("A")
    userWin := (front && front != ui.Hwnd && !WinActive(ROBLOX)) ? front : 0
    try {
        WinActivate ROBLOX
        WinWaitActive ROBLOX, , 3
    }
    Wait(400)
}
GiveBack() {
    global userWin
    ReleaseAll()
    if (opt["bg"] && userWin && WinExist("ahk_id " userWin))
        try WinActivate "ahk_id " userWin
    userWin := 0
}
; Stands in the field while you do something else. Pops back every 10 minutes so Roblox doesn't kick you for being idle
Park(f, mins) {
    endAt := A_TickCount + mins * 60000, visit := A_TickCount + 600000
    GiveBack()
    Status("Bees collecting in " f.name ". You can use your PC")
    while (Alive() && !MustLeave() && (!mins || A_TickCount < endAt)) {
        if (A_TickCount >= visit && !paused) {
            Grab()
            Tap(KEYS["space"])
            Loop 5      ; have a look at the bag while Roblox is in front
                if (MustLeave())
                    break
                else
                    Wait(500)
            for i, st in slots
                if (running && st.mode = 2 && A_TickCount >= st.next) {
                    PressSlot(i)
                    st.next := A_TickCount + st.mins * 60000
                }
            GiveBack()
            visit := A_TickCount + 600000
        }
        Sleep 200
    }
}

; ==================== start, stop, pause ====================
DoStart() {
    global running, paused
    if (paused) {
        DoPause()
        return
    }
    if (busy)
        return
    picked := [], tooFew := ""
    for f in fields
        if (f.on && EnoughBees(f.name))
            picked.Push(f)
        else if (f.on)
            tooFew .= (tooFew = "" ? "" : ", ") f.name
    stops := []
    for j in jobs
        if (j.on)
            stops.Push(j)
    if (!picked.Length && !stops.Length)
        return Alert(tooFew != "" ? "You need more bees for: " tooFew ".`n`nPick another field, or change how many bees you have on the Options page." : "Switch on at least one field first.")
    if (!WinExist(ROBLOX))
        return Alert("Open Bee Swarm Simulator first.")
    ; One field set to "I'm standing there": farm on the spot
    stay := picked.Length = 1 && !stops.Length && picked[1].go = 3
    if (!stay) {
        missing := ""
        for f in picked {
            if (f.go = 3)
                return Alert("I'm standing there only works with one field ticked and no extra stops. Change how you get to " f.name ".")
            if (f.go = 2 && !HasRoute("field", f.name))
                missing .= "`n- " f.name
        }
        for j in stops
            if (!HasRoute("stop", j.name))
                missing .= "`n- " j.name
        if (missing != "")
            return Alert("These need a route first. Build or record one, or set the field back to the automatic way:`n" missing)
    }
    if (tooFew != "")
        LogLine("Leaving out fields that need more bees: " tooFew)
    running := true
    SetTimer(RunMain.Bind(picked, stops, stay), -1)
}
DoStop() {
    global running := false, paused := false, recording := false
    ReleaseAll()
    if (busy)
        Status("Stopped")
}
DoPause() {
    global paused, camAligned
    if (!running || recording)
        return
    paused := !paused
    if (ses) {
        if (paused)
            ses.pausedAt := A_TickCount
        else
            ses.idle += A_TickCount - ses.pausedAt, ses.pausedAt := 0
    }
    camAligned := false     ; you might move while it's paused
    if (paused)
        ReleaseAll()
    else if (!opt["bg"] && WinExist(ROBLOX))
        WinActivate ROBLOX
    c["pause"].Text := (paused ? "Resume (" : "Pause (") opt["hkPause"] ")"
    Status(statusText, false)
}

Begin() {
    global busy := true, startedAt := A_TickCount, userWin, camAligned := false, lastField := ""
    front := WinExist("A")
    userWin := (front && front != ui.Hwnd && !WinActive(ROBLOX)) ? front : 0
    if (opt["minimise"])
        ui.Minimize()
    if (opt["beep"])
        SoundBeep 900, 120
    WinActivate ROBLOX
    Wait(500)
}
Finish(msg) {
    global running := false, paused := false, recording := false, busy := false, startedAt := 0
    ReleaseAll()
    if (opt["beep"])
        SoundBeep 500, 200
    c["pause"].Text := "Pause (" opt["hkPause"] ")"
    Status(msg)
}

RunMain(picked, stops, stay) {
    global visits := 0, running, lastJump := A_TickCount
    LogLine("=== Start v" VERSION ": speed " opt["speedNow"] ", hive " opt["hive"] ", haste " opt["haste"] ", bag " opt["bagFull"] "/" opt["bagPct"] ", centre " opt["recentre"] ", bg " opt["bg"])
    for f in picked
        LogLine("  " f.name ": " f.mins " min, " PATTERNS[f.pat] ", " f.w "% x " f.l "%, rows " f.rows ", go " f.go)
    msg := "Stopped"
    Begin()
    StartSession()
    for s in slots
        s.next := 0
    try {
        if (stay) {
            if (!FarmVisit(picked[1], 0) && running)
                msg := "Stopped: " (failWhy != "" ? failWhy : "couldn't get back to " picked[1].name)
        } else {
            i := 0
            while (Alive()) {
                RunStops(stops)
                if (!Alive())
                    break
                if (!picked.Length) {
                    Status("Waiting for the next stop", statusText != "Waiting for the next stop")
                    Wait(5000)
                    continue
                }
                i := opt["random"] ? PickOther(i, picked.Length) : Mod(i, picked.Length) + 1
                f := picked[i]
                GoHive()
                if (opt["convert"] && visits > 0)
                    MakeHoney()
                if (!WalkTo("field", f.name)) {
                    if (running)
                        msg := "Stopped: " (failWhy != "" ? failWhy : "couldn't get to " f.name)
                    break
                }
                visits += 1
                if (!FarmVisit(f, f.mins)) {
                    if (running)
                        msg := "Stopped: " (failWhy != "" ? failWhy : "couldn't get back to " f.name)
                    break
                }
            }
        }
        if (TimeUp()) {
            msg := "Finished: time is up"
            if (opt["closeRoblox"] && WinExist(ROBLOX))
                WinClose ROBLOX
        } else if (running && !WinExist(ROBLOX))
            msg := "Stopped: Roblox closed"
    } catch as e {
        msg := "Stopped by an error: " e.Message " (line " e.Line ")"
    } finally {
        EndSession(msg)
        Finish(msg)
        PopResults()
    }
}
TimeUp() => running && opt["stopOn"] && startedAt && A_TickCount - startedAt > opt["stopHours"] * 3600000
Alive() => running && !TimeUp() && WinExist(ROBLOX)
PickOther(last, n) {
    if (n = 1)
        return 1
    loop
        r := Random(1, n)
    until (r != last)
    return r
}

RunStops(stops) {
    for j in stops {
        if (!Alive())
            return
        if (A_TickCount < j.next)
            continue
        ToHive()
        if (WalkTo("stop", j.name)) {
            Status("Visited " j.name)
            Wait(1500)
        }
        j.next := A_TickCount + j.mins * 60000
    }
}
MakeHoney() {
    if (!running)
        return
    ses.trips += 1
    Status("Making honey")
    Tap(KEYS["e"])
    if (opt["bg"])
        GiveBack()
    ; Wait for the bag to empty. If the bar can't be read, wait the set time instead
    began := A_TickCount, last := began, seen := false, lowest := 101, dropAt := began, first := BagPercent(), bag := first
    while (Alive()) {
        took := A_TickCount - began, bag := opt["bagFull"] ? BagPercent() : -1
        global bagLast := Max(0, bag)
        if (bag > 0)
            seen := true, last := A_TickCount
        if (bag > 0 && bag < lowest)
            lowest := bag, dropAt := A_TickCount
        if (!seen && bag = 0 && took > 8000)     ; the bar is showing and there's nothing in the bag
            break
        if (!seen || bag < 0) {
            last := A_TickCount
            if (took > opt["convertSecs"] * 1000)
                break
        } else if (A_TickCount - last > 5000 || A_TickCount - dropAt > 90000 || took > 600000)     ; empty, not going down, or too long
            break
        NoteHoney()
        Sleep 250
    }
    NoteHoney(true)
    LogLine("  honey: bag went from " first "% to " bag "% in " Round((A_TickCount - began) / 1000) "s")
    Grab()
}

; ==================== farming ====================
; One visit to a field. Goes to the hive and back when the bag is full, and back to the middle every
; so often so drifting can't build up. mins = 0 means until stopped
FarmVisit(f, mins) {
    global watchBag, watchStuck, watchDeath, lastField
    left := mins, again := false, quick := 0, deaths := 0, lostRuns := 0
    watchStuck := !opt["bg"]
    watchBag := opt["bagFull"] ? true : false, watchDeath := opt["diedBack"] ? true : false
    loop {
        part := (mins && opt["recentre"] && !opt["bg"] && left > opt["recentreMins"] * 1.3) ? opt["recentreMins"] : left
        ; Never farm longer than this without a trip to the hive, or small drifts add up. Not needed standing still
        tripDue := !opt["bg"] && opt["convert"] && (!mins || part > MAXSTAY * 1.3)
        if (tripDue)
            part := MAXSTAY
        began := A_TickCount, lastField := f.name
        ses.field := f.name, idle := ses.idle
        Farm(f, part, again)
        FieldNotes(f.name).ms += Max(0, A_TickCount - began - (ses.idle - idle))
        lost := bagStuck && !died, full := (bagIsFull || tripDue) && !died && !lost, dead := died, took := (A_TickCount - began) / 60000
        again := true
        if (mins)
            left -= (full || dead || lost) ? took : part
        if (!Alive())
            break
        if (mins && left <= (full || dead || lost ? 0.5 : 0) && (!full || opt["convert"]))
            break           ; the next trip makes the honey
        if (dead) {
            ses.deaths += 1
            deaths := took < 1 ? deaths + 1 : 1
            if (mins && deaths >= 3) {
                Status("Died 3 times in a row in " f.name ", so moving on")
                break
            }
            Status("Died in " f.name ", going back")
            Wait(opt["respawnSecs"] * 1000)     ; let it respawn before resetting to line up at the hive
        } else if (lost) {
            Status("Bag stopped filling at " bagLast "%, so it might be off " f.name ". Lining up again")
            ; Happens straight away again and again: the bag must fill slowly here, so stop checking
            lostRuns := took < 2 ? lostRuns + 1 : 1
            if (lostRuns >= 3)
                watchStuck := false
        } else if (full) {
            Status(bagIsFull ? "Bag is full (" bagLast "%), going to make honey" : MAXSTAY " minutes since the last hive trip, going to make honey")
            ; Still full straight after making honey, three times in a row: it must be misreading the bar
            quick := took < 0.3 ? quick + 1 : 0
            if (quick >= 3) {
                watchBag := false
                Status("Bag still looks full after making honey, so ignoring it for now")
            }
        } else
            Status("Going back to the middle of " f.name)
        ; Lost with a decent amount in the bag: try to walk home first, because resetting empties it
        if (full || (lost && bagLast >= 15))
            GoHive()
        else
            ToHive()
        if (full || (lost && bagLast >= 15))
            MakeHoney()
        if (!WalkTo("field", f.name)) {
            watchBag := false, watchDeath := false
            return false
        }
    }
    watchBag := false, watchDeath := false
    return true
}
; mins = 0 means stay until stopped
Farm(f, mins, again := false) {
    global bagIsFull := false, bagReads := 0, died := false, bagStuck := false, stuckRef := -1
    walkErr["x"] := 0, walkErr["y"] := 0
    Status("Farming " f.name)
    if (f.spr && opt["sprSlot"])
        PlaceSprinklers(f)
    for i, s in slots
        if (running && !again && s.mode = 3)
            PressSlot(i)
    if (opt["bg"])
        return Park(f, mins)
    endAt := A_TickCount + mins * 60000
    ; Turn the % of the field into walking time at your speed
    across := Tiles(FIELDSIZE[f.name][1] * f.w / 100)
    updown := Tiles(FIELDSIZE[f.name][2] * f.l / 100)
    ; These patterns start in a corner, so walk there from the middle first
    corner := f.pat <= 3 || f.pat = 9
    if (corner) {
        Walk("d", across / 2)
        Walk("w", updown / 2)
    }
    steps := PatternSteps(f.pat, across, updown, f.rows)
    at := corner ? [across / 2, updown / 2] : [0, 0]
    while (Alive() && !bagIsFull && !bagStuck && !died && (!mins || A_TickCount < endAt)) {
        for whole in steps {
            for st in TokenLoops(whole, at) {
                if (!Alive() || bagIsFull || bagStuck || died || (mins && A_TickCount >= endAt))
                    break 2
                Walk(st[1], st[2])
                FieldExtras()
            }
        }
    }
    ReleaseAll()
}

; Every pattern ends where it began, so you don't slowly wander off
PatternSteps(p, w, l, n) {
    s := []
    Add(list*) {
        for x in list
            s.Push(x)
    }
    hw := w / 2, hl := l / 2, small := Min(hw, hl)
    switch p {
        case 1:
            for dir in ["s", "w"]
                Loop n
                    Add(["a", w], [dir, l / (2 * n)], ["d", w], [dir, l / (2 * n)])
        case 2:
            for dir in ["a", "d"]
                Loop n
                    Add(["s", l], [dir, w / (2 * n)], ["w", l], [dir, w / (2 * n)])
        case 3:
            Add(["a", w], ["s", l], ["d", w], ["w", l])
        case 4:
            Add(["a", hw], ["s", hl], ["d", hw], ["w", hl], ["d", hw], ["s", hl], ["a", hw], ["w", hl]
                , ["d", hw], ["w", hl], ["a", hw], ["s", hl], ["a", hw], ["w", hl], ["d", hw], ["s", hl])
        case 5:
            Add(["a", hw], ["s", hl], ["d", hw], ["w", hl], ["d", hw], ["w", hl], ["a", hw], ["s", hl])
        case 6:
r := small * 1.414
            Add(["w", small], ["sd", r], ["sa", r], ["wa", r], ["wd", r], ["s", small])
        case 7:
            for d in [["w", "s", hl], ["wd", "sa", small], ["d", "a", hw], ["sd", "wa", small], ["s", "w", hl], ["sa", "wd", small], ["a", "d", hw], ["wa", "sd", small]]
                Add([d[1], d[3]], [d[2], d[3]])
        case 8:
            Add(["", 1000])
        case 9:
            ; Zigzag with a small loop every few flowers, so it comes back over tokens the bees drop
            loops := Max(1, Round(w / Tiles(6))), side := Tiles(4)
            for dir in ["s", "w"]
                Loop n
                    for lane in ["a", "d"] {
                        Loop loops
                            Add([dir, side], [lane, side], [dir = "s" ? "w" : "s", side], [lane = "a" ? "d" : "a", side], [lane, w / loops])
                        Add([dir, l / (2 * n)])
                    }
    }
    return s
}

PlaceSprinklers(f) {
    ; the walks here aren't part of the pattern, so it ends back in the middle where it started
    x := 0, y := 0, placed := -9999
    spots := SprinklerSpots(f.name)
    for spot in spots {
        SprinklerWalk(spot[1] - x, spot[2] - y)
        x := spot[1], y := spot[2]
        if (spots.Length > 1)
            Wait(Max(300, 1150 - (A_TickCount - placed)))     ; they have a 1 second cooldown
        PressSlot(opt["sprSlot"])
        placed := A_TickCount
    }
    SprinklerWalk(-x, -y)
}
; Flowers to the right and up. Negative goes the other way
SprinklerWalk(right, up) {
    if (right)
        Walk(right > 0 ? "d" : "a", Tiles(Abs(right)))
    if (up)
        Walk(up > 0 ? "w" : "s", Tiles(Abs(up)))
}
; Where each sprinkler goes, in flowers from the middle of the field. Never closer to the edge than the field allows
SprinklerSpots(name) {
    n := opt["sprCount"], size := FIELDSIZE[name]
    if (n < 2)
        return [[0, 0]]
    wide := Min(opt["sprApart"], size[1] * 0.7) / 2, tall := Min(opt["sprApart"], size[2] * 0.7) / 2
    if (n = 2)      ; side by side along the longer way
        return size[1] >= size[2] ? [[-wide, 0], [wide, 0]] : [[0, tall], [0, -tall]]
    if (n = 3)
        return [[-wide, -tall], [0, tall], [wide, -tall]]
    return [[-wide, tall], [wide, tall], [wide, -tall], [-wide, -tall]]
}

FieldExtras() {
    static notedAt := 0
    if (A_TickCount - notedAt > 30000) {
        notedAt := A_TickCount
        LogLine("  speed x" Round(SpeedFactor(), 2) ", bag " ((bagNow := BagPercent()) < 0 ? "can't see it" : bagNow "%") ", bar offset " BarOffset())
    }
    global lastJump
    for i, s in slots
        if (running && s.mode = 2 && A_TickCount >= s.next) {
            PressSlot(i)
            s.next := A_TickCount + s.mins * 60000
        }
    if (opt["jump"] && A_TickCount - lastJump > opt["jumpSecs"] * 1000) {
        Tap(KEYS["space"])
        lastJump := A_TickCount
    }
}

; Holds one or two keys for ms at normal speed. Walks for less time while you have haste, and takes
; off whatever the last step overshot by. Lets go and waits whenever you pause or switch window
Walk(dirs, ms) {
    static signs := Map("w", ["y", 1], "s", ["y", -1], "d", ["x", 1], "a", ["x", -1])
    axis := StrLen(dirs) = 1 ? signs[dirs] : 0
    if (axis) {
        ms -= axis[2] * walkErr[axis[1]]
        walkErr[axis[1]] := 0
        if (ms <= 0) {
            walkErr[axis[1]] := -axis[2] * ms
            return
        }
    }
    left := ms, held := false, last := NowMs(), lastClick := 0
    while (running && left > 0) {
        now := NowMs()
        if (Active()) {
            if (held)
                left -= (now - last) * (dirs = "" ? 1 : SpeedFactor())
            else {
                AimMouse()
                KeysTo(dirs, "down")
                now := NowMs()
                held := true
            }
            if (MustLeave())
                break
            if (opt["click"] = 2 && now - lastClick > 120) {
                Click
                lastClick := now
            }
        } else if (held) {
            ReleaseAll()
            held := false
        } else if (!WinExist(ROBLOX))
            break
        else if (opt["bg"])
            Grab()
        last := now
        if (left > 0)
            Sleep left > 25 ? 10 : 1
    }
    KeysTo(dirs, "up")
    if (!running)
        ReleaseAll()
    else if (left <= 0)
        Loop Parse, dirs
            walkErr[signs[A_LoopField][1]] -= signs[A_LoopField][2] * left * (StrLen(dirs) = 2 ? 0.707 : 1)
}
; ==================== bag ====================
; The pollen bar is 220 pixels wide and starts 59 pixels right of the middle of the screen.
; Reads one row of it, just above the numbers, at this distance down. Gives back how full it is,
; or -1 if the bar isn't there
ReadBar(down) {
    try
        WinGetClientPos &x, &y, &w, , ROBLOX
    catch
        return -1
    left := x + w // 2 + 50, top := y + down + 8
    under := DllCall("WindowFromPoint", "Int64", (top << 32) | ((left + 15) & 0xFFFFFFFF), "Ptr")
    if (DllCall("GetAncestor", "Ptr", under, "UInt", 2, "Ptr") != WinExist(ROBLOX))
        return -1
    static mdc := 0, bits := 0
    sdc := DllCall("GetDC", "Ptr", 0, "Ptr")
    if (!mdc) {
        bi := Buffer(40, 0)
        NumPut("UInt", 40, "Int", 240, "Int", -20, "UShort", 1, "UShort", 32, bi)
        mdc := DllCall("CreateCompatibleDC", "Ptr", sdc, "Ptr")
        bmp := DllCall("CreateDIBSection", "Ptr", sdc, "Ptr", bi, "UInt", 0, "Ptr*", &bits := 0, "Ptr", 0, "UInt", 0, "Ptr")
        DllCall("SelectObject", "Ptr", mdc, "Ptr", bmp, "Ptr")
    }
    DllCall("BitBlt", "Ptr", mdc, "Int", 0, "Int", 0, "Int", 240, "Int", 20, "Ptr", sdc, "Int", left, "Int", top, "UInt", 0xCC0020)
    DllCall("ReleaseDC", "Ptr", 0, "Ptr", sdc)
    Dot(col, row) => NumGet(bits, (row * 240 + col) * 4, "UInt") & 0xFFFFFF
    ; The label left of the bar is pale all the way down (it's see-through, so not one exact colour)
    if (!Pale(Dot(5, 0)) || !Pale(Dot(5, 18)) || !Pale(Dot(6, 10)))
        return -1
    fill := Dot(11, 0)
    if (Vivid(fill) < 35)
        return 0        ; empty bag
    filled := 0
    Loop 218 {
        here := Dot(10 + A_Index, 0)     ; the empty part is always grey, even when the filled part is a dull brown
        if (Vivid(here) >= 38 && Near(fill, here, 45))
            filled := A_Index
        else if (A_Index - filled > 3)
            break
    }
    return Min(100, Round(filled / 216 * 100))
}
Pale(p) => Vivid(p) <= 60 && Min(p >> 16, p >> 8 & 255, p & 255) >= 140
Vivid(p) => Max(p >> 16, p >> 8 & 255, p & 255) - Min(p >> 16, p >> 8 & 255, p & 255)
; How full the bag is, or -1 if the bar can't be seen
BagPercent() => ReadBar(BarOffset())
; True once the bag has looked full for about 2 seconds, so a flash of red doesn't count
CheckBag() {
    global bagIsFull, bagReads, bagLast, bagStuck, stuckRef, stuckAt, stuckSeen
    static at := 0
    if (!watchBag || bagIsFull || bagStuck || A_TickCount - at < 500)
        return bagIsFull || bagStuck
    at := A_TickCount
    bagLast := BagPercent()
    bagReads := bagLast >= opt["bagPct"] ? bagReads + 1 : 0
    ; Off the field your bees stop collecting, so the bag stops changing. A gap in checking starts the clock again
    if (bagLast < 0 || bagLast != stuckRef || A_TickCount - stuckSeen > 5000 || bagReads)
        stuckRef := bagLast, stuckAt := A_TickCount
    stuckSeen := A_TickCount
    if (bagLast >= 0 && watchStuck && A_TickCount - stuckAt > 75000)
        bagStuck := true
    bagIsFull := bagReads >= 4
    return bagIsFull || bagStuck
}
; ==================== session results ====================
StartSession() {
    global ses := {at: A_Now, began: A_TickCount, idle: 0, pausedAt: 0, from: -1, now: -1, made: 0, odd: 0, trips: 0, deaths: 0, field: "", fields: Map(), readAt: 0, bag: -1}
    global track := []
    NoteHoney(true)
}
FieldNotes(name) {
    if (!ses.fields.Has(name))
        ses.fields[name] := {name: name, ms: 0, honey: 0}
    return ses.fields[name]
}
; Reads your honey every 10 seconds and adds up what's gone on. Buying something doesn't take any off
NoteHoney(now := false) {
    if (!ses || (!now && A_TickCount - ses.readAt < 10000))
        return
    ses.readAt := A_TickCount
    n := ReadHoney()
    if (n < 0)
        return
    ; A huge jump has to be seen twice before it counts
    if (ses.now >= 0 && (n > ses.now * 1.5 + 1000000 || n < ses.now * 0.5) && !(ses.odd && Abs(n - ses.odd) <= ses.odd * 0.5)) {
        ses.odd := n
        return
    }
    ses.odd := 0
    if (ses.now < 0)
        ses.from := n
    else if (n > ses.now) {
        ses.made += n - ses.now
        if (ses.field != "")
            FieldNotes(ses.field).honey += n - ses.now
    }
    ses.now := n
    track.Push([A_TickCount - ses.began - ses.idle, ses.made])
    if (track.Length > 240) {       ; keep every other point so it never gets too long
        thin := []
        for i, q in track
            if (Mod(i, 2) || i = track.Length)
                thin.Push(q)
        global track := thin
    }
}
EndSession(why) {
    global ses, seeing := 1
    if (!ses)
        return
    NoteHoney(true)
    if (ses.odd)
        NoteHoney(true)
    if (ses.pausedAt)
        ses.idle += A_TickCount - ses.pausedAt
    list := []
    for name, f in ses.fields {
        at := 1
        while (at <= list.Length && (list[at].honey > f.honey || (list[at].honey = f.honey && list[at].ms >= f.ms)))
            at += 1
        list.InsertAt(at, f)
    }
    h := {at: ses.at, ms: A_TickCount - ses.began - ses.idle, made: ses.made, from: ses.from, now: ses.now, trips: ses.trips, deaths: ses.deaths, bag: Max(0, BagPercent()), why: why, fields: list}
    ses := 0
    history.InsertAt(1, h)
    while (history.Length > 50)
        history.Pop()
    LogLine("  session: " LongTime(h.ms) ", honey " (h.now < 0 ? "not seen" : "+" Commas(h.made) " (" Commas(h.from) " to " Commas(h.now) ")") ", " h.trips " trips, " h.deaths " deaths")
    out := ""
    for h in history {
        bits := ""
        for f in h.fields
            bits .= (A_Index > 1 ? ";" : "") f.name ":" f.ms ":" f.honey
        out .= h.at "|" h.ms "|" h.made "|" h.from "|" h.now "|" h.trips "|" h.deaths "|" h.bag "|" StrReplace(StrReplace(h.why, "|"), "`n", " ") "|" bits "`n"
    }
    try {
        file := FileOpen(APPDIR "\sessions.txt", "w", "UTF-8")
        file.Write(out), file.Close()
    }
}
LoadHistory() {
    try text := FileRead(APPDIR "\sessions.txt", "UTF-8")
    catch
        return
    Loop Parse, text, "`n", "`r" {
        p := StrSplit(A_LoopField, "|")
        if (p.Length < 10)
            continue
        list := []
        Loop Parse, p[10], ";" {
            f := StrSplit(A_LoopField, ":")
            if (f.Length = 3)
                list.Push({name: f[1], ms: Num(f[2], 0), honey: Num(f[3], 0)})
        }
        history.Push({at: p[1], ms: Num(p[2], 0), made: Num(p[3], 0), from: Num(p[4], -1), now: Num(p[5], -1), trips: Num(p[6], 0), deaths: Num(p[7], 0), bag: Num(p[8], 0), why: p[9], fields: list})
    }
}
; Brings the results up. If you're in another game it opens behind it, so it doesn't interrupt you
PopResults() {
    ShowResults()
    if (!opt["results"])
        return
    OpenPage("Results")
    front := WinExist("A")
    ui.Show(!front || front = ui.Hwnd || WinActive(ROBLOX) || !WinExist(ROBLOX) && !opt["bg"] ? "" : "NoActivate")
}

; Reads the number on the honey bar, which starts 241 pixels left of the middle of the screen. Gives back -1 if it
; can't be sure of every digit
ReadHoney() {
    static BW := 220, BH := 28, mdc := 0, bits := 0
    down := BarOffset()
    try
        WinGetClientPos &x, &y, &wide, , ROBLOX
    catch
        return -1
    left := x + wide // 2 - 241, top := y + down + 4
    for px2 in [4, 110, 215] {
        under := DllCall("WindowFromPoint", "Int64", ((top + 14) << 32) | ((left + px2) & 0xFFFFFFFF), "Ptr")
        if (DllCall("GetAncestor", "Ptr", under, "UInt", 2, "Ptr") != WinExist(ROBLOX))
            return -1
    }
    sdc := DllCall("GetDC", "Ptr", 0, "Ptr")
    if (!mdc) {
        bi := Buffer(40, 0)
        NumPut("UInt", 40, "Int", BW, "Int", -BH, "UShort", 1, "UShort", 32, bi)
        mdc := DllCall("CreateCompatibleDC", "Ptr", sdc, "Ptr")
        bmp := DllCall("CreateDIBSection", "Ptr", sdc, "Ptr", bi, "UInt", 0, "Ptr*", &bits := 0, "Ptr", 0, "UInt", 0, "Ptr")
        DllCall("SelectObject", "Ptr", mdc, "Ptr", bmp, "Ptr")
    }
    DllCall("BitBlt", "Ptr", mdc, "Int", 0, "Int", 0, "Int", BW, "Int", BH, "Ptr", sdc, "Int", left, "Int", top, "UInt", 0xCC0020)
    DllCall("ReleaseDC", "Ptr", 0, "Ptr", sdc)
    ; how yellow each dot is, 0 to 1, and which columns have any
    ink := [], used := []
    Loop BH
        ink.Push([])
    Loop BW {
        cx := A_Index - 1, best := 0
        Loop BH {
            p := NumGet(bits, ((A_Index - 1) * BW + cx) * 4, "UInt")
            v := Clamp((Min(p >> 16 & 255, p >> 8 & 255) - 0x70) / 114, 0, 1)
            ink[A_Index].Push(v), best := Max(best, v)
        }
        used.Push(best > 0.5)
    }
    ; split into characters
    marks := [], from := 0, tall := 0
    Loop BW + 1 {
        lit := A_Index <= BW && used[A_Index]
        if (lit && !from)
            from := A_Index
        else if (!lit && from) {
            a := from, b := A_Index - 1, t := 0, u := 0, from := 0
            Loop BH {
                row := A_Index
                Loop b - a + 1
                    if (ink[row][a + A_Index - 1] > 0.5) {
                        t := t || row, u := row
                        break
                    }
            }
            marks.Push([a, b, t, u]), tall := Max(tall, u - t + 1)
        }
    }
    if (!marks.Length || tall < 8)
        return -1
    out := ""
    for m in marks {
        if (m[4] - m[3] + 1 < tall * 0.7) {
            if (m[3] <= marks[1][3] + tall * 0.5)
                return -1
            out .= ","
            continue
        }
        d := WhichDigit(ink, m)
        if (d = "")
            return -1
        out .= d
    }
    return RegExMatch(out, "^\d{1,3}(,\d{3})*$") ? Integer(StrReplace(out, ",")) : -1
}
; Squeezes one character into 8 by 12 and finds the digit it matches. "" if it isn't clear
WhichDigit(ink, m) {
    w := m[2] - m[1] + 1, h := m[4] - m[3] + 1, cells := []
    Loop 12 {
        y0 := (A_Index - 1) * h / 12, y1 := A_Index * h / 12
        Loop 8 {
            x0 := (A_Index - 1) * w / 8, x1 := A_Index * w / 8, sum := 0, area := 0
            yy := Floor(y0)
            while (yy < Min(h, Ceil(y1))) {
                wy := Min(yy + 1, y1) - Max(yy, y0), xx := Floor(x0)
                while (xx < Min(w, Ceil(x1))) {
                    wx := Min(xx + 1, x1) - Max(xx, x0)
                    if (wx > 0 && wy > 0)
                        sum += ink[m[3] + yy][m[1] + xx] * wx * wy, area += wx * wy
                    xx += 1
                }
                yy += 1
            }
            cells.Push(area ? sum / area : 0)
        }
    }
    best := 9, next := 9, which := ""
    for d, t in HONEYDIGITS {
        off := 0
        Loop Parse, t[1]
            off += (cells[A_Index] - Integer("0x" A_LoopField) / 15) ** 2
        off := off / 96 + (w / h - t[2]) ** 2
        if (off < best)
            next := best, best := off, which := d
        else if (off < next)
            next := off
    }
    return best < 0.12 && next - best > 0.03 ? which : ""
}

; ==================== dying (adapted from Natro Macro) ====================
; Looks for the "died" message once a second. Ignores it for 20 seconds after the app resets you on purpose
CheckDeath() {
    global died
    static pic := DiedPicture(), at := 0
    if (!watchDeath || died || A_TickCount - at < 1000 || A_TickCount - resetAt < 20000)
        return died
    at := A_TickCount
    try {
        WinGetClientPos &x, &y, &w, &h, ROBLOX
        died := ImageSearch(&fx, &fy, x + w // 2, y + h // 2, x + w, y + h, "*50 HBITMAP:*" pic) ? true : false
    }
    return died
}
DiedPicture() {
    w := StrLen(DIEDWORD[1]), bi := Buffer(40, 0)
    NumPut("UInt", 40, "Int", w, "Int", -DIEDWORD.Length, "UShort", 1, "UShort", 32, bi)
    bmp := DllCall("CreateDIBSection", "Ptr", 0, "Ptr", bi, "UInt", 0, "Ptr*", &bits := 0, "Ptr", 0, "UInt", 0, "Ptr")
    for y, line in DIEDWORD
        Loop Parse, line {
            k := Integer("0x" A_LoopField) / 15
            col := Round(0x22 + 200 * k) << 16 | Round(0x57 + 160 * k) << 8 | Round(0xA8 + 87 * k)
            NumPut("UInt", col, bits, ((y - 1) * w + A_Index - 1) * 4)
        }
    return bmp
}
; Something happened that means leaving the field
MustLeave() => (NoteHoney(), CheckBag() || CheckDeath())
NowMs() {
    static freq := (DllCall("QueryPerformanceFrequency", "Int64*", &q := 0), q)
    DllCall("QueryPerformanceCounter", "Int64*", &t := 0)
    return t * 1000 / freq
}

; ==================== haste (adapted from Natro Macro) ====================
; How much faster than normal you are right now, read from the buff icons at the top of the game
SpeedFactor() {
    static checkedAt := 0, factor := 1, slowAt := -99999, extra := 1, plus := 0, pictures := 0, pictureAt := -99999
        , w0 := 0, mdc := 0, bmp := 0, bits := 0
    if (!opt["haste"])
        return 1
    if (A_TickCount - checkedAt < 80)
        return factor
    checkedAt := A_TickCount
    try
        WinGetClientPos &x, &y, &w, , ROBLOX
    catch
        return factor
    if (w < 200)
        return factor
    sdc := DllCall("GetDC", "Ptr", 0, "Ptr")
    if (w != w0) {
        if (mdc)
            DllCall("DeleteDC", "Ptr", mdc), DllCall("DeleteObject", "Ptr", bmp)
        bi := Buffer(40, 0)
        NumPut("UInt", 40, "Int", w, "Int", -30, "UShort", 1, "UShort", 32, bi)
        mdc := DllCall("CreateCompatibleDC", "Ptr", sdc, "Ptr")
        bmp := DllCall("CreateDIBSection", "Ptr", sdc, "Ptr", bi, "UInt", 0, "Ptr*", &bits := 0, "Ptr", 0, "UInt", 0, "Ptr")
        DllCall("SelectObject", "Ptr", mdc, "Ptr", bmp, "Ptr")
        w0 := w
    }
    DllCall("BitBlt", "Ptr", mdc, "Int", 0, "Int", 0, "Int", w, "Int", 30, "Ptr", sdc, "Int", x, "Int", y + 48 + BarOffset(), "UInt", 0xCC0020)
    DllCall("ReleaseDC", "Ptr", 0, "Ptr", sdc)
    PixelAt(px, py) => NumGet(bits, (py * w + px) * 4, "UInt") & 0xFFFFFF

    ; Haste and coconut haste use the same icon. Melody looks similar but has dark parts
    from := 0, found := 0, x1 := 0, y1 := 0
    Loop 3 {
        if (!NextIcon(&ix, &iy))
            break
        if (!HasDark(ix + 2, Min(w, ix + Max(16, 2 * iy - 24)) - 3, iy - 2)) {
            found += 1
            if (found = 1)
                x1 := ix, y1 := iy
        }
        from := ix + 2 * iy - 14
    }
    stackCount := found ? ReadStacks() : 0
    if (found && pictures < 6 && A_TickCount - pictureAt > 90000) {
        pictures += 1, pictureAt := A_TickCount
        SavePicture(x, y + 40 + BarOffset(), Min(w, 640), 48, "haste " pictures)
        LogLine("  saved haste picture " pictures " (read as x" stackCount ")")
    }
    ; The other speed boosts change rarely, so look for them less often
    if (A_TickCount - slowAt > 2500) {
        slowAt := A_TickCount
        seen := OtherBoosts()
        extra := (seen.Has("plus") ? 2 : 1) * (seen.Has("oil") ? 1.2 : 1) * (seen.Has("smoothie") ? 1.25 : 1)
        plus := seen.Has("bear") ? 4 : 0
    }
    factor := (opt["speedNow"] + (found >= 2 ? 10 : 0) + plus) / opt["speedNow"] * (1 + stackCount * 0.1) * extra
    global speedSeen := factor
    return factor

    NextIcon(&ix, &iy) {
        px := Ceil(from / 5) * 5
        while (px < w) {
            best := w
            Loop 16 {
                py := 30 - A_Index
                if (PixelAt(px, py) != 0xF0F0F0)
                    continue
                l := px, rr := px
                while (l > from && PixelAt(l - 1, py) = 0xF0F0F0)
                    l -= 1
                while (rr < w - 1 && rr - l < 10 && PixelAt(rr + 1, py) = 0xF0F0F0)
                    rr += 1
                if (rr - l >= 9 && l < best)
                    best := l, iy := py
            }
            if (best < w) {
                ix := best
                return true
            }
            px += 5
        }
        return false
    }
    HasDark(xa, xb, yb) {
        yy := 0
        while (yy <= yb) {
            xx := xa
            while (xx <= xb) {
                if (Dark(xx, yy) && Dark(xx + 1, yy) && Dark(xx + 2, yy) && Dark(xx, yy + 1) && Dark(xx + 1, yy + 1) && Dark(xx + 2, yy + 1))
                    return true
                xx += 1
            }
            yy += 1
        }
        return false
    }
    Dark(xx, yy) => Near(PixelAt(xx, yy), 0x242424, 12)
    ; The last digit sits in the same place on every icon. Haste goes from 1 (no number) to 10
    ReadStacks() {
        best := 0, bestN := 1
        for n, rows in DIGITS
            for dy in [0, -1, 1, -2]
                for dx in [0, -1, 1] {
                    q := DigitScore(rows, x1 + 25 + dx, y1 - 15 + dy)
                    if (q > best)
                        best := q, bestN := n
                }
        return best < 0.88 ? 1 : bestN = 0 ? 10 : bestN
    }
    DigitScore(rows, xx, yy) {
        if (xx < 0 || xx + 12 > w || yy < 0 || yy + 14 > 30)
            return 0
        right := 0, wrong := 0
        for dy, line in rows
            Loop Parse, line {
                if (A_LoopField = " ")
                    continue
                q := PixelAt(xx + A_Index - 1, yy + dy - 1) >> 8 & 255
                if (A_LoopField = "#" ? q >= 0xA8 : q <= 0x70)
                    right += 1
                else if (++wrong > 16)
                    return 0
            }
        return right / (right + wrong)
    }
    OtherBoosts() {
        got := Map()
        for yy in [25, 26, 27]
            Loop w - 24 {
                xx := A_Index - 1, c0 := PixelAt(xx, yy)
                for b in BOOSTS {
                    if (got.Has(b[1]) || !Near(c0, b[3][1], b[2]))
                        continue
                    ok := true
                    for i, col in b[3]
                        if (!Near(PixelAt(xx + i - 1, yy), col, b[2])) {
                            ok := false
                            break
                        }
                    if (ok)
                        got[b[1]] := 1
                }
            }
        return got
    }
}
Near(p, q, v) => Abs((p >> 16) - (q >> 16)) <= v && Abs((p >> 8 & 255) - (q >> 8 & 255)) <= v && Abs((p & 255) - (q & 255)) <= v
; Newer Roblox has a taller top bar, which pushes the game's icons down 22 pixels. Checks which one this is
BarOffset() {
    static known := 0, offset := 22, triedAt := -99999
    hwnd := WinExist(ROBLOX)
    if (hwnd = known || A_TickCount - triedAt < 5000)
        return offset
    triedAt := A_TickCount
    for down in [22, 0]
        if (ReadBar(down) >= 0) {
            offset := down, known := hwnd
            break
        }
    return offset
}
ShapePicture(rows, colour) {
    w := StrLen(rows[1]), bi := Buffer(40, 0)
    NumPut("UInt", 40, "Int", w, "Int", -rows.Length, "UShort", 1, "UShort", 32, bi)
    bmp := DllCall("CreateDIBSection", "Ptr", 0, "Ptr", bi, "UInt", 0, "Ptr*", &bits := 0, "Ptr", 0, "UInt", 0, "Ptr")
    for y, line in rows
        Loop Parse, line
            NumPut("UInt", A_LoopField = "#" ? colour : 0, bits, ((y - 1) * w + A_Index - 1) * 4)
    return bmp
}
KeysTo(dirs, updown) {
    Loop Parse, dirs
        SendEvent "{" KEYS[A_LoopField] " " updown "}"
}
Active() => !paused && WinActive(ROBLOX)

AimMouse() {
    global mouseHeld
    if (mouseHeld || opt["click"] = 3)
        return
    WinGetPos &x, &y, &w, &h, ROBLOX
    MouseMove x + w // 2, y + h // 2
    if (opt["click"] = 1) {
        Click "Down"
        mouseHeld := true
    }
}
PressSlot(n) => Tap(Format("sc{:03X}", n + 1))
Tap(sc) {
    if (!WaitActive())
        return
    SendEvent "{" sc " down}"
    Sleep 70
    SendEvent "{" sc " up}"
    Sleep 180
}
WaitActive() {
    while (running && !Active()) {
        if (!WinExist(ROBLOX))
            return false
        if (opt["bg"])
            Grab()
        Sleep 100
    }
    return running
}
Wait(ms) {
    endAt := A_TickCount + ms
    while (running && A_TickCount < endAt)
        Sleep 20
}
ReleaseAll() {
    global mouseHeld
    for name, sc in KEYS
        if (GetKeyState(sc) && !GetKeyState(sc, "P"))
            SendEvent "{" sc " up}"
    if (mouseHeld) {
        Click "Up"
        mouseHeld := false
    }
}

; ==================== walking home (adapted from Natro Macro) ====================
; Walks to the hive from the field. Resets only if it can't walk: the first trip, after an own route,
; or when it can't find the hive on foot
GoHive() {
    global lastField, failWhy
    from := lastField
    if (opt["walkHome"] && camAligned && from != "") {
        ReleaseAll()
        Grab()
        if (WaitActive()) {
            Status("Walking to the hive from " from)
            failWhy := "", lastField := ""
            if (RunSteps(HOMEPATHS[from]) && FindHive())
                return
        }
        if (!running)
            return
        Status("Couldn't walk to the hive" (failWhy != "" ? " (" failWhy ")" : "") ", so resetting")
    }
    ToHive()
}
; Walks left along the hives until the message for your own hive shows
FindHive() {
    global failWhy
    WinGetClientPos &x, &y, , , ROBLOX
    MouseMove x + 350, y + 100
    if (SeesOwnHive())
        return true
    ; Left along the hives, then back to the right
    for way, back in Map("a", "d", "d", "a") {
        SendEvent "{" KEYS[way] " down}"
        endAt := A_TickCount + 15000, seen := false
        while (A_TickCount < endAt && running && Active())
            if (seen := SeesOwnHive())
                break
        SendEvent "{" KEYS[way] " up}"
        if (!running || !Active())
            return false
        ; Make sure it didn't walk past it
        if (seen)
            Loop 9 {
                if (!Hold(500))
                    return false
                if (SeesOwnHive())
                    return true
                if (!HoldKeys(back, Tiles(1.5)))
                    return false
            }
    }
    try {
        WinGetClientPos &x, &y, &w, &h, ROBLOX
        SavePicture(x, y, w, h, "no hive")
    }
    failWhy := "didn't see your hive"
    return false
}
; Saves part of the Roblox window as a picture in the app's folder, to find out what went wrong
SavePicture(x, y, w, h, name) {
    try {
        size := w * h * 4, bi := Buffer(40, 0)
        NumPut("UInt", 40, "Int", w, "Int", h, "UShort", 1, "UShort", 32, bi)
        sdc := DllCall("GetDC", "Ptr", 0, "Ptr"), dc := DllCall("CreateCompatibleDC", "Ptr", sdc, "Ptr")
        bmp := DllCall("CreateDIBSection", "Ptr", sdc, "Ptr", bi, "UInt", 0, "Ptr*", &bits := 0, "Ptr", 0, "UInt", 0, "Ptr")
        old := DllCall("SelectObject", "Ptr", dc, "Ptr", bmp, "Ptr")
        DllCall("BitBlt", "Ptr", dc, "Int", 0, "Int", 0, "Int", w, "Int", h, "Ptr", sdc, "Int", x, "Int", y, "UInt", 0xCC0020)
        head := Buffer(14, 0)
        NumPut("UShort", 0x4D42, "UInt", 54 + size, "UInt", 0, "UInt", 54, head)
        f := FileOpen(APPDIR "\" name ".bmp", "w")
        f.RawWrite(head), f.RawWrite(bi), f.RawWrite(bits, size), f.Close()
        DllCall("SelectObject", "Ptr", dc, "Ptr", old), DllCall("DeleteObject", "Ptr", bmp)
        DllCall("DeleteDC", "Ptr", dc), DllCall("ReleaseDC", "Ptr", 0, "Ptr", sdc)
    }
}
SeesOwnHive() {
    static pics := [ShapePicture(HONEYWORD, 0xF7FFF9), ShapePicture(POLLENPROMPT, 0xF7FFF9)]
    WinGetClientPos &x, &y, &w, , ROBLOX
    for pic in pics
        try
            if (ImageSearch(&fx, &fy, x + w // 2 - 200, y, x + w // 2 + 200, y + 165, "*2 *TransBlack HBITMAP:*" pic))
                return true
    return false
}

; ==================== routes ====================
ToHive() {
    global camTurns, resetAt, camAligned := false, lastField := ""
    Grab()
    Status("Going to hive", false)
    ReleaseAll()
    WaitActive()
    ShiftLockOff()
    if (camTurns) {     ; put the camera back how it was
        Turn("sc033", camTurns)
        camTurns := 0
    }
    Wait(300)
    Tap("sc001")
    Tap("sc013")
    Tap("sc01C")
    resetAt := A_TickCount
    Wait(opt["respawnSecs"] * 1000)
}
; Walks a recorded route. If it gets interrupted, resets and tries again
WalkTo(kind, name) {
    global failWhy := ""
    auto := IsAuto(kind, name)
    if (!auto && camAligned)    ; own routes start from a reset
        ToHive()
    Loop 3 {
        if (!WaitActive())
            return false
        Status((auto && UsesCannon(name) ? "Taking the cannon to " : "Walking to ") name)
        if (auto ? RunAuto(AUTOPATHS[name]) : PlayRoute(RouteFile(kind, name)))
            return true
        if (!running)
            return false
        Status((failWhy != "" ? failWhy : "Route interrupted") ", trying again")
        ToHive()
    }
    return false
}
PlayRoute(file) {
    start := A_TickCount
    Loop Parse, FileRead(file), "`n", "`r" {
        p := StrSplit(A_LoopField, ",")
        if (p.Length < 3 || !(KEYS.Has(p[2]) || p[2] = "wait"))
            continue
        at := p[1] * 100 / opt["speed"]
        while (A_TickCount - start < at) {
            if (!running || !Active()) {
                ReleaseAll()
                return false
            }
            Sleep 1
        }
        if (p[2] != "wait")
            SendEvent "{" KEYS[p[2]] " " p[3] "}"
    }
    ReleaseAll()
    return true
}

; ==================== route builder ====================
StepsFile(kind, name) => APPDIR "\routes\steps " kind " " name ".txt"
UsesSecs(a) => ACTIONS[a][2] != "tap" && ACTIONS[a][2] != "glide"

LoadSteps(kind, name) {
    list := []
    if !FileExist(StepsFile(kind, name))
        return list
    Loop Parse, FileRead(StepsFile(kind, name)), "`n", "`r" {
        p := StrSplit(A_LoopField, ",")
        if (p.Length = 3 && IsInteger(p[2]) && p[2] >= 1 && p[2] <= ACTIONS.Length && IsNumber(p[3]))
            list.Push({on: Number(p[1]), act: Integer(p[2]), secs: Number(p[3])})
    }
    return list
}

; Turns the ticked steps into the same format as a recorded route
StepsToRoute(list) {
    out := "", t := 0
    Ev(at, key, dir) {
        out .= Round(at) "," key "," dir "`n"
    }
    for st in list {
        if (!st.on)
            continue
        a := ACTIONS[st.act], ms := st.secs * 1000
        switch a[2] {
            case "hold", "jump":
                Loop Parse, a[3]
                    Ev(t, A_LoopField, "down")
                if (a[2] = "jump") {
                    ms := Max(ms, 300)
                    Ev(t + 100, "space", "down")
                    Ev(t + 200, "space", "up")
                }
                Loop Parse, a[3]
                    Ev(t + ms, A_LoopField, "up")
                t += ms + 50
            case "tap":
                Ev(t, a[3], "down")
                Ev(t + 100, a[3], "up")
                t += 300
            case "glide":
                Ev(t, "space", "down")
                Ev(t + 80, "space", "up")
                Ev(t + 230, "space", "down")
                Ev(t + 310, "space", "up")
                t += 450
            case "wait":
                t += ms
        }
    }
    if (out != "")
        Ev(t, "wait", "-")
    return out
}

OpenBuilder(kind, name) {
    global routeWin
    if (busy)
        return
    if (routeWin)
        Widget.Forget(routeWin)
    steps := LoadSteps(kind, name)
    if (!steps.Length)
        for s in STARTER
            steps.Push({on: 0, act: s[1], secs: s[2]})
    sel := 1, quiet := false
    win := Gui("+Owner" ui.Hwnd " -MinimizeBox -MaximizeBox", "Route to " name)
    routeWin := win
    win.BackColor := Hex(SHADE.bg)
    win.SetFont("s10 c" Hex(SHADE.text), "Segoe UI")
    DarkWindow(win)
    k := SHADE.card
    Label(win, 20, 14, 560, 28, "Route to " name, 18, -1, true)
    Label(win, 20, 42, 560, 22, "Tick what to do. It starts at your hive and goes down the list.", 13, SHADE.muted)
    lv := win.AddListView("x20 y76 w320 h372 Checked -Multi -Hdr NoSort -E0x200 Background" Hex(SHADE.card) " c" Hex(SHADE.text), ["Do this", "Seconds"])
    DarkBars(lv), Recolour.boxes[lv] := "card"
    lv.ModifyCol(1, 232), lv.ModifyCol(2, 60)
    names := []
    for a in ACTIONS
        names.Push(a[1])
    act := Picker(win, 370, 114, 216, names, 1, Edited, k)
    Label(win, 370, 152, 90, 28, "Seconds", 13, SHADE.muted, false, 0, k)
    secs := Stepper(win, 456, 152, 130, 1, 0, 120, Edited, 0.1, 1, k)
    Label(win, 370, 190, 216, 40, "Stopping short? Add seconds.`nGoing too far? Take some off.", 12, SHADE.muted, false, 0, k, true)
    Card(win, 356, 76, 244, 164, "This step")
    PushButton(win, 356, 252, 118, 34, "Add step", "plain", AddStep)
    PushButton(win, 482, 252, 118, 34, "Delete step", "plain", DelStep)
    PushButton(win, 356, 292, 118, 34, "Move up", "plain", () => MoveStep(-1))
    PushButton(win, 482, 292, 118, 34, "Move down", "plain", () => MoveStep(1))
    others := []
    for f in fields
        if (!(kind = "field" && f.name = name) && FileExist(StepsFile("field", f.name)))
            others.Push(f.name)
    Label(win, 356, 344, 244, 22, others.Length ? "Copy steps from" : "Routes you build can be copied here", 12, SHADE.muted)
    from := Picker(win, 356, 368, 244, others, 0, CopyFrom)
    if (!others.Length)
        from.Visible := false
    PushButton(win, 20, 462, 200, 42, "Save and test", "main", () => Save(true))
    PushButton(win, 230, 462, 110, 42, "Save", "plain", () => Save(false))
    PushButton(win, 482, 462, 118, 42, "Cancel", "quiet", () => CloseWin())
    lv.OnEvent("ItemSelect", Picked)
    lv.OnEvent("ItemCheck", Ticked)
    win.OnEvent("Close", (*) => CloseWin())
    Fill()
    win.Show("w620 h524")

    CloseWin() {
        if (routeWin = win)
            routeWin := 0
        Widget.Forget(win)
    }
    SecsText(st) => UsesSecs(st.act) ? Round(st.secs, 1) : "-"
    Fill() {
        quiet := true
        lv.Delete()
        for st in steps
            lv.Add(st.on ? "Check" : "-Check", ACTIONS[st.act][1], SecsText(st))
        sel := Clamp(sel, 1, Max(steps.Length, 1))
        if (steps.Length)
            lv.Modify(sel, "Select Focus Vis")
        ShowStep()
    }
    ShowStep() {
        quiet := true
        has := steps.Length > 0
        act.Enabled := has
        secs.Enabled := has && UsesSecs(steps[sel].act)
        if (has) {
            act.Choose(steps[sel].act)
            secs.Value := steps[sel].secs
        }
        SetTimer(Unquiet, -30)
    }
    Unquiet() {
        quiet := false
    }
    Picked(ctl, row, on) {
        if (quiet || !on || !row)
            return
        sel := row
        ShowStep()
    }
    Ticked(ctl, row, on) {
        if (!quiet)
            steps[row].on := on ? 1 : 0
    }
    Edited(from2, *) {
        if (quiet || !steps.Length)
            return
        st := steps[sel]
        if (IsObject(from2)) {
            st.act := act.Value
            if (UsesSecs(st.act) && st.secs <= 0)
                st.secs := 1
            ShowStep()
        } else
            st.secs := secs.Value
        lv.Modify(sel, "", ACTIONS[st.act][1], SecsText(st))
    }
    AddStep(*) {
        sel := steps.Length ? sel + 1 : 1
        steps.InsertAt(sel, {on: 1, act: 1, secs: 1})
        Fill()
    }
    DelStep(*) {
        if (!steps.Length)
            return
        steps.RemoveAt(sel)
        Fill()
    }
    MoveStep(dir) {
        to := sel + dir
        if (to < 1 || to > steps.Length)
            return
        tmp := steps[sel], steps[sel] := steps[to], steps[to] := tmp
        sel := to
        Fill()
    }
    CopyFrom(*) {
        steps := LoadSteps("field", from.Text)
        sel := 1
        Fill()
    }
    Save(test) {
        route := StepsToRoute(steps)
        if (route = "") {
            MsgBox "Tick at least one step first.", "Bee Swarm Farm", "Icon! Owner" win.Hwnd
            return
        }
        if (HasRoute(kind, name) && !FileExist(StepsFile(kind, name))
            && MsgBox("This replaces the route you recorded to " name ". Carry on?", "Bee Swarm Farm", "YesNo Icon? Owner" win.Hwnd) != "Yes")
            return
        out := ""
        for st in steps
            out .= st.on "," st.act "," Round(st.secs, 1) "`n"
        for file, text in Map(StepsFile(kind, name), out, RouteFile(kind, name), route) {
            if FileExist(file)
                FileDelete file
            FileAppend text, file
        }
        UseOwn(kind, name)
        CloseWin()
        FillFields(), FillJobs()
        Status("Route saved: " name)
        if (test)
            StartTest(kind, name)
    }
}

IsAuto(kind, name) {
    if (kind = "field")
        for f in fields
            if (f.name = name)
                return f.go != 2
    return false
}

; ==================== automatic routes ====================
; Waits precisely. False means it was stopped, paused or you switched window
; With haste := true, ms is at normal speed and it finishes sooner when you're faster
Hold(ms, haste := false) {
    last := NowMs()
    while (ms > 0) {
        if (!running || !Active())
            return false
        if (ms > 20)
            Sleep 1
        now := NowMs()
        ms -= (now - last) * (haste ? SpeedFactor() : 1)
        last := now
    }
    return true
}
Tiles(n) => n * 4000 / opt["speedNow"]      ; 4 studs in a tile
HoldKeys(dirs, ms) {
    KeysTo(dirs, "down")
    ok := Hold(ms, true)
    KeysTo(dirs, "up")
    return ok
}
Turn(sc, times) {
    Loop times {
        SendEvent "{" sc " down}"
        Sleep 40
        SendEvent "{" sc " up}"
        Sleep 60
    }
}

RunAuto(path) {
    global failWhy := "", camAligned
    ; After walking home the camera is already the right way round
    if (!camAligned && !FaceHive()) {
        ReleaseAll()
        return false
    }
    camAligned := true
    return RunSteps(path)
}
RunSteps(path) {
    ok := true
    Loop Parse, path, " " {
        t := A_LoopField, arg := SubStr(t, 2)
        switch SubStr(t, 1, 1) {
            case "R": ok := HoldKeys("w", Tiles(5)) && HoldKeys("d", Tiles(9.2 * opt["hive"] - 4))
            case "C": ok := FindCannon()
            case "+": SendEvent "{" KEYS[arg] " down}"
            case "-": SendEvent "{" KEYS[arg] " up}"
            case "=": ok := Hold(Number(arg))
            case "T": ok := Hold(Tiles(Number(arg)), true)
            case "W":
                p := StrSplit(arg, ":")
                ok := HoldKeys(p[2], Tiles(Number(p[1])))
            case "g": ok := TapSpace() && TapSpace()
            case "j": ok := TapSpace()
        }
        if (!ok)
            break
    }
    ReleaseAll()
    return ok
}
TapSpace() {
    SendEvent "{sc039 down}"
    ok := Hold(30)
    SendEvent "{sc039 up}"
    return ok && Hold(30)
}

; Turns the camera until the hive platform shows at the bottom of the screen, then turns right around
FaceHive() {
    global camTurns, failWhy
    if (!WaitActive())
        return false
    if (opt["facing"] = 3)
        return true
    if (opt["facing"] = 1) {
        if (!LookForHive())
            return false
    }
    Turn("sc034", 4)
    camTurns := Mod(camTurns + 4, 8)
    return Hold(300)
}
; Turns until the hive is behind you. Looks as you are, then tilted down, then zoomed out. If it still can't see
; it but you're standing on your hive, it uses the way that worked last time
LookForHive() {
    global camTurns, failWhy
    static savedPics := false
    TurnMore(n) {
        Turn("sc034", n)
        camTurns := Mod(camTurns + n, 8)
    }
    if (camTurns = 0 && opt["hiveTurn"] > 0)
        TurnMore(opt["hiveTurn"])
    for try2 in ["as is", "down", "out"] {
        if (try2 = "down")
            Turn("sc151", 1)
        else if (try2 = "out")
            Turn("sc018", 5)
        found := false
        Loop 4 {
            if (!Hold(300))
                break
            if (found := SeesHive())
                break
            TurnMore(2)
        }
        if (try2 = "down")
            Turn("sc149", 1)
        if (found) {
            if (opt["hiveTurn"] != camTurns)
                SetOpt("hiveTurn", camTurns)
            LogLine("  found the hive: turned " camTurns ", " try2)
            return true
        }
        if (!running || !Active())
            return false
    }
    home := SeesOwnHive()
    LogLine("  can't see the hive. On your own hive: " (home ? "yes" : "no") ", Shift Lock: " (ShiftLockOn() ? "on" : "off"))
    if (!savedPics) {
        savedPics := true
        Loop 4 {
            WinGetClientPos &x, &y, &w, &h, ROBLOX
            SavePicture(x, y, w, h, "hive look " A_Index)
            TurnMore(2)
            if (!Hold(300))
                return false
        }
    }
    if (home && opt["hiveTurn"] >= 0) {
        TurnMore(Mod(opt["hiveTurn"] - camTurns + 8, 8))
        return true
    }
    failWhy := home ? "couldn't see your hive" : "didn't come back at your hive, so check you've claimed one"
    return false
}
; ==================== Shift Lock ====================
; With Shift Lock on the mouse spins the camera, so nothing lines up. Its padlock is blue when it's on
ShiftLockOn() {
    try
        WinGetClientPos &x, &y, , &h, ROBLOX
    catch
        return false
    size := LOCKICON.Length, wide := size + 6, dots := CopyScreen(x + 11, y + h - 46, wide, wide)
    Loop 7 {
        dy := A_Index - 1
        Loop 7 {
            dx := A_Index - 1, on := 0, lines := 0, gapOn := 0, gaps := 0
            for yy, row in LOCKICON
                Loop Parse, row {
                    if (A_LoopField = "+")
                        continue
                    p := NumGet(dots, ((yy - 1 + dy) * wide + A_Index - 1 + dx) * 4, "UInt")
                    blue := (p & 255) > 150 && (p & 255) - (p >> 16 & 255) > 70 && (p & 255) - (p >> 8 & 255) > 15
                    if (A_LoopField = "#")
                        lines += 1, on += blue
                    else
                        gaps += 1, gapOn += blue
                }
            if (on > lines * 0.75 && gapOn < gaps * 0.4)
                return true
        }
    }
    return false
}
ShiftLockOff() {
    Loop 2 {
        if (!running || !Active() || !ShiftLockOn())
            return
        LogLine("  Shift Lock was on, turning it off")
        Tap("sc02A")
        Wait(400)
    }
}
; Pixels of part of the screen, 4 bytes each
CopyScreen(x, y, w, h) {
    bi := Buffer(40, 0), out := Buffer(w * h * 4, 0)
    NumPut("UInt", 40, "Int", w, "Int", -h, "UShort", 1, "UShort", 32, bi)
    sdc := DllCall("GetDC", "Ptr", 0, "Ptr"), dc := DllCall("CreateCompatibleDC", "Ptr", sdc, "Ptr")
    bmp := DllCall("CreateDIBSection", "Ptr", sdc, "Ptr", bi, "UInt", 0, "Ptr*", &bits := 0, "Ptr", 0, "UInt", 0, "Ptr")
    old := DllCall("SelectObject", "Ptr", dc, "Ptr", bmp, "Ptr")
    DllCall("BitBlt", "Ptr", dc, "Int", 0, "Int", 0, "Int", w, "Int", h, "Ptr", sdc, "Int", x, "Int", y, "UInt", 0xCC0020)
    DllCall("RtlMoveMemory", "Ptr", out, "Ptr", bits, "UPtr", w * h * 4)
    DllCall("SelectObject", "Ptr", dc, "Ptr", old), DllCall("DeleteObject", "Ptr", bmp)
    DllCall("DeleteDC", "Ptr", dc), DllCall("ReleaseDC", "Ptr", 0, "Ptr", sdc)
    return out
}
SeesHive() {
    WinGetClientPos &x, &y, &w, &h, ROBLOX
    top := y + 3 * h // 4, high := h // 4
    if (w < 200 || high < 20)
        return false
    ; Copy the bottom quarter of the game into memory
    bi := Buffer(40, 0)
    NumPut("UInt", 40, "Int", w, "Int", -high, "UShort", 1, "UShort", 32, bi)
    sdc := DllCall("GetDC", "Ptr", 0, "Ptr")
    mdc := DllCall("CreateCompatibleDC", "Ptr", sdc, "Ptr")
    bmp := DllCall("CreateDIBSection", "Ptr", sdc, "Ptr", bi, "UInt", 0, "Ptr*", &bits := 0, "Ptr", 0, "UInt", 0, "Ptr")
    old := DllCall("SelectObject", "Ptr", mdc, "Ptr", bmp, "Ptr")
    DllCall("BitBlt", "Ptr", mdc, "Int", 0, "Int", 0, "Int", w, "Int", high, "Ptr", sdc, "Int", x, "Int", top, "UInt", 0xCC0020)
    ; Look at every 4th pixel for solid strips of a hive colour
    counts := [], cache := Map()
    for col in HIVECOLOURS
        counts.Push(0)
    row := 0
    while (row < high) {
        last := 0, run := 0, p := bits + row * w * 4
        Loop w // 4 {
            px := NumGet(p, "UInt") & 0xFFFFFF, p += 16
            if (cache.Has(px))
                id := cache[px]
            else
                id := cache[px] := HiveColour(px)
            run := (id && id = last) ? run + 1 : 1
            last := id
            if (id && run >= 6)
                counts[id] += 1
        }
        row += 4
    }
    DllCall("SelectObject", "Ptr", mdc, "Ptr", old)
    DllCall("DeleteObject", "Ptr", bmp), DllCall("DeleteDC", "Ptr", mdc), DllCall("ReleaseDC", "Ptr", 0, "Ptr", sdc)
    return Max(counts*) >= w * w / 51200
}
HiveColour(px) {
    for i, col in HIVECOLOURS
        if (Abs((px >> 16) - (col >> 16)) <= 4 && Abs((px >> 8 & 255) - (col >> 8 & 255)) <= 4 && Abs((px & 255) - (col & 255)) <= 4)
            return i
    return 0
}

; Jumps on to the ramp and walks right until the cannon's "Fire" message shows
FindCannon() {
    global failWhy
    WinGetClientPos &x, &y, , , ROBLOX
    MouseMove x + 350, y + 100
    SendEvent "{sc039 down}{sc020 down}"
    ok := Hold(100)
    SendEvent "{sc039 up}"
    ok := ok && Hold(Tiles(2), true) && HoldKeys("wd", Tiles(1.5))
    if (!ok)
        return false
    SendEvent "{sc020 down}"
    endAt := A_TickCount + 10000, seen := false
    while (A_TickCount < endAt && running && Active())
        if (seen := SeesCannon())
            break
    SendEvent "{sc020 up}"
    if (!running || !Active())
        return false
    ; Make sure it didn't walk past it
    if (seen)
        Loop 9 {
            if (!Hold(500))
                return false
            if (SeesCannon())
                return true
            if (!HoldKeys("a", Tiles(1.5)))
                return false
        }
    failWhy := "couldn't find the cannon"
    return false
}
SeesCannon() {
    static pic := CannonPicture()
    WinGetClientPos &x, &y, &w, , ROBLOX
    try
        return ImageSearch(&fx, &fy, x + w // 2 - 200, y, x + w // 2 + 200, y + 165, "*2 *TransBlack HBITMAP:*" pic)
    return false
}
; Draws the shape of the letters to look for: off-white on black, 27 x 12
CannonPicture() {
    bi := Buffer(40, 0)
    NumPut("UInt", 40, "Int", 27, "Int", -12, "UShort", 1, "UShort", 32, bi)
    bmp := DllCall("CreateDIBSection", "Ptr", 0, "Ptr", bi, "UInt", 0, "Ptr*", &bits := 0, "Ptr", 0, "UInt", 0, "Ptr")
    Loop 12 {
        row := A_Index
        Loop Parse, (row = 3 || row = 4) ? "#######..........##......##" : "##...............##......##"
            NumPut("UInt", A_LoopField = "#" ? 0xF7FFF9 : 0, bits, ((row - 1) * 27 + A_Index - 1) * 4)
    }
    return bmp
}

CanUse() {
    if (busy)
        return false
    if (!WinExist(ROBLOX)) {
        Alert("Open Bee Swarm Simulator first.")
        return false
    }
    return true
}
StartTest(kind, name) {
    global running
    if (!CanUse())
        return
    if (!IsAuto(kind, name) && !HasRoute(kind, name))
        return Alert("Make a route to " name " first.")
    running := true
    SetTimer(RunTest.Bind(kind, name), -1)
}
RunTest(kind, name) {
    Begin()
    ToHive()
    ok := running && WalkTo(kind, name)
    Finish(ok ? "Got to " name : failWhy != "" ? "Test stopped: " failWhy : "Test stopped")
}
StartRecord(kind, name) {
    global running
    if (!CanUse())
        return
    if (MsgBox("Recording a route to " name ".`n`n1. You'll be reset to your hive. Wait for the beep.`n2. Walk there with W A S D and Space. Don't turn the camera.`n3. " (kind = "field" ? "Stop in the middle of the field" : "Press E when you get there") ", then press " opt["hkRec"] ".`n`nPress " opt["hkStop"] " to cancel.", "Bee Swarm Farm", "OKCancel Owner" ui.Hwnd) != "OK")
        return
    running := true
    SetTimer(RunRecord.Bind(kind, name), -1)
}
FinishRecord() {
    global recording := false
}
UseOwn(kind, name) {
    if (kind = "field")
        for f in fields
            if (f.name = name)
                f.go := 2
    SaveSoon()
}
RunRecord(kind, name) {
    global recording
    msg := "Recording cancelled"
    Begin()
    ToHive()
    if (running) {
        recording := true
        SoundBeep 1200, 200
        Status("RECORDING to " name " - press " opt["hkRec"] " when you're there")
        out := "", state := Map(), start := A_TickCount
        for k in KEYS
            state[k] := false
        while (recording) {
            for k, sc in KEYS {
                down := GetKeyState(sc, "P") ? true : false
                if (down != state[k]) {
                    state[k] := down
                    out .= (A_TickCount - start) "," k "," (down ? "down" : "up") "`n"
                }
            }
            Sleep 5
        }
        for k, isDown in state
            if (isDown)
                out .= (A_TickCount - start) "," k ",up`n"
        if (running && out = "")
            msg := "Nothing was recorded"
        else if (running) {
            file := RouteFile(kind, name)
            if FileExist(file)
                FileDelete file
            FileAppend out, file
            if FileExist(StepsFile(kind, name))   ; the recording replaces any built route
                FileDelete StepsFile(kind, name)
            UseOwn(kind, name)
            msg := "Route saved: " name
        }
    }
    Finish(msg)
    FillFields(), FillJobs()
    ui.Show()
}

HelpText() => "
(
QUICK START
1. On the Fields page, click your hive at the top. 1 is the hive closest to the cannon, 6 is the furthest.
2. Set your movement speed. It's in Bee Swarm's settings menu. Use the number without haste.
3. Switch on your fields and press Start.

It goes: hive, cannon and glider to the field, farm, hive, make honey, next field, and round again.
You need a parachute or glider, and the red cannon unlocked.

GET THERE BY
Cannon + glider: fully automatic. Sunflower, Dandelion, Mushroom, Coconut and Pepper walk instead.
My own route: uses a route you built or recorded.
I'm standing there: starts farming on the spot. Only for one field. It just leaves when your bag is full.
Press Test getting there to try a field without farming it.

UPDATES
When there's a new version, a yellow Update ready box shows on the left. Click it and it updates and opens again by itself.
Your settings, routes and results are kept.

RESULTS
When it stops you see how much honey you made, how long it ran and how each field did. Old sessions stay in the list, so click one to look back.
It reads the honey bar at the top of the game, so keep that uncovered. Honey from tokens counts too. Spending honey doesn't take any off.
A field gets the honey from its own tokens and from its bag when you convert.
Don't want it popping up? Turn off Show my results on the Options page.

IF THE CANNON DOESN'T WORK
"Couldn't see your hive": on the Options page, change Finding the hive to Always turn around. If it then walks the wrong way, use Don't turn.
"Couldn't find the cannon": check your hive slot and movement speed. Keep the Roblox window uncovered and big.
It turns Shift Lock off by itself.
"Didn't come back at your hive": claim a hive in the game first, then click its number at the top of the Fields page.

YOUR BEES AND TOKENS
Pick your bees on the My bees page. It then walks in short loops, so it passes each spot again before the tokens there run out.
It can't see tokens. It goes back over where your bees have been working, so it gets a lot of them but not every one.
Haste tokens are counted: it reads your speed boost off the screen and walks for less time, so it stays in the field.
If your bag stops filling for over a minute, it guesses it's off the field and lines up again.

HOW MANY BEES
Set it on the Options page. Fields you don't have enough bees for say so and get left out.

OWN ROUTE TIPS
- Don't turn the camera while recording.
- Record without speed boosts on. They make you walk too far. Haste is only adjusted for on the automatic routes and in the field.
- Got a different hive in a new server? Your routes will be off. Try to claim the same hive, or record again.
- Got faster boots? Raise My own routes: speed % on the Options page.

SIZE AND PATTERN
Each field's real size is built in. 60% is the safe setting. Higher covers more, but above about 75% a small bump can push you off the field.
Side to side and up and down are as you see it from your hive.
Walking out of the field? Lower the %. Missing the edges? Raise it.
More rows means tighter lines. It needs the right movement speed on the Fields page, and it has to start in the middle.

WALKING TO THE HIVE
Walk to the hive (Options page) makes it walk back from the field instead of resetting. It takes longer than a reset.
It still resets the first time you press Start, after you die, after you pause, for extra stops, for your own routes, and if it can't find your hive on foot. Resetting empties your bag, so walking is worth it.
Don't turn the camera while it runs.

WHEN YOUR BAG IS FULL
It watches the bag bar at the top of the game. When it reaches the % on the Options page, it goes to the hive, makes honey until the bag is empty, then goes back to the same field. If the bag still isn't full after 20 minutes, it goes anyway, which lines it back up with the middle.
If it can't read the bar, it makes honey for the Backup honey seconds instead.
Keep the bar uncovered. In background mode it can only see it while Roblox isn't covered.
With I'm standing there, it comes back by cannon or walking, so set your hive slot.

IF YOU DIE
When a monster gets you, it waits for you to respawn, then goes back to the same field. If you die 3 times in a row within a minute each, it moves on to the next field.
Keep the bottom right corner of Roblox uncovered, because that's where the message shows.

STAYING ON TRACK
Adjust for haste reads your speed boosts from the icons at the top of the game, so it doesn't walk too far. Keep them uncovered.
Reset to centre is off normally. If you turn it on, it resets your character every few minutes on purpose and walks back to the middle. Going to the hive with a full bag does the same job.
I'm standing there only goes back to the middle when your bag fills up, so it can drift. Use the cannon if you're going AFK.

COLLECTING BEE POWERS (TOKENS)
Pick the Collect tokens pattern. It crosses the field doing small loops, so it walks back over tokens your bees drop.
It can't see the tokens, so it will miss some. More rows helps.

BACKGROUND MODE
On the Options page. It takes you to the field, then gives your screen back while your bees collect. You stand still, so you get less pollen and hardly any tokens.
It beeps and counts down 5 seconds before it needs Roblox again, for the hive trip and once every 10 minutes so you don't get kicked. Let go of your keys and mouse until it switches back.
Run your other game in windowed or borderless mode, and don't minimise Roblox.
Close this app before playing games with anti-cheat. Some of them ban people for having AutoHotkey open.

EXTRA STOPS
Dispensers, boosters and Beesmas spots work the same way: make a route that ends with pressing E.

WHAT IT CAN'T DO
It only looks at the screen to find your hive, the cannon, your bag, your speed boosts and whether you died. It won't know if you got disconnected.
It doesn't do quests or fight bosses.

CREDITS
The automatic paths are adapted from Natro Macro by the Natro Team (github.com/NatroTeam/NatroMacro).
This app is free software under the GNU GPL v3, with no warranty. gnu.org/licenses/gpl-3.0.html
)"
