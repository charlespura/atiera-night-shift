# ATIÉRA: Night Shift

A first-person horror-mystery game set in the ATIÉRA Hotel. You are the night auditor. Room D106 is out of order, nobody has checked in there for weeks, and at 12:13 AM it calls the front desk.

![Title screen](docs/screenshots/title.jpg)

| | |
| --- | --- |
| ![Hallway](docs/screenshots/hallway.jpg) | ![CCTV with people counting](docs/screenshots/cctv.jpg) |
| ![ATIÉRA system](docs/screenshots/system.jpg) | ![Blackout](docs/screenshots/blackout.jpg) |

It grew out of two of my other projects:

- **[ATIERA Hotel & Restaurant](https://github.com/charlespura/Atiera-Hotel-And-Restaurant):** the front desk system in the game is modelled on its Room status page. Its demo data really does list D106 as "Out of order, aircon leak, waiting for parts".
- **[CCTV Monitoring](https://github.com/charlespura/CCtvmonitoring):** the security room counts people and draws ENTER and EXIT zones the same way.

## Play it

**Windows:** run `ATIERA_Night_Shift_Setup.exe`. If Windows says the publisher is unknown, click **More info**, then **Run anyway**.

**Mac:** unzip `ATIERA_Night_Shift_Mac.zip`, drag the app into Applications, and open it. If macOS blocks it, go to **System Settings > Privacy & Security** and click **Open Anyway**.

Players don't need Godot. The warnings appear because the game isn't signed with a paid developer certificate.

### Run it from the source

1. Download **Godot 4.8** (standard version, free) from [godotengine.org](https://godotengine.org/download).
2. Clone this repository.
3. Open Godot, choose **Import**, and pick `project.godot`. The first import takes a minute or so.
4. Press **F5** on Windows or **Cmd + B** on Mac.

If it runs slowly, set Graphics to Low in Settings. High turns on real-time global illumination and needs a stronger GPU.

| Key | Action |
| --- | --- |
| W A S D | Walk |
| Shift | Run |
| Mouse | Look |
| E | Use (hold it for the breaker) |
| F | Flashlight |
| 1 2 3 4 | Switch CCTV camera |
| Esc | Leave the monitor, or pause |

The game is in **English and Filipino**. Switch on the title screen or in Settings.

## Where things are

| Path | What it is |
| --- | --- |
| `scripts/night.gd` | The story, scene by scene. Start here to change or add events. |
| `scripts/kuwento.gd` | Names, notes, and the room list |
| `lang/en.po` | English text. The Filipino lines are in the code. |
| `scripts/player.gd` | Movement, looking, flashlight |
| `scripts/babae.gd` | The guest in D106 and how she follows you |
| `scripts/cctv_system.gd`, `cctv_osd.gd` | Cameras and people counting |
| `scripts/pms.gd` | The front desk system |
| `scenes/hotel.tscn` | The hotel. Open it in the editor to move things around. |
| `tools/` | Scripts that generated the hotel, textures, models, and sounds |
| `tests/playthrough.gd` | A robot that plays the whole night |
| `site/` | The landing page |

`tools/build_hotel.gd` overwrites `scenes/hotel.tscn`. Once you edit the hotel by hand in Godot, don't run it again.

## Landing page

`site/` is the landing page: React, TypeScript, and Vite, in English and Filipino. Its photos, camera feeds, and trailer are captured from the game with `tools/capture.gd`.

```bash
cd site
npm install
npm run dev
```

All of its text is in `site/src/content.ts`. To publish a new version of the game, run **Release** in the Actions tab, then update the version in `site/src/lib/release.ts`.

## Test it

```bash
godot --headless --fixed-fps 60 --path . res://tests/playthrough.tscn -- --lang=en
```

The robot walks, looks, presses E, and clicks through the full story, including getting caught once. It fails if a door, item, or line of dialogue can't be reached, or if any text is missing its English version. Use `--lang=fil` to check Filipino.

## Build the installers

`packaging/build.sh` makes the Windows installer and the Mac app in `build/`. It needs Godot 4.8 with its export templates, and NSIS.

## Credits

Third-party models and fonts are listed in [CREDITS.md](CREDITS.md). Everything else (hotel, textures, sounds, characters, code) was made for this project with Claude.
