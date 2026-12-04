# Syncthing

Syncthing 是一款开源的点对点文件同步工具，可在你授权的设备之间持续同步指定文件夹。它支持局域网自动发现设备，并通过加密连接或中继在不同网络间传输数据；文件保存在参与同步的设备上，无需中心云盘。你也可以在共享文件夹设置中按需启用文件版本管理。

Syncthing continuously synchronizes selected folders between your authorized devices without relying on a central cloud storage service.

## Network

The app uses host networking to support LAN discovery. The default ports are:

- `8384/tcp`: Web GUI; configurable from the 1Panel form.
- `22000/tcp` and `22000/udp`: device synchronization.
- `21027/udp`: local discovery.

Allow the synchronization and discovery ports through the host firewall as needed.

## Security

The Web GUI listens on the host interface. Configure GUI authentication and TLS before exposing it to untrusted networks.

## Data

Configuration and synchronized files are persisted under the app's `data` directory.
