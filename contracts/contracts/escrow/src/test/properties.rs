//! Property tests of `docs/security/escrow-invariants.md` (#565).
//!
//! Each case runs a random sequence of calls against the escrow and against a small
//! reference model written from the documented rules. After every call:
//!
//! - the call succeeded exactly when the model allows it, signed by its caller only;
//! - every job, balance and claimable balance equals the model's;
//! - the invariants hold on what the contract stores.
//!
//! Each case ends with a hostile admin and some recipients still blocked, and checks
//! that every job settles and that the escrow is left with no funds.
//!
//! `PROPTEST_CASES=5000 cargo test --release -p escrow properties` runs a longer search.

use super::*;
use core::cell::RefCell;
use proptest::prelude::*;
use proptest::sample::Index;
use proptest::test_runner::{Config, TestRunner};
use std::collections::BTreeMap;
use std::vec;
use std::vec::Vec;

const CLIENTS: usize = 2;
const AGENTS: usize = 4;
/// Clients, then agents, then these.
const EVALUATOR: usize = CLIENTS + AGENTS;
const TREASURIES: [usize; 2] = [EVALUATOR + 1, EVALUATOR + 2];
const ADMIN: usize = EVALUATOR + 3;
const STRANGER: usize = EVALUATOR + 4;
const ACTORS: usize = EVALUATOR + 5;
const TOKENS: usize = 2;
const WEALTH: i128 = 1_000_000_000_000_000_000_000_000_000_000_000;

/// Who calls: usually whoever the rules expect, sometimes anyone.
#[derive(Clone, Copy, Debug)]
enum Caller {
    Entitled,
    Actor(usize),
}

/// Which job: usually one in the right state for the call, sometimes any.
#[derive(Clone, Debug)]
enum Target {
    Fitting(Index),
    Any(Index),
    Exact(usize),
}

/// An amount on its own, or in thousandths of what the parent has left.
#[derive(Clone, Copy, Debug)]
enum Amount {
    Exact(i128),
    Share(i128),
}

/// A moment around a deadline of a job, where off-by-one errors live.
#[derive(Clone, Copy, Debug)]
enum Deadline {
    Approval,
    Expiry,
    LastSubmit,
}

#[derive(Clone, Debug)]
enum Op {
    Create {
        client: usize,
        agent: usize,
        wrong_provider: bool,
        evaluator: usize,
        token: usize,
        budget: i128,
        lifetime: u64,
    },
    Fund {
        caller: Caller,
        job: Target,
        budget_error: i128,
        reserve: i128,
        max_fee_bps: u32,
        /// First sets the token's maximum this far below the job's total.
        over_max: Option<i128>,
    },
    Child {
        caller: Caller,
        parent: Target,
        agent: usize,
        /// Hire the agent of the root job instead.
        cycle: bool,
        evaluator: Caller,
        budget: Amount,
        reserve: Amount,
        /// Seconds before the latest expiry the rules allow; negative is too late.
        slack: i64,
    },
    Submit(Caller, Target),
    Complete(Caller, Target),
    Reject(Caller, Target),
    Release(Target),
    ClaimRefund(Target),
    Withdraw(usize, usize),
    Advance(u64),
    JumpTo(Target, Deadline, i64),
    /// The token starts or stops failing transfers to this actor.
    Block(usize, u32),
    SetFee(Caller, u32),
    SetTreasury(Caller, usize),
    SetWindow(Caller, u64),
    SetMaxExpiry(Caller, u64),
    SetMaxAmount(Caller, usize, i128),
    AllowToken(Caller, usize, bool),
}

#[derive(Clone, Debug)]
struct ModelJob {
    client: usize,
    provider: usize,
    evaluator: usize,
    agent: usize,
    token: usize,
    budget: i128,
    fee_bps: u32,
    treasury: usize,
    window: u64,
    expired_at: u64,
    approval_deadline: u64,
    reserve: i128,
    reserve_funded: i128,
    state: JobState,
    parent: Option<usize>,
    depth: u32,
}

impl ModelJob {
    fn is_live(&self) -> bool {
        matches!(
            self.state,
            JobState::Open | JobState::Funded | JobState::Submitted
        )
    }
}

struct World {
    env: Env,
    escrow_id: Address,
    actors: Vec<Address>,
    agent_ids: Vec<u32>,
    tokens: Vec<Address>,
    // The model.
    now: u64,
    fee_bps: u32,
    treasury: usize,
    window: u64,
    max_expiry: u64,
    allowed: [bool; TOKENS],
    max_amount: [i128; TOKENS],
    blocked: [bool; ACTORS],
    wallet: [[i128; TOKENS]; ACTORS],
    claimable: [[i128; TOKENS]; ACTORS],
    jobs: Vec<ModelJob>,
    /// How often each interesting path ran, so the test cannot pass by doing nothing.
    seen: BTreeMap<&'static str, u32>,
}

