# PostgreSQL 17.x User Guideline

## 1. Choose a deployment mode

Choose only one mode:

- Standalone: `inventory/standalone/` and `user-config/standalone/`
- High availability: `inventory/ha/` and `user-config/ha/`

Do not copy standalone values into HA variables or HA values into standalone
variables. Standalone and HA inventory files are intentionally separate.

## 2. Prepare the Ansible control node

Install Ansible Core and Python 3, then install collections:

```bash
ansible-galaxy collection install -r requirements.yml
```

Verify Ansible:

```bash
ansible --version
ansible-inventory -i inventory/standalone/hosts.ini --graph
ansible-inventory -i inventory/ha/hosts.ini --graph
```

## 3. Configure standalone deployment

1. Edit `inventory/standalone/hosts.ini`.
2. Set the real server address and SSH username.
3. Confirm the target is Ubuntu 24.04.
4. Review `user-config/standalone/user-config.yml`, especially the application
   network CIDR and PostgreSQL memory settings. The playbook uses the standard
   PostgreSQL data directory and does not configure custom disks or backups.
5. Copy `user-config/standalone/user-secrets.yml.example`:

```bash
cp user-config/standalone/user-secrets.yml.example \
  user-config/standalone/user-secrets.yml
```

6. Generate a strong PostgreSQL administrator password and replace its
   placeholder.
7. Encrypt the secrets file:

```bash
ansible-vault encrypt user-config/standalone/user-secrets.yml
```

The standalone deployment playbook installs PostgreSQL 17 from the official
PostgreSQL Global Development Group APT repository, configures the listener and
application CIDR, sets the administrator password, and verifies the server
version. The configured data directory must remain
`/var/lib/postgresql/17/main`; custom data-directory migration is not performed.

## 4. Configure HA deployment

The HA playbooks configure PostgreSQL-native synchronous streaming replication
only. They do not install Patroni, etcd, HAProxy, Keepalived, a VIP, monitoring,
or backup software. Failover is manual.

Use fresh, dedicated Ubuntu 24.04 hosts. Do not reuse the working standalone
server: this playbook refuses to adopt existing PostgreSQL data.

1. Edit `inventory/ha/hosts.ini` and set the three node IP addresses and SSH
   username.
2. Edit `user-config/ha/user-config.yml`. Keep `cluster.node_names`,
   `cluster.node_addresses`, `cluster.replication_names`, and inventory hosts
   synchronized. Set `cluster.primary_node` to the initial primary.
3. Set the real application and inter-node replication CIDRs. The default
   topology is one primary and two standbys.
4. Copy `user-config/ha/user-secrets.yml.example`:

```bash
cp user-config/ha/user-secrets.yml.example \
  user-config/ha/user-secrets.yml
```

5. Set quoted passwords of at least 20 characters. The replication password
   must not contain `:` or `\` because PostgreSQL reads it from `.pgpass`.
6. Encrypt the HA secrets file:

```bash
ansible-vault encrypt user-config/ha/user-secrets.yml
```

The deployment uses PostgreSQL 17 packages from the PostgreSQL Global
Development Group APT repository. The generated Ubuntu package cluster on each
new standby is preserved in a sibling `.pre-native-ha-*` directory before
`pg_basebackup` seeds it. Existing non-project PostgreSQL configurations or
data cause preflight to stop; no existing data is adopted or deleted.

## 5. Required standalone values

Complete these values before syntax or deployment execution:

- Ubuntu 24.04
- Server hostname and IP address
- SSH username
- Application network CIDR
- PostgreSQL memory settings
- Encrypted PostgreSQL administrator password

The current deployment playbook uses `/var/lib/postgresql/17/main` and does
not configure custom storage, backups, or monitoring.

## 6. Required HA values

Complete these values before syntax or deployment execution:

- Ubuntu 24.04 on every database node
- Node count
- Initial primary name
- Every node name and IP address in both inventory and user configuration
- A unique PostgreSQL replication application name for every node
- Application and replication CIDRs
- PostgreSQL memory settings
- WAL retention limits sized for disk capacity and expected replica outages
- A synchronous standby count no greater than `node_count - 2`, so one
  standby remains available after promotion
- Encrypted PostgreSQL administrator and replication passwords

The current HA playbooks use `/var/lib/postgresql/17/main`. They do not
configure custom storage, backups, monitoring, a firewall, a client VIP, or
automatic failover. With synchronous replication enabled, writes can block if
the configured number of synchronous standbys is unavailable; this favors
durability over write availability.
The HA configuration caps replication-slot WAL retention at 10 GB by default.
Adjust `postgresql.max_slot_wal_keep_size` for the workload, free disk space,
and expected replica outage duration. If a standby falls behind beyond this
limit, it may need to be rebuilt from a fresh base backup.

## 7. Network ports

Typical standalone requirements:

| Service | TCP port |
|---|---|
| SSH | 22 |
| PostgreSQL | 5432 |
| PostgreSQL exporter | 9187 |

Typical HA requirements:

| Service | TCP port |
|---|---|
| SSH | 22 |
| PostgreSQL client connections | 5432 |
| PostgreSQL streaming replication between nodes | 5432 |

Configure the host or network firewall outside this project. Allow SSH only
from the Ansible control node, PostgreSQL from approved application CIDRs, and
inter-node PostgreSQL traffic from the replication CIDR. No non-PostgreSQL
service ports are opened by these playbooks.

## 8. Validate configuration

Standalone configuration validation:

```bash
ansible-playbook -i inventory/standalone/hosts.ini \
  playbooks/validate-single.yml \
  --extra-vars "@user-config/standalone/user-config.yml" \
  --extra-vars "@user-config/standalone/user-secrets.yml" \
  --ask-vault-pass
