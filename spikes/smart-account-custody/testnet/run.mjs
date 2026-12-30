// Spike (#566): the smart account on testnet, end to end. TESTNET ONLY.
// Every key is generated in memory, funded by Friendbot and never written.
//
//   (cd .. && stellar contract build)
//   CONTRACTS_WASM=<contracts built at 4f287b48>/target/wasm32v1-none/release node run.mjs
import { randomBytes } from 'node:crypto';
import { readFileSync, writeFileSync } from 'node:fs';
import {
  Address,
  Asset,
  authorizeEntry,
  BASE_FEE,
  hash,
  Keypair,
  nativeToScVal,
  Networks,
  Operation,
  rpc,
  scValToNative,
  TransactionBuilder,
  xdr,
} from '@stellar/stellar-sdk';

const PASSPHRASE = Networks.TESTNET;
const server = new rpc.Server('https://soroban-testnet.stellar.org');
const SPIKE_WASM = new URL('../target/wasm32v1-none/release/', import.meta.url);
const CONTRACTS_WASM = process.env.CONTRACTS_WASM;
if (!CONTRACTS_WASM) throw new Error('set CONTRACTS_WASM');

const UNIT = 10_000_000n;
const LIMIT = 5n * UNIT;
const PERIOD = 17_280;
const [ADMIN, ESCROW, USDC, SWEEP] = [0, 1, 2, 3];

const report = { network: 'testnet', contracts: {}, txs: [], refused: [] };

// --- ScVal helpers -----------------------------------------------------------
const addr = (a) => new Address(a).toScVal();
const u32 = (n) => nativeToScVal(n, { type: 'u32' });
const u64 = (n) => nativeToScVal(n, { type: 'u64' });
const i128 = (n) => nativeToScVal(n, { type: 'i128' });
const str = (s) => nativeToScVal(s, { type: 'string' });
const sym = (s) => xdr.ScVal.scvSymbol(s);
const bytes = (b) => xdr.ScVal.scvBytes(b);
const vec = (items) => xdr.ScVal.scvVec(items);
const none = xdr.ScVal.scvVoid();
const struct = (fields) =>
  xdr.ScVal.scvMap(
    Object.keys(fields)
      .sort()
      .map((k) => new xdr.ScMapEntry({ key: sym(k), val: fields[k] })),
  );

// --- transactions ------------------------------------------------------------
async function friendbot(kp) {
  const res = await fetch(`https://friendbot.stellar.org?addr=${kp.publicKey()}`);
  if (!res.ok) throw new Error(`friendbot ${res.status}`);
}

async function build(source, operation) {
  const account = await server.getAccount(source.publicKey());
  return new TransactionBuilder(account, {
    fee: BASE_FEE,
    networkPassphrase: PASSPHRASE,
  })
    .addOperation(operation)
    .setTimeout(120)
    .build();
}

async function submit(label, source, tx) {
  tx.sign(source);
  const sent = await server.sendTransaction(tx);
  if (sent.status === 'ERROR') {
    throw new Error(`${label}: ${JSON.stringify(sent.errorResult?.toJSON?.())}`);
  }
  const done = await server.pollTransaction(sent.hash, { attempts: 40 });
  if (done.status !== 'SUCCESS') {
    throw new Error(`${label}: ${done.status} ${sent.hash}`);
  }
  const fee = done.resultXdr.feeCharged;
  const stroops = String(typeof fee === 'function' ? fee.call(done.resultXdr) : fee);
  report.txs.push({ label, hash: sent.hash, feeStroops: stroops });
  console.log('ok  ', label, sent.hash, stroops);
  return done.returnValue ? scValToNative(done.returnValue) : undefined;
}

async function classic(label, source, operation) {
  return submit(label, source, await build(source, operation));
}

/// Simulates, signs the account's authorization entries, simulates again so the
/// resources cover `__check_auth`, and submits. `by` is `{ key, rules }`.
async function soroban(label, source, operation, account, by) {
  const first = await server.simulateTransaction(await build(source, operation));
  if (rpc.Api.isSimulationError(first)) {
    throw new Error(`${label}: ${first.error}`);
  }
  let tx = await build(source, operation);
  let simulation = first;
  const entries = first.result?.auth ?? [];
  if (account && by) {
    const until = first.latestLedger + 500;
    const auth = [];
    for (const entry of entries) {
      auth.push(await signEntry(entry, account, by, until));
    }
    const signed = Operation.invokeHostFunction({
      func: tx.operations[0].func,
      auth,
    });
    tx = await build(source, signed);
    simulation = await server.simulateTransaction(tx);
    if (rpc.Api.isSimulationError(simulation)) {
      throw new Error(`${label}: ${simulation.error}`);
    }
  }
  return submit(label, source, rpc.assembleTransaction(tx, simulation).build());
}

