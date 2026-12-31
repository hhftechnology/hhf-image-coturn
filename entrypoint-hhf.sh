#!/bin/sh
set -eu
case "$*" in
  --version) exec /usr/bin/turnserver --version ;;
  serve)
    test -r /etc/coturn/hhf.conf && test -s /etc/coturn/hhf.conf || {
        echo 'A nonempty readable /etc/coturn/hhf.conf is required; service refused.' >&2
        exit 64
    }
    exec /usr/bin/turnserver -c /etc/coturn/hhf.conf
    ;;
  *) echo 'Usage: serve or --version' >&2; exit 64 ;;
esac
