# Open Questions

Ambiguities found while building. Per the standing rule: **implement the most
conservative reading, record the question here, do not guess expansively.**

Status legend: 🔴 blocking · 🟡 answer changes design · 🟢 logged, conservative default fine · ✅ resolved

---

## Q1 — 🟢 `lib/` was gitignored, breaking Foundry submodule pins

**Found:** STEP 1 / scaffold. The supplied `.gitignore` ignored `lib/`, but
`forge install` records dependencies as git submodules (`.gitmodules` + gitlink
entries under `lib/`). Committing `.gitmodules` while ignoring `lib/` yields a
repo that clones without its dependencies and cannot build.

**Conservative reading taken:** removed `lib/` from `.gitignore` so the submodule
commit pins are tracked. This is stock Foundry convention and makes builds
reproducible from a clean clone. Nothing else in `.gitignore` was touched.

**Question for owner:** if `lib/` was ignored deliberately (vendoring or Soldeer
planned instead of submodules), say so and I will switch dependency management
rather than track `lib/`.

**Pinned versions:** OpenZeppelin `v5.6.1`, forge-std `v1.16.2`.

---

## Q2 — 🟡 PRD status header contradicts an active build

**Found:** STEP 1. `docs/PRD.md` §metadata says *"Vault PRD — future event /
post-Snapfall candidate. Not in active development."* while the session
instruction is to build v1 now.

**Conservative reading taken:** treated the build instruction as the override and
left the PRD text unedited (it is the source of truth; I do not rewrite it).

**Question for owner:** should the PRD status line be updated to reflect active
development, or is this a spike that should stay labelled as not-in-development?

---

## Q3 — ✅ RESOLVED — care-mode categories are enforced by destination

**Was:** PRD §4 SHOULD-6, §6 "Guardian collusion during care mode", and the PRD's
own §9.3 required care mode be "category-limited (bills/medical)" but never said
how a category is proven onchain. A `categoryId` passed by the spending guardian
was self-asserted — a colluding guardian could label a personal withdrawal as
`MEDICAL` and send it anywhere. The amount caps were the only real constraint.

**Resolved by binding categories to destinations rather than to labels.** Each
category now carries an owner-approved payee allowlist:

- `careSpend(payee, category, amount)` reverts `NotAllowedPayee(category, payee)`
  unless `payee` is registered under that exact category. The check runs before
  any budget is touched, so a rejected attempt cannot consume a cap.
- The allowlist is set by the OWNER only, and every change routes through the
  same `propose → 7-day timelock → execute` path as all other config, owner-
  vetoable throughout (`proposeCarePayees`). There is no direct setter; the suite
  probes for four plausible ones and asserts each is unreachable. A thief holding
  the owner key therefore cannot quietly register their own address — this keeps
  invariant 2 covering the new surface.
- Replacement is wholesale rather than add/remove, so the state after execution
  is a pure function of the proposal payload: what the owner saw in the
  notification a week earlier is exactly what lands.
- Dropping a category clears its destinations too, so a category that returns
  later cannot silently resurrect the payees it had in a previous life.
- Both amount caps (global and per-category) still apply on top. All three layers
  must pass: category exists, destination approved under *that* category, caps
  hold.

**What this does and does not buy.** A colluding guardian can no longer route
funds to themselves or to an address the owner never vetted — the realistic
collusion path is closed. What remains is that an *approved* merchant could
over-bill within the caps, or the owner could approve a bad address in the first
place. Both are bounded by the caps and visible in the event trail, and neither
is fixable onchain without an oracle. That residual is honest and documented,
rather than papered over.

**Tests:** `test/CareAllowlist.t.sol` — 15 tests including the guardian-pays-self
scenario, cross-category leakage, the full timelock path, the thief-adds-own-
address attack, and a fuzz asserting no `(category, payee)` pair outside the
allowlist can move a single unit at any amount (5,000 runs clean).

---

## Q11 — ✅ RESOLVED — `claim()` is permissionless (assisted claim)

