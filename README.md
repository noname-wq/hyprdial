# hyprdial

**Your apps and actions, one flick from the pointer.**

A two-level radial menu for [Hyprland](https://hyprland.org), built with [Quickshell](https://quickshell.org). Open it from a spare mouse button or any key.

![hyprdial open on the System category with Lock selected](docs/screenshot.png)

## What it does

- **Hold, flick, release.** Hold the button, move towards a category, continue to an action and let go. Only the direction matters, so there is no small target to hit.
- **Or click.** A short press leaves the menu open for ordinary clicks.
- **Opens where you are.** The menu appears around the pointer on any monitor and shifts inwards near screen edges.
- **Runs anything.** Every action is a shell command in one JSON file, reloaded when you save it.
- **Uses the button Linux cannot see.** On a Logitech LIFT B, the small button below the wheel changes pointer speed inside the mouse. hyprdial can take it over through HID++, without Solaar or logiops (experimental).

Escape, a right click, or a click in the centre or outside the menu closes it.

## Install

Needs Hyprland, Quickshell, Python 3 and the Material Symbols font. On Arch Linux:

```sh
sudo pacman -S --needed quickshell python ttf-material-symbols-variable
```

```sh
git clone https://github.com/noname-wq/hyprdial
cd hyprdial
./install.sh
hyprdial toggle
```

The installer writes only to your home directory and enables a systemd user service. If your session does not reach `graphical-session.target`, start `hyprdial run` from your Hyprland config instead.

To remove it, run `./install.sh --uninstall`.

## Mouse button

### Any mouse or key

Bind a press and a release in Hyprland, here for the "forward" side button:

```lua
hl.bind("mouse:276", hl.dsp.exec_cmd("hyprdial press"))
hl.bind("mouse:276", hl.dsp.exec_cmd("hyprdial release"), { release = true })
```

With the classic config syntax:

```ini
bind  = , mouse:276, exec, hyprdial press
bindr = , mouse:276, exec, hyprdial release
```

Set `"button": "off"` in the config if you do not use the Logitech support below.

### Logitech LIFT B over Bluetooth (experimental)

This part has not been confirmed on a real mouse yet. Reports are welcome.

The installer prints one `sudo` command that adds a [udev rule](70-hyprdial.rules) giving the logged-in user access to this mouse. After that, `"button": "auto"` picks the button below the wheel. While hyprdial is running, that button no longer changes pointer speed.

Other Logitech mice connected over Bluetooth may work too. Set `device` to the mouse's `VENDOR:PRODUCT` id, add a matching line to the udev rule, and choose a button from `hyprdial buttons VENDOR:PRODUCT`. USB receivers are not supported.

## Settings

`~/.config/hyprdial/config.json`; see [`config.example.json`](config.example.json).

| Key | Meaning |
|---|---|
| `button` | `auto`, a button id such as `0x00fd`, or `off` |
| `device` | Mouse id, `046D:B033` by default |
| `palette` | Path to a JSON file of Material colours, such as one made by matugen; followed live |
| `font` | Font for the label in the centre |
| `categories` | The inner ring. Each has a `name`, an `icon` and `items` |
| `items` | The outer ring. Each has a `name`, an `icon` and a `run` command |

Icons are names from [Material Symbols](https://fonts.google.com/icons). Three to six categories with up to six items each work best.

The palette file is a flat object with the keys `primary`, `onPrimary`, `surface`, `surfaceContainer`, `onSurface` and `outlineVariant`. Missing keys use the built-in colours.

## Security

The udev rule lets *any* program you run talk to that mouse directly, not only hyprdial. It covers one mouse model and no keyboards. hyprdial makes no network connections.

## Limitations

- Hyprland only.
- Developed on Hyprland 0.57 with a Lua config. Classic configs have a fallback that has not been tested yet.
- Settings are edited as a file; there is no settings window.

## Troubleshooting

```sh
journalctl --user -u hyprdial -e
```

## Licence

[MIT](LICENSE)
