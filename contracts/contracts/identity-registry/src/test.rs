#![cfg(test)]

extern crate std;

use super::*;
use soroban_sdk::testutils::storage::{Instance as _, Persistent as _};
use soroban_sdk::testutils::{Address as _, Events as _, Ledger as _, MockAuth, MockAuthInvoke};
use soroban_sdk::{
    map as soroban_map, vec as soroban_vec, Event as _, FromVal as _, IntoVal, Map, Symbol, Val,
};

fn setup() -> (Env, Address) {
    setup_with_auth(true)
}

fn client<'a>(env: &'a Env, contract_id: &'a Address) -> IdentityRegistryContractClient<'a> {
    IdentityRegistryContractClient::new(env, contract_id)
}

fn setup_with_auth(mock_all: bool) -> (Env, Address) {
    let env = Env::default();
    if mock_all {
        env.mock_all_auths();
    }
    let admin = Address::generate(&env);
    let contract_id = env.register(
        IdentityRegistryContract,
        (
            &admin,
            &String::from_str(&env, "Puls3 Agent"),
            &String::from_str(&env, "P3A"),
        ),
    );
    (env, contract_id)
}

fn test_uri(env: &Env, path: &str) -> String {
    String::from_str(env, path)
}

#[test]
fn constructor_sets_name_symbol_version_and_zero_agents() {
    let (env, contract_id) = setup();
    let client = client(&env, &contract_id);
    assert_eq!(client.name(), test_uri(&env, "Puls3 Agent"));
    assert_eq!(client.symbol(), test_uri(&env, "P3A"));
    assert_eq!(client.version(), test_uri(&env, "0.2.0"));
    assert_eq!(client.total_agents(), 0);
}

#[test]
fn register_mints_sequential_ids_to_caller_with_wallet() {
    let (env, contract_id) = setup();
    let client = client(&env, &contract_id);
    let owner = Address::generate(&env);
    let first = client.register(&owner);
    let second = client.register(&owner);
    assert_eq!(first, 0);
    assert_eq!(second, 1);
    assert_eq!(client.total_agents(), 2);
    assert_eq!(client.owner_of(&0), owner);
    assert_eq!(client.owner_of(&1), owner);
    assert_eq!(client.balance(&owner), 2);
    assert_eq!(client.find_owner(&0), Some(owner.clone()));
    assert!(client.agent_exists(&0));
    assert!(!client.agent_exists(&99));
    assert!(client.is_authorized_or_owner(&owner, &0));
    assert_eq!(client.get_agent_wallet(&0), Some(owner.clone()));
    // Token URI is empty when no URI was registered.
    assert_eq!(client.token_uri(&0), test_uri(&env, ""));
    // Wallet is readable as StrKey bytes through metadata.
    let wallet_bytes = client.get_metadata(&0, &test_uri(&env, AGENT_WALLET_KEY));
    assert_eq!(wallet_bytes, Some(address_str_bytes(&env, &owner)));
    // Unknown lookups stay empty and non-panicking.
    assert_eq!(client.find_owner(&99), None);
    assert!(!client.is_authorized_or_owner(&owner, &99));
    assert_eq!(
        client.try_owner_of(&99),
        Err(Ok(IdentityError::AgentNotFound))
    );
    assert_eq!(
        client.try_token_uri(&99),
        Err(Ok(IdentityError::AgentNotFound))
    );
    assert_eq!(client.try_agent_uri(&99), Err(Ok(IdentityError::UriNotSet)));
    assert_eq!(client.balance(&Address::generate(&env)), 0);
    assert_eq!(client.get_agent_wallet(&99), None);
    assert_eq!(client.get_metadata(&99, &test_uri(&env, "role")), None);
    assert_eq!(client.agent_id_by_uri(&test_uri(&env, "https://x")), None);
}

#[test]
fn register_with_uri_claims_lookup_and_token_uri() {
    let (env, contract_id) = setup();
    let client = client(&env, &contract_id);
    let owner = Address::generate(&env);
    let uri = test_uri(&env, "https://puls3.test/agents/0.json");
    let id = client.register_with_uri(&owner, &uri);
    assert_eq!(id, 0);
    assert_eq!(client.agent_uri(&id), uri);
    assert_eq!(client.token_uri(&id), uri);
    assert_eq!(client.agent_id_by_uri(&uri), Some(0));
    // An agent without a URI reports UriNotSet, like Stellar 8004.
    let bare = client.register(&owner);
    assert_eq!(
        client.try_agent_uri(&bare),
        Err(Ok(IdentityError::UriNotSet))
    );
}

#[test]
fn register_with_uri_rejects_empty_and_duplicate_uris() {
    let (env, contract_id) = setup();
    let client = client(&env, &contract_id);
    let owner = Address::generate(&env);
    let other = Address::generate(&env);
    assert_eq!(
        client.try_register_with_uri(&owner, &test_uri(&env, "")),
        Err(Ok(IdentityError::EmptyValue))
    );
    let uri = test_uri(&env, "https://puls3.test/agents/once.json");
    assert_eq!(client.register_with_uri(&owner, &uri), 0);
    assert_eq!(
        client.try_register_with_uri(&other, &uri),
        Err(Ok(IdentityError::UriAlreadyRegistered))
    );
    // Same owner registering the same URI twice is also a duplicate.
    assert_eq!(
        client.try_register_with_uri(&owner, &uri),
        Err(Ok(IdentityError::UriAlreadyRegistered))
    );
}

