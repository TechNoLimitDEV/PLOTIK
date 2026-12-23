# PLOTIK • Field guide

## Install or update

Open [Releases](https://github.com/TechNoLimitDEV/PLOTIK/releases) and expand Assets. Select files for the correct operating system and CPU. Alpha is for testing.

- **Windows x64.** Run PLOTIK-Launcher-Windows-x64.exe, choose a folder and click Install. Once verified, click Play. For offline installation, extract the entire game ZIP and run Plotik.exe next to PlotikRules.exe and the data folder. The .NET runtime is included. Safe mode opens the previous compatibility renderer.
- **Mac.** Check the release notes for availability. Choose ARM64 for Apple Silicon and Intel for x86_64. Unzip the app or copy it from a DMG to Applications. ARM64 targets Stride. Intel uses the earlier Godot engine because Stride 4.4 requires Apple Silicon. See the [actual verification status](TESTS.md).
- **Updates.** The launcher stores completed chunks across pauses. It verifies the archive and each file with SHA-256, then switches to the new folder. Repair re-downloads a full archive when local files differ. Keep enough space for two versions plus a ZIP. Saves are separate. Direct launch of an installed game works offline.

Windows files are unsigned. The Mac build uses ad-hoc signing and lacks Developer ID notarization. Compare the SHA-256 value with the same release's SHA256SUMS.txt using PowerShell `Get-FileHash .\PLOTIK-Launcher-Windows-x64.exe -Algorithm SHA256` or `shasum -a 256` followed by the path on Mac. A checksum verifies the bytes against the release. Use only a trusted source.

If macOS flags an unidentified developer, follow [Apple's per-app procedure](https://support.apple.com/en-us/102445). After verifying the source and file, attempt to open it and use Open Anyway under Privacy & Security if available for that app. Keep Gatekeeper enabled. Stop if macOS warns about damage or malware. [Developer ID](https://developer.apple.com/help/glossary/developer-id-certificate/) requires program membership.

## First voyage

Tab cycles slots, M chooses difficulty for a new world and Enter starts or loads solo. Face the island to the north, press H to set course and G to anchor. Walk or swim ashore. Press E near the red radio buoy at 0, −82 to unlock the motor. Search around 375, −405 and −490, −640 for two more signals. Your crew shares this investigation. You can continue exploring afterwards.

| Input | Stride client |
|---|---|
| WASD, mouse or arrows | Walk, look |
| Shift, Space, Ctrl | Run, jump or surface, dive |
| H, G | Set heading and weigh anchor, toggle anchor |
| E or left click outside build mode | Use nearest item, gather, trade or attack with spear |
| B, R, left click, right click | Cycle plan, rotate, place, cancel |
| T, X | Repair or dismantle ahead |
| I, Q | Pack, select next entry |
| O, L, U | Store in nearby chest, take from first stack, give to nearby player |
| Tab, C, F | Cycle tool, craft selected tool, fish |
| 1–4 | Drink water, eat mango, eat roast, heal with aloe |
| M, P, Z | Chart, pin current position, use binoculars if crafted |
| V, F2, F9 | Camera, language, hide HUD |
| F5, Esc | Save as owner, quit |

Craft a rod with two planks and one fibre. Cast above water with F. After four seconds press F again within five seconds. Cook fish at a fire or trade it with Mira. The spear costs two planks and one metal. Binoculars require two metal and a pearl. Build stations about two metres in front of you. A still costs two metal and one stone. A net costs three fibre and one plank. A planter needs two planks and a seed. Use E after 12 seconds, then every 30 seconds. A bed costs three fibre. All connected players must rest within 30 seconds to advance to morning.

## Multiplayer

Only use a trusted LAN or private VPN. Traffic, including room credentials, is unencrypted. Do not reuse personal passwords. Keep UDP 27461 restricted to trusted peers. For NAT use a private network such as a self-hosted WireGuard setup with a reachable node, peer addresses and permitted routes between participants. Behind CGNAT at least one reachable endpoint is required. There is no public directory, invitation service, automatic NAT traversal or integrated relay.

Set the nickname and optional room password in the launcher. Host by selecting a slot and pressing H at the main menu. Friends enter the owner's LAN or VPN IP in their launcher without a port, use the same password and press J at the main menu. An empty password opens the room to anyone who can reach the server. Direct ZIP users can set the environment variables PLOTIK_IP, PLOTIK_NICK and PLOTIK_PASSWORD before launch. The compatibility client has a Multiplayer menu. Rejoin using the same profile to recover your inventory.

On Linux x64, verify the server checksum and run as a regular user.

```bash
chmod +x PLOTIK-Dedicated-Server
read -rs -p "Room password: " PLOTIK_PASSWORD
export PLOTIK_PASSWORD
./PLOTIK-Dedicated-Server --headless -- --server
```

Wait for PLOTIK_READY. Check client versions, password, firewall, address, capacity and VPN routes if connection fails. Have players disconnect before stopping the process. The server saves on player departure and every 90 seconds by default.

## Saves

Close the game before copying the whole folder. World slots use world1.json through world5.json with .bak recovery copies. A checksum line precedes JSON. Preserve prefs.cfg privately for your network identity. The host owns the authoritative copy. Import, export, renaming and extra settings are in the compatibility client.

- Windows — `%APPDATA%\Godot\app_userdata\PLOTIK`
- macOS — `~/Library/Application Support/Godot/app_userdata/PLOTIK`
- Linux — `~/.local/share/godot/app_userdata/PLOTIK` or the matching XDG_DATA_HOME folder
