# Deployed addresses — Arc testnet

> ⚠️ **UNAUDITED TESTNET CODE.** Do not send real funds to any address on this
> page. Everything here is Arc **testnet** (chain id `5042002`).

| Field | Value |
|---|---|
| Network | Arc testnet |
| Chain ID | `5042002` |
| RPC | `https://rpc.testnet.arc.network` |
| Explorer | `https://testnet.arcscan.app` |
| USDC (ERC-20 surface, 6dp) | [`0x3600000000000000000000000000000000000000`](https://testnet.arcscan.app/address/0x3600000000000000000000000000000000000000) |
| Deployer | [`0xe51470Bc0C25623320Bc173025e4aa6B8bbd1F09`](https://testnet.arcscan.app/address/0xe51470Bc0C25623320Bc173025e4aa6B8bbd1F09) |
| Deployed | 20 July 2026 |
| Compiler | solc `0.8.26`, optimizer on (200 runs) |

The USDC address was resolved from the docs.arc.io contract-addresses reference
page and then **confirmed on-chain** before deploying: it has bytecode,
`symbol() == "USDC"` and `decimals() == 6`. It was not hardcoded from memory.

---

## Contracts

`HeirloomVault` is the only deployed artifact. `ConfigGuard`, `RecoveryModule`
and `ClaimsModule` are abstract contracts inherited by the vault, and
`LivenessLadder` is an internal library inlined at compile time — none of them
has its own address by design.

> **Redeployed 20 July 2026** for the permissionless assisted claim (Q11).
> `claim()` is now callable by anyone, with funds still going only to the
> pre-registered beneficiary. The previous pair is listed under *Superseded*
> below and should not be used.

### 1. Production vault — real ladder

| Field | Value |
|---|---|
| Address | [`0x0CA49eBD6fba33530287cb8eAE9aE565e80e18dA`](https://testnet.arcscan.app/address/0x0CA49eBD6fba33530287cb8eAE9aE565e80e18dA) |
| Deploy tx | [`0x202157ab…0bea6db5`](https://testnet.arcscan.app/tx/0x202157abe3254caeaac25ef369a340f86b25d5b7c3d2e1ec3415b2fc0bea6db5) |
| Block | `52730264` |
| Gas used | `4,238,770` |
| Source verified | ✅ on testnet.arcscan.app |
| Ladder | 90 / 180 / 270 / 365 days |
| Config timelock | `604800` s (7 days) |
| Guardians | 3, threshold 2-of-3 |
| Funded | 3.000000 USDC — [`0x9801d162…7cc9f45c`](https://testnet.arcscan.app/tx/0x9801d162c5e37b73720770e3652fb9139041e77705e84644019c51217cc9f45c) |

### 2. Demo vault — **DEMO-ONLY, short durations**

> **Not a safety net.** Tiers are seconds, not months. Anyone can walk it to
> `Claimable` in four minutes and trigger the payout. It exists purely as a live
> proof of the state machine.

| Field | Value |
|---|---|
| Address | [`0x0D884E62B1dE894df1651910849E534aDf4deaDa`](https://testnet.arcscan.app/address/0x0D884E62B1dE894df1651910849E534aDf4deaDa) |
| Deploy tx | [`0xf25d5bbc…64cbd113`](https://testnet.arcscan.app/tx/0xf25d5bbcdd4ff18f0f99936305cfabf385a958cc886622a5f480b8da64cbd113) |
| Block | `52730325` |
| Gas used | `4,238,650` |
| Source verified | ✅ on testnet.arcscan.app |
| Ladder | **60 / 120 / 180 / 240 seconds** |
| Claim windows | tier 0: 180 s · tier 1: 120 s · tier 2: terminal |

### 3. Service-proof vault — **DEMO-ONLY, already claimed**

Deployed solely to prove the off-chain assisted-claim flow end to end. Now
`Claimed` and empty; kept for the receipt.

| Field | Value |
|---|---|
| Address | [`0x31eEfc46C61678eBAE2650FC2bF8F3312eebC754`](https://testnet.arcscan.app/address/0x31eEfc46C61678eBAE2650FC2bF8F3312eebC754) |
| Assisted claim tx | [`0x41d32de3…7d8c27b9`](https://testnet.arcscan.app/tx/0x41d32de3484002e1e4bf393d789afa8094fed28cd92cb330f64eeb437d8c27b9) |
| Triggered by | the **service**, via `POST /claim/:token/receive` |
| Result | heir `0x58003426…` +1.500000 USDC · helper −1578 gas · vault 0 |

### Superseded — pre-Q11, do not use

These enforced the old rule that only the registered beneficiary could call
`claim()`. Left on-chain and recorded rather than quietly dropped.

| Role | Address | Retired because |
|---|---|---|
| Production | [`0xaef39a00cdd1d9b240bde4e08f7b6f9915a386e8`](https://testnet.arcscan.app/address/0xaef39a00cdd1d9b240bde4e08f7b6f9915a386e8) | superseded by Q11 redeploy |
| Demo | [`0x12dbb68F3c68BD47BF9799db7112f03ac37f6042`](https://testnet.arcscan.app/address/0x12dbb68F3c68BD47BF9799db7112f03ac37f6042) | superseded by Q11 redeploy |
| Abandoned | [`0x929e841ee1a443bef332ca51ac9e7954c935cc48`](https://testnet.arcscan.app/address/0x929e841ee1a443bef332ca51ac9e7954c935cc48) | deployed with production durations by mistake; an edit to `_defaultLadder()` had silently no-op'd after `forge fmt` reflowed the replacement target |

---

## Assisted-claim proof (Q11) — on the NEW demo vault

The property: a **helper with no role whatsoever** triggers the payout, and the
funds land at the registered heir. The helper is never paid, and pays the gas.

| # | Step | Tx | Block | Gas |
|---|---|---|---|---|
| 1 | `approve` 2 USDC | [`0x57283087…996d14d4`](https://testnet.arcscan.app/tx/0x57283087f858c3bdb49858d271575280b9920a61af0935cb00705b47996d14d4) | 52730434 | 55,438 |
| 2 | `deposit(2000000)` → `Active` | [`0x921d1c0b…68d0786f`](https://testnet.arcscan.app/tx/0x921d1c0beac4d42c3c136ca9516b50e69b75c61693124f8b5afa085068d0786f) | 52730443 | 73,383 |
| 3 | **+240 s → `Claimable`**, `activeTier() == 0` | — | — | — |
| 4 | **`claim(0)` called by the HELPER** `0x07bB7a1D…` | [`0x10937bae…06c8a14e`](https://testnet.arcscan.app/tx/0x10937bae7014fa7d3f2cd972b46d6b69b49adb2744dfae804bd5dbfe06c8a14e) | 52730923 | 75,620 |

Measured balances around step 4:

```
heir   0x58003426…  2098566 -> 4098566   gained 2.000000 USDC
helper 0x07bB7a1D…    96379 ->   94800   LOST 1579 (gas), gained nothing
vault                2000000 ->       0   state Claimed
```

The helper is not a beneficiary of this vault and never becomes one. It could
not name a destination — `claim` takes a tier index — and it walked away
strictly poorer for having helped. That is invariant 4 intact and invariant 6
strengthened, demonstrated on-chain rather than only in tests.

## On-chain lifecycle proof — original run, on the SUPERSEDED vaults

Every transaction below is real and still on-chain, but it ran against the
pre-Q11 pair listed under *Superseded* above. It is kept because the properties
it demonstrated (the 7-day timelock, the full ladder, care-mode capping,
guardian spending not resetting the clock) are unchanged by the Q11 redeploy.

### Production vault — what a live vault can show today

The time-gated tiers cannot be demonstrated on the production vault: reaching
`Nagging` takes 90 days and `Claimable` 365. Those are covered by the demo vault
below, the 126-test Foundry suite, and the simulated walkthrough at `/demo.html`.

| # | Step | Tx | Block | Gas |
|---|---|---|---|---|
| 1 | `approve` 5 USDC to vault | [`0x3ae0d88b…d0bfcbc`](https://testnet.arcscan.app/tx/0x3ae0d88bf99b301b1a3bf6de72225a968e42e3f90c87ba95e20bcc428d0bfcbc) | 52719708 | 55,426 |
| 2 | `deposit(5000000)` — 5.000000 USDC, 6dp | [`0xc7a72b11…b29d614421`](https://testnet.arcscan.app/tx/0xc7a72b1133567d2d15955b5f0d528d0d24374bb7dcf6a9c2f4e9cfb29d614421) | 52719714 | 73,368 |
| 3 | `heartbeat()` → state `Active`, clock reset | [`0xefcaad0c…b959dba30c`](https://testnet.arcscan.app/tx/0xefcaad0c11e256dfe71d347747e1d6d9fe47d86f3cb34f6acafa85b959dba30c) | 52719725 | 41,557 |
| 4 | `proposeCarePayees(BILLS, [...])` → 7-day timelock starts | [`0x3727bb32…c68e0324ed`](https://testnet.arcscan.app/tx/0x3727bb3251aa8937545b893d942b02f3acc5cd3fa9ec1eacf9d89dc68e0324ed) | 52719781 | 249,483 |
| 5 | `proposeRotation(0x…dEaD)` by guardian 1 | [`0xbf034c2d…f6428b3899`](https://testnet.arcscan.app/tx/0xbf034c2d52489f5fac7c7aa2d0e23145b2823ed685ee4112956c6bf6428b3899) | 52719800 | 168,198 |
| 6 | `approveRotation(1)` by guardian 2 → **2 of 2** | [`0xd43595cd…a38b72feb73`](https://testnet.arcscan.app/tx/0xd43595cd86b3a07b120e2e1b59abadae29e2a3629668198f57e24a38b72feb73) | 52719806 | 57,876 |

**The timelock is real, and observable on-chain.** After step 6 the rotation has
its full 2-of-3 approval, yet `isRipe(1)` returns `false`, `owner()` is unchanged
and `totalAssets()` is still `5000000`. A rotation cannot execute for 7 days, and
the owner can veto at any point in that window. `TIMELOCK` is a hard `constant`
and was deliberately **not** made overridable for the demo — a timelock a
deployer can shorten is not a timelock. That is why step 7 (execute) is absent
rather than faked.

### Demo vault — the full ladder, end to end

Ladder measured from `lastActivity` (set by the `deposit` in step 2).

| # | Step | Tx / observation | Block | Gas |
|---|---|---|---|---|
| 1 | `approve` 3 USDC | [`0x0e8f3092…51df184da`](https://testnet.arcscan.app/tx/0x0e8f309248002bbf427c217c574ec4ac27b9e8a2b8c90b9337ccb9751df184da) | 52719933 | 55,438 |
| 2 | `deposit(3000000)` → `Active` | [`0x457561a5…928bc9856c`](https://testnet.arcscan.app/tx/0x457561a58d1fbb5f0446201a92ca6ac19f924b447d9d58da552b58928bc9856c) | 52719939 | 74,381 |
| 3 | **+60 s → `Nagging`** | block ts `1784521473` | — | — |
| 4 | **+120 s → `GuardianAlert`** | block ts `1784521527` | — | — |
| 5 | **+180 s → `CareMode`** | block ts `1784521589` | — | — |
| 6 | `careSpend(approvedPayee, BILLS, 1000000)` | [`0xb000d150…eb5e14328d`](https://testnet.arcscan.app/tx/0xb000d15049e76fa190dd602e025e9904476f345d83a9e5a149e272eb5e14328d) | 52720295 | 174,106 |
| 7 | **+240 s → `Claimable`**, `activeTier() == 0` | block ts `1784521646` | — | — |
| 8 | `claim(0)` by the registered tier-0 payee | [`0x2bb9fa99…aea8c75fbbb`](https://testnet.arcscan.app/tx/0x2bb9fa99fc1aadb2dca3aa4aa4e09cd72c0520f9be9ce71d6e612aea8c75fbbb) | 52720412 | 68,918 |
| 9 | Final: vault `0`, state `Claimed` | — | — | — |

Two design decisions were confirmed **on-chain**, not just in tests:

- **Guardian spending does not reset the ladder** (`docs/OPEN-QUESTIONS.md` Q4).
  After step 6, `lastActivity` was still `1784521406` — unchanged from the
  deposit — and the vault stayed in `CareMode` and went on to `Claimable` on
  schedule. Had care spending counted as activity, a care guardian could hold a
  vault in `CareMode` forever and block the cascade to the heirs.
- **The cascade paid only the registered payee.** `claim` takes a tier index and
  has no destination parameter; the 2.000000 USDC left after the care payment
  went to the tier-0 address the owner registered at construction.

Reproduce with `script/arc-demo-lifecycle.sh` (needs a funded `.env`).

---

## Gas

| | |
|---|---|
| Deployer funded with | 20.000000 USDC |
| Balance after original run | 11.322577 USDC |
| Balance after Q11 redeploy | 4.549071 USDC |
| **Total spent** | **15.450929 USDC** — mostly principal that reached heirs, not gas |

Of which ~8.0 USDC is *not* gas — 5 USDC sits in the production vault, 3 USDC
went through the demo vault (1 to the care payee, 2 to the heir), and 0.4 USDC
funded the four actor accounts. **Actual gas across all 16 transactions was
roughly 0.28 USDC**, at ~20.9 gwei; the vault deployments dominate it at ~4.23M
gas each (~0.088 USDC apiece).

The Q11 redeploy added 2.179649 USDC of spend: two more deployments, 2 USDC of
principal through the new demo vault (all of which reached the heir), and the
assisted-claim proof transactions.

---

## Arc-specific notes

1. **Native and ERC-20 USDC are the same balance, not two.** Verified on a funded
   address: native `458416249001801550781` (18dp) ÷ `1e12` == ERC-20
   `balanceOf` `458416249` (6dp), exactly. One faucet claim funds both gas and
   vault deposits — no need to split funds across wallets.
2. **6 decimals confirmed live.** The deploy script reads `decimals()` off the
   configured token and aborts unless it is 6. It passed against the real
   predeploy; an 18dp token would have mispriced every cap by a factor of a
   trillion.
3. **Non-decreasing timestamps caused no trouble.** Every threshold in the
   contracts is inclusive (`>=`), and each rung was entered on the first block
   at or past its boundary. No tier was skipped or stalled.
4. **Explorer is Blockscout-based.** `forge verify-contract --verifier blockscout
   --verifier-url https://testnet.arcscan.app/api` works; both vaults verified.
5. **Gas price observed ~20.9 gwei effective** against a ~40.9 gwei estimate, so
   forge's estimate was roughly 2x conservative.

---

## Agent-treasury proof (SHOULD-10) — **PARTIALLY DELIVERED, DEMO-ONLY**

> **SHOULD-10 is the contract half only.** PRD SHOULD-10 is "agent watchdog —
> agent-wallet heartbeat stops → treasury auto-returns to operator; **fleet
> cleanup for AI-agent operators**." The on-chain payout path is proven (below);
> the operator-facing half — the services that would actually *tell an operator*
> a fleet agent went silent — is **not built and does not yet work** (see
> [Services do not yet serve the agent recipe](#services-do-not-yet-serve-the-agent-recipe)).
> Do not read this as SHOULD-10 complete.

> **Not a safety net.** Seconds-scale ladder; anyone can walk it to `Claimable`
> in four minutes. It exists purely to prove that the **existing** contract, with
> no change, expresses an agent treasury.

This is the SHOULD-10 "agent watchdog" — **not a new feature**. It is the same
`HeirloomVault`, deployed with a different configuration: `owner` = the agent
wallet, and the operator as the **sole terminal beneficiary** on a short ladder.
When the agent stops heartbeating, the ladder reaches `Claimable` and the
operator receives the treasury. No `.sol` was changed to produce this; it was
deployed straight from the compiled `HeirloomVault` artifact via
`cast --create` with hand-encoded `InitParams` (the stock deploy script hardcodes
three beneficiaries, so it could not express a single-beneficiary vault).

| Field | Value |
|---|---|
| Address | [`0xaa771a18dca87734793e73348f5de740d0ee3e57`](https://testnet.arcscan.app/address/0xaa771a18dca87734793e73348f5de740d0ee3e57) |
| Deploy tx | [`0x32ab54f5…a7cfb524`](https://testnet.arcscan.app/tx/0x32ab54f5e74de87f1ff57ed1cf5cca520ace5ce4334b61aef18410d6a7cfb524) |
| Block | `53585680` |
| Gas used | `3,957,934` |
| Deploy method | This vault was **hand-encoded** — deployed via `cast --create` with an ABI-encoded `InitParams`, because the standard `script/DeployHeirloom.s.sol` hardcodes exactly three beneficiaries (`new T.Beneficiary[](3)`) and cannot express a single-beneficiary agent config. That remains a finding in its own right: **the stock human-heir deploy script cannot express the agent-treasury recipe.** Reproduction is now scripted: **`script/DeployAgentVault.s.sol`** is a dedicated agent-treasury deploy (env-driven, namespaced `HEIRLOOM_AGENT_*` so it can't be confused with the human-heir vars), and its `abi.encode(InitParams)` was verified **byte-identical to this deployment** (928 bytes, exact match) with the same inputs. The human-heir script and its env interface are left untouched. |
| Ladder | **60 / 120 / 180 / 240 seconds** (agent-scale, not human-scale) |
| owner (agent) | `0x918E93fA…a84FE0bC` |
| beneficiaries | **1** — operator `0x52d2Fe1d…959a9c35`, window `0` (terminal) |
| guardians / threshold | `[operator]` · 1-of-1 |
| Source verification | ⏳ **pending — not failed, not skipped.** The source is verifiable; the explorer was simply down. `forge verify-contract` returned HTTP `503` ("Service Temporarily Unavailable") from testnet.arcscan.app at run time, and the explorer's read endpoint was 503 as well — so nothing about this contract's source is in question. The **identical source** (`HeirloomVault.sol`, solc `0.8.26`, same compiled artifact) is already verified on the production and demo vaults above, which fixes the source↔bytecode correspondence for this exact code. Re-run `forge verify-contract` for this instance once the explorer is back. |

### Lifecycle — every value read back on-chain

`state()` and block timestamps below are the values actually read, not asserted.
The ladder clock is measured from the agent's heartbeat (step 3), `T0 =
1784981852`.

| # | Step | Tx / observation | Block | Gas |
|---|---|---|---|---|
| 1 | `approve` 1 USDC (deployer) | [`0xb76b38ac…021553fe`](https://testnet.arcscan.app/tx/0xb76b38acdb0c1085602b11889a2d79ddfd1e291f14ec8226afa795e6021553fe) | 53585914 | 55,438 |
| 2 | `deposit(1000000)` — vault funded, `totalAssets = 1000000` | [`0xe0ed0ebc…f06d34f625`](https://testnet.arcscan.app/tx/0xe0ed0ebc063a626bec8c619157ca183bbf23231d5f15aedd402cb0f06d34f625) | 53585922 | 55,329 |
| 3 | **agent `heartbeat()`** → `state = Active`, clock reset (T0) | [`0x1cc78969…570cf10c`](https://testnet.arcscan.app/tx/0x1cc78969f6aa400750b7b5ca15607c14b5e358a72600d35a5466e0a9570cf10c) | 53585941 | 41,540 |
| 4 | **+60 s → `Nagging`** | block ts `1784981918` | — | — |
| 5 | **+120 s → `GuardianAlert`** | block ts `1784981980` | — | — |
| 6 | **+180 s → `CareMode`** | block ts `1784982040` | — | — |
| 7 | **+240 s → `Claimable`**, `activeTier() == 0`, payee == operator (exact match verified) | block ts `1784982100` | — | — |
| 8 | **`claim(0)` called by the KEEPER** `0x9031848b…7e373e16` — no role on this vault | [`0xc9c2396c…c39055c`](https://testnet.arcscan.app/tx/0xc9c2396cf846d9fd67a9977a5c8791937891111d67567952ccc25e037c39055c) | 53586452 | 100,268 |

Measured balances around step 8 (6dp USDC):

```
operator  0x52d2Fe1d…   0        -> 1000000   +1.000000 USDC (the treasury, returned)
keeper    0x9031848b…   30000    ->   27539   -2461 (gas) — gained nothing
vault                   1000000  ->       0   state Claimed
```

The keeper is not the operator, not the agent, and not a guardian — confirmed
on-chain (`isGuardian(keeper) == false`; keeper ≠ operator ≠ agent ≠ care
guardian). A third party triggered the payout, it landed at the operator, and
the keeper ended **strictly poorer** for the gas. That is the whole proof:
SHOULD-10 needs no contract change (invariant 4 keeps the destination fixed;
Q11's permissionless `claim` lets any keeper trigger the return).

### What this proof does NOT show

**It does not distinguish a dead agent from a merely paused or rate-limited
one.** The vault has exactly one signal — silence — and it cannot tell *why* the
agent went quiet. A transient outage looks identical to a decommissioned agent,
and this seconds-scale demo ladder makes that failure trivial to trigger: an
agent that stalls for four minutes (a deploy, a rate-limit backoff, a dependency
hiccup) would reach `Claimable` and have its treasury returned while it is still
perfectly alive.

The mitigation is entirely in the **ladder durations**, and it is the operator's
responsibility, not the contract's. A real agent watchdog must set the ladder
comfortably longer than the agent's worst plausible transient outage — hours or
days between rungs, not seconds — with the tier-0 window wide enough that a
heartbeat resuming after a hiccup resets the clock before any payout. This demo
deliberately uses seconds so the cascade is watchable; it is **not** a template
for real durations. The seconds-scale ladder is what makes the proof fast, and
also exactly what would make a real deployment dangerous.

### Services do not yet serve the agent recipe

The on-chain proof above establishes two things and nothing more: the **contract
layer needs no change** to express an agent treasury, and the **payout path
works** — when the agent goes silent the ladder reaches `Claimable` and a
permissionless `claim` returns the treasury to the operator (steps 1–8, balances
verified on-chain).

What it does **not** establish is the operator-facing half of SHOULD-10 — "fleet
cleanup for AI-agent operators." The off-chain services (`services/src/`) do not
yet serve the agent recipe. Findings, verified against the code:

- **The indexer works for observation.** `watchedVaults` (`services/src/config.ts`)
  is just a list of addresses; the indexer computes ladder state for an agent
  vault with no owner assumption. That half is fine.
- **Reminders go to the wrong party.** `maybeNotify` in
  `services/src/indexer.ts` delivers only to `rec.ownerChatId`. For an agent
  vault the owner *is the agent* — **the party presumed dead** — so the
  "your vault has not seen you… send `/alive`" reminder
  (`services/src/telegram.ts` `reminderMessage`) is addressed to, and delivered
  to, the silent agent's own linked chat. The operator, who is the one that needs
  to know a fleet agent stopped, is never contacted.
- **No operator role exists anywhere.** `VaultRecord` has exactly two contact
  fields, `ownerChatId?` and `heirEmails?` (`services/src/store.ts`); there is no
  `operatorChatId`, no notify-list, no role split. `/link` binds the sender as
  `ownerChatId` (`services/src/server.ts`) and `vaultByChatId`
  (`services/src/store.ts`) is a strict 1:1 owner lookup — an operator who linked
  the vault would be misrecorded as its owner. `/alive` returns an owner-signed
  heartbeat deep-link (`heartbeat()` is `onlyOwner`), which an operator can
  neither send nor has any reason to send for an agent. **No part of the store,
  bot, or reminder logic can represent or notify an operator distinct from the
  owner.**

So the services would *run* against the agent vault but would notify the dead
agent instead of the operator. The operator-notification work is outstanding and
is gated by the open question below (how the services should even tell an agent
vault from a human one) — see `docs/OPEN-QUESTIONS.md` Q14. No service code has
been written; these are findings only.