#[test]
fn register_full_writes_uri_and_metadata_entries() {
    let (env, contract_id) = setup();
    let client = client(&env, &contract_id);
    let owner = Address::generate(&env);
    let uri = test_uri(&env, "https://puls3.test/agents/full.json");
    let mut metadata = Vec::new(&env);
    metadata.push_back(MetadataEntry {
        key: test_uri(&env, "role"),
        value: Bytes::from_slice(&env, &[1, 2, 3]),
    });
    metadata.push_back(MetadataEntry {
        key: test_uri(&env, "endpoint"),
        value: Bytes::from_slice(&env, &[4, 5]),
    });
    let id = client.register_full(&owner, &uri, &metadata);
    assert_eq!(id, 0);
    assert_eq!(client.agent_uri(&id), uri);
    assert_eq!(
        client.get_metadata(&id, &test_uri(&env, "role")),
        Some(Bytes::from_slice(&env, &[1, 2, 3]))
    );
    assert_eq!(
        client.get_metadata(&id, &test_uri(&env, "endpoint")),
        Some(Bytes::from_slice(&env, &[4, 5]))
    );
}

#[test]
fn register_full_validates_everything_before_writing() {
    let (env, contract_id) = setup();
    let client = client(&env, &contract_id);
    let owner = Address::generate(&env);
    let uri = test_uri(&env, "https://puls3.test/agents/validated.json");
    // Reserved key aborts the whole registration.
    let mut reserved = Vec::new(&env);
    reserved.push_back(MetadataEntry {
        key: test_uri(&env, "role"),
        value: Bytes::from_slice(&env, &[1]),
    });
    reserved.push_back(MetadataEntry {
        key: test_uri(&env, AGENT_WALLET_KEY),
        value: Bytes::from_slice(&env, &[2]),
    });
    assert_eq!(
        client.try_register_full(&owner, &uri, &reserved),
        Err(Ok(IdentityError::ReservedMetadataKey))
    );
    assert_eq!(client.total_agents(), 0);
    assert_eq!(client.agent_id_by_uri(&uri), None);
    // Empty key aborts as well.
    let mut empty_key = Vec::new(&env);
    empty_key.push_back(MetadataEntry {
        key: test_uri(&env, ""),
        value: Bytes::from_slice(&env, &[1]),
    });
    assert_eq!(
        client.try_register_full(&owner, &uri, &empty_key),
        Err(Ok(IdentityError::EmptyValue))
    );
    assert_eq!(client.total_agents(), 0);
    // Too many keys (wallet plus user entries over the limit) aborts.
    let mut distinct_over = Vec::new(&env);
    for i in 0..MAX_METADATA_KEYS {
        let suffix = std::format!("key-{i:03}");
        distinct_over.push_back(MetadataEntry {
            key: String::from_str(&env, suffix.as_str()),
            value: Bytes::from_slice(&env, &[1]),
        });
    }
    assert_eq!(
        client.try_register_full(&owner, &uri, &distinct_over),
        Err(Ok(IdentityError::TooManyMetadataKeys))
    );
    assert_eq!(client.total_agents(), 0);
}

#[test]
fn set_agent_uri_updates_lookup_and_frees_old_uri() {
    let (env, contract_id) = setup();
    let client = client(&env, &contract_id);
    let owner = Address::generate(&env);
    let first = test_uri(&env, "https://puls3.test/agents/old.json");
    let second = test_uri(&env, "https://puls3.test/agents/new.json");
    let id = client.register_with_uri(&owner, &first);
    client.set_agent_uri(&owner, &id, &second);
    assert_eq!(client.agent_uri(&id), second);
    assert_eq!(client.agent_id_by_uri(&second), Some(id));
    assert_eq!(client.agent_id_by_uri(&first), None);
    // The new index entry gets the same TTL as the URI it points to.
    assert_eq!(
        env.as_contract(&contract_id, || env
            .storage()
            .persistent()
            .get_ttl(&DataKey::UriIndex(second.clone()))),
        TTL_BUMP
    );
    // The freed URI can be claimed by another agent.
    let other = Address::generate(&env);
    let taken = client.register_with_uri(&other, &first);
    assert_eq!(client.agent_id_by_uri(&first), Some(taken));
}

#[test]
fn set_agent_uri_rejects_bad_input_and_strangers() {
    let (env, contract_id) = setup();
    let client = client(&env, &contract_id);
    let owner = Address::generate(&env);
    let stranger = Address::generate(&env);
    let uri = test_uri(&env, "https://puls3.test/agents/owned.json");
    let taken_uri = test_uri(&env, "https://puls3.test/agents/taken.json");
    let id = client.register_with_uri(&owner, &uri);
    client.register_with_uri(&stranger, &taken_uri);
    assert_eq!(
        client.try_set_agent_uri(&owner, &99, &test_uri(&env, "https://x")),
        Err(Ok(IdentityError::AgentNotFound))
    );
    assert_eq!(
        client.try_set_agent_uri(&stranger, &id, &test_uri(&env, "https://evil")),
        Err(Ok(IdentityError::NotOwnerOrApproved))
    );
    assert_eq!(
        client.try_set_agent_uri(&owner, &id, &test_uri(&env, "")),
        Err(Ok(IdentityError::EmptyValue))
    );
    assert_eq!(
        client.try_set_agent_uri(&owner, &id, &taken_uri),
        Err(Ok(IdentityError::UriAlreadyRegistered))
    );
}