impl World {
    fn new(fee_bps: u32) -> Self {
        // A snapshot file per case would be thousands of files.
        let env = Env::new_with_config(soroban_sdk::testutils::EnvTestConfig {
            capture_snapshot_at_drop: false,
        });
        env.mock_all_auths();
        env.cost_estimate().budget().reset_unlimited();
        env.ledger().set_timestamp(NOW);
        let actors: Vec<Address> = (0..ACTORS).map(|_| Address::generate(&env)).collect();
        let registry_id = deploy_registry(&env);
        let registry = IdentityRegistryContractClient::new(&env, &registry_id);
        let agent_ids = (0..AGENTS)
            .map(|a| registry.register(&actors[CLIENTS + a]))
            .collect();
        let escrow_id = deploy_escrow(
            &env,
            &actors[ADMIN],
            &registry_id,
            Some(actors[TREASURIES[0]].clone()),
            fee_bps,
        );
        let escrow = EscrowContractClient::new(&env, &escrow_id);
        let mut wallet = [[0; TOKENS]; ACTORS];
        let mut tokens = Vec::new();
        for _ in 0..TOKENS {
            let token = env.register(MockToken, ());
            // Agents have no funds: a child job never needs its client's wallet.
            for client in 0..CLIENTS {
                MockTokenClient::new(&env, &token).mint(&actors[client], &WEALTH);
                wallet[client] = [WEALTH; TOKENS];
            }
            escrow.set_token_allowed(&actors[ADMIN], &token, &true);
            escrow.set_max_job_amount(&actors[ADMIN], &token, &NO_LIMIT);
            tokens.push(token);
        }
        World {
            env,
            escrow_id,
            actors,
            agent_ids,
            tokens,
            now: NOW,
            fee_bps,
            treasury: TREASURIES[0],
            window: APPROVAL_WINDOW,
            max_expiry: MAX_EXPIRY,
            allowed: [true; TOKENS],
            max_amount: [NO_LIMIT; TOKENS],
            blocked: [false; ACTORS],
            wallet,
            claimable: [[0; TOKENS]; ACTORS],
            jobs: Vec::new(),
            seen: BTreeMap::new(),
        }
    }

