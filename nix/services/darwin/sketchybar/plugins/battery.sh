BATT="$(pmset -g batt)"
if [[ $BATT =~ ([0-9]+)% ]]; then
  PERCENTAGE="${BASH_REMATCH[1]}"
else
  exit 0
fi

# pmset の状態文字列から充電状態を判定する
# ("not charging" を "charging" より先に判定する必要がある)
case "$BATT" in
*"; charged"*) STATUS=charged ;;
*"; not charging"*) STATUS=plugged ;;
*"; charging"*) STATUS=charging ;;
*) STATUS=discharging ;;
esac

if [ "$STATUS" = charging ]; then
  ICON="󰂄"
else
  case "$PERCENTAGE" in
  9[0-9] | 100) ICON="" ;;
  [6-8][0-9]) ICON="" ;;
  [3-5][0-9]) ICON="" ;;
  [1-2][0-9]) ICON="" ;;
  *) ICON="" ;;
  esac
fi

# 残量と充電状態で色を変える（従来は常に紫だったため 10% と 90% が見分けられなかった）
if [ "$STATUS" = charging ] || [ "$STATUS" = charged ]; then
  COLOR="$COLOR_GREEN"
elif [ "$PERCENTAGE" -lt 20 ]; then
  COLOR="$COLOR_PINK"
elif [ "$PERCENTAGE" -lt 40 ]; then
  COLOR="$COLOR_ORANGE"
else
  COLOR="$COLOR_PURPLE"
fi

sketchybar --set "$NAME" \
  icon="$ICON" \
  icon.color="$COLOR" \
  label="$PERCENTAGE%" \
  label.color="$COLOR" \
  background.color="$COLOR_BG" \
  background.drawing=on
