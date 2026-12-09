#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
ansible-galaxy collection install -r requirements.yml
ansible-playbook -i inventory/ha/hosts.ini playbooks/ha/site.yml \
  --ask-vault-pass "$@"
