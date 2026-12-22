#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
HAMMERSPOON_APP="/Applications/Hammerspoon.app"
HS_DIR="$HOME/.hammerspoon"
SPOONS_DIR="$HS_DIR/Spoons"
INIT_FILE="$HS_DIR/init.lua"
START_MARKER="-- >>> Post installer >>>"

printf "\nInstalling Post...\n\n"

if [ ! -d "$HAMMERSPOON_APP" ]; then
  echo "Hammerspoon is not installed."
  echo "Opening the official Releases page..."
  open "https://github.com/Hammerspoon/hammerspoon/releases"
  echo
  echo "Install Hammerspoon first, then run Install Post.command again."
  read -n 1 -s -r -p "Press any key to close..."
  echo
  exit 1
fi

# Upgrades replace the Spoon code only. Keep the capture folder and custom bindings.
SPOON="$SPOONS_DIR/Post.spoon"
SOURCE="$SCRIPT_DIR/Post.spoon/init.lua"
if [ ! -s "$SOURCE" ]; then
  echo "Missing Post.spoon/init.lua. Extract the entire ZIP and try again."
  exit 1
fi
mkdir -p "$SPOON"
STAMP="$(date +%Y%m%d-%H%M%S)-$$"
if [ -f "$SPOON/init.lua" ] && ! cmp -s "$SOURCE" "$SPOON/init.lua"; then
  cp -p "$SPOON/init.lua" "$HS_DIR/Post.spoon-init.lua.backup-$STAMP"
fi
STAGED="$(mktemp "$SPOON/.install.XXXXXX")"
trap 'rm -f "$STAGED"' EXIT
cp "$SOURCE" "$STAGED"
mv "$STAGED" "$SPOON/init.lua"

if [ ! -f "$INIT_FILE" ] || ! grep -Fqx -- "$START_MARKER" "$INIT_FILE"; then
  if [ -s "$INIT_FILE" ]; then
    cp -p "$INIT_FILE" "$INIT_FILE.post-backup-$STAMP"
  fi
  cat >> "$INIT_FILE" <<'BLOCK'

-- >>> Post installer >>>
hs.loadSpoon("Post")

spoon.Post:bindHotkeys({
    show = {{"alt"}, "D"}
})
-- <<< Post installer <<<
BLOCK
fi

# Restart Hammerspoon so the new config loads immediately
osascript -e 'tell application "Hammerspoon" to quit' >/dev/null 2>&1 || true
sleep 1
open -a Hammerspoon

printf "\nPost installed.\n\n"
echo "Press Option + D to open LitePost, then Command + O to edit a Markdown file."
echo "The first time it opens, choose your Markdown storage folder."
echo
echo "To change the capture folder later, run spoon.Post:chooseStoragePath() in Hammerspoon Console."
echo
read -n 1 -s -r -p "Press any key to close..."
echo
