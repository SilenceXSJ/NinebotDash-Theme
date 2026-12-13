#!/bin/zsh
# Render Ninebot 7" (1024x600) Dragon Ball theme concepts to PNG with headless Chrome.
cd "${0:A:h}"
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
render() { # name query width height
  "$CHROME" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=2 \
    --virtual-time-budget=3000 --allow-file-access-from-files \
    --window-size=$3,$4 --screenshot="$PWD/out/$1.png" "file://$PWD/screen7.html?s=$2" 2>/dev/null
}
mkdir -p out
render 20_7in_ssj2_speed     device       1164 740
render 21_7in_god_power      devicePower  1164 740
render 22_7in_ui_max         deviceUI     1164 740
render 23_7in_all_stages     sheet        1340 1960
ls -la out | grep " 2[0-9]_"
