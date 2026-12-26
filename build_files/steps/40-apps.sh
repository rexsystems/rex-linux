# RexSystems apps: Tarn (music), Azalea (SSH) and Cairn, from the x86_64 RPMs
# of their latest GitHub releases (the workflow downloads them into
# extra_rpms/<app>/). New app versions arrive with each daily image build.
shopt -s nullglob
installed=()
for app in tarn azalea cairn; do
    rpms=("$CTX/extra_rpms/$app"/*.rpm)
    if (( ${#rpms[@]} == 0 )); then
        echo "::warning::No $app package was provided to this build; skipping $app"
        continue
    fi
    dnf5 -y install "${rpms[@]}"
    installed+=("$app")
done
echo "RexSystems apps installed: ${installed[*]:-none}"
# Tarn and Azalea must be there; Cairn is a bonus.
rpm -q tarn azalea