    fn escrow(&self) -> EscrowContractClient<'_> {
        EscrowContractClient::new(&self.env, &self.escrow_id)
    }

    fn count(&mut self, path: &'static str) {
        *self.seen.entry(path).or_default() += 1;
    }

    fn who(&self, caller: Caller, entitled: usize) -> usize {
        match caller {
            Caller::Entitled => entitled,
            Caller::Actor(actor) => actor,
        }
    }

    fn pick(&self, job: &Target, fits: impl Fn(usize, &ModelJob) -> bool) -> Option<usize> {
        let (index, any) = match job {
            Target::Fitting(index) => (index, false),
            Target::Any(index) => (index, true),
            Target::Exact(id) => return Some(*id),
        };
        let candidates: Vec<usize> = (0..self.jobs.len())
            .filter(|&id| any || fits(id, &self.jobs[id]))
            .collect();
        (!candidates.is_empty()).then(|| *index.get(&candidates))
    }

    /// `agent`, or the next one that is not in the chain above unless `any` will do.
    fn hireable(&self, parent: usize, agent: usize, any: bool) -> usize {
        (agent..agent + AGENTS)
            .map(|a| a % AGENTS)
            .find(|&a| any || !self.in_chain(parent, a))
            .unwrap_or(agent)
    }

    fn root(&self, job: usize) -> usize {
        self.jobs[job].parent.map_or(job, |up| self.root(up))
    }

    /// E12: the agent works on `job` or on one of its ancestors.
    fn in_chain(&self, job: usize, agent: usize) -> bool {
        let mut at = Some(job);
        while let Some(i) = at {
            if self.jobs[i].agent == agent {
                return true;
            }
            at = self.jobs[i].parent;
        }
        false
    }

    fn open_children(&self, job: usize) -> u32 {
        self.jobs
            .iter()
            .filter(|j| j.parent == Some(job) && j.is_live())
            .count() as u32
    }

    /// The call must succeed exactly when `allowed`, signed by `signer` and nobody else.
    fn verdict<T, E>(&self, result: Result<T, E>, allowed: bool, signer: Option<usize>, op: &Op) {
        // Read first: `auths` is about the last call.
        let auths = self.env.auths();
        assert_eq!(result.is_ok(), allowed, "allowed by the rules? {op:?}");
        if allowed {
            let signers: Vec<Address> = auths.into_iter().map(|(who, _)| who).collect();
            let expected: Vec<Address> =
                signer.map(|s| self.actors[s].clone()).into_iter().collect();
            assert_eq!(signers, expected, "signers of {op:?}");
        }
    }

    // -- The model's money ---------------------------------------------------

    fn pay(&mut self, to: usize, token: usize, amount: i128) {
        if amount == 0 {
            return;
        }
        if self.blocked[to] {
            self.claimable[to][token] += amount;
            self.count("deferred payout");
        } else {
            self.wallet[to][token] += amount;
        }
    }

    /// E3: to the nearest `Funded` ancestor, or to the root client when there is none.
    fn return_funds(&mut self, job: usize, amount: i128) {
        let token = self.jobs[job].token;
        let mut at = job;
        while let Some(up) = self.jobs[at].parent {
            if self.jobs[up].state == JobState::Funded {
                self.jobs[up].reserve += amount;
                if at != job && amount > 0 {
                    self.count("return skipped a closed parent");
                }
                return;
            }
            at = up;
        }
        if at != job && amount > 0 {
            self.count("child return to the root client");
        }
        let client = self.jobs[at].client;
        self.pay(client, token, amount);
    }

    fn close(&mut self, job: usize, state: JobState) -> i128 {
        self.jobs[job].state = state;
        core::mem::take(&mut self.jobs[job].reserve)
    }

    fn settle(&mut self, job: usize) {
        let reserve = self.close(job, JobState::Completed);
        let j = self.jobs[job].clone();
        // Budgets stay far below i128::MAX / 1_000, so the plain formula is exact.
        let fee = j.budget * i128::from(j.fee_bps) / 10_000;
        self.pay(j.provider, j.token, j.budget - fee);
        self.pay(j.treasury, j.token, fee);
        self.return_funds(job, reserve);
    }

    fn refund(&mut self, job: usize, state: JobState) {
        let reserve = self.close(job, state);
        let budget = self.jobs[job].budget;
        self.return_funds(job, budget + reserve);
    }

    /// A root refund is a direct transfer, the exception documented under E6.
    fn can_refund(&self, job: usize) -> bool {
        self.jobs[job].parent.is_some() || !self.blocked[self.jobs[job].client]
    }

    // -- One call --------------------------------------------------------------

    fn step(&mut self, op: &Op) {
        if self.apply(op) {
            self.check();
        }
    }

    /// Runs `op` on both sides. Returns false when there was no job to run it on.
    fn apply(&mut self, op: &Op) -> bool {
        let zero = BytesN::from_array(&self.env, &[7; 32]);
        let now = self.now;
        match op {
            Op::Create {
                client,
                agent,
                wrong_provider,
                evaluator,
                token,
                budget,
                lifetime,
            } => {
                let provider = CLIENTS + (agent + usize::from(*wrong_provider)) % AGENTS;
                let expired_at = self.now + lifetime;
                let allowed = *budget > 0
                    && *lifetime > 0
                    && *lifetime <= self.max_expiry
                    && self.allowed[*token]
                    && client != &provider
                    && evaluator != &provider
                    && !wrong_provider;
                let result = self.escrow().try_create_job(
                    &self.actors[*client],
                    &self.actors[provider],
                    &self.actors[*evaluator],
                    &expired_at,
                    &String::from_str(&self.env, "job"),
                    &None,
                    &self.agent_ids[*agent],
                    &self.tokens[*token],
                    budget,
                );
                self.verdict(result, allowed, Some(*client), op);
                if allowed {
                    self.jobs.push(ModelJob {
                        client: *client,
                        provider,
                        evaluator: *evaluator,
                        agent: *agent,
                        token: *token,
                        budget: *budget,
                        fee_bps: 0,
                        treasury: self.treasury,
                        window: 0,
                        expired_at,
                        approval_deadline: 0,
                        reserve: 0,
                        reserve_funded: 0,
                        state: JobState::Open,
                        parent: None,
                        depth: 0,
                    });
                }
            }
            Op::Fund {
                caller,
                job,
                budget_error,
                reserve,
                max_fee_bps,
                over_max,
            } => {
                let Some(id) =
                    self.pick(job, |_, j| j.state == JobState::Open && now < j.expired_at)
                else {
                    return false;
                };
                let j = self.jobs[id].clone();
                let caller = self.who(*caller, j.client);
                let total = j.budget.checked_add(*reserve);
                if let (Some(over), Some(total)) = (over_max, total) {
                    self.step(&Op::SetMaxAmount(Caller::Entitled, j.token, total - over));
                }
                let max_amount = self.max_amount[j.token];
                let allowed_but_for_the_maximum = caller == j.client
                    && j.state == JobState::Open
                    && self.now < j.expired_at
                    && *budget_error == 0
                    && *reserve >= 0
                    && self.fee_bps <= *max_fee_bps
                    && self.allowed[j.token]
                    && total.is_some_and(|total| total <= self.wallet[j.client][j.token]);
                let allowed =
                    allowed_but_for_the_maximum && total.is_some_and(|total| total <= max_amount);
                let expected = j.budget + budget_error;
                let escrow = self.escrow();
                let who = &self.actors[caller];
                let result = if *reserve == 0 {
                    escrow.try_fund(who, &(id as u64 + 1), &expected, max_fee_bps)
                } else {
                    escrow.try_fund_with_reserve(
                        who,
                        &(id as u64 + 1),
                        &expected,
                        reserve,
                        max_fee_bps,
                    )
                };
                self.verdict(result, allowed, Some(caller), op);
                if allowed {
                    self.wallet[j.client][j.token] -= j.budget + reserve;
                    let (fee_bps, treasury, window) = (self.fee_bps, self.treasury, self.window);
                    let j = &mut self.jobs[id];
                    j.state = JobState::Funded;
                    j.reserve = *reserve;
                    j.reserve_funded = *reserve;
                    (j.fee_bps, j.treasury, j.window) = (fee_bps, treasury, window);
                    self.count("fund");
                }
                if allowed_but_for_the_maximum {
                    // E19 on both sides of the maximum.
                    if total == Some(max_amount) {
                        self.count("fund at the maximum");
                    } else if total == max_amount.checked_add(1) {
                        self.count("fund refused one unit over the maximum");
                    }
                }
                if over_max.is_some() {
                    self.step(&Op::SetMaxAmount(Caller::Entitled, j.token, NO_LIMIT));
                }
            }
            Op::Child {
                caller,
                parent,
                agent,
                cycle,
                evaluator,
                budget,
                reserve,
                slack,
            } => {
                let any = matches!(parent, Target::Any(_));
                let Some(up) = self.pick(parent, |_, j| {
                    j.state == JobState::Funded && j.reserve > 0 && now < j.expired_at
                }) else {
                    return false;
                };
                let p = self.jobs[up].clone();
                let amount = |a: &Amount| match a {
                    Amount::Exact(amount) => *amount,
                    Amount::Share(share) => p.reserve * share / 1_000,
                };
                let budget = amount(budget);
                // The deepest job cannot hold a reserve, so usually do not ask for one.
                let reserve = if p.depth + 1 == MAX_DEPTH && !any {
                    0
                } else {
                    amount(reserve)
                };
                let caller = self.who(*caller, p.provider);
                let agent = &if *cycle {
                    self.jobs[self.root(up)].agent
                } else {
                    self.hireable(up, *agent, any)
                };
                let provider = CLIENTS + agent;
                let evaluator = self.who(*evaluator, caller);
                let depth = p.depth + 1;
                let latest = p.expired_at.saturating_sub(p.window + CHILD_EXPIRY_MARGIN);
                let expired_at = latest
                    .min(self.now + self.max_expiry)
                    .saturating_add_signed(-slack);
                let allowed = caller == p.provider
                    && p.state == JobState::Funded
                    && self.now < p.expired_at
                    && (depth == 1 || (depth == 2 && reserve == 0))
                    && budget > 0
                    && reserve >= 0
                    && budget.checked_add(reserve).is_some_and(|d| d <= p.reserve)
                    && expired_at > self.now
                    && expired_at <= latest
                    && expired_at <= self.now + self.max_expiry
                    && !self.in_chain(up, *agent)
                    && evaluator != provider
                    && self.allowed[p.token]
                    && self.fee_bps <= p.fee_bps;
                let result = self.escrow().try_create_child_job(
                    &self.actors[caller],
                    &(up as u64 + 1),
                    &self.actors[provider],
                    &self.actors[evaluator],
                    &expired_at,
                    &String::from_str(&self.env, "subtask"),
                    &self.agent_ids[*agent],
                    &budget,
                    &reserve,
                );
                self.verdict(result, allowed, Some(caller), op);
                if allowed {
                    self.jobs[up].reserve -= budget + reserve;
                    self.jobs.push(ModelJob {
                        client: caller,
                        provider,
                        evaluator,
                        agent: *agent,
                        token: p.token,
                        budget,
                        fee_bps: self.fee_bps,
                        treasury: self.treasury,
                        window: self.window,
                        expired_at,
                        approval_deadline: 0,
                        reserve,
                        reserve_funded: reserve,
                        state: JobState::Funded,
                        parent: Some(up),
                        depth,
                    });
                    self.count(if depth == 1 { "child" } else { "grandchild" });
                }
            }
            Op::Submit(caller, job) => {
                let Some(id) = self.pick(job, |id, j| {
                    j.state == JobState::Funded
                        && self.open_children(id) == 0
                        && now + j.window < j.expired_at
                }) else {
                    return false;
                };
                let j = self.jobs[id].clone();
                let caller = self.who(*caller, j.provider);
                let allowed = caller == j.provider
                    && j.state == JobState::Funded
                    && self.open_children(id) == 0
                    && self.now + j.window < j.expired_at;
                let result =
                    self.escrow()
                        .try_submit(&self.actors[caller], &(id as u64 + 1), &zero);
                self.verdict(result, allowed, Some(caller), op);
                if allowed {
                    self.jobs[id].state = JobState::Submitted;
                    self.jobs[id].approval_deadline = self.now + j.window;
                    self.count("submit");
                }
            }
            Op::Complete(caller, job) => {
                let Some(id) = self.pick(job, |_, j| j.state == JobState::Submitted) else {
                    return false;
                };
                let j = self.jobs[id].clone();
                let caller = self.who(*caller, j.evaluator);
                // E6: allowed whoever is blocked.
                let allowed = caller == j.evaluator && j.state == JobState::Submitted;
                let result =
                    self.escrow()
                        .try_complete(&self.actors[caller], &(id as u64 + 1), &zero);
                self.verdict(result, allowed, Some(caller), op);
                if allowed {
                    self.settle(id);
                    self.count("complete");
                }
            }
            Op::Reject(caller, job) => {
                let Some(id) = self.pick(job, |_, j| j.is_live()) else {
                    return false;
                };
                let j = self.jobs[id].clone();
                let entitled = match j.state {
                    JobState::Open => j.client,
                    _ => j.evaluator,
                };
                let caller = self.who(*caller, entitled);
                let allowed = caller == entitled
                    && match j.state {
                        JobState::Open => true,
                        JobState::Funded => self.can_refund(id),
                        JobState::Submitted => {
                            self.now < j.approval_deadline && self.can_refund(id)
                        }
                        _ => false,
                    };
                let result =
                    self.escrow()
                        .try_reject(&self.actors[caller], &(id as u64 + 1), &zero);
                self.verdict(result, allowed, Some(caller), op);
                if allowed && j.state == JobState::Open {
                    self.close(id, JobState::Rejected);
                    self.count("cancel");
                } else if allowed {
                    self.refund(id, JobState::Rejected);
                    self.count("reject");
                }
            }
            Op::Release(job) => {
                let Some(id) = self.pick(job, |_, j| {
                    j.state == JobState::Submitted && now >= j.approval_deadline
                }) else {
                    return false;
                };
                let j = &self.jobs[id];
                let allowed = j.state == JobState::Submitted && self.now >= j.approval_deadline;
                let result = self.escrow().try_release(&(id as u64 + 1));
                self.verdict(result, allowed, None, op);
                if allowed {
                    self.settle(id);
                    self.count("release");
                }
            }
            Op::ClaimRefund(job) => {
                let Some(id) = self.pick(job, |_, j| {
                    j.state == JobState::Funded && now >= j.expired_at
                }) else {
                    return false;
                };
                let j = &self.jobs[id];
                let allowed =
                    j.state == JobState::Funded && self.now >= j.expired_at && self.can_refund(id);
                let result = self.escrow().try_claim_refund(&(id as u64 + 1));
                self.verdict(result, allowed, None, op);
                if allowed {
                    self.refund(id, JobState::Expired);
                    self.count("claim_refund");
                }
            }
            Op::Withdraw(who, token) => {
                let owed = self.claimable[*who][*token];
                let allowed = owed > 0 && !self.blocked[*who];
                let result = self
                    .escrow()
                    .try_withdraw(&self.actors[*who], &self.tokens[*token]);
                if let Ok(Ok(paid)) = &result {
                    assert_eq!(*paid, owed);
                }
                self.verdict(result, allowed, Some(*who), op);
                if allowed {
                    self.claimable[*who][*token] = 0;
                    self.wallet[*who][*token] += owed;
                    self.count("withdraw");
                }
            }
            Op::Advance(seconds) => self.set_now(self.now + seconds),
            Op::JumpTo(job, deadline, offset) => {
                let Some(id) = self.pick(job, |_, j| j.is_live()) else {
                    return false;
                };
                let j = &self.jobs[id];
                let at = match deadline {
                    Deadline::Approval => j.approval_deadline,
                    Deadline::Expiry => j.expired_at,
                    Deadline::LastSubmit => j.expired_at.saturating_sub(j.window),
                };
                self.set_now(at.saturating_add_signed(*offset).max(self.now));
                // Make the calls that this moment decides.
                let job = Target::Exact(id);
                match deadline {
                    // The refused one first: each side of the deadline allows one.
                    Deadline::Approval => {
                        let reject = Op::Reject(Caller::Entitled, job.clone());
                        let release = Op::Release(job);
                        let (first, second) = if *offset < 0 {
                            (release, reject)
                        } else {
                            (reject, release)
                        };
                        self.step(&first);
                        self.step(&second);
                    }
                    Deadline::Expiry => self.step(&Op::ClaimRefund(job)),
                    Deadline::LastSubmit => self.step(&Op::Submit(Caller::Entitled, job)),
                }
            }
            Op::Block(who, mode) => {
                for token in &self.tokens {
                    MockTokenClient::new(&self.env, token).set_blocked(&self.actors[*who], mode);
                }
                self.blocked[*who] = *mode != 0;
            }
            Op::SetFee(caller, fee_bps) => {
                let caller = self.who(*caller, ADMIN);
                let allowed = caller == ADMIN && *fee_bps <= MAX_FEE_BPS;
                let result = self.escrow().try_set_fee_bps(&self.actors[caller], fee_bps);
                self.verdict(result, allowed, Some(caller), op);
                if allowed {
                    self.fee_bps = *fee_bps;
                }
            }
            Op::SetTreasury(caller, treasury) => {
                let caller = self.who(*caller, ADMIN);
                let allowed = caller == ADMIN;
                let result = self
                    .escrow()
                    .try_set_treasury(&self.actors[caller], &self.actors[*treasury]);
                self.verdict(result, allowed, Some(caller), op);
                if allowed {
                    self.treasury = *treasury;
                }
            }
            Op::SetWindow(caller, window) => {
                let caller = self.who(*caller, ADMIN);
                let allowed = caller == ADMIN && *window > 0 && *window < self.max_expiry;
                let result = self
                    .escrow()
                    .try_set_approval_window(&self.actors[caller], window);
                self.verdict(result, allowed, Some(caller), op);
                if allowed {
                    self.window = *window;
                }
            }
            Op::SetMaxExpiry(caller, max_expiry) => {
                let caller = self.who(*caller, ADMIN);
                let allowed = caller == ADMIN
                    && *max_expiry > self.window
                    && *max_expiry <= MAX_EXPIRY_CEILING;
                let result = self
                    .escrow()
                    .try_set_max_expiry(&self.actors[caller], max_expiry);
                self.verdict(result, allowed, Some(caller), op);
                if allowed {
                    self.max_expiry = *max_expiry;
                }
            }
            Op::SetMaxAmount(caller, token, amount) => {
                let caller = self.who(*caller, ADMIN);
                let allowed = caller == ADMIN && *amount > 0;
                let result = self.escrow().try_set_max_job_amount(
                    &self.actors[caller],
                    &self.tokens[*token],
                    amount,
                );
                self.verdict(result, allowed, Some(caller), op);
                if allowed {
                    self.max_amount[*token] = *amount;
                }
            }
            Op::AllowToken(caller, token, on) => {
                let caller = self.who(*caller, ADMIN);
                let allowed = caller == ADMIN;
                let result = self.escrow().try_set_token_allowed(
                    &self.actors[caller],
                    &self.tokens[*token],
                    on,
                );
                self.verdict(result, allowed, Some(caller), op);
                if allowed {
                    self.allowed[*token] = *on;
                }
            }
        }
        true
    }

    fn set_now(&mut self, now: u64) {
        self.now = now;
        self.env.ledger().set_timestamp(now);
    }

    // -- After each call -------------------------------------------------------

    fn check(&self) {
        // One read of everything: a call per value would make each case far slower.
        let (stored, windows, claimable) = self.env.as_contract(&self.escrow_id, || {
            let storage = self.env.storage();
            let count: u64 = storage.instance().get(&DataKey::JobCount).unwrap();
            let jobs: Vec<Job> = (1..=count)
                .map(|id| storage.persistent().get(&DataKey::Job(id)).unwrap())
                .collect();
            let windows: Vec<Option<u64>> = (1..=count)
                .map(|id| storage.persistent().get(&DataKey::JobApprovalWindow(id)))
                .collect();
            let claimable: Vec<Vec<i128>> = self.per_token(|actor, token| {
                let key = DataKey::Claimable(actor.clone(), token.clone());
                storage.persistent().get(&key).unwrap_or(0)
            });
            (jobs, windows, claimable)
        });
        assert_eq!(stored.len(), self.jobs.len());
        for (id, (job, model)) in stored.iter().zip(&self.jobs).enumerate() {
            self.check_against_model(id, job, model);
            // Stored from funding until the job is submitted or closed.
            let window = (model.state == JobState::Funded).then_some(model.window);
            assert_eq!(windows[id], window, "E16, E17, window of job {id}");
            self.check_invariants(job, &stored, &windows);
        }
        for (t, token) in self.tokens.iter().enumerate() {
            let balance = |who: &Address| -> i128 {
                let key = MockKey::Balance(who.clone());
                self.env.storage().instance().get(&key).unwrap_or(0)
            };
            let (balances, escrow_balance) = self.env.as_contract(token, || {
                let balances: Vec<i128> = self.actors.iter().map(balance).collect();
                (balances, balance(&self.escrow_id))
            });
            for a in 0..ACTORS {
                assert_eq!(balances[a], self.wallet[a][t], "wallet {a}");
                assert_eq!(claimable[t][a], self.claimable[a][t], "claimable {a}");
            }
            // E1, from what the contract stores and not from the model.
            let held: i128 = stored
                .iter()
                .filter(|j| j.token == *token)
                .filter(|j| matches!(j.state, JobState::Funded | JobState::Submitted))
                .map(|j| j.budget + j.reserve)
                .sum();
            let owed: i128 = claimable[t].iter().sum();
            assert_eq!(escrow_balance, held + owed, "E1");
        }
    }

    fn per_token(&self, read: impl Fn(&Address, &Address) -> i128) -> Vec<Vec<i128>> {
        self.tokens
            .iter()
            .map(|token| self.actors.iter().map(|actor| read(actor, token)).collect())
            .collect()
    }

    fn check_against_model(&self, id: usize, job: &Job, model: &ModelJob) {
        assert_eq!(job.state, model.state, "state of job {id}");
        assert_eq!(job.client, self.actors[model.client]);
        assert_eq!(job.provider, self.actors[model.provider]);
        assert_eq!(job.evaluator, self.actors[model.evaluator]);
        assert_eq!(job.agent_id, self.agent_ids[model.agent]);
        assert_eq!(job.token, self.tokens[model.token]);
        assert_eq!(job.budget, model.budget);
        assert_eq!(job.fee_bps, model.fee_bps, "E16, fee of job {id}");
        assert_eq!(job.expired_at, model.expired_at);
        assert_eq!(job.approval_deadline, model.approval_deadline, "E16, E17");
        assert_eq!(job.reserve, model.reserve, "reserve of job {id}");
        assert_eq!(job.reserve_funded, model.reserve_funded);
        assert_eq!(job.open_children, self.open_children(id), "E13, job {id}");
        assert_eq!(job.parent_job_id, model.parent.map(|p| p as u64 + 1));
        assert_eq!(job.depth, model.depth);
    }

    fn check_invariants(&self, job: &Job, stored: &[Job], windows: &[Option<u64>]) {
        assert!(job.reserve >= 0 && job.reserve <= job.reserve_funded, "E3");
        match job.state {
            JobState::Completed | JobState::Rejected | JobState::Expired => {
                assert_eq!(job.reserve, 0, "E3");
            }
            JobState::Submitted => assert!(job.approval_deadline < job.expired_at, "E8"),
            JobState::Open | JobState::Funded => {}
        }
        if matches!(job.state, JobState::Submitted | JobState::Completed) {
            assert_eq!(job.open_children, 0, "E13");
        }
        assert!(job.fee_bps <= MAX_FEE_BPS, "E5");
        assert!(job.depth <= MAX_DEPTH, "E11");
        assert!(job.depth < MAX_DEPTH || job.reserve_funded == 0, "E11");
        let mut above = job.parent_job_id;
        if let Some(id) = above {
            let parent = &stored[id as usize - 1];
            assert!(
                job.budget + job.reserve_funded <= parent.reserve_funded,
                "E9"
            );
            // A closed parent has no window left to read; it was at least 1.
            let window = windows[id as usize - 1].unwrap_or(1);
            assert!(
                job.expired_at + window + CHILD_EXPIRY_MARGIN <= parent.expired_at,
                "E10"
            );
            assert!(job.fee_bps <= parent.fee_bps, "E14");
        }
        while let Some(id) = above {
            let ancestor = &stored[id as usize - 1];
            assert_ne!(job.provider, ancestor.provider, "E12");
            assert_ne!(job.agent_id, ancestor.agent_id, "E12");
            above = ancestor.parent_job_id;
        }
    }

    // -- The end of each case --------------------------------------------------

    /// No admin setting and no blocked recipient can keep funds in the escrow.
    fn drain(&mut self, order: &[u32]) {
        for token in 0..TOKENS {
            self.step(&Op::AllowToken(Caller::Entitled, token, false));
            self.step(&Op::SetMaxAmount(Caller::Entitled, token, 1));
        }
        self.step(&Op::SetFee(Caller::Entitled, MAX_FEE_BPS));
        self.step(&Op::SetTreasury(Caller::Entitled, STRANGER));
        self.replace_registry_with_nothing();
        // E6 covers payouts only: a root refund needs a client that can receive.
        for client in 0..ACTORS {
            if self
                .jobs
                .iter()
                .any(|j| j.parent.is_none() && j.client == client)
            {
                self.step(&Op::Block(client, 0));
            }
        }
        if let Some(last) = self.jobs.iter().map(|j| j.expired_at).max() {
            self.set_now(last.max(self.now));
        }
        // Parents before children or the other way round: both must work.
        let mut ids: Vec<usize> = (0..self.jobs.len()).collect();
        ids.sort_by_key(|id| order[id % order.len()]);
        for id in ids {
            match self.jobs[id].state {
                JobState::Open => {
                    let result = self.escrow().try_reject(
                        &self.actors[self.jobs[id].client],
                        &(id as u64 + 1),
                        &BytesN::from_array(&self.env, &[0; 32]),
                    );
                    assert!(result.is_ok(), "an open job can always be cancelled");
                    self.close(id, JobState::Rejected);
                }
                JobState::Funded => {
                    let result = self.escrow().try_claim_refund(&(id as u64 + 1));
                    assert!(result.is_ok(), "job {id} is stuck: {result:?}");
                    self.refund(id, JobState::Expired);
                }
                JobState::Submitted => {
                    let result = self.escrow().try_release(&(id as u64 + 1));
                    assert!(result.is_ok(), "job {id} is stuck: {result:?}");
                    self.settle(id);
                }
                _ => continue,
            }
            self.check();
        }
        for actor in 0..ACTORS {
            self.step(&Op::Block(actor, 0));
            for token in 0..TOKENS {
                self.step(&Op::Withdraw(actor, token));
            }
        }
        for token in &self.tokens {
            let left = MockTokenClient::new(&self.env, token).balance(&self.escrow_id);
            assert_eq!(left, 0, "funds left in the escrow");
        }
        assert!(self.jobs.iter().all(|j| !j.is_live()));
    }

    /// E18: from here on, any call to the identity registry fails.
    fn replace_registry_with_nothing(&self) {
        let admin = &self.actors[ADMIN];
        let nothing = Address::generate(&self.env);
        self.escrow().propose_identity_registry(admin, &nothing);
        let sequence = self.env.ledger().sequence();
        self.env
            .ledger()
            .set_sequence_number(sequence + REGISTRY_TIMELOCK_LEDGERS);
        self.escrow().execute_identity_registry(admin);
        assert_eq!(self.escrow().identity_registry(), nothing);
    }
}

