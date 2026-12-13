#!/bin/zsh
# Render single-gauge concept screens to PNG with headless Chrome.
cd "${0:A:h}"
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
render() { # name query width height
  "$CHROME" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=2 \
    --virtual-time-budget=3000 --allow-file-access-from-files \
    --window-size=$3,$4 --screenshot="$PWD/out/$1.png" "file://$PWD/single_gauge.html?s=$2" 2>/dev/null
}
mkdir -p out
render 10_single_hero_speed  hero       1000 820
render 11_single_hero_power  heroPower  1000 820
render 12_single_stages      sheet      1500 1000
ls -la out | grep " 1[0-9]_"
