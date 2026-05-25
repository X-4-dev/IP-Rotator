FROM alpine:3.19

# tinyproxy        - the anonymizing forward proxy
# wireguard-tools  - wg / wg-quick
# iproute2         - `ip rule` / policy routing that wg-quick needs (busybox ip is insufficient)
# iptables         - wg-quick installs raw/mangle rules for a full-tunnel (0.0.0.0/0) peer
# bash             - wg-quick is a bash script
RUN apk add --no-cache \
        tinyproxy \
        wireguard-tools \
        iproute2 \
        iptables \
        bash

# Baked-in default; compose still mounts the live config over this read-only.
COPY tinyproxy.conf /etc/tinyproxy/tinyproxy.conf

COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

# The entrypoint brings up the tunnel (if a WG config is present) and then
# exec's tinyproxy in the foreground as PID 1.
ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
