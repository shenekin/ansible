# Troubleshooting

## Hive binary missing

Verify `hive_download_url` can be reached and `/opt/hive` has free disk space.

## Metastore cannot connect to PostgreSQL

Check TCP connectivity, PostgreSQL listener settings, firewall rules, JDBC
credentials, and `/opt/hive/current/conf/hive-site.xml`.

## HiveServer2 will not start

Inspect `journalctl -u hiveserver2 -n 200 --no-pager` and verify `HADOOP_CONF_DIR`
and warehouse connectivity.

## HAProxy has no healthy backend

Check HiveServer2 systemd status and confirm port 10000 is listening on every
HiveServer2 host.
