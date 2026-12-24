//! Every call under test goes through the real `__check_auth` with a real
//! Ed25519 signature; `mock_all_auths` is used only to build the fixtures.
extern crate std;

use ed25519_dalek::{Signer as _, SigningKey};
use escrow::{EscrowContract, EscrowContractClient, JobState};
use identity_registry::{IdentityRegistryContract, IdentityRegistryContractClient};
use soroban_sdk::{
    testutils::{Address as _, Ledger as _},
    token::{StellarAssetClient, TokenClient},
    vec,
    xdr::{
        Hash as XdrHash, HashIdPreimage, HashIdPreimageSorobanAuthorization, InvokeContractArgs,
        Limits, ScVal, SorobanAddressCredentials, SorobanAuthorizationEntry,
        SorobanAuthorizedFunction, SorobanAuthorizedInvocation, SorobanCredentials, WriteXdr,
    },
    Address, Bytes, BytesN, Env, IntoVal, Map, String, TryFromVal, Val, Vec,
};
use spike_agent_policy::AgentPolicyContract;
use spike_spending_policy::SpendingPolicyContract;
use spike_verifier::Ed25519VerifierContract;
use stellar_accounts::smart_account::{AuthDigestPreimage, AuthPayload, Signer};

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

struct World {
    env: Env,
    escrow: Address,
    registry: Address,
    usdc: Address,
    account: Address,
    builder_payout: Address,
    admin_signer: Signer,
    agent_signer: Signer,
    admin_key: SigningKey,
    agent_key: SigningKey,
    agent_id: u32,
    client: Address,
    nonce: core::cell::Cell<i64>,
}

fn signer(env: &Env, verifier: &Address, key: &SigningKey) -> Signer {
    Signer::External(
        verifier.clone(),
        Bytes::from_array(env, key.verifying_key().as_bytes()),
    )
}

fn setup() -> World {
    let env = Env::default();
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
    let usdc = env
        .register_stellar_asset_contract_v2(Address::generate(&env))
        .address();
    EscrowContractClient::new(&env, &escrow).set_token_allowed(&escrow_admin, &usdc, &true);

    let verifier = env.register(Ed25519VerifierContract, ());
    let agent_policy = env.register(AgentPolicyContract, ());
    let spending_policy = env.register(SpendingPolicyContract, ());

    let admin_key = SigningKey::from_bytes(&[1; 32]);
    let agent_key = SigningKey::from_bytes(&[2; 32]);
    let admin_signer = signer(&env, &verifier, &admin_key);
    let agent_signer = signer(&env, &verifier, &agent_key);
    let builder_payout = Address::generate(&env);

    let account = env.register(
        AgentAccount,
        (
            admin_signer.clone(),
            agent_signer.clone(),
            escrow.clone(),
            usdc.clone(),
            agent_policy,
            spending_policy,
            vec![&env, escrow.clone(), builder_payout.clone()],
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
        account,
        builder_payout,
        admin_signer,
        agent_signer,
        admin_key,
        agent_key,
        agent_id,
        client,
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
        let mut ids = Vec::new(env);
        for id in rules {
            ids.push_back(*id);
        }
        let digest = AuthDigestPreimage {
            account: self.account.clone(),
            signature_payload: payload,
            context_rule_ids: ids.clone(),
        }
        .digest(env);
        let mut signers: Map<Signer, Bytes> = Map::new(env);
        if let Some((signer, key)) = by {
            let signature = key.sign(&digest.to_array()).to_bytes();
            signers.set(signer.clone(), Bytes::from_array(env, &signature));
        }
        let signature: Val = AuthPayload {
            signers,
            context_rule_ids: ids,
        }
        .into_val(env);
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
    w.authorize(Some((&w.agent_signer, &stranger)), &[ESCROW], call);
    assert!(w
        .escrow()
        .try_submit(&w.account, &job, &deliverable)
        .is_err());
}

#[test]
fn agent_key_cannot_call_an_escrow_function_off_the_list() {
    let w = setup();
    let args = (w.account.clone(), w.usdc.clone()).into_val(&w.env);
    w.by_agent(
        &[ESCROW],
        invocation(&w.env, &w.escrow, "withdraw", args, std::vec![]),
    );
    let result = w.escrow().try_withdraw(&w.account, &w.usdc);
    // Refused by authorization, not by the contract's own NothingToWithdraw.
    assert!(matches!(result, Err(Err(_))), "{result:?}");
}

#[test]
fn agent_key_transfers_only_to_listed_payees() {
    let w = setup();
    let stranger = Address::generate(&w.env);
    assert!(!w.transfer(&[USDC], &stranger, 1));
    assert_eq!(w.token().balance(&stranger), 0);
    assert!(w.transfer(&[USDC], &w.builder_payout, BUDGET));
    assert_eq!(w.token().balance(&w.builder_payout), BUDGET);
}

#[test]
fn agent_key_cannot_approve_an_allowance() {
    let w = setup();
    let spender = Address::generate(&w.env);
    let args = (
        w.account.clone(),
        spender.clone(),
        BUDGET,
        EXPIRATION_LEDGER,
    )
        .into_val(&w.env);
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
    assert!(!w.transfer(&[ADMIN], &stranger, 1));
}

#[test]
fn the_cap_bounds_what_leaves_the_account() {
    let w = setup();
    let (provider, id) = w.other_agent();
    assert!(w.hire(&provider, id).is_some());
    assert!(w.hire(&provider, id).is_some());
    // A third hire would pass 2.5 USDC in the period.
    assert!(w.hire(&provider, id).is_none());
    assert_eq!(w.token().balance(&w.account), 8 * BUDGET);
}

#[test]
fn a_sweep_to_the_builder_uses_the_same_cap() {
    let w = setup();
    assert!(w.transfer(&[USDC], &w.builder_payout, 2 * BUDGET));
    let (provider, id) = w.other_agent();
    assert!(w.hire(&provider, id).is_none());
}

#[test]
fn the_cap_frees_up_after_the_period() {
    let w = setup();
    assert!(w.transfer(&[USDC], &w.builder_payout, LIMIT));
    assert!(!w.transfer(&[USDC], &w.builder_payout, 1));
    w.env
        .ledger()
        .set_sequence_number(START_LEDGER + PERIOD + 1);
    assert!(w.transfer(&[USDC], &w.builder_payout, 1));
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
            LIMIT,
            PERIOD,
        ),
    );
    report("deploy one account (constructor, three rules)");
}