// ---------------------------------------------------------------------------
// Generators
// ---------------------------------------------------------------------------

fn caller() -> impl Strategy<Value = Caller> {
    prop_oneof![
        12 => Just(Caller::Entitled),
        1 => (0..ACTORS).prop_map(Caller::Actor),
    ]
}

/// Small amounts for rounding, usual ones, and huge ones.
fn positive() -> impl Strategy<Value = i128> {
    prop_oneof![
        1i128..=20,
        1i128..=1_000_000_000_000,
        1i128..=1_000_000_000_000_000_000_000_000_000_000,
    ]
}

fn share() -> impl Strategy<Value = Amount> {
    prop_oneof![
        10 => (1i128..=500).prop_map(Amount::Share),
        2 => (990i128..=1_010).prop_map(Amount::Share),
        1 => (-1i128..=3).prop_map(Amount::Exact),
        1 => Just(Amount::Exact(i128::MAX)),
    ]
}

fn create() -> impl Strategy<Value = Op> {
    (
        // Agents hire too, as clients of their own root jobs.
        prop_oneof![4 => 0..CLIENTS, 1 => 0..EVALUATOR],
        0..AGENTS,
        prop::bool::weighted(0.03),
        prop_oneof![4 => 0..CLIENTS, 2 => Just(EVALUATOR), 1 => 0..ACTORS],
        0..TOKENS,
        prop_oneof![30 => positive(), 1 => -1i128..=0],
        prop_oneof![8 => 30_000u64..=MAX_EXPIRY, 1 => 0u64..=MAX_EXPIRY + 10],
    )
        .prop_map(
            |(client, agent, wrong_provider, evaluator, token, budget, lifetime)| Op::Create {
                client,
                agent,
                wrong_provider,
                evaluator,
                token,
                budget,
                lifetime,
            },
        )
}

