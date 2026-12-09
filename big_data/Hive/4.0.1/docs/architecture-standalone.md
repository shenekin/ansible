# Standalone Architecture

One host runs Hive Metastore and HiveServer2. Hive configuration and the
Metastore schema are stored remotely in PostgreSQL, while warehouse data is
stored in HDFS.

```text
Client -> HiveServer2:10000 -> Metastore:9083 -> PostgreSQL
                                  |
                                  +-> HDFS warehouse
```
