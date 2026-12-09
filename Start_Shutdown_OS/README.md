# Cross-Platform Server Power Management

This project provides safe Ansible playbooks for checking and changing the power
state of Windows and Linux servers. Shutdown and restart operations are disabled
unless explicit confirmation is supplied.

Startup means verifying availability after an externally authorized power-on
operation. Ansible cannot power on a host that is fully offline through SSH or
WinRM.

See `user-guideline.md` for installation and operating instructions.

## Structure

```text
inventory/windows/hosts.yml
inventory/linux/hosts.yml
config/windows/
config/linux/
playbooks/windows/
playbooks/linux/
roles/windows_power/
roles/linux_power/
scripts/windows/
scripts/linux/
logs/
```

## Safety

- `confirm_power_operation` must be `true`
- `operation_confirmation` must match `shutdown` or `restart`
- Use `--limit` for every destructive operation
- Critical hosts can be excluded with `--skip-tags critical`
- Production operations should use a protected change window
