//! Every call under test goes through the real `__check_auth` with a real
//! Ed25519 signature; `mock_all_auths` is used only to build the fixtures.
extern crate std;

use ed25519_dalek::{Signer as _, SigningKey};
use escrow::{EscrowContract, EscrowContractClient, JobState};
use identity_registry::{IdentityRegistryContract, IdentityRegistryContractClient};
use soroban_sdk::testutils::StellarAssetIssuer;
use soroban_sdk::{
    auth::{Context, ContractContext},
    contracttype, symbol_short,
    testutils::{
        storage::Persistent as _, Address as _, IssuerFlags, Ledger as _, MuxedAddress as _,
    },
    token::{StellarAssetClient, TokenClient},
    vec,
    xdr::{
        self, Hash as XdrHash, HashIdPreimage, HashIdPreimageSorobanAuthorization,
        InvokeContractArgs, Limits, ScVal, SorobanAddressCredentials, SorobanAuthorizationEntry,
        SorobanAuthorizedFunction, SorobanAuthorizedInvocation, SorobanCredentials, WriteXdr,
    },
    Address, Bytes, BytesN, Env, IntoVal, Map, MuxedAddress, String, Symbol, TryFromVal, Val, Vec,
};
use spike_agent_policy::{
    AgentPolicyContract, AgentPolicyContractClient, DataKey as AgentPolicyKey,
};
use spike_spending_policy::{SpendingPolicyContract, SpendingPolicyContractClient};
use spike_verifier::Ed25519VerifierContract;
use stellar_accounts::smart_account::{AuthDigestPreimage, AuthPayload, ContextRuleType, Signer};

use crate::{AgentAccount, AgentAccountClient};

const NOW: u64 = 1_000_000;
const START_LEDGER: u32 = 50_000;
const EXPIRY: u64 = NOW + 20_000;
const BUDGET: i128 = 10_000_000; // 1 USDC
const LIMIT: i128 = 25_000_000; // 2.5 USDC per period
const PERIOD: u32 = 17_280;
const EXPIRATION_LEDGER: u32 = 100_000;

/// Context rule ids, in the order the constructor creates them.
const ADMIN: u32 = 0;
const ESCROW: u32 = 1;
const USDC: u32 = 2;
const SWEEP: u32 = 3;

/// Error codes of the policies and of OpenZeppelin's account.
const MISSING_SIGNATURE: u32 = 1;
const FUNCTION_NOT_ALLOWED: u32 = 2;
const PAYEE_NOT_ALLOWED: u32 = 3;
const UNVALIDATED_CONTEXT: u32 = 3002;
const CONTEXT_RULE_NOT_FOUND: u32 = 3000;
const SPENDING_LIMIT_EXCEEDED: u32 = 3221;

struct World {
    env: Env,
    escrow: Address,
    registry: Address,
    usdc: Address,
    issuer: StellarAssetIssuer,
    account: Address,
    builder_payout: Address,
    admin_signer: Signer,
    agent_signer: Signer,
    admin_key: SigningKey,
    agent_key: SigningKey,
    agent_id: u32,
    client: Address,
    agent_policy: Address,
    spending_policy: Address,
    nonce: core::cell::Cell<i64>,
}

fn signer(env: &Env, verifier: &Address, key: &SigningKey) -> Signer {
    Signer::External(
        verifier.clone(),
        Bytes::from_array(env, key.verifying_key().as_bytes()),
    )
}

fn setup() -> World {
    setup_with(Env::default(), None)
}

/// `admin` replaces the default External Ed25519 admin signer.
fn setup_with(env: Env, admin: Option<Signer>) -> World {
    env.mock_all_auths();
    env.ledger().set_timestamp(NOW);
    // The spending limit counts by ledger; from ledger 0 its window is empty.
    env.ledger().set_sequence_number(START_LEDGER);

    let registry = env.register(
        IdentityRegistryContract,
        (
            &Address::generate(&env),
            &String::from_str(&env, "Puls3 Agent"),
            &String::from_str(&env, "P3A"),
        ),
    );
    let escrow_admin = Address::generate(&env);
    let escrow = env.register(
        EscrowContract,
        (
            &escrow_admin,
            &registry,
            &None::<Address>,
            &0u32,
            &86_400u64,
            &3_600u64,
        ),
    );
    let asset = env.register_stellar_asset_contract_v2(Address::generate(&env));
    let usdc = asset.address();
    let issuer = asset.issuer();
    EscrowContractClient::new(&env, &escrow).set_token_allowed(&escrow_admin, &usdc, &true);

    let verifier = env.register(Ed25519VerifierContract, ());
    let agent_policy = env.register(AgentPolicyContract, ());
    let spending_policy = env.register(SpendingPolicyContract, ());

    let admin_key = SigningKey::from_bytes(&[1; 32]);
    let agent_key = SigningKey::from_bytes(&[2; 32]);
    let admin_signer = admin.unwrap_or_else(|| signer(&env, &verifier, &admin_key));
    let agent_signer = signer(&env, &verifier, &agent_key);
    let builder_payout = Address::generate(&env);

    let account = env.register(
        AgentAccount,
        (
            admin_signer.clone(),
            agent_signer.clone(),
            escrow.clone(),
            usdc.clone(),
            agent_policy.clone(),
            spending_policy.clone(),
            vec![&env, escrow.clone()],
            builder_payout.clone(),
            LIMIT,
            PERIOD,
        ),
    );

    let agent_id = IdentityRegistryContractClient::new(&env, &registry).register(&account);
    let client = Address::generate(&env);
    let minter = StellarAssetClient::new(&env, &usdc);
    minter.mint(&client, &(10 * BUDGET));
    minter.mint(&account, &(10 * BUDGET));

    World {
        env,
        escrow,
        registry,
        usdc,
        issuer,
        account,
        builder_payout,
        admin_signer,
        agent_signer,
        admin_key,
        agent_key,
        agent_id,
        client,
        agent_policy,
        spending_policy,
        nonce: core::cell::Cell::new(0),
    }
}