#[test]
fn set_metadata_round_trips_and_validates() {
    let (env, contract_id) = setup();
    let client = client(&env, &contract_id);
    let owner = Address::generate(&env);
    let stranger = Address::generate(&env);
    let id = client.register(&owner);
    let key = test_uri(&env, "description");
    let value = Bytes::from_slice(&env, &[9, 9, 9]);
    client.set_metadata(&owner, &id, &key, &value);
    assert_eq!(client.get_metadata(&id, &key), Some(value));
    // Overwriting the same key keeps working.
    let updated = Bytes::from_slice(&env, &[7]);
    client.set_metadata(&owner, &id, &key, &updated);
    assert_eq!(client.get_metadata(&id, &key), Some(updated));
    // Failures.
    assert_eq!(
        client.try_set_metadata(&stranger, &id, &key, &Bytes::from_slice(&env, &[1])),
        Err(Ok(IdentityError::NotOwnerOrApproved))
    );
    assert_eq!(
        client.try_set_metadata(&owner, &77, &key, &Bytes::from_slice(&env, &[1])),
        Err(Ok(IdentityError::AgentNotFound))
    );
    assert_eq!(
        client.try_set_metadata(
            &owner,
            &id,
            &test_uri(&env, ""),
            &Bytes::from_slice(&env, &[1])
        ),
        Err(Ok(IdentityError::EmptyValue))
    );
    assert_eq!(
        client.try_set_metadata(
            &owner,
            &id,
            &test_uri(&env, AGENT_WALLET_KEY),
            &Bytes::from_slice(&env, &[1])
        ),
        Err(Ok(IdentityError::ReservedMetadataKey))
    );
    let long_key = test_uri(
        &env,
        "012345678901234567890123456789012345678901234567890123456789012345",
    );
    assert!(long_key.len() > MAX_METADATA_KEY_LEN);
    assert_eq!(
        client.try_set_metadata(&owner, &id, &long_key, &Bytes::from_slice(&env, &[1])),
        Err(Ok(IdentityError::MetadataKeyTooLong))
    );
    let big = std::vec![1u8; (MAX_METADATA_VALUE_LEN + 1) as usize];
    assert_eq!(
        client.try_set_metadata(
            &owner,
            &id,
            &test_uri(&env, "blob"),
            &Bytes::from_slice(&env, &big)
        ),
        Err(Ok(IdentityError::MetadataValueTooLong))
    );
}

#[test]
fn set_metadata_rejects_new_keys_over_the_limit_but_allows_updates() {
    let (env, contract_id) = setup();
    let client = client(&env, &contract_id);
    let owner = Address::generate(&env);
    let id = client.register(&owner);
    // Wallet already occupies one slot; fill the rest with distinct keys.
    for i in 0..(MAX_METADATA_KEYS - 1) {
        let name = std::format!("k-{i:03}");
        client.set_metadata(
            &owner,
            &id,
            &String::from_str(&env, name.as_str()),
            &Bytes::from_slice(&env, &[1]),
        );
    }
    assert_eq!(
        client.try_set_metadata(
            &owner,
            &id,
            &test_uri(&env, "one-too-many"),
            &Bytes::from_slice(&env, &[1])
        ),
        Err(Ok(IdentityError::TooManyMetadataKeys))
    );
    // Updating an existing key still works at the limit.
    client.set_metadata(
        &owner,
        &id,
        &test_uri(&env, "k-000"),
        &Bytes::from_slice(&env, &[2]),
    );
    assert_eq!(
        client.get_metadata(&id, &test_uri(&env, "k-000")),
        Some(Bytes::from_slice(&env, &[2]))
    );
}

#[test]
fn agent_wallet_lifecycle_with_dual_auth() {
    let (env, contract_id) = setup();
    let client = client(&env, &contract_id);
    let owner = Address::generate(&env);
    let wallet = Address::generate(&env);
    let id = client.register(&owner);
    client.set_agent_wallet(&owner, &id, &wallet);
    assert_eq!(client.get_agent_wallet(&id), Some(wallet.clone()));
    assert_eq!(
        client.get_metadata(&id, &test_uri(&env, AGENT_WALLET_KEY)),
        Some(address_str_bytes(&env, &wallet))
    );
    // Pointing payments elsewhere works again.
    let wallet_two = Address::generate(&env);
    client.set_agent_wallet(&owner, &id, &wallet_two);
    assert_eq!(client.get_agent_wallet(&id), Some(wallet_two));
    // Unset clears the wallet and leaves an empty metadata value.
    client.unset_agent_wallet(&owner, &id);
    assert_eq!(client.get_agent_wallet(&id), None);
    assert_eq!(
        client.get_metadata(&id, &test_uri(&env, AGENT_WALLET_KEY)),
        Some(Bytes::new(&env))
    );
    // Strangers cannot touch the wallet.
    let stranger = Address::generate(&env);
    assert_eq!(
        client.try_set_agent_wallet(&stranger, &id, &wallet),
        Err(Ok(IdentityError::NotOwnerOrApproved))
    );
    assert_eq!(
        client.try_unset_agent_wallet(&stranger, &id),
        Err(Ok(IdentityError::NotOwnerOrApproved))
    );
    assert_eq!(
        client.try_set_agent_wallet(&owner, &42, &wallet),
        Err(Ok(IdentityError::AgentNotFound))
    );
}

