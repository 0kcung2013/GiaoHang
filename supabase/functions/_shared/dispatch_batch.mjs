import { quoteDispatchPickupGroup } from './road_distance.mjs';
import { rankDispatchRoadQuotes } from './destination_dispatch.mjs';

const MAX_GROUP_ORDERS = 10;
const RUN_BUDGET_MS = 18000;

// Keep oldest-first order while sharing a matrix for consecutive orders whose
// candidate sets overlap. Disjoint areas have independent routing failures.
function pickupGroups(jobs) {
  const groups = [];
  for (const job of jobs) {
    const previous = groups.at(-1);
    const drivers = new Set(job.candidates.map(candidate => candidate.user_id));
    if (previous && previous.jobs.length < MAX_GROUP_ORDERS &&
        previous.jobs.some(other => other.candidates.some(candidate => drivers.has(candidate.user_id)))) {
      previous.jobs.push(job);
    } else {
      groups.push({jobs: [job]});
    }
  }
  return groups;
}

export async function dispatchBatch(jobs, {
  commitOffer, assertOwner, routeOptions = {}, now = Date.now, onOrder = () => {},
}) {
  const started = now();
  const deadline = started + RUN_BUDGET_MS;
  const result = {ok: true, offered: 0, waiting: 0, failed: 0, deferred: 0, routing_ms: 0};
  const ordered = [...jobs].sort((a, b) =>
    Date.parse(a.created_at) - Date.parse(b.created_at) || a.id.localeCompare(b.id));
  const eligible = [];
  function report(job, outcome, extra = {}) {
    onOrder({order_id: job.id, outcome, candidates: job.candidates.length,
      age_ms: Math.max(0, now() - Date.parse(job.created_at)), ...extra});
  }
  for (const job of ordered) {
    if (job.candidates.length) eligible.push(job);
    else {
      result.waiting++;
      report(job, 'no_candidates');
    }
  }
  for (const {jobs: group} of pickupGroups(eligible)) {
    if (now() >= deadline) {
      result.deferred += group.length;
      group.forEach(job => report(job, 'budget_exhausted'));
      continue;
    }
    let quotes;
    const routeStarted = now();
    try {
      quotes = await quoteDispatchPickupGroup(group, {...routeOptions, now, deadline});
    } catch (error) {
      result.failed += group.length;
      group.forEach(job => report(job, 'routing_failed', {reason: error.message}));
      continue;
    } finally {
      result.routing_ms += now() - routeStarted;
    }
    // Commits recheck eligibility under DB locks. A driver offered an earlier
    // order is skipped there, so the next order selects its nearest free driver.
    for (let index = 0; index < group.length; index++) {
      const job = group[index];
      if (now() >= deadline) {
        result.deferred++;
        report(job, 'budget_exhausted');
        continue;
      }
      try {
        const options = {...routeOptions, automaticRoadLimit: job.business_policy?.values?.auto_radius_m ?? 2000};
        const ranked = await rankDispatchRoadQuotes(quotes[index], job, options);
        if (!ranked.length) {
          result.waiting++;
          report(job, 'no_road_match');
          continue;
        }
        await assertOwner(job.id);
        const driverId = await commitOffer(job.id, ranked);
        if (driverId) result.offered++;
        else result.waiting++;
        report(job, driverId ? 'offered' : 'eligibility_changed', {routed_candidates: ranked.length});
      } catch (error) {
        result.failed++;
        report(job, 'commit_or_mode_failed', {reason: error.message});
      }
    }
  }
  return {...result, elapsed_ms: now() - started};
}
