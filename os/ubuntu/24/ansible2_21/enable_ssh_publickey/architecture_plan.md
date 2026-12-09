# Ubuntu Inter-Node Passwordless SSH Architecture Plan

## 1. Objective

Enable passwordless, public-key SSH access between Ubuntu cluster nodes while retaining a separate, tightly controlled path for Ansible administration.

The design has two independent trust groups:

1. **Control-to-node administration**
   - An administrator on the Ansible control node uses the administrator private key.
   - The matching public key is installed in each managed account's `authorized_keys`.
   - Password authentication may remain temporarily enabled for initial bootstrap and is disabled after key access is verified.

2. **Node-to-node cluster access**
   - Every node generates a unique Ed25519 private/public key pair.
   - Every node is populated with the public keys of all peer nodes.
   - Each node authenticates to peers using its own private key under the same Linux account name.

The private key is never copied or transmitted. Only public keys are distributed.

## 2. Target Architecture

```text
+-------------------------+                 SSH port 22
| Ansible Control Node    |--------------------------------+
|                         |                                |
| administrator key pair  |                                v
+-------------------------+                     +----------------+
                                               | Ubuntu Node A  |
+-------------------------+                     | ubuntu account |
| Administrator laptop    | SSH public key      | .ssh/          |
| optional admin key pair |-------------------->| authorized_keys|
+-------------------------+                     +-------+--------+
                                                        |
                                                        | SSH port 22
                                                        v
                                              +----------------+
                                              | Ubuntu Node B  |
                                              | ubuntu account |
                                              | Node B key pair|
                                              +-------+--------+
                                                        |
                                                        | SSH port 22
                                                        v
                                              +----------------+
                                              | Ubuntu Node C  |
                                              | ubuntu account |
                                              | Node C key pair|
                                              +----------------+

Node A <---------------- mutual SSH mesh ----------------> Node B
Node A <---------------- mutual SSH mesh ----------------> Node C
Node B <---------------- mutual SSH mesh ----------------> Node C
```

The Ansible control node is an orchestration system, not a member of the SSH trust mesh unless explicitly added to the inventory and mesh policy.

## 3. Repository Layout

The implementation should remain under:

```text
os/ubuntu/enable_node_no_password/
├── docs/
│   └── architecture_plan.md
├── inventory.ini
├── ansible.cfg
├── enable_administrator_access.yml
├── build_ssh_mesh.yml
├── verify_ssh_mesh.yml
├── requirements.yml
├── vars/
│   └── ssh.yml
├── files/
│   └── administrator-key.pub
└── templates/
    └── sshd-auth.conf.j2
```

The existing Ubuntu 24.04 implementation may be migrated or reused as the basis for this layout.

## 4. Components

### 4.1 Inventory

The inventory is the authoritative cluster topology.

It must define:

- Every managed node.
- A stable `ansible_host` address reachable from the control node and from peer nodes.
- A common remote Linux account, such as `ubuntu`.
- Optional environment-specific variables for SSH options.

Example:

```ini
[cluster]
node01 ansible_host=10.168.2.54
node02 ansible_host=10.168.2.55
node03 ansible_host=10.168.2.56

[cluster:vars]
ansible_user=ubuntu
```

The same account must exist on every peer and own the generated key pair and `authorized_keys` file.

### 4.2 SSH Server Configuration

The SSH server configuration should:

- Install `openssh-server`.
- Enable and start the `ssh` service.
- Permit public-key authentication.
- Disable direct root login.
- Disable keyboard-interactive authentication unless an independently approved use case requires it.
- Optionally enable password authentication during bootstrap.
- Disable password authentication after key-based access is proven.
- Validate configuration with `sshd -t` before reload or restart.
- Prefer a low-numbered, clearly named file under `/etc/ssh/sshd_config.d/`.

OpenSSH configuration precedence must be verified on every target. Existing cloud-init or vendor configuration snippets may override or be overridden by newly installed settings.

### 4.3 Administrator Public Key

The administrator key is installed from the control node, not generated on or fetched from the cluster.

The playbook should:

- Accept the public key path from a variable.
- Read the public key only on the control node.
- Install it in the managed account's `authorized_keys`.
- Preserve unrelated administrator keys.
- Never copy or store the administrator private key on a node.

Password authentication is a bootstrap mechanism, not a permanent requirement.

### 4.4 Per-Node Key Generation

For each inventory host, Ansible should:

1. Ensure `~/.ssh` exists with mode `0700`.
2. Ensure `~/.ssh/id_ed25519` and `~/.ssh/id_ed25519.pub` exist.
3. Generate an Ed25519 pair only when the private key is absent.
4. Preserve an existing valid key pair.
5. Read the public key into an Ansible fact.
6. Aggregate all node public keys.

The private key must remain local to the node that generated it. The public key may be transferred and stored in peer accounts.

### 4.5 Public-Key Distribution

After all nodes have reported public keys, Ansible should add every public key to every node's `authorized_keys`.

Distribution requirements:

- Use the `ansible.posix.authorized_key` module.
- Do not use exclusive mode unless key cleanup is explicitly required.
- Preserve keys not managed by this playbook.
- Re-run safely and without duplicate entries.
- Use a cluster-specific comment or key option only if future key ownership and revocation require it.

The distribution model is a full mesh. It grants every node account access to every peer account. This is equivalent to a shared trust group and must be limited to trusted cluster nodes.

## 5. Execution Flow

### Phase 1: Bootstrap

1. Confirm inventory hosts and network addresses.
2. Confirm DNS, routing, and firewall access from the control node.
3. Confirm TCP port 22 is reachable on every node.
4. Confirm the remote account exists and can become an administrator.
5. Optionally use SSH password authentication and `--ask-pass`.
6. Optionally use Ansible privilege escalation and `--ask-become-pass`.