fn fund() -> impl Strategy<Value = Op> {
    (
        caller(),
        target(),
        prop_oneof![30 => Just(0i128), 1 => -1i128..=1],
        prop_oneof![1 => Just(0i128), 6 => positive(), 1 => -1i128..=1, 1 => Just(i128::MAX)],
        prop_oneof![10 => Just(MAX_FEE), 1 => 0u32..=MAX_FEE_BPS],
        prop::option::weighted(0.1, 0i128..=1),
    )
        .prop_map(
            |(caller, job, budget_error, reserve, max_fee_bps, over_max)| Op::Fund {
                caller,
                job,
                budget_error,
                reserve,
                max_fee_bps,
                over_max,
            },
        )
}

/// A few funded jobs to work on, then anything.
fn ops() -> impl Strategy<Value = Vec<Op>> {
    let funded = prop::collection::vec((create(), fund()), 1..=3)
        .prop_map(|pairs| pairs.into_iter().flat_map(|(c, f)| [c, f]).collect());
    (funded, prop::collection::vec(op(), 20..=100)).prop_map(|(mut ops, rest): (Vec<Op>, _)| {
        ops.extend(rest);
        ops
    })
}

fn target() -> impl Strategy<Value = Target> {
    prop_oneof![
        9 => any::<Index>().prop_map(Target::Fitting),
        1 => any::<Index>().prop_map(Target::Any),
    ]
}

