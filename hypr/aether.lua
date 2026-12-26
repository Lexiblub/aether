-- Aether: Hyprland integration.
--
-- Your ~/.config/hypr/hyprland.lua loads this file from the small block the
-- installer adds at its top. The block has to be at the top: Aether claims its
-- keys first, then hands back every key that your own config binds further
-- down. A key never does two things at once, and your config always wins.
--
-- To change one of these files, copy it from ~/.local/share/aether/hypr/ to
-- ~/.config/aether/hypr/ and edit the copy. Your copy is used instead of the
-- original, and updates leave it alone.

require("aether-startup")
require("aether-rules")
require("aether-layouts")
require("aether-binds")
require("aether-laptop")
require("aether-settings")
