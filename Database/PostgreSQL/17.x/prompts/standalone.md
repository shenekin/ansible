# Standalone PostgreSQL 17.x Implementation Prompt

Use the following prompt in the implementation session:

```text
Implement PostgreSQL 17.x in standalone mode using Ansible.

Project directory:
C:\dev_workstation\ansible\Database\PostgreSQL\17.x

Use:
- inventory/standalone/hosts.ini
- user-config/standalone/user-config.yml
- user-config/standalone/user-secrets.yml

Do not read, modify, or reuse inventory or user variables from the HA project.

Requirements:
1. Support Ubuntu 22.04/24.04 or RHEL-family systems where explicitly configured.
2. Install PostgreSQL 17.x only from the approved vendor repository.
3. Create or validate the PostgreSQL system user and service.
4. Configure data, WAL, log, socket, listen address, and port settings.
5. Restrict PostgreSQL and SSH firewall access to approved CIDRs.
6. Create a dedicated application role and database only if values are supplied.
7. Use an encrypted Ansible Vault secrets file for passwords.
8. Configure pg_hba.conf using explicit CIDR rules; never use trust.
9. Configure backups, retention, and scheduling when enabled.
10. Configure the PostgreSQL exporter and monitoring endpoints when enabled.
11. Run preflight checks before package installation or service changes.
12. Use idempotent tasks and tags.
13. Provide check mode and syntax-check support.
14. Never expose secrets in logs or debug output.
15. Validate service health, PostgreSQL version, connectivity, and listening ports.
16. Preserve existing configuration and data unless the user explicitly approves replacement.

Deliver:
- inventory validation
- package and repository tasks
- PostgreSQL configuration tasks
- firewall tasks
- backup tasks
- monitoring tasks
- database validation tasks
- deployment, validation, stop, and status playbooks
- English documentation

Do not deploy HA components in standalone mode.
Stop and report any unresolved placeholder or unsupported operating-system value.
```
