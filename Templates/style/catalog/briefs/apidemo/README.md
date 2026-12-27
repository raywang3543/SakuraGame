# Effect demos

[简体中文](README.zh-CN.md)

Run `Skills/.venv/bin/python -B Skills/brief-search/scripts/preview.py --all` from the repository root for the web gallery or use `--demo coralCay` for a single demo. The script compiles `lib/main.dart` directly and writes web output to `Tools/Agent/brief-search/`. The local server exits after 10 minutes of inactivity and removes its output.

Run the following commands in `apidemo/` to launch the gallery.

```sh
flutter pub get
flutter run -d macos
```

Alternatively run `flutter build macos --release` and double-click `build/macos/Build/Products/Release/效果演示.app`. The macOS Info.plist enables Flutter GPU.

Search by name, effect key or description. Select a card to open the scene and view its description at the top right. Click Gallery at the top left or press Esc to return with search and scroll position preserved. Run standalone demos with commands such as `flutter run -d macos -t lib/qingchengRain/main.dart`.

## Update demos

- Edit `briefs.json` in the parent directory and the adjacent WebP previews. The manifest determines order and descriptions. `pubspec.yaml` directly references `../briefs.json` and each `../<effectKey>.webp`. Update declarations when adding or removing previews. The build hook handles only shaders and materials.
- For each new scene provide a standalone entry point at `lib/<effectKey>/main.dart`. In `lib/catalog.dart` register its Chinese name, embeddable scene widget and standalone launcher in `scenes`. Name the launcher `launch`. Set manifest `codePath` to `apidemo/lib/<effectKey>/main.dart`. Web links with `?demo=<effectKey>` call the matching launcher.
- Rebuild after changes. Installed apps read a bundled snapshot independently of repository paths.
- Run `flutter analyze` and `flutter test` to check the manifest, assets and navigation.
