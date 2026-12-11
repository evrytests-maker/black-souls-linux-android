# Third-party source and provenance notices

## mkxp-z

- Upstream: https://github.com/mkxp-z/mkxp-z
- Version used by the reference local engine: 2.4.2
- Commit: `a8f9d9ee331034b7778d0f6c3a5603de8b87388f`
- The engine identifies itself as `2.4.2/a8f9d9e`.
- License: GNU GPL; see `linux/MKXP-Z-LICENSE.txt` and the upstream repository.
- CI checks out and builds this exact commit and attaches its source archive.

## Android engine base

- Repository: https://github.com/BookerRues9/mkxp-z-android-reworked
- Commit: `88d16d3fbce67e74a0d219e2ab9e81588184b1a2`
- Based on https://github.com/thehatkid/mkxp-z-android and mkxp-z.
- Changes for BLACK SOULS are present in `android/` as ordinary source files.

## AppImage tooling

- appimagetool repository: https://github.com/AppImage/appimagetool
- Release asset ID: `715388534`
- Expected SHA-256 is pinned in `versions.env`.
- Type2 runtime repository: https://github.com/AppImage/type2-runtime
- Runtime asset ID: `657374641`
- Expected SHA-256 is pinned in `versions.env`.

The build script verifies both hashes before creating an AppImage.

## Community files

- `shared/controls_layer.rb`: BLACK SOULS PC keyboard/mouse layer supplied with
  the local Linux build.
- `shared/save_dir.rb`: writable save-location override.
- `linux/black-souls-1.png`, `linux/black-souls-2.png`: icons supplied with the
  local build.
- Translation and game data are local build inputs and are not relicensed by
  this repository.

## BLACK SOULS and RPG Maker RTP

No BLACK SOULS game data, audio, graphics, movies, saves, RTP or DLC files are
stored in Git. Their inclusion in a full AppImage/APK happens only from a local
`PAYLOAD_ROOT` or Android `--game/--rtp` arguments. Their owners retain all
rights. Public redistribution of complete packages requires permission to
redistribute those assets.
