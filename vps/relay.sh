#!/usr/bin/env bash
# Relay: SSH from GitHub Actions runner to the VPS and run remote phases.
set -uo pipefail
MODE="${1:-recon}"
HOST="82.70.211.160"

echo "== relay: mode=${MODE} =="
mkdir -p /tmp/vpskey
printf '%s\n' "$VPS_KEY" > /tmp/vpskey/key
chmod 600 /tmp/vpskey/key

SSH="ssh -i /tmp/vpskey/key -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=20 -o ServerAliveInterval=15"

VPS_USER=""
for u in root ubuntu opc; do
  if $SSH -o BatchMode=yes "${u}@${HOST}" true 2>/dev/null; then
    VPS_USER="$u"
    break
  fi
done
if [ -z "$VPS_USER" ]; then
  echo "RESULT: NO_SSH_LOGIN (tried root, ubuntu, opc)"
  exit 42
fi
echo "logging in as: ${VPS_USER}"

{
  printf 'export DISCORD_TOKEN=%q\n' "$DISCORD_TOKEN"
  printf 'export OC_KEY=%q\n' "$OC_KEY"
  printf 'MODE=%q\n' "$MODE"
  cat vps/remote.sh
} | $SSH "${VPS_USER}@${HOST}" 'bash -s'
rc=$?
echo "RESULT: REMOTE_EXIT_${rc}"
exit $rc
