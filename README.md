<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/brand/rideback-wordmark-dark.svg">
    <img src="docs/brand/rideback-wordmark-light.svg" alt="RideBack" width="320">
  </picture>
</p>

<p align="center"><strong>Make waves with watts, not payments</strong></p>

<p align="center">Open-source · Free · Local-first · Indoor cycling</p>

<p align="center">
  <a href="https://github.com/Andrey202506/rideback/actions/workflows/ci.yml?query=branch%3Amain"><img src="https://github.com/Andrey202506/rideback/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/Andrey202506/rideback" alt="License: GPL-3.0"></a>
  <a href="docs/development.md#builds"><img src="https://img.shields.io/badge/platforms-macOS%20%7C%20Windows%20%7C%20Linux%20%7C%20Android-blue" alt="Platforms: macOS, Windows, Linux, Android"></a>
  <img src="https://img.shields.io/badge/Rust-000000?logo=rust" alt="Rust">
  <img src="https://img.shields.io/badge/Godot-4-478CBF?logo=godotengine&logoColor=white" alt="Godot 4">
</p>

## RideBack

**RideBack** is our fork of [ORQWA](https://github.com/ORQWA/ORQWA), the free, open-source,
local-first indoor cycling app. It rides GPX routes and videos on a smart trainer, through a 3D
world or along the video, alone or with friends — and carries our own additions:

- **Wind.** Each route can show the wind forecast; a round wind rose sits on the ride screen;
  headwind reaches the ride's drag and the trainer's slope simulation.
- **A reworked ride HUD.** A zoomable map («−» / «+», from ±10 m up to the whole route), an
  elevation profile tied to the map's scale, smaller map and profile panels, and the wind dial
  on the right.
- **Refreshed menus and settings**, including the reworked Analysis tab and settings sheets.
- **Video rides from the route page:** «Add video…» next to the edit pencil turns a recorded
  ride into a video course.
- Smaller fixes and refinements along the way.

### Releases and version numbers

RideBack builds are published on the [Releases page](https://github.com/Andrey202506/rideback/releases).
Each release has its own tag `v<version>`, and every asset carries the version in its name:
`RideBack-<version>-<platform>` (for example `RideBack-0.8.0-windows-x86_64.msi`). The app's
updater looks for the latest RideBack release in this repository and expects those names.

The version lives in `core/Cargo.toml` (`[workspace.package]`) and `app/export_presets.cfg`;
`scripts/release/version.py` checks that they agree with the tag. RideBack's numbering starts
at **0.8.0** — just above the upstream 0.7.2 it forked from, so that the Windows installer
replaces an installed ORQWA in place — and grows with every change:

- **0.8.0 → 0.8.1 → 0.8.2 …** — fixes and small changes;
- **0.8.x → 0.9.0** — larger features or changes to how the app behaves.

No release reuses a version number. To prepare one, set the version (for example
`python scripts/release/version.py --set 0.8.1`, then update `core/Cargo.lock` and
`core/fuzz/Cargo.lock` as `make release-version` does), commit and push to `main`, then tag
`v0.8.1` and push the tag. CI builds every platform and publishes the release when all jobs
are green.

Tagged Android builds are signed with the release key when the `ANDROID_KEYSTORE` and
`ANDROID_KEYSTORE_PASSWORD` repository secrets are set; without them (as in this fork) the
tagged APK is signed with the same debug key as the branch builds, so it installs normally.

### Where your data lives

RideBack keeps its data where ORQWA did: `%APPDATA%\ORQWA` and `%LOCALAPPDATA%\ORQWA` on
Windows (the `orqwa` folders on Linux and Android). This is deliberate: profiles, courses,
rides, settings and built worlds stay where they are, and the installer keeps ORQWA's
UpgradeCode, so installing RideBack replaces an installed ORQWA in place without touching them.

### Licence and credits

RideBack is free software under the [GNU GPL v3](LICENSE), like ORQWA. It is a fork of
[ORQWA](https://github.com/ORQWA/ORQWA); the upstream copyright, the GPL-3.0 licence, the
upstream wiki and the credits in the app's About page stay. The app icon and the whale/crank
mark are ORQWA's artwork; the RideBack wordmark is ours. The About page names RideBack, says it
is based on ORQWA and links to this repository as the source.

---

The rest of this README is the upstream ORQWA README, kept as it was. Links there to releases,
downloads and the wiki point to the upstream project; RideBack's builds are on
[our Releases page](https://github.com/Andrey202506/rideback/releases) and the upstream wiki's
guides apply to RideBack as well.

## ORQWA (upstream)

ORQWA is a free, open-source indoor cycling app. Import a GPX route or a ride video and ride it
on your smart trainer, through a 3D world or along the video, alone or with friends.

<table align="center">
  <tr>
    <td width="50%" align="center">
      <a href="docs/images/showcase/fuji-lake-spring.jpg"><img src="docs/images/showcase/fuji-lake-spring.jpg" alt="Climbing a forest road among cherry blossoms below Mount Fuji in spring in ORQWA's 3D world" width="400"></a><br>
      <sub>A GPX route below Mount Fuji</sub>
    </td>
    <td width="50%" align="center">
      <a href="docs/images/showcase/alpenbrevet-furka-group-climb.jpg"><img src="docs/images/showcase/alpenbrevet-furka-group-climb.jpg" alt="Climbing the Furka with friends in ORQWA's 3D world" width="400"></a><br>
      <sub>A group ride with friends</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <a href="docs/images/readme/video-course.jpg"><img src="docs/images/readme/video-course.jpg" alt="Riding a video course in ORQWA" width="400"></a><br>
      <sub>A ride video, played at your speed</sub>
    </td>
    <td width="50%" align="center">
      <a href="docs/images/readme/overlay-vlc.jpg"><img src="docs/images/readme/overlay-vlc.jpg" alt="ORQWA's ride figures in a compact overlay window on top of VLC" width="400"></a><br>
      <sub>Your ride figures over another window</sub>
    </td>
  </tr>
</table>

<sub>Video: <a href="https://cycling.vangestel.online">“Le petit Menglonnais”</a> by Fred Van
Gestel, <a href="https://creativecommons.org/licenses/by-nc-sa/4.0/">CC BY-NC-SA 4.0</a>.</sub>

[More screenshots](docs/screenshots.md).

> [!WARNING]
> **Written by AI, ridden at your own risk.** Every line of ORQWA is written by AI. It comes
> with no warranty of any kind, and we accept no liability for injury to you or for damage to
> your trainer, bike or any other gear (sections 15 and 16 of the [GPL-3.0](LICENSE)).

## Features

- **[3D routes](https://github.com/ORQWA/ORQWA/wiki/Courses#import-a-course):** Import a GPX route
  and ride through scenery based on real terrain and OpenStreetMap.
- **[Authored worlds](https://orqwa.github.io/download/#sample-world):** Ride hand-built worlds, fully offline.
- **[Video rides](https://github.com/ORQWA/ORQWA/wiki/Video-courses):** Ride along with a video
  that plays at your speed.
- **[Continue another day](https://github.com/ORQWA/ORQWA/wiki/Courses#continue-another-day):**
  Save your place in a solo 3D or video course and continue with a fresh activity next time.
- **[Group rides](https://github.com/ORQWA/ORQWA/wiki/Group-rides):** Ride in a group of up to
  eight people, with voice chat, and choose the next ride together in the same lobby.
- **[Workouts](https://github.com/ORQWA/ORQWA/wiki/Workouts):** Import or create workouts,
  train to power or heart-rate targets, and take FTP tests.
- **[Trainers and sensors](https://github.com/ORQWA/ORQWA/wiki/Devices-and-riding#devices):**
  Connect supported Bluetooth trainers, power meters, cadence sensors and heart-rate straps.
- **[Virtual gears](https://github.com/ORQWA/ORQWA/wiki/Devices-and-riding#virtual-gears):**
  Shift with a keyboard, compatible shifter or your phone.
- **[Ghosts and pacers](https://github.com/ORQWA/ORQWA/wiki/Ghosts-and-pacers):** Ride against
  a previous activity or follow a pacer.
- **[Ride history](https://github.com/ORQWA/ORQWA/wiki/Ride-history):** Review your rides and
  records, and [upload activities to Strava, intervals.icu or Wahoo](https://github.com/ORQWA/ORQWA/wiki/Uploading-rides).
  For Garmin Connect, save the ride as a FIT file and import it on Garmin's website.
- **[Overlay](https://github.com/ORQWA/ORQWA/wiki/Overlay):** See your ride figures over
  other windows on macOS, Windows and Linux (X11), or in picture-in-picture on Android.
- **[Offline riding](https://github.com/ORQWA/ORQWA/wiki/Getting-started#when-orqwa-needs-the-internet):**
  Ride prepared courses without an internet connection.

## Download

Download ORQWA from the [Releases page](https://github.com/ORQWA/ORQWA/releases) for
macOS (Apple silicon), Windows, Linux or Android tablets.

For the latest development build, download an artifact from the
[CI runs on `main`](https://github.com/ORQWA/ORQWA/actions/workflows/ci.yml?query=branch%3Amain)
while signed in to GitHub. See [build details](docs/development.md#builds) for help choosing a file.

## Getting started

Follow the [getting-started guide](https://github.com/ORQWA/ORQWA/wiki/Getting-started) to set
up ORQWA and start riding. The [usage wiki](https://github.com/ORQWA/ORQWA/wiki) has guides
for devices, courses, workouts and more.

## Support ORQWA

ORQWA is free and built in spare time. If you enjoy it, you can support it here:

<!-- <a href="https://github.com/sponsors/ORQWA"><img src="docs/images/sponsor-button.svg" alt="Sponsor on GitHub" height="40"></a> -->
<a href="https://buymeacoffee.com/boss.m8"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy me a coffee" height="40"></a>

## Contributing

Everything runs in a dev container: setup, checks and builds are in
[docs/development.md](docs/development.md). Conventions: [CLAUDE.md](CLAUDE.md); architecture
decisions: [docs/adr/](docs/adr/); third-party assets: [docs/CREDITS.md](docs/CREDITS.md).
Contributions need the [Contributor License Agreement](CLA.md); see
[CONTRIBUTING.md](CONTRIBUTING.md).

## License

[GPL-3.0](LICENSE). The app's settings show, under About, the licence of everything built into it:
the Godot engine, FFmpeg, every Rust crate, and others' models and data. The video-course
screenshot shows a frame of a CC BY-NC-SA 4.0 video and is under that licence (see
[docs/CREDITS.md](docs/CREDITS.md)).

## Trademarks

ORQWA is an independent project. It is not affiliated with or endorsed by Zwift, Strava,
intervals.icu, Garmin, Tacx, Wahoo, Shimano, Elite, TrainerRoad, Nextcloud or any other company
or product named in this repository or the usage wiki. All names and trademarks belong to their
owners.
