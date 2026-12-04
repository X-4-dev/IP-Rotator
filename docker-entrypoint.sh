#!/bin/sh
# Bring up the WireGuard tunnel (when a config is mounted) and then run
# tinyproxy in the foreground. With no WG config the container behaves exactly
# like the old standalone tinyproxy image: a proxy with direct host egress.
set -e

WG_CONF="${WG_CONF:-/etc/wireguard/wg0.conf}"
PROXY_DNS="${PROXY_DNS:-1.1.1.1}"

if [ -f "$WG_CONF" ]; then
    iface="$(basename "$WG_CONF" .conf)"
    runtime_conf="/run/wireguard/${iface}.conf"
    mkdir -p /run/wireguard

    # wg-quick hands any `DNS =` line to resolvconf, which we don't ship; we
    # manage /etc/resolv.conf ourselves below, so strip it. Copying to a
    # writable path also lets the source config stay mounted read-only.
    grep -vi '^[[:space:]]*DNS[[:space:]]*=' "$WG_CONF" > "$runtime_conf" || true
    chmod 600 "$runtime_conf"

    # Bring the tunnel up BEFORE touching resolv.conf. wg-quick resolves the
    # peer's Endpoint hostname here, and it must use the container's default
    # (Docker/host) resolver -- the same one the standalone wireguard container
    # used. If we point resolv.conf at 1.1.1.1 first, the endpoint hostname can
    # resolve to a different IP (providers often use split-horizon/GeoDNS for
    # it), sending handshakes to the wrong server and silently breaking the
    # tunnel.
    echo "[entrypoint] Bringing up WireGuard interface ${iface} from ${WG_CONF}"
    wg-quick up "$runtime_conf"
else
    echo "[entrypoint] No WireGuard config at ${WG_CONF}; running proxy with direct egress"
fi

# Now point the proxy's resolver at PROXY_DNS so tinyproxy's target lookups
# egress through the tunnel (no DNS leak). For host-exit (no tunnel) this
# matches the old standalone proxy's behavior of resolving via 1.1.1.1.
echo "nameserver ${PROXY_DNS}" > /etc/resolv.conf

echo "[entrypoint] Starting tinyproxy"
exec tinyproxy -d
