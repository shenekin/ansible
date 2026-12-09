# Apache Hive 4.0.1 Ansible Automation

This project deploys Apache Hive 4.0.1 in either standalone or high-availability mode.

## Prerequisites

- Ubuntu 22.04 or 24.04 managed hosts
- Ansible 2.15 or newer
- SSH access with privilege escalation
- Hadoop 3.x client installed at `/opt/hadoop/current`
- PostgreSQL network access
- Java 17

Install collections:

```sh
ansible-galaxy collection install -r requirements.yml
```

## Standalone deployment

1. Update `inventory/standalone/hosts.ini`.
2. Update `user-config/standalone/user-config.yml`.
3. Replace the database secret and encrypt the secret file:

```sh
ansible-vault encrypt user-config/standalone/user-secrets.yml
```

4. Run:

```sh
./scripts/deploy-standalone.sh
```

## HA deployment

1. Update `inventory/ha/hosts.ini`.
2. Update `user-config/ha/user-config.yml`.
3. Encrypt `user-config/ha/user-secrets.yml`.
4. Run:

```sh
./scripts/deploy-ha.sh
```

## Operations

- Standalone validation: `./scripts/validate-standalone.sh`
- HA validation: `./scripts/validate-ha.sh`
- Stop standalone: `ansible-playbook -i inventory/standalone/hosts.ini playbooks/standalone/stop.yml --ask-vault-pass`
- Stop HA: `ansible-playbook -i inventory/ha/hosts.ini playbooks/ha/stop.yml --ask-vault-pass`
- HA failover test: `ansible-playbook -i inventory/ha/hosts.ini playbooks/ha/failover-test.yml --ask-vault-pass`

