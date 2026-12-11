# Security and verification

## What the project does

- Runs the open-source mkxp-z engine on local RPG Maker files.
- Installs desktop launchers without root.
- Uses symlink-based runtime only for the small Linux installer; complete
  AppImages contain a read-only copy of the selected game.
- Stores saves in the user's home directory.
- Uses Android private storage and no broad Android permissions.

## What the project does not do

- No account, telemetry, advertising, updater or remote configuration.
- No Wine, Windows executables or Windows DLLs in native packages.
- No game/RTP binaries in the public Git tree.
- No Android APK publication before explicit device-test confirmation.

## Verify a release

1. Open the GitHub Actions run linked in `SOURCE_MANIFEST.txt`.
2. Confirm the repository commit and pinned mkxp-z commit in `versions.env`.
3. Check `SHA256SUMS` against the downloaded file:

   ```bash
   sha256sum -c SHA256SUMS
   ```

4. For a complete package, extract it and verify its payload manifest:

   ```bash
   mkdir verify && cd verify
   ../Black-Souls-I-Complete-0.1.0-x86_64.AppImage --appimage-extract
   cd squashfs-root
   sha256sum -c ../../Black-Souls-I-Complete-0.1.0-x86_64.AppImage.payload.sha256
   ```

5. Inspect the workflow instead of trusting a binary solely because it is on
   GitHub. The public CI reference package contains no game assets.

## Report a problem

Open an issue with the package name, SHA-256, operating system/Android version,
device model, and logs. Do not attach private save files or signing keys.
