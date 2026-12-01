#!/usr/bin/env bash
# Runs on the VPS via stdin. Env: MODE, DISCORD_TOKEN, OC_KEY.
set -uo pipefail

echo "== recon =="
echo "user: $(id)"
echo "host: $(hostname)"
head -3 /etc/os-release
echo "arch: $(uname -m) cpus: $(nproc)"
free -m | head -2
df -h / | tail -1
echo "== existing tools =="
for c in node npm git curl ufw nginx docker; do
  p=$(command -v "$c" 2>/dev/null) && echo "$c -> $p $($c --version 2>/dev/null | head -1)"
done
echo "== openclaw existing? =="
command -v openclaw && openclaw --version 2>/dev/null
ls -la ~/.openclaw 2>/dev/null | head -5

if [ "${MODE:-recon}" = "recon" ]; then
  echo "RECON_DONE"
  exit 0
fi

echo "== verify discord token =="
curl -s -o /tmp/dg.json -w "http:%{http_code}\n" -H "Authorization: Bot ${DISCORD_TOKEN}" https://discord.com/api/v10/users/@me
python3 -c "import json;d=json.load(open('/tmp/dg.json'));print('bot user:',d.get('id'),d.get('username'),'bot:',d.get('bot'))" 2>/dev/null || head -c 200 /tmp/dg.json

echo "== verify opencode key + models =="
curl -s -o /tmp/zen.json -w "http:%{http_code}\n" -H "Authorization: Bearer ${OC_KEY}" https://opencode.ai/zen/v1/models
python3 - <<'PY'
import json
try:
    d=json.load(open('/tmp/zen.json'))
    items=d.get('data',d) if isinstance(d,dict) else d
    ids=[m.get('id') for m in items] if isinstance(items,list) else d
    print('MODELS:', json.dumps(ids))
    print('DEEPSEEK:', [i for i in ids if i and 'deepseek' in i.lower()])
except Exception as e:
    print('zen parse fail:', e, open('/tmp/zen.json').read()[:200])
PY

echo "PHASE1_DONE"