**Found:** while wiring the off-chain claim flow. `claim()` required
`msg.sender == beneficiaries[tier].payee`, which meant an heir who could not
transact — no wallet, no gas, no idea what a blockchain is — could not receive
what was left to them. Worse, they could sit on an open tier and hold up the
cascade for the tiers queued behind them. That is precisely the stranding this
product exists to prevent.

(Recorded here after the fact: this option was originally written up in
`services/README.md` and `services/src/circle.ts`, not in this file.)

**Resolved by making the CALLER unrestricted while leaving the DESTINATION
fixed.** Anyone may call `claim(tier)`; funds go to `_beneficiaries[tier].payee`
and nowhere else. A new `ClaimTriggered(tier, beneficiary, caller, amount)`
event records who triggered it, alongside the unchanged `Claimed_`.

- **Invariant 4 is untouched.** There is still no destination parameter anywhere
  on the path. "Who may call" and "where the money goes" are separate questions,
  and only the second was ever the security property. A stranger, a thief or an
  automated helper can pay the heir; none of them can pay themselves, and the
  triggering caller is strictly worse off for the gas.
- **Invariant 6 gets stronger.** Reachability no longer depends on the heir
  being able to send a transaction at all.
- **Invariant 3 needed restating.** "Guardians never reduce the vault balance"
  became false — a guardian can now trigger a payout to an heir. The true
  property, now tested, is sharper: a guardian can never be *paid*, and every
  unit leaving the vault lands on an owner-designated address (the owner, a
  registered beneficiary, or a care payee) whoever called.

**Tests:** assisted claim by a stranger and by a guardian; a fuzz over arbitrary
callers asserting the caller is never paid and the registered payee always is;
queue-jumping and early-claim still rejected; and a `helperTriggersClaim` actor
in the stateful suite so invariants 4/5/6 are exercised against successful
assisted claims across random sequences.

---

## Q4 — 🟡 Does care-mode spending count as a heartbeat?

**Found:** Invariant 1 says *any owner signature* resets the ladder. Care mode is
a **guardian** spending, not the owner. If guardian activity reset the ladder, a
guardian could hold the vault in CareMode indefinitely and block the cascade to
heirs.

**Conservative reading taken:** guardian care-mode spends do **not** reset the
ladder. Only owner-key activity resets. This preserves invariant 6 (funds always
progress toward a claimable terminal state).

---

## Q5 — 🟡 Claim window units and cascade trigger

**Found:** PRD §5 "ordered beneficiary list with windows; unclaimed windows
cascade automatically". "Automatically" is not achievable without a keeper —
nothing executes onchain unprompted.

**Conservative reading taken:** cascade is computed **as a pure function of
elapsed time**, not as stored mutable state. The active tier is derived from
`(claimableSince, now, windows)` on read, so cascade requires no keeper, no
transaction, and cannot be stalled by an absent actor. This also keeps the ladder
state function pure, as STEP 3/4 requires.

---

## Q6 — 🟡 Pause declarations (SHOULD-8) vs. invariant 1 purity

**Found:** PRD §4 SHOULD-8 lets an owner freeze the clock for travel/hospital.
That makes the state function depend on accumulated pause history, not just
`(lastActivity, now, config)`.

**Conservative reading taken:** pause is **out of v1 scope** — it is a SHOULD,
and STEP 3 declares MUST items the entire v1 scope. Not implemented. Recorded so
the purity property is not accidentally broken later by adding it naively.

---

## Q10 — 🟢 `carePeriod` must be shorter than the care-mode span

**Found:** while testing the care budget rollover. If `carePeriod` is longer than
`claimableAfter - careModeAfter` (95 days at the defaults), the budget can never
roll over — the vault cascades to `Claimable` before a second period begins. The
production defaults (30-day period inside a 95-day window) are fine; the test
fixture originally was not, which is how this surfaced.

**Conservative reading taken:** NOT enforced onchain. A too-long care period is
degenerate rather than dangerous — it means the guardian gets exactly one budget
period, which fails safe (less spending, not more). Adding a constructor check
would couple two independently-configurable values for no security gain.

**Question for owner:** worth a deploy-time warning in the script? Currently
silent.

---

## Q8 — 🟡 `Recovered` is a transition, not a resting state