#[test]
fn auth_is_enforced_without_mock_all_auths() {
    let (env, contract_id) = setup_with_auth(false);
    let client = client(&env, &contract_id);
    let owner = Address::generate(&env);
    let attacker = Address::generate(&env);
    // Owner registers with an explicit auth mock.
    env.mock_auths(&[MockAuth {
        address: &owner,
        invoke: &MockAuthInvoke {
            contract: &contract_id,
            fn_name: "register",
            args: (&owner,).into_val(&env),
            sub_invokes: &[],
        },
    }]);
    let id = client.register(&owner);
    assert_eq!(id, 0);
    // Attacker authorizes their own call, but the contract rejects them as
    // non-owner with a typed error.
    let new_uri = test_uri(&env, "https://puls3.test/agents/evil.json");
    env.mock_auths(&[MockAuth {
        address: &attacker,
        invoke: &MockAuthInvoke {
            contract: &contract_id,
            fn_name: "set_agent_uri",
            args: (&attacker, &id, &new_uri).into_val(&env),
            sub_invokes: &[],
        },
    }]);
    assert_eq!(
        client.try_set_agent_uri(&attacker, &id, &new_uri),
        Err(Ok(IdentityError::NotOwnerOrApproved))
    );
    // With no auth at all, the host rejects the call before contract logic.
    env.mock_auths(&[]);
    assert!(client.try_set_agent_uri(&attacker, &id, &new_uri).is_err());
}

#[test]
fn register_and_update_emit_topics_and_data() {
    let (env, contract_id) = setup();
    let client = client(&env, &contract_id);
    let owner = Address::generate(&env);
    let uri = test_uri(&env, "https://puls3.test/agents/events.json");
    let wallet_key = test_uri(&env, AGENT_WALLET_KEY);
    let wallet_value = address_str_bytes(&env, &owner);
    client.register_with_uri(&owner, &uri);
    // `all()` returns the events of the last invocation: MetadataSet for the
    // wallet, then Registered. Topics and data are asserted exactly.
    let wallet_data: Map<Symbol, Val> = soroban_map![
        &env,
        (
            Symbol::new(&env, "value"),
            wallet_value.clone().into_val(&env)
        )
    ];
    let registered_data: Map<Symbol, Val> = soroban_map![
        &env,
        (Symbol::new(&env, "agent_uri"), uri.clone().into_val(&env))
    ];
    let expected = soroban_vec![
        &env,
        (
            contract_id.clone(),
            soroban_vec![
                &env,
                Symbol::new(&env, "metadata_set").into_val(&env),
                0u32.into_val(&env),
                wallet_key.clone().into_val(&env)
            ],
            wallet_data.into_val(&env)
        ),
        (
            contract_id.clone(),
            soroban_vec![
                &env,
                Symbol::new(&env, "registered").into_val(&env),
                0u32.into_val(&env),
                owner.clone().into_val(&env)
            ],
            registered_data.into_val(&env)
        )
    ];
    assert!(env.events().all() == expected);
    // The URI update emits exactly one UriUpdated event with the new URI.
    let updated = test_uri(&env, "https://puls3.test/agents/events-v2.json");
    client.set_agent_uri(&owner, &0, &updated);
    let update_data: Map<Symbol, Val> = soroban_map![
        &env,
        (Symbol::new(&env, "new_uri"), updated.clone().into_val(&env))
    ];
    let expected_update = soroban_vec![
        &env,
        (
            contract_id.clone(),
            soroban_vec![
                &env,
                Symbol::new(&env, "uri_updated").into_val(&env),
                0u32.into_val(&env),
                owner.clone().into_val(&env)
            ],
            update_data.into_val(&env)
        )
    ];
    assert!(env.events().all() == expected_update);
}

