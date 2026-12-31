import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/project_links.dart';
import '../domain/puls3_network.dart';
import '../l10n/l10n.dart';
import '../theme/breakpoints.dart';
import '../theme/puls3_theme.dart';
import '../ui/atoms/content_width.dart';
import '../ui/atoms/copy_to_clipboard.dart';
import '../ui/atoms/section_label.dart';
import '../ui/molecules/screen_header.dart';
import '../ui/organisms/developer_mcp_card.dart';
import '../ui/organisms/developer_path_card.dart';
import '../ui/organisms/site_footer.dart';

Future<void> _open(String url) =>
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

/// `/developers`: how to build on puls3 without training. Public, no wallet
/// needed. The container: it turns links into navigation and copies.
class DevelopersScreen extends StatelessWidget {
  const DevelopersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final compact = isCompactLayout(context);
    void copy(String command) => copyToClipboard(
      context,
      command,
      message: l10n.developersCommandCopied,
    );

    // The commands and samples below name testnet, on any build.
    final testnetNote = activeNetwork.isMainnet
        ? l10n.developersTestnetNote
        : null;

    final paths = [
      DeveloperPathCard(
        key: const Key('developers-studio'),
        icon: Icons.auto_awesome_outlined,
        title: l10n.developersStudioTitle,
        body: l10n.developersStudioBody,
        start: l10n.developersStudioStart,
        copyLabel: l10n.developersCopyCommand,
        onCopy: copy,
        links: [
          DeveloperLink(
            key: const Key('developers-open-studio'),
            label: l10n.developersStudioOpen,
            onTap: () => context.go('/studio'),
            external: false,
          ),
          DeveloperLink(
            label: l10n.developersStudioGuide,
            onTap: () => _open(studioBuilderGuideUrl),
          ),
        ],
      ),
      DeveloperPathCard(
        key: const Key('developers-sdk'),
        icon: Icons.code_rounded,
        title: l10n.developersSdkTitle,
        body: l10n.developersSdkBody,
        note: testnetNote,
        commands: const [sdkInstallCommand],
        sample: sdkCatalogSample,
        sampleCopyKey: const Key('developers-sdk-sample-copy'),
        copyLabel: l10n.developersCopyCode,
        onCopy: copy,
        links: [
          DeveloperLink(
            label: l10n.developersSdkPackage,
            onTap: () => _open(sdkNpmUrl),
          ),
          DeveloperLink(
            label: l10n.developersSdkQuickstart,
            onTap: () => _open(sdkQuickstartUrl),
          ),
        ],
      ),
      DeveloperPathCard(
        key: const Key('developers-cli'),
        icon: Icons.terminal_rounded,
        title: l10n.developersCliTitle,
        body: l10n.developersCliBody,
        note: testnetNote,
        commands: const [cliInstallCommand, cliFirstCommand],
        copyLabel: l10n.developersCopyCommand,
        onCopy: copy,
        links: [
          DeveloperLink(
            label: l10n.developersCliQuickstart,
            onTap: () => _open(cliQuickstartUrl),
          ),
          DeveloperLink(
            label: l10n.developersCliReference,
            onTap: () => _open(cliReferenceUrl),
          ),
        ],
      ),
    ];

    final mcp = DeveloperMcpCard(
      key: const Key('developers-mcp'),
      icon: Icons.hub_outlined,
      title: l10n.developersMcpTitle,
      chipLabel: l10n.developersMcpChip,
      body: l10n.developersMcpBody,
      note: testnetNote,
      config: mcpConfigSnippet,
      caption: l10n.developersMcpFiles,
      copyLabel: l10n.developersCopyCode,
      onCopy: () => copy(mcpConfigSnippet),
      links: [
        DeveloperLink(
          label: l10n.developersMcpGuide,
          onTap: () => _open(mcpSetupUrl),
        ),
        DeveloperLink(
          label: l10n.developersMcpTools,
          onTap: () => _open(mcpToolsUrl),
        ),
      ],
    );

    final more = DeveloperPathCard(
      key: const Key('developers-more'),
      icon: Icons.menu_book_outlined,
      title: l10n.developersMoreTitle,
      copyLabel: l10n.developersCopyCommand,
      onCopy: copy,
      links: [
        DeveloperLink(
          label: l10n.developersDocsSite,
          onTap: () => _open(docsSiteUrl),
        ),
        DeveloperLink(
          key: const Key('developers-all-docs'),
          label: l10n.developersAllDocs,
          onTap: () => _open(documentationUrl),
        ),
        DeveloperLink(
          label: l10n.developersEvidence,
          onTap: () => _open(testnetEvidenceUrl),
        ),
      ],
    );

    return SingleChildScrollView(
      child: Column(
        children: [
          ContentWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: Puls3Spacing.xl),
                SectionLabel(l10n.navDevelopers),
                const SizedBox(height: Puls3Spacing.xs),
                ScreenHeader(
                  title: l10n.developersTitle,
                  subtitle: l10n.developersSubtitle,
                ),
                const SizedBox(height: Puls3Spacing.xl),
                if (compact)
                  for (final card in paths) ...[
                    card,
                    const SizedBox(height: Puls3Spacing.md),
                  ]
                else ...[
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < paths.length; i++) ...[
                          if (i > 0) const SizedBox(width: Puls3Spacing.md),
                          Expanded(child: paths[i]),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: Puls3Spacing.md),
                ],
                mcp,
                const SizedBox(height: Puls3Spacing.md),
                more,
                const SizedBox(height: Puls3Spacing.xxl),
              ],
            ),
          ),
          const SiteFooter(),
        ],
      ),
    );
  }
}
