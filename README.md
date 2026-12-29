<p align="center"><img src="images/256.png" width="112" alt="KVision logo"></p>

<h1 align="center">KVision (Station)</h1>

<p align="center">
  Live view and recordings for Hikvision recorders and RTSP cameras on Linux,<br>
  including recorders with <b>Stream Encryption</b> switched on.
</p>

<p align="center">
  <a href="https://github.com/cloudit24/KVision/releases/tag/v3.3.3-station.2"><img src="https://img.shields.io/badge/release-3.3.3--station.2-00c8b4.svg" alt="Release 3.3.3-station.2"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0-blue.svg" alt="License: GPL-3.0"></a>
  <img src="https://img.shields.io/badge/platform-Linux%20x86__64-555.svg" alt="Platform: Linux x86_64">
</p>

<p align="center">
  <a href="#install">Install</a> ·
  <a href="#encrypted-recorders">Encrypted recorders</a> ·
  <a href="#nocapos">NoCapOS</a> ·
  <a href="#camera-station">Camera station</a> ·
  <a href="#documentation">Documentation</a> ·
  <a href="#credits">Credits</a>
</p>

<p align="center"><a href="images/screenshot_main_grid.png"><img src="images/screenshot_main_grid.png" width="820" alt="KVision live view with a 3x3 camera grid"></a></p>