fn invocation(
    env: &Env,
    contract: &Address,
    function: &str,
    args: Vec<Val>,
    subs: std::vec::Vec<SorobanAuthorizedInvocation>,
) -> SorobanAuthorizedInvocation {
    let args: std::vec::Vec<ScVal> = args
        .iter()
        .map(|a| ScVal::try_from_val(env, &a).unwrap())
        .collect();
    SorobanAuthorizedInvocation {
        function: SorobanAuthorizedFunction::ContractFn(InvokeContractArgs {
            contract_address: contract.into(),
            function_name: function.try_into().unwrap(),
            args: args.try_into().unwrap(),
        }),
        sub_invocations: subs.try_into().unwrap(),
    }
}

impl World {
    fn escrow(&self) -> EscrowContractClient<'_> {
        EscrowContractClient::new(&self.env, &self.escrow)
    }

    fn token(&self) -> TokenClient<'_> {
        TokenClient::new(&self.env, &self.usdc)
    }

    /// Installs the one authorization entry the account needs for the next call,
    /// signed by `by` under one rule id per auth context.
    fn authorize(
        &self,
        by: Option<(&Signer, &SigningKey)>,
        rules: &[u32],
        root: SorobanAuthorizedInvocation,
    ) {
        let env = &self.env;
        self.nonce.set(self.nonce.get() + 1);
        let nonce = self.nonce.get();
        let preimage = HashIdPreimage::SorobanAuthorization(HashIdPreimageSorobanAuthorization {
            network_id: XdrHash(env.ledger().get().network_id),
            nonce,
            signature_expiration_ledger: EXPIRATION_LEDGER,
            invocation: root.clone(),
        });
        let xdr = preimage.to_xdr(Limits::none()).unwrap();
        let payload: BytesN<32> = env
            .crypto()
            .sha256(&Bytes::from_slice(env, &xdr))
            .to_bytes();
        let signature = self.auth_payload(by, rules, payload);
        env.set_auths(&[SorobanAuthorizationEntry {
            credentials: SorobanCredentials::Address(SorobanAddressCredentials {
                address: (&self.account).into(),
                nonce,
                signature_expiration_ledger: EXPIRATION_LEDGER,
                signature: ScVal::try_from_val(env, &signature).unwrap(),
            }),
            root_invocation: root,
        }]);
    }

    fn by_agent(&self, rules: &[u32], root: SorobanAuthorizedInvocation) {
        self.authorize(Some((&self.agent_signer, &self.agent_key)), rules, root);
    }

    fn context(&self, contract: &Address, function: &str, args: Vec<Val>) -> Context {
        Context::Contract(ContractContext {
            contract: contract.clone(),
            fn_name: Symbol::new(&self.env, function),
            args,
        })
    }

    fn submit_context(&self, job: u64) -> Context {
        let deliverable = BytesN::from_array(&self.env, &[7; 32]);
        let args = (self.account.clone(), job, deliverable).into_val(&self.env);
        self.context(&self.escrow, "submit", args)
    }

    fn transfer_context(&self, to: &Address, amount: i128) -> Context {
        let args = (self.account.clone(), to.clone(), amount).into_val(&self.env);
        self.context(&self.usdc, "transfer", args)
    }

    /// Runs `__check_auth` alone, so the refusing contract's error code is
    /// visible: a failed call only reports that authorization failed.
    fn check(
        &self,
        by: Option<(&Signer, &SigningKey)>,
        rules: &[u32],
        contexts: &[Context],
    ) -> Result<(), u32> {
        let env = &self.env;
        let payload = BytesN::from_array(env, &[5; 32]);
        let signature = self.auth_payload(by, rules, payload.clone());
        let mut list: Vec<Context> = Vec::new(env);
        for context in contexts {
            list.push_back(context.clone());
        }
        env.try_invoke_contract_check_auth::<soroban_sdk::Error>(
            &self.account,
            &payload,
            signature,
            &list,
        )
        .map_err(|error| match error {
            Ok(error) => error.get_code(),
            Err(error) => panic!("not a contract error: {error:?}"),
        })
    }

    fn refusal(
        &self,
        by: Option<(&Signer, &SigningKey)>,
        rules: &[u32],
        contexts: &[Context],
    ) -> u32 {
        self.check(by, rules, contexts)
            .expect_err("was not refused")
    }

    fn agent_check(&self, rules: &[u32], contexts: &[Context]) -> Result<(), u32> {
        self.check(Some((&self.agent_signer, &self.agent_key)), rules, contexts)
    }

    fn agent_refusal(&self, rules: &[u32], contexts: &[Context]) -> u32 {
        self.agent_check(rules, contexts)
            .expect_err("was not refused")
    }

    fn auth_payload(
        &self,
        by: Option<(&Signer, &SigningKey)>,
        rules: &[u32],
        signature_payload: BytesN<32>,
    ) -> Val {
        let env = &self.env;
        let mut ids = Vec::new(env);
        for id in rules {
            ids.push_back(*id);
        }
        let digest = AuthDigestPreimage {
            account: self.account.clone(),
            signature_payload,
            context_rule_ids: ids.clone(),
        }
        .digest(env);
        let mut signers: Map<Signer, Bytes> = Map::new(env);
        if let Some((signer, key)) = by {
            let signature = key.sign(&digest.to_array()).to_bytes();
            signers.set(signer.clone(), Bytes::from_array(env, &signature));
        }
        AuthPayload {
            signers,
            context_rule_ids: ids,
        }
        .into_val(env)
    }

    fn by_admin(&self, root: SorobanAuthorizedInvocation) {
        self.authorize(Some((&self.admin_signer, &self.admin_key)), &[ADMIN], root);
    }

    /// A consumer's job for the account, funded with a subcontract reserve.
    fn parent_job_with_reserve(&self, reserve: i128) -> u64 {
        self.env.mock_all_auths();
        let id = self.escrow().create_job(
            &self.client,
            &self.account,
            &self.client,
            &EXPIRY,
            &String::from_str(&self.env, "task"),
            &None,
            &self.agent_id,
            &self.usdc,
            &BUDGET,
        );
        self.escrow()
            .fund_with_reserve(&self.client, &id, &BUDGET, &reserve, &1_000);
        id
    }

    fn child_args(
        &self,
        parent: u64,
        provider: &Address,
        provider_id: u32,
        budget: i128,
        reserve: i128,
    ) -> Vec<Val> {
        let env = &self.env;
        vec![
            env,
            self.account.to_val(),
            parent.into_val(env),
            provider.to_val(),
            self.account.to_val(),
            (NOW + 10_000).into_val(env),
            String::from_str(env, "child").to_val(),
            provider_id.into_val(env),
            budget.into_val(env),
            reserve.into_val(env),
        ]
    }

    fn child_context(
        &self,
        parent: u64,
        provider: &Address,
        provider_id: u32,
        budget: i128,
        reserve: i128,
    ) -> Context {
        let args = self.child_args(parent, provider, provider_id, budget, reserve);
        self.context(&self.escrow, "create_child_job", args)
    }

    fn child(
        &self,
        parent: u64,
        provider: &Address,
        provider_id: u32,
        budget: i128,
        reserve: i128,
    ) -> bool {
        let args = self.child_args(parent, provider, provider_id, budget, reserve);
        self.by_agent(
            &[ESCROW],
            invocation(
                &self.env,
                &self.escrow,
                "create_child_job",
                args,
                std::vec![],
            ),
        );
        self.escrow()
            .try_create_child_job(
                &self.account,
                &parent,
                provider,
                &self.account,
                &(NOW + 10_000),
                &String::from_str(&self.env, "child"),
                &provider_id,
                &budget,
                &reserve,
            )
            .is_ok()
    }

    fn client_funded_job(&self) -> u64 {
        self.env.mock_all_auths();
        let id = self.escrow().create_job(
            &self.client,
            &self.account,
            &self.client,
            &EXPIRY,
            &String::from_str(&self.env, "task"),
            &None,
            &self.agent_id,
            &self.usdc,
            &BUDGET,
        );
        self.escrow().fund(&self.client, &id, &BUDGET, &1_000);
        id
    }

    fn submit_call(&self, job: u64) -> (SorobanAuthorizedInvocation, BytesN<32>) {
        let deliverable = BytesN::from_array(&self.env, &[7; 32]);
        let args = (self.account.clone(), job, deliverable.clone()).into_val(&self.env);
        (
            invocation(&self.env, &self.escrow, "submit", args, std::vec![]),
            deliverable,
        )
    }

    fn transfer_call(&self, to: &Address, amount: i128) -> SorobanAuthorizedInvocation {
        let args = (self.account.clone(), to.clone(), amount).into_val(&self.env);
        invocation(&self.env, &self.usdc, "transfer", args, std::vec![])
    }

    fn transfer(&self, rules: &[u32], to: &Address, amount: i128) -> bool {
        self.by_agent(rules, self.transfer_call(to, amount));
        self.token()
            .try_transfer(&self.account, to, &amount)
            .is_ok()
    }

    /// The agent as client of another agent (#312): creates and funds a job.
    fn hire(&self, provider: &Address, provider_id: u32) -> Option<u64> {
        let env = &self.env;
        let description = String::from_str(env, "subtask");
        let none: Option<Address> = None;
        let args = vec![
            env,
            self.account.to_val(),
            provider.to_val(),
            self.account.to_val(),
            EXPIRY.into_val(env),
            description.to_val(),
            none.into_val(env),
            provider_id.into_val(env),
            self.usdc.to_val(),
            BUDGET.into_val(env),
        ];
        self.by_agent(
            &[ESCROW],
            invocation(env, &self.escrow, "create_job", args, std::vec![]),
        );
        let job = self
            .escrow()
            .try_create_job(
                &self.account,
                provider,
                &self.account,
                &EXPIRY,
                &description,
                &None,
                &provider_id,
                &self.usdc,
                &BUDGET,
            )
            .ok()?
            .ok()?;

        let max_fee = 1_000u32;
        let pull = self.transfer_call(&self.escrow, BUDGET);
        let args = (self.account.clone(), job, BUDGET, max_fee).into_val(env);
        self.by_agent(
            &[ESCROW, USDC],
            invocation(env, &self.escrow, "fund", args, std::vec![pull]),
        );
        self.escrow()
            .try_fund(&self.account, &job, &BUDGET, &max_fee)
            .ok()?
            .ok()?;
        Some(job)
    }

    fn other_agent(&self) -> (Address, u32) {
        self.env.mock_all_auths();
        let provider = Address::generate(&self.env);
        let id = IdentityRegistryContractClient::new(&self.env, &self.registry).register(&provider);
        (provider, id)
    }
}

