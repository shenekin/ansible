# User Guideline

## 1. Project overview

This project separates Windows and Linux inventory, credentials, connection
settings, operation parameters, playbooks, roles, and reports. It supports
status checks, shutdown, restart, and startup availability verification.

No playbook physically starts a powered-off server. Startup verification only
checks for availability after a server has been started through an approved
out-of-band or virtualization control system.

## 2. Directory structure

- `inventory/windows/hosts.yml`: Windows hosts
- `inventory/linux/hosts.yml`: Linux hosts
- `config/windows/`: Windows connection, operation, and credential templates
- `config/linux/`: Linux connection, operation, and credential templates
- `playbooks/windows/`: Windows operations
- `playbooks/linux/`: Linux operations
- `roles/`: reusable role entry points
- `logs/windows/` and `logs/linux/`: execution reports
- `scripts/`: reserved location for approved helper scripts

## 3. Prerequisites

On the Ansible control node, install:

- Ansible Core
- Python 3
- OpenSSH for Linux hosts
- WinRM network access for Windows hosts
- The `ansible.windows` collection

Install the Windows collection with:

```bash
ansible-galaxy collection install ansible.windows
```

## 4. Ansible installation

Example installation using a virtual environment:

```bash
python3 -m venv ~/ansible-env
source ~/ansible-env/bin/activate
python3 -m pip install ansible-core
```

Verify the installation:

```bash
ansible --version
```

Run commands from this project directory.

## 5. Windows WinRM configuration

Configure WinRM on each target:

```powershell
winrm quickconfig -quiet
winrm set winrm/config/service/auth '@{Negotiate="true"}'
winrm set winrm/config/service/auth '@{CredSSP="false"}'
Enable-PSRemoting -Force
```

For HTTPS, configure a valid certificate and set
`ansible_winrm_server_cert_validation` to `validate`. Configure NTLM or another
transport consistently in `config/windows/connection.yml`.

The firewall must allow TCP 5985 for HTTP or TCP 5986 for HTTPS.

## 6. Linux SSH configuration

Create a dedicated SSH account or approved service account. Provide access by
SSH key and restrict privilege escalation to required power operations:

```bash
sudo visudo
```

Example SSH key distribution:

```bash
ssh-copy-id <user>@<host-ip>
```

The account needs permission to execute shutdown/reboot operations. Prefer SSH
keys over passwords.

## 7. Configure host addresses

Update the appropriate inventory:

- `inventory/windows/hosts.yml`
- `inventory/linux/hosts.yml`

Set `ansible_host` to the real IP address. Host names do not need to match DNS
names.

## 8. Configure usernames

Copy the Vault example:

```bash
cp config/windows/vault.yml.example config/windows/vault.yml
cp config/linux/vault.yml.example config/linux/vault.yml
```

Set `vault_windows_username` and `vault_linux_username`, but do not commit the
result or provide real credentials in command-line history.

## 9. Configure encrypted passwords

Replace placeholders in the copied Vault files, then encrypt them:

```bash
ansible-vault encrypt config/windows/vault.yml
ansible-vault encrypt config/linux/vault.yml
```

Do not store plaintext credentials in inventory or ordinary configuration.

## 10. How to use Ansible Vault

Run a playbook and enter the Vault password interactively:

```bash
ansible-playbook -i inventory/windows/hosts.yml \
  playbooks/windows/check_status.yml \
  --extra-vars "@config/windows/vault.yml" \
  --ask-vault-pass
```

View or edit an encrypted file:

```bash
ansible-vault view config/windows/vault.yml
ansible-vault edit config/windows/vault.yml
```

The status playbooks do not require credentials, but connection variables may
still reference Vault variables. Supply the corresponding Vault file when
using real credentials.

## 11. Configure shutdown parameters

Edit:

- `config/windows/shutdown.yml`
- `config/linux/shutdown.yml`

Relevant values include shutdown timeout, startup timeout, connection timeout,
force behavior, confirmation requirements, and delay.

Keep `force_shutdown: false` and `confirmation_required: true` in production.

## 12. Status checks

Windows:

```bash
ansible-playbook -i inventory/windows/hosts.yml \
  playbooks/windows/check_status.yml
```

