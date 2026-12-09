# PostgreSQL 17.x Ansible Automation

This project provides separate Ansible configurations for:

1. A single PostgreSQL 17.x server.
2. A high-availability PostgreSQL 17.x cluster.

The standalone and high-availability configurations must not be merged.
Use only the matching inventory, user configuration, secrets template, and
playbook group.

## Default architecture

### Standalone

- 1 PostgreSQL server
- PostgreSQL 17.x
- Ubuntu 24.04 deployment playbook
- No automatic database failover
- Backup and monitoring automation are not included in the standalone
  deployment playbook yet

### High availability

- Default: 3 PostgreSQL nodes
- Number of nodes is user configurable
- PostgreSQL-native synchronous streaming replication
- One configured primary and two or more standbys
- Manual promotion only; no automatic failover or client endpoint management
- No Patroni, etcd, HAProxy, Keepalived, proxy, or VIP is installed

Applications must connect to the current primary using a routing mechanism
managed outside this project. Promotion requires fencing the old primary.
Synchronous writes may block when the configured synchronous standby count
cannot be met; this favors durability over write availability.
Replication-slot WAL retention is capped at 10 GB by default; size this limit
for disk capacity and expected replica outages.

## Directory structure

```text
README.md
user-guideline.md
ansible.cfg
requirements.yml
inventory/
  standalone/hosts.ini
  ha/hosts.ini
templates/
  pgpass.j2
user-config/
  standalone/
    user-config.yml
    user-secrets.yml.example
  ha/
    user-config.yml
    user-secrets.yml.example
prompts/
  standalone.md
  ha.md
playbooks/
  deploy-single.yml
  deploy-ha.yml
  cluster-status.yml
  promote-replica.yml
  validate-single.yml
  validate-ha.yml
```

## Quick start

Install required collections:

```bash
ansible-galaxy collection install -r requirements.yml
```

Review and complete the standalone or HA user configuration:

```text
user-config/standalone/
user-config/ha/
```

Validate a standalone configuration:

```bash
ansible-playbook -i inventory/standalone/hosts.ini \
  playbooks/validate-single.yml
```

Deploy standalone PostgreSQL 17.x on Ubuntu 24.04:

```bash
ansible-playbook -i inventory/standalone/hosts.ini \
  playbooks/deploy-single.yml --ask-vault-pass
```

Validate an HA configuration:

```bash
ansible-playbook -i inventory/ha/hosts.ini \
  playbooks/validate-ha.yml
```

Deploy PostgreSQL-native HA on all configured dedicated nodes:

```bash
ansible-playbook -i inventory/ha/hosts.ini \
  playbooks/deploy-ha.yml --ask-vault-pass
```

Show node roles and streaming status:

```bash
ansible-playbook -i inventory/ha/hosts.ini \
  playbooks/cluster-status.yml
```

See `user-guideline.md` for the complete configuration and deployment process.
