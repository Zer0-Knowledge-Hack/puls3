//! Spike (#566): what OpenZeppelin does not ship. A context rule names one
//! contract; this policy narrows it to a list of functions, and for `transfer`
//! to a list of payees. One deployment serves every account and rule.
#![no_std]
use soroban_sdk::{
    auth::{Context, ContractContext},
    contract, contracterror, contractimpl, contracttype, panic_with_error, symbol_short, Address,
    Env, Symbol, TryFromVal, Vec,
};
use stellar_accounts::{
    policies::Policy,
    smart_account::{ContextRule, Signer},
};

#[contracterror]
#[derive(Copy, Clone, Debug, Eq, PartialEq)]
#[repr(u32)]
pub enum AgentPolicyError {
    MissingSignature = 1,
    FunctionNotAllowed = 2,
    PayeeNotAllowed = 3,
}

#[contracttype]
#[derive(Clone)]
pub struct AgentPolicyParams {
    pub functions: Vec<Symbol>,
    pub payees: Vec<Address>,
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
        let key = DataKey::Rule(smart_account, context_rule.id);
        let params: AgentPolicyParams = e.storage().persistent().get(&key).unwrap();
        let Context::Contract(ContractContext { fn_name, args, .. }) = context else {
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
    }

    fn install(
        e: &Env,
        install_params: AgentPolicyParams,
        context_rule: ContextRule,
        smart_account: Address,
    ) {
        smart_account.require_auth();
        let key = DataKey::Rule(smart_account, context_rule.id);
        e.storage().persistent().set(&key, &install_params);
    }

    fn uninstall(e: &Env, context_rule: ContextRule, smart_account: Address) {
        smart_account.require_auth();
        let key = DataKey::Rule(smart_account, context_rule.id);
        e.storage().persistent().remove(&key);
    }
}
