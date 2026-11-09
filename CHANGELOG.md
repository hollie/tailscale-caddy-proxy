# Changelog

## v1.104.4-r1 (2026-11-09)

Image revision 1 on Tailscale v1.104.4. The Tailscale version is unchanged and only the image itself changes.

### Changed

- HTTP/3 (QUIC) is now **disabled by default** in the generated Caddyfile. A global options block sets `servers { protocols h1 h2 }`.
  - Reason: Safari switches to HTTP/3 when Caddy advertises it (`Alt-Svc: h3=":443"`). Through this proxy, long-lived QUIC connections stalled. Requests and responses were delayed by 10 to 140 seconds while the backend answered within milliseconds, which made sites almost unusable in Safari. HTTP/1.1 and HTTP/2 were always fast, and HTTP/3 brings no real benefit on a tailnet.
  - To enable HTTP/3 again, set `CADDY_ENABLE_HTTP3=true`. The config then uses `protocols h1 h2 h3`.
- The generated Caddyfile now wraps the site block in braces, because a global options block is present. It is tab-indented to match `caddy fmt`, which avoids the "Caddyfile input is not formatted" warning.

### Release tooling

- Images can now get a revision suffix (`vX.Y.Z-rN`), so image changes can be released without a new Tailscale version. `image/release-to-dockerhub.sh` takes the image tag as an argument and has a `--test` mode that pushes only that tag, without `latest` and without git commit, tag or push.
