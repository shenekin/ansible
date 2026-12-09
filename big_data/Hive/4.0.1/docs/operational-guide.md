# Operational Guide

## Start and stop

Use the provided start, stop, and validation playbooks. In HA mode, stop one
HiveServer2 or Metastore host at a time for controlled maintenance.

## Validation

Validation checks the Hive binary, service ports, and runs `show databases`.

## Log locations

- Hive logs: `/var/log/hive`
- Hive systemd journal: `journalctl -u hive-metastore` or `journalctl -u hiveserver2`
- HAProxy logs: `/var/log/haproxy.log`
