# PlinkFX procedural game sound workbench

`ThirdParty/PlinkFX` synthesizes game effects from code recipes. It includes a JavaScript playback library, Chinese web workbench, Electron desktop app, CLI and MCP server. Version 0.3.0 includes 274 sounds in 21 categories covering UI clicks, pickups, jumps, footsteps, ambient loops and more. Built-in sounds use CC0 and code uses MIT. [Project guide in Chinese](https://github.com/raywang3543/PlinkFX/blob/f7c0878137a8812c10f28d831683351d4368c649/README.zh-CN.md) · [Local desktop setup](#startup)

## Features

- **Procedural synthesis.** Recipes use `layers` to define editable waveforms, frequencies, envelopes, filters and effects. JavaScript games can synthesize and play via Web Audio at runtime. Export standard assets for Flutter, Unity, Godot and other engines.
- **Preview and tune.** Web and desktop provide category search, waveforms, four fixed variants and random variants. Adjust pitch, length, brightness, reverb and bit depth, then export the current settings and variant as WAV or OGG Vorbis.
- **Batch export and quality checks.** The CLI exports single WAV files, the full library or audio sprites. Measure duration, LUFS, peak, true peak, spectral centroid and DC offset. Checks flag truncated tails, clipping and loudness deviations. [Workbench implementation](https://github.com/raywang3543/PlinkFX/blob/f7c0878137a8812c10f28d831683351d4368c649/gallery/main.ts) · [CLI implementation](https://github.com/raywang3543/PlinkFX/blob/f7c0878137a8812c10f28d831683351d4368c649/src/cli.ts)

## Startup

Build from source with **Node.js 24.x** and pnpm 10.30.1. The workbench uses `site/` and the CLI uses `dist/`. Each build removes its temporary tools. Use `pnpm run setup:runtime` after development. Run these commands from the SakuraGame root.

| Entry point | Command and access |
| --- | --- |
| Local web | Run `bash ThirdParty/PlinkFX/start-service.sh`. Default bind address is `127.0.0.1:7003`. Open `http://127.0.0.1:7003/`. The script accepts another port. MCP web links still default to 7003. |
| Electron desktop | Run `bash ThirdParty/PlinkFX/start-client.sh` or use `pnpm run client` in the tool root. Startup reuses the current pages or runs the gallery build and uses shared Electron. For a standalone macOS app run `pnpm run desktop:package`. The launcher accepts a quoted `plinkfx-workbench://editor/#sound=...` link. |
| Web development | In `ThirdParty/PlinkFX` run `pnpm install --frozen-lockfile` and `pnpm run gallery:dev`. The development server listens on `127.0.0.1:7004`. |
| CLI and MCP | In the tool directory run `pnpm install --frozen-lockfile` and `pnpm run build` to generate `dist/cli.js`. Run `node dist/cli.js --help` for commands. |

[Web launcher](https://github.com/raywang3543/PlinkFX/blob/cf8218f14643bfe703ddebc6a17b7a0ff58aa5e7/start-service.sh) · [Desktop launcher](https://github.com/raywang3543/PlinkFX/blob/fe84f993398938015d126024be693a5eab613680/start-client.sh) · [Build commands](https://github.com/raywang3543/PlinkFX/blob/fe84f993398938015d126024be693a5eab613680/package.json)

## Usage

1. In the Chinese workbench search or browse by category and click to listen. Choose a fixed or random variant, adjust pitch and length, inspect the waveform and listen again.
2. Click **Export WAV** or **Export OGG**. The workbench synthesizes at 48 kHz. For SakuraGame's GameAudio put the WAV in the working project's `GameAsset/assets/shared/audio/`, register it as a Flutter asset and play it with `SoundCue`. [GameAudio integration](../../Templates/project/packages/GameAudio/README.md)
3. For scripting, query the catalog, read recipes and render with the local CLI. The example assumes `pnpm run build` has completed.

```bash
cd ThirdParty/PlinkFX
node dist/cli.js list pickup
node dist/cli.js show coin
node dist/cli.js render coin --variant 0 -o ./coin.wav
node dist/cli.js measure ./coin.wav --json
```

## MCP integration and usage

### Connect an MCP client

In `ThirdParty/PlinkFX`, `pnpm --silent run mcp` prepares the CLI on demand. For a prebuilt CLI run `node dist/cli.js mcp` over stdio. Open the workbench only for editable links. CLI/MCP handles catalog access, recipes, rendering and measurement. For clients supporting `mcpServers`, replace the example path with the actual absolute path.

```json
{
  "mcpServers": {
    "plinkfx": {
      "command": "node",
      "args": ["/path/to/SakuraGame/ThirdParty/PlinkFX/dist/cli.js", "mcp"]
    }
  }
}
```

### Tools and parameters

| Tool | Key parameters | Behavior |
| --- | --- | --- |
| `list_sounds` | Optional `category`, `query` and `limit` (default 50). | Search by category and English name or description. Return ID, category, description, duration and loudness. |
| `show_sound` | Required `name` such as `coin` or a local JSON recipe path. | Return the recipe with layers and effects. |
| `render_sound` | Required `sound`. Optional `path`, `format` (wav, ogg, both), `rate` (default 48000), `variant` and `png`. | Return absolute paths and pre-encoding metrics. Use a .wav path for WAV or both, .ogg for OGG alone. Set `png` to true or a .png destination for a waveform and spectrum. |
| `measure_sound` | Either `sound` or `wav`. Optional `like`, `variant` and `rate`. | Measure loudness, peak, duration, spectral centroid and DC offset. WAV uses its file rate. With `like`, `ref` holds the reference measurements at 48 kHz, seed 0. |
| `level_sound` | Required `sound`. Optional `target` (default −16 LUFS) or `like`, and `path`. | Adjust gain across four takes with true peak headroom. Render the returned `sound`. Only an explicit .json destination writes a recipe. Supply the input path to update it in place. |
| `check_sound` | Either `sound` or `wav`. Optional `category`, `target` and `rate`. | Check clicks, DC offset, truncated tails, clipping and loudness. Recipes use all four fixed variants. Read `ok` and `issues`. |
| `check_sounds` | `sounds` array of IDs, recipes or JSON/WAV paths, or `all: true`. Same audit options as `check_sound`. | Return per-sound findings, `failed` and `warned` counts and an overall `ok`. |
| `export_sounds` | Optional `dir`, `only` (category array), `format`, `rate`, `variants`, `sprite`, `gap`. | Export the catalog or selected categories. Choose separate files with four variants or a single sprite with Howler and Phaser maps. Sprite gap defaults to 0.1 s (0–10 s). Omit `dir` for a new temporary folder. |
| `create_editor_link` | Required `sound`. Optional `title`, `knobs` and `variant` (0–9999). | Return local web `url` and desktop `desktopUrl`. The `#sound=` fragment encodes recipe, knobs and variant for automatic loading. |

`sound` accepts a catalog ID or recipe object containing `layers`. Rendering, leveling, measuring and checking also accept local .json recipe paths. For rendering and measuring, `variant` is a nonnegative integer seed. The four fixed takes are 0–3. MCP uses the workbench Vorbis encoder for OGG. `knobs` supports `pitch` (−12 to 12 semitones), `length` (0.5× to 2×), `tone` (−1 to 1), `space` (0 to 0.6) and `crush` (3 to 16 bits). Resolve relative outputs from the MCP server's working directory. [Tool definitions](../../ThirdParty/PlinkFX/src/mcp.ts) · [Links and knobs](https://github.com/raywang3543/PlinkFX/blob/f7c0878137a8812c10f28d831683351d4368c649/src/workbench-link.ts)

### Example call

After connecting, discover tools with `tools/list`. This call raises the coin by 5 semitones and shortens it to 0.75×. Open the returned web or desktop link to preview and export. For direct WAV output pass a catalog ID or modified recipe to `render_sound`. Knob settings apply to workbench links.

```json
{
  "jsonrpc": "2.0",
  "id": 2,
  "method": "tools/call",
  "params": {
    "name": "create_editor_link",
    "arguments": {
      "sound": "coin",
      "title": "Bright coin",
      "knobs": {"pitch": 5, "length": 0.75},
      "variant": 0
    }
  }
}
```

## Built-in sound catalog

The catalog contains 274 sounds in 21 categories. IDs come from the catalog's `id` field. Names and categories translate the Chinese workbench labels. Descriptions retain the original wording. [Sound catalog](https://github.com/raywang3543/PlinkFX/blob/f7c0878137a8812c10f28d831683351d4368c649/library/catalog.gen.json) · [Chinese workbench labels](https://github.com/raywang3543/PlinkFX/blob/f7c0878137a8812c10f28d831683351d4368c649/gallery/zh-cn.ts)

| ID | Name | Category | Description |
| --- | --- | --- | --- |
| `click` | Click | UI | Neutral button click |
| `clickSoft` | Soft click | UI | Rounded, quiet click for lists and tabs |
| `clickHard` | Hard click | UI | Firm mechanical click |
| `tap` | Tap | UI | Bubbly tap, good for mobile |
| `hover` | Hover | UI | Faint tick when the cursor enters a button |
| `toggleOn` | Switch on | UI | Switch on: two rising notes |
| `toggleOff` | Switch off | UI | Switch off: two falling notes |
| `confirm` | Confirm | UI | Bright major arpeggio, 'OK' |
| `cancel` | Cancel | UI | Soft descending 'back' |
| `error` | Error | UI | Two low buzzes, 'not allowed' |
| `deny` | Denied | UI | Short dull thunk for disabled buttons |
| `notify` | Notification | UI | Two-tone bell notification |
| `pop` | Pop up | UI | Upward pop, for things appearing |
| `popDown` | Collapse | UI | Downward pop, for things disappearing |
| `swipe` | Slide | UI | Quick airy swipe between pages |
| `type` | Typing | UI | Keyboard tick for text that types itself |
| `tick` | Tick | UI | Tiny tick for sliders and scroll steps |
| `menuOpen` | Open menu | UI | Menu or panel slides open |
| `menuClose` | Close menu | UI | Menu or panel closes |
| `select` | Select | UI | Retro menu cursor move |
| `selectSoft` | Soft select | UI | Gentle cursor move for modern menus |
| `message` | Message received | UI | Chat message arrives |
| `plink` | Bright chime | UI | The plinkfx signature: one drop of sound |
| `dragStart` | Start dragging | UI | Pick up a draggable item: soft lift |
| `drop` | Drop | UI | Drop it into a slot: soft settle |
| `success` | Success | UI | Task done: clean rising check-mark chime |
| `maximize` | Maximize | UI | Window or card expands: rising whoosh-blip |
| `minimize` | Minimize | UI | Window or card collapses: falling whoosh-blip |
| `question` | Question prompt | UI | Dialog asks something: curious upward lilt |
| `messageSend` | Send message | UI | Message sent: quick upward swoosh |
| `trash` | Delete | UI | Delete / move to trash: crumple and drop |
| `pageTurn` | Page turn | UI | Turn a book or tutorial page |
| `coin` | Coin | Pickups | The classic two-note coin, with a little shimmer |
| `coinSoft` | Soft coin | Pickups | Rounder coin for cosy games |
| `coinDouble` | Double coin | Pickups | Two coins in quick succession |
| `coinBag` | Coin bag | Pickups | A handful of coins, a small payout |
| `gem` | Gem | Pickups | Glassy bell for gems and crystals |
| `pickup` | Pickup | Pickups | Generic item pickup, quick rising notes |
| `pickupSoft` | Soft pickup | Pickups | Soft pop-and-chime pickup |
| `pickupItem` | Item pickup | Pickups | Grab an item: a short slide up |
| `key` | Key | Pickups | Key pickup: metal jingle and a chime |
| `heart` | Heart | Pickups | Health pickup, warm and friendly |
| `ammo` | Ammo | Pickups | Ammo or clip pickup: metallic clack |
| `kaChing` | Payment received | Pickups | Cash register for shops and purchases |
| `xpOrb` | XP orb | Pickups | Experience orb, small and bright |
| `star` | Star | Pickups | Collect a star: sparkling run upward |
| `ring` | Ring | Pickups | Fast ring pickup, two-note bright chime |
| `potionDrink` | Drink potion | Pickups | Drink a potion: three glugs and a sigh of sparkle |
| `eat` | Eat | Pickups | Eat food: two crunchy bites |
| `lootRare` | Rare loot | Pickups | Rare loot drops: shimmering beam and a chord |
| `equip` | Equip item | Pickups | Equip gear: leather and buckle |
| `jump` | Jump | Jumps | Platformer jump: square sweep up |
| `jumpSoft` | Soft jump | Jumps | Gentle hop for cute characters |
| `jumpHigh` | High jump | Jumps | Big jump with a longer rise |
| `jumpDouble` | Double jump | Jumps | Second jump in mid-air, higher and airier |
| `jumpCartoon` | Cartoon jump | Jumps | Boingy cartoon jump with wobble |
| `hop` | Hop | Jumps | Tiny hop for small creatures |
| `land` | Land | Jumps | Landing on solid ground |
| `landHeavy` | Heavy landing | Jumps | Heavy landing with a thud |
| `spring` | Spring | Jumps | Spring or trampoline boing |
| `wallJump` | Wall jump | Jumps | Push off a wall: scuff then rise |
| `slide` | Slide | Jumps | Slide along the ground |
| `fallWhistle` | Falling whistle | Jumps | Cartoon falling whistle |
| `hit` | Hit | Impacts | Solid all-round hit: click, body, thump |
| `hitLight` | Light hit | Impacts | Light jab or tap |
| `hitHeavy` | Heavy hit | Impacts | Heavy blow with crunch and low end |
| `punch` | Punch | Impacts | Cartoon punch, meaty |
| `slap` | Slap | Impacts | Flat slap |
| `hurt` | Hurt | Impacts | Player takes damage: buzzy drop |
| `enemyHit` | Enemy hit | Impacts | Enemy flinches: short high blip and smack |
| `enemyDie` | Enemy down | Impacts | Enemy defeated: falling crushed tone |
| `swordHit` | Sword strike | Impacts | Blade hits armour |
| `block` | Block | Impacts | Shield block: dull metal clank |
| `crit` | Critical hit | Impacts | Critical hit: impact plus a bright ring |
| `squish` | Squash | Impacts | Wet squish for slimes |
| `bonk` | Dull knock | Impacts | Cartoon bonk on the head |
| `stomp` | Stomp | Impacts | Stomp on an enemy: squashy thump that springs up |
| `arrowHit` | Arrow impact | Impacts | Arrow thunks into wood |
| `kick` | Kick | Impacts | Kick: low thump with a cloth snap |
| `stab` | Stab | Impacts | Blade stab into flesh: short wet thrust |
| `swordClash` | Blade clash | Impacts | Two blades clash and ring |
| `swordDraw` | Draw sword | Impacts | Unsheathe a sword: metallic scrape that rings out |
| `bodyFall` | Body fall | Impacts | Body hits the floor |
| `explosion` | Explosion | Explosions | Mid-size explosion: crack, rumble, tail |
| `explosionSmall` | Small explosion | Explosions | Small pop of an explosion, grenades, barrels |
| `explosionBig` | Large explosion | Explosions | Huge blast with a long rolling tail |
| `explosionRetro` | Retro explosion | Explosions | 8-bit explosion, crunchy noise falling |
| `explosionDistant` | Distant explosion | Explosions | Far-off boom, muffled |
| `firework` | Fireworks | Explosions | Firework pop with crackle |
| `implosion` | Implosion | Explosions | Reverse-feel suck-in then thump |
| `debris` | Scattered debris | Explosions | Rubble and debris settling |
| `shockwave` | Shock wave | Explosions | Energy shockwave, sci-fi |
| `bombFuse` | Bomb fuse | Explosions | Lit fuse fizzing |
| `powerup` | Power-up | Power-ups | Classic power-up: fast arpeggio climbing two octaves |
| `powerupRetro` | Retro power-up | Power-ups | Rising warble, 8-bit style |
| `levelUp` | Level up | Power-ups | Level up: chord, sparkle and hold |
| `extraLife` | Extra life | Power-ups | 1-up style six-note phrase |
| `shieldOn` | Shield on | Power-ups | Energy shield raises |
| `shieldOff` | Shield off | Power-ups | Shield drops or breaks down |
| `speedUp` | Speed boost | Power-ups | Speed boost: fast whirring rise |
| `heal` | Heal | Power-ups | Healing: soft rising chime with shimmer |
| `chargeUp` | Charge up | Power-ups | Charging a shot, rising tension |
| `powerDown` | Power down | Power-ups | Lose a power: arpeggio falling |
| `unlock` | Unlock | Power-ups | New ability unlocked |
| `invincible` | Invincibility | Power-ups | Invincibility: looping bright arpeggio |
| `laser` | Laser | Shooting | Classic laser: fast square sweep down |
| `laserSoft` | Soft laser | Shooting | Rounder laser for cute shooters |
| `laserHeavy` | Heavy laser | Shooting | Thick laser cannon |
| `blaster` | Energy gun | Shooting | Sci-fi blaster bolt |
| `zap` | Electric shock | Shooting | Electric zap |
| `pew` | Light bolt | Shooting | Tiny pew for bullet-hell spam |
| `gunshot` | Gunshot | Shooting | Pistol shot with room tail |
| `shotgun` | Shotgun | Shooting | Shotgun blast, wide and heavy |
| `shootRetro` | Retro shot | Shooting | 8-bit shot |
| `railgun` | Railgun | Shooting | Charge whine, then a piercing shot |
| `ray` | Beam | Shooting | Warbling ray gun |
| `plasma` | Plasma shot | Shooting | Plasma ball launch |
| `missile` | Missile | Shooting | Rocket launch whoosh |
| `ricochet` | Ricochet | Shooting | Bullet ricochet: sharp tick and a falling whine |
| `dryFire` | Dry fire | Shooting | Empty gun: the hammer clicks, nothing fires |
| `reload` | Reload | Shooting | Reload: two metal clicks |
| `bowTwang` | Bowstring snap | Shooting | Bowstring released |
| `machineGun` | Machine gun | Shooting | Automatic burst, five rounds |
| `shellCasing` | Shell casing drop | Shooting | Brass shell casings tinkle on the floor |
| `flamethrower` | Flamethrower | Shooting | Flamethrower burst: roaring hiss |
| `grenadeLaunch` | Grenade launch | Shooting | Grenade launcher: hollow thoomp |
| `stepGrass` | Grass | Footsteps | Soft step on grass |
| `stepStone` | Stone | Footsteps | Hard sole on stone |
| `stepWood` | Wooden floor | Footsteps | Step on a wooden floor |
| `stepMetal` | Metal | Footsteps | Step on a metal grate |
| `stepSnow` | Snow | Footsteps | Crunchy step in snow |
| `stepGravel` | Gravel | Footsteps | Step on loose gravel |
| `stepWater` | Water | Footsteps | Splashy step in a puddle |
| `stepSand` | Sand | Footsteps | Muffled step in sand |
| `stepRetro` | Retro footsteps | Footsteps | 8-bit footstep tick |
| `stepHeavy` | Heavy footsteps | Footsteps | Heavy creature stomp |
| `stepCarpet` | Carpet | Footsteps | Muffled step on carpet or rug |
| `stepMud` | Mud | Footsteps | Squelchy step in mud |
| `sparkle` | Sparkle | Magic | Twinkling sparkle |
| `spellCast` | Cast spell | Magic | Generic spell: swell and release |
| `fireball` | Fireball | Magic | Fireball whoosh with roar |
| `ice` | Ice | Magic | Ice spell: crack and glassy ring |
| `teleport` | Teleport | Magic | Teleport: fast warble upward |
| `portal` | Portal | Magic | Portal opens: deep swirling hum |
| `lightning` | Lightning | Magic | Lightning strike: crack and rumble |
| `curse` | Curse | Magic | Dark curse: low detuned drone |
| `enchant` | Enchant | Magic | Enchant an item: bells in a row |
| `dispel` | Dispel | Magic | Dispel: shimmer that falls away |
| `summon` | Summon | Magic | Summon: rising chord from the deep |
| `magicMissile` | Magic missile | Magic | Homing magic bolt |
| `harp` | Harp | Magic | Harp glissando up, for wishes and revelations |
| `alarm` | Alarm | Alerts | Two-tone alarm, loops cleanly if repeated |
| `beep` | Buzzer | Alerts | Plain beep |
| `warning` | Warning | Alerts | Warning: three urgent pulses |
| `lowHealth` | Low health | Alerts | Low health: soft double beep |
| `heartbeat` | Heartbeat | Alerts | Heartbeat: lub-dub |
| `countdown` | Countdown | Alerts | Countdown tick: 3, 2, 1 |
| `countdownGo` | Countdown complete | Alerts | Countdown end: GO! |
| `siren` | Siren | Alerts | Siren sweep |
| `radarPing` | Radar pulse | Alerts | Sonar ping |
| `questNew` | New quest | Alerts | New quest or objective |
| `buzzerWrong` | Incorrect answer | Alerts | Quiz-show wrong-answer buzzer |
| `dingCorrect` | Correct answer | Alerts | Quiz-show correct-answer ding-ding |
| `timerDone` | Time up | Alerts | Kitchen timer done: rapid bell trill |
| `victory` | Victory | Jingles | Victory fanfare |
| `levelComplete` | Level complete | Jingles | Level complete: rising run and a held chord |
| `gameOver` | Game over | Jingles | Game over: slow sad descent |
| `lose` | Defeat | Jingles | Lost a round: wah-wah |
| `secretFound` | Secret found | Jingles | Secret found: rising mystery arpeggio |
| `achievement` | Achievement | Jingles | Achievement unlocked |
| `puzzleSolved` | Puzzle solved | Jingles | Puzzle solved: clear 'ta-da' |
| `checkpoint` | Checkpoint | Jingles | Checkpoint reached: three quick mallet notes and a bell |
| `roundStart` | Round start | Jingles | Round start stinger |
| `highscore` | New high score | Jingles | New high score: excited climbing fanfare |
| `bossIntro` | Boss entrance | Jingles | Boss appears: ominous low brass hits |
| `doorOpen` | Open door | Mechanisms | Creaky wooden door opening |
| `doorClose` | Close door | Mechanisms | Door shuts with a thud |
| `doorHeavy` | Heavy door | Mechanisms | Heavy dungeon door slams |
| `lockOpen` | Unlock | Mechanisms | Lock clicks open |
| `locked` | Locked | Mechanisms | Door is locked: rattle |
| `chestOpen` | Open chest | Mechanisms | Treasure chest creaks open |
| `lever` | Pull lever | Mechanisms | Pull a lever: clunk |
| `button` | Push button | Mechanisms | Press a mechanical floor button |
| `ratchet` | Ratchet | Mechanisms | Gear or crank turning |
| `machine` | Machinery | Mechanisms | Machine starts up and hums |
| `engineIdle` | Engine idle | Environment | Engine idling, seamless loop (play with rate for revs) |
| `forceField` | Force field | Environment | Force field or reactor hum, seamless loop |
| `whoosh` | Whoosh | Environment | Medium whoosh for dashes and swings |
| `swing` | Swing | Environment | Sword or stick swing |
| `dash` | Dash | Environment | Quick dash with a burst |
| `splash` | Splash | Environment | Something falls in water |
| `waterDrop` | Drip | Environment | Single water drop |
| `bubble` | Bubbles | Environment | Bubbles rising |
| `wind` | Wind | Environment | Gust of wind |
| `glassBreak` | Breaking glass | Environment | Glass shatters |
| `thud` | Thud | Environment | Generic body or crate falling |
| `toss` | Throw | Environment | Throw something |
| `fireCrackle` | Crackling fire | Environment | Campfire crackle |
| `crateBreak` | Breaking crate | Environment | Wooden crate smashes into planks |
| `potBreak` | Breaking pot | Environment | Clay pot shatters (Zelda pots) |
| `metalClang` | Metal clang | Environment | Metal object or pipe hits the floor |
| `rockCrumble` | Rock break | Environment | Rocks and rubble crumble down |
| `ignite` | Ignite | Environment | Torch or fire ignites: whoomph |
| `batFlap` | Bat wings | Creatures | Wings flapping past |
| `slimeBlob` | Slime movement | Creatures | Slime squelches and wobbles |
| `chirp` | Chirp | Creatures | Small critter chirp |
| `growlSmall` | Small beast growl | Creatures | Low growl of a small monster |
| `ghostMoan` | Ghost wail | Creatures | Ghostly 'oooh' |
| `beeBuzz` | Bee buzz | Creatures | Buzzing insect flying by |
| `creatureHurt` | Creature hurt | Creatures | Creature yelps when hit |
| `creatureDie` | Creature down | Creatures | Creature's last cry, falling away |
| `voiceBabble` | Murmur | Creatures | Gibberish dialogue blips, like a character talking |
| `zombieGroan` | Zombie groan | Creatures | Zombie groan |
| `roar` | Roar | Creatures | Big monster roar |
| `dogBark` | Dog bark | Creatures | Dog barks twice |
| `catMeow` | Cat meow | Creatures | Cat meows |
| `rainLoop` | Steady rain | Nature | Steady rain, seamless loop |
| `windLoop` | Steady wind | Nature | Wind blowing with slow gusts, seamless loop |
| `thunderFar` | Distant thunder | Nature | Distant thunder rolling in |
| `rainDrop` | Raindrop | Nature | A raindrop on a leaf |
| `birdChirp` | Birdsong | Nature | Songbird, three quick chirps |
| `frogCroak` | Frog croak | Nature | Frog croak |
| `leafRustle` | Rustling leaves | Nature | Leaves rustling in a bush |
| `stoneDrop` | Falling pebble | Nature | Pebble drops and bounces once |
| `thunderCrack` | Thunderclap | Nature | Close lightning: sharp crack into a rolling boom |
| `oceanWave` | Ocean waves | Nature | A wave rolls in and washes back |
| `rainBurst` | Downpour | Nature | Short rain shower patter (layer or loop it) |
| `diveSplash` | Water entry | Nature | Dive into deep water: plunge and bubbles |
| `cardFlip` | Flip card | Cards | Flip a card face up: quick papery snap |
| `cardDeal` | Deal card | Cards | Deal a card across the table: swish and slap |
| `cardPlace` | Play card | Cards | Lay a card down on felt |
| `cardShuffle` | Shuffle | Cards | Riffle shuffle: a fast burst of card ticks |
| `chipStack` | Stack chips | Cards | Poker chips clack onto a stack |
| `diceRoll` | Roll dice | Cards | Dice tumble across a table and settle |
| `slotSpin` | Spin reels | Cards | Slot reels spinning: fast ratchet ticks |
| `slotStop` | Stop reels | Cards | A reel locks into place: clunk and ding |
| `jackpot` | Jackpot | Cards | Jackpot: bell flurry over a rising arpeggio |
| `engineStart` | Start engine | Vehicles | Engine cranks, catches and idles |
| `engineRev` | Rev engine | Vehicles | Throttle blip: engine revs up and falls back |
| `tireScreech` | Tire screech | Vehicles | Tyres squeal on a hard turn or brake |
| `carCrash` | Car crash | Vehicles | Car crash: metal crunch, glass and debris |
| `carHorn` | Car horn | Vehicles | Two-tone car horn honk |
| `boost` | Boost | Vehicles | Nitro / turbo boost: whoosh with a rising jet whine |
| `raceLight` | Start signal | Vehicles | Start-light beep (ready, set): play three times then countdown-go |
| `jumpscare` | Jump scare | Horror | Jump scare: screeching sting with a sub hit |
| `dreadDrone` | Ominous drone | Horror | Rising dread: detuned low drone that swells |
| `whisper` | Whisper | Horror | Breathy unintelligible whisper |
| `horrorSting` | Horror sting | Horror | Dissonant orchestral-style stab for a reveal |
| `chainsRattle` | Rattling chains | Horror | Chains clink and drag |
| `staticBurst` | Static burst | Horror | TV / radio static burst, for haunted screens |
| `musicBox` | Music box | Horror | Creepy music-box phrase, slightly detuned |
| `axeChop` | Axe chop | Farming and crafting | Axe bites into a log |
| `treeFall` | Falling tree | Farming and crafting | Tree creaks, topples and crashes down |
| `pickaxeMine` | Pickaxe strike | Farming and crafting | Pickaxe strikes rock |
| `dig` | Dig | Farming and crafting | Shovel into soil |
| `plantSeed` | Plant seed | Farming and crafting | Pop a seed into the ground: soft pat and sprout chime |
| `wateringCan` | Watering can | Farming and crafting | Watering can pours over the soil |
| `harvest` | Harvest | Farming and crafting | Pull up a crop: rustle, pluck and a happy pop |
| `fishingCast` | Cast line | Farming and crafting | Cast a line: rod whip, reel whirr and a plop |
| `fishBite` | Fish bite | Farming and crafting | Bobber dips: something is biting! |
| `computerBeep` | Computer beep | Science fiction and technology | Terminal data chirps: a burst of random blips |
| `scan` | Scan | Science fiction and technology | Scanner sweep: rising filtered tone with a ping |
| `accessGranted` | Access granted | Science fiction and technology | Keycard accepted: two bright beeps |
| `accessDenied` | Access denied | Science fiction and technology | Keycard rejected: low double buzz with a crackle |
| `doorSlide` | Sliding door | Science fiction and technology | Sci-fi door slides open with a hiss |
| `robotChatter` | Robot chatter | Science fiction and technology | Cute robot beeps and boops |
| `shutdown` | Shutdown | Science fiction and technology | System shutdown: whine falls and cuts |
| `glitch` | Electronic glitch | Science fiction and technology | Digital glitch: stuttering crushed burst |
| `swap` | Swap | Puzzles | Swap two tiles: quick two-way swish |
| `match` | Match | Puzzles | Three in a row: bright glassy pop |
| `comboChain` | Combo chain | Puzzles | Cascade combo: each step a little higher (pitch it per chain) |
| `lineClear` | Clear line | Puzzles | Clear a row: zipper sweep and a chime |
| `pieceLock` | Lock piece | Puzzles | Falling piece locks in place: tight thunk |
| `merge` | Merge | Puzzles | Two items merge into a bigger one: whoomp and sparkle |