```

Deploy standalone PostgreSQL 17 on the one configured host:

```bash
ansible-playbook -i inventory/standalone/hosts.ini \
  playbooks/deploy-single.yml --limit pg-single --ask-vault-pass
```

Before deployment, verify SSH connectivity and validate the standalone
configuration:

```bash
ansible -i inventory/standalone/hosts.ini pg-single -m ping
ansible-playbook -i inventory/standalone/hosts.ini \
  playbooks/validate-single.yml
ansible-playbook -i inventory/standalone/hosts.ini \
  playbooks/deploy-single.yml --syntax-check --ask-vault-pass
```

HA:

```bash
ansible-playbook -i inventory/ha/hosts.ini \
  playbooks/validate-ha.yml

ansible-playbook -i inventory/ha/hosts.ini \
  playbooks/deploy-ha.yml --syntax-check --ask-vault-pass

ansible -i inventory/ha/hosts.ini postgresql_ha -m ping

ansible-playbook -i inventory/ha/hosts.ini \
  playbooks/deploy-ha.yml --ask-vault-pass

ansible-playbook -i inventory/ha/hosts.ini \
  playbooks/cluster-status.yml
```

The deployment playbook targets the entire configured HA inventory. Do not
use `--limit`; topology validation intentionally requires all nodes.

### Manual failover

PostgreSQL native streaming replication does not automatically promote a
standby. Before promotion, positively fence or power off the old primary to
prevent split brain. Then promote a surviving standby and re-point the other
surviving standby:

```bash
ansible-playbook -i inventory/ha/hosts.ini \
  playbooks/promote-replica.yml \
  --limit pg-ha02,pg-ha03 \
  --extra-vars "confirm_manual_failover=true old_primary_fenced=true failed_primary=pg-ha01 promote_replica=pg-ha02"
```

Replace the example node names. The limit must include every surviving node
and exclude the fenced primary. After promotion, point applications at the new
primary using your externally managed routing mechanism, then update
`cluster.primary_node` in `user-config/ha/user-config.yml`. The old primary
must be rewound or rebuilt as a standby before it can rejoin; this project
does not perform that recovery automatically. The playbook checks every
surviving node before promotion and refuses to proceed if a target is not in
recovery. Select a standby known to have received the latest committed WAL;
promoting an asynchronous or lagging standby can lose committed transactions.
If you cannot establish which standby is current, stop and follow your
organization's data-recovery procedure rather than guessing.

Syntax checks:

```bash
ansible-playbook -i inventory/standalone/hosts.ini \
  playbooks/validate-single.yml --syntax-check

ansible-playbook -i inventory/ha/hosts.ini \
  playbooks/validate-ha.yml --syntax-check
```

## 9. Execution safety

- Run the syntax check and connectivity/configuration validation before a real
  deployment. A fresh-host installation is not fully simulated by Ansible
  check mode.
- The standalone deployment playbook currently targets Ubuntu 24.04 only.
- Use `--limit` for exact host targeting.
- The HA deployment requires the full configured inventory and only targets
  dedicated hosts with no unrelated PostgreSQL data.
- Native HA has no automatic fencing, failover, or client endpoint routing.
- Fence the old primary before running manual promotion.
- Do not restart all PostgreSQL nodes at the same time.
- Take and verify backups before upgrades or migrations.
- Keep a current rollback plan and an approved maintenance window.

## 10. Secret handling

- Never commit plaintext password files.
- Never put passwords in inventory variables or command-line extra-vars.
- Use `ansible-vault encrypt` for each secrets file.
- Restrict file permissions.
- Store Vault passwords in an approved secret manager or protected process.
- Audit who can access inventory and deployment configuration.

## 11. Troubleshooting

Check inventory:

```bash
ansible-inventory -i inventory/standalone/hosts.ini --graph
ansible-inventory -i inventory/ha/hosts.ini --graph
```

Test host connectivity:

```bash
ansible -i inventory/standalone/hosts.ini postgresql_single -m ping
ansible -i inventory/ha/hosts.ini postgresql_ha -m ping
```

Check SSH, sudo, DNS, route, firewall, time synchronization, storage mounts,
disk capacity, Vault credentials, and vendor repository availability.
