# Region and window are picked before the delay, so menus can be opened during it.
dir="$HOME/downloads/screenshots"

menu() { fuzzel --dmenu --prompt "$1 " --lines "$2"; }

mode=$(printf 'Region\nScreen\nWindow\n' | menu "Screenshot:" 3) || exit 0

case "$mode" in
  Region) geom=$(slurp -d) || exit 0 ;;
  Window)
    # Boxes of the windows on every visible workspace, for slurp to snap to.
    ws=$(hyprctl -j monitors | jq -c 'map(.activeWorkspace.id)')
    boxes=$(hyprctl -j clients | jq -r --argjson ws "$ws" \
      '.[] | select(.workspace.id as $w | $ws | index($w)) | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"')
    geom=$(printf '%s\n' "$boxes" | slurp -r) || exit 0
    ;;
  Screen)
    geom=$(hyprctl -j monitors | jq -r '.[] | select(.focused) |
      "\(.x),\(.y) \((.width / .scale) | floor)x\((.height / .scale) | floor)"')
    ;;
  *) exit 0 ;;
esac

# Typing any other number of seconds works too.
delay=$(printf 'Now\n3s\n5s\n10s\n' | menu "Delay:" 4) || exit 0
delay=${delay%s}
[ "$delay" = Now ] && delay=0
case "$delay" in '' | *[!0-9]*) exit 1 ;; esac

if [ "$delay" -gt 0 ]; then
  notify-send -t $((delay * 1000)) -a screenshot "Screenshot in ${delay}s"
  sleep "$delay"
else
  # Let fuzzel's surface unmap so it isn't in the shot.
  sleep 0.2
fi

mkdir -p "$dir"
file="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"
grim -g "$geom" "$file"
wl-copy --type image/png < "$file"
notify-send -a screenshot -i "$file" "Screenshot saved" "$file"
