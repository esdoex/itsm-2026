# ai-generated: 90% - Copilot SDK in VS Code documented the runtime secondary-index view result.

# Stretch 3: secondary index is a materialized view

The copy of `gh.events_by_actor` in `gh_vnodes` uses tablets disabled because tablets plus one rack refuse materialized views and secondary indexes in the main RF=3 keyspace. The `repo_idx` secondary index is defined on the `repo` column.

```sql
SELECT keyspace_name, view_name, base_table_name FROM system_schema.views;
```

Before applying `stretch/index.cql`:

```text
(0 rows)
```

After applying `stretch/index.cql`:

```text
 keyspace_name | view_name | base_table_name
---------------+-----------+-------------------
 gh_vnodes     | repo_idx_index | events_by_actor
(1 rows)
```

The view is partitioned by the indexed `repo` column, with the base table's primary-key columns following as clustering columns. An index on `repo` therefore turns a secondary lookup into a materialized-view partition keyed by repository; this can become a hot partition if many events for one repository are indexed. It is not an extra data structure independent of ScyllaDB's table storage: it is the backing materialized view.