#[test]
fn agent_key_submits_a_job_hired_from_the_account() {
    let w = setup();
    let job = w.client_funded_job();
    let (call, deliverable) = w.submit_call(job);
    w.by_agent(&[ESCROW], call);
    w.escrow().submit(&w.account, &job, &deliverable);
    assert_eq!(w.escrow().get_job(&job).state, JobState::Submitted);
}

#[test]
fn agent_key_hires_another_agent_and_the_budget_leaves_the_account() {
    let w = setup();
    let (provider, id) = w.other_agent();
    let before = w.token().balance(&w.account);
    let job = w.hire(&provider, id).expect("hire");
    assert_eq!(w.escrow().get_job(&job).state, JobState::Funded);
    assert_eq!(w.token().balance(&w.account), before - BUDGET);
}

#[test]
fn a_payload_without_a_signature_is_refused() {
    let w = setup();
    let job = w.client_funded_job();
    let (call, deliverable) = w.submit_call(job);
    assert_eq!(
        w.refusal(None, &[ESCROW], &[w.submit_context(job)]),
        MISSING_SIGNATURE
    );
    w.authorize(None, &[ESCROW], call);
    assert!(w
        .escrow()
        .try_submit(&w.account, &job, &deliverable)
        .is_err());
    assert_eq!(w.escrow().get_job(&job).state, JobState::Funded);
}

