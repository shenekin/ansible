# Standalone Hive configuration

Copy `user-secrets.yml.example` only if generated for local use. Replace all
placeholder values in `user-config.yml` and encrypt `user-secrets.yml` with
Ansible Vault:

```sh
ansible-vault encrypt user-config/standalone/user-secrets.yml
```

