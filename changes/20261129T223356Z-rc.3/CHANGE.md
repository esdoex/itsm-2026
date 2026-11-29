---
lab6_change:
  id: CHG-20261129T223356Z
  candidate: "itsmlab.local/lab6-candidate:1b090fdbde98"
  stable: "ghcr.io/swasik/svcdesk-v2-seeded:2.0.0"
  strategy: canary
  change_type: standard
  risk: low
  rollback_plan: "set Caddy weights to 100/0/0 so the stable build serves all traffic and the canary remains isolated"
  started: 2026-11-29T22:33:56Z
  finished: 2026-11-29T22:34:18Z
  outcome: rolled-back
  reason: "shadow gate observed 647.9453369775348 canary searches, availability bad-share 0, latency bad-share 0.4520347479399841"
  actions:
    - {at: 2026-11-29T22:33:57Z, action: "start svcdesk-canary with the candidate at weight 0", autonomy: closed-loop}
    - {at: 2026-11-29T22:33:57Z, action: "set stable/canary/shadow weights to 100/0/0", autonomy: closed-loop}
    - {at: 2026-11-29T22:33:57Z, action: "send only mirrored traffic to the candidate through nginx", autonomy: closed-loop}
    - {at: 2026-11-29T22:34:18Z, action: "roll back stable/canary/shadow weights to 100/0/0", autonomy: closed-loop}
    - {at: 2026-11-29T22:34:18Z, action: "read shadow-track request and SLI data from Prometheus", autonomy: read-only}
---
# Change record

## Why this change type

This is a standard change because it follows the documented shadow and weighted-canary
procedure, reads the candidate's own Prometheus SLIs, and has an automatic rollback path.
The shadow mirror contains bad candidates without exposing them to users, while the
checkpoint thresholds and minimum sample count bound promotion decisions. A normal
authorization would be appropriate for a new service or a gate not exercised by practice runs.

## Risk and what bounds it

At 40 requests per second, the first 10% step can expose about 4 candidate searches per
second. Availability and latency thresholds of 5% and 10% catch releases that exceed the
configured SLO burn rates; at least 150 observed searches prevent a small sample from deciding
promotion, and the 170-second deadline prevents an indeterminate run. No data is unsafe and
causes a rollback, specifically containing hanging candidates whose histogram stops advancing.
The remaining unbounded risk is an unknown failure mode not represented by these two SLIs.
