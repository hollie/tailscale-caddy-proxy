#!/bin/ash
trap 'kill -TERM $PID' TERM INT

echo "This is Tailscale-Caddy-proxy version"
tailscale --version

if [ ! -z "$SKIP_CADDYFILE_GENERATION" ] ; then
   echo "Skipping Caddyfile generation as requested via environment"
else
   echo "Building Caddy configfile"

   # HTTP/3 (QUIC) is disabled by default: long-lived QUIC connections were
   # observed to stall for tens of seconds in Safari through this proxy, and
   # HTTP/3 brings no real benefit on a tailnet. Opt in with CADDY_ENABLE_HTTP3=true.
   case "$(echo "$CADDY_ENABLE_HTTP3" | tr '[:upper:]' '[:lower:]')" in
      true|1|yes|on)
         CADDY_PROTOCOLS="h1 h2 h3"
         echo "HTTP/3 enabled via CADDY_ENABLE_HTTP3"
         ;;
      *)
         CADDY_PROTOCOLS="h1 h2"
         ;;
   esac

   printf '{\n\tservers {\n\t\tprotocols %s\n\t}\n}\n\n%s.%s.ts.net {\n\treverse_proxy %s\n}\n' \
      "$CADDY_PROTOCOLS" "$TS_HOSTNAME" "$TS_TAILNET" "$CADDY_TARGET" > /etc/caddy/Caddyfile
fi

echo "Starting Caddy"
caddy start --config /etc/caddy/Caddyfile

echo "Starting Tailscale"

exec /usr/local/bin/containerboot