fn op() -> impl Strategy<Value = Op> {
    let job = target;
    let deadline = prop_oneof![
        Just(Deadline::Approval),
        Just(Deadline::Expiry),
        Just(Deadline::LastSubmit),
    ];
    let child = (
        caller(),
        job(),
        0..AGENTS,
        prop::bool::weighted(0.1),
        caller(),
        share(),
        prop_oneof![1 => Just(Amount::Exact(0)), 5 => share()],
        prop_oneof![6 => 0i64..=5_000, 1 => -2i64..=2],
    )
        .prop_map(
            |(caller, parent, agent, cycle, evaluator, budget, reserve, slack)| Op::Child {
                caller,
                parent,
                agent,
                cycle,
                evaluator,
                budget,
                reserve,
                slack,
            },
        );
    prop_oneof![
        8 => create(),
        14 => fund(),
        24 => child,
        14 => (caller(), job()).prop_map(|(c, j)| Op::Submit(c, j)),
        8 => (caller(), job()).prop_map(|(c, j)| Op::Complete(c, j)),
        6 => (caller(), job()).prop_map(|(c, j)| Op::Reject(c, j)),
        6 => job().prop_map(Op::Release),
        6 => job().prop_map(Op::ClaimRefund),
        4 => (0..ACTORS, 0..TOKENS).prop_map(|(a, t)| Op::Withdraw(a, t)),
        5 => (1u64..=4_000).prop_map(Op::Advance),
        3 => (job(), deadline, -1i64..=1).prop_map(|(j, d, o)| Op::JumpTo(j, d, o)),
        5 => (0..ACTORS, 0u32..=2).prop_map(|(a, m)| Op::Block(a, m)),
        1 => (caller(), 0u32..=MAX_FEE_BPS + 1).prop_map(|(c, f)| Op::SetFee(c, f)),
        2 => (caller(), prop::sample::select(&TREASURIES[..])).prop_map(|(c, t)| Op::SetTreasury(c, t)),
        2 => (caller(), 0u64..=8_000).prop_map(|(c, w)| Op::SetWindow(c, w)),
        1 => (caller(), 40_000u64..=MAX_EXPIRY_CEILING + 1).prop_map(|(c, m)| Op::SetMaxExpiry(c, m)),
        1 => (caller(), 0..TOKENS, prop_oneof![2 => Just(NO_LIMIT), 1 => positive(), 1 => -1i128..=0])
            .prop_map(|(c, t, m)| Op::SetMaxAmount(c, t, m)),
        1 => (caller(), 0..TOKENS, prop::bool::weighted(0.7)).prop_map(|(c, t, on)| Op::AllowToken(c, t, on)),
    ]
}

