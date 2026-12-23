# PLOTIK dedicated server

Download PLOTIK-Dedicated-Server from the same Alpha as the clients. The Linux x86_64 executable contains the authoritative simulation. Keep it in this directory if using start.sh. Run as an unprivileged user with a writable data directory. No editor or SDK required.

```bash
chmod +x PLOTIK-Dedicated-Server
read -rs -p "Private room password: " PLOTIK_PASSWORD
export PLOTIK_PASSWORD
sh start.sh
```

Wait for PLOTIK_READY. Limit UDP 27461 to a trusted LAN or private tunnel. Keep the profile private, use a unique test password and stop after all players have left. The password and session credentials travel over unencrypted ENet. Set XDG_DATA_HOME to an absolute path for isolated save storage. Do not run two servers writing to the same folder.

[Networking](../game/network.gd) · [Simulation](../game/world.gd) · [Русское руководство](../docs/PLAY-RU.md)