Linux:

```bash
ansible-playbook -i inventory/linux/hosts.yml \
  playbooks/linux/check_status.yml
```

## 13. Shutdown operations

Windows:

```bash
ansible-playbook -i inventory/windows/hosts.yml \
  playbooks/windows/shutdown.yml \
  --limit win01 \
  --extra-vars "@config/windows/vault.yml" \
  --extra-vars "confirm_power_operation=true operation_confirmation=shutdown" \
  --ask-vault-pass
```

Linux:

```bash
ansible-playbook -i inventory/linux/hosts.yml \
  playbooks/linux/shutdown.yml \
  --limit linux01 \
  --extra-vars "@config/linux/vault.yml" \
  --extra-vars "confirm_power_operation=true operation_confirmation=shutdown" \
  --ask-vault-pass
```

Every shutdown still requires the interactive typed confirmation.

## 14. Restart operations

Windows:

```bash
ansible-playbook -i inventory/windows/hosts.yml \
  playbooks/windows/restart.yml \
  --limit win01 \
  --extra-vars "@config/windows/vault.yml" \
  --extra-vars "confirm_power_operation=true operation_confirmation=restart" \
  --ask-vault-pass
```

Linux:

```bash
ansible-playbook -i inventory/linux/hosts.yml \
  playbooks/linux/restart.yml \
  --limit linux01 \
  --extra-vars "@config/linux/vault.yml" \
  --extra-vars "confirm_power_operation=true operation_confirmation=restart" \
  --ask-vault-pass
```

## 15. Verify availability after startup

Windows:

```bash
ansible-playbook -i inventory/windows/hosts.yml \
  playbooks/windows/startup_check.yml \
  --limit win01 \
  --extra-vars "@config/windows/vault.yml" \
  --ask-vault-pass
```

Linux:

```bash
ansible-playbook -i inventory/linux/hosts.yml \
  playbooks/linux/startup_check.yml \
  --limit linux01 \
  --extra-vars "@config/linux/vault.yml" \
  --ask-vault-pass
```

## 16. Individual hosts

Use `--limit <host-name>` to target one host.

## 17. Multiple hosts

Use a comma-separated limit for several hosts:

```bash
--limit linux01,linux02
```

Use `--limit linux_servers` for a group. For production, always list the exact
target hosts and never operate against the entire inventory unless explicitly
approved.

## 18. Troubleshooting

Linux diagnostics:

```bash
ansible linux01 -i inventory/linux/hosts.yml -m ansible.builtin.ping -vvv
ansible-inventory -i inventory/linux/hosts.yml --graph
```

Windows diagnostics:

```bash
ansible win01 -i inventory/windows/hosts.yml \
  -m ansible.windows.win_ping -vvv
```

Check IP routing, firewall rules, WinRM listeners, SSH listeners, private keys,
Vault variables, DNS, username, and privilege escalation.

## 19. Execution logs

Shutdown requests are written to:

- `logs/windows/<hostname>-shutdown.txt`
- `logs/linux/<hostname>-shutdown.txt`

Ansible's general callback log is written to `logs/ansible.log` according to
`ansible.cfg`.

## 20. Security recommendations

- Use dedicated least-privilege accounts.
- Encrypt credentials with Ansible Vault.
- Restrict access to the project and log directory.
- Never share Vault passwords in tickets or chat.
- Require maintenance approval and change records.
- Use serial execution for batches.
- Exclude critical hosts or place them in a separate explicit group.
- Test first with status checks and `--check` where supported.
- Back up critical systems before restart or shutdown.

## Testing and syntax validation

Validate inventory:

```bash
ansible-inventory -i inventory/windows/hosts.yml --graph
ansible-inventory -i inventory/linux/hosts.yml --graph
```

Validate playbook syntax:

```bash
ansible-playbook -i inventory/windows/hosts.yml \
  playbooks/windows/check_status.yml --syntax-check

ansible-playbook -i inventory/linux/hosts.yml \
  playbooks/linux/check_status.yml --syntax-check
```

Safety test: run shutdown or restart playbooks with confirmation variables
omitted. They must fail before any power operation.