### Phase 2: Server Configuration

1. Install OpenSSH.
2. Validate inventory and administrator public key.
3. Install server configuration from a template.
4. Validate the complete SSH server configuration.
5. Reload or restart SSH.
6. Keep the existing administrative session open.

### Phase 3: Administrative Verification

1. Open a new SSH session using the administrator private key.
2. Confirm login succeeds.
3. Confirm `sudo` access succeeds.
4. Test one host before applying to the cluster.
5. Disable password authentication only after all fallback access methods are verified.

### Phase 4: Mesh Construction

1. Generate node key pairs.
2. Collect public keys.
3. Install the complete public-key set on every node.
4. Verify directory and file permissions.
5. Confirm SSH host key policy and peer addresses.

### Phase 5: Peer Verification

Run from every source node to every other node, excluding self-connections.

Each test should:

- Use key-only authentication.
- Disable password prompting.
- Set a bounded connection timeout.
- Add or validate peer host keys according to policy.
- Execute a non-destructive command such as `hostname`.
- Report source, destination, result, and error category.
- Fail the verification run if one or more peer tests fail.

## 6. State and Data Flow

```text
Inventory
   |
   v
Ansible facts + host variables
   |
   +--> Server configuration variables
   +--> Administrator public key
   +--> Per-node public-key facts
                 |
                 v
          Aggregated public-key set
                 |
                 v
       authorized_keys on every node
                 |
                 v
       key-only SSH peer verification
```

Ansible should not depend on operator-provided public-key facts or on a manually maintained aggregate file. The inventory and live node public keys are the source of truth.

## 7. Security Controls

### Key Controls

- Use Ed25519 keys unless organizational policy requires another algorithm.
- Protect private keys with restrictive file permissions.
- Use a passphrase for administrator and interactive keys where operationally appropriate.
- Do not store private keys in Git, vault files, or inventory variables.
- Revoke node keys by removing the public key and regenerating if compromise is suspected.

### Account Controls

- Use a dedicated account for cluster automation if node trust should be separated from human administration.
- Disable direct root login.
- Use `sudo` for privileged administration.
- Keep password authentication disabled after successful bootstrap.

### Host Identity Controls

- Pre-populate `known_hosts` where cluster addresses and host keys are known in advance.
- Use a strict host-key policy for production.
- Use `StrictHostKeyChecking=accept-new` only in controlled bootstrap environments.
- Investigate unexpected host-key changes rather than automatically replacing identity records.

### Network Controls

- Restrict SSH port 22 to the control network and cluster subnet.
- Validate firewall rules on each node.
- Do not expose cluster SSH traffic to untrusted networks.
- Prefer a private management network for node-to-node SSH.

## 8. Failure Handling

| Failure | Expected Classification | Response |
|---|---|---|
| Host unreachable | Routing, DNS, firewall, or SSH service issue | Verify address and port 22 before key debugging |
| Login succeeds but `sudo` fails | Privilege or account configuration issue | Verify sudo policy and current account |
| `Permission denied (publickey)` | Key, account, or authorization issue | Inspect `authorized_keys`, permissions, logs, and effective SSH settings |
| Host key mismatch | Identity changed or address reused | Verify the new identity before updating `known_hosts` |
| Server configuration validation fails | Invalid or conflicting SSH setting | Stop before reload and inspect `sshd -t` output |
| One peer test fails | Network or peer authorization issue | Test with verbose SSH output from the source node |

Troubleshooting should separate network reachability, SSH daemon behavior, host identity, account permissions, and key authorization.

## 9. Verification Checklist

Before enabling production passwordless access, verify:

- [ ] The control node can reach every host.
- [ ] Peer addresses are reachable from every source node.
- [ ] The remote account exists on every node.
- [ ] `openssh-server` is installed and the SSH service is running.
- [ ] Public-key authentication is enabled.
- [ ] Root login is disabled.
- [ ] Administrator key login works in a new session.
- [ ] Each node has an Ed25519 private key and public key.
- [ ] Every peer public key is present in `authorized_keys`.
- [ ] SSH directories and files have safe permissions.
- [ ] Key-only peer tests succeed in both directions.
- [ ] Password authentication is disabled only after recovery access is confirmed.
- [ ] Host-key validation policy is appropriate for the environment.

## 10. Implementation Sequence

Recommended implementation order:

1. Create an inventory dedicated to cluster mesh nodes.
2. Add separate SSH server and administrator-key configuration.
3. Reuse an existing network reachability test before key operations.
4. Implement per-node Ed25519 key generation.
5. Aggregate and distribute public keys.
6. Implement key-only peer verification.
7. Add host-key policy variables.
8. Add password-authentication retirement only after successful verification.
9. Document run, rollback, key rotation, and emergency-access procedures.

## 11. Rollback and Recovery

Keep at least one verified recovery session open during initial rollout.

Recovery options should include:

- Console, virtual console, or hypervisor access.
- An existing administrator key.
- Temporary password bootstrap access from a restricted network.
- Restoring the previous SSH server configuration.
- Removing only the newly added public keys.
- Restoring host-key files or inventory entries after identity verification.

Do not use exclusive key replacement until a second verified administrator login is available.

## 12. Future Hardening

For larger or dynamic clusters, evolve the architecture toward:

- Short-lived SSH certificates instead of a static full mesh.
- A dedicated identity service or certificate authority.
- Centralized host inventory and dynamic inventory sources.
- Automated key rotation and revocation.
- Per-account role separation.
- Central SSH audit logging.
- Network segmentation and least-privilege firewall rules.
