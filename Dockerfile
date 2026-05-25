FROM alpine:3.19

# tinyproxy        - the anonymizing forward proxy
# wireguard-tools  - wg / wg-quick
# iproute2         - `ip rule` / policy routing that wg-quick needs (busybox ip is insufficient)
# iptables         - wg-quick installs raw/mangle rules for a full-tunnel (0.0.0.0/0) peer
# bash             - wg-quick is a bash script
# curl             - container health check (busybox nc lacks `-z`)
RUN apk add --no-cache \
        tinyproxy \
        wireguard-tools \
        iproute2 \
        iptables \
        bash \
        curl

# wg-quick re-sets net.ipv4.conf.all.src_valid_mark itself, but /proc/sys is
# read-only inside a container, so that write fails and (under wg-quick's
# `set -e`) aborts the whole interface bring-up. The value is already applied
# by the compose `sysctls:` directive, so make this one write non-fatal.
# The trailing grep fails the build if a future wg-quick changes this line.
RUN sed -i 's#sysctl -q net.ipv4.conf.all.src_valid_mark=1#sysctl -q net.ipv4.conf.all.src_valid_mark=1 2>/dev/null || true#' /usr/bin/wg-quick \
 && grep -q 'src_valid_mark=1 2>/dev/null || true' /usr/bin/wg-quick

# Baked-in default; compose still mounts the live config over this read-only.
COPY tinyproxy.conf /etc/tinyproxy/tinyproxy.conf

COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

# The entrypoint brings up the tunnel (if a WG config is present) and then
# exec's tinyproxy in the foreground as PID 1.
ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
