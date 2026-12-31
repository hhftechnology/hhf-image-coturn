#!/bin/sh
set -eu
test "$#" = 1
image=$1
test "$(docker image inspect --format '{{.Config.User}}' "$image")" = "65534:65533"
safe_run() {
    docker run --rm --read-only --cap-drop ALL --security-opt no-new-privileges "$@"
}
safe_run --network none "$image" --version | grep -Fx '4.19.2'
if safe_run --network none "$image" > /dev/null 2>&1; then
    echo "missing required config unexpectedly accepted" >&2; exit 1
else
    test "$?" -eq 64
fi
suffix=$(od -An -N12 -tx1 /dev/urandom | tr -d ' \n')
name="hhf-coturn-smoke-$suffix"
network= volume= helper= peer= server=
clean() {
    for owned in "$server" "$peer" "$helper"; do
        if [ -n "$owned" ]; then docker rm -fv "$owned" >/dev/null; fi
    done
    if [ -n "$volume" ]; then docker volume rm "$volume" >/dev/null; fi
    if [ -n "$network" ]; then docker network rm "$network" >/dev/null; fi
}
trap clean EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
if docker network inspect "$name" >/dev/null 2>&1 || docker volume inspect "$name-config" >/dev/null 2>&1; then
    echo "test resource collision" >&2; exit 1
fi
network=$(docker network create --internal "$name")
volume=$(docker volume create "$name-config")
# A private fixture volume, not a production secret or publicly deployed config.
helper=$(docker run -d --network none --user 0 --cap-drop ALL --security-opt no-new-privileges --entrypoint /bin/sh -v "$volume:/fixture" "$image" -c 'sleep 120')
docker exec -i "$helper" /bin/sh -ec 'umask 022; cat > /fixture/hhf.conf; chmod 0644 /fixture/hhf.conf; test "$(stat -c "%u:%a" /fixture/hhf.conf)" = "0:644"' < tests/private-smoke.conf
docker exec "$helper" /bin/sh -ec 'printf "\n  no-auth\n" >>/fixture/hhf.conf'
if safe_run --network none -v "$volume:/etc/coturn:ro" "$image" >/dev/null 2>&1; then
    echo 'anonymous config unexpectedly accepted' >&2; exit 1
else
    test "$?" -eq 64
fi
docker exec -i "$helper" /bin/sh -ec 'umask 022; cat > /fixture/hhf.conf; chmod 0644 /fixture/hhf.conf; test "$(stat -c "%u:%a" /fixture/hhf.conf)" = "0:644"' < tests/private-smoke.conf
peer=$(docker run -d --network "$network" --read-only --cap-drop ALL --security-opt no-new-privileges --entrypoint /usr/bin/turnutils_peer "$image" -p 3480)
server=$(docker run -d --network "$network" --read-only --cap-drop ALL --security-opt no-new-privileges --tmpfs /tmp:rw,nosuid,nodev,noexec,mode=1777 -v "$volume:/etc/coturn:ro" "$image")
peer_ip=$(docker inspect "$peer" --format '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}')
server_ip=$(docker inspect "$server" --format '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}')
test -n "$peer_ip" && test -n "$server_ip" && test "$peer_ip" != "$server_ip"
docker exec "$server" /bin/sh -ec 'test "$(id -u):$(id -g)" = "65534:65533"; test -r /etc/coturn/hhf.conf; ! touch /etc/coturn/should-refuse'
stun_ok=false
for trial in 1 2 3 4 5; do
    if output=$(safe_run --network "$network" --entrypoint /usr/bin/turnutils_stunclient "$image" -t 1000 -p 3478 "$server_ip" 2>&1) && printf '%s\n' "$output" | grep -q 'UDP reflexive addr:'; then
        stun_ok=true; break
    fi
    sleep 1
done
test "$stun_ok" = true
echo 'PASS: real UDP STUN binding'
relay=$(safe_run --network "$network" --entrypoint /bin/sh "$image" -c 'timeout -k 2 25 turnutils_uclient -c -n 5 -u hhf-smoke -w synthetic-fixture-only -e "$1" -r 3480 "$2"' -- "$peer_ip" "$server_ip" 2>&1)
printf '%s\n' "$relay" | grep -F 'tot_send_msgs=5, tot_recv_msgs=5'
printf '%s\n' "$relay" | grep -F 'Total lost packets 0 (0.000000%)'
if denied=$(safe_run --network "$network" --entrypoint /bin/sh "$image" -c 'timeout -k 2 25 turnutils_uclient -c -n 2 -u hhf-smoke -w incorrect-fixture -e "$1" -r 3480 "$2"' -- "$peer_ip" "$server_ip" 2>&1); then
    echo 'bad authentication unexpectedly accepted' >&2; exit 1
fi
printf '%s\n' "$denied" | grep -F 'Cannot complete Allocation'
docker logs "$server" 2>&1 | grep 'credentials are incorrect' >/dev/null
echo 'PASS: actual authenticated private UDP TURN echo, wrong credential denied'
