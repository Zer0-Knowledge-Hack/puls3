//! Spike (#566): a minimal agent wallet on OpenZeppelin's smart account.
//!
//! The constructor creates every rule, so one transaction deploys a usable
//! account:
//!   0. Default: the admin (builder) may do anything, including revoking rules.
//!   1. Escrow: the agent key, limited to the calls an agent makes. Child jobs
//!      are metered by `budget + reserve` under a cap.
//!   2. USDC: the agent key, `transfer` only, to listed payees, under a cap.
//!   3. Sweep: the agent key, `transfer` only, to the payout address, no cap.
#![no_std]
use soroban_sdk::{
    auth::{Context, CustomAccountInterface},
    contract, contractimpl,
    crypto::Hash,
    map, symbol_short, vec, Address, BytesN, Env, IntoVal, Map, String, Symbol, Val, Vec,
};
use stellar_accounts::{
    policies::spending_limit::SpendingLimitAccountParams,
    smart_account::{
        add_context_rule, do_check_auth, remove_context_rule, AuthDigestPreimage, AuthPayload,
        ContextRule, ContextRuleType, Signer, SmartAccount, SmartAccountError,
    },
};

pub mod params {
    use soroban_sdk::{contracttype, Address, Symbol, Vec};

    /// Mirrors the agent policy's install parameters.
    #[contracttype]
    #[derive(Clone)]
    pub struct AgentPolicyParams {
        pub functions: Vec<Symbol>,
        pub payees: Vec<Address>,
        /// Cap on `budget + reserve` of child jobs; 0 installs no meter.
        pub draw_limit: i128,
        pub draw_period: u32,
    }
}

#[contract]
pub struct AgentAccount;

#[contractimpl]
impl AgentAccount {
    #[allow(clippy::too_many_arguments)]
    pub fn __constructor(
        e: &Env,
        admin: Signer,
        agent: Signer,
        escrow: Address,
        usdc: Address,
        agent_policy: Address,
        spending_policy: Address,
        payees: Vec<Address>,
        payout: Address,
        spending_limit: i128,
        period_ledgers: u32,
    ) {
        add_context_rule(
            e,
            &ContextRuleType::Default,
            &String::from_str(e, "admin"),
            None,
            &vec![e, admin],
            &Map::new(e),
        );

        let escrow_calls: Vec<Symbol> = vec![
            e,
            Symbol::new(e, "create_job"),
            symbol_short!("fund"),
            Symbol::new(e, "fund_with_reserve"),
            Symbol::new(e, "create_child_job"),
            symbol_short!("submit"),
            symbol_short!("complete"),
            symbol_short!("reject"),
            symbol_short!("withdraw"),
        ];
        let escrow_policy: Val = params::AgentPolicyParams {
            functions: escrow_calls,
            payees: Vec::new(e),
            draw_limit: spending_limit,
            draw_period: period_ledgers,
        }
        .into_val(e);
        add_context_rule(
            e,
            &ContextRuleType::CallContract(escrow),
            &String::from_str(e, "escrow"),
            None,
            &vec![e, agent.clone()],
            &map![e, (agent_policy.clone(), escrow_policy)],
        );

        let payee_policy: Val = params::AgentPolicyParams {
            functions: vec![e, symbol_short!("transfer")],
            payees,
            draw_limit: 0,
            draw_period: 0,
        }
        .into_val(e);
        let sweep_policy: Val = params::AgentPolicyParams {
            functions: vec![e, symbol_short!("transfer")],
            payees: vec![e, payout],
            draw_limit: 0,
            draw_period: 0,
        }
        .into_val(e);
        let cap: Val = SpendingLimitAccountParams {
            spending_limit,
            period_ledgers,
        }
        .into_val(e);
        add_context_rule(
            e,
            &ContextRuleType::CallContract(usdc.clone()),
            &String::from_str(e, "usdc"),
            None,
            &vec![e, agent.clone()],
            &map![
                e,
                (agent_policy.clone(), payee_policy),
                (spending_policy, cap)
            ],
        );
        add_context_rule(
            e,
            &ContextRuleType::CallContract(usdc),
            &String::from_str(e, "sweep"),
            None,
            &vec![e, agent],
            &map![e, (agent_policy, sweep_policy)],
        );
    }

    /// Removes several rules with one admin authorization, so revoking the
    /// agent key is a single action.
    pub fn revoke(e: &Env, rule_ids: Vec<u32>) {
        e.current_contract_address().require_auth();
        for id in rule_ids.iter() {
            remove_context_rule(e, id);
        }
    }
}

#[contractimpl]
impl CustomAccountInterface for AgentAccount {
    type Error = SmartAccountError;
    type Signature = AuthPayload;

    fn __check_auth(
        e: Env,
        signature_payload: Hash<32>,
        signatures: AuthPayload,
        auth_contexts: Vec<Context>,
    ) -> Result<(), Self::Error> {
        do_check_auth(&e, &signature_payload, &signatures, &auth_contexts)
    }
}

#[contractimpl(contracttrait)]
impl SmartAccount for AgentAccount {}

/// Re-exported so callers can name the rule type the trait returns.
pub type Rule = ContextRule;

#[cfg(test)]
mod test;