async function signEntry(entry, account, { signer, key, rules }, until) {
  if (entry.credentials.type === 'sorobanCredentialsSourceAccount') {
    return entry;
  }
  return authorizeEntry(
    entry,
    async (_preimage, payload) => {
      const ids = vec(rules.map(u32));
      const digest = hash(
        struct({
          account: addr(account),
          context_rule_ids: ids,
          signature_payload: bytes(Buffer.from(payload)),
        }).toXdr(),
      );
      const signers = key ? [new xdr.ScMapEntry({ key: signer, val: bytes(key.sign(digest)) })] : [];
      return {
        signatureScVal: struct({
          context_rule_ids: ids,
          signers: xdr.ScVal.scvMap(signers),
        }),
        address: account,
      };
    },
    until,
    PASSPHRASE,
  );
}

const call = (contract, fn, args) => Operation.invokeContractFunction({ contract, function: fn, args });

async function upload(source, path, label) {
  const wasm = readFileSync(path);
  await soroban(`upload ${label}`, source, Operation.uploadContractWasm({ wasm }));
  return hash(wasm);
}

async function deploy(source, wasmHash, label, constructorArgs = []) {
  const id = await soroban(
    `deploy ${label}`,
    source,
    Operation.createCustomContract({
      address: new Address(source.publicKey()),
      wasmHash,
      salt: randomBytes(32),
      constructorArgs,
    }),
  );
  report.contracts[label] = id;
  return id;
}

// --- the run -----------------------------------------------------------------
const platform = Keypair.random(); // pays fees, deploys, escrow admin
const builder = Keypair.random(); // owns the agent
const client = Keypair.random(); // hires the agent
const other = Keypair.random(); // the agent being hired
const issuer = Keypair.random();
const payout = Keypair.random();
const stranger = Keypair.random();
const agentKey = Keypair.random(); // never an account: signs only
const adminKey = Keypair.random(); // the account's admin signer

for (const kp of [platform, builder, client, other, issuer, payout, stranger]) {
  await friendbot(kp);
}

const asset = new Asset('TUSD', issuer.publicKey());
for (const [who, kp] of Object.entries({ client, other, payout, stranger })) {
  await classic(`trustline ${who}`, kp, Operation.changeTrust({ asset }));
}
await classic('mint to client', issuer, Operation.payment({ destination: client.publicKey(), asset, amount: '100' }));
await soroban('deploy token SAC', platform, Operation.createStellarAssetContract({ asset }));
const usdc = asset.contractId(PASSPHRASE);
report.contracts.asset_contract = usdc;

const wasm = {};
for (const name of ['verifier', 'agent_policy', 'spending_policy', 'account']) {
  wasm[name] = await upload(platform, new URL(`spike_${name}.wasm`, SPIKE_WASM), name);
}
for (const name of ['identity_registry', 'escrow']) {
  wasm[name] = await upload(platform, `${CONTRACTS_WASM}/${name}.wasm`, name);
}

const registry = await deploy(platform, wasm.identity_registry, 'identity_registry', [
  addr(platform.publicKey()),
  str('Puls3 Spike'),
  str('P3S'),
]);
const escrow = await deploy(platform, wasm.escrow, 'escrow', [
  addr(platform.publicKey()),
  addr(registry),
  none,
  u32(0),
  u64(86_400n),
  u64(3_600n),
]);
await soroban(
  'allow token',
  platform,
  call(escrow, 'set_token_allowed', [addr(platform.publicKey()), addr(usdc), xdr.ScVal.scvBool(true)]),
);

const verifier = await deploy(platform, wasm.verifier, 'verifier');
const agentPolicy = await deploy(platform, wasm.agent_policy, 'agent_policy');
const spendingPolicy = await deploy(platform, wasm.spending_policy, 'spending_policy');
const external = (kp) => vec([sym('External'), addr(verifier), bytes(kp.rawPublicKey())]);
const account = await deploy(platform, wasm.account, 'account', [
  external(adminKey),
  external(agentKey),
  addr(escrow),
  addr(usdc),
  addr(agentPolicy),
  addr(spendingPolicy),
  vec([addr(escrow)]),
  addr(payout.publicKey()),
  i128(LIMIT),
  u32(PERIOD),
]);

const asAgent = (rules) => ({ signer: external(agentKey), key: agentKey, rules });
const asAdmin = (rules) => ({ signer: external(adminKey), key: adminKey, rules });
/// A call the account authorizes with the agent key; the platform pays.
const agent = (label, contract, fn, args, rules = [ESCROW]) =>
  soroban(label, platform, call(contract, fn, args), account, asAgent(rules));
const G = (label, kp, contract, fn, args) => soroban(label, kp, call(contract, fn, args));

await G('mint to account', issuer, usdc, 'mint', [addr(account), i128(20n * UNIT)]);

// The builder owns the agent identity and points its wallet at the account.
const agentId = await G('register agent', builder, registry, 'register', [addr(builder.publicKey())]);
await soroban(
  'set_agent_wallet to the account',
  builder,
  call(registry, 'set_agent_wallet', [addr(builder.publicKey()), u32(agentId), addr(account)]),
  account,
  asAdmin([ADMIN]),
);
const otherId = await G('register other agent', other, registry, 'register', [addr(other.publicKey())]);

