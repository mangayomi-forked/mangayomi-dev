> 🌱 This a release repo that does not accept PR, Issues, or discussions. Please checkout [mangayomi-forked/mangayomi-dev](https://github.com/mangayomi-forked/mangayomi-dev) if you find a bug, would like to request for a feature, or would like to contribute to the project.
> 


# Mangayomi sync server

Keeps your Mangayomi library in sync across your devices on a computer you own. Devices pair with it by QR code or link; there are no accounts.

## Run it

Download the archive for your system from the [latest release](https://github.com/mangayomi-forked/mangayomi-sync-server/releases/latest), unpack it, and run:

```sh
./bin/mangayomi-sync-server serve
```

On macOS, allow the download first:

```sh
xattr -dr com.apple.quarantine mangayomi-sync-server-*
```

## Pair a device

While the server runs, in another terminal on the same machine:

```sh
./bin/mangayomi-sync-server pair
```

It shows a QR code and a link. In Mangayomi, go to **Settings → Sync → Sync between your devices**, then under **Join a host** scan the QR code or paste the link. Allow the device when `pair` asks.

`./bin/mangayomi-sync-server help` lists the other commands.

## License

[Apache-2.0](LICENSE)
