# Serve static files with Node.js

[简体中文](README.zh-CN.md)

## Web directory for this project

`start.sh` runs the local FileServer source, serving the adjacent `apps/` directory on port `9000` by default. Run the script from any working directory.

```text
apps/
└── tetris-web/       # Tetris web release
    ├── index.html
    ├── main.dart.js
    ├── icons/
    │   ├── icon.webp  # Preferred game card icon
    │   └── icon.png   # Original PNG
    ├── assets/
    └── canvaskit/
```

Run `./start.sh` here to start the server. Use `./start.sh --no-openbrowser` to suppress automatic browser launch.

On Windows run `npm install --omit=dev` here to install local dependencies, then `start.bat` or `start.bat --no-openbrowser`. Both platforms use `apps/` as the library root.

The game URL is `http://<server-lan-ip>:9000/tetris-web/`. To publish the current game, follow the [publish-game skill](../Skills/publish-game/SKILL.md) for metadata, build, icon installation and archiving.

## Expandable game library

`start.sh` enables `--portal` to show a TV-style library at the root. One scrollable grid lists games by most recent successful publication. Layout adapts to the visible count. A single game gets a banner with cover, summary and actions. Two or three games use large cards. With four or more, the newest result shows its summary and actions first and the rest use compact cards. On wide screens with exactly four games, a full-width banner sits above three cards. Portrait viewports rotate the whole home screen to keep a landscape layout. Search and 2D/3D filters span all games. Use a keyboard or a browser-recognized standard gamepad. Direct game access works without JavaScript.

Move the highlight between cards with arrow keys, the D-pad or left stick. Press **Enter**, **Space** or gamepad **A** to open the actions, starting on Play. Move left or right between Play, Remake and Delete, then confirm. Unavailable actions are skipped. Press **Esc** or gamepad **B** to return to the card highlight. Back cancels an open deletion prompt first.

In browsers supporting page fullscreen, use the top-right fullscreen button or **F**. Play opens the game in an iframe on the same page. Toggle fullscreen with **F** or the **⋮** menu on the right. **Esc** exits fullscreen. In text fields F types normally.

Choose Return to library from **⋮** or use browser Back to close the game while preserving fullscreen, search and card position. Reopening reloads the game. Direct URLs, new tabs, GameClient and browsers without fullscreen support use standalone pages.

Publish the build to `apps/<game>/` and refresh the home page. Each request discovers real subdirectories containing `index.html` and skips hidden, staging, symlink and nongame directories. Titles and descriptions come from game HTML. Genre comes from `.build-deployment.json` moved into the release during archiving. Games without a genre appear under All games.

Sort by the UTC timestamp in `.build-deployment.json` under `publishedAt`. New games use the archive time from step 4. Fall back to the record's modification time when its timestamp is invalid or to `index.html` modification time if no record exists. Break ties by directory name.

On load or refresh, the newest release pops from the center of the first grid position on first appearance. Existing cards contract as the new card, cover and text grow from a dot in about 423 ms. The card tilts and rebounds, the cover bounces and the border glows briefly. A lone game expands from the banner center over 580 ms. The full animation takes about 940 ms. Keyboard, controller or touch input ends it immediately. Reduced motion uses a fade only.

Browsers and clients store game IDs and publication times per site in `localStorage` under `portal.seenReleases`, falling back to directory names for missing IDs. On first visit or after several releases, animate only the newest and mark the others seen. Republishing triggers another animation. Filtering, deleting and returning from a game do not. Clearing site data resets history. Without storage cards appear immediately.

After 250 ms of card focus, loop the main theme at 35% volume. Crossfade tracks over 600 ms. Playback continues within the card and on the toolbar. Entering a game or backgrounding the page pauses it. The speaker toggle at top right remembers mute preference. If autoplay is restricted, click the toggle or press an arrow key. Gamepad input alone may not authorize initial playback.

For new games edit `project/plans/manifest.json` and set `"mainBgm": "music/theme.mp3"`. Publishing copies it into `.build-deployment.json`. Existing games can add the field directly to their release record. Paths are relative to `apps/<game>/assets/packages/game_asset/assets/shared/audio/`. Use MP3, WAV or OGG. Start each segment with a letter, digit, underscore or hyphen. Later characters may also include spaces and periods. Missing settings or files, symlinks and decoding failures result in silence.

In `apps/<game>/icons/` the library tries `icon.webp`, `icon.png`, `icon.svg` and `icon.jpg` in order, e.g. `/tetris-web/icons/icon.webp`. The publication skill installs transparent 512×512 WebP and PNG icons after building and preserves Flutter's `Icon-*.png`. Include card icons when replacing web builds manually.

`icons/site/` contains site branding, the favicon and the default game icon `/icons/site/icon.webp`.

CSS, JavaScript and local title fonts live in `public/portal/` and are served under `/_portal/`. Download the icon bundle at `/_portal/icons.zip`. The Noto Sans SC Black title font ships under the SIL OFL with its license at `/_portal/OFL.txt`.

Game URLs stay unchanged. Reserve `/icons/` and `/_portal/` for home page assets. When running the generic `server` directly, explicitly pass `--portal` to enable the library.

In `GameHub/` run `node --test src/*.test.js` to check the library, home page and music playback.

## Installation

```bash
npm install yumu-static-server -g
```

## Usage

```bash
server  # Serve the current directory. Local source defaults to port 9000.

server -p[port] 3000  # Serve the current directory on port 3000

server -i[index] index.html  # Set the default directory index

server -c[charset] UTF-8  # Set default file encoding

server -cors  # Enable cross-origin access

server -h[https]  # Enable HTTPS

server --openindex  # Open the default page

server --no-openbrowser  # Disable automatic browser launch
```

## Core features

1. Start a static file server
2. Configure the port
3. Set character encoding
4. Select the default file in a directory
5. Configure cross-origin access
6. Enable HTTPS

## TODO

- [x] Compile templates with Handlebars
- [x] Support cross-origin access
- [x] Support HTTPS