#[test]
fn another_key_is_refused() {
    let w = setup();
    let job = w.client_funded_job();
    let (call, deliverable) = w.submit_call(job);
    let stranger = SigningKey::from_bytes(&[9; 32]);
    // The verifier's host check fails, so there is no contract error code.
    assert!(w
        .check(
            Some((&w.agent_signer, &stranger)),
            &[ESCROW],
            &[w.submit_context(job)]
        )
        .is_err());
    w.authorize(Some((&w.agent_signer, &stranger)), &[ESCROW], call);
    assert!(w
        .escrow()
        .try_submit(&w.account, &job, &deliverable)
        .is_err());
}

#[test]
fn agent_key_cannot_call_an_escrow_function_off_the_list() {
    let w = setup();
    let args: Vec<Val> = (w.account.clone(), w.usdc.clone(), true).into_val(&w.env);
    let context = w.context(&w.escrow, "set_token_allowed", args);
    assert_eq!(w.agent_refusal(&[ESCROW], &[context]), FUNCTION_NOT_ALLOWED);
}

#[test]
fn agent_key_transfers_only_to_listed_payees() {
    let w = setup();
    let stranger = Address::generate(&w.env);
    let context = w.transfer_context(&stranger, 1);
    assert_eq!(w.agent_refusal(&[USDC], &[context]), PAYEE_NOT_ALLOWED);
    assert!(!w.transfer(&[USDC], &stranger, 1));
    assert_eq!(w.token().balance(&stranger), 0);
    assert!(w.transfer(&[USDC], &w.escrow, BUDGET));
    assert_eq!(w.token().balance(&w.escrow), BUDGET);
}

#[test]
fn agent_key_cannot_approve_an_allowance() {
    let w = setup();
    let spender = Address::generate(&w.env);
    let args: Vec<Val> = (
        w.account.clone(),
        spender.clone(),
        BUDGET,
        EXPIRATION_LEDGER,
    )
        .into_val(&w.env);
    let context = w.context(&w.usdc, "approve", args.clone());
    assert_eq!(w.agent_refusal(&[USDC], &[context]), FUNCTION_NOT_ALLOWED);
    w.by_agent(
        &[USDC],
        invocation(&w.env, &w.usdc, "approve", args, std::vec![]),
    );
    assert!(w
        .token()
        .try_approve(&w.account, &spender, &BUDGET, &EXPIRATION_LEDGER)
        .is_err());
    assert_eq!(w.token().allowance(&w.account, &spender), 0);
}

#[test]
fn agent_key_cannot_use_the_admin_rule() {
    let w = setup();
    let stranger = Address::generate(&w.env);
    let context = w.transfer_context(&stranger, 1);
    // The agent key is not a signer of the admin rule.
    assert_eq!(w.agent_refusal(&[ADMIN], &[context]), UNVALIDATED_CONTEXT);
    assert!(!w.transfer(&[ADMIN], &stranger, 1));
}

#[test]
fn the_cap_bounds_what_leaves_the_account() {
    let w = setup();
    let (provider, id) = w.other_agent();
    assert!(w.hire(&provider, id).is_some());
    assert!(w.hire(&provider, id).is_some());
    // A third hire would pass 2.5 USDC in the period.
    let context = w.transfer_context(&w.escrow, BUDGET);
    assert_eq!(
        w.agent_refusal(&[USDC], &[context]),
        SPENDING_LIMIT_EXCEEDED
    );
    assert!(w.hire(&provider, id).is_none());
    assert_eq!(w.token().balance(&w.account), 8 * BUDGET);
}

#[test]
fn the_cap_frees_up_after_the_period() {
    let w = setup();
    assert!(w.transfer(&[USDC], &w.escrow, LIMIT));
    assert!(!w.transfer(&[USDC], &w.escrow, 1));
    w.env
        .ledger()
        .set_sequence_number(START_LEDGER + PERIOD + 1);
    assert!(w.transfer(&[USDC], &w.escrow, 1));
}

#[test]
fn the_sweep_has_no_cap_and_only_reaches_the_payout_address() {
    let w = setup();
    let all = w.token().balance(&w.account) - BUDGET;
    assert!(all > LIMIT);
    for other in [Address::generate(&w.env), w.escrow.clone()] {
        let context = w.transfer_context(&other, 1);
        assert_eq!(w.agent_refusal(&[SWEEP], &[context]), PAYEE_NOT_ALLOWED);
    }
    // The capped rule does not pay the payout address.
    let context = w.transfer_context(&w.builder_payout, 1);
    assert_eq!(w.agent_refusal(&[USDC], &[context]), PAYEE_NOT_ALLOWED);
    assert!(w.transfer(&[SWEEP], &w.builder_payout, all));
    assert_eq!(w.token().balance(&w.builder_payout), all);
    // A sweep spends none of the cap.
    let (provider, id) = w.other_agent();
    assert!(w.hire(&provider, id).is_some());
}

