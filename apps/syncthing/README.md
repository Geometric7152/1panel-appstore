# Syncthing

Syncthing continuously synchronizes files between your devices without storing them on a central cloud service.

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
