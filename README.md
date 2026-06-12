# Ejector Plugin for BitBar / SwiftBar

Ejector (by [Carlson Orozco - @carlsonorozco](https://twitter.com/carlsonorozco)) is a plugin for [BitBar](https://github.com/matryer/bitbar) / [SwiftBar](https://github.com/swiftbar/SwiftBar) that enables you to eject mounted drives easily.

## Installation

Copy `ejector.5s.sh` to your BitBar or SwiftBar plugins folder and make it executable:

```bash
chmod +x ejector.5s.sh
```

## Event-driven refresh (recommended)

By default, the plugin filename (`ejector.5s.sh`) tells SwiftBar to re-run it every 5 seconds, which wastes CPU. Since `diskutil info -all` is an expensive command, it is better to trigger a refresh only when a drive is actually mounted or unmounted.

### How to set it up

**1. Rename the plugin** to remove the polling interval:

```bash
mv ejector.5s.sh ejector.sh
```

**2. Create a LaunchAgent** that watches `/Volumes` and refreshes the plugin on every mount/unmount event.

Create `~/Library/LaunchAgents/ejector-disk-watcher.plist`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>ejector-disk-watcher</string>

    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>-c</string>
        <string>open "swiftbar://refreshPlugin?name=ejector.sh"</string>
    </array>

    <key>WatchPaths</key>
    <array>
        <string>/Volumes</string>
    </array>

    <key>RunAtLoad</key>
    <true/>
</dict>
</plist>
```

**3. Activate the LaunchAgent:**

```bash
launchctl load ~/Library/LaunchAgents/ejector-disk-watcher.plist
```

The plugin now runs only when a drive is connected or disconnected — zero CPU usage in between.