// ---------------------------------------------------------------------------
// Properties
// ---------------------------------------------------------------------------

#[test]
fn any_sequence_of_calls_follows_the_rules_and_strands_no_funds() {
    let cases = (
        0u32..=MAX_FEE_BPS,
        ops(),
        prop::collection::vec(any::<u32>(), 40),
    );
    let seen: RefCell<BTreeMap<&'static str, u32>> = RefCell::default();
    let mut runner = TestRunner::new(Config::with_source_file(file!()));
    let result = runner.run(&cases, |(fee_bps, ops, order)| {
        let mut world = World::new(fee_bps);
        for op in &ops {
            world.step(op);
        }
        world.drain(&order);
        for (path, times) in &world.seen {
            *seen.borrow_mut().entry(path).or_default() += times;
        }
        Ok(())
    });
    if let Err(failure) = result {
        panic!("{failure}\n{runner}");
    }
    let seen = seen.into_inner();
    std::println!("{seen:#?}");
    for path in [
        "fund",
        "fund at the maximum",
        "fund refused one unit over the maximum",
        "child",
        "grandchild",
        "submit",
        "complete",
        "release",
        "reject",
        "cancel",
        "claim_refund",
        "withdraw",
        "deferred payout",
        "return skipped a closed parent",
        "child return to the root client",
    ] {
        assert!(seen.contains_key(path), "never reached: {path}");
    }
}

proptest! {
    /// E5 over the whole range, where `budget * bps` would overflow.
    #[test]
    fn the_fee_is_the_exact_floor_for_every_budget(budget in 1..=i128::MAX, bps in 0..=MAX_FEE_BPS) {
        let fee = compute_fee(budget, bps);
        // fee = floor(budget * bps / D), checked as fee * D <= budget * bps < (fee + 1) * D
        // on quotients and remainders, so that nothing here can overflow either.
        let d = i128::from(BPS_DENOMINATOR);
        let bps = i128::from(bps);
        let rest = budget % d * bps - (fee - budget / d * bps) * d;
        prop_assert!((0..d).contains(&rest));
        prop_assert!(fee <= budget / 10);
    }
}
