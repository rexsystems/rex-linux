# Desktop defaults: KDE gets a Rex look-and-feel and color scheme, GNOME gets
# Rex settings compiled into its schemas.
if [[ "$DESKTOP" == kde ]]; then
    command -v kwriteconfig6 >/dev/null
    base=$(kreadconfig6 --file /etc/xdg/kdeglobals --group KDE --key LookAndFeelPackage)
    : "${base:=org.kde.breezedark.desktop}"
    src=/usr/share/plasma/look-and-feel/$base
    dst=/usr/share/plasma/look-and-feel/com.rexsystems.ember.desktop
    [[ -d "$src" ]]
    cp -a "$src" "$dst"
    jq '.KPlugin.Id = "com.rexsystems.ember.desktop"
        | .KPlugin.Name = "Rex Ember"
        | .KPlugin.Description = "The Rex Linux look"
        | .KPlugin.Authors = [{"Name": "RexSystems"}]' \
        "$src/metadata.json" > "$dst/metadata.json"
    defaults=$dst/contents/defaults
    touch "$defaults"
    kwriteconfig6 --file "$defaults" --group kdeglobals --group General --key ColorScheme RexEmber
    kwriteconfig6 --file "$defaults" --group Wallpaper --key Image RexEmber
    kwriteconfig6 --file "$defaults" --group KSplash --key Theme org.kde.breeze.desktop
    echo "--- $defaults"; cat "$defaults"

    # New users read /etc/xdg/kdeglobals before they have their own, so put
    # the full Rex Ember palette there too.
    kwriteconfig6 --file /etc/xdg/kdeglobals --group KDE --key LookAndFeelPackage com.rexsystems.ember.desktop
    kwriteconfig6 --file /etc/xdg/kdeglobals --group General --key ColorScheme RexEmber
    python3 - <<'PY'
import re, subprocess
group = None
for line in open('/usr/share/color-schemes/RexEmber.colors'):
    line = line.strip()
    if not line:
        continue
    m = re.fullmatch(r'\[(.+)\]', line)
    if m:
        group = m.group(1).split('][')
        continue
    if group and group[0] in ('General',):
        continue
    key, _, value = line.partition('=')
    args = ['kwriteconfig6', '--file', '/etc/xdg/kdeglobals']
    for g in group:
        args += ['--group', g]
    subprocess.run(args + ['--key', key, value], check=True)
PY
    echo "--- /etc/xdg/kdeglobals"; head -20 /etc/xdg/kdeglobals
fi

if [[ "$DESKTOP" == gnome ]]; then
    glib-compile-schemas /usr/share/glib-2.0/schemas
    wallpaper=$(GSETTINGS_BACKEND=memory gsettings get org.gnome.desktop.background picture-uri)
    accent=$(GSETTINGS_BACKEND=memory gsettings get org.gnome.desktop.interface accent-color)
    echo "GNOME defaults: wallpaper=$wallpaper accent=$accent"
    [[ "$wallpaper" == "'file:///usr/share/backgrounds/rex/rex-ember.png'" ]]
    [[ "$accent" == "'orange'" ]]
fi