#[test]
fn a_muxed_destination_is_refused() {
    let w = setup();
    let muxed = MuxedAddress::generate(&w.env);
    let args: Vec<Val> = (w.account.clone(), muxed, 1_i128).into_val(&w.env);
    let context = w.context(&w.usdc, "transfer", args);
    assert_eq!(w.agent_refusal(&[SWEEP], &[context]), PAYEE_NOT_ALLOWED);
}

#[test]
fn child_jobs_are_metered_by_budget_plus_reserve() {
    let w = setup();
    let parent = w.parent_job_with_reserve(5 * BUDGET);
    let (provider, id) = w.other_agent();
    let held = w.token().balance(&w.account);
    assert!(w.child(parent, &provider, id, BUDGET, BUDGET / 2));
    // 1.5 + 1.5 USDC passes the 2.5 USDC cap; 1.5 + 1 does not.
    let context = w.child_context(parent, &provider, id, BUDGET, BUDGET / 2);
    assert_eq!(
        w.agent_refusal(&[ESCROW], &[context]),
        SPENDING_LIMIT_EXCEEDED
    );
    assert!(!w.child(parent, &provider, id, BUDGET, BUDGET / 2));
    assert!(w.child(parent, &provider, id, BUDGET, 0));
    assert!(!w.child(parent, &provider, id, 1, 0));
    assert_eq!(w.token().balance(&w.account), held);
    // The child meter and the USDC cap are separate windows.
    assert!(w.transfer(&[USDC], &w.escrow, LIMIT));
    w.env
        .ledger()
        .set_sequence_number(START_LEDGER + PERIOD + 1);
    assert!(w.child(parent, &provider, id, BUDGET, 0));
}

#[test]
fn only_the_admin_changes_the_caps() {
    let w = setup();
    let account = AgentAccountClient::new(&w.env, &w.account);
    let spending = SpendingPolicyContractClient::new(&w.env, &w.spending_policy);
    let agent = AgentPolicyContractClient::new(&w.env, &w.agent_policy);
    let usdc_rule = account.get_context_rule(&USDC);
    let escrow_rule = account.get_context_rule(&ESCROW);
    let new_limit = 4 * BUDGET;

    for (policy, function, rule, id) in [
        (&w.spending_policy, "set_spending_limit", &usdc_rule, USDC),
        (&w.agent_policy, "set_child_limit", &escrow_rule, ESCROW),
    ] {
        let args: Vec<Val> = (new_limit, rule.clone(), w.account.clone()).into_val(&w.env);
        // The agent key has no rule for a policy contract.
        let context = w.context(policy, function, args.clone());
        assert_eq!(w.agent_refusal(&[id], &[context]), UNVALIDATED_CONTEXT);
        w.by_admin(invocation(&w.env, policy, function, args, std::vec![]));
        if id == USDC {
            spending.set_spending_limit(&new_limit, rule, &w.account);
        } else {
            agent.set_child_limit(&new_limit, rule, &w.account);
        }
    }

    assert_eq!(
        spending
            .get_spending_limit(&USDC, &w.account)
            .spending_limit,
        new_limit
    );
    assert_eq!(
        agent.get_child_limit(&ESCROW, &w.account).spending_limit,
        new_limit
    );
    assert!(w.transfer(&[USDC], &w.escrow, new_limit));
}

#[test]
fn the_admin_changes_the_payout_address() {
    let w = setup();
    let account = AgentAccountClient::new(&w.env, &w.account);
    let new_payout = Address::generate(&w.env);
    w.by_admin(invocation(
        &w.env,
        &w.account,
        "remove_context_rule",
        (SWEEP,).into_val(&w.env),
        std::vec![],
    ));
    account.remove_context_rule(&SWEEP);

    let rule_type = ContextRuleType::CallContract(w.usdc.clone());
    let name = String::from_str(&w.env, "sweep");
    let valid_until: Option<u32> = None;
    let signers = vec![&w.env, w.agent_signer.clone()];
    let params: Val = crate::params::AgentPolicyParams {
        functions: vec![&w.env, symbol_short!("transfer")],
        payees: vec![&w.env, new_payout.clone()],
        draw_limit: 0,
        draw_period: 0,
    }
    .into_val(&w.env);
    let policies: Map<Address, Val> = Map::from_array(&w.env, [(w.agent_policy.clone(), params)]);
    let args = (
        rule_type.clone(),
        name.clone(),
        valid_until,
        signers.clone(),
        policies.clone(),
    )
        .into_val(&w.env);
    w.by_admin(invocation(
        &w.env,
        &w.account,
        "add_context_rule",
        args,
        std::vec![],
    ));
    let rule = account.add_context_rule(&rule_type, &name, &valid_until, &signers, &policies);

    let context = w.transfer_context(&w.builder_payout, 1);
    assert_eq!(w.agent_refusal(&[rule.id], &[context]), PAYEE_NOT_ALLOWED);
    assert!(w.transfer(&[rule.id], &new_payout, BUDGET));
}

