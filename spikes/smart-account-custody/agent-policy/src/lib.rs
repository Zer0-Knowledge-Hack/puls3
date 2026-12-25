//! Spike (#566): what OpenZeppelin does not ship. A context rule names one
//! contract; this policy narrows it to a list of functions, and for `transfer`
//! to a list of payees. A child job is paid from a job reserve with no token
//! transfer, so the policy also meters its `budget + reserve`, with
//! OpenZeppelin's rolling spending limit. One deployment serves every account
//! and rule.
#![no_std]
use soroban_sdk::{
    auth::{Context, ContractContext},
    contract, contracterror, contractimpl, contracttype, panic_with_error, symbol_short, Address,
    Env, IntoVal, Symbol, TryFromVal, Vec,
};
use stellar_accounts::{
    policies::{
        spending_limit::{self, SpendingLimitAccountParams, SpendingLimitData},
        Policy,
    },
    smart_account::{ContextRule, Signer},
};

#[contracterror]
#[derive(Copy, Clone, Debug, Eq, PartialEq)]
#[repr(u32)]
pub enum AgentPolicyError {
    MissingSignature = 1,
    FunctionNotAllowed = 2,
    PayeeNotAllowed = 3,
    InvalidArguments = 4,
}

/// Argument positions of the escrow's `create_child_job`.
const CHILD_ARGS: u32 = 9;
const CHILD_BUDGET: u32 = 7;
const CHILD_RESERVE: u32 = 8;

const DAY_IN_LEDGERS: u32 = 17_280;
const TTL_EXTEND: u32 = 30 * DAY_IN_LEDGERS;
const TTL_THRESHOLD: u32 = TTL_EXTEND - DAY_IN_LEDGERS;

#[contracttype]
#[derive(Clone)]
pub struct AgentPolicyParams {
    pub functions: Vec<Symbol>,
    pub payees: Vec<Address>,
    /// Cap on `budget + reserve` of child jobs; 0 installs no meter, and
    /// `create_child_job` is then refused.
    pub draw_limit: i128,
    pub draw_period: u32,
}

#[contracttype]
pub enum DataKey {
    Rule(Address, u32),
}

#[contract]
pub struct AgentPolicyContract;

#[contractimpl]
impl Policy for AgentPolicyContract {
    type AccountParams = AgentPolicyParams;

    fn enforce(
        e: &Env,
        context: Context,
        authenticated_signers: Vec<Signer>,
        context_rule: ContextRule,
        smart_account: Address,
    ) {
        smart_account.require_auth();
        // A rule with policies does not require its signers by itself: without
        // this check a payload with no signature would be accepted.
        if authenticated_signers.len() != context_rule.signers.len() {
            panic_with_error!(e, AgentPolicyError::MissingSignature);
        }
        let key = DataKey::Rule(smart_account.clone(), context_rule.id);
        let params: AgentPolicyParams = e.storage().persistent().get(&key).unwrap();
        e.storage()
            .persistent()
            .extend_ttl(&key, TTL_THRESHOLD, TTL_EXTEND);
        let Context::Contract(ContractContext {
            contract,
            fn_name,
            args,
        }) = context
        else {
            panic_with_error!(e, AgentPolicyError::FunctionNotAllowed);
        };
        if !params.functions.contains(&fn_name) {
            panic_with_error!(e, AgentPolicyError::FunctionNotAllowed);
        }
        if fn_name == symbol_short!("transfer") {
            // `to` must decode as a plain address; anything else is refused.
            let payee = args
                .get(1)
                .and_then(|to| Address::try_from_val(e, &to).ok());
            if !payee.is_some_and(|to| params.payees.contains(&to)) {
                panic_with_error!(e, AgentPolicyError::PayeeNotAllowed);
            }
        }
        if fn_name == Symbol::new(e, "create_child_job") {
            let amount = |index| {
                args.get(index)
                    .and_then(|value| i128::try_from_val(e, &value).ok())
            };
            let drawn = match (amount(CHILD_BUDGET), amount(CHILD_RESERVE)) {
                (Some(budget), Some(reserve)) if args.len() == CHILD_ARGS => {
                    budget.checked_add(reserve)
                }
                _ => None,
            };
            let Some(drawn) = drawn else {
                panic_with_error!(e, AgentPolicyError::InvalidArguments);
            };
            // The library meters `transfer` contexts, so the draw is handed to
            // it in that shape. Without an installed meter it panics.
            let as_transfer = Context::Contract(ContractContext {
                contract,
                fn_name: symbol_short!("transfer"),
                args: (smart_account.clone(), smart_account.clone(), drawn).into_val(e),
            });
            spending_limit::enforce(
                e,
                &as_transfer,
                &authenticated_signers,
                &context_rule,
                &smart_account,
            );
        }
    }

    fn install(
        e: &Env,
        install_params: AgentPolicyParams,
        context_rule: ContextRule,
        smart_account: Address,
    ) {
        smart_account.require_auth();
        let key = DataKey::Rule(smart_account.clone(), context_rule.id);
        e.storage().persistent().set(&key, &install_params);
        e.storage()
            .persistent()
            .extend_ttl(&key, TTL_THRESHOLD, TTL_EXTEND);
        if install_params.draw_limit > 0 {
            let limit = SpendingLimitAccountParams {
                spending_limit: install_params.draw_limit,
                period_ledgers: install_params.draw_period,
            };
            spending_limit::install(e, &limit, &context_rule, &smart_account);
        }
    }

    fn uninstall(e: &Env, context_rule: ContextRule, smart_account: Address) {
        smart_account.require_auth();
        let key = DataKey::Rule(smart_account.clone(), context_rule.id);
        let params: Option<AgentPolicyParams> = e.storage().persistent().get(&key);
        if params.is_some_and(|p| p.draw_limit > 0) {
            spending_limit::uninstall(e, &context_rule, &smart_account);
        }
        e.storage().persistent().remove(&key);
    }
}

#[contractimpl]
impl AgentPolicyContract {
    /// Changes the child-job cap; needs the account's authorization (the
    /// library call requires it).
    pub fn set_child_limit(
        e: &Env,
        child_limit: i128,
        context_rule: ContextRule,
        smart_account: Address,
    ) {
        spending_limit::set_spending_limit(e, child_limit, &context_rule, &smart_account)
    }

    /// What a client reads to check a rule before binding the account.
    pub fn get_params(e: &Env, context_rule_id: u32, smart_account: Address) -> AgentPolicyParams {
        let key = DataKey::Rule(smart_account, context_rule_id);
        e.storage().persistent().get(&key).unwrap()
    }

    pub fn get_child_limit(
        e: &Env,
        context_rule_id: u32,
        smart_account: Address,
    ) -> SpendingLimitData {
        spending_limit::get_spending_limit_data(e, context_rule_id, &smart_account)
    }
}
