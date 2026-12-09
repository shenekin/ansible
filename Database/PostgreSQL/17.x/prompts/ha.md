# PostgreSQL 17.x Native High-Availability Design

This project configures PostgreSQL native streaming replication only.
It must not install or configure Patroni, etcd, HAProxy, Keepalived, a virtual
IP, a monitoring exporter, or a backup product.

Use the isolated HA paths:

- `inventory/ha/hosts.ini`
- `user-config/ha/user-config.yml`
- `user-config/ha/user-secrets.yml`

Default topology is one primary and two standbys, with one synchronous standby
required at a time. The number of nodes is configurable, with at least three
required for the provided topology.
Promotion is manual and requires the old primary to be fenced. Applications
must use their existing connection-routing or service-discovery mechanism.