#[test]
fn extend_ttl_refreshes_every_agent_key() {
    let (env, contract_id) = setup();
    let client = client(&env, &contract_id);
    let owner = Address::generate(&env);
    let uri = test_uri(&env, "https://puls3.test/agents/ttl.json");
    let id = client.register_with_uri(&owner, &uri);
    let role = test_uri(&env, "role");
    client.set_metadata(&owner, &id, &role, &Bytes::from_slice(&env, &[1]));
    let wallet_key = test_uri(&env, AGENT_WALLET_KEY);
    let owner_key = DataKey::Owner(id);
    let balance_key = DataKey::Balance(owner.clone());
    let uri_key = DataKey::AgentUri(id);
    let index_key = DataKey::UriIndex(uri.clone());
    let agent_wallet_key = DataKey::AgentWallet(id);
    let keys_key = DataKey::MetadataKeys(id);
    let wallet_meta_key = DataKey::Metadata(id, wallet_key.clone());
    let role_meta_key = DataKey::Metadata(id, role.clone());
    // Age the ledger until every key sits below the extension threshold.
    let current = env.ledger().sequence();
    let remaining = env.as_contract(&contract_id, || {
        env.storage().persistent().get_ttl(&owner_key)
    });
    assert!(remaining > TTL_THRESHOLD);
    env.ledger()
        .set_sequence_number(current + (remaining - TTL_THRESHOLD) + 10);
    client.extend_ttl(&id);
    assert_eq!(
        env.as_contract(&contract_id, || env.storage().instance().get_ttl()),
        TTL_BUMP
    );
    for key in [
        &owner_key,
        &balance_key,
        &uri_key,
        &index_key,
        &agent_wallet_key,
        &keys_key,
        &wallet_meta_key,
        &role_meta_key,
    ] {
        assert_eq!(
            env.as_contract(&contract_id, || env.storage().persistent().get_ttl(key)),
            TTL_BUMP
        );
    }
}

#[test]
fn writes_extend_ttl_of_touched_keys() {
    let (env, contract_id) = setup();
    let client = client(&env, &contract_id);
    let owner = Address::generate(&env);
    let id = client.register(&owner);
    let role = test_uri(&env, "role");
    client.set_metadata(&owner, &id, &role, &Bytes::from_slice(&env, &[1]));
    let owner_key = DataKey::Owner(id);
    let meta_key = DataKey::Metadata(id, role);
    let current = env.ledger().sequence();
    let remaining = env.as_contract(&contract_id, || {
        env.storage().persistent().get_ttl(&meta_key)
    });
    assert!(remaining > TTL_THRESHOLD);
    env.ledger()
        .set_sequence_number(current + (remaining - TTL_THRESHOLD) + 10);
    client.set_metadata(
        &owner,
        &id,
        &test_uri(&env, "role"),
        &Bytes::from_slice(&env, &[2]),
    );
    assert_eq!(
        env.as_contract(&contract_id, || env
            .storage()
            .persistent()
            .get_ttl(&meta_key)),
        TTL_BUMP
    );
    assert_eq!(
        env.as_contract(&contract_id, || env
            .storage()
            .persistent()
            .get_ttl(&owner_key)),
        TTL_BUMP
    );
    assert_eq!(
        env.as_contract(&contract_id, || env.storage().instance().get_ttl()),
        TTL_BUMP
    );
}

// --- G9: Ownable interface (#153) ---

fn setup_with_admin(mock_all: bool) -> (Env, Address, Address) {
    let env = Env::default();
    if mock_all {
        env.mock_all_auths();
    }
    let admin = Address::generate(&env);
    let contract_id = env.register(
        IdentityRegistryContract,
        (
            &admin,
            &String::from_str(&env, "Puls3 Agent"),
            &String::from_str(&env, "P3A"),
        ),
    );
    (env, contract_id, admin)
}

#[test]
fn g9_get_owner_returns_the_constructor_admin() {
    let (env, contract_id, admin) = setup_with_admin(true);
    let client = client(&env, &contract_id);
    assert_eq!(client.get_owner(), Some(admin));
}

#[test]
fn g9_transfer_is_two_step_and_only_changes_on_accept() {
    let (env, contract_id, admin) = setup_with_admin(true);
    let client = client(&env, &contract_id);
    let new_owner = Address::generate(&env);

    env.ledger().set_sequence_number(100);
    client.transfer_ownership(&new_owner, &2000);
    assert_eq!(
        client.get_owner(),
        Some(admin),
        "owner is unchanged until accept"
    );
    client.accept_ownership();
    assert_eq!(client.get_owner(), Some(new_owner));
}

#[test]
fn g9_transfer_with_zero_cancels_a_pending_transfer() {
    let (env, contract_id, admin) = setup_with_admin(true);
    let client = client(&env, &contract_id);
    let new_owner = Address::generate(&env);

    env.ledger().set_sequence_number(100);
    client.transfer_ownership(&new_owner, &2000);
    client.transfer_ownership(&new_owner, &0);
    assert_eq!(
        client.get_owner(),
        Some(admin),
        "cancelled transfer keeps the owner"
    );
}

#[test]
fn g9_renounce_clears_the_owner() {
    let (env, contract_id, _admin) = setup_with_admin(true);
    let client = client(&env, &contract_id);
    client.renounce_ownership();
    assert_eq!(client.get_owner(), None);
}

#[test]
#[should_panic(expected = "ownership transfer expired")]
fn g9_accept_after_live_until_is_rejected() {
    let (env, contract_id, _admin) = setup_with_admin(true);
    let client = client(&env, &contract_id);
    let new_owner = Address::generate(&env);

    env.ledger().set_sequence_number(100);
    client.transfer_ownership(&new_owner, &150);
    env.ledger().set_sequence_number(200);
    client.accept_ownership();
}

