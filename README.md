<div align="center">

# aKqir's .files
![GitHub repo size](https://img.shields.io/github/repo-size/aKqir24/.files?style=for-the-badge&logo=files&logoColor=white&label=%20&labelColor=%23b7b52a&color=gray)
![Devuan](https://img.shields.io/badge/Devuan-gray?style=for-the-badge&logo=devuan&labelColor=%232ab5b7)
![Debian](https://img.shields.io/badge/Debian-gray?style=for-the-badge&logo=debian&labelColor=%23b72a2a)<br>

</div>

Finally I am satisfied, the story of this rice is when I got tired of trying so many linux distros. I did enjoy ricing some of them like Arch, Artix, Ubuntu, & Linux Mint ( My First Distro ), but nowadays time is not in my hand and I have grown trying fix many errors I encounter with these distros. So to ease the pain from this torture, I went searching for the most stable linux distro I could find, and it is debian, where I can finally say I am home:D

## Preview
<img width="1152" height="864" alt="gscreenshot_2026-09-13-203834" src="https://github.com/user-attachments/assets/1b4932e2-24b0-411d-a855-f62f9165a24d" />

## Structure

```
.files/
├── home/           # stow -t ~ home/          → user configs (.bashrc, .profile, .xprofile, etc.)
├── config/         # stow -t ~/.config config/ → app configs (oxwm, nvim, rofi, alacritty, etc.)
├── system/         # sudo install to /etc/     → system configs (network, udev, init.d)
├── scripts/        # user scripts              → helper scripts (manual or ~/bin)
├── vendor/         # git submodules            → matugen-themes (theme templates)
├── assets/         # fonts, icons              → ~/.local/share/{fonts,icons}
└── docs/           # specs, notes              → documentation
```

## Prerequisites

| Component | Package |
|-----------|---------|
| **WM** | oxwm |
| **Terminal** | alacritty |
| **Shell** | bash |
| **Fetch** | fastfetch |
| **Colors** | matugen |
| **Notifications** | dunst |
| **Launcher** | rofi |
| **Editor** | neovim |
| **IDE** | VSCodium |
| **Status bar** | bottom |
| **File manager** | pcmanfm |
| **Image viewer** | viewnior |

## Quick Install

```bash
# Clone and run the setup wizard
git clone https://github.com/aKqir24/.files.git ~/.files
cd ~/.files
./setup.sh
```

The wizard will:
1. Show the proposed structure (auto-detects Devuan/Debian + oxwm)
2. Confirm before applying
3. Stow `home/` → `~` and `config/` → `~/.config`
4. Optionally install system configs to `/etc` (network, udev, init.d)
5. Initialize git submodules (matugen-themes)

## Manual Steps (after wizard)

```bash
# Fonts
cp -r ~/.files/assets/.fonts/* ~/.local/share/fonts/ && fc-cache -f

# Icons
cp -r ~/.files/assets/.icons/* ~/.local/share/icons/

# Generate theme colors from wallpaper
matugen image ~/Pictures/wallpaper.jpg --config ~/.files/config/matugen/config.toml

# Reload WM
oxwm --reload
```

## Submodules

```bash
# Update matugen-themes
cd ~/.files
git submodule update --remote vendor/matugen-themes
```

## Matugen Themes

Templates in `vendor/matugen-themes/templates/` cover 80+ applications. See `config/matugen/config.toml` for configured outputs.

## License

MIT
