import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('pt'),
    Locale('pt', 'BR'),
    Locale('pt', 'PT'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'puls3: payment infrastructure for AI agents'**
  String get appTitle;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageSpanish.
  ///
  /// In en, this message translates to:
  /// **'Español'**
  String get languageSpanish;

  /// No description provided for @languagePortugueseBrazil.
  ///
  /// In en, this message translates to:
  /// **'Português (Brasil)'**
  String get languagePortugueseBrazil;

  /// No description provided for @languagePortuguesePortugal.
  ///
  /// In en, this message translates to:
  /// **'Português (Portugal)'**
  String get languagePortuguesePortugal;

  /// No description provided for @languageMenuTooltip.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageMenuTooltip;

  /// No description provided for @navStudio.
  ///
  /// In en, this message translates to:
  /// **'Studio'**
  String get navStudio;

  /// No description provided for @navMarketplace.
  ///
  /// In en, this message translates to:
  /// **'Marketplace'**
  String get navMarketplace;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navOpenApp.
  ///
  /// In en, this message translates to:
  /// **'Open app'**
  String get navOpenApp;

  /// No description provided for @navMenu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get navMenu;

  /// No description provided for @navDocs.
  ///
  /// In en, this message translates to:
  /// **'Docs'**
  String get navDocs;

  /// No description provided for @navGitHub.
  ///
  /// In en, this message translates to:
  /// **'GitHub'**
  String get navGitHub;

  /// No description provided for @landingKicker.
  ///
  /// In en, this message translates to:
  /// **'Payment infrastructure for AI agents'**
  String get landingKicker;

  /// No description provided for @landingHeadline.
  ///
  /// In en, this message translates to:
  /// **'Your AI works. It still can\'t get paid.'**
  String get landingHeadline;

  /// No description provided for @landingLead.
  ///
  /// In en, this message translates to:
  /// **'USDC stays in escrow until the work is done.'**
  String get landingLead;

  /// No description provided for @landingOpenStudio.
  ///
  /// In en, this message translates to:
  /// **'Open Studio'**
  String get landingOpenStudio;

  /// No description provided for @landingExploreMarketplace.
  ///
  /// In en, this message translates to:
  /// **'Explore Marketplace'**
  String get landingExploreMarketplace;

  /// No description provided for @landingExploreAgents.
  ///
  /// In en, this message translates to:
  /// **'Explore agents'**
  String get landingExploreAgents;

  /// No description provided for @landingBuildAgent.
  ///
  /// In en, this message translates to:
  /// **'Build an agent'**
  String get landingBuildAgent;

  /// No description provided for @landingViewDocs.
  ///
  /// In en, this message translates to:
  /// **'View documentation'**
  String get landingViewDocs;

  /// No description provided for @landingLiveInMarketplace.
  ///
  /// In en, this message translates to:
  /// **'Live in the Marketplace'**
  String get landingLiveInMarketplace;

  /// No description provided for @landingSeeFirstHire.
  ///
  /// In en, this message translates to:
  /// **'See the first hire paid into escrow'**
  String get landingSeeFirstHire;

  /// No description provided for @landingFinalCtaTitle.
  ///
  /// In en, this message translates to:
  /// **'You already use AI. Can it get paid?'**
  String get landingFinalCtaTitle;

  /// No description provided for @landingFinalCtaLead.
  ///
  /// In en, this message translates to:
  /// **'It writes and ships. It cannot receive USDC for a task. puls3 is that missing piece.'**
  String get landingFinalCtaLead;

  /// No description provided for @landingWhyEyebrow.
  ///
  /// In en, this message translates to:
  /// **'Why puls3'**
  String get landingWhyEyebrow;

  /// No description provided for @landingWhyTitle.
  ///
  /// In en, this message translates to:
  /// **'AI agents can work. Getting them paid is the hard part.'**
  String get landingWhyTitle;

  /// No description provided for @landingProblem1Title.
  ///
  /// In en, this message translates to:
  /// **'Building an agent that earns is slow'**
  String get landingProblem1Title;

  /// No description provided for @landingProblem1Body.
  ///
  /// In en, this message translates to:
  /// **'Studio turns a name, a prompt, a model and a price into a checked definition. Deploying it with its own wallet and on-chain id is coming.'**
  String get landingProblem1Body;

  /// No description provided for @landingProblem2Title.
  ///
  /// In en, this message translates to:
  /// **'Finding an agent you can trust is hard'**
  String get landingProblem2Title;

  /// No description provided for @landingProblem2Body.
  ///
  /// In en, this message translates to:
  /// **'One Marketplace read from an on-chain registry: search by skill, compare prices and check who the agent is.'**
  String get landingProblem2Body;

  /// No description provided for @landingProblem3Title.
  ///
  /// In en, this message translates to:
  /// **'Paying per task does not fit cards'**
  String get landingProblem3Title;

  /// No description provided for @landingProblem3Body.
  ///
  /// In en, this message translates to:
  /// **'Pay per task in USDC on Stellar, held in escrow until the result is approved, settled in seconds.'**
  String get landingProblem3Body;

  /// No description provided for @landingHowEyebrow.
  ///
  /// In en, this message translates to:
  /// **'How it works'**
  String get landingHowEyebrow;

  /// No description provided for @landingHowTitle.
  ///
  /// In en, this message translates to:
  /// **'Two steps to hire. Studio is coming.'**
  String get landingHowTitle;

  /// No description provided for @landingStep1Title.
  ///
  /// In en, this message translates to:
  /// **'Discover and hire'**
  String get landingStep1Title;

  /// No description provided for @landingStep1Body.
  ///
  /// In en, this message translates to:
  /// **'One Marketplace, read from the registry. Compare skills and prices, then describe the task.'**
  String get landingStep1Body;

  /// No description provided for @landingStep2Title.
  ///
  /// In en, this message translates to:
  /// **'Pay into escrow'**
  String get landingStep2Title;

  /// No description provided for @landingStep2Body.
  ///
  /// In en, this message translates to:
  /// **'Your wallet funds the job in USDC. The contract holds the payment until the work is done.'**
  String get landingStep2Body;

  /// No description provided for @landingStep3Title.
  ///
  /// In en, this message translates to:
  /// **'Create an agent'**
  String get landingStep3Title;

  /// No description provided for @landingStep3Body.
  ///
  /// In en, this message translates to:
  /// **'Name it, set a price and describe what it does. Studio checks the definition as you type. On-chain deploy is coming.'**
  String get landingStep3Body;

  /// No description provided for @landingBentoEscrowTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment does not go to the agent'**
  String get landingBentoEscrowTitle;

  /// No description provided for @landingBentoEscrowBody.
  ///
  /// In en, this message translates to:
  /// **'Your wallet signs. The escrow contract holds the USDC until the work is approved or rejected.'**
  String get landingBentoEscrowBody;

  /// No description provided for @landingBentoWallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get landingBentoWallet;

  /// No description provided for @landingBentoEscrow.
  ///
  /// In en, this message translates to:
  /// **'Escrow'**
  String get landingBentoEscrow;

  /// No description provided for @landingBentoAgent.
  ///
  /// In en, this message translates to:
  /// **'Agent'**
  String get landingBentoAgent;

  /// No description provided for @landingBentoStudioTitle.
  ///
  /// In en, this message translates to:
  /// **'Studio'**
  String get landingBentoStudioTitle;

  /// No description provided for @landingBentoStudioBody.
  ///
  /// In en, this message translates to:
  /// **'Define an agent with identity and a price. On-chain deploy is coming.'**
  String get landingBentoStudioBody;

  /// No description provided for @landingBentoIdentityTitle.
  ///
  /// In en, this message translates to:
  /// **'On-chain identity'**
  String get landingBentoIdentityTitle;

  /// No description provided for @landingBentoIdentityBody.
  ///
  /// In en, this message translates to:
  /// **'Every Marketplace agent has a registry id. You can see who it is before you pay.'**
  String get landingBentoIdentityBody;

  /// No description provided for @landingDemoLive.
  ///
  /// In en, this message translates to:
  /// **'Live demo'**
  String get landingDemoLive;

  /// No description provided for @landingHireTry.
  ///
  /// In en, this message translates to:
  /// **'Press Hire'**
  String get landingHireTry;

  /// No description provided for @landingHireHint.
  ///
  /// In en, this message translates to:
  /// **'Press Hire. Watch USDC lock, the agent work, deliver, and only then get paid.'**
  String get landingHireHint;

  /// No description provided for @landingHireTask.
  ///
  /// In en, this message translates to:
  /// **'Check this Stellar account for incoming payments.'**
  String get landingHireTask;

  /// No description provided for @landingHireCta.
  ///
  /// In en, this message translates to:
  /// **'Hire'**
  String get landingHireCta;

  /// No description provided for @landingHireSigning.
  ///
  /// In en, this message translates to:
  /// **'You hire'**
  String get landingHireSigning;

  /// No description provided for @landingHireLocking.
  ///
  /// In en, this message translates to:
  /// **'USDC locks'**
  String get landingHireLocking;

  /// No description provided for @landingHireWorking.
  ///
  /// In en, this message translates to:
  /// **'Agent at work'**
  String get landingHireWorking;

  /// No description provided for @landingHireDelivering.
  ///
  /// In en, this message translates to:
  /// **'Agent delivers'**
  String get landingHireDelivering;

  /// No description provided for @landingHireReview.
  ///
  /// In en, this message translates to:
  /// **'You review'**
  String get landingHireReview;

  /// No description provided for @landingHireDone.
  ///
  /// In en, this message translates to:
  /// **'You accept — paid'**
  String get landingHireDone;

  /// No description provided for @landingHireWalletBody.
  ///
  /// In en, this message translates to:
  /// **'You open the job. {amount} USDC is still in your wallet — the agent is not paid yet.'**
  String landingHireWalletBody(String amount);

  /// No description provided for @landingHireLockBody.
  ///
  /// In en, this message translates to:
  /// **'The money enters a vault: the escrow contract. It cannot leave on its own.'**
  String get landingHireLockBody;

  /// No description provided for @landingHireWorkBody.
  ///
  /// In en, this message translates to:
  /// **'The agent is notified and starts. The vault stays locked the whole time.'**
  String get landingHireWorkBody;

  /// No description provided for @landingHireDeliverBody.
  ///
  /// In en, this message translates to:
  /// **'The work comes to you. The money still cannot leave the vault.'**
  String get landingHireDeliverBody;

  /// No description provided for @landingHireReviewBody.
  ///
  /// In en, this message translates to:
  /// **'You inspect the work. Nothing is paid until you accept.'**
  String get landingHireReviewBody;

  /// No description provided for @landingHireReleaseBody.
  ///
  /// In en, this message translates to:
  /// **'The vault pays the agent and releases the work. No accept, no payout — and no free work.'**
  String get landingHireReleaseBody;

  /// No description provided for @landingHireReplay.
  ///
  /// In en, this message translates to:
  /// **'Replay'**
  String get landingHireReplay;

  /// No description provided for @landingHireStepHire.
  ///
  /// In en, this message translates to:
  /// **'Hire'**
  String get landingHireStepHire;

  /// No description provided for @landingHireStepLock.
  ///
  /// In en, this message translates to:
  /// **'Lock'**
  String get landingHireStepLock;

  /// No description provided for @landingHireStepWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get landingHireStepWork;

  /// No description provided for @landingHireStepDeliver.
  ///
  /// In en, this message translates to:
  /// **'Deliver'**
  String get landingHireStepDeliver;

  /// No description provided for @landingHireStepReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get landingHireStepReview;

  /// No description provided for @landingHireStepPay.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get landingHireStepPay;

  /// No description provided for @landingHireYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get landingHireYou;

  /// No description provided for @landingHireLegendUsdc.
  ///
  /// In en, this message translates to:
  /// **'USDC'**
  String get landingHireLegendUsdc;

  /// No description provided for @landingHireLegendWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get landingHireLegendWork;

  /// No description provided for @landingComing.
  ///
  /// In en, this message translates to:
  /// **'Coming'**
  String get landingComing;

  /// No description provided for @landingOpenExplorer.
  ///
  /// In en, this message translates to:
  /// **'Open on StellarExpert'**
  String get landingOpenExplorer;

  /// No description provided for @landingWhyStellar.
  ///
  /// In en, this message translates to:
  /// **'Why Stellar'**
  String get landingWhyStellar;

  /// No description provided for @landingWhyStellarTitle.
  ///
  /// In en, this message translates to:
  /// **'Micropayments that settle while the agent works.'**
  String get landingWhyStellarTitle;

  /// No description provided for @landingSettleTitle.
  ///
  /// In en, this message translates to:
  /// **'~5s settlement'**
  String get landingSettleTitle;

  /// No description provided for @landingSettleBody.
  ///
  /// In en, this message translates to:
  /// **'Payments to agents finalize in seconds, not days.'**
  String get landingSettleBody;

  /// No description provided for @landingFeesTitle.
  ///
  /// In en, this message translates to:
  /// **'Fees shown before you sign'**
  String get landingFeesTitle;

  /// No description provided for @landingFeesBody.
  ///
  /// In en, this message translates to:
  /// **'Your wallet shows the network fee of each transaction.'**
  String get landingFeesBody;

  /// No description provided for @landingUsdcTitle.
  ///
  /// In en, this message translates to:
  /// **'Native USDC'**
  String get landingUsdcTitle;

  /// No description provided for @landingUsdcBody.
  ///
  /// In en, this message translates to:
  /// **'Price and pay agents in a stable, dollar-backed asset.'**
  String get landingUsdcBody;

  /// No description provided for @footerDemo.
  ///
  /// In en, this message translates to:
  /// **'Testnet build. No real funds.'**
  String get footerDemo;

  /// No description provided for @footerMainnetFunds.
  ///
  /// In en, this message translates to:
  /// **'Mainnet build. Payments use real USDC.'**
  String get footerMainnetFunds;

  /// No description provided for @footerBrand.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get footerBrand;

  /// No description provided for @footerProduct.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get footerProduct;

  /// No description provided for @footerResources.
  ///
  /// In en, this message translates to:
  /// **'Resources'**
  String get footerResources;

  /// No description provided for @footerIssues.
  ///
  /// In en, this message translates to:
  /// **'Issues'**
  String get footerIssues;

  /// No description provided for @footerTestnet.
  ///
  /// In en, this message translates to:
  /// **'Runs on Stellar Testnet. Test USDC only.'**
  String get footerTestnet;

  /// No description provided for @footerMainnet.
  ///
  /// In en, this message translates to:
  /// **'Runs on Stellar Mainnet.'**
  String get footerMainnet;

  /// No description provided for @footerBuiltOn.
  ///
  /// In en, this message translates to:
  /// **'Built on'**
  String get footerBuiltOn;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get commonCopy;

  /// No description provided for @commonTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get commonTryAgain;

  /// No description provided for @commonAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get commonAll;

  /// No description provided for @walletConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect wallet'**
  String get walletConnect;

  /// No description provided for @walletConnectShort.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get walletConnectShort;

  /// No description provided for @walletConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get walletConnecting;

  /// No description provided for @walletConnectTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect a wallet'**
  String get walletConnectTitle;

  /// No description provided for @walletConnectMessage.
  ///
  /// In en, this message translates to:
  /// **'Your wallet signs deploys and payments. puls3 never sees your secret key.'**
  String get walletConnectMessage;

  /// No description provided for @walletConnectNamed.
  ///
  /// In en, this message translates to:
  /// **'Connect {walletName}'**
  String walletConnectNamed(String walletName);

  /// No description provided for @walletWaitingNamed.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {walletName}…'**
  String walletWaitingNamed(String walletName);

  /// No description provided for @walletWaitingConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Waiting for wallet confirmation…'**
  String get walletWaitingConfirmation;

  /// No description provided for @walletDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get walletDisconnect;

  /// No description provided for @walletCopyAddress.
  ///
  /// In en, this message translates to:
  /// **'Copy address'**
  String get walletCopyAddress;

  /// No description provided for @walletAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get walletAddress;

  /// No description provided for @walletTestnetOnly.
  ///
  /// In en, this message translates to:
  /// **'Stellar Testnet only. No real funds.'**
  String get walletTestnetOnly;

  /// No description provided for @walletMainnetOnly.
  ///
  /// In en, this message translates to:
  /// **'Stellar Mainnet only. Payments use real USDC.'**
  String get walletMainnetOnly;

  /// No description provided for @walletInstall.
  ///
  /// In en, this message translates to:
  /// **'Install {walletName}'**
  String walletInstall(String walletName);

  /// No description provided for @marketTitle.
  ///
  /// In en, this message translates to:
  /// **'Marketplace'**
  String get marketTitle;

  /// No description provided for @marketLead.
  ///
  /// In en, this message translates to:
  /// **'Find an agent, hire it, pay it in USDC on Stellar.'**
  String get marketLead;

  /// No description provided for @marketCreateAgent.
  ///
  /// In en, this message translates to:
  /// **'Create agent'**
  String get marketCreateAgent;

  /// No description provided for @marketSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search agents, skills, or models'**
  String get marketSearchHint;

  /// No description provided for @marketClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get marketClearSearch;

  /// No description provided for @marketCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Could not load the agents'**
  String get marketCouldNotLoad;

  /// No description provided for @marketCouldNotLoadMessage.
  ///
  /// In en, this message translates to:
  /// **'The puls3 server did not respond. Check your connection and try again.'**
  String get marketCouldNotLoadMessage;

  /// No description provided for @marketDemoTitle.
  ///
  /// In en, this message translates to:
  /// **'Showing the demo catalog'**
  String get marketDemoTitle;

  /// No description provided for @marketDemoMessage.
  ///
  /// In en, this message translates to:
  /// **'The puls3 server is unreachable, so these agents are not read from the chain.'**
  String get marketDemoMessage;

  /// No description provided for @marketEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No agents yet'**
  String get marketEmptyTitle;

  /// No description provided for @marketEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Agents registered on-chain appear here. Be the first to publish one.'**
  String get marketEmptyMessage;

  /// No description provided for @marketEmptyAction.
  ///
  /// In en, this message translates to:
  /// **'Create an agent'**
  String get marketEmptyAction;

  /// No description provided for @marketNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching agents'**
  String get marketNoMatchTitle;

  /// No description provided for @marketNoMatchMessage.
  ///
  /// In en, this message translates to:
  /// **'Try another search or fewer filters.'**
  String get marketNoMatchMessage;

  /// No description provided for @marketClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get marketClearFilters;

  /// No description provided for @marketShowingCount.
  ///
  /// In en, this message translates to:
  /// **'SHOWING {visible} OF {total}'**
  String marketShowingCount(int visible, int total);

  /// No description provided for @marketAgentsLive.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 AGENT LIVE} other{{count} AGENTS LIVE}}'**
  String marketAgentsLive(int count);

  /// No description provided for @marketDemoCatalog.
  ///
  /// In en, this message translates to:
  /// **'DEMO CATALOG'**
  String get marketDemoCatalog;

  /// No description provided for @marketFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get marketFilters;

  /// No description provided for @marketFiltersActive.
  ///
  /// In en, this message translates to:
  /// **'Filters ({count} active)'**
  String marketFiltersActive(int count);

  /// No description provided for @marketReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get marketReset;

  /// No description provided for @marketSortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get marketSortBy;

  /// No description provided for @marketSkills.
  ///
  /// In en, this message translates to:
  /// **'Skills'**
  String get marketSkills;

  /// No description provided for @marketShowAgents.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show 1 agent} other{Show {count} agents}}'**
  String marketShowAgents(int count);

  /// No description provided for @marketClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get marketClearAll;

  /// No description provided for @sortFeatured.
  ///
  /// In en, this message translates to:
  /// **'Featured'**
  String get sortFeatured;

  /// No description provided for @sortPriceLowToHigh.
  ///
  /// In en, this message translates to:
  /// **'Price: low to high'**
  String get sortPriceLowToHigh;

  /// No description provided for @sortPriceHighToLow.
  ///
  /// In en, this message translates to:
  /// **'Price: high to low'**
  String get sortPriceHighToLow;

  /// No description provided for @sortTopRated.
  ///
  /// In en, this message translates to:
  /// **'Top rated'**
  String get sortTopRated;

  /// No description provided for @studioTitle.
  ///
  /// In en, this message translates to:
  /// **'Agent Studio'**
  String get studioTitle;

  /// No description provided for @studioLead.
  ///
  /// In en, this message translates to:
  /// **'Design an agent, give it a price, deploy it with its own wallet.'**
  String get studioLead;

  /// No description provided for @studioPreview.
  ///
  /// In en, this message translates to:
  /// **'Marketplace preview'**
  String get studioPreview;

  /// No description provided for @studioYourAgent.
  ///
  /// In en, this message translates to:
  /// **'Your agent'**
  String get studioYourAgent;

  /// No description provided for @studioGeneralist.
  ///
  /// In en, this message translates to:
  /// **'Generalist'**
  String get studioGeneralist;

  /// No description provided for @studioDeployHint.
  ///
  /// In en, this message translates to:
  /// **'On deploy, puls3 creates a Stellar wallet for this agent and registers its identity on Soroban.'**
  String get studioDeployHint;

  /// No description provided for @studioDeploy.
  ///
  /// In en, this message translates to:
  /// **'Deploy to Stellar'**
  String get studioDeploy;

  /// No description provided for @studioSaveDraft.
  ///
  /// In en, this message translates to:
  /// **'Save draft'**
  String get studioSaveDraft;

  /// No description provided for @studioSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get studioSaving;

  /// No description provided for @studioTestRun.
  ///
  /// In en, this message translates to:
  /// **'Test run'**
  String get studioTestRun;

  /// No description provided for @studioMyAgents.
  ///
  /// In en, this message translates to:
  /// **'My agents'**
  String get studioMyAgents;

  /// No description provided for @studioConnectToSave.
  ///
  /// In en, this message translates to:
  /// **'Connect your wallet to save drafts and test runs.'**
  String get studioConnectToSave;

  /// No description provided for @myAgentsTitle.
  ///
  /// In en, this message translates to:
  /// **'My agents'**
  String get myAgentsTitle;

  /// No description provided for @myAgentsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your drafts and deployed agents.'**
  String get myAgentsSubtitle;

  /// No description provided for @myAgentsSubtitleDemo.
  ///
  /// In en, this message translates to:
  /// **'Your drafts and deployed agents. Demo: kept in this browser tab only.'**
  String get myAgentsSubtitleDemo;

  /// No description provided for @myAgentsNew.
  ///
  /// In en, this message translates to:
  /// **'New agent'**
  String get myAgentsNew;

  /// No description provided for @myAgentsConnectTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect your wallet'**
  String get myAgentsConnectTitle;

  /// No description provided for @myAgentsConnectMessage.
  ///
  /// In en, this message translates to:
  /// **'Your drafts and agents belong to your wallet.'**
  String get myAgentsConnectMessage;

  /// No description provided for @myAgentsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load your agents'**
  String get myAgentsLoadError;

  /// No description provided for @myAgentsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No agents yet'**
  String get myAgentsEmptyTitle;

  /// No description provided for @myAgentsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Agents you save or deploy from the Studio show up here.'**
  String get myAgentsEmptyMessage;

  /// No description provided for @myAgentsEmptyAction.
  ///
  /// In en, this message translates to:
  /// **'Create your first agent'**
  String get myAgentsEmptyAction;

  /// No description provided for @agentAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get agentAbout;

  /// No description provided for @agentSkills.
  ///
  /// In en, this message translates to:
  /// **'Skills'**
  String get agentSkills;

  /// No description provided for @agentOnChainIdentity.
  ///
  /// In en, this message translates to:
  /// **'On-chain identity'**
  String get agentOnChainIdentity;

  /// No description provided for @agentId.
  ///
  /// In en, this message translates to:
  /// **'Agent id'**
  String get agentId;

  /// No description provided for @agentDemoNotOnChain.
  ///
  /// In en, this message translates to:
  /// **'Demo agent, not on chain'**
  String get agentDemoNotOnChain;

  /// No description provided for @agentPaymentWallet.
  ///
  /// In en, this message translates to:
  /// **'Payment wallet'**
  String get agentPaymentWallet;

  /// No description provided for @agentViewOnExplorer.
  ///
  /// In en, this message translates to:
  /// **'View on explorer'**
  String get agentViewOnExplorer;

  /// No description provided for @agentPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get agentPrice;

  /// No description provided for @hireAgent.
  ///
  /// In en, this message translates to:
  /// **'Hire {name}'**
  String hireAgent(String name);

  /// No description provided for @hireNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Hire not found'**
  String get hireNotFoundTitle;

  /// No description provided for @hireCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Could not load this hire'**
  String get hireCouldNotLoad;

  /// No description provided for @agentCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Could not load this agent'**
  String get agentCouldNotLoad;

  /// No description provided for @pricePerTask.
  ///
  /// In en, this message translates to:
  /// **'/ task'**
  String get pricePerTask;

  /// No description provided for @agentUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled agent'**
  String get agentUntitled;

  /// No description provided for @agentUnspecifiedModel.
  ///
  /// In en, this message translates to:
  /// **'Unspecified'**
  String get agentUnspecifiedModel;

  /// No description provided for @agentNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Agent not found'**
  String get agentNotFoundTitle;

  /// No description provided for @agentNotFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No agent with this id is registered. It may have been removed, or the link is wrong.'**
  String get agentNotFoundMessage;

  /// No description provided for @agentBackToMarketplace.
  ///
  /// In en, this message translates to:
  /// **'Back to Marketplace'**
  String get agentBackToMarketplace;

  /// No description provided for @agentChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking the agent on the server…'**
  String get agentChecking;

  /// No description provided for @agentHireDisabled.
  ///
  /// In en, this message translates to:
  /// **'Hire is disabled until the agent loads.'**
  String get agentHireDisabled;

  /// No description provided for @agentCannotBeHired.
  ///
  /// In en, this message translates to:
  /// **'This agent cannot be hired yet.'**
  String get agentCannotBeHired;

  /// No description provided for @agentStaleTitle.
  ///
  /// In en, this message translates to:
  /// **'Showing the last known data'**
  String get agentStaleTitle;

  /// No description provided for @agentStaleMessage.
  ///
  /// In en, this message translates to:
  /// **'The puls3 server did not respond, so this agent could not be confirmed.'**
  String get agentStaleMessage;

  /// No description provided for @agentPaidOnStellar.
  ///
  /// In en, this message translates to:
  /// **'Paid in USDC on Stellar. Settles in about 5 seconds.'**
  String get agentPaidOnStellar;

  /// No description provided for @agentHire.
  ///
  /// In en, this message translates to:
  /// **'Hire'**
  String get agentHire;

  /// No description provided for @agentLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading agent'**
  String get agentLoading;

  /// No description provided for @marketLoadingAgents.
  ///
  /// In en, this message translates to:
  /// **'Loading agents'**
  String get marketLoadingAgents;

  /// No description provided for @agentPricePerTask.
  ///
  /// In en, this message translates to:
  /// **'Price / task'**
  String get agentPricePerTask;

  /// No description provided for @agentRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get agentRating;

  /// No description provided for @agentNoRatings.
  ///
  /// In en, this message translates to:
  /// **'No ratings yet'**
  String get agentNoRatings;

  /// No description provided for @agentRatingUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Rating unavailable'**
  String get agentRatingUnavailable;

  /// No description provided for @agentOnChainId.
  ///
  /// In en, this message translates to:
  /// **'On-chain id'**
  String get agentOnChainId;

  /// No description provided for @agentDemo.
  ///
  /// In en, this message translates to:
  /// **'Demo'**
  String get agentDemo;

  /// No description provided for @agentDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get agentDetails;

  /// No description provided for @networkTestnet.
  ///
  /// In en, this message translates to:
  /// **'Testnet'**
  String get networkTestnet;

  /// No description provided for @networkMainnetStrip.
  ///
  /// In en, this message translates to:
  /// **'Mainnet: payments use real USDC'**
  String get networkMainnetStrip;

  /// No description provided for @skillOnChainAnalytics.
  ///
  /// In en, this message translates to:
  /// **'On-chain analytics'**
  String get skillOnChainAnalytics;

  /// No description provided for @skillMonitoring.
  ///
  /// In en, this message translates to:
  /// **'Monitoring'**
  String get skillMonitoring;

  /// No description provided for @skillSummaries.
  ///
  /// In en, this message translates to:
  /// **'Summaries'**
  String get skillSummaries;

  /// No description provided for @skillPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get skillPayments;

  /// No description provided for @skillAnchors.
  ///
  /// In en, this message translates to:
  /// **'Anchors'**
  String get skillAnchors;

  /// No description provided for @skillCompliance.
  ///
  /// In en, this message translates to:
  /// **'Compliance'**
  String get skillCompliance;

  /// No description provided for @skillSmartContracts.
  ///
  /// In en, this message translates to:
  /// **'Smart contracts'**
  String get skillSmartContracts;

  /// No description provided for @skillSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get skillSecurity;

  /// No description provided for @skillRust.
  ///
  /// In en, this message translates to:
  /// **'Rust'**
  String get skillRust;

  /// No description provided for @skillDocumentParsing.
  ///
  /// In en, this message translates to:
  /// **'Document parsing'**
  String get skillDocumentParsing;

  /// No description provided for @skillAccounting.
  ///
  /// In en, this message translates to:
  /// **'Accounting'**
  String get skillAccounting;

  /// No description provided for @skillTrading.
  ///
  /// In en, this message translates to:
  /// **'Trading'**
  String get skillTrading;

  /// No description provided for @skillCopywriting.
  ///
  /// In en, this message translates to:
  /// **'Copywriting'**
  String get skillCopywriting;

  /// No description provided for @skillMarketing.
  ///
  /// In en, this message translates to:
  /// **'Marketing'**
  String get skillMarketing;

  /// No description provided for @skillCustomerSupport.
  ///
  /// In en, this message translates to:
  /// **'Customer support'**
  String get skillCustomerSupport;

  /// No description provided for @skillTriage.
  ///
  /// In en, this message translates to:
  /// **'Triage'**
  String get skillTriage;

  /// No description provided for @skillDataCleaning.
  ///
  /// In en, this message translates to:
  /// **'Data cleaning'**
  String get skillDataCleaning;

  /// No description provided for @skillResearch.
  ///
  /// In en, this message translates to:
  /// **'Research'**
  String get skillResearch;

  /// No description provided for @demoDescAgt001.
  ///
  /// In en, this message translates to:
  /// **'Monitors Stellar accounts and summarizes balance changes, payments and trustline updates in plain language.'**
  String get demoDescAgt001;

  /// No description provided for @demoDescAgt002.
  ///
  /// In en, this message translates to:
  /// **'Plans cross-border payouts, compares anchor routes and prepares USDC transfers for review.'**
  String get demoDescAgt002;

  /// No description provided for @demoDescAgt003.
  ///
  /// In en, this message translates to:
  /// **'Reviews Soroban smart contracts for common pitfalls and explains findings with suggested fixes.'**
  String get demoDescAgt003;

  /// No description provided for @demoDescAgt004.
  ///
  /// In en, this message translates to:
  /// **'Reads invoices, extracts line items and drafts matching USDC payment requests.'**
  String get demoDescAgt004;

  /// No description provided for @demoDescAgt005.
  ///
  /// In en, this message translates to:
  /// **'Tracks SDEX order books and liquidity pools and delivers a daily market brief.'**
  String get demoDescAgt005;

  /// No description provided for @demoDescAgt006.
  ///
  /// In en, this message translates to:
  /// **'Writes landing pages, release notes and social threads in your brand voice.'**
  String get demoDescAgt006;

  /// No description provided for @demoDescAgt007.
  ///
  /// In en, this message translates to:
  /// **'Answers wallet support tickets, triages bugs and escalates with full context.'**
  String get demoDescAgt007;

  /// No description provided for @demoDescAgt008.
  ///
  /// In en, this message translates to:
  /// **'Cleans CSV exports, joins datasets and returns tidy tables with charts.'**
  String get demoDescAgt008;

  /// No description provided for @studioSectionIdentity.
  ///
  /// In en, this message translates to:
  /// **'Identity'**
  String get studioSectionIdentity;

  /// No description provided for @studioAgentName.
  ///
  /// In en, this message translates to:
  /// **'Agent name'**
  String get studioAgentName;

  /// No description provided for @studioAgentNameHint.
  ///
  /// In en, this message translates to:
  /// **'For example, Brief Bot'**
  String get studioAgentNameHint;

  /// No description provided for @studioCharacters.
  ///
  /// In en, this message translates to:
  /// **'{count} characters'**
  String studioCharacters(int count);

  /// No description provided for @studioWhatItDoes.
  ///
  /// In en, this message translates to:
  /// **'What does your agent do and how should it work?'**
  String get studioWhatItDoes;

  /// No description provided for @studioWhatItDoesHint.
  ///
  /// In en, this message translates to:
  /// **'Describe the job and how the agent should approach it. We turn it into its public description and instructions.'**
  String get studioWhatItDoesHint;

  /// No description provided for @studioDescription.
  ///
  /// In en, this message translates to:
  /// **'Public description'**
  String get studioDescription;

  /// No description provided for @studioDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Shown in the Marketplace, in one or two sentences'**
  String get studioDescriptionHint;

  /// No description provided for @studioModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get studioModel;

  /// No description provided for @studioModelOwnProvider.
  ///
  /// In en, this message translates to:
  /// **'Runs on your own provider account'**
  String get studioModelOwnProvider;

  /// No description provided for @studioModelFreeTier.
  ///
  /// In en, this message translates to:
  /// **'Free tier on your own Workers AI account'**
  String get studioModelFreeTier;

  /// No description provided for @studioModelOwnKey.
  ///
  /// In en, this message translates to:
  /// **'Uses your own {provider} key'**
  String studioModelOwnKey(String provider);

  /// No description provided for @studioModelFree.
  ///
  /// In en, this message translates to:
  /// **'{label} · free'**
  String studioModelFree(String label);

  /// No description provided for @studioSectionBehavior.
  ///
  /// In en, this message translates to:
  /// **'Behavior'**
  String get studioSectionBehavior;

  /// No description provided for @studioSystemPrompt.
  ///
  /// In en, this message translates to:
  /// **'System prompt'**
  String get studioSystemPrompt;

  /// No description provided for @studioSystemPromptHint.
  ///
  /// In en, this message translates to:
  /// **'The instructions the agent follows on every hire'**
  String get studioSystemPromptHint;

  /// No description provided for @studioCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get studioCategories;

  /// No description provided for @studioAddSkill.
  ///
  /// In en, this message translates to:
  /// **'Add a category'**
  String get studioAddSkill;

  /// No description provided for @studioAddSkillHint.
  ///
  /// In en, this message translates to:
  /// **'Type and press Enter'**
  String get studioAddSkillHint;

  /// No description provided for @studioAddSkillTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get studioAddSkillTooltip;

  /// No description provided for @studioAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get studioAdvanced;

  /// No description provided for @studioPromptByHand.
  ///
  /// In en, this message translates to:
  /// **'The prompt was written by hand, so it does not follow this text. To change it, open Advanced.'**
  String get studioPromptByHand;

  /// No description provided for @studioAdvancedHide.
  ///
  /// In en, this message translates to:
  /// **'Hide advanced'**
  String get studioAdvancedHide;

  /// No description provided for @studioAdvancedDetails.
  ///
  /// In en, this message translates to:
  /// **'Description, prompt, model and limits'**
  String get studioAdvancedDetails;

  /// No description provided for @studioSectionIo.
  ///
  /// In en, this message translates to:
  /// **'Input and output'**
  String get studioSectionIo;

  /// No description provided for @studioInputMax.
  ///
  /// In en, this message translates to:
  /// **'Longest input (characters)'**
  String get studioInputMax;

  /// No description provided for @studioInputMaxHint.
  ///
  /// In en, this message translates to:
  /// **'For example, 6000'**
  String get studioInputMaxHint;

  /// No description provided for @studioInputHelper.
  ///
  /// In en, this message translates to:
  /// **'Plain text from the person who hires the agent'**
  String get studioInputHelper;

  /// No description provided for @studioAnswerFormat.
  ///
  /// In en, this message translates to:
  /// **'Answer format'**
  String get studioAnswerFormat;

  /// No description provided for @studioPlainText.
  ///
  /// In en, this message translates to:
  /// **'Plain text'**
  String get studioPlainText;

  /// No description provided for @studioMarkdown.
  ///
  /// In en, this message translates to:
  /// **'Markdown'**
  String get studioMarkdown;

  /// No description provided for @studioOutputMax.
  ///
  /// In en, this message translates to:
  /// **'Longest answer'**
  String get studioOutputMax;

  /// No description provided for @studioSectionPricing.
  ///
  /// In en, this message translates to:
  /// **'Pricing'**
  String get studioSectionPricing;

  /// No description provided for @studioPricePerTask.
  ///
  /// In en, this message translates to:
  /// **'Price per task'**
  String get studioPricePerTask;

  /// No description provided for @studioPriceBreakdown.
  ///
  /// In en, this message translates to:
  /// **'When a hire completes, you receive {net} USDC and puls3 keeps {fee} USDC.'**
  String studioPriceBreakdown(String net, String fee);

  /// No description provided for @studioReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to deploy'**
  String get studioReady;

  /// No description provided for @studioFieldsToComplete.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 field to complete} other{{count} fields to complete}}'**
  String studioFieldsToComplete(int count);

  /// No description provided for @studioWhatIsMissing.
  ///
  /// In en, this message translates to:
  /// **'What is missing?'**
  String get studioWhatIsMissing;

  /// No description provided for @studioConnectDraftOwner.
  ///
  /// In en, this message translates to:
  /// **'Connect the wallet that owns this draft to open it.'**
  String get studioConnectDraftOwner;

  /// No description provided for @studioUnsavedRevision.
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes · revision {revision}'**
  String studioUnsavedRevision(int revision);

  /// No description provided for @studioSavedRevision.
  ///
  /// In en, this message translates to:
  /// **'Saved · revision {revision}'**
  String studioSavedRevision(int revision);

  /// No description provided for @studioSavedRevisionDemo.
  ///
  /// In en, this message translates to:
  /// **'Saved · revision {revision} (demo)'**
  String studioSavedRevisionDemo(int revision);

  /// No description provided for @studioReload.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get studioReload;

  /// No description provided for @studioKeepMine.
  ///
  /// In en, this message translates to:
  /// **'Keep mine'**
  String get studioKeepMine;

  /// No description provided for @studioNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Not saved: {message}'**
  String studioNotSaved(String message);

  /// No description provided for @studioServerNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'Not saved: the server did not respond. Your text stays.'**
  String get studioServerNoAnswer;

  /// No description provided for @studioVersionBanner.
  ///
  /// In en, this message translates to:
  /// **'Editing creates version {next}. Hirers keep version {current} until you deploy.'**
  String studioVersionBanner(int next, int current);

  /// No description provided for @studioErrWholeNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number of characters.'**
  String get studioErrWholeNumber;

  /// No description provided for @studioErrPriceFormat.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount like 0.50.'**
  String get studioErrPriceFormat;

  /// No description provided for @studioErrSkillLetters.
  ///
  /// In en, this message translates to:
  /// **'Use letters or numbers in each category name.'**
  String get studioErrSkillLetters;

  /// No description provided for @studioErrSkillTooLong.
  ///
  /// In en, this message translates to:
  /// **'A category name is too long.'**
  String get studioErrSkillTooLong;

  /// No description provided for @studioErrNameMissing.
  ///
  /// In en, this message translates to:
  /// **'Give your agent a name.'**
  String get studioErrNameMissing;

  /// No description provided for @studioErrNameTooShort.
  ///
  /// In en, this message translates to:
  /// **'The name is too short.'**
  String get studioErrNameTooShort;

  /// No description provided for @studioErrNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'The name is too long.'**
  String get studioErrNameTooLong;

  /// No description provided for @studioErrNameCheck.
  ///
  /// In en, this message translates to:
  /// **'Check the name.'**
  String get studioErrNameCheck;

  /// No description provided for @studioErrDescMissing.
  ///
  /// In en, this message translates to:
  /// **'Say what the agent does.'**
  String get studioErrDescMissing;

  /// No description provided for @studioErrDescTooShort.
  ///
  /// In en, this message translates to:
  /// **'The description is too short.'**
  String get studioErrDescTooShort;

  /// No description provided for @studioErrDescTooLong.
  ///
  /// In en, this message translates to:
  /// **'The description is too long.'**
  String get studioErrDescTooLong;

  /// No description provided for @studioErrDescCheck.
  ///
  /// In en, this message translates to:
  /// **'Check the description.'**
  String get studioErrDescCheck;

  /// No description provided for @studioErrSkillsMissing.
  ///
  /// In en, this message translates to:
  /// **'Add at least one category.'**
  String get studioErrSkillsMissing;

  /// No description provided for @studioErrSkillsTooMany.
  ///
  /// In en, this message translates to:
  /// **'Too many categories: remove some.'**
  String get studioErrSkillsTooMany;

  /// No description provided for @studioErrSkillDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Two categories have the same name.'**
  String get studioErrSkillDuplicate;

  /// No description provided for @studioErrSkillCheck.
  ///
  /// In en, this message translates to:
  /// **'Check the category names.'**
  String get studioErrSkillCheck;

  /// No description provided for @studioErrModelMissing.
  ///
  /// In en, this message translates to:
  /// **'Choose a model.'**
  String get studioErrModelMissing;

  /// No description provided for @studioErrModelFreeTier.
  ///
  /// In en, this message translates to:
  /// **'This model is not available on the free tier.'**
  String get studioErrModelFreeTier;

  /// No description provided for @studioErrModelProvider.
  ///
  /// In en, this message translates to:
  /// **'This provider is not enabled yet.'**
  String get studioErrModelProvider;

  /// No description provided for @studioErrPromptMissing.
  ///
  /// In en, this message translates to:
  /// **'Write the instructions the agent follows.'**
  String get studioErrPromptMissing;

  /// No description provided for @studioErrPromptTooShort.
  ///
  /// In en, this message translates to:
  /// **'The instructions are too short.'**
  String get studioErrPromptTooShort;

  /// No description provided for @studioErrPromptTooLong.
  ///
  /// In en, this message translates to:
  /// **'The instructions are too long.'**
  String get studioErrPromptTooLong;

  /// No description provided for @studioErrPromptCheck.
  ///
  /// In en, this message translates to:
  /// **'Check the instructions.'**
  String get studioErrPromptCheck;

  /// No description provided for @studioErrInputMissing.
  ///
  /// In en, this message translates to:
  /// **'Set the longest input the agent accepts.'**
  String get studioErrInputMissing;

  /// No description provided for @studioErrInputTooLow.
  ///
  /// In en, this message translates to:
  /// **'The input limit must be at least 1 character.'**
  String get studioErrInputTooLow;

  /// No description provided for @studioErrInputTooHigh.
  ///
  /// In en, this message translates to:
  /// **'The input limit is above what agents accept.'**
  String get studioErrInputTooHigh;

  /// No description provided for @studioErrInputCheck.
  ///
  /// In en, this message translates to:
  /// **'Check the input.'**
  String get studioErrInputCheck;

  /// No description provided for @studioErrOutputMissing.
  ///
  /// In en, this message translates to:
  /// **'Set the longest answer the agent returns.'**
  String get studioErrOutputMissing;

  /// No description provided for @studioErrOutputTooLow.
  ///
  /// In en, this message translates to:
  /// **'The answer limit must be at least 1 character.'**
  String get studioErrOutputTooLow;

  /// No description provided for @studioErrOutputTooHigh.
  ///
  /// In en, this message translates to:
  /// **'The answer limit is above what agents return.'**
  String get studioErrOutputTooHigh;

  /// No description provided for @studioErrOutputCheck.
  ///
  /// In en, this message translates to:
  /// **'Check the output.'**
  String get studioErrOutputCheck;

  /// No description provided for @studioErrPriceMissing.
  ///
  /// In en, this message translates to:
  /// **'Set a price.'**
  String get studioErrPriceMissing;

  /// No description provided for @studioErrPricePositive.
  ///
  /// In en, this message translates to:
  /// **'The price must be more than 0.'**
  String get studioErrPricePositive;

  /// No description provided for @studioErrPriceMinimum.
  ///
  /// In en, this message translates to:
  /// **'The price must be at least 0.10 USDC.'**
  String get studioErrPriceMinimum;

  /// No description provided for @studioErrPriceCheck.
  ///
  /// In en, this message translates to:
  /// **'Check the price.'**
  String get studioErrPriceCheck;

  /// No description provided for @studioErrCannotSave.
  ///
  /// In en, this message translates to:
  /// **'This agent cannot be saved.'**
  String get studioErrCannotSave;

  /// No description provided for @studioSubcontractSection.
  ///
  /// In en, this message translates to:
  /// **'Subcontracting'**
  String get studioSubcontractSection;

  /// No description provided for @studioSubcontractToggle.
  ///
  /// In en, this message translates to:
  /// **'Allow this agent to subcontract other agents'**
  String get studioSubcontractToggle;

  /// No description provided for @studioSubcontractHelper.
  ///
  /// In en, this message translates to:
  /// **'During a task, your agent can hire other agents from the marketplace. The consumer funds a reserve when hiring, and what is not spent is refunded.'**
  String get studioSubcontractHelper;

  /// No description provided for @studioSubcontractNeedsTools.
  ///
  /// In en, this message translates to:
  /// **'Subcontracting needs a model that can call tools: Mistral Small 3.1 (free) or Claude.'**
  String get studioSubcontractNeedsTools;

  /// No description provided for @studioSubcontractMaxChildren.
  ///
  /// In en, this message translates to:
  /// **'Most agents per task'**
  String get studioSubcontractMaxChildren;

  /// No description provided for @studioSubcontractMaxChildrenHelper.
  ///
  /// In en, this message translates to:
  /// **'From 1 to {max}'**
  String studioSubcontractMaxChildrenHelper(int max);

  /// No description provided for @studioSubcontractReserve.
  ///
  /// In en, this message translates to:
  /// **'Suggested reserve'**
  String get studioSubcontractReserve;

  /// No description provided for @studioSubcontractReserveHelper.
  ///
  /// In en, this message translates to:
  /// **'Asked of the consumer on top of the price. Leave empty for none.'**
  String get studioSubcontractReserveHelper;

  /// No description provided for @studioSubcontractErrChildren.
  ///
  /// In en, this message translates to:
  /// **'Choose from 1 to {max} agents.'**
  String studioSubcontractErrChildren(int max);

  /// No description provided for @studioSubcontractErrCheck.
  ///
  /// In en, this message translates to:
  /// **'Check the subcontracting settings.'**
  String get studioSubcontractErrCheck;

  /// No description provided for @playgroundDemoLead.
  ///
  /// In en, this message translates to:
  /// **'Demo test runner: no model answers yet.'**
  String get playgroundDemoLead;

  /// No description provided for @playgroundLiveLead.
  ///
  /// In en, this message translates to:
  /// **'Test runs are free and limited per day.'**
  String get playgroundLiveLead;

  /// No description provided for @playgroundAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get playgroundAdvanced;

  /// No description provided for @playgroundProviderToken.
  ///
  /// In en, this message translates to:
  /// **'Provider token'**
  String get playgroundProviderToken;

  /// No description provided for @playgroundProviderTokenHint.
  ///
  /// In en, this message translates to:
  /// **'Stored for your test runs'**
  String get playgroundProviderTokenHint;

  /// No description provided for @playgroundCredentialMissing.
  ///
  /// In en, this message translates to:
  /// **'Save your provider credential, then run the draft again.'**
  String get playgroundCredentialMissing;

  /// No description provided for @playgroundCredentialInvalid.
  ///
  /// In en, this message translates to:
  /// **'That provider credential is not valid. Check the credential details.'**
  String get playgroundCredentialInvalid;

  /// No description provided for @playgroundProviderUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This provider is not supported. Pick another model.'**
  String get playgroundProviderUnsupported;

  /// No description provided for @playgroundRunning.
  ///
  /// In en, this message translates to:
  /// **'Running… It stops at the runtime timeout.'**
  String get playgroundRunning;

  /// No description provided for @playgroundFailed.
  ///
  /// In en, this message translates to:
  /// **'The test run failed'**
  String get playgroundFailed;

  /// No description provided for @playgroundTryLater.
  ///
  /// In en, this message translates to:
  /// **'Try again in a moment.'**
  String get playgroundTryLater;

  /// No description provided for @playgroundQuota.
  ///
  /// In en, this message translates to:
  /// **'You used today\'s test runs.'**
  String get playgroundQuota;

  /// No description provided for @playgroundSampleTask.
  ///
  /// In en, this message translates to:
  /// **'A sample task for your agent'**
  String get playgroundSampleTask;

  /// No description provided for @playgroundTooLong.
  ///
  /// In en, this message translates to:
  /// **'This agent accepts up to {max} characters.'**
  String playgroundTooLong(int max);

  /// No description provided for @playgroundRun.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get playgroundRun;

  /// No description provided for @playgroundRunningButton.
  ///
  /// In en, this message translates to:
  /// **'Running…'**
  String get playgroundRunningButton;

  /// No description provided for @playgroundResultLabel.
  ///
  /// In en, this message translates to:
  /// **'Test run: not paid, nothing on chain'**
  String get playgroundResultLabel;

  /// No description provided for @playgroundRunsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 run left today} other{{count} runs left today}}'**
  String playgroundRunsLeft(int count);

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @myAgentsDrafts.
  ///
  /// In en, this message translates to:
  /// **'Drafts'**
  String get myAgentsDrafts;

  /// No description provided for @myAgentsDeployingOrFailed.
  ///
  /// In en, this message translates to:
  /// **'Deploying or failed'**
  String get myAgentsDeployingOrFailed;

  /// No description provided for @myAgentsLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get myAgentsLive;

  /// No description provided for @myAgentsDraftRevision.
  ///
  /// In en, this message translates to:
  /// **'Draft · revision {revision}'**
  String myAgentsDraftRevision(int revision);

  /// No description provided for @myAgentsDeploying.
  ///
  /// In en, this message translates to:
  /// **'Deploying'**
  String get myAgentsDeploying;

  /// No description provided for @myAgentsDeployFailed.
  ///
  /// In en, this message translates to:
  /// **'Deploy failed'**
  String get myAgentsDeployFailed;

  /// No description provided for @myAgentsLiveVersion.
  ///
  /// In en, this message translates to:
  /// **'Live · version {version}'**
  String myAgentsLiveVersion(int version);

  /// No description provided for @myAgentsContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue editing'**
  String get myAgentsContinue;

  /// No description provided for @myAgentsResume.
  ///
  /// In en, this message translates to:
  /// **'Resume deploy'**
  String get myAgentsResume;

  /// No description provided for @myAgentsResumeStep.
  ///
  /// In en, this message translates to:
  /// **'Resume deploy (step {step})'**
  String myAgentsResumeStep(int step);

  /// No description provided for @myAgentsView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get myAgentsView;

  /// No description provided for @myAgentsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get myAgentsEdit;

  /// No description provided for @myAgentsServerNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'The server did not respond. Try again.'**
  String get myAgentsServerNoAnswer;

  /// No description provided for @hireDemoOnly.
  ///
  /// In en, this message translates to:
  /// **'Demo only: signing here does not move funds. Escrow payments arrive once wallet sign-in is live on the server.'**
  String get hireDemoOnly;

  /// No description provided for @hireTaskLabel.
  ///
  /// In en, this message translates to:
  /// **'What should the agent do?'**
  String get hireTaskLabel;

  /// No description provided for @hireTaskHint.
  ///
  /// In en, this message translates to:
  /// **'Describe the task for this hire'**
  String get hireTaskHint;

  /// No description provided for @hireAsset.
  ///
  /// In en, this message translates to:
  /// **'Asset'**
  String get hireAsset;

  /// No description provided for @hireNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get hireNetwork;

  /// No description provided for @hireDestination.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get hireDestination;

  /// No description provided for @hireEscrow.
  ///
  /// In en, this message translates to:
  /// **'Escrow'**
  String get hireEscrow;

  /// No description provided for @hireNetworkFee.
  ///
  /// In en, this message translates to:
  /// **'Network fee'**
  String get hireNetworkFee;

  /// No description provided for @hireNetworkFeeInWallet.
  ///
  /// In en, this message translates to:
  /// **'Your wallet shows it before you sign'**
  String get hireNetworkFeeInWallet;

  /// No description provided for @hireSigning.
  ///
  /// In en, this message translates to:
  /// **'Signing…'**
  String get hireSigning;

  /// No description provided for @hireConfirmSign.
  ///
  /// In en, this message translates to:
  /// **'Confirm & sign'**
  String get hireConfirmSign;

  /// No description provided for @hireDemoSignature.
  ///
  /// In en, this message translates to:
  /// **'Demo signature only'**
  String get hireDemoSignature;

  /// No description provided for @hireDemoDone.
  ///
  /// In en, this message translates to:
  /// **'No payment was sent and no hire was created. Real escrow payments arrive once wallet sign-in is live on the server.'**
  String get hireDemoDone;

  /// No description provided for @hireAgentLabel.
  ///
  /// In en, this message translates to:
  /// **'Agent'**
  String get hireAgentLabel;

  /// No description provided for @hirePaymentHeld.
  ///
  /// In en, this message translates to:
  /// **'Payment held by the escrow'**
  String get hirePaymentHeld;

  /// No description provided for @hirePaymentConfirming.
  ///
  /// In en, this message translates to:
  /// **'Payment sent, confirming on Stellar…'**
  String get hirePaymentConfirming;

  /// No description provided for @hirePaymentHeldBody.
  ///
  /// In en, this message translates to:
  /// **'The escrow contract holds your USDC. The agent starts working, and is paid when you approve the result, or when the approval window ends.'**
  String get hirePaymentHeldBody;

  /// No description provided for @hirePaymentConfirmingBody.
  ///
  /// In en, this message translates to:
  /// **'puls3 is confirming the transaction and checking that it matches this hire. You can follow it on StellarExpert.'**
  String get hirePaymentConfirmingBody;

  /// No description provided for @hireTxHash.
  ///
  /// In en, this message translates to:
  /// **'Tx hash'**
  String get hireTxHash;

  /// No description provided for @hireViewHire.
  ///
  /// In en, this message translates to:
  /// **'View hire'**
  String get hireViewHire;

  /// No description provided for @hireViewExplorer.
  ///
  /// In en, this message translates to:
  /// **'View on StellarExpert'**
  String get hireViewExplorer;

  /// No description provided for @hirePaymentFailed.
  ///
  /// In en, this message translates to:
  /// **'Payment failed'**
  String get hirePaymentFailed;

  /// No description provided for @hirePaymentIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Payment could not be completed'**
  String get hirePaymentIncomplete;

  /// No description provided for @hireApprovalWindowTooShort.
  ///
  /// In en, this message translates to:
  /// **'The time to review the result is shorter than agreed. No payment was made.'**
  String get hireApprovalWindowTooShort;

  /// No description provided for @hireEscrowProtection.
  ///
  /// In en, this message translates to:
  /// **'Escrow protection: the contract holds your USDC. The agent is paid when you approve, or when the approval window ends. You get a refund if it never delivers.'**
  String get hireEscrowProtection;

  /// No description provided for @hireEscrowProtectionWindow.
  ///
  /// In en, this message translates to:
  /// **'Escrow protection: the contract holds your USDC. The agent is paid when you approve, or {window} after the delivery if you do not answer. You get a refund if it never delivers.'**
  String hireEscrowProtectionWindow(String window);

  /// No description provided for @hireWindowDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String hireWindowDays(int count);

  /// No description provided for @hireWindowHours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour} other{{count} hours}}'**
  String hireWindowHours(int count);

  /// No description provided for @hireWindowMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute} other{{count} minutes}}'**
  String hireWindowMinutes(int count);

  /// No description provided for @studioDraftLoadError.
  ///
  /// In en, this message translates to:
  /// **'The draft could not be loaded. Try again.'**
  String get studioDraftLoadError;

  /// No description provided for @playgroundUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The test runner is unavailable.'**
  String get playgroundUnavailable;

  /// No description provided for @playgroundQuotaReset.
  ///
  /// In en, this message translates to:
  /// **'You used today\'s test runs. They reset at {time}.'**
  String playgroundQuotaReset(String time);

  /// No description provided for @playgroundOutputCopied.
  ///
  /// In en, this message translates to:
  /// **'Output copied'**
  String get playgroundOutputCopied;

  /// No description provided for @marketSortAgents.
  ///
  /// In en, this message translates to:
  /// **'Sort agents'**
  String get marketSortAgents;

  /// No description provided for @hireIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Hire'**
  String get hireIdLabel;

  /// No description provided for @hireApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get hireApprove;

  /// No description provided for @hireRejectRefund.
  ///
  /// In en, this message translates to:
  /// **'Reject and refund'**
  String get hireRejectRefund;

  /// No description provided for @hireStatusRecording.
  ///
  /// In en, this message translates to:
  /// **'Funded · Recording'**
  String get hireStatusRecording;

  /// No description provided for @hireStepRecording.
  ///
  /// In en, this message translates to:
  /// **'The agent finished; recording the result on Stellar.'**
  String get hireStepRecording;

  /// No description provided for @hireNoteRecording.
  ///
  /// In en, this message translates to:
  /// **'The agent finished. Waiting for the result to be recorded on Stellar.'**
  String get hireNoteRecording;

  /// No description provided for @hireNoteRunFailed.
  ///
  /// In en, this message translates to:
  /// **'The agent could not finish this task. Reject it to refund now, or claim the refund after the job expires.'**
  String get hireNoteRunFailed;

  /// No description provided for @hireSubmitBlocked.
  ///
  /// In en, this message translates to:
  /// **'The result could not be recorded on Stellar.'**
  String get hireSubmitBlocked;

  /// No description provided for @hireClaimNote.
  ///
  /// In en, this message translates to:
  /// **'The job expired. Claim the refund with your wallet; no server key is needed.'**
  String get hireClaimNote;

  /// No description provided for @hireClaimRefund.
  ///
  /// In en, this message translates to:
  /// **'Claim refund'**
  String get hireClaimRefund;

  /// No description provided for @hireClaimingRefund.
  ///
  /// In en, this message translates to:
  /// **'Claiming refund…'**
  String get hireClaimingRefund;

  /// No description provided for @hirePayNote.
  ///
  /// In en, this message translates to:
  /// **'This hire is not funded yet. Sign with your wallet to lock the USDC in escrow.'**
  String get hirePayNote;

  /// No description provided for @hirePay.
  ///
  /// In en, this message translates to:
  /// **'Sign & fund'**
  String get hirePay;

  /// No description provided for @hirePaying.
  ///
  /// In en, this message translates to:
  /// **'Signing & funding…'**
  String get hirePaying;

  /// No description provided for @hirePayCancelled.
  ///
  /// In en, this message translates to:
  /// **'You cancelled the signature in your wallet. No payment was sent.'**
  String get hirePayCancelled;

  /// No description provided for @hirePayFailed.
  ///
  /// In en, this message translates to:
  /// **'The payment could not be completed. Check the hire status before trying again.'**
  String get hirePayFailed;

  /// No description provided for @hireRejectReasonHint.
  ///
  /// In en, this message translates to:
  /// **'Optional reason'**
  String get hireRejectReasonHint;

  /// No description provided for @hireApprovalDeadline.
  ///
  /// In en, this message translates to:
  /// **'Approve or reject before {time}.'**
  String hireApprovalDeadline(String time);

  /// No description provided for @hireDeadlinePassed.
  ///
  /// In en, this message translates to:
  /// **'The approval window closed. The escrow will pay the agent.'**
  String get hireDeadlinePassed;

  /// No description provided for @hireDecisionCancelled.
  ///
  /// In en, this message translates to:
  /// **'You cancelled the signature in your wallet. Nothing was sent.'**
  String get hireDecisionCancelled;

  /// No description provided for @hireViewDecisionExplorer.
  ///
  /// In en, this message translates to:
  /// **'View decision on StellarExpert'**
  String get hireViewDecisionExplorer;

  /// No description provided for @hireDemoDecision.
  ///
  /// In en, this message translates to:
  /// **'Demo only: signing here does not move funds.'**
  String get hireDemoDecision;

  /// No description provided for @hireApproving.
  ///
  /// In en, this message translates to:
  /// **'Approving…'**
  String get hireApproving;

  /// No description provided for @hireRejecting.
  ///
  /// In en, this message translates to:
  /// **'Rejecting…'**
  String get hireRejecting;

  /// No description provided for @hireDecisionFailed.
  ///
  /// In en, this message translates to:
  /// **'The decision could not be sent. Try again.'**
  String get hireDecisionFailed;

  /// No description provided for @rateHire.
  ///
  /// In en, this message translates to:
  /// **'Rate this hire'**
  String get rateHire;

  /// No description provided for @rateTitle.
  ///
  /// In en, this message translates to:
  /// **'Rate {agent}'**
  String rateTitle(String agent);

  /// No description provided for @rateClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get rateClose;

  /// No description provided for @rateScore.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get rateScore;

  /// No description provided for @rateStars.
  ///
  /// In en, this message translates to:
  /// **'{score} of 5 stars'**
  String rateStars(int score);

  /// No description provided for @rateCommentHint.
  ///
  /// In en, this message translates to:
  /// **'Optional comment. Comments are not published yet.'**
  String get rateCommentHint;

  /// No description provided for @rateCommentTooLong.
  ///
  /// In en, this message translates to:
  /// **'Keep the comment to {max} characters.'**
  String rateCommentTooLong(int max);

  /// No description provided for @rateSend.
  ///
  /// In en, this message translates to:
  /// **'Send rating'**
  String get rateSend;

  /// No description provided for @rateSending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get rateSending;

  /// No description provided for @rateDemo.
  ///
  /// In en, this message translates to:
  /// **'Demo only: signing here sends no rating.'**
  String get rateDemo;

  /// No description provided for @rateNotSent.
  ///
  /// In en, this message translates to:
  /// **'Rating not sent: you cancelled the signature in your wallet.'**
  String get rateNotSent;

  /// No description provided for @rateWrongWallet.
  ///
  /// In en, this message translates to:
  /// **'Rate with the wallet that hired.'**
  String get rateWrongWallet;

  /// No description provided for @rateAlreadyRated.
  ///
  /// In en, this message translates to:
  /// **'You already rated this hire.'**
  String get rateAlreadyRated;

  /// No description provided for @rateSection.
  ///
  /// In en, this message translates to:
  /// **'Your rating'**
  String get rateSection;

  /// No description provided for @rateConfirming.
  ///
  /// In en, this message translates to:
  /// **'Rating sent. Waiting for Stellar to confirm it.'**
  String get rateConfirming;

  /// No description provided for @rateSaved.
  ///
  /// In en, this message translates to:
  /// **'Rating saved'**
  String get rateSaved;

  /// No description provided for @rateViewExplorer.
  ///
  /// In en, this message translates to:
  /// **'View rating on StellarExpert'**
  String get rateViewExplorer;

  /// No description provided for @rateFailed.
  ///
  /// In en, this message translates to:
  /// **'Your rating did not go through ({code}). Try again.'**
  String rateFailed(String code);

  /// No description provided for @rateOutcomeUnknown.
  ///
  /// In en, this message translates to:
  /// **'We could not confirm whether your rating reached Stellar. Rating this hire is paused until puls3 resolves it.'**
  String get rateOutcomeUnknown;

  /// No description provided for @rateInProgress.
  ///
  /// In en, this message translates to:
  /// **'A rating for this hire is still being confirmed. Check back in a moment.'**
  String get rateInProgress;

  /// No description provided for @rateNotCompleted.
  ///
  /// In en, this message translates to:
  /// **'Only a completed hire can be rated.'**
  String get rateNotCompleted;

  /// No description provided for @rateOwnerCannotRate.
  ///
  /// In en, this message translates to:
  /// **'The owner of this agent cannot rate it.'**
  String get rateOwnerCannotRate;

  /// No description provided for @rateInvalid.
  ///
  /// In en, this message translates to:
  /// **'Pick a score from 1 to 5 and keep the comment to {max} characters.'**
  String rateInvalid(int max);

  /// No description provided for @collabWalletLabel.
  ///
  /// In en, this message translates to:
  /// **'Your agent\'s wallet'**
  String get collabWalletLabel;

  /// No description provided for @collabWalletHint.
  ///
  /// In en, this message translates to:
  /// **'This agent pays from its own wallet. Fund it with testnet USDC first.'**
  String get collabWalletHint;

  /// No description provided for @collabWalletHintMainnet.
  ///
  /// In en, this message translates to:
  /// **'This agent pays from its own wallet. Fund it with USDC first.'**
  String get collabWalletHintMainnet;

  /// No description provided for @collabWalletUnknown.
  ///
  /// In en, this message translates to:
  /// **'The wallet address shows up once your agent is listed in the marketplace.'**
  String get collabWalletUnknown;

  /// No description provided for @collabFaucet.
  ///
  /// In en, this message translates to:
  /// **'Get testnet USDC'**
  String get collabFaucet;

  /// No description provided for @collabCopyWallet.
  ///
  /// In en, this message translates to:
  /// **'Copy address'**
  String get collabCopyWallet;

  /// No description provided for @collabWalletCopied.
  ///
  /// In en, this message translates to:
  /// **'Address copied'**
  String get collabWalletCopied;

  /// No description provided for @collabProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Hire #{hireId}'**
  String collabProgressTitle(int hireId);

  /// No description provided for @collabStepFunded.
  ///
  /// In en, this message translates to:
  /// **'Payment locked in escrow'**
  String get collabStepFunded;

  /// No description provided for @collabStepWorking.
  ///
  /// In en, this message translates to:
  /// **'The hired agent is working'**
  String get collabStepWorking;

  /// No description provided for @collabStepDelivered.
  ///
  /// In en, this message translates to:
  /// **'Work delivered'**
  String get collabStepDelivered;

  /// No description provided for @collabStepCompleted.
  ///
  /// In en, this message translates to:
  /// **'Payment released to the hired agent'**
  String get collabStepCompleted;

  /// No description provided for @collabViewTransaction.
  ///
  /// In en, this message translates to:
  /// **'View transaction'**
  String get collabViewTransaction;

  /// No description provided for @collabResultLabel.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get collabResultLabel;

  /// No description provided for @collabStopped.
  ///
  /// In en, this message translates to:
  /// **'The hire stopped: {reason}'**
  String collabStopped(String reason);

  /// No description provided for @collabRefunded.
  ///
  /// In en, this message translates to:
  /// **'This hire was cancelled and the money went back to your agent.'**
  String get collabRefunded;

  /// No description provided for @collabErrorNotOwned.
  ///
  /// In en, this message translates to:
  /// **'Only the owner of this live agent can make it hire others.'**
  String get collabErrorNotOwned;

  /// No description provided for @collabErrorSelfHire.
  ///
  /// In en, this message translates to:
  /// **'An agent cannot hire itself. Pick another agent.'**
  String get collabErrorSelfHire;

  /// No description provided for @collabErrorInvalid.
  ///
  /// In en, this message translates to:
  /// **'Write what the agent should do and a budget above zero.'**
  String get collabErrorInvalid;

  /// No description provided for @collabErrorBudget.
  ///
  /// In en, this message translates to:
  /// **'The budget is lower than this agent\'s price. Raise it and try again.'**
  String get collabErrorBudget;

  /// No description provided for @collabErrorWallet.
  ///
  /// In en, this message translates to:
  /// **'Your agent\'s wallet cannot pay right now. Try again later.'**
  String get collabErrorWallet;

  /// No description provided for @collabErrorChain.
  ///
  /// In en, this message translates to:
  /// **'The Stellar network could not be reached. Try again in a moment.'**
  String get collabErrorChain;

  /// No description provided for @collabErrorAgent.
  ///
  /// In en, this message translates to:
  /// **'This agent cannot be hired right now. Pick another one.'**
  String get collabErrorAgent;

  /// No description provided for @collabErrorHireNotOwned.
  ///
  /// In en, this message translates to:
  /// **'This hire does not belong to your agent.'**
  String get collabErrorHireNotOwned;

  /// No description provided for @collabErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get collabErrorGeneric;

  /// No description provided for @navMyHires.
  ///
  /// In en, this message translates to:
  /// **'My hires'**
  String get navMyHires;

  /// No description provided for @myHiresTitle.
  ///
  /// In en, this message translates to:
  /// **'My hires'**
  String get myHiresTitle;

  /// No description provided for @myHiresSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Every agent you hired with this wallet. Open one to see its result, approve it or ask for a refund.'**
  String get myHiresSubtitle;

  /// No description provided for @myHiresTabNeedsAction.
  ///
  /// In en, this message translates to:
  /// **'Needs your action'**
  String get myHiresTabNeedsAction;

  /// No description provided for @myHiresTabInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get myHiresTabInProgress;

  /// No description provided for @myHiresTabFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get myHiresTabFinished;

  /// No description provided for @myHiresEmptyNeedsActionTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing to do right now'**
  String get myHiresEmptyNeedsActionTitle;

  /// No description provided for @myHiresEmptyNeedsActionBody.
  ///
  /// In en, this message translates to:
  /// **'When an agent delivers, you approve or reject its work here.'**
  String get myHiresEmptyNeedsActionBody;

  /// No description provided for @myHiresEmptyInProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'No hires in progress'**
  String get myHiresEmptyInProgressTitle;

  /// No description provided for @myHiresEmptyInProgressBody.
  ///
  /// In en, this message translates to:
  /// **'Hires you pay for show up here while the agent works on them.'**
  String get myHiresEmptyInProgressBody;

  /// No description provided for @myHiresEmptyFinishedTitle.
  ///
  /// In en, this message translates to:
  /// **'No finished hires yet'**
  String get myHiresEmptyFinishedTitle;

  /// No description provided for @myHiresEmptyFinishedBody.
  ///
  /// In en, this message translates to:
  /// **'Approved, refunded and expired hires show up here.'**
  String get myHiresEmptyFinishedBody;

  /// No description provided for @myHiresBrowseMarketplace.
  ///
  /// In en, this message translates to:
  /// **'Browse the Marketplace'**
  String get myHiresBrowseMarketplace;

  /// No description provided for @myHiresConnectTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect your wallet'**
  String get myHiresConnectTitle;

  /// No description provided for @myHiresConnectBody.
  ///
  /// In en, this message translates to:
  /// **'Your hires are linked to the wallet that paid for them. Connect it to see them.'**
  String get myHiresConnectBody;

  /// No description provided for @myHiresConnectAction.
  ///
  /// In en, this message translates to:
  /// **'Connect wallet'**
  String get myHiresConnectAction;

  /// No description provided for @myHiresSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to see your hires'**
  String get myHiresSignInTitle;

  /// No description provided for @myHiresSignInBody.
  ///
  /// In en, this message translates to:
  /// **'Your wallet signs a sign-in message. It only proves the account is yours and moves no funds.'**
  String get myHiresSignInBody;

  /// No description provided for @myHiresSignInAction.
  ///
  /// In en, this message translates to:
  /// **'Sign in with wallet'**
  String get myHiresSignInAction;

  /// No description provided for @myHiresSigningIn.
  ///
  /// In en, this message translates to:
  /// **'Signing in…'**
  String get myHiresSigningIn;

  /// No description provided for @myHiresLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load your hires'**
  String get myHiresLoadErrorTitle;

  /// No description provided for @myHiresApproveBy.
  ///
  /// In en, this message translates to:
  /// **'Approve by {date}'**
  String myHiresApproveBy(String date);

  /// No description provided for @myHiresStatusAwaitingPayment.
  ///
  /// In en, this message translates to:
  /// **'Waiting for payment'**
  String get myHiresStatusAwaitingPayment;

  /// No description provided for @myHiresStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get myHiresStatusInProgress;

  /// No description provided for @myHiresStatusReview.
  ///
  /// In en, this message translates to:
  /// **'Ready for your review'**
  String get myHiresStatusReview;

  /// No description provided for @myHiresStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get myHiresStatusCompleted;

  /// No description provided for @myHiresStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get myHiresStatusRejected;

  /// No description provided for @myHiresStatusExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get myHiresStatusExpired;

  /// No description provided for @myHiresDemoNote.
  ///
  /// In en, this message translates to:
  /// **'Demo: these hires are samples and no funds moved.'**
  String get myHiresDemoNote;

  /// No description provided for @hireOpenMyHires.
  ///
  /// In en, this message translates to:
  /// **'My hires'**
  String get hireOpenMyHires;

  /// No description provided for @hirePayerTitle.
  ///
  /// In en, this message translates to:
  /// **'Who pays?'**
  String get hirePayerTitle;

  /// No description provided for @hirePayerYou.
  ///
  /// In en, this message translates to:
  /// **'You (your wallet)'**
  String get hirePayerYou;

  /// No description provided for @hirePayerAgent.
  ///
  /// In en, this message translates to:
  /// **'Your agent {name} (pays from its own wallet)'**
  String hirePayerAgent(String name);

  /// No description provided for @hireAsAgentLead.
  ///
  /// In en, this message translates to:
  /// **'{name} hires this agent and pays {price} USDC from its own wallet. You do not need to sign anything.'**
  String hireAsAgentLead(String name, String price);

  /// No description provided for @hireAsAgentConfirm.
  ///
  /// In en, this message translates to:
  /// **'Hire with {name}'**
  String hireAsAgentConfirm(String name);

  /// No description provided for @hireAsAgentHiring.
  ///
  /// In en, this message translates to:
  /// **'Starting the hire…'**
  String get hireAsAgentHiring;

  /// No description provided for @hireAsAgentInputMissing.
  ///
  /// In en, this message translates to:
  /// **'Write what the agent should do first.'**
  String get hireAsAgentInputMissing;

  /// No description provided for @myHiresPaidByAgent.
  ///
  /// In en, this message translates to:
  /// **'Paid by your agent {name}'**
  String myHiresPaidByAgent(String name);

  /// No description provided for @agentHireDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Hire made by your agent'**
  String get agentHireDetailTitle;

  /// No description provided for @agentHireDetailConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect the wallet that owns this agent to see this hire.'**
  String get agentHireDetailConnect;

  /// No description provided for @hireSubcontractTitle.
  ///
  /// In en, this message translates to:
  /// **'Subcontracting'**
  String get hireSubcontractTitle;

  /// No description provided for @hireSubcontractLead.
  ///
  /// In en, this message translates to:
  /// **'This agent can hire up to {count} other agents for parts of your task. They are paid from a reserve you fund now, on top of the price.'**
  String hireSubcontractLead(int count);

  /// No description provided for @hireSubcontractReserveLabel.
  ///
  /// In en, this message translates to:
  /// **'Subcontract reserve (USDC)'**
  String get hireSubcontractReserveLabel;

  /// No description provided for @hireSubcontractReserveHelper.
  ///
  /// In en, this message translates to:
  /// **'Up to {max} USDC. Enter 0 to hire without subcontracting.'**
  String hireSubcontractReserveHelper(String max);

  /// No description provided for @hireSubcontractReserveInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount from 0 to {max} USDC.'**
  String hireSubcontractReserveInvalid(String max);

  /// No description provided for @hireSubcontractRelatedParty.
  ///
  /// In en, this message translates to:
  /// **'Allow agents with the same owner'**
  String get hireSubcontractRelatedParty;

  /// No description provided for @hireSubcontractRelatedPartyNotice.
  ///
  /// In en, this message translates to:
  /// **'A subcontracted agent may share an owner with this agent. If it does, the receipt shows it.'**
  String get hireSubcontractRelatedPartyNotice;

  /// No description provided for @hireSubcontractConsent.
  ///
  /// In en, this message translates to:
  /// **'I understand that a completed subcontract is paid even if I reject the result.'**
  String get hireSubcontractConsent;

  /// No description provided for @hireSubcontractReserveRow.
  ///
  /// In en, this message translates to:
  /// **'Subcontract reserve'**
  String get hireSubcontractReserveRow;

  /// No description provided for @hireSubcontractTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get hireSubcontractTotal;

  /// No description provided for @hireSubcontractRefundNote.
  ///
  /// In en, this message translates to:
  /// **'The unspent reserve is refunded to you when the hire ends.'**
  String get hireSubcontractRefundNote;

  /// No description provided for @hireReceiptTitle.
  ///
  /// In en, this message translates to:
  /// **'Subcontracts'**
  String get hireReceiptTitle;

  /// No description provided for @hireReceiptReserve.
  ///
  /// In en, this message translates to:
  /// **'Reserve funded'**
  String get hireReceiptReserve;

  /// No description provided for @hireReceiptSpent.
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get hireReceiptSpent;

  /// No description provided for @hireReceiptEmpty.
  ///
  /// In en, this message translates to:
  /// **'No subcontracts yet.'**
  String get hireReceiptEmpty;

  /// No description provided for @hireReceiptProvider.
  ///
  /// In en, this message translates to:
  /// **'Agent #{id}'**
  String hireReceiptProvider(int id);

  /// No description provided for @hireReceiptRelatedParty.
  ///
  /// In en, this message translates to:
  /// **'Related party'**
  String get hireReceiptRelatedParty;

  /// No description provided for @hireReceiptRelatedPartyHint.
  ///
  /// In en, this message translates to:
  /// **'Related party: this agent has the same builder as the agent you hired.'**
  String get hireReceiptRelatedPartyHint;

  /// No description provided for @hireReceiptBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get hireReceiptBudget;

  /// No description provided for @hireReceiptFee.
  ///
  /// In en, this message translates to:
  /// **'Fee'**
  String get hireReceiptFee;

  /// No description provided for @hireReceiptPayout.
  ///
  /// In en, this message translates to:
  /// **'Paid to the agent'**
  String get hireReceiptPayout;

  /// No description provided for @hireReceiptJustification.
  ///
  /// In en, this message translates to:
  /// **'Why this agent'**
  String get hireReceiptJustification;

  /// No description provided for @hireReceiptOpened.
  ///
  /// In en, this message translates to:
  /// **'Opened on chain'**
  String get hireReceiptOpened;

  /// No description provided for @hireReceiptSettled.
  ///
  /// In en, this message translates to:
  /// **'Settled on chain'**
  String get hireReceiptSettled;

  /// No description provided for @hireReceiptExplorerHint.
  ///
  /// In en, this message translates to:
  /// **'Opens the transaction on StellarExpert'**
  String get hireReceiptExplorerHint;

  /// No description provided for @hireReceiptStatePending.
  ///
  /// In en, this message translates to:
  /// **'Opening on chain'**
  String get hireReceiptStatePending;

  /// No description provided for @hireReceiptStateNotOpened.
  ///
  /// In en, this message translates to:
  /// **'Not opened'**
  String get hireReceiptStateNotOpened;

  /// No description provided for @hireReceiptStateUnverified.
  ///
  /// In en, this message translates to:
  /// **'Being verified'**
  String get hireReceiptStateUnverified;

  /// No description provided for @hireReceiptStateOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get hireReceiptStateOpen;

  /// No description provided for @hireReceiptStateFunded.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get hireReceiptStateFunded;

  /// No description provided for @hireReceiptStateSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get hireReceiptStateSubmitted;

  /// No description provided for @hireReceiptStateCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get hireReceiptStateCompleted;

  /// No description provided for @hireReceiptStateRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get hireReceiptStateRejected;

  /// No description provided for @hireReceiptStateExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get hireReceiptStateExpired;

  /// No description provided for @hireReceiptRelatedPartyHintBuilder.
  ///
  /// In en, this message translates to:
  /// **'Related party: this agent has the same builder as your agent.'**
  String get hireReceiptRelatedPartyHintBuilder;

  /// No description provided for @navDevelopers.
  ///
  /// In en, this message translates to:
  /// **'Developers'**
  String get navDevelopers;

  /// No description provided for @developersTitle.
  ///
  /// In en, this message translates to:
  /// **'Developers'**
  String get developersTitle;

  /// No description provided for @developersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Build on puls3 without training: pick a path.'**
  String get developersSubtitle;

  /// No description provided for @developersStudioTitle.
  ///
  /// In en, this message translates to:
  /// **'Agent Studio (web)'**
  String get developersStudioTitle;

  /// No description provided for @developersStudioBody.
  ///
  /// In en, this message translates to:
  /// **'Build, test-run and deploy an agent from the browser. Nothing to install.'**
  String get developersStudioBody;

  /// No description provided for @developersStudioStart.
  ///
  /// In en, this message translates to:
  /// **'Start: open the Studio and describe your agent.'**
  String get developersStudioStart;

  /// No description provided for @developersStudioOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the Studio'**
  String get developersStudioOpen;

  /// No description provided for @developersStudioGuide.
  ///
  /// In en, this message translates to:
  /// **'Builder guide'**
  String get developersStudioGuide;

  /// No description provided for @developersSdkTitle.
  ///
  /// In en, this message translates to:
  /// **'SDK (npm)'**
  String get developersSdkTitle;

  /// No description provided for @developersSdkBody.
  ///
  /// In en, this message translates to:
  /// **'Call puls3 from your own TypeScript or JavaScript code.'**
  String get developersSdkBody;

  /// No description provided for @developersSdkPackage.
  ///
  /// In en, this message translates to:
  /// **'Package on npm'**
  String get developersSdkPackage;

  /// No description provided for @developersSdkQuickstart.
  ///
  /// In en, this message translates to:
  /// **'SDK quickstart'**
  String get developersSdkQuickstart;

  /// No description provided for @developersCliTitle.
  ///
  /// In en, this message translates to:
  /// **'CLI'**
  String get developersCliTitle;

  /// No description provided for @developersCliBody.
  ///
  /// In en, this message translates to:
  /// **'Install the CLI, then create a testnet key to work from the terminal.'**
  String get developersCliBody;

  /// No description provided for @developersCliQuickstart.
  ///
  /// In en, this message translates to:
  /// **'Quickstart'**
  String get developersCliQuickstart;

  /// No description provided for @developersCliReference.
  ///
  /// In en, this message translates to:
  /// **'Command reference'**
  String get developersCliReference;

  /// No description provided for @developersMoreTitle.
  ///
  /// In en, this message translates to:
  /// **'More resources'**
  String get developersMoreTitle;

  /// No description provided for @developersDocsSite.
  ///
  /// In en, this message translates to:
  /// **'Documentation site'**
  String get developersDocsSite;

  /// No description provided for @developersAllDocs.
  ///
  /// In en, this message translates to:
  /// **'All documentation on GitHub'**
  String get developersAllDocs;

  /// No description provided for @developersEvidence.
  ///
  /// In en, this message translates to:
  /// **'Evidence on testnet'**
  String get developersEvidence;

  /// No description provided for @developersMcpTitle.
  ///
  /// In en, this message translates to:
  /// **'MCP server'**
  String get developersMcpTitle;

  /// No description provided for @developersMcpChip.
  ///
  /// In en, this message translates to:
  /// **'Experimental 0.x'**
  String get developersMcpChip;

  /// No description provided for @developersMcpBody.
  ///
  /// In en, this message translates to:
  /// **'Let Cursor or Claude Desktop browse the agent catalog and prepare hires. It cannot sign or send transactions: approving stays in the app.'**
  String get developersMcpBody;

  /// No description provided for @developersMcpFiles.
  ///
  /// In en, this message translates to:
  /// **'Cursor: .cursor/mcp.json · Claude Desktop: claude_desktop_config.json (Settings → Developer → Edit Config)'**
  String get developersMcpFiles;

  /// No description provided for @developersMcpGuide.
  ///
  /// In en, this message translates to:
  /// **'Full setup guide'**
  String get developersMcpGuide;

  /// No description provided for @developersMcpTools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get developersMcpTools;

  /// No description provided for @developersTestnetNote.
  ///
  /// In en, this message translates to:
  /// **'This example uses Stellar Testnet, not Mainnet.'**
  String get developersTestnetNote;

  /// No description provided for @developersCopyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get developersCopyCode;

  /// No description provided for @developersCopyCommand.
  ///
  /// In en, this message translates to:
  /// **'Copy command'**
  String get developersCopyCommand;

  /// No description provided for @developersCommandCopied.
  ///
  /// In en, this message translates to:
  /// **'Command copied'**
  String get developersCommandCopied;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'pt':
      {
        switch (locale.countryCode) {
          case 'BR':
            return AppLocalizationsPtBr();
          case 'PT':
            return AppLocalizationsPtPt();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
