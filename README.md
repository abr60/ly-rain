# ly-rain

A **Catppuccin Mocha** theme for the [Ly](https://github.com/fairyglade/ly) TUI display manager, with a calm, full-screen animated rain background.

<p align="center">
  <img src="assets/preview.gif" alt="ly-rain preview" width="800">
</p>

- Catppuccin Mocha palette (truecolor) for the Ly UI and the Linux console
- Deterministic rain animation (`.dur`) that fills the whole TTY
- A quiet zone around the login box, with small splashes on the floor / box edge
- Regenerates the rain for your real console size on every Ly start (a `.dur` is a fixed-size frame, so a wrong-sized file looks "shrunk" and centered)

> Also included in [Cozy](https://github.com/abr60/cozy) (`default/ly/` + `install/login/ly.sh`).

## Preview

The animation is a gentle, palette-matched rain field (no harsh flashing) rendered as a Ly `dur_file` animation. The login box stays readable with a blank/clear background.

## Requirements

- Linux with [Ly](https://github.com/fairyglade/ly)
- Python 3 (used to generate the rain animation for your console size)
- Arch Linux: `sudo pacman -S ly python` (the installer does this for you)

## Install

```sh
git clone https://github.com/abr60/ly-rain.git
cd ly-rain
./install.sh
```

This installs the theme files to `/etc/ly` and regenerates `rain.dur` for your current console size. It **does not** change your display-manager services unless you ask it to.

To install and enable Ly on tty1 (and disable/mask `getty@tty1` to avoid a TTY flicker):

```sh
./install.sh --enable
```

Use `--tty N` to target a different TTY.

## What gets installed

| File | Purpose |
|---|---|
| `/etc/ly/config.ini` | Catppuccin Mocha Ly colors/layout/animation settings |
| `/etc/ly/startup.sh` | Sets the Linux console palette and regenerates `rain.dur` for the real TTY size |
| `/etc/ly/generate-rain.py` | Deterministic rain `.dur` generator |
| `/etc/ly/rain.dur` | Bundled fallback animation (regenerated for your size) |

Existing files are backed up as `*.bak-<timestamp>`.

## How the rain sizing works

Ly's `dur_file` animation is a fixed-size frame centered on the screen (`dur_offset_alignment = center`). If the `.dur` is smaller than your TTY, it looks shrunken with a border.

`startup.sh` handles this by detecting the real console size (waiting past the brief early-boot `160x50` dummy console) and regenerating `/etc/ly/rain.dur` before Ly draws. You can also regenerate manually:

```sh
sudo python3 /etc/ly/generate-rain.py /etc/ly/rain.dur 240 67  # width height
```

## Troubleshooting

- **Rain looks small/shrunk:** the `.dur` size doesn't match your TTY. Check `stty size </dev/tty1` vs the animation, then regenerate (see above). Logs: `journalctl -t cozy-ly -b`.
- **Ly not showing on boot:** make sure `ly@tty1.service` is enabled and `getty@tty1.service` is disabled/masked (`systemctl status ly@tty1`).
- **Restore previous config:** run `./uninstall.sh` (restores the latest backups), or copy back a `/etc/ly/*.bak-*` file.

## Uninstall

```sh
./uninstall.sh                 # restore backed-up /etc/ly files
./uninstall.sh --restore-getty # also restore getty@tty1
```

## Credits

- [Ly](https://github.com/fairyglade/ly) display manager
- [Catppuccin](https://catppuccin.com/) Mocha palette
- Built as part of [Cozy](https://github.com/abr60/cozy)

## License

MIT