> [!IMPORTANT]
> **Important Disclaimer & User Information**
> * **Original author:** KVision is a fork and modification of the original [cctv-viewer](https://github.com/iEvgeny/cctv-viewer) created by **Evgeny S. Maksimov** ([@iEvgeny](https://github.com/iEvgeny)).
> * **KVision author:** [**Arkanista**](https://github.com/Arkanista) created [KVision VMS](https://github.com/Arkanista/KVision) from it. This edition is a fork of KVision.

## About

KVision (Station) is a maintained edition of [KVision VMS](https://github.com/Arkanista/KVision) by Arkanista. It began with one gap: when **Stream Encryption** is on, a Hikvision recorder sends scrambled video to ordinary RTSP players. This edition accepts the recorder's stream key and shows the picture. It also turns a Linux PC into a dedicated camera screen with one command.

It includes everything in KVision 3.3.3 and installs over an existing KVision, keeping its settings.

## What this edition adds

| | |
|---|---|
| **Encrypted recorders** | Decrypts live view, playback, clip downloads and thumbnails with the recorder's stream key. The key support is now shared with KVision; this edition maintains and packages it. |
| **Dark and light theme** | A redesigned live view bar, settings window and Recorders page, with a theme switch in the settings. |
| **Smooth scrolling in recordings** | Every camera shows the picture while you drag the timeline, and the timeline glides. |
| **One-command install** | Finds the right package for the system. Works on Debian, Ubuntu, their derivatives and NoCapOS. |
| **Camera station setup** | Optional: graphics driver, automatic login and KVision full screen at login. |
| **NoCapOS support** | Runs on NoCapOS, both installed from its ISO and on top of Debian or Ubuntu. |
| **GPU decoding by default** | VA-API or CUDA with a CPU fallback, and a settings page that shows what is in use. |
| **Stream choice** | Main or sub stream for every camera at once, or per camera. |
| **Remote control** | Password-protected web page for changing layouts and streams from another device on the network. |
| **Update button** | Installs new releases of this edition from inside the app. |

From KVision itself: synchronized multi-camera playback, motion markers on the timeline, PTZ control, MP4 export, multi-monitor windows, layout groups and 23 interface languages. See the [feature reference](docs/FEATURES.md).

## Install

Run this as your normal user, not as root:

```bash
curl -fsSL https://github.com/cloudit24/KVision/releases/download/v3.3.3-station.2/install.sh | sh
```

The installer asks whether to set the PC up as a [camera station](#camera-station). To answer in advance, end the command with `| sh -s -- --station` or `| sh -s -- --no-station`.

| System (64-bit Intel/AMD) | Installed as | Update with |
|---|---|---|
| Debian 12, 13 | `.deb` | Update button |
| Ubuntu 22.04, 24.04, 26.04, 26.10 | `.deb` | Update button |
| Derivatives of these, such as Linux Mint | `.deb` | Update button |
| NoCapOS on top of Debian or Ubuntu | `.deb` | Update button |
| NoCapOS from its ISO | Flatpak | The newer release's install command |

The [release page](https://github.com/cloudit24/KVision/releases/tag/v3.3.3-station.2) also has automatically built Windows and Arch Linux files. They are not covered by this edition's testing, and the installer, camera station setup and in-app updates do not apply to them.

The installer is [`tools/install_deb.sh`](tools/install_deb.sh), if you want to read it first.

## Encrypted recorders

On the recorder, Stream Encryption is under *Configuration → Network → Advanced Settings → Platform Access → Hik-Connect*.

1. In KVision's side menu, choose **Add Hikvision Recorder**, or select one under **Connected Recorders**.
2. Enter the recorder's verification code in **Stream key**, exactly as set on the recorder. It is case-sensitive.
3. Save. Live view and playback for that recorder are now decrypted.

> [!NOTE]
> Encrypted cameras are decoded on the CPU by Hikvision's library, so large grids need more processing power. Using the sub stream helps. Recorders without a key keep GPU decoding.

## NoCapOS

[**NoCapOS**](https://shatheitguy.github.io/nocapos/) is a Linux operating system built on Debian 13, with its own desktop and a web desktop that opens in any browser on the network. It is created and developed by **Sharqan Ahamed (Sha The IT Guy)**, [@shatheitguy](https://github.com/shatheitguy), and released under the MIT license: [shatheitguy/nocapos](https://github.com/shatheitguy/nocapos).

KVision (Station) supports it with the same install command:

- **Both kinds of install.** NoCapOS from its ISO is a read-only system without `apt`, so KVision is installed there as a Flatpak, which stays through restarts and system updates. The first install downloads several hundred MB from Flathub.
- **Starts at login.** NoCapOS 0.15.0 does not start login apps ([reported to the project](https://github.com/shatheitguy/nocapos/issues/4)). KVision's installer includes a workaround.
- **Screen stays on.** KVision asks the NoCap desktop not to lock while cameras are open, and asks again if the desktop restarts.
- **Automatic login** through NoCapOS's own sign-in service, when set up as a camera station.

On an ISO install, choose start at login in the installer rather than in KVision's settings. To use [remote control](#remote-control) there, open its port with the install command ending in `| sh -s -- --open-port 8787`.

> [!NOTE]
> This was tested in containers built from NoCapOS's own packages and session files, not yet on an installed NoCapOS PC. The Raspberry Pi version of NoCapOS is not supported. KVision and NoCapOS are independent projects.

## Camera station

Answer yes in the installer, or use `--station`, for a PC that only shows cameras. It:

- installs the video decoding driver for Intel, AMD or NVIDIA graphics (on Debian with NVIDIA, it prints the steps instead; the NoCapOS Flatpak brings its own drivers);
- turns on automatic login for your user, after backing up the login settings (GDM, LightDM, SDDM, or NoCapOS's greetd);
- opens KVision full screen at login.

While KVision is open, it also prevents sleep and screen blanking. Both can be switched off in *Settings → Camera station*.

> [!WARNING]
> With automatic login, anyone at the PC can use your desktop without a password.

## Everyday settings

| Setting | Where | Choices |
|---|---|---|
| Graphics card | *Settings → General* | **Automatic** or **CPU only**, with driver status |
| Camera stream | *Settings → General* | **Automatic**, **All main stream**, **All sub stream**; right-click a camera to change one |
| Video fit | *Settings → User Interface* | **Fill** (default, crops edges), **Fit** (black bars), **Stretch** (distorts); also per camera or viewport |

### Remote control

*Settings → General → Remote control* serves a small web page for changing the layout, stream and full screen, checking for updates and restarting KVision. Choose a username, a password of at least 8 characters and a port, then **Turn on**. KVision opens the port in `ufw` or `firewalld` for private networks only.

It is off by default. The password is stored as a hash and never sent as plain text, and five wrong attempts block a device for a minute. The page uses unencrypted HTTP, so keep it on a trusted network or a VPN and never forward its port to the internet.

## Project status

| Area | Status |
|---|---|
| Decryption: live view, playback, downloads | Confirmed on a real encrypted Hikvision recorder (`.deb` version) |
| Smooth scrolling in recordings | Tested with a stand-in recorder; not yet on a real one |
| Sound from encrypted cameras | Not confirmed |
| Installer | Tested on all six supported Debian and Ubuntu versions |
| NoCapOS | Tested in containers; not yet on an installed PC |
| Decryption in the Flatpak version | Library loads and accepts a key; not yet confirmed on a real recorder |
| GPU decoding on Linux | Not yet confirmed on real graphics hardware |
| Translations | This edition's own settings are in English in most languages |

Releases are currently marked as pre-releases.

## Documentation

| Guide | Contents |
|---|---|
| [User manual](INSTRUCTIONS.md) | Daily use; also in [Polish](INSTRUKCJA.md) and other languages (`INSTRUCTIONS_*.md`) |
| [Feature reference](docs/FEATURES.md) | Every feature in detail |
| [Network and troubleshooting](docs/TROUBLESHOOTING.md) | Remote recorders, ports, black screens, scaling, FFmpeg options |
| [Building from source](docs/BUILDING.md) | Linux; [Windows](BUILD_WINDOWS.md) is separate |
| [Changelog](CHANGELOG.md) | Changes in every release |

<details>
<summary><b>More screenshots</b></summary>
<br>

| Light theme: live view | Light theme: recorders |
|:---:|:---:|
| <a href="images/screenshot_main_grid_light.png"><img src="images/screenshot_main_grid_light.png" width="400" alt="Live view in the light theme"></a> | <a href="images/screenshot_recorders_light.png"><img src="images/screenshot_recorders_light.png" width="400" alt="Recorders page in the light theme"></a> |
| **Synchronized playback** | **Recorder cameras** |
| <a href="images/screenshot_archive_playback.png"><img src="images/screenshot_archive_playback.png" width="400" alt="Synchronized archive playback and timeline"></a> | <a href="images/screenshot_nvr_cameras.png"><img src="images/screenshot_nvr_cameras.png" width="400" alt="Recorder camera list with thumbnails"></a> |
| **Recorder settings** | **Layout groups** |
| <a href="images/screenshot_nvr_settings.png"><img src="images/screenshot_nvr_settings.png" width="400" alt="Editing a recorder, with the stream key field"></a> | <a href="images/screenshot_layout_groups.png"><img src="images/screenshot_layout_groups.png" width="400" alt="Layout groups and top bar order"></a> |
| **Presets** | **Downloading recordings** |
| <a href="images/screenshot_presets.png"><img src="images/screenshot_presets.png" width="400" alt="Layout presets"></a> | <a href="images/screenshot_download_recordings.png"><img src="images/screenshot_download_recordings.png" width="400" alt="Downloading recordings as MP4"></a> |
| **Application settings** | **Interface settings** |
| <a href="images/screenshot_app_settings.png"><img src="images/screenshot_app_settings.png" width="400" alt="Application settings"></a> | <a href="images/screenshot_ui_settings.png"><img src="images/screenshot_ui_settings.png" width="400" alt="User interface settings"></a> |

Screenshots show the built-in demo mode (`kvision --demo`) of this edition.

</details>

## Credits

| Project | Author | Role |
|---|---|---|
| [cctv-viewer](https://github.com/iEvgeny/cctv-viewer) | Evgeny S. Maksimov ([@iEvgeny](https://github.com/iEvgeny)) | Author of the original application |
| [KVision VMS](https://github.com/Arkanista/KVision) | [Arkanista](https://github.com/Arkanista) | Author of KVision: Hikvision integration, playback and most features |
| **KVision (Station)** | [cloudit24](https://github.com/cloudit24) | This edition |
| [NoCapOS](https://github.com/shatheitguy/nocapos) | Sharqan Ahamed ([@shatheitguy](https://github.com/shatheitguy)) | Supported operating system |

KVision and this edition were developed with the help of AI assistants (Gemini and Claude).

Please do not send questions about this edition to the original authors.

## License

KVision (Station) is free software under the [GNU General Public License v3.0](LICENSE), provided as is and without warranty. Do not run it as root.

The bundled Hikvision SDK libraries belong to Hikvision. This project is not affiliated with or endorsed by Hikvision; the name is a trademark of its owner.
