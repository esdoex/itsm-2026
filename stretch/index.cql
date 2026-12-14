-- ai-generated: 90% - Copilot SDK in VS Code created this secondary-index demonstration from the published Lab 7 recipe.
CREATE KEYSPACE IF NOT EXISTS gh_vnodes
  WITH replication = {'class': 'NetworkTopologyStrategy', 'replication_factor': 3}
  AND tablets = {'enabled': false};

CREATE TABLE IF NOT EXISTS gh_vnodes.events_by_actor (
  actor text,
  day date,
  bucket int,
  created_at timestamp,
  event_id text,
  type text,
  repo text,
  org text,
  hour int,
  minute int,
  PRIMARY KEY ((actor, day, bucket), created_at, event_id)
) WITH CLUSTERING ORDER BY (created_at DESC, event_id ASC);

CREATE INDEX IF NOT EXISTS repo_idx ON gh_vnodes.events_by_actor (repo);
