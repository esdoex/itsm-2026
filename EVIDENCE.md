---
lab7_ai_draft:
  source: instructor
  tool: "none"
  verdict: refuted
  slice: practice
  slice_sha256: fd55ad9aaebfb382484d237f4bd49165ab0fcc35b466052f3db4cd7bb586c901
  scylla_yaml_sha256: 5806b13274cf2500f400e389d3280996e4797d7a83131a08925d5a6522f92766
  reason: "instructor.events_by_actor was convicted on n1, n2, and n3 with github-actions[bot] at 10792 rows"
lab7_stress:
  image: scylladb/cassandra-stress:3.21.1
  command: "write n=60000 cl=QUORUM -schema replication(strategy=NetworkTopologyStrategy,replication_factor=3) -rate threads=32 fixed=2000/s -node 172.28.70.11 -mode native cql3"
  op_rate: 1964
  p99_ms: 7.1
  p999_ms: 26.6
  max_ms: 47.4
---
# ai-generated: 90% - Copilot SDK in VS Code wrote this evidence from the published Lab 7 specifications and captured runtime outputs.

# Lab 7 evidence

## AI draft

The no-AI path uses the published instructor draft verbatim. That draft creates one keyspace and models repository and actor events with the actor or repository itself as the partition key, while each event is uniquely clustered by timestamp and event ID. It does not use the D-05 bounds to spread a hot actor or repository across bounded partitions. The database's replay loaded 66,249 practice events into both instructor tables and then convicted `instructor.events_by_actor` after every node was flushed. On n1, n2, and n3, the large-partitions table identified `github-actions[bot]` with exactly 10,792 rows, above the course threshold of more than 1,000 rows. The actor hot partition would remain unsafe under the graded bound of 12,000 events, even if bucket arithmetic is applied only outside the hot-key assumption. The verdict is therefore refuted by the database, not inferred from the schema. I retained the published event vocabulary but replaced unbounded hot-key partitions in my own model with `day` and bounded `bucket` components. Repository events use two buckets because D-05 permits up to 1,500 rows for a repository, and actor events use 32 buckets because D-05 permits up to 12,000 rows for an actor.

```
guardrails 7: 3 nodes flushed (instructor) and read in 5 s
n1 (172.28.70.11): 1 record(s)
  instructor.events_by_actor        large_partitions  partition 'github-actions[bot]' 10792 rows 714207 bytes
n2 (172.28.70.12): 1 record(s)
  instructor.events_by_actor        large_partitions  partition 'github-actions[bot]' 10792 rows 714207 bytes
n3 (172.28.70.13): 1 record(s)
  instructor.events_by_actor        large_partitions  partition 'github-actions[bot]' 10792 rows 714207 bytes
convicted:     instructor.events_by_actor
```

## Guardrails

The instructor schema was loaded with the practice slice and then flushed on every node. Before flush, the large-partitions table has no SSTable metadata to report. After `nodetool flush instructor`, n1, n2, and n3 each listed the same actor partition because RF=3 places replicas on every node and every node judges its own SSTables.

```
docker compose -f ring/compose.yml exec n1 cqlsh -e "SELECT keyspace_name, table_name, partition_key, rows, partition_size FROM system.large_partitions WHERE keyspace_name = 'instructor' AND table_name = 'events_by_actor';"

guardrails 7: 3 nodes flushed (instructor) and read in 5 s
n1 (172.28.70.11): 1 record(s)
  instructor.events_by_actor        large_partitions  partition 'github-actions[bot]' 10792 rows 714207 bytes
n2 (172.28.70.12): 1 record(s)
  instructor.events_by_actor        large_partitions  partition 'github-actions[bot]' 10792 rows 714207 bytes
n3 (172.28.70.13): 1 record(s)
  instructor.events_by_actor        large_partitions  partition 'github-actions[bot]' 10792 rows 714207 bytes
```

The 10,792 count is the number of practice-slice rows in that actor partition, not a byte size or a number of SSTables.

## Model

The three queries come first in `db/model.yaml`. `repo_events` names `repo`, `day`, and `bucket` in the partition key and clusters by `created_at` and `event_id`, so it can restrict a repository, UTC day, bucket set, and timestamp window without filtering. `actor_events` uses the same structure for `actor`, `day`, and `bucket`. Both include `event_id` in the primary key, preventing two events with the same partition and timestamp from overwriting each other. `ticket_events` uses `ticket_id` as the partition key and `(at, phase)` as the clustering key, ensuring that at most four lifecycle events remain distinct for one ticket. The ticket table needs no bucket: D-05 does not bound ticket volume beyond the five-ticket checker stream, and the Lab 2 contract can contain at most four lifecycle phases per ticket.

