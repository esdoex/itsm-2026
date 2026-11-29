---
lab6_change:
  id: CHG-20261129T223128Z
  candidate: "itsmlab.local/lab6-candidate:bb14aa7e53f4"
  stable: "ghcr.io/swasik/svcdesk-v2-seeded:2.0.0"
  strategy: canary
  change_type: standard
  risk: low
  rollback_plan: "set Caddy weights to 100/0/0 so the stable build serves all traffic and the canary remains isolated"
  started: 2026-11-29T22:31:28Z
  finished: 2026-11-29T22:32:58Z
  outcome: promoted
  reason: "both canary SLIs stayed within their configured thresholds for every completed step"
  actions:
    - {at: 2026-11-29T22:31:30Z, action: "start svcdesk-canary with the candidate at weight 0", autonomy: closed-loop}
    - {at: 2026-11-29T22:31:30Z, action: "set stable/canary/shadow weights to 100/0/0", autonomy: closed-loop}
    - {at: 2026-11-29T22:31:30Z, action: "send only mirrored traffic to the candidate through nginx", autonomy: closed-loop}
    - {at: 2026-11-29T22:31:50Z, action: "read shadow-track request and SLI data from Prometheus", autonomy: read-only}
    - {at: 2026-11-29T22:31:50Z, action: "set stable/canary/shadow weights to 90/10/0", autonomy: closed-loop}
    - {at: 2026-11-29T22:31:51Z, action: "read canary availability and latency over 45s", autonomy: read-only}
    - {at: 2026-11-29T22:31:56Z, action: "read canary availability and latency over 45s", autonomy: read-only}
    - {at: 2026-11-29T22:32:01Z, action: "read canary availability and latency over 45s", autonomy: read-only}
    - {at: 2026-11-29T22:32:06Z, action: "read canary availability and latency over 45s", autonomy: read-only}
    - {at: 2026-11-29T22:32:11Z, action: "read canary availability and latency over 45s", autonomy: read-only}
    - {at: 2026-11-29T22:32:16Z, action: "read canary availability and latency over 45s", autonomy: read-only}
    - {at: 2026-11-29T22:32:21Z, action: "read canary availability and latency over 45s", autonomy: read-only}
    - {at: 2026-11-29T22:32:26Z, action: "read canary availability and latency over 45s", autonomy: read-only}
    - {at: 2026-11-29T22:32:31Z, action: "read canary availability and latency over 45s", autonomy: read-only}
    - {at: 2026-11-29T22:32:37Z, action: "read canary availability and latency over 45s", autonomy: read-only}
    - {at: 2026-11-29T22:32:37Z, action: "set stable/canary/shadow weights to 50/50/0", autonomy: closed-loop}
    - {at: 2026-11-29T22:32:37Z, action: "read canary availability and latency over 20s", autonomy: read-only}
    - {at: 2026-11-29T22:32:42Z, action: "read canary availability and latency over 20s", autonomy: read-only}
    - {at: 2026-11-29T22:32:47Z, action: "read canary availability and latency over 20s", autonomy: read-only}
    - {at: 2026-11-29T22:32:52Z, action: "read canary availability and latency over 20s", autonomy: read-only}
    - {at: 2026-11-29T22:32:57Z, action: "read canary availability and latency over 20s", autonomy: read-only}
    - {at: 2026-11-29T22:32:57Z, action: "promote by setting stable/canary/shadow weights to 0/100/0", autonomy: closed-loop}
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
