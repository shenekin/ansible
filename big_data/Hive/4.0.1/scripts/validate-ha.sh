#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
ansible-playbook -i inventory/ha/hosts.ini playbooks/ha/validate.yml "$@"
