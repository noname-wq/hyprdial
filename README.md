# hyprdial

**Your apps and actions, one flick from the pointer.**

A two-level radial menu for [Hyprland](https://hyprland.org), built with [Quickshell](https://quickshell.org). Open it from a spare mouse button or any key.

![hyprdial open on the System category with Lock selected](docs/screenshot.png)

## What it does

- **Hold, flick, release.** Hold the button, move towards a category, continue to an action and let go. Only the direction matters, so there is no small target to hit.
- **Or click.** A short press leaves the menu open for ordinary clicks.
- **Opens where you are.** The menu appears around the pointer on any monitor and shifts inwards near screen edges.
- **Set up by clicking.** Pick a place on the dial, then an installed app. Any shell command works too.
- **Looks the way you like.** Size, colours, font, opacity and seven opening animations, or none.
- **Samurai style.** A sword guard in the centre, kanji for the categories, and a menu that opens with a katana cut or a spinning shuriken.
- **Uses the button Linux cannot see.** On a Logitech LIFT B, the small button below the wheel changes pointer speed inside the mouse. hyprdial can take it over through HID++, without Solaar or logiops.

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
hyprdial settings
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

### Logitech LIFT B over Bluetooth

The installer prints one `sudo` command that adds a [udev rule](70-hyprdial.rules) giving the logged-in user access to this mouse. After that, `"button": "auto"` picks the button below the wheel. While hyprdial is running, that button no longer changes pointer speed.

Other Logitech mice connected over Bluetooth may work too. Set `device` to the mouse's `VENDOR:PRODUCT` id, add a matching line to the udev rule, and choose a button from `hyprdial buttons VENDOR:PRODUCT`. USB receivers are not supported.

## Settings

Run `hyprdial settings`, or open hyprdial from your app launcher. Click a place on the dial, then the app to put there. Changes are saved at once. Colours, font, size and animation are under Appearance; the mouse button and language are under General.

![The settings window: the dial on the left, installed apps on the right](docs/settings.png)

![The Appearance tab](docs/appearance.png)

![The menu in samurai style with the shuriken animation](docs/samurai.png)

Everything is stored in `~/.config/hyprdial/config.json`, which you can also edit by hand; see [`config.example.json`](config.example.json).

| Key | Meaning |
|---|---|
| `button` | `auto`, a button id such as `0x00fd`, or `off` |
| `device` | Mouse id, `046D:B033` by default |
| `language` | Settings window language, `en` (default) or `uk` |
| `colors` | `dark`, `light`, or `theme` to use the `palette` file |
| `palette` | Path to a JSON file of Material colours, such as one made by matugen; followed live |
| `skin` | `plain` (default) or `samurai` |
| `accent` | Highlight colour as `#rrggbb`; empty for the default |
| `font` | Font for the menu and the settings window |
| `animation` | `none`, `fade`, `zoom` (default), `bounce`, `spin`, `slide`, `iai` (katana cut) or `shuriken` |
| `duration` | Animation length in milliseconds, 50 to 600; `iai` and `shuriken` take twice as long |
| `size` | Menu size, 0.7 to 1.6 |
| `opacity` | Menu opacity, 0.4 to 1 |
| `dim` | How much the screen darkens behind the menu, 0 to 0.7 |
| `categories` | The inner ring. Each has a `name`, an `icon` and `items`, and optionally a `kanji` for the samurai style |
| `items` | The outer ring. Each has a `name`, an `icon` and a `run` command, and optionally an `appIcon` from your icon theme |

Icons are names from [Material Symbols](https://fonts.google.com/icons). Three to six categories with up to six items each work best.

The samurai style uses Noto Serif CJK JP (`noto-fonts-cjk` on Arch Linux), or any other font with kanji.

The palette file is a flat object with the keys `primary`, `onPrimary`, `surface`, `surfaceContainer`, `onSurface` and `outlineVariant`. Missing keys use the built-in colours.

## Security

The udev rule lets *any* program you run talk to that mouse directly, not only hyprdial. It covers one mouse model and no keyboards. hyprdial makes no network connections.

## Limitations

- Hyprland only.
- Developed on Hyprland 0.57 with a Lua config. Classic configs have a fallback that has not been tested yet.

## Troubleshooting

```sh
journalctl --user -u hyprdial -e
```

## Licence

[MIT](LICENSE)
