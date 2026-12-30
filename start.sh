#!/bin/sh
# Starts the sandbox: creates its secrets once, migrates, sets up the sample
# tenant, people, projects and keys once, prints the keys, then serves.
set -eu

state=${SANDBOX_STATE:-/var/lib/sandbox}
policies=${SANDBOX_POLICIES:-/sandbox/policies}
issuer=${SANDBOX_OIDC_ISSUER:-http://127.0.0.1:5556/dex}

if [ ! -f "$state/secrets.env" ]; then
  key() { head -c 32 /dev/urandom | base64 | tr -d '\n'; }
  (umask 077; printf 'VIDIMUS_MASTER_KEY=%s\nVIDIMUS_SESSION_KEY=%s\n' "$(key)" "$(key)" > "$state/secrets.env")
fi
set -a; . "$state/secrets.env"; set +a

secret() { sed -n 's/^secret, shown once: //p'; }

project() {
  vidimus projects create "$1" --display-name "$2" >/dev/null
  vidimus action-types put --project "$1" --file "$policies/$1/action-type.json" >/dev/null
  if [ -f "$policies/$1/approval-set.json" ]; then
    vidimus approval-sets put --project "$1" --key "$3" --file "$policies/$1/approval-set.json" >/dev/null
  fi
  vidimus policy publish --project "$1" --key "$4" --file "$policies/$1/policy.json" >/dev/null
  maker=$(vidimus keys create --project "$1" --scopes requests:write,requests:read | secret)
  executor=$(vidimus keys create --project "$1" --scopes tokens:issue,tokens:consume,requests:read | secret)
  printf '%s_MAKER_KEY=%s\n%s_EXECUTOR_KEY=%s\n' "$5" "$maker" "$5" "$executor" >> "$state/keys.env.new"
}

seed() {
  trap 'echo "sandbox: setup failed; run: docker compose down -v, then start again" >&2' EXIT
  vidimus init --tenant acme --display-name Acme >/dev/null
  VIDIMUS_OIDC_CLIENT_SECRET=vidimus-dev-secret vidimus oidc set --issuer "$issuer" \
    --client-id vidimus-ui --cli-client-id vidimus-cli --external-id-claim email >/dev/null
  # Dex derives the subject from the user id in dex.yaml and its local connector.
  vidimus identities put --external-id maker@example.com --display-name "Maker" \
    --oidc-issuer "$issuer" --oidc-subject CiQ3YjFmOWY1YS0wMDAxLTRjOGItOWYwZS0wMDAwMDAwMDAwMDESBWxvY2Fs >/dev/null
  vidimus identities put --external-id checker1@example.com --display-name "Checker One" \
    --oidc-issuer "$issuer" --oidc-subject CiQ3YjFmOWY1YS0wMDAyLTRjOGItOWYwZS0wMDAwMDAwMDAwMDISBWxvY2Fs >/dev/null
  vidimus identities put --external-id checker2@example.com --display-name "Checker Two" \
    --oidc-issuer "$issuer" --oidc-subject CiQ3YjFmOWY1YS0wMDAzLTRjOGItOWYwZS0wMDAwMDAwMDAwMDMSBWxvY2Fs >/dev/null
  (umask 077; : > "$state/keys.env.new")
  project hello "Hello world" one-approver hello-world HELLO
  project payments "Payments" "" quickstart PAYMENTS
  mv "$state/keys.env.new" "$state/keys.env"
  trap - EXIT
}

vidimus migrate >/dev/null
if [ ! -f "$state/keys.env" ]; then
  seed
fi
. "$state/keys.env"

cat <<TEXT

Vidimus sandbox: $VIDIMUS_PUBLIC_URL

Sign in at $VIDIMUS_PUBLIC_URL/ui. Every password is "password".
  maker@example.com      the person who asks
  checker1@example.com   the first approver
  checker2@example.com   the second approver

Project hello, one approval:
  export VIDIMUS_MAKER_KEY=$HELLO_MAKER_KEY
  export VIDIMUS_EXECUTOR_KEY=$HELLO_EXECUTOR_KEY

Project payments, two approvals:
  export VIDIMUS_MAKER_KEY=$PAYMENTS_MAKER_KEY
  export VIDIMUS_EXECUTOR_KEY=$PAYMENTS_EXECUTOR_KEY

TEXT

exec vidimus serve
