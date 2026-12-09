# High-Availability Architecture

Two Hive Metastore hosts and two HiveServer2 hosts share one PostgreSQL
Metastore database and HDFS warehouse. HAProxy provides a virtual frontend for
HiveServer2 clients.

```text
Clients -> HAProxy -> HiveServer2 hosts -> Metastore hosts -> PostgreSQL
                                             |
                                             +-> HDFS warehouse
```
