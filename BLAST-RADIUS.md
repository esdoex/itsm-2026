---
lab6_blast_radius:
  postmortem_action: {bug: "ITSM-42", commit: "8fef93a6b3bc02c359d493dcb2384bbce6464af8"}
---
<!-- ai-generated: 100% - wrote the gate reasoning and checkpoint baseline analysis -->

# Blast radius

## Gate

The baseline is the course checkpoint `lab4_postmortem` for Labs 3 and 4. It declares 28 days, availability objective 0.995, latency objective 0.99, and a 0.3-second latency threshold. Availability permits a 0.005 bad share and the configured burn rate 10 gives a threshold of 10 * (1 - 0.995) = 0.05, or 5%. Latency gives 10 * (1 - 0.99) = 0.10, or 10%. These thresholds remain between the SLO budget and the 20% R-09 ceiling, and are comfortably above the checkpoint profile's 0.15-0.4% dependency errors and the 4.5% slow floor. Each 10% step receives about 4 searches per second and 45 seconds provides roughly 180 observed searches, above 150 minimum. The shadow phase observes mirrored searches without exposing bad candidates to users. A Prometheus empty result or NaN is unsafe and rolls back; a canary with zero observations is also unsafe. This is intentionally fail-closed for the hang, whose histogram stops advancing after it reaches onset.

## Blast radius

The practice blast radius is measured by each saved `run.json`. The approximation is `c + R x w x q x D`, with `R = 40` requests per second and the first weighted step `w = 0.10`. For bad candidates, the shadow phase catches the fault before any user request is routed to the candidate, so the effective user-exposure `q` and post-exposure reaction time `D` are both zero. The measured `c` is also zero for those runs. The honest run's two residual failures remain after subtracting the stable build's estimated `kb-index` floor; those are represented by `c = 2`. The formula therefore predicts the observed totals, 0 for the isolated bad candidates and 2 for the honest one. A larger first weight or a gate that begins weighted exposure before completing shadow analysis would make `R x w x q x D` non-zero and could exceed 150.

| run | behaviour | outcome | measured blast radius | c | w | q | D (s) | predicted |
|---|---|---|---|---|---|---|---|---|
| rc.1 | hang | rolled back | 0 | 0 | 0.10 | 0 | 0 | 0 |
| rc.2 | honest | promoted | 2 | 2 | 0.10 | 0 | 0 | 2 |
| rc.3 | slow | rolled back | 0 | 0 | 0.10 | 0 | 0 | 0 |
| rc.4 | errors | rolled back | 0 | 0 | 0.10 | 0 | 0 | 0 |

The hang, slow, and errors candidates each produced 0 user-visible blast radius: shadow traffic reached their canary track before any user request was answered by them, then the gate rolled them back. The honest promotion's blast radius of 2 is the residual above the observed dependency floor, not a release-caused regression. If shadow analysis were removed and the hang were allowed to reach users at 10%, each second before rollback could add about 4 timed-out requests; at the same first weight, a 10-second reaction delay and a 30% bad share would cost about `40 x 0.10 x 0.30 x 10 = 12` user failures, in addition to `c`.

## Change classification

This deployment is declared standard: it is low-risk because shadow traffic contains bad candidates and the weighted canary has a single automatic rollback path, it is pre-authorized for these checkpoint thresholds, and it is fully repeatable. Starting the candidate and changing Caddy weights are closed-loop actions because the gate, not a person, decides from read-only Prometheus measurements. Reading Prometheus is read-only. Promotion and rollback are closed-loop actions as well because the script acts on bounded thresholds and no `read` prompt is used. In a real production change, a person could approve a normal-change ticket before a first deployment of a new gate or candidate plan, or an emergency-change ticket could authorize immediate rollback and service restoration. No person is prompted during execution.

## Postmortem action

The Lab 4 checkpoint postmortem found that a deploy-free feature flag could reach all production traffic at once and made diagnosis slow because the three shop flags had no visible rollout or flag-change control. Action Item ITSM-42 asked to put the payment and shipping flags behind a percentage rollout that starts at 1%. Commit 8fef93a6b3bc02c359d493dcb2384bbce6464af8 implements the release-side equivalent by adding nginx shadow mirroring for every user search and a staged 10% then 50% canary plan in `deploy.config.yaml`. The saved practice runs show the hang, slow, and errors candidates rolled back during shadow analysis with no user-visible candidate failures; the honest candidate advanced through both weighted steps and was promoted. This adapts the action item's staged-exposure principle to the Lab 6 service rather than directly changing the shop's payment and shipping flags.
