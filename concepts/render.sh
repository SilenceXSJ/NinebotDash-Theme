#!/bin/zsh
# Render every concept screen in dash.html to PNG with headless Chrome.
cd "${0:A:h}"
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
render() { # name query width height
  "$CHROME" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=2 \
    --virtual-time-budget=3000 --allow-file-access-from-files \
    --window-size=$3,$4 --screenshot="$PWD/out/$1.png" "file://$PWD/dash.html?s=$2" 2>/dev/null
}
mkdir -p out
render 01_main_ssj2      main   1280 480
render 02_stages_sheet   sheet  1360 1450
render 03_boot_shenron   boot   1280 480
render 04_charge_kamehameha charge 1280 480
render 05_max_ultra_instinct ui 1280 480
ls -la out
