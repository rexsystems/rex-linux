#!/usr/bin/env python3
"""Rebrand the Fedora netinstall boot menu as the Rex Linux installer.

usage: grub_menu.py grub.cfg [timeout]

- names every entry "Rex Linux" instead of "Fedora <n>"
- drops the "Test this media" entry, so the default entry installs straight away
- splits the install entry into KDE Plasma (default) and GNOME
"""
import re
import sys

path = sys.argv[1]
timeout = sys.argv[2] if len(sys.argv) > 2 else "10"
text = open(path).read()

# Menu entries are "menuentry '...' ... {\n ... \n}" blocks.
block_re = re.compile(r"^menuentry '([^']*)'(.*?)\{\n(.*?)^\}\n", re.M | re.S)


def rename(title):
    title = re.sub(r"Fedora(?: Linux)? \d+", "Rex Linux", title)
    return title.replace("Fedora", "Rex Linux")


out, pos = [], 0
for m in block_re.finditer(text):
    out.append(text[pos:m.start()])
    pos = m.end()
    title, opts, body = m.group(1), m.group(2), m.group(3)
    if title.startswith("Test this media"):
        continue  # media check entry: skip it
    title = rename(title)
    if title.startswith("Install Rex Linux") and "basic graphics" not in title.lower():
        kde = f"menuentry 'Install Rex Linux (KDE Plasma)'{opts}{{\n{body}}}\n"
        gnome_body = re.sub(r"^(\s*linux(?:efi)?\s+\S+)(.*)$", r"\1\2 rex.desktop=gnome", body, flags=re.M)
        gnome = f"menuentry 'Install Rex Linux (GNOME)'{opts}{{\n{gnome_body}}}\n"
        out.append(kde + gnome)
        continue
    out.append(f"menuentry '{title}'{opts}{{\n{body}}}\n")
out.append(text[pos:])
text = "".join(out)

text = re.sub(r"^set default=.*$", 'set default="0"', text, flags=re.M)
text = re.sub(r"^set timeout=.*$", f"set timeout={timeout}", text, flags=re.M)
# Submenu titles (Troubleshooting) and any remaining mentions
text = re.sub(r"Fedora(?: Linux)? \d+", "Rex Linux", text)
text = text.replace("Rescue a Fedora system", "Rescue an installed system")
open(path, "w").write(text)
