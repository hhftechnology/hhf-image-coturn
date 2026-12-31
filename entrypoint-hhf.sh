#!/bin/sh
set -eu
case "$*" in
  --version) exec /usr/bin/turnserver --version ;;
  serve)
    test -r /etc/coturn/hhf.conf && test -s /etc/coturn/hhf.conf || {
        echo 'A nonempty readable /etc/coturn/hhf.conf is required; service refused.' >&2
        exit 64
    }
    if grep -Eiq '^[[:space:]]*(-{1,2})?(no-auth|z)([[:space:]=#]|$)' /etc/coturn/hhf.conf; then
        echo 'Anonymous TURN relay is not allowed; service refused.' >&2
        exit 64
    fi
    exec /usr/bin/turnserver -c /etc/coturn/hhf.conf --lt-cred-mech --no-cli
    ;;
  *) echo 'Usage: serve or --version' >&2; exit 64 ;;
esac
