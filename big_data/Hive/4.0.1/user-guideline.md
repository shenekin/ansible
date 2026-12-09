# Hive Deployment User Guidelines

## Network planning

Replace the example addresses in both inventory files. Allow inbound access to:

- HiveServer2: TCP 10000
- HiveServer2 HTTP transport: TCP 10001
- Hive Metastore: TCP 9083
- PostgreSQL: TCP 5432
- HAProxy frontend: TCP 10000

## Security

- Always encrypt `user-secrets.yml` with Ansible Vault.
- Do not commit real database passwords.
- Restrict PostgreSQL access to Hive and HAProxy host networks.
- Use TLS and Kerberos for production authentication instead of `NOSASL`.

## Inventory

The standalone inventory uses one Hive host. The HA inventory separately
identifies Metastore, HiveServer2, PostgreSQL, and load-balancer hosts.

## Before deployment

Confirm Java 17 and Hadoop 3.x are installed at the paths in `group_vars`.
Confirm HDFS is reachable and the warehouse directory exists.

