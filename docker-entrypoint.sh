#!/bin/sh
# Bring up the WireGuard tunnel (when a config is mounted) and then run
# tinyproxy in the foreground. With no WG config the container behaves exactly
# like the old standalone tinyproxy image: a proxy with direct host egress.
set -e

WG_CONF="${WG_CONF:-/etc/wireguard/wg0.conf}"
PROXY_DNS="${PROXY_DNS:-1.1.1.1}"

# tinyproxy resolves target hostnames itself, so point it at a resolver whose
# queries egress through the tunnel once it's up. Mirrors the previous
# per-proxy behavior (the old proxy containers each set nameserver 1.1.1.1).
echo "nameserver ${PROXY_DNS}" > /etc/resolv.conf

if [ -f "$WG_CONF" ]; then
    iface="$(basename "$WG_CONF" .conf)"
    runtime_conf="/run/wireguard/${iface}.conf"
    mkdir -p /run/wireguard

    # wg-quick hands any `DNS =` line to resolvconf, which we don't ship; we
    # manage /etc/resolv.conf ourselves above, so strip it. Copying to a
    # writable path also lets the source config stay mounted read-only.
    grep -vi '^[[:space:]]*DNS[[:space:]]*=' "$WG_CONF" > "$runtime_conf" || true
    chmod 600 "$runtime_conf"

    echo "[entrypoint] Bringing up WireGuard interface ${iface} from ${WG_CONF}"
    wg-quick up "$runtime_conf"
else
    echo "[entrypoint] No WireGuard config at ${WG_CONF}; running proxy with direct egress"
fi

echo "[entrypoint] Starting tinyproxy"
exec tinyproxy -d
