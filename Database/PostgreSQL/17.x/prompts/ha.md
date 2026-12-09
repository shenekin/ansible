# PostgreSQL 17.x High-Availability Implementation Prompt

Use the following prompt in the implementation session:

```text
Implement PostgreSQL 17.x in high-availability mode using Ansible.

Project directory:
C:\dev_workstation\ansible\Database\PostgreSQL\17.x

Use:
- inventory/ha/hosts.ini
- user-config/ha/user-config.yml
- user-config/ha/user-secrets.yml

Do not read, modify, or reuse inventory or user variables from the standalone project.

Target architecture:
- 3 PostgreSQL nodes by default
- A user-configurable positive node count
- PostgreSQL 17.x streaming replication
- Patroni for leader election and failover
- 3-node co-located etcd quorum by default
- HAProxy or a user-specified load balancer
- Optional read-only endpoint

Preflight requirements:
1. Require at least 3 database nodes unless an externally approved quorum is documented.
2. Verify that all node names are unique and resolve consistently.
3. Verify that every node can reach PostgreSQL, Patroni REST API, etcd, and VIP ports.
4. Verify the replication and application CIDRs.
5. Verify time synchronization on every node.
6. Verify storage mounts and available disk capacity.
7. Verify that no standalone PostgreSQL 17.x configuration is installed.
8. Stop and report unresolved placeholders rather than guessing.

Deployment requirements:
1. Support Ubuntu 22.04/24.04 or RHEL-family systems only where explicitly configured.
2. Install PostgreSQL 17.x from the approved vendor repository.
3. Install and configure Patroni and etcd.
4. Bootstrap the first cluster safely and join remaining nodes as replicas.
5. Configure pg_hba.conf with explicit replication and application CIDR rules.
6. Configure synchronous replication conservatively and document failover behavior.
7. Use Ansible Vault for PostgreSQL, Patroni, replication, rewind, monitoring, and etcd secrets.
8. Configure TLS certificates and certificate paths when supplied.
9. Configure the user-specified VIP or load balancer safely.
10. Configure rolling updates and rolling restarts with max_unavailable: 1.
11. Configure backup service and schedules only on approved nodes.
12. Never expose secrets in logs or debug output.
13. Preserve existing cluster state unless destructive replacement is explicitly approved.

Operational requirements:
1. Provide cluster status, leader, replica, lag, and health playbooks.
2. Provide a rolling restart playbook.
3. Provide a controlled switchover playbook requiring explicit confirmation.
4. Provide a failover test playbook that is disabled by default.
5. Stop failover testing if any node is unhealthy or quorum is unavailable.
6. Provide etcd member and cluster health validation.
7. Provide syntax-check and check-mode support.

Deliver:
- inventory validation
- preflight tasks
- PostgreSQL and Patroni tasks
- etcd tasks
- load-balancer tasks
- firewall tasks
- backup and monitoring tasks
- operational playbooks
- rollback or pause instructions
- English documentation

Do not assume that automatic failover is appropriate for every workload.
Require explicit user confirmation for switchover and failover tests.
```
