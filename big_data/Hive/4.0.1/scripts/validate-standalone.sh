#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
ansible-playbook -i inventory/standalone/hosts.ini playbooks/standalone/validate.yml "$@"
