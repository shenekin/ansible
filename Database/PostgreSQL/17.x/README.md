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
- PostgreSQL streaming replication
- Patroni for cluster state and automatic failover
- etcd as the distributed configuration store
- HAProxy or a supported load balancer for read/write routing
- Optional replica-only reads

The user must review quorum and network requirements before deployment.
A 3-node database cluster is the default, and 2-node clusters are not
recommended unless quorum dependencies are provided by external etcd nodes.

## Directory structure

```text
README.md
user-guideline.md
ansible.cfg
requirements.yml
inventory/
  standalone/hosts.ini
  ha/hosts.ini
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

See `user-guideline.md` for the complete configuration and deployment process.