#[test]
#[should_panic(expected = "Error(Contract, #2101)")]
fn g9_renounce_with_a_pending_transfer_is_rejected() {
    let (env, contract_id, _admin) = setup_with_admin(true);
    let client = client(&env, &contract_id);
    let new_owner = Address::generate(&env);

    env.ledger().set_sequence_number(1);
    client.transfer_ownership(&new_owner, &1000);
    client.renounce_ownership();
}

#[test]
#[should_panic(expected = "Error(Contract, #2102)")]
fn g9_transfer_to_the_current_owner_is_rejected() {
    let (env, contract_id, admin) = setup_with_admin(true);
    let client = client(&env, &contract_id);

    env.ledger().set_sequence_number(1);
    client.transfer_ownership(&admin, &1000);
}

#[test]
#[should_panic]
fn g9_transfer_requires_the_current_owner() {
    let (env, contract_id, _admin) = setup_with_admin(false);
    let client = client(&env, &contract_id);
    let stranger = Address::generate(&env);
    let new_owner = Address::generate(&env);
    let live_until = env.ledger().sequence() + 1000;

    // Only the stranger authorizes, but the contract requires the owner's auth.
    env.mock_auths(&[MockAuth {
        address: &stranger,
        invoke: &MockAuthInvoke {
            contract: &contract_id,
            fn_name: "transfer_ownership",
            args: (&new_owner, &live_until).into_val(&env),
            sub_invokes: &[],
        },
    }]);
    client.transfer_ownership(&new_owner, &live_until);
}

// --- Timelocked upgrade (#527) ---

/// A minimal contract, `ping() -> u32` returning 2, that stands in for the
/// next version. Hand-assembled so `cargo test` needs no prior WASM build.
const NEXT_VERSION_WASM: &[u8] = &[
    0x00, 0x61, 0x73, 0x6d, 0x01, 0x00, 0x00, 0x00, // magic, version
    0x00, 0x1e, 0x11, // custom section "contractenvmetav0"
    b'c', b'o', b'n', b't', b'r', b'a', b'c', b't', b'e', b'n', b'v', b'm', b'e', b't', b'a', b'v',
    b'0', // interface version: protocol 22, pre-release 0
    0, 0, 0, 0, 0, 0, 0, 22, 0, 0, 0, 0, //
    0x01, 0x05, 0x01, 0x60, 0x00, 0x01, 0x7e, // type: () -> i64
    0x03, 0x02, 0x01, 0x00, // one function
    0x07, 0x08, 0x01, 0x04, b'p', b'i', b'n', b'g', 0x00, 0x00, // export "ping"
    0x0a, 0x0a, 0x01, 0x08, 0x00, 0x42, 0x84, 0x80, 0x80, 0x80, 0x20, 0x0b, // U32Val 2
];

fn wasm_hash(env: &Env, byte: u8) -> BytesN<32> {
    BytesN::from_array(env, &[byte; 32])
}

fn advance_ledgers(env: &Env, ledgers: u32) {
    let now = env.ledger().sequence();
    env.ledger().set_sequence_number(now + ledgers);
}

#[test]
fn upgrade_errors_keep_the_stellar_8004_codes() {
    assert_eq!(IdentityError::NoUpgradeProposed as u32, 9);
    assert_eq!(IdentityError::TimelockNotExpired as u32, 10);
    assert_eq!(IdentityError::UpgradeAlreadyProposed as u32, 11);
    assert_eq!(IdentityError::UriAlreadyRegistered as u32, 100);
    assert_eq!(IdentityError::UpgradeProposalExpired as u32, 101);
}

#[test]
fn upgrade_waits_for_the_timelock_and_keeps_every_agent() {
    let (env, contract_id, admin) = setup_with_admin(true);
    // The network keeps new code for at least this long (testnet and mainnet).
    env.ledger().set_min_persistent_entry_ttl(120_960);
    let client = client(&env, &contract_id);
    let owner = Address::generate(&env);
    let wallet = Address::generate(&env);
    let uri = test_uri(&env, "https://puls3.test/agents/upgrade.json");
    client.register(&Address::generate(&env));
    let id = client.register_with_uri(&owner, &uri);
    client.set_agent_wallet(&owner, &id, &wallet);

    let next = env
        .deployer()
        .upload_contract_wasm(Bytes::from_slice(&env, NEXT_VERSION_WASM));
    client.propose_upgrade(&next);

    advance_ledgers(&env, TIMELOCK_LEDGERS - 1);
    assert_eq!(
        client.try_execute_upgrade(),
        Err(Ok(IdentityError::TimelockNotExpired))
    );
    assert_eq!(client.agent_uri(&id), uri, "the old code still runs");

    advance_ledgers(&env, 1);
    client.execute_upgrade();
    assert_eq!(
        env.events().all().filter_by_contract(&contract_id),
        [UpgradeExecuted { wasm_hash: next }.to_xdr(&env, &contract_id)]
    );

    // The same address now runs the new code.
    let ping: u32 =
        env.invoke_contract(&contract_id, &Symbol::new(&env, "ping"), soroban_vec![&env]);
    assert_eq!(ping, 2);
    // The data is untouched and the proposal is consumed.
    env.as_contract(&contract_id, || {
        let store = env.storage().persistent();
        assert_eq!(store.get(&DataKey::Owner(id)), Some(owner));
        assert_eq!(store.get(&DataKey::AgentWallet(id)), Some(wallet));
        assert_eq!(store.get(&DataKey::AgentUri(id)), Some(uri.clone()));
        assert_eq!(store.get(&DataKey::UriIndex(uri)), Some(id));
        let instance = env.storage().instance();
        assert_eq!(instance.get(&DataKey::NextId), Some(id + 1));
        assert_eq!(instance.get(&DataKey::Admin), Some(admin));
        assert!(!instance.has(&DataKey::PendingUpgrade));
    });
}