#[test]
fn one_admin_call_revokes_every_agent_rule() {
    let w = setup();
    let rules = vec![&w.env, ESCROW, USDC, SWEEP];
    let args: Vec<Val> = (rules.clone(),).into_val(&w.env);
    let context = w.context(&w.account, "revoke", args.clone());
    assert_eq!(w.agent_refusal(&[ADMIN], &[context]), UNVALIDATED_CONTEXT);
    w.by_admin(invocation(&w.env, &w.account, "revoke", args, std::vec![]));
    let account = AgentAccountClient::new(&w.env, &w.account);
    account.revoke(&rules);

    assert_eq!(account.get_context_rules_count(), 1);
    for (id, context) in [
        (ESCROW, w.submit_context(1)),
        (USDC, w.transfer_context(&w.escrow, 1)),
        (SWEEP, w.transfer_context(&w.builder_payout, 1)),
    ] {
        assert_eq!(w.agent_refusal(&[id], &[context]), CONTEXT_RULE_NOT_FOUND);
    }
}

#[test]
fn agent_key_withdraws_a_deferred_payout() {
    let w = setup();
    let job = w.client_funded_job();
    let (call, deliverable) = w.submit_call(job);
    w.by_agent(&[ESCROW], call);
    w.escrow().submit(&w.account, &job, &deliverable);

    // A deauthorized balance makes the payout fail, so the escrow defers it.
    w.env.mock_all_auths();
    w.issuer.set_flag(IssuerFlags::RevocableFlag);
    let asset = StellarAssetClient::new(&w.env, &w.usdc);
    asset.set_authorized(&w.account, &false);
    w.escrow()
        .complete(&w.client, &job, &BytesN::from_array(&w.env, &[1; 32]));
    asset.set_authorized(&w.account, &true);
    let owed = w.escrow().claimable(&w.account, &w.usdc);
    assert_eq!(owed, BUDGET);

    let held = w.token().balance(&w.account);
    let args = (w.account.clone(), w.usdc.clone()).into_val(&w.env);
    w.by_agent(
        &[ESCROW],
        invocation(&w.env, &w.escrow, "withdraw", args, std::vec![]),
    );
    w.escrow().withdraw(&w.account, &w.usdc);
    assert_eq!(w.token().balance(&w.account), held + owed);
}

#[test]
fn the_admin_adds_a_rule_for_a_replacement_escrow() {
    let w = setup();
    let new_escrow = Address::generate(&w.env);
    let rule_type = ContextRuleType::CallContract(new_escrow.clone());
    let name = String::from_str(&w.env, "escrow v2");
    let valid_until: Option<u32> = None;
    let signers = vec![&w.env, w.agent_signer.clone()];
    let params: Val = crate::params::AgentPolicyParams {
        functions: vec![&w.env, symbol_short!("submit")],
        payees: Vec::new(&w.env),
        draw_limit: 0,
        draw_period: 0,
    }
    .into_val(&w.env);
    let policies: Map<Address, Val> = Map::from_array(&w.env, [(w.agent_policy.clone(), params)]);
    let args = (
        rule_type.clone(),
        name.clone(),
        valid_until,
        signers.clone(),
        policies.clone(),
    )
        .into_val(&w.env);
    w.by_admin(invocation(
        &w.env,
        &w.account,
        "add_context_rule",
        args,
        std::vec![],
    ));
    let rule = AgentAccountClient::new(&w.env, &w.account).add_context_rule(
        &rule_type,
        &name,
        &valid_until,
        &signers,
        &policies,
    );

    let args: Vec<Val> = (w.account.clone(), 1_u64).into_val(&w.env);
    let context = w.context(&new_escrow, "submit", args);
    assert!(w.agent_check(&[rule.id], &[context]).is_ok());
}

#[test]
fn the_rules_can_be_read_back_before_binding() {
    let w = setup();
    let account = AgentAccountClient::new(&w.env, &w.account);
    let policy = AgentPolicyContractClient::new(&w.env, &w.agent_policy);
    assert_eq!(account.get_context_rules_count(), 4);

    let admin = account.get_context_rule(&ADMIN);
    assert_eq!(admin.context_type, ContextRuleType::Default);
    assert_eq!(admin.signers, vec![&w.env, w.admin_signer.clone()]);
    assert!(admin.policies.is_empty());

    for (id, contract, policies) in [
        (ESCROW, &w.escrow, 1),
        (USDC, &w.usdc, 2),
        (SWEEP, &w.usdc, 1),
    ] {
        let rule = account.get_context_rule(&id);
        assert_eq!(
            rule.context_type,
            ContextRuleType::CallContract(contract.clone())
        );
        assert_eq!(rule.signers, vec![&w.env, w.agent_signer.clone()]);
        assert_eq!(rule.policies.len(), policies);
        assert!(rule.policies.contains(&w.agent_policy));
        assert_eq!(rule.valid_until, None);
    }
    assert!(account
        .get_context_rule(&USDC)
        .policies
        .contains(&w.spending_policy));

    assert_eq!(policy.get_params(&ESCROW, &w.account).functions.len(), 8);
    assert_eq!(
        policy.get_params(&USDC, &w.account).payees,
        vec![&w.env, w.escrow.clone()]
    );
    assert_eq!(
        policy.get_params(&SWEEP, &w.account).payees,
        vec![&w.env, w.builder_payout.clone()]
    );
    assert_eq!(
        policy.get_child_limit(&ESCROW, &w.account).spending_limit,
        LIMIT
    );
    let cap = SpendingPolicyContractClient::new(&w.env, &w.spending_policy)
        .get_spending_limit(&USDC, &w.account);
    assert_eq!((cap.spending_limit, cap.period_ledgers), (LIMIT, PERIOD));
}

