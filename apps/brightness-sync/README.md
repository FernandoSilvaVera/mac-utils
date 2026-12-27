<img src="assets/icon.png" width="72" alt="">

# Brightness Sync

Set your MacBook screen to 0% and the keyboard goes dark. Raise the brightness and the previous keyboard level returns.

[Download the ZIP](https://github.com/FernandoSilvaVera/mac-utils/releases/download/brightness-sync-v1.0.0/Brightness-Sync.zip), unzip it, and move **Brightness Sync** to Applications. Open it and click the keyboard icon in the menu bar to pause syncing or enable launch at login.

Requires macOS 13+ and a backlit MacBook keyboard. The app uses private Apple APIs that may change. The download is ad hoc signed and not notarized, so macOS may block it.

## Build from source

With Xcode Command Line Tools installed, run these commands from the repository root.

```sh
cd apps/brightness-sync
./build.sh
open "build/Brightness Sync.app"
```
