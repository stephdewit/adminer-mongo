#!/bin/sh
# Checks that an image of adminer-mongo can browse a MongoDB server: starts it
# next to a throwaway MongoDB, then logs in through the web form.
#
# Usage: scripts/smoke-test.sh IMAGE
#
# DOCKER names the container CLI (default: docker; podman works too).
set -eu

image=$1
docker=${DOCKER:-docker}
port=${PORT:-18080}
name=adminer-mongo-smoke-$$
cookies=$(mktemp)

cleanup() {
	$docker rm -f "$name-app" "$name-db" >/dev/null 2>&1 || true
	$docker network rm "$name" >/dev/null 2>&1 || true
	rm -f "$cookies"
}
trap cleanup EXIT

fail() {
	echo "FAIL: $*" >&2
	exit 1
}

echo "PHP has the mongodb extension"
$docker run --rm --entrypoint php "$image" -m | grep -qx mongodb \
	|| fail "mongodb is not in php -m"

$docker network create "$name" >/dev/null
# Adminer refuses to log in without a password.
$docker run -d --name "$name-db" --network "$name" --network-alias mongo \
	-e MONGO_INITDB_ROOT_USERNAME=root -e MONGO_INITDB_ROOT_PASSWORD=smoke \
	docker.io/library/mongo:8 >/dev/null
$docker run -d --name "$name-app" --network "$name" -p "127.0.0.1:$port:8080" \
	"$image" >/dev/null

url=http://127.0.0.1:$port/
for _ in $(seq 30); do
	curl -fsS -o /dev/null "$url" 2>/dev/null && break
	sleep 1
done

echo "The login form offers MongoDB"
form=$(curl -fsS -c "$cookies" "$url")
case $form in
*'<option value="mongo"'*) ;;
*) fail "no mongo option in the login form" ;;
esac

echo "Logging in to MongoDB lists its databases"
token=$(printf '%s\n' "$form" | sed -n "s/.*name='token' value='\([^']*\)'.*/\1/p" | head -n 1)
[ -n "$token" ] || fail "no token in the login form"
# MongoDB can take a moment to accept connections: retry the login.
for _ in $(seq 30); do
	# Adminer answers a failed login with 403: keep going and retry.
	page=$(curl -sS -L -b "$cookies" -c "$cookies" "$url" \
		--data-urlencode "token=$token" \
		--data-urlencode 'auth[driver]=mongo' \
		--data-urlencode 'auth[server]=mongo' \
		--data-urlencode 'auth[username]=root' \
		--data-urlencode 'auth[password]=smoke' \
		--data-urlencode 'auth[db]=')
	case $page in
	*'Fatal error'*) fail "PHP error: $(printf '%s' "$page" | sed 's/<[^>]*>//g' | grep -m 1 'Fatal error')" ;;
	*'db=admin'*) echo "OK"; exit 0 ;;
	esac
	sleep 1
done
fail "the admin database is not listed after logging in"
