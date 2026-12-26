# RexSystems apps: Tarn (music) and Azalea (SSH) from their dnf repositories,
# Cairn from its latest GitHub release when the workflow downloaded it.
# The repos are switched off afterwards; new app versions arrive with each
# daily image build.
retry() { local n; for n in 1 2 3 4 5; do "$@" && return 0; sleep $((n * 5)); done; return 1; }

retry curl -fsSLo /etc/yum.repos.d/tarn.repo https://updates.tarn.rexsystems.me/rpm/tarn.repo
retry curl -fsSLo /etc/yum.repos.d/azalea.repo https://updates.azalea.rexsystems.me/rpm/azalea.repo
retry dnf5 -y install tarn azalea

shopt -s nullglob
cairn=("$CTX"/extra_rpms/*.rpm)
if (( ${#cairn[@]} )); then
    dnf5 -y install "${cairn[@]}"
else
    echo "No Cairn package was provided to this build; skipping Cairn"
fi

sed -i 's/^enabled=1/enabled=0/' /etc/yum.repos.d/tarn.repo /etc/yum.repos.d/azalea.repo
rpm -q tarn azalea
