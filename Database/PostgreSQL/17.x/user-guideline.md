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

The default HA cluster size is 3 nodes. The client may change `node_count`
and the node name/address lists together.

1. Edit `inventory/ha/hosts.ini`.
2. Replace the three example addresses or add/remove nodes deliberately.
3. Set matching values in `user-config/ha/user-config.yml`.
4. Copy `user-config/ha/user-secrets.yml.example`:

```bash
cp user-config/ha/user-secrets.yml.example \
  user-config/ha/user-secrets.yml
```

5. Replace every password placeholder.
6. Encrypt the secrets file:

```bash
ansible-vault encrypt user-config/ha/user-secrets.yml
```

Do not deploy a 2-node database cluster without an independently maintained,
approved quorum design.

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

- Cluster name and Patroni scope
- Node count
- Every node name and IP address
- Application and replication CIDRs
- Inter-node CIDR
- Etcd architecture and addresses
- PostgreSQL memory settings
- Synchronous replication policy
- VIP or load-balancer settings
- Data and backup storage paths
- Backup and monitoring policies
- Vault passwords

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
| PostgreSQL | 5432 |
| Patroni REST API | 8008 |
| etcd client | 2379 |
| etcd peer | 2380 |
| PostgreSQL exporter | 9187 |
| Optional read-only route | 5433 |

Adapt firewall rules for externally managed load balancers and monitoring
systems.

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
  playbooks/validate-ha.yml \
  --extra-vars "@user-config/ha/user-config.yml" \
  --extra-vars "@user-config/ha/user-secrets.yml" \
  --ask-vault-pass
```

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
- Run HA changes serially to keep quorum available.
- Never run a complete inventory shutdown.
- Require explicit confirmation for restart, switchover, failover, or
  destructive data operations.
- Take and verify backups before upgrades or migrations.
- Test access through the application VIP or load balancer.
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
