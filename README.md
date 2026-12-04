# IP Rotator

[![tests](https://github.com/X-4-dev/IP-Rotator/actions/workflows/test.yml/badge.svg)](https://github.com/X-4-dev/IP-Rotator/actions/workflows/test.yml)

IP Rotator is a proxy that spreads your requests over up to 15 IP addresses. It's for programs that
make many requests to services with a limit per IP address, such as MusicBrainz and Discogs. It runs a
set of WireGuard VPN connections and replaces the ones that stop working.

**Built with [Claude Code](https://claude.com/claude-code)**: see [How it was built](#how-it-was-built).

```mermaid
flowchart LR
    A[Your program] -->|one proxy address| B[HAProxy]
    B --> C[12 VPN connections]
    B --> D[2 servers of your own]
    B --> E[The host's own IP]
    F[Manager] -.->|tests, ranks and swaps| C
    F -.->|tests| D
```

## What it does

- **One address to use.** Point your program at a single HTTP proxy. Each connection goes out through
  the least busy IP.
- **Checks that exits really work.** It tests each exit against MusicBrainz and Discogs and confirms
  which IP address it uses, because a VPN can be connected but blocked.
- **Replaces failing exits.** It keeps testing your VPN provider's other servers, ranks them by
  reliability and speed, and swaps a better one in.
- **Reports its state** over HTTP, and can keep hourly snapshots.

## Quick start

You need Linux with Docker, and a VPN provider that supports WireGuard.

1. Build the two images:

   ```bash
   git clone https://github.com/X-4-dev/IP-Rotator.git
   cd IP-Rotator
   docker build -t proxy-vpn .
   docker build -t ip-rotator-manager ./manager
   mkdir -p vpn-confs vps-confs wireguard state
   ```

2. Add your own files. Git ignores these folders because they hold private keys.

   | File | Contents |
   |---|---|
   | `vpn-confs/wg0.conf` | A WireGuard config from your VPN provider |
   | `vpn-confs/endpoints.txt` | The provider's server names, one per line, at least 12 |
   | `vps-confs/la1.conf`, `vps-confs/la2.conf` | WireGuard configs for two servers of your own |

3. Start it, then test it:

   ```bash
   export ROTATOR_BIND_IP=127.0.0.1
   docker compose run --rm rotator-init
   docker compose up -d
   curl -x http://127.0.0.1:3128 https://api.ipify.org
   ```

> [!WARNING]
> The proxy has no password. Bind it only to a private address, never to `0.0.0.0`. The manager needs
> access to Docker, which gives it full control of the host.

The [manual](docs/manual.md) covers every setting, deployment and troubleshooting.

## How it's used

[Seekr](https://github.com/X-4-dev/Seekr), a music library system, sends its Discogs, MusicBrainz and
Deezer requests through it. Check the terms of the services you use it with.

## Tests

```bash
pip install -r manager/requirements.txt pytest
python -m pytest tests
```

## How it was built

The code was written by [Claude Code](https://claude.com/claude-code), Anthropic's coding agent.
X-4-dev directed the work and decided what to build.

## License

[MIT](LICENSE)
