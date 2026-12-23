# ATIÉRA: Night Shift

**Created and directed by [Charles Pura](https://github.com/charlespura).**

> [!WARNING]
> **Spoilers:** the code in this repository contains the whole story, including both endings. Play the game first.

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

**Android:** coming soon. The phone version works and is still being tested. It will need Android 10 or newer and a 64-bit phone. See [Phone version](#phone-version).

The game has three nights and two endings. Each night opens when you finish the one before it, and your progress is saved.

Players don't need Godot. The warnings appear because the game isn't signed with a paid developer certificate.

### Run it from the source

1. Download **Godot 4.8** (standard version, free) from [godotengine.org](https://godotengine.org/download).
2. Clone this repository.
3. Open Godot, choose **Import**, and pick `project.godot`. The first import takes a minute or so.
4. Press **F5** on Windows or **Cmd + B** on Mac.

If it runs slowly, set Graphics to Low in Settings. If it's too dark, raise Brightness there. High turns on real-time global illumination and needs a stronger GPU.

| Key | Action |
| --- | --- |
| W A S D | Walk |
| Shift | Run |
| C or Ctrl | Walk quietly |
| Mouse | Look |
| E | Use (some things need you to hold it) |
| F | Flashlight |
| 1 to 6 | Switch CCTV camera |
| Esc | Leave the monitor, or pause |

On a phone, the left thumb walks (push gently to walk quietly) and the right thumb looks around. There are buttons for use, run, quiet walk, and flashlight.

The game is in **English and Filipino**. Switch on the title screen or in Settings.

## Where things are

| Path | What it is |
| --- | --- |
| `scripts/night.gd` | The first night, scene by scene. Start here to change or add events. |
| `scripts/night2.gd`, `night3.gd` | The second and last nights. They build on `night.gd`. |
| `scripts/progress.gd` | Which nights are finished |
| `scripts/kuwento.gd` | Names, notes, and the room list |
| `lang/en.po` | English text. The Filipino lines are in the code. |
| `scripts/player.gd` | Movement, looking, flashlight |
| `scripts/touch.gd` | Touch controls for phones |
| `scripts/tao.gd` | How characters walk. Each character has its own script that builds on it. |
| `scripts/elevator.gd`, `salamin.gd` | The elevator and its mirror |
| `scripts/cctv_system.gd`, `cctv_osd.gd` | Cameras and people counting |
| `scripts/pms.gd` | The front desk system |
| `scenes/hotel.tscn` | The hotel. Open it in the editor to move things around. |
| `tools/` | Scripts that generated the hotel, textures, models, and sounds |
| `tests/playthrough.gd` | A robot that plays each night from start to finish |
| `site/` | The landing page |

`tools/build_hotel.gd` overwrites `scenes/hotel.tscn`. Once you edit the hotel by hand in Godot, don't run it again.

## Phone version

It is the same game and the same code. `Settings.mobile` turns on the touch controls, the bigger text, and the lighter graphics. To try the phone layout on a computer:

```bash
godot --path . --rendering-method mobile --resolution 1584x720 -- --mobile
```

- **Graphics:** Low, Medium, and High draw the 3D picture at up to 540, 720, and 960 lines. If the phone can't keep up, the game lowers that by itself. Text and buttons always stay sharp.
- **Build:** `packaging/build-mobile.sh` makes the Android APK and the Xcode project for iPhone. The **Mobile** workflow does the same on GitHub, opens the game in an Android emulator, and puts everything in a draft release named `phone-test`.
- **iPhone:** the **iPhone** workflow checks that the Xcode project builds on a Mac. To play it, unzip `ATIERA_Night_Shift_iPhone_Xcode.zip` on a Mac, open the `.xcodeproj` in Xcode 26 or newer, choose your own team under **Signing & Capabilities**, connect the iPhone, and press **Run**. With a free Apple account the app stops opening after 7 days until you run it again.
- **Signing key:** the APK is signed with `packaging/android-test.keystore`, a test key that anyone can see here. Make a private key before the real Android release and never put it in the repo.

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
godot --headless --fixed-fps 60 --path . res://tests/playthrough.tscn -- --night=1 --lang=en
```

The robot walks, looks, presses E, and clicks through the full story, including getting caught once. Use `--night=2` or `--night=3` for the later nights. The last night also takes `--ending=1` or `--ending=2`. It fails if a door, item, or line of dialogue can't be reached, or if any text is missing its English version. Use `--lang=fil` to check Filipino.

## Build the installers

`packaging/build.sh` makes the Windows installer and the Mac app in `build/`. It needs Godot 4.8 with its export templates, and NSIS.

## Credits

Game idea and direction: **Charles Pura**. The hotel, its name, and its front desk system come from his ATIERA Hotel & Restaurant project.

Third-party models and fonts are listed in [CREDITS.md](CREDITS.md). Everything else was made for this game.

## Copyright

© 2026 Charles Pura. All rights reserved. You can read the code and play the game, but you can't copy, reuse, or sell it without permission. See [LICENSE](LICENSE).