#[test]
fn upgrade_can_be_proposed_and_cancelled_with_events() {
    let (env, contract_id) = setup();
    let client = client(&env, &contract_id);
    let hash = wasm_hash(&env, 1);
    let now = env.ledger().sequence();
    assert!(client.pending_upgrade().is_none());

    client.propose_upgrade(&hash);
    assert_eq!(
        env.events().all().filter_by_contract(&contract_id),
        [UpgradeProposed {
            wasm_hash: hash.clone(),
            proposed_at: now,
            executable_at: now + TIMELOCK_LEDGERS,
            expires_at: now + TIMELOCK_LEDGERS + UPGRADE_EXECUTION_WINDOW,
        }
        .to_xdr(&env, &contract_id)]
    );
    let pending = client.pending_upgrade().unwrap();
    assert_eq!(pending.wasm_hash, hash);
    assert_eq!(pending.proposed_at, now);

    client.cancel_upgrade();
    assert_eq!(
        env.events().all().filter_by_contract(&contract_id),
        [UpgradeCancelled { wasm_hash: hash }.to_xdr(&env, &contract_id)]
    );
    assert!(client.pending_upgrade().is_none());

    // A cancelled proposal cannot run, even once its timelock has passed.
    advance_ledgers(&env, TIMELOCK_LEDGERS);
    assert_eq!(
        client.try_execute_upgrade(),
        Err(Ok(IdentityError::NoUpgradeProposed))
    );
    assert_eq!(
        client.try_cancel_upgrade(),
        Err(Ok(IdentityError::NoUpgradeProposed))
    );
}

#[test]
fn upgrade_proposal_is_replaced_only_after_it_expires() {
    let (env, contract_id) = setup();
    let client = client(&env, &contract_id);
    client.propose_upgrade(&wasm_hash(&env, 1));

    // Last ledger of the window: still live, so a second one is refused.
    advance_ledgers(&env, TIMELOCK_LEDGERS + UPGRADE_EXECUTION_WINDOW);
    assert_eq!(
        client.try_propose_upgrade(&wasm_hash(&env, 2)),
        Err(Ok(IdentityError::UpgradeAlreadyProposed))
    );

    advance_ledgers(&env, 1);
    assert_eq!(
        client.try_execute_upgrade(),
        Err(Ok(IdentityError::UpgradeProposalExpired))
    );
    client.propose_upgrade(&wasm_hash(&env, 2));
    assert_eq!(
        client.pending_upgrade().unwrap().wasm_hash,
        wasm_hash(&env, 2)
    );
    // The replacement starts its own timelock.
    assert_eq!(
        client.try_execute_upgrade(),
        Err(Ok(IdentityError::TimelockNotExpired))
    );
}

#[test]
fn upgrade_functions_require_the_owner() {
    let (env, contract_id, admin) = setup_with_admin(false);
    let client = client(&env, &contract_id);
    let stranger = Address::generate(&env);
    let hash = wasm_hash(&env, 1);
    let authorize = |who: &Address, fn_name: &str, args: Vec<Val>| {
        env.mock_auths(&[MockAuth {
            address: who,
            invoke: &MockAuthInvoke {
                contract: &contract_id,
                fn_name,
                args,
                sub_invokes: &[],
            },
        }]);
    };

    authorize(&stranger, "propose_upgrade", (&hash,).into_val(&env));
    assert!(client.try_propose_upgrade(&hash).is_err());
    assert!(client.pending_upgrade().is_none());
    authorize(&admin, "propose_upgrade", (&hash,).into_val(&env));
    client.propose_upgrade(&hash);

    authorize(&stranger, "cancel_upgrade", soroban_vec![&env]);
    assert!(client.try_cancel_upgrade().is_err());

    // Past the timelock, so only the missing owner authorization can fail.
    advance_ledgers(&env, TIMELOCK_LEDGERS);
    authorize(&stranger, "execute_upgrade", soroban_vec![&env]);
    let refused = client.try_execute_upgrade();
    assert!(
        matches!(refused, Err(Err(_))),
        "expected a host auth error, got {refused:?}"
    );
    assert!(client.pending_upgrade().is_some());

    authorize(&admin, "cancel_upgrade", soroban_vec![&env]);
    client.cancel_upgrade();
    assert!(client.pending_upgrade().is_none());
}

#[test]
#[should_panic(expected = "Error(Contract, #2100)")]
fn upgrade_is_impossible_after_renouncing_ownership() {
    let (env, contract_id) = setup();
    let client = client(&env, &contract_id);
    client.renounce_ownership();
    client.propose_upgrade(&wasm_hash(&env, 1));
}

