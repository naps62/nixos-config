dir="$HOME/downloads/screenshots"

# Catppuccin Mocha: dim the screen, clear selection, mauve border.
slurp_style=(-b '#@crust@99' -s '#00000000' -c '#@accent@ff' -B '#@accent@33' -w 3 -F 'FiraCode Nerd Font')

# Entries are "<glyph>  <word>"; only the last word is used.
menu() { walker --dmenu --placeholder "$1" --nohints --width 320 --maxheight 180 | awk '{print $NF}'; }

# `screenshot annotate`: pick a region and open it straight in satty.
if [ "${1:-}" = annotate ]; then
  geom=$(slurp "${slurp_style[@]}" -d) || exit 0
  sleep 0.2
  grim -g "$geom" - | satty --filename -
  exit 0
fi

mode=$(printf '󰩭  Region\n󰍹  Screen\n󰖯  Window\n' | menu "Screenshot") || exit 0
[ -n "$mode" ] || exit 0

# Typing any other number of seconds works too.
delay=$(printf '󰄉  Now\n󰔛  3s\n󰔛  5s\n󰔛  10s\n' | menu "Delay") || exit 0
delay=${delay%s}
[ "$delay" = Now ] && delay=0
case "$delay" in '' | *[!0-9]*) exit 1 ;; esac

# The area is picked before the delay, so menus can be opened during it.
case "$mode" in
  Region) geom=$(slurp "${slurp_style[@]}" -d) || exit 0 ;;
  Window)
    # Boxes of the windows on every visible workspace, for slurp to snap to.
    ws=$(hyprctl -j monitors | jq -c 'map(.activeWorkspace.id)')
    boxes=$(hyprctl -j clients | jq -r --argjson ws "$ws" \
      '.[] | select(.workspace.id as $w | $ws | index($w)) | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"')
    geom=$(printf '%s\n' "$boxes" | slurp "${slurp_style[@]}" -r) || exit 0
    ;;
  Screen)
    geom=$(hyprctl -j monitors | jq -r '.[] | select(.focused) |
      "\(.x),\(.y) \((.width / .scale) | floor)x\((.height / .scale) | floor)"')
    ;;
  *) exit 0 ;;
esac

# One notification, replaced in place each second, then expired so it isn't
# in the shot. The final sleep also lets walker/slurp surfaces unmap.
id=0
for ((i = delay; i > 0; i--)); do
  id=$(notify-send -p -r "$id" -t 1500 -a screenshot "Screenshot in ${i}s")
  sleep 1
done
[ "$id" -gt 0 ] && notify-send -r "$id" -t 1 -a screenshot "Screenshot"
sleep 0.3

mkdir -p "$dir"
file="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"
grim -g "$geom" "$file"
wl-copy --type image/png < "$file"

# The Annotate button opens the saved shot in satty. The timeout stops the
# waiting notify-send from lingering once the notification is long gone.
(
  action=$(timeout 300 notify-send -a screenshot -i "$file" -A annotate=Annotate "Screenshot saved" "$file") || true
  if [ "$action" = annotate ]; then exec satty --filename "$file"; fi
) &
