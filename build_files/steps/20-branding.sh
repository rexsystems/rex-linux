# Point leftover Bazzite defaults at the Rex artwork.

# Login screen and any app that asks for "the default wallpaper".
if magick /usr/share/backgrounds/rex/rex-ember.png -quality 90 /usr/share/backgrounds/rex/rex-ember.jxl \
    && magick identify /usr/share/backgrounds/rex/rex-ember.jxl; then
    ln -sf /usr/share/backgrounds/rex/rex-ember.jxl /usr/share/backgrounds/default.jxl
    ln -sf /usr/share/backgrounds/rex/rex-ember.jxl /usr/share/backgrounds/default-dark.jxl
else
    echo "ImageMagick can't write JPEG XL here; keeping PNG wallpapers only"
    rm -f /usr/share/backgrounds/rex/rex-ember.jxl
fi

# Hide Bazzite's own wallpapers from the picker so the Rex ones stand out;
# they stay on disk.
gtk-update-icon-cache -f /usr/share/icons/hicolor || true