/// ADR-0018: a new version must read the storage an older one wrote. This pins
/// the stored keys and values by their raw form. If it fails, the change breaks
/// every agent already registered: add a new key instead of changing one.
#[test]
fn storage_format_is_pinned() {
    let (env, contract_id, admin) = setup_with_admin(true);
    let client = client(&env, &contract_id);
    let owner = Address::generate(&env);
    let uri = test_uri(&env, "https://puls3.test/agents/format.json");
    let wallet_key = test_uri(&env, "agentWallet");
    let id = client.register_with_uri(&owner, &uri);
    let next_owner = Address::generate(&env);
    client.transfer_ownership(&next_owner, &2000);
    let hash = wasm_hash(&env, 1);
    client.propose_upgrade(&hash);

    let name = |text: &str| -> Val { Symbol::new(&env, text).into_val(&env) };
    let id_val: Val = id.into_val(&env);
    env.as_contract(&contract_id, || {
        let store = env.storage().persistent();
        let owner_key = soroban_vec![&env, name("Owner"), id_val];
        assert_eq!(store.get(&owner_key), Some(owner.clone()));
        let balance_key = soroban_vec![&env, name("Balance"), owner.into_val(&env)];
        assert_eq!(store.get(&balance_key), Some(1u32));
        let uri_key = soroban_vec![&env, name("AgentUri"), id_val];
        assert_eq!(store.get(&uri_key), Some(uri.clone()));
        let index_key = soroban_vec![&env, name("UriIndex"), uri.into_val(&env)];
        assert_eq!(store.get(&index_key), Some(id));
        let agent_wallet_key = soroban_vec![&env, name("AgentWallet"), id_val];
        assert_eq!(store.get(&agent_wallet_key), Some(owner.clone()));
        let metadata_key = soroban_vec![&env, name("Metadata"), id_val, wallet_key.into_val(&env)];
        assert_eq!(
            store.get(&metadata_key),
            Some(address_str_bytes(&env, &owner))
        );
        let keys_key = soroban_vec![&env, name("MetadataKeys"), id_val];
        assert_eq!(store.get(&keys_key), Some(soroban_vec![&env, wallet_key]));

        let instance = env.storage().instance();
        let unit = |text: &str| soroban_vec![&env, name(text)];
        assert_eq!(instance.get(&unit("Admin")), Some(admin));
        assert_eq!(
            instance.get(&unit("Name")),
            Some(test_uri(&env, "Puls3 Agent"))
        );
        assert_eq!(instance.get(&unit("Symbol")), Some(test_uri(&env, "P3A")));
        assert_eq!(instance.get(&unit("NextId")), Some(1u32));

        let pending: Map<Symbol, Val> = instance.get(&unit("PendingOwner")).unwrap();
        assert_eq!(pending.len(), 2);
        let field = |map: &Map<Symbol, Val>, key: &str| map.get(Symbol::new(&env, key)).unwrap();
        assert_eq!(
            Address::from_val(&env, &field(&pending, "new_owner")),
            next_owner
        );
        assert_eq!(
            u32::from_val(&env, &field(&pending, "live_until_ledger")),
            2000
        );
        let upgrade: Map<Symbol, Val> = instance.get(&unit("PendingUpgrade")).unwrap();
        assert_eq!(upgrade.len(), 2);
        assert_eq!(
            BytesN::<32>::from_val(&env, &field(&upgrade, "wasm_hash")),
            hash
        );
        assert_eq!(
            u32::from_val(&env, &field(&upgrade, "proposed_at")),
            env.ledger().sequence()
        );
    });
}

/// The code is uploaded and the timelock has passed, so the missing owner
/// authorization is the only thing that can stop the upgrade.
#[test]
fn execute_upgrade_refuses_without_owner_auth() {
    let (env, contract_id) = setup();
    env.ledger().set_min_persistent_entry_ttl(120_960);
    let client = client(&env, &contract_id);
    let next = env
        .deployer()
        .upload_contract_wasm(Bytes::from_slice(&env, NEXT_VERSION_WASM));
    client.propose_upgrade(&next);
    advance_ledgers(&env, TIMELOCK_LEDGERS);

    env.set_auths(&[]);
    assert!(client.try_execute_upgrade().is_err());
    assert!(
        client.pending_upgrade().is_some(),
        "the old code still runs"
    );

    env.mock_all_auths();
    client.execute_upgrade();
}

#[test]
fn upgrade_can_run_on_the_last_ledger_of_its_window() {
    let (env, contract_id) = setup();
    env.ledger().set_min_persistent_entry_ttl(1_000_000);
    let client = client(&env, &contract_id);
    let next = env
        .deployer()
        .upload_contract_wasm(Bytes::from_slice(&env, NEXT_VERSION_WASM));
    client.propose_upgrade(&next);
    advance_ledgers(&env, TIMELOCK_LEDGERS + UPGRADE_EXECUTION_WINDOW);
    client.execute_upgrade();
}

/// ADR-0018 publishes these delays; changing one is a policy change.
#[test]
fn upgrade_delays_match_the_policy() {
    assert_eq!(TIMELOCK_LEDGERS, 51_840);
    assert_eq!(UPGRADE_EXECUTION_WINDOW, 120_960);
}