**Found:** PRD §5 lists `Recovered` as a state machine node, but §8 demo step 4
requires that after rotation the vault is fully live under the new key — "same
vault, new key, funds untouched". A vault parked permanently in `Recovered`
could not escalate again, which would silently disable the safety net for the
new owner: rotate once and the vault never protects you again.

**Conservative reading taken:** `executeRotation` stamps `lastActivity = now`, so
the vault returns to `Active` under the new key and the full ladder re-arms.
`Recovered` is retained in the enum for PRD fidelity and emitted as an event
(`OwnerRotated`) plus a `lastRotationAt` field, rather than being an absorbing
state. `Claimed` IS absorbing — distributed funds cannot be un-distributed.

**Question for owner:** confirm this reading. The alternative (a sticky
`Recovered` state) means a recovered vault needs an explicit re-arm step.

---

## Q9 — 🟡 Does invariant 1's "ANY state" include the absorbing terminal?

**Found:** Invariant 1 says an owner signature resets from **any** state. Taken
literally that includes `Claimed` — but the funds are already gone by then, and
"resetting" a claimed vault would imply clawing back a completed inheritance.

**Conservative reading taken:** the ladder library satisfies invariant 1 with no
exceptions — it is pure and always returns `Active` when `lastActivity == now`.
At the vault level, `heartbeat()` is accepted and resets the clock from every
rung including `Claimable` (the anti-false-death path the PRD cares about), but
reverts once `Claimed`, because there is nothing left to protect and the alternative
is a clawback path an heir cannot rely on. Tested explicitly both ways.

**Question for owner:** confirm reverting on `Claimed` is right. Making it a
silent no-op instead is the only other defensible option.

---

## Q7 — 🟢 Arc timestamp equality

**Found:** STEP 4.6 — Arc block timestamps are non-decreasing, not strictly
increasing; two blocks may share a timestamp.

**Conservative reading taken:** every deadline/window comparison uses inclusive
boundaries (`>=` for "has elapsed", `<=` for "still open") and is tested at the
exact boundary timestamp, so equal-timestamp blocks never flip a decision
mid-window. No logic anywhere depends on `t2 > t1` strictly.

---

## Q12 — ✅ RESOLVED (b) — new features apply to new vaults only

**Found:** design spike over the unbuilt PRD §4 items (MUST-4 and SHOULD 7–10).
`HeirloomVault` is immutable by design — no proxy, no upgrade path; all config
(owner, guardians, threshold, beneficiaries, ladder, care rules) is set in the
constructor and thereafter mutable only through the 7-day config guard. This is
a deliberate anti-theft property: there is no admin, no implementation slot, and
nothing a compromised key can point at a new implementation.

The cost of that property: any feature that needs a **contract change** — pause
declarations (SHOULD-8), or any future on-chain logic — cannot reach a vault that
is already deployed. An owner holding a live, funded vault would be stuck on the
version they deployed.

The two options considered were:

- **(a) A migration helper.** A deploy-time / off-chain tool that reads an old
  vault's full config from its public getters and deploys a fresh vault with the
  same config plus the new feature, after which the owner moves the balance
  across (withdraw from old → deposit to new; funds only ever move by the owner's
  own key). Preserves the configuration, not the address — which is fine, because
  beneficiaries and guardians are plain addresses re-registered on the new vault,
  and nothing external is keyed to the old vault address except the owner's own
  records. Cost: real tooling, plus a window where two vaults exist and the owner
  must complete the move.

- **(b) Document that new features apply only to new vaults.** Existing vaults
  stay exactly as deployed; an owner who wants a new capability deploys a fresh
  vault and configures it from scratch. No tooling, no migration surface, no new
  code path that touches an existing vault's funds. Cost: existing owners are
  frozen at their deploy-time feature set.

**Decision — (b).** This is a testnet product with no real owners and no real
funds, so there is nothing to migrate: a vault that wants a new on-chain feature
is simply redeployed. No migration helper will be built. Each future
contract-change feature is therefore a new vault version, not an upgrade of an
existing one.

**Scope of this decision:** it holds precisely *because* there are no real
owners. The trigger to revisit is a mainnet launch with funded vaults — at that
point an owner cannot be told "redeploy," and option (a) would have to be built
and tested before shipping the first contract-change feature to anyone who could
later want to move. Recorded so that condition is explicit, not rediscovered.

