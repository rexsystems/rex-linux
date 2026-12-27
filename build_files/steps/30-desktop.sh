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

    # The Steam Deck look-and-feel picks the wallpaper in a setup script that
    # runs when the desktop is first created; point it at Rex Ember.
    folder_js=$dst/contents/plasmoidsetupscripts/org.kde.plasma.folder.js
    if [[ -f "$folder_js" ]]; then
        echo "--- $folder_js (before)"; cat "$folder_js"
        python3 - "$folder_js" <<'PY'
import re, sys
path = sys.argv[1]
s = open(path).read()
rex = "file:///usr/share/wallpapers/RexEmber/contents/images/3840x2160.png"
new, n = re.subn(r'(writeConfig\(\s*["\']Image["\']\s*,\s*)(["\'])[^"\']*\2', lambda m: m.group(1) + '"' + rex + '"', s)
if n == 0:
    obj = "applet" if "applet." in s else "desktop"
    new = s + f"""
// Rex Linux wallpaper
{obj}.wallpaperPlugin = "org.kde.image";
{obj}.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
{obj}.writeConfig("Image", "{rex}");
"""
open(path, "w").write(new)
print(f"replaced {n} wallpaper setting(s)")
PY
        echo "--- $folder_js (after)"; cat "$folder_js"
        grep -q "RexEmber" "$folder_js"
    fi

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
    # The logo menu in the top-left corner shows Bazzite's logo; swap in Rex.
    res=/usr/share/gnome-shell/extensions/logomenu@aryan_k/Resources
    if [[ -d "$res" ]]; then
        for f in bazzite-logo.svg bazzite-logo-le.svg; do cp /usr/share/rex/rex-linux-glyph.svg "$res/$f"; done
        cp /usr/share/rex/rex-linux-glyph-white.svg "$res/bazzite-logo-symbolic.svg"
    fi
    glib-compile-schemas /usr/share/glib-2.0/schemas
    wallpaper=$(GSETTINGS_BACKEND=memory gsettings get org.gnome.desktop.background picture-uri)
    accent=$(GSETTINGS_BACKEND=memory gsettings get org.gnome.desktop.interface accent-color)
    echo "GNOME defaults: wallpaper=$wallpaper accent=$accent"
    [[ "$wallpaper" == "'file:///usr/share/backgrounds/rex/rex-ember.png'" ]]
    [[ "$accent" == "'orange'" ]]
fi

# First login: Bazzite's welcome portal and Bazzite news pop-ups are left out
# (the portal is still in the app menu). Steam still starts, as on Bazzite.
rm -f /etc/skel/.config/autostart/bazzite-portal.desktop
if [[ -f /etc/xdg/autostart/bazzite-announcement.desktop ]]; then
    echo "Hidden=true" >> /etc/xdg/autostart/bazzite-announcement.desktop
fi
