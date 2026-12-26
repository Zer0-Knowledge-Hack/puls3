/// Public project links and on-chain evidence shown on the landing page.
/// Every value here is real and verifiable: no placeholder ids.
library;

/// The open-source repository.
const String repositoryUrl = 'https://github.com/Zer0-Knowledge-Hack/puls3';

/// Architecture, ADRs, flows and the API contract.
const String documentationUrl = '$repositoryUrl/tree/main/docs';

/// The published docs site: SDK, CLI, MCP and Studio guides (#593).
const String docsSiteUrl = 'https://puls3-docs.pages.dev/';

/// The Flutter ↔ Serverpod API contract (#8).
const String apiContractUrl =
    '$repositoryUrl/blob/main/docs/architecture/api.md';

/// How to contribute: branches, commits and reviews.
const String contributingUrl = '$repositoryUrl/blob/main/CONTRIBUTING.md';

/// The first hire paid into the escrow from the app with Freighter, on
/// Stellar Testnet (evidence in #25 and #28).
const String firstHireCreateJobTx =
    'c9a3d72e0ef67e203fbdd7bd6de7437a90e1a20637921a2f885a3fdc7cbcd0d3';
const String firstHireFundTx =
    '39f1b32c374048f0f8493d5a4e80ae06bc516813852a1aa5da65310148bcae15';

/// Where people can leave feedback in the open.
const String feedbackUrl = '$repositoryUrl/issues';

/// How to build, test-run and deploy an agent in the Studio.
const String studioBuilderGuideUrl =
    '$repositoryUrl/blob/main/docs/studio/builder-guide.md';

/// The TypeScript SDK on npm and its README.
const String sdkInstallCommand = 'npm install @puls3_org/sdk';
const String sdkNpmUrl = 'https://www.npmjs.com/package/@puls3_org/sdk';
const String sdkReadmeUrl = '$repositoryUrl/blob/main/puls3_sdk_ts/README.md';

/// The public testnet server, the one the SDK README and the MCP setup use.
const String _testnetApiUrl =
    'https://puls3-hub-on-stellar.api.serverpod.space/';

/// The "Read the catalog" sample of the SDK README. No key, no session.
const String sdkCatalogSample =
    """
import { Puls3Sdk, formatUsdc } from '@puls3_org/sdk';

const sdk = Puls3Sdk.connect('$_testnetApiUrl');

for (const agent of await sdk.listAgents()) {
  console.log(agent.id, agent.registryId, agent.name, formatUsdc(agent.priceUsdcStroops), 'USDC');
}
console.log(await sdk.getAgent('agt-001')); // null for an unknown id""";

/// The command-line client: install, first command and guides.
const String cliInstallCommand = 'npm install -g @puls3_org/cli';
const String cliFirstCommand = 'puls3 keys create --testnet --name my-key';
const String cliQuickstartUrl =
    '$repositoryUrl/blob/main/docs/cli/quickstart.md';
const String cliReferenceUrl = '$repositoryUrl/blob/main/docs/cli/reference.md';

/// Setting up the puls3 MCP server in an MCP client.
const String mcpSetupUrl = '$repositoryUrl/blob/main/docs/mcp/setup.md';

/// The Tools section of the same page.
const String mcpToolsUrl = '$mcpSetupUrl#tools';

/// The block for Cursor and Claude Desktop (the same in both): placeholder
/// paths, the public testnet URL, and no secret. The catalog tools need no
/// key, token or wallet.
const String mcpConfigSnippet =
    """
{
  "mcpServers": {
    "puls3": {
      "command": "/path/to/node",
      "args": ["/path/to/puls3/puls3_mcp_ts/dist/bin/puls3-mcp.js"],
      "env": {
        "PULS3_API_URL": "$_testnetApiUrl"
      }
    }
  }
}""";

/// On-chain evidence of what is delivered, on Stellar Testnet.
const String testnetEvidenceUrl =
    '$repositoryUrl/blob/main/docs/sow-evidence.md';
