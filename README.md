<p align="center"><img src="branding/rex-linux-icon.svg" width="96" alt="Rex Linux logo"></p>

# Rex Linux

A fast, customizable Fedora desktop by [RexSystems](https://rexsystems.me), built on [Bazzite](https://bazzite.gg) from the [Universal Blue](https://universal-blue.org) project.

**Download and install guide:** https://linux.rexsystems.me

- **Fedora 45 underneath**, with Bazzite's kernel, Steam, Proton and controller support.
- **NVIDIA with Secure Boot**: the NVIDIA editions ship NVIDIA's open driver, built and signed by Universal Blue (GTX 16 / RTX 20 series and newer).
- **Image-based updates you can undo**: rebuilt every day, applied on restart, with the previous version always in the boot menu.
- **Tuned**: zram-friendly memory settings, BBR with fair queueing, no NMI watchdog, no waiting for the network at boot, optional sched_ext schedulers.
- **One `rex` command** to update, roll back, switch desktop or GPU edition, change the theme and install app bundles.
- **RexSystems apps** included: Tarn, Azalea and Cairn.

## Editions

| Image | Desktop | Graphics |
|---|---|---|
| `ghcr.io/rexsystems/rex-linux` | KDE Plasma | AMD, Intel, older NVIDIA |
| `ghcr.io/rexsystems/rex-linux-nvidia` | KDE Plasma | NVIDIA GTX 16, RTX 20 and newer |
| `ghcr.io/rexsystems/rex-linux-gnome` | GNOME | AMD, Intel, older NVIDIA |
| `ghcr.io/rexsystems/rex-linux-gnome-nvidia` | GNOME | NVIDIA GTX 16, RTX 20 and newer |

Already on Fedora Atomic, Bazzite or another bootc system:

```bash
sudo bootc switch ghcr.io/rexsystems/rex-linux-nvidia:latest
```

Check an image's signature (signed keyless by this repository's build workflow):

```bash
cosign verify ghcr.io/rexsystems/rex-linux:latest \
  --certificate-identity-regexp '^https://github.com/rexsystems/rex-linux/' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com
```

## How it's built

| Path | What it is |
|---|---|
| `Containerfile`, `build_files/` | Builds each edition on top of the matching Bazzite image |
| `system_files/` | Files copied into the image (`shared/`, plus `kde/` or `gnome/`) |
| `system_files/shared/usr/bin/rex` | The `rex` command |
| `branding/` | Logo, wallpapers and the scripts that render them (`branding/render.sh`) |
| `installer/` | The installer ISO: Fedora's netinstall plus a Rex kickstart, and the VM test |
| `site/` | linux.rexsystems.me |
| `.github/workflows/` | Daily image builds, the ISO build and install test, site previews |

Every image build runs `bootc container lint` and its own checks. The ISO workflow installs each edition into a virtual machine, boots it and checks that the desktop starts.

Build an edition locally:

```bash
podman build --build-arg BASE_IMAGE=ghcr.io/ublue-os/bazzite-nvidia-open:stable \
  --build-arg IMAGE_NAME=rex-linux-nvidia --build-arg DESKTOP=kde --build-arg GPU=nvidia \
  --build-arg VERSION_TAG=45.local -t rex-linux-nvidia .
```

## Credits

Rex Linux stands on [Fedora](https://fedoraproject.org), [Universal Blue](https://universal-blue.org) and [Bazzite](https://bazzite.gg). Problems that also happen on Bazzite are best reported there; anything Rex-specific goes to [this repo's issues](https://github.com/rexsystems/rex-linux/issues).

Code is under the [Apache 2.0 license](LICENSE). The Rex Linux logo and wallpapers are RexSystems artwork. The wordmark uses Bricolage Grotesque (SIL Open Font License).
