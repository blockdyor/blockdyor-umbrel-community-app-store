#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

: "${TOR_CONTROL_PASSWORD:?Tor control password is required}"
: "${BITCOIND_IP:?Bitcoin address is required}"
RPC_PORT="${RPC_PORT:-8332}"
ELECTRUM_PORT="${ELECTRUM_PORT:-50003}"
[[ "$TOR_CONTROL_PASSWORD" =~ ^[a-zA-Z0-9]+$ ]] || exit 1
[[ "$BITCOIND_IP" =~ ^[0-9.]+$ ]] || exit 1
[[ "$RPC_PORT" =~ ^[0-9]+$ ]] || exit 1
[[ "$ELECTRUM_PORT" =~ ^[0-9]+$ ]] || exit 1

mkdir -p /data/tor
chmod 700 /data/tor
hash=$(tor --hash-password "$TOR_CONTROL_PASSWORD" | tail -n 1)
[[ "$hash" == 16:* ]] || exit 1
cat > /tmp/roots-torrc <<EOF
DataDirectory /data/tor
SocksPort 0.0.0.0:9050
ControlPort 0.0.0.0:9051
CookieAuthentication 0
HashedControlPassword $hash
Log notice stdout
HiddenServiceDir /data/tor/p2p
HiddenServicePort 8333 $BITCOIND_IP:8334
HiddenServiceDir /data/tor/rpc
HiddenServicePort 8332 $BITCOIND_IP:$RPC_PORT
HiddenServiceDir /data/tor/electrum
HiddenServicePort 50001 $BITCOIND_IP:$ELECTRUM_PORT
EOF
# Only this subtree is mounted read-only by the app. Keep identity keys private to Tor.
if [[ "${EXPORT_ONION_HOSTNAMES:-}" == 1 ]]; then
	mkdir -p /data/tor/public/{p2p,rpc,electrum}
	(
		for kind in p2p rpc electrum; do
			source_file="/data/tor/$kind/hostname"
			destination="/data/tor/public/$kind/hostname"
			while [[ ! -s "$source_file" ]]; do sleep 1; done
			read -r hostname < "$source_file"
			[[ "$hostname" =~ ^[a-z2-7]{56}\.onion$ ]] || exit 1
			printf '%s\n' "$hostname" > "$destination.tmp"
			mv "$destination.tmp" "$destination"
		done
	) &
fi
exec tor -f /tmp/roots-torrc