#[test]
fn a_use_of_a_rule_extends_the_policy_storage() {
    let w = setup();
    let key = AgentPolicyKey::Rule(w.account.clone(), ESCROW);
    let ttl = |w: &World| {
        w.env.as_contract(&w.agent_policy, || {
            w.env.storage().persistent().get_ttl(&key)
        })
    };
    w.env
        .ledger()
        .set_sequence_number(START_LEDGER + 2 * PERIOD);
    let before = ttl(&w);
    assert!(w.agent_check(&[ESCROW], &[w.submit_context(1)]).is_ok());
    assert!(ttl(&w) > before);
    assert_eq!(ttl(&w), 30 * PERIOD);
}

#[test]
fn the_admin_revokes_the_agent_key() {
    let w = setup();
    let job = w.client_funded_job();
    let args = (ESCROW,).into_val(&w.env);
    w.authorize(
        Some((&w.admin_signer, &w.admin_key)),
        &[ADMIN],
        invocation(&w.env, &w.account, "remove_context_rule", args, std::vec![]),
    );
    AgentAccountClient::new(&w.env, &w.account).remove_context_rule(&ESCROW);

    let (call, deliverable) = w.submit_call(job);
    w.by_agent(&[ESCROW], call);
    assert!(w
        .escrow()
        .try_submit(&w.account, &job, &deliverable)
        .is_err());
}

#[test]
fn the_agent_key_cannot_change_the_rules() {
    let w = setup();
    let args = (ESCROW,).into_val(&w.env);
    w.by_agent(
        &[ADMIN],
        invocation(&w.env, &w.account, "remove_context_rule", args, std::vec![]),
    );
    assert!(AgentAccountClient::new(&w.env, &w.account)
        .try_remove_context_rule(&ESCROW)
        .is_err());
}

/// What a `G` account's auth entry carries.
#[contracttype]
struct AccountSignature {
    public_key: BytesN<32>,
    signature: BytesN<64>,
}

/// A builder `G` account in the sandbox ledger, with its key as the master
/// signer. It signs `sha256(HashIdPreimage)`, which is what a wallet's
/// `signAuthEntry` signs.
struct Builder {
    key: SigningKey,
    address: Address,
}

impl Builder {
    fn new(env: &Env) -> Self {
        let key = SigningKey::from_bytes(&[3; 32]);
        let id = xdr::AccountId(xdr::PublicKey::PublicKeyTypeEd25519(xdr::Uint256(
            key.verifying_key().to_bytes(),
        )));
        let ledger_key = std::rc::Rc::new(xdr::LedgerKey::Account(xdr::LedgerKeyAccount {
            account_id: id.clone(),
        }));
        let entry = std::rc::Rc::new(xdr::LedgerEntry {
            last_modified_ledger_seq: 0,
            data: xdr::LedgerEntryData::Account(xdr::AccountEntry {
                account_id: id.clone(),
                balance: 0,
                seq_num: xdr::SequenceNumber(0),
                num_sub_entries: 0,
                inflation_dest: None,
                flags: 0,
                home_domain: Default::default(),
                thresholds: xdr::Thresholds([1, 0, 0, 0]),
                signers: Default::default(),
                ext: xdr::AccountEntryExt::V0,
            }),
            ext: xdr::LedgerEntryExt::V0,
        });
        env.host()
            .add_ledger_entry(&ledger_key, &entry, None)
            .unwrap();
        let address =
            Address::try_from_val(env, &ScVal::Address(xdr::ScAddress::Account(id))).unwrap();
        Builder { key, address }
    }
}

fn payload_of(env: &Env, nonce: i64, root: &SorobanAuthorizedInvocation) -> BytesN<32> {
    let preimage = HashIdPreimage::SorobanAuthorization(HashIdPreimageSorobanAuthorization {
        network_id: XdrHash(env.ledger().get().network_id),
        nonce,
        signature_expiration_ledger: EXPIRATION_LEDGER,
        invocation: root.clone(),
    });
    let xdr = preimage.to_xdr(Limits::none()).unwrap();
    env.crypto()
        .sha256(&Bytes::from_slice(env, &xdr))
        .to_bytes()
}

fn entry_of(
    address: &Address,
    nonce: i64,
    signature: ScVal,
    root: SorobanAuthorizedInvocation,
) -> SorobanAuthorizationEntry {
    SorobanAuthorizationEntry {
        credentials: SorobanCredentials::Address(SorobanAddressCredentials {
            address: address.into(),
            nonce,
            signature_expiration_ledger: EXPIRATION_LEDGER,
            signature,
        }),
        root_invocation: root,
    }
}

fn wallet_entry(
    env: &Env,
    builder: &Builder,
    key: &SigningKey,
    nonce: i64,
    root: SorobanAuthorizedInvocation,
) -> SorobanAuthorizationEntry {
    let payload = payload_of(env, nonce, &root);
    let signature = AccountSignature {
        public_key: BytesN::from_array(env, builder.key.verifying_key().as_bytes()),
        signature: BytesN::from_array(env, &key.sign(&payload.to_array()).to_bytes()),
    };
    let signatures: Val = vec![env, signature].into_val(env);
    entry_of(
        &builder.address,
        nonce,
        ScVal::try_from_val(env, &signatures).unwrap(),
        root,
    )
}