---

## Q13 — ✅ CUT — SHOULD 9 fast-track is removed from scope

**Found:** PRD §4 SHOULD-9 — a fast-track where an M-of-N guardian vote triggers
early release (the cascade opens before the ladder's `claimableAfter` elapses),
behind a 7-day delay and always owner-vetoable.

**Decision — CUT on the merits, not deferred for time.** This is not a
scheduling call and should not be read as one; the feature is rejected because it
weakens the guardian model, and it stays rejected until that objection is
answered:

- **It contradicts the strongest claim in the guardian model.** PRD §6's attack
  table states guardians "can't move funds, only propose rotation" — the M-of-N
  circle can change the lock but never reach the money. Fast-track hands a
  guardian majority a path to *move funds*: a vote plus a delay makes the vault
  Claimable, and since `claim()` is permissionless (Q11) the funds then flow to
  the beneficiaries. That is a guardian majority moving funds, which is exactly
  what §6 promises they cannot do.

- **It threatens Invariant 1** (owner activity always resets to Active — the
  anti-false-death core). A guardian majority plus 7 days could push a *live*
  owner's vault to Claimable and distribute their funds. The only thing standing
  between guardian collusion and that outcome would be the owner's veto — so a
  correct fast-track would have to extend Invariant 1 to guarantee that an owner
  heartbeat or veto cancels a pending fast-track. The design spike over the
  unbuilt items surfaced this precisely.

- It is a **SHOULD**, not a MUST. The cost — weakening the guardian model and
  enlarging the surface Invariant 1 must defend — is not worth the benefit.

**If ever revisited:** the reopening condition is a design that provably keeps
guardians unable to move funds — most plausibly by making an owner heartbeat or
veto strictly cancel any pending fast-track, wired into Invariant 1's coverage
and its stateful test — *before* any implementation. Absent that, it stays cut.

Recorded in `docs/PRD.md` §4: SHOULD-9 is marked cut with a pointer here.

## Q14 — 🟡 OPEN — how should the services tell an agent vault from a human one?

**Found:** the agent-treasury proof (`docs/addresses.md` → "Services do not yet
serve the agent recipe") establishes that the contract half of SHOULD-10 works
but the operator-facing half does not: reminders go to `ownerChatId`, which for
an agent vault is the agent itself, and no operator role exists in the services.
The fix — notify the *operator* when a fleet agent goes silent — needs the
services to branch on vault type in `maybeNotify` (`services/src/indexer.ts`).
But `HeirloomVault` is one contract; an agent vault and a human vault are the
same bytecode with different config, so the services have no built-in way to tell
them apart. **How should they?**

Two options, neither chosen:

- **(a) An off-chain `kind: 'agent' | 'human'` field in the store**
  (`services/src/store.ts` `VaultRecord`). Simple and explicit — set once when
  the vault is registered, read directly in `maybeNotify`. The real cost: it is
  an **assertion the chain does not verify.** This would be the *first place in
  this repo where a service claim is not chain-derived* — every other thing the
  indexer acts on is read back from the vault's own getters. A wrong or stale
  `kind` flag silently routes notifications to the wrong party, and nothing
  on-chain would contradict it. That is a genuine departure from "the chain is
  the source of truth," not a free convenience field.

- **(b) Derive it from on-chain shape** — treat a vault as agent-like when it has
  a **single terminal beneficiary** *and* a **ladder measured in seconds or
  minutes rather than days**. Stays chain-derived, no unverified assertion. But
  it is a **heuristic, not a proof**: a human owner could legitimately configure
  a vault exactly this way (one heir, an aggressive ladder), and the services
  would misclassify it. The presence of a **bound operator contact** (once the
  store can hold one — itself part of the outstanding work) could serve as a
  secondary signal to disambiguate, but that is off-chain again and only
  available after an operator has linked.

**This question gates the operator-notification work.** The branch in
`maybeNotify` that would route alerts to the operator instead of the owner cannot
be written until this is decided — the branch condition *is* the answer to this
question. No service code should be written before it is resolved.