The repository table uses `B=2`; the D-05 worst case is 1,500 rows, giving an average of 750 per bucket. The actual skew of `event_id mod 2` is not guaranteed to keep the two buckets perfectly even, but a bound of 1,500 spread across two residual buckets protects much more strongly than the unbucketed 1,500-row partition. The 32-bucket actor table gives an average of 375 rows at 12,000 events. Both designs stay below the threshold of 1,000 rows under their published worst cases. The `day` component avoids cross-day mixing and the bucket component bounds hot partitions within one UTC day. Bucketing costs a reader by requiring `IN :buckets` and possibly multiple bucket partitions for a window, but it removes `ALLOW FILTERING` and makes the partition set explicit.

| table | partition key | clustering columns | B | rows per partition at D-05 bound | against 1,000 |
|---|---|---|---:|---:|---|
| `events_by_repo` | `(repo, day, bucket)` | `(created_at, event_id)` | 2 | 750 average | 750 below |
| `events_by_actor` | `(actor, day, bucket)` | `(created_at, event_id)` | 32 | 375 average | 375 below |
| `events_by_ticket` | `ticket_id` | `(at, phase)` | none | at most 4 | below |

## CAP

The ring was faulted by stopping n2 and n3, leaving n1 alive.

```
docker compose -f ring/compose.yml stop n2 n3

UN 172.28.70.11
DN 172.28.70.12
DN 172.28.70.13

CONSISTENCY ONE
SELECT event_id FROM gh.events_by_actor WHERE actor='github-actions[bot]' AND day='2025-01-15' AND bucket IN (0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31) AND created_at >= '2025-01-15 15:00:00+0000' AND created_at < '2025-01-15 15:15:00+0000';
 event_id
-------------
 45588654880
 45588655072
 45588655456
 45588653792
 45588653408
(5 rows)

CONSISTENCY QUORUM
SELECT event_id FROM gh.events_by_actor WHERE actor='github-actions[bot]' AND day='2025-01-15' AND bucket IN (0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31) AND created_at >= '2025-01-15 15:00:00+0000' AND created_at < '2025-01-15 15:15:00+0000';
Cannot achieve consistency level for cl QUORUM. Requires 2, alive 1

cqlsh --request-timeout=90
<stdin>:1:... server error message="group ... read_barrier timed out, there is no raft quorum, total voters count 3, alive voters count 1"

docker compose -f ring/compose.yml start n2 n3

UN 172.28.70.11
UN 172.28.70.12
UN 172.28.70.13
```

`ONE` is a data-plane read that can succeed from one replica, and n1 was alive. `QUORUM` requires two acknowledgements from the three-replica ring, so with only n1 alive it was refused immediately. The `CREATE TABLE` waited until the 90-second request timeout because a schema change is a Raft control-plane operation requiring a majority of three voters, while only one voter was alive. This separates normal data serving from cluster configuration: reads can remain available with a one-node data-plane quorum choice, while schema and topology changes cannot proceed without Raft's majority. Starting n2 and n3 restored all three nodes to `UN`.

## Stress

The fixed-rate write run used three replica nodes and `QUORUM` consistency.

```
docker run --rm --network itsm-lab7_ring scylladb/cassandra-stress:3.21.1 write n=60000 cl=QUORUM -schema replication(strategy=NetworkTopologyStrategy,replication_factor=3) -rate threads=32 fixed=2000/s -node 172.28.70.11 -mode native cql3

Results:
Op rate                   :    1,964 op/s  [WRITE: 1,964 op/s]
Partition rate            :    1,964 pk/s  [WRITE: 1,964 pk/s]
Row rate                  :    1,964 row/s [WRITE: 1,964 row/s]
Latency mean              :    0.9 ms [WRITE: 0.9 ms]
Latency median            :    0.5 ms [WRITE: 0.5 ms]
Latency 95th percentile   :    2.1 ms [WRITE: 2.1 ms]
Latency 99th percentile   :    7.1 ms [WRITE: 7.1 ms]
Latency 99.9th percentile :   26.6 ms [WRITE: 26.6 ms]
Latency max               :   47.4 ms [WRITE: 47.4 ms]
Total partitions          :     60,000 [WRITE: 60,000]
Total errors              :          0 [WRITE: 0]
Total GC count            : 0
Total GC memory           : 0.000 KiB
Total GC time             :    0.0 seconds
Avg GC time               :    NaN ms
StdDev GC time            :    0.0 ms
Total operation time      : 00:00:30
```

The p99 of 7.1 ms and p99.9 of 26.6 ms are much smaller than the 47.4 ms maximum because the maximum captures the slowest individual write, including occasional scheduling, acknowledgement, or short compaction-related stalls that 99.9% of writes avoided. The fixed schedule records each operation from the moment it should have started instead of from only when a lagging client submits the next request, avoiding coordinated omission. `cl=QUORUM` with replication factor 3 requires each write to receive acknowledgements from a quorum of two replicas, while the remaining replica may lag behind.