const now = BigInt(Math.floor(Date.now() / 1000));
const word = () => bytes(randomBytes(32));
const job = (who, provider, evaluator, id, expiry = now + 30_000n) => [
  addr(who),
  addr(provider),
  addr(evaluator),
  u64(expiry),
  str('spike job'),
  none,
  u32(id),
  addr(usdc),
  i128(UNIT),
];

// 1. A consumer hires the account's agent.
const me = account;
const c = client.publicKey();
const o = other.publicKey();
const j1 = await G('J1 create_job', client, escrow, 'create_job', job(c, me, c, agentId));
await G('J1 fund', client, escrow, 'fund', [addr(c), u64(j1), i128(UNIT), u32(1000)]);
await agent('J1 submit (account)', escrow, 'submit', [addr(me), u64(j1), word()]);
await G('J1 complete', client, escrow, 'complete', [addr(c), u64(j1), word()]);

// 2. The account's agent hires another agent and approves the work.
const j2 = await agent('J2 create_job (account)', escrow, 'create_job', job(me, o, me, otherId));
await agent('J2 fund (account)', escrow, 'fund', [addr(me), u64(j2), i128(UNIT), u32(1000)], [ESCROW, USDC]);
await G('J2 submit', other, escrow, 'submit', [addr(o), u64(j2), word()]);
await agent('J2 complete (account)', escrow, 'complete', [addr(me), u64(j2), word()]);

// 3. Same, funded with an empty reserve and then rejected.
const j3 = await agent('J3 create_job (account)', escrow, 'create_job', job(me, o, me, otherId));
await agent(
  'J3 fund_with_reserve (account)',
  escrow,
  'fund_with_reserve',
  [addr(me), u64(j3), i128(UNIT), i128(0n), u32(1000)],
  [ESCROW, USDC],
);
await agent('J3 reject (account)', escrow, 'reject', [addr(me), u64(j3), word()]);

// 4. Subcontracting: the account splits a consumer's reserve into a child job.
const parent = await G('P create_job', client, escrow, 'create_job', job(c, me, c, agentId));
await G('P fund_with_reserve', client, escrow, 'fund_with_reserve', [
  addr(c),
  u64(parent),
  i128(UNIT),
  i128(UNIT / 2n),
  u32(1000),
]);
const child = await agent('P create_child_job (account)', escrow, 'create_child_job', [
  addr(me),
  u64(parent),
  addr(o),
  addr(me),
  u64(now + 10_000n),
  str('spike child job'),
  u32(otherId),
  i128((UNIT * 4n) / 10n),
  i128(0n),
]);
await G('child submit', other, escrow, 'submit', [addr(o), u64(child), word()]);
await agent('child complete (account)', escrow, 'complete', [addr(me), u64(child), word()]);
await agent('P submit (account)', escrow, 'submit', [addr(me), u64(parent), word()]);
await G('P complete', client, escrow, 'complete', [addr(c), u64(parent), word()]);

// 5. A sweep to the builder's payout address.
const transfer = (to, amount) => [addr(me), addr(to), i128(amount)];
await agent('sweep to payout (account)', usdc, 'transfer', transfer(payout.publicKey(), UNIT), [SWEEP]);

// 6. What the agent key must not do. Refused in enforcing simulation.
async function refused(label, contract, fn, args, by) {
  try {
    await soroban(label, platform, call(contract, fn, args), account, by);
  } catch (error) {
    const codes = [...String(error.message).matchAll(/Error\(\w+, #?\w+\)/g)];
    const unique = [...new Set(codes.map((m) => m[0]))];
    report.refused.push({ label, errors: unique });
    console.log('deny', label, unique.join(' '));
    return;
  }
  throw new Error(`${label}: was NOT refused`);
}
await refused('transfer to an unlisted address', usdc, 'transfer', transfer(stranger.publicKey(), 1n), asAgent([USDC]));
await refused('transfer over the cap', usdc, 'transfer', transfer(escrow, 6n * UNIT), asAgent([USDC]));
await refused(
  'approve an allowance',
  usdc,
  'approve',
  [addr(me), addr(stranger.publicKey()), i128(1n), u32((await server.getLatestLedger()).sequence + 1000)],
  asAgent([USDC]),
);
await refused('escrow withdraw', escrow, 'withdraw', [addr(me), addr(usdc)], asAgent([ESCROW]));
await refused('agent key under the admin rule', usdc, 'transfer', transfer(payout.publicKey(), 1n), asAgent([ADMIN]));
await refused('no signature', usdc, 'transfer', transfer(payout.publicKey(), 1n), {
  rules: [USDC],
});
await refused('agent key removes a rule', account, 'remove_context_rule', [u32(ESCROW)], asAgent([ADMIN]));

// 7. The builder revokes the agent key.
await soroban(
  'admin removes the escrow rule',
  platform,
  call(account, 'remove_context_rule', [u32(ESCROW)]),
  account,
  asAdmin([ADMIN]),
);
await refused('create_job after revocation', escrow, 'create_job', job(me, o, me, otherId), asAgent([ESCROW]));

writeFileSync(new URL('results.json', import.meta.url), `${JSON.stringify(report, null, 2)}\n`);
console.log('done');