/// The two entries of an admin action by a `Delegated` builder: the account's,
/// which names the builder and holds no signature, and the builder's own over
/// `__check_auth(AuthDigestPreimage)`. Simulation does not return the second.
fn delegated_admin_entries(
    w: &World,
    builder: &Builder,
    key: &SigningKey,
    root: SorobanAuthorizedInvocation,
) -> [SorobanAuthorizationEntry; 2] {
    let env = &w.env;
    let payload = payload_of(env, 1, &root);
    let ids = vec![env, ADMIN];
    let mut signers: Map<Signer, Bytes> = Map::new(env);
    signers.set(Signer::Delegated(builder.address.clone()), Bytes::new(env));
    let signature: Val = AuthPayload {
        signers,
        context_rule_ids: ids.clone(),
    }
    .into_val(env);
    let account = entry_of(
        &w.account,
        1,
        ScVal::try_from_val(env, &signature).unwrap(),
        root,
    );
    let preimage = AuthDigestPreimage {
        account: w.account.clone(),
        signature_payload: payload,
        context_rule_ids: ids,
    };
    let check_auth = invocation(
        env,
        &w.account,
        "__check_auth",
        (preimage,).into_val(env),
        std::vec![],
    );
    [account, wallet_entry(env, builder, key, 2, check_auth)]
}

fn delegated_world() -> (World, Builder) {
    let env = Env::default();
    let builder = Builder::new(&env);
    let admin = Signer::Delegated(builder.address.clone());
    (setup_with(env, Some(admin)), builder)
}

#[test]
fn a_delegated_builder_points_the_agent_wallet_at_the_account() {
    let (w, builder) = delegated_world();
    let registry = IdentityRegistryContractClient::new(&w.env, &w.registry);
    w.env.mock_all_auths();
    let agent_id = registry.register(&builder.address);
    let args: Vec<Val> = (builder.address.clone(), agent_id, w.account.clone()).into_val(&w.env);
    let root = invocation(&w.env, &w.registry, "set_agent_wallet", args, std::vec![]);
    // As the agent's owner the builder also authorizes the call itself. That
    // entry has to hold `__check_auth` as a sub-invocation: the host does not
    // match a second entry of an address inside a call it is already
    // authorizing.
    let entries = |key: &SigningKey| {
        let [account, check_auth] = delegated_admin_entries(&w, &builder, key, root.clone());
        let mut owner = root.clone();
        owner.sub_invocations = std::vec![check_auth.root_invocation].try_into().unwrap();
        [wallet_entry(&w.env, &builder, key, 3, owner), account]
    };
    let set = || registry.try_set_agent_wallet(&builder.address, &agent_id, &w.account);

    // Two separate builder entries are refused.
    let [account, check_auth] = delegated_admin_entries(&w, &builder, &builder.key, root.clone());
    let owner = wallet_entry(&w.env, &builder, &builder.key, 3, root.clone());
    w.env
        .set_auths(&[owner.clone(), account.clone(), check_auth]);
    assert!(set().is_err());
    // So is an owner entry without the sub-invocation, or another key.
    w.env.set_auths(&[owner, account]);
    assert!(set().is_err());
    w.env.set_auths(&entries(&SigningKey::from_bytes(&[9; 32])));
    assert!(set().is_err());

    w.env.set_auths(&entries(&builder.key));
    assert!(set().is_ok());
    assert_eq!(
        registry.get_agent_wallet(&agent_id),
        Some(w.account.clone())
    );
}

#[test]
fn a_delegated_builder_revokes_the_escrow_rule() {
    let (w, builder) = delegated_world();
    let account = AgentAccountClient::new(&w.env, &w.account);
    let root = invocation(
        &w.env,
        &w.account,
        "remove_context_rule",
        (ESCROW,).into_val(&w.env),
        std::vec![],
    );
    let [entry, _] = delegated_admin_entries(&w, &builder, &builder.key, root.clone());
    w.env.set_auths(&[entry]);
    assert!(account.try_remove_context_rule(&ESCROW).is_err());

    w.env
        .set_auths(&delegated_admin_entries(&w, &builder, &builder.key, root));
    assert!(account.try_remove_context_rule(&ESCROW).is_ok());
    assert_eq!(
        w.agent_refusal(&[ESCROW], &[w.submit_context(1)]),
        CONTEXT_RULE_NOT_FOUND
    );
}

/// Sandbox estimate for one account. Needs `stellar contract build` first:
/// `cargo test cost -- --ignored --nocapture`.
#[test]
#[ignore]
fn cost_of_one_account_and_one_submit() {
    let read = |name: &str| {
        let path = std::format!(
            "{}/../target/wasm32v1-none/release/spike_{name}.wasm",
            env!("CARGO_MANIFEST_DIR")
        );
        std::fs::read(path).expect("run `stellar contract build` first")
    };
    let env = Env::default();
    env.mock_all_auths();
    env.ledger().set_sequence_number(START_LEDGER);
    let report = |what: &str| {
        std::println!(
            "== {what}\n{:?}\n{:?}",
            env.cost_estimate().resources(),
            env.cost_estimate().fee()
        );
    };
    let verifier = env.register(read("verifier").as_slice(), ());
    let agent_policy = env.register(read("agent_policy").as_slice(), ());
    let spending_policy = env.register(read("spending_policy").as_slice(), ());
    env.deployer()
        .upload_contract_wasm(Bytes::from_slice(&env, &read("account")));
    report("upload account wasm (once per version)");

    let admin = signer(&env, &verifier, &SigningKey::from_bytes(&[1; 32]));
    let agent = signer(&env, &verifier, &SigningKey::from_bytes(&[2; 32]));
    let usdc = env
        .register_stellar_asset_contract_v2(Address::generate(&env))
        .address();
    let escrow = Address::generate(&env);
    env.register(
        read("account").as_slice(),
        (
            admin,
            agent,
            escrow.clone(),
            usdc,
            agent_policy,
            spending_policy,
            vec![&env, escrow],
            Address::generate(&env),
            LIMIT,
            PERIOD,
        ),
    );
    report("deploy one account (constructor, four rules)");
}
