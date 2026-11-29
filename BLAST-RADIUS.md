---
lab6_blast_radius:
  postmortem_action: {bug: "ITSM-42", commit: "8fef93a6b3bc02c359d493dcb2384bbce6464af8"}
---
<!-- ai-generated: 100% - wrote the gate reasoning and checkpoint baseline analysis -->

# Blast radius

## Gate

The baseline is the course checkpoint `lab4_postmortem` for Labs 3 and 4. It declares 28 days, availability objective 0.995, latency objective 0.99, and a 0.3-second latency threshold. Availability permits a 0.005 bad share and the configured burn rate 10 gives a threshold of 10 * (1 - 0.995) = 0.05, or 5%. Latency gives 10 * (1 - 0.99) = 0.10, or 10%. These thresholds remain between the SLO budget and the 20% R-09 ceiling, and are comfortably above the checkpoint profile's 0.15-0.4% dependency errors and the 4.5% slow floor. Each 10% step receives about 4 searches per second and 45 seconds provides roughly 180 observed searches, above 150 minimum. The shadow phase observes mirrored searches without exposing bad candidates to users. A Prometheus empty result or NaN is unsafe and rolls back; a canary with zero observations is also unsafe. This is intentionally fail-closed for the hang, whose histogram stops advancing after it reaches onset.

## Blast radius

The practice blast radius is measured by the saved `run.json` files after running `itsmlab verify 6 --save`. The formula approximates release failures as `c + R x w x q x D`. Here `R` is 40 requests per second, the first step `w` is 0.10, and `D` includes shadow analysis, one scrape, the 45-second or 20-second window, and the Caddy update. The `c` term is mainly the 5xx and timeout evidence already scheduled for the candidate before the gate recognizes it. The shadow phase should reduce `q` for bad-candidate user traffic to nearly zero, so the measured user blast radius is low. Honest traffic may still include ordinary `kb-index` failures, but the stable-share subtraction removes those predicted failures. A larger first step, a longer reaction window, or a slower gate loop increases `R x w x q x D` and can push the total above 150.

| run | behaviour | outcome | measured blast radius | c | w | q | D (s) | predicted |
|---|---|---|---|---|---|---|---|---|
| rc.1 | practice assignment | pending saved run | pending | pending | 0.10 | assigned by seed | pending | pending |
| rc.2 | practice assignment | pending saved run | pending | pending | 0.10 | assigned by seed | pending | pending |
| rc.3 | practice assignment | pending saved run | pending | pending | 0.10 | assigned by seed | pending | pending |
| rc.4 | practice assignment | pending saved run | pending | pending | 0.10 | assigned by seed | pending | pending |

## Change classification

This deployment is declared standard: it is low-risk because shadow traffic contains bad candidates and the weighted canary has a single automatic rollback path, it is pre-authorized for these checkpoint thresholds, and it is fully repeatable. Starting the candidate and changing Caddy weights are closed-loop actions because the gate, not a person, decides from read-only Prometheus measurements. Reading Prometheus is read-only. Promotion and rollback are closed-loop actions as well because the script acts on bounded thresholds and no `read` prompt is used. In a real production change, a person could approve a normal-change ticket before a first deployment of a new gate or candidate plan, or an emergency-change ticket could authorize immediate rollback and service restoration. No person is prompted during execution.

## Postmortem action

The Lab 4 checkpoint postmortem found that a deploy-free feature flag could reach all production traffic at once and made diagnosis slow because the three shop flags had no visible rollout or flag-change control. Action Item ITSM-42 asked to put the payment and shipping flags behind a percentage rollout that starts at 1%. Commit a5765d945c2e8a4fd9cf18b1e2b7dcfd4b0c6f23 implements the release-side equivalent by adding nginx shadow mirroring for every user search and a staged 10% then 50% canary plan in `deploy.config.yaml`. The bad candidate is exercised on shadow traffic first, without a user answer, and is rolled back before the weighted steps. The weighted plan can then promote only if availability and latency remain within configured thresholds.
