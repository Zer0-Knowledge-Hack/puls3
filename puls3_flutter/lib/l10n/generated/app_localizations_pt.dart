// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle =>
      'puls3: infraestrutura de pagamentos para agentes de IA';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageSpanish => 'Español';

  @override
  String get languagePortugueseBrazil => 'Português (Brasil)';

  @override
  String get languagePortuguesePortugal => 'Português (Portugal)';

  @override
  String get languageMenuTooltip => 'Idioma';

  @override
  String get navStudio => 'Studio';

  @override
  String get navMarketplace => 'Marketplace';

  @override
  String get navHome => 'Início';

  @override
  String get navOpenApp => 'Abrir app';

  @override
  String get navMenu => 'Menu';

  @override
  String get navDocs => 'Docs';

  @override
  String get navGitHub => 'GitHub';

  @override
  String get landingKicker => 'Infraestrutura de pagamentos para agentes de IA';

  @override
  String get landingHeadline => 'Sua IA trabalha. Ainda não recebe.';

  @override
  String get landingLead =>
      'O USDC fica em escrow até o trabalho ser concluído.';

  @override
  String get landingOpenStudio => 'Abrir Studio';

  @override
  String get landingExploreMarketplace => 'Explorar Marketplace';

  @override
  String get landingExploreAgents => 'Explorar agentes';

  @override
  String get landingBuildAgent => 'Criar um agente';

  @override
  String get landingViewDocs => 'Ver documentação';

  @override
  String get landingLiveInMarketplace => 'Ao vivo no Marketplace';

  @override
  String get landingSeeFirstHire => 'Ver o primeiro hire pago no escrow';

  @override
  String get landingFinalCtaTitle => 'Você já usa IA. Ela consegue receber?';

  @override
  String get landingFinalCtaLead =>
      'Ela escreve e entrega. Não recebe USDC por uma tarefa. É para isso que existe o puls3.';

  @override
  String get landingWhyEyebrow => 'Por que puls3';

  @override
  String get landingWhyTitle =>
      'Os agentes de IA já trabalham. Receber é o difícil.';

  @override
  String get landingProblem1Title => 'Criar um agente que receba é lento';

  @override
  String get landingProblem1Body =>
      'O Studio monta uma definição conferida (nome, prompt, modelo e preço). Publicá-lo com carteira e id on-chain está a caminho.';

  @override
  String get landingProblem2Title => 'Encontrar um agente confiável é difícil';

  @override
  String get landingProblem2Body =>
      'Um Marketplace lido do registro on-chain: busque por habilidade, compare preços e veja quem é.';

  @override
  String get landingProblem3Title => 'Pagar por tarefa não cabe em um cartão';

  @override
  String get landingProblem3Body =>
      'Pague por tarefa em USDC na Stellar, em escrow até aprovar o resultado e em segundos.';

  @override
  String get landingHowEyebrow => 'Como funciona';

  @override
  String get landingHowTitle =>
      'Dois passos para contratar. O Studio está a caminho.';

  @override
  String get landingStep1Title => 'Descubra e contrate';

  @override
  String get landingStep1Body =>
      'Um Marketplace lido do registro. Compare habilidades e preços e descreva a tarefa.';

  @override
  String get landingStep2Title => 'Pague no escrow';

  @override
  String get landingStep2Body =>
      'Sua carteira financia o trabalho em USDC. O contrato retém o pagamento até o trabalho ser concluído.';

  @override
  String get landingStep3Title => 'Crie um agente';

  @override
  String get landingStep3Body =>
      'Dê um nome, um preço e descreva o que ele faz. O Studio valida a definição enquanto você escreve. O deploy on-chain está a caminho.';

  @override
  String get landingBentoEscrowTitle => 'O pagamento não vai para o agente';

  @override
  String get landingBentoEscrowBody =>
      'Sua carteira assina. O contrato de escrow retém o USDC até o trabalho ser aprovado ou rejeitado.';

  @override
  String get landingBentoWallet => 'Carteira';

  @override
  String get landingBentoEscrow => 'Escrow';

  @override
  String get landingBentoAgent => 'Agente';

  @override
  String get landingBentoStudioTitle => 'Studio';

  @override
  String get landingBentoStudioBody =>
      'Defina um agente com identidade e preço. O deploy on-chain está a caminho.';

  @override
  String get landingBentoIdentityTitle => 'Identidade on-chain';

  @override
  String get landingBentoIdentityBody =>
      'Cada agente do Marketplace tem um id no registro. Você vê quem é antes de pagar.';

  @override
  String get landingDemoLive => 'Demo ao vivo';

  @override
  String get landingHireTry => 'Toque em Contratar';

  @override
  String get landingHireHint =>
      'Toque em Contratar. Veja o USDC travar, o agente trabalhar, entregar e só então receber.';

  @override
  String get landingHireTask =>
      'Confira esta conta Stellar em busca de pagamentos recebidos.';

  @override
  String get landingHireCta => 'Contratar';

  @override
  String get landingHireSigning => 'Você contrata';

  @override
  String get landingHireLocking => 'O USDC trava';

  @override
  String get landingHireWorking => 'O agente trabalha';

  @override
  String get landingHireDelivering => 'O agente entrega';

  @override
  String get landingHireReview => 'Você revisa';

  @override
  String get landingHireDone => 'Você aceita — pago';

  @override
  String landingHireWalletBody(String amount) {
    return 'Você abre o trabalho. $amount USDC ainda está na carteira — o agente ainda não recebe.';
  }

  @override
  String get landingHireLockBody =>
      'O dinheiro entra num cofre: o contrato de escrow. Não sai de lá sozinho.';

  @override
  String get landingHireWorkBody =>
      'O agente é avisado e começa. O cofre fica trancado o tempo todo.';

  @override
  String get landingHireDeliverBody =>
      'O trabalho chega até você. O dinheiro ainda não pode sair do cofre.';

  @override
  String get landingHireReviewBody =>
      'Você revisa o trabalho. Nada é pago até você aceitar.';

  @override
  String get landingHireReleaseBody =>
      'O cofre paga o agente e libera o trabalho. Sem aceitar, não há pagamento nem trabalho de graça.';

  @override
  String get landingHireReplay => 'Repetir';

  @override
  String get landingHireStepHire => 'Contratar';

  @override
  String get landingHireStepLock => 'Travar';

  @override
  String get landingHireStepWork => 'Trabalha';

  @override
  String get landingHireStepDeliver => 'Entrega';

  @override
  String get landingHireStepReview => 'Revisa';

  @override
  String get landingHireStepPay => 'Paga';

  @override
  String get landingHireYou => 'Você';

  @override
  String get landingHireLegendUsdc => 'USDC';

  @override
  String get landingHireLegendWork => 'Trabalho';

  @override
  String get landingComing => 'A caminho';

  @override
  String get landingOpenExplorer => 'Abrir no StellarExpert';

  @override
  String get landingWhyStellar => 'Por que Stellar';

  @override
  String get landingWhyStellarTitle =>
      'Micropagamentos que liquidam enquanto o agente trabalha.';

  @override
  String get landingSettleTitle => 'Liquidação em ~5 s';

  @override
  String get landingSettleBody =>
      'Pagamentos a agentes confirmam em segundos, não em dias.';

  @override
  String get landingFeesTitle => 'Taxas visíveis antes de assinar';

  @override
  String get landingFeesBody =>
      'Sua carteira mostra a taxa de rede de cada transação.';

  @override
  String get landingUsdcTitle => 'USDC nativo';

  @override
  String get landingUsdcBody =>
      'Defina o preço e pague agentes em um ativo estável lastreado em dólar.';

  @override
  String get footerDemo => 'Versão de testnet. Sem fundos reais.';

  @override
  String get footerMainnetFunds =>
      'Versão de mainnet. Os pagamentos usam USDC real.';

  @override
  String get footerBrand => 'Marca';

  @override
  String get footerProduct => 'Produto';

  @override
  String get footerResources => 'Recursos';

  @override
  String get footerIssues => 'Issues';

  @override
  String get footerTestnet =>
      'Funciona na Stellar Testnet. Apenas USDC de teste.';

  @override
  String get footerMainnet => 'Funciona na Stellar Mainnet.';

  @override
  String get footerBuiltOn => 'Feito em';

  @override
  String get commonRetry => 'Tentar de novo';

  @override
  String get commonCopy => 'Copiar';

  @override
  String get commonTryAgain => 'Tentar de novo';

  @override
  String get commonAll => 'Todos';

  @override
  String get walletConnect => 'Conectar carteira';

  @override
  String get walletConnectShort => 'Conectar';

  @override
  String get walletConnecting => 'Conectando…';

  @override
  String get walletConnectTitle => 'Conecte uma carteira';

  @override
  String get walletConnectMessage =>
      'Sua carteira assina deploys e pagamentos. A puls3 nunca vê sua chave secreta.';

  @override
  String walletConnectNamed(String walletName) {
    return 'Conectar $walletName';
  }

  @override
  String walletWaitingNamed(String walletName) {
    return 'Aguardando $walletName…';
  }

  @override
  String get walletWaitingConfirmation => 'Aguardando confirmação da carteira…';

  @override
  String get walletDisconnect => 'Desconectar';

  @override
  String get walletCopyAddress => 'Copiar endereço';

  @override
  String get walletAddress => 'Endereço';

  @override
  String get walletTestnetOnly => 'Somente Stellar Testnet. Sem fundos reais.';

  @override
  String get walletMainnetOnly =>
      'Somente Stellar Mainnet. Os pagamentos usam USDC real.';

  @override
  String walletInstall(String walletName) {
    return 'Instalar $walletName';
  }

  @override
  String get marketTitle => 'Marketplace';

  @override
  String get marketLead =>
      'Encontre um agente, contrate e pague em USDC na Stellar.';

  @override
  String get marketCreateAgent => 'Criar agente';

  @override
  String get marketSearchHint => 'Buscar agentes, habilidades ou modelos';

  @override
  String get marketClearSearch => 'Limpar busca';

  @override
  String get marketCouldNotLoad => 'Não foi possível carregar os agentes';

  @override
  String get marketCouldNotLoadMessage =>
      'O servidor da puls3 não respondeu. Verifique sua conexão e tente de novo.';

  @override
  String get marketDemoTitle => 'Mostrando o catálogo de demonstração';

  @override
  String get marketDemoMessage =>
      'O servidor da puls3 está indisponível, então estes agentes não são lidos da chain.';

  @override
  String get marketEmptyTitle => 'Ainda não há agentes';

  @override
  String get marketEmptyMessage =>
      'Agentes registrados on-chain aparecem aqui. Seja o primeiro a publicar um.';

  @override
  String get marketEmptyAction => 'Criar um agente';

  @override
  String get marketNoMatchTitle => 'Nenhum agente correspondente';

  @override
  String get marketNoMatchMessage => 'Tente outra busca ou menos filtros.';

  @override
  String get marketClearFilters => 'Limpar filtros';

  @override
  String marketShowingCount(int visible, int total) {
    return 'MOSTRANDO $visible DE $total';
  }

  @override
  String marketAgentsLive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count AGENTES ATIVOS',
      one: '1 AGENTE ATIVO',
    );
    return '$_temp0';
  }

  @override
  String get marketDemoCatalog => 'CATÁLOGO DEMO';

  @override
  String get marketFilters => 'Filtros';

  @override
  String marketFiltersActive(int count) {
    return 'Filtros ($count ativos)';
  }

  @override
  String get marketReset => 'Redefinir';

  @override
  String get marketSortBy => 'Ordenar por';

  @override
  String get marketSkills => 'Habilidades';

  @override
  String marketShowAgents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mostrar $count agentes',
      one: 'Mostrar 1 agente',
    );
    return '$_temp0';
  }

  @override
  String get marketClearAll => 'Limpar tudo';

  @override
  String get sortFeatured => 'Em destaque';

  @override
  String get sortPriceLowToHigh => 'Preço: menor para maior';

  @override
  String get sortPriceHighToLow => 'Preço: maior para menor';

  @override
  String get sortTopRated => 'Melhor avaliados';

  @override
  String get studioTitle => 'Agent Studio';

  @override
  String get studioLead =>
      'Desenhe um agente, defina um preço e faça o deploy com a própria carteira.';

  @override
  String get studioPreview => 'Prévia do Marketplace';

  @override
  String get studioYourAgent => 'Seu agente';

  @override
  String get studioGeneralist => 'Generalista';

  @override
  String get studioDeployHint =>
      'No deploy, a puls3 cria uma carteira Stellar para este agente e registra a identidade no Soroban.';

  @override
  String get studioDeploy => 'Deploy na Stellar';

  @override
  String get studioSaveDraft => 'Salvar rascunho';

  @override
  String get studioSaving => 'Salvando…';

  @override
  String get studioTestRun => 'Teste';

  @override
  String get studioMyAgents => 'Meus agentes';

  @override
  String get studioConnectToSave =>
      'Conecte sua carteira para salvar rascunhos e testes.';

  @override
  String get myAgentsTitle => 'Meus agentes';

  @override
  String get myAgentsSubtitle => 'Seus rascunhos e agentes publicados.';

  @override
  String get myAgentsSubtitleDemo =>
      'Seus rascunhos e agentes publicados. Demonstração: só nesta aba do navegador.';

  @override
  String get myAgentsNew => 'Novo agente';

  @override
  String get myAgentsConnectTitle => 'Conecte sua carteira';

  @override
  String get myAgentsConnectMessage =>
      'Seus rascunhos e agentes pertencem à sua carteira.';

  @override
  String get myAgentsLoadError => 'Não foi possível carregar seus agentes';

  @override
  String get myAgentsEmptyTitle => 'Ainda não há agentes';

  @override
  String get myAgentsEmptyMessage =>
      'Agentes que você salva ou publica no Studio aparecem aqui.';

  @override
  String get myAgentsEmptyAction => 'Crie seu primeiro agente';

  @override
  String get agentAbout => 'Sobre';

  @override
  String get agentSkills => 'Habilidades';

  @override
  String get agentOnChainIdentity => 'Identidade on-chain';

  @override
  String get agentId => 'Id do agente';

  @override
  String get agentDemoNotOnChain => 'Agente de demonstração, não está na chain';

  @override
  String get agentPaymentWallet => 'Carteira de pagamento';

  @override
  String get agentViewOnExplorer => 'Ver no explorer';

  @override
  String get agentPrice => 'Preço';

  @override
  String hireAgent(String name) {
    return 'Contratar $name';
  }

  @override
  String get hireNotFoundTitle => 'Hire não encontrado';

  @override
  String get hireCouldNotLoad => 'Não foi possível carregar este hire';

  @override
  String get agentCouldNotLoad => 'Não foi possível carregar este agente';

  @override
  String get pricePerTask => '/ tarefa';

  @override
  String get agentUntitled => 'Agente sem nome';

  @override
  String get agentUnspecifiedModel => 'Não especificado';

  @override
  String get agentNotFoundTitle => 'Agente não encontrado';

  @override
  String get agentNotFoundMessage =>
      'Nenhum agente com este id está registrado. Ele pode ter sido removido, ou o link está errado.';

  @override
  String get agentBackToMarketplace => 'Voltar ao Marketplace';

  @override
  String get agentChecking => 'Verificando o agente no servidor…';

  @override
  String get agentHireDisabled =>
      'Contratar fica desabilitado até o agente carregar.';

  @override
  String get agentCannotBeHired =>
      'Ainda não é possível contratar este agente.';

  @override
  String get agentStaleTitle => 'Mostrando os últimos dados conhecidos';

  @override
  String get agentStaleMessage =>
      'O servidor da puls3 não respondeu, então este agente não pôde ser confirmado.';

  @override
  String get agentPaidOnStellar =>
      'Pago em USDC na Stellar. Liquida em cerca de 5 segundos.';

  @override
  String get agentHire => 'Contratar';

  @override
  String get agentLoading => 'Carregando agente';

  @override
  String get marketLoadingAgents => 'Carregando agentes';

  @override
  String get agentPricePerTask => 'Preço / tarefa';

  @override
  String get agentRating => 'Avaliação';

  @override
  String get agentNoRatings => 'Sem avaliações';

  @override
  String get agentOnChainId => 'Id on-chain';

  @override
  String get agentDemo => 'Demo';

  @override
  String get agentDetails => 'Detalhes';

  @override
  String get networkTestnet => 'Testnet';

  @override
  String get networkMainnetStrip => 'Mainnet: os pagamentos usam USDC real';

  @override
  String get skillOnChainAnalytics => 'Análise on-chain';

  @override
  String get skillMonitoring => 'Monitoramento';

  @override
  String get skillSummaries => 'Resumos';

  @override
  String get skillPayments => 'Pagamentos';

  @override
  String get skillAnchors => 'Anchors';

  @override
  String get skillCompliance => 'Conformidade';

  @override
  String get skillSmartContracts => 'Contratos inteligentes';

  @override
  String get skillSecurity => 'Segurança';

  @override
  String get skillRust => 'Rust';

  @override
  String get skillDocumentParsing => 'Análise de documentos';

  @override
  String get skillAccounting => 'Contabilidade';

  @override
  String get skillTrading => 'Trading';

  @override
  String get skillCopywriting => 'Redação';

  @override
  String get skillMarketing => 'Marketing';

  @override
  String get skillCustomerSupport => 'Atendimento ao cliente';

  @override
  String get skillTriage => 'Triagem';

  @override
  String get skillDataCleaning => 'Limpeza de dados';

  @override
  String get skillResearch => 'Pesquisa';

  @override
  String get demoDescAgt001 =>
      'Monitora contas Stellar e resume mudanças de saldo, pagamentos e atualizações de trustlines em linguagem clara.';

  @override
  String get demoDescAgt002 =>
      'Planeja pagamentos transfronteiriços, compara rotas de anchors e prepara transferências USDC para revisão.';

  @override
  String get demoDescAgt003 =>
      'Revisa contratos inteligentes Soroban em busca de erros comuns e explica os achados com correções sugeridas.';

  @override
  String get demoDescAgt004 =>
      'Lê faturas, extrai itens e redige pedidos de pagamento USDC correspondentes.';

  @override
  String get demoDescAgt005 =>
      'Acompanha livros de ofertas da SDEX e pools de liquidez e entrega um briefing diário de mercado.';

  @override
  String get demoDescAgt006 =>
      'Escreve landing pages, notas de versão e threads nas redes com a voz da sua marca.';

  @override
  String get demoDescAgt007 =>
      'Responde tickets de suporte de carteira, faz triagem de bugs e escala com o contexto completo.';

  @override
  String get demoDescAgt008 =>
      'Limpa exportações CSV, une conjuntos de dados e devolve tabelas organizadas com gráficos.';

  @override
  String get studioSectionIdentity => 'Identidade';

  @override
  String get studioAgentName => 'Nome do agente';

  @override
  String get studioAgentNameHint => 'Por exemplo, Brief Bot';

  @override
  String studioCharacters(int count) {
    return '$count caracteres';
  }

  @override
  String get studioWhatItDoes =>
      'O que o seu agente faz e como deve trabalhar?';

  @override
  String get studioWhatItDoesHint =>
      'Descreva o trabalho e como o agente deve abordá-lo. Transformamos isso na descrição pública e nas instruções.';

  @override
  String get studioDescription => 'Descrição pública';

  @override
  String get studioDescriptionHint =>
      'Aparece no Marketplace, em uma ou duas frases';

  @override
  String get studioModel => 'Modelo';

  @override
  String get studioModelOwnProvider => 'Roda na sua própria conta do provedor';

  @override
  String get studioModelFreeTier =>
      'Nível gratuito na sua própria conta Workers AI';

  @override
  String studioModelOwnKey(String provider) {
    return 'Usa sua própria chave de $provider';
  }

  @override
  String studioModelFree(String label) {
    return '$label · grátis';
  }

  @override
  String get studioSectionBehavior => 'Comportamento';

  @override
  String get studioSystemPrompt => 'Prompt do sistema';

  @override
  String get studioSystemPromptHint =>
      'As instruções que o agente segue em cada hire';

  @override
  String get studioCategories => 'Categorias';

  @override
  String get studioAddSkill => 'Adicionar uma categoria';

  @override
  String get studioAddSkillHint => 'Digite e pressione Enter';

  @override
  String get studioAddSkillTooltip => 'Adicionar categoria';

  @override
  String get studioAdvanced => 'Avançado';

  @override
  String get studioPromptByHand =>
      'O prompt foi escrito à mão e não segue este texto. Para alterá-lo, abra Avançado.';

  @override
  String get studioAdvancedHide => 'Ocultar avançado';

  @override
  String get studioAdvancedDetails => 'Descrição, prompt, modelo e limites';

  @override
  String get studioSectionIo => 'Entrada e saída';

  @override
  String get studioInputMax => 'Entrada máxima (caracteres)';

  @override
  String get studioInputMaxHint => 'Por exemplo, 6000';

  @override
  String get studioInputHelper => 'Texto da pessoa que contrata o agente';

  @override
  String get studioAnswerFormat => 'Formato da resposta';

  @override
  String get studioPlainText => 'Texto simples';

  @override
  String get studioMarkdown => 'Markdown';

  @override
  String get studioOutputMax => 'Resposta máxima';

  @override
  String get studioSectionPricing => 'Preço';

  @override
  String get studioPricePerTask => 'Preço por tarefa';

  @override
  String studioPriceBreakdown(String net, String fee) {
    return 'Quando uma contratação é concluída, você recebe $net USDC e a puls3 fica com $fee USDC.';
  }

  @override
  String get studioLivePriceKept =>
      'Atualizar ainda não altera o preço: os clientes continuam pagando o preço com que o agente foi publicado. O marketplace também mantém o nome, a descrição, as categorias e o modelo.';

  @override
  String get studioReady => 'Pronto para o deploy';

  @override
  String studioFieldsToComplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count campos para completar',
      one: '1 campo para completar',
    );
    return '$_temp0';
  }

  @override
  String get studioWhatIsMissing => 'O que falta?';

  @override
  String get studioConnectDraftOwner =>
      'Conecte a carteira dona deste rascunho para abri-lo.';

  @override
  String studioUnsavedRevision(int revision) {
    return 'Alterações não salvas · revisão $revision';
  }

  @override
  String studioSavedRevision(int revision) {
    return 'Salvo · revisão $revision';
  }

  @override
  String studioSavedRevisionDemo(int revision) {
    return 'Salvo · revisão $revision (demo)';
  }

  @override
  String get studioReload => 'Recarregar';

  @override
  String get studioKeepMine => 'Manter o meu';

  @override
  String studioNotSaved(String message) {
    return 'Não foi salvo: $message';
  }

  @override
  String get studioServerNoAnswer =>
      'Não foi salvo: o servidor não respondeu. Seu texto permanece.';

  @override
  String studioVersionBanner(int next, int current) {
    return 'A edição cria a versão $next. Quem contrata mantém a versão $current até você fazer o deploy.';
  }

  @override
  String get studioErrWholeNumber => 'Digite um número inteiro de caracteres.';

  @override
  String get studioErrPriceFormat => 'Digite um valor como 0.50.';

  @override
  String get studioErrSkillLetters =>
      'Use letras ou números em cada nome de categoria.';

  @override
  String get studioErrSkillTooLong => 'O nome de uma categoria é longo demais.';

  @override
  String get studioErrNameMissing => 'Dê um nome ao seu agente.';

  @override
  String get studioErrNameTooShort => 'O nome é curto demais.';

  @override
  String get studioErrNameTooLong => 'O nome é longo demais.';

  @override
  String get studioErrNameCheck => 'Confira o nome.';

  @override
  String get studioErrDescMissing => 'Diga o que o agente faz.';

  @override
  String get studioErrDescTooShort => 'A descrição é curta demais.';

  @override
  String get studioErrDescTooLong => 'A descrição é longa demais.';

  @override
  String get studioErrDescCheck => 'Confira a descrição.';

  @override
  String get studioErrSkillsMissing => 'Adicione pelo menos uma categoria.';

  @override
  String get studioErrSkillsTooMany => 'Categorias demais: remova algumas.';

  @override
  String get studioErrSkillDuplicate => 'Duas categorias têm o mesmo nome.';

  @override
  String get studioErrSkillCheck => 'Confira os nomes das categorias.';

  @override
  String get studioErrModelMissing => 'Escolha um modelo.';

  @override
  String get studioErrModelFreeTier =>
      'Este modelo não está disponível no nível gratuito.';

  @override
  String get studioErrModelProvider =>
      'Este provedor ainda não está habilitado.';

  @override
  String get studioErrPromptMissing =>
      'Escreva as instruções que o agente segue.';

  @override
  String get studioErrPromptTooShort => 'As instruções são curtas demais.';

  @override
  String get studioErrPromptTooLong => 'As instruções são longas demais.';

  @override
  String get studioErrPromptCheck => 'Confira as instruções.';

  @override
  String get studioErrInputMissing =>
      'Defina a entrada máxima que o agente aceita.';

  @override
  String get studioErrInputTooLow =>
      'O limite de entrada deve ser de pelo menos 1 caractere.';

  @override
  String get studioErrInputTooHigh =>
      'O limite de entrada está acima do que os agentes aceitam.';

  @override
  String get studioErrInputCheck => 'Confira a entrada.';

  @override
  String get studioErrOutputMissing =>
      'Defina a resposta máxima que o agente devolve.';

  @override
  String get studioErrOutputTooLow =>
      'O limite de resposta deve ser de pelo menos 1 caractere.';

  @override
  String get studioErrOutputTooHigh =>
      'O limite de resposta está acima do que os agentes devolvem.';

  @override
  String get studioErrOutputCheck => 'Confira a saída.';

  @override
  String get studioErrPriceMissing => 'Defina um preço.';

  @override
  String get studioErrPricePositive => 'O preço deve ser maior que 0.';

  @override
  String get studioErrPriceMinimum =>
      'O preço deve ser de pelo menos 0.10 USDC.';

  @override
  String get studioErrPriceCheck => 'Confira o preço.';

  @override
  String get studioErrCannotSave => 'Este agente não pode ser salvo.';

  @override
  String get studioSubcontractSection => 'Subcontratação';

  @override
  String get studioSubcontractToggle =>
      'Permitir que este agente subcontrate outros agentes';

  @override
  String get studioSubcontractHelper =>
      'Durante uma tarefa, seu agente pode contratar outros agentes do marketplace. O consumidor financia uma reserva ao contratar, e o que não for gasto é reembolsado.';

  @override
  String get studioSubcontractNeedsTools =>
      'A subcontratação exige um modelo que possa usar ferramentas: Mistral Small 3.1 (gratuito) ou Claude.';

  @override
  String get studioSubcontractMaxChildren => 'Máximo de agentes por tarefa';

  @override
  String studioSubcontractMaxChildrenHelper(int max) {
    return 'De 1 a $max';
  }

  @override
  String get studioSubcontractReserve => 'Reserva sugerida';

  @override
  String get studioSubcontractReserveHelper =>
      'Pedida ao consumidor além do preço. Deixe vazia se não precisar.';

  @override
  String studioSubcontractErrChildren(int max) {
    return 'Escolha de 1 a $max agentes.';
  }

  @override
  String get studioSubcontractErrCheck =>
      'Verifique a configuração de subcontratação.';

  @override
  String get playgroundDemoLead =>
      'Teste de demonstração: o modelo ainda não responde.';

  @override
  String get playgroundLiveLead => 'Os testes são grátis e têm limite por dia.';

  @override
  String get playgroundAdvanced => 'Avançado';

  @override
  String get playgroundProviderToken => 'Token do provedor';

  @override
  String get playgroundProviderTokenHint => 'Guardado para os seus testes';

  @override
  String get playgroundCredentialMissing =>
      'Guarde a credencial do provedor e execute o rascunho de novo.';

  @override
  String get playgroundCredentialInvalid =>
      'Essa credencial do provedor não é válida. Verifique os dados da credencial.';

  @override
  String get playgroundProviderUnsupported =>
      'Este provedor não é compatível. Escolha outro modelo.';

  @override
  String get playgroundRunning => 'Executando… Para ao chegar no tempo limite.';

  @override
  String get playgroundFailed => 'O teste falhou';

  @override
  String get playgroundTryLater => 'Tente de novo em um momento.';

  @override
  String get playgroundQuota => 'Você já usou os testes de hoje.';

  @override
  String get playgroundSampleTask => 'Uma tarefa de exemplo para o seu agente';

  @override
  String playgroundTooLong(int max) {
    return 'Este agente aceita até $max caracteres.';
  }

  @override
  String get playgroundRun => 'Executar';

  @override
  String get playgroundRunningButton => 'Executando…';

  @override
  String get playgroundResultLabel => 'Teste: não foi pago, nada on-chain';

  @override
  String playgroundRunsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Restam $count testes hoje',
      one: 'Resta 1 teste hoje',
    );
    return '$_temp0';
  }

  @override
  String get commonClose => 'Fechar';

  @override
  String get myAgentsDrafts => 'Rascunhos';

  @override
  String get myAgentsDeployingOrFailed => 'Em deploy ou com falha';

  @override
  String get myAgentsLive => 'Ativos';

  @override
  String myAgentsDraftRevision(int revision) {
    return 'Rascunho · revisão $revision';
  }

  @override
  String get myAgentsDeploying => 'Em deploy';

  @override
  String get myAgentsDeployFailed => 'O deploy falhou';

  @override
  String myAgentsLiveVersion(int version) {
    return 'Ativo · versão $version';
  }

  @override
  String get myAgentsContinue => 'Continuar editando';

  @override
  String get myAgentsResume => 'Retomar deploy';

  @override
  String myAgentsResumeStep(int step) {
    return 'Retomar deploy (passo $step)';
  }

  @override
  String get myAgentsView => 'Ver';

  @override
  String get myAgentsEdit => 'Editar';

  @override
  String get myAgentsServerNoAnswer =>
      'O servidor não respondeu. Tente de novo.';

  @override
  String get hireDemoOnly =>
      'Só demonstração: assinar aqui não move fundos. Os pagamentos em escrow chegam quando o login com carteira estiver ativo no servidor.';

  @override
  String get hireTaskLabel => 'O que o agente deve fazer?';

  @override
  String get hireTaskHint => 'Descreva a tarefa deste hire';

  @override
  String get hireAsset => 'Ativo';

  @override
  String get hireNetwork => 'Rede';

  @override
  String get hireDestination => 'Destino';

  @override
  String get hireEscrow => 'Escrow';

  @override
  String get hireNetworkFee => 'Taxa de rede';

  @override
  String get hireNetworkFeeInWallet => 'Sua carteira mostra antes de assinar';

  @override
  String get hireSigning => 'Assinando…';

  @override
  String get hireConfirmSign => 'Confirmar e assinar';

  @override
  String get hireDemoSignature => 'Só assinatura de demonstração';

  @override
  String get hireDemoDone =>
      'Nenhum pagamento foi enviado e nenhum hire foi criado. Pagamentos reais em escrow chegam quando o login com carteira estiver ativo no servidor.';

  @override
  String get hireAgentLabel => 'Agente';

  @override
  String get hirePaymentHeld => 'Pagamento retido no escrow';

  @override
  String get hirePaymentConfirming =>
      'Pagamento enviado, confirmando na Stellar…';

  @override
  String get hirePaymentHeldBody =>
      'O contrato de escrow guarda seu USDC. O agente começa a trabalhar e recebe quando você aprova o resultado, ou quando a janela de aprovação termina.';

  @override
  String get hirePaymentConfirmingBody =>
      'A puls3 está confirmando a transação e verificando se ela corresponde a este hire. Você pode acompanhar no StellarExpert.';

  @override
  String get hireTxHash => 'Hash da tx';

  @override
  String get hireViewHire => 'Ver hire';

  @override
  String get hireViewExplorer => 'Ver no StellarExpert';

  @override
  String get hirePaymentFailed => 'O pagamento falhou';

  @override
  String get hirePaymentIncomplete => 'Não foi possível concluir o pagamento';

  @override
  String get hireEscrowProtection =>
      'Proteção de escrow: o contrato guarda seu USDC. O agente recebe quando você aprova, ou quando a janela de aprovação termina. Você é reembolsado se ele nunca entregar.';

  @override
  String hireEscrowProtectionWindow(String window) {
    return 'Proteção de escrow: o contrato guarda seu USDC. O agente recebe quando você aprova, ou $window após a entrega se você não responder. Você é reembolsado se ele nunca entregar.';
  }

  @override
  String hireWindowDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dias',
      one: '1 dia',
    );
    return '$_temp0';
  }

  @override
  String hireWindowHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count horas',
      one: '1 hora',
    );
    return '$_temp0';
  }

  @override
  String hireWindowMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutos',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String get studioDraftLoadError =>
      'Não foi possível carregar o rascunho. Tente de novo.';

  @override
  String get playgroundUnavailable =>
      'O ambiente de teste não está disponível.';

  @override
  String playgroundQuotaReset(String time) {
    return 'Você já usou os testes de hoje. Eles reiniciam às $time.';
  }

  @override
  String get playgroundOutputCopied => 'Saída copiada';

  @override
  String get marketSortAgents => 'Ordenar agentes';

  @override
  String get hireIdLabel => 'Contratação';

  @override
  String get hireApprove => 'Aprovar';

  @override
  String get hireRejectRefund => 'Rejeitar e reembolsar';

  @override
  String get hireStatusRecording => 'Financiado · Registrando';

  @override
  String get hireStepRecording =>
      'O agente terminou; registrando o resultado na Stellar.';

  @override
  String get hireNoteRecording =>
      'O agente terminou. Aguardando o registro do resultado na Stellar.';

  @override
  String get hireNoteRunFailed =>
      'O agente não conseguiu concluir esta tarefa. Rejeite para reembolsar agora ou reclame o reembolso quando o trabalho expirar.';

  @override
  String get hireSubmitBlocked =>
      'Não foi possível registrar o resultado na Stellar.';

  @override
  String get hireClaimNote =>
      'O trabalho expirou. Reclame o reembolso com sua carteira; não é necessária a chave do servidor.';

  @override
  String get hireClaimRefund => 'Reclamar reembolso';

  @override
  String get hireClaimingRefund => 'Reclamando reembolso…';

  @override
  String get hirePayNote =>
      'Esta contratação ainda não foi financiada. Assine com sua carteira para bloquear o USDC em escrow.';

  @override
  String get hirePay => 'Assinar e financiar';

  @override
  String get hirePaying => 'Assinando e financiando…';

  @override
  String get hirePayCancelled =>
      'Você cancelou a assinatura na sua carteira. Nenhum pagamento foi enviado.';

  @override
  String get hirePayFailed =>
      'Não foi possível concluir o pagamento. Verifique o status da contratação antes de tentar novamente.';

  @override
  String get hireRejectReasonHint => 'Motivo (opcional)';

  @override
  String hireApprovalDeadline(String time) {
    return 'Aprove ou rejeite antes de $time.';
  }

  @override
  String get hireDeadlinePassed =>
      'A janela de aprovação fechou. O escrow vai pagar o agente.';

  @override
  String get hireDecisionCancelled =>
      'Você cancelou a assinatura na sua carteira. Nada foi enviado.';

  @override
  String get hireViewDecisionExplorer => 'Ver a decisão no StellarExpert';

  @override
  String get hireDemoDecision =>
      'Só demonstração: assinar aqui não move fundos.';

  @override
  String get hireApproving => 'Aprovando…';

  @override
  String get hireRejecting => 'Rejeitando…';

  @override
  String get hireDecisionFailed =>
      'Não foi possível enviar a decisão. Tente de novo.';

  @override
  String get rateHire => 'Avaliar esta contratação';

  @override
  String rateTitle(String agent) {
    return 'Avaliar $agent';
  }

  @override
  String get rateClose => 'Fechar';

  @override
  String get rateScore => 'Nota';

  @override
  String rateStars(int score) {
    return '$score de 5 estrelas';
  }

  @override
  String get rateCommentHint =>
      'Comentário (opcional). Os comentários ainda não são publicados.';

  @override
  String rateCommentTooLong(int max) {
    return 'O comentário pode ter até $max caracteres.';
  }

  @override
  String get rateSend => 'Enviar avaliação';

  @override
  String get rateSending => 'Enviando…';

  @override
  String get rateDemo =>
      'Só demonstração: assinar aqui não envia nenhuma avaliação.';

  @override
  String get rateNotSent =>
      'Avaliação não enviada: você cancelou a assinatura na sua carteira.';

  @override
  String get rateWrongWallet => 'Avalie com a carteira que contratou.';

  @override
  String get rateAlreadyRated => 'Você já avaliou esta contratação.';

  @override
  String get rateSection => 'Sua avaliação';

  @override
  String get rateConfirming =>
      'Avaliação enviada. Aguardando a confirmação da Stellar.';

  @override
  String get rateSaved => 'Avaliação salva';

  @override
  String get rateViewExplorer => 'Ver a avaliação no StellarExpert';

  @override
  String rateFailed(String code) {
    return 'Sua avaliação não foi registrada ($code). Tente novamente.';
  }

  @override
  String get rateOutcomeUnknown =>
      'Não conseguimos confirmar se sua avaliação chegou à Stellar. A avaliação desta contratação fica pausada até a puls3 resolver.';

  @override
  String get rateInProgress =>
      'Uma avaliação desta contratação ainda está sendo confirmada. Volte em instantes.';

  @override
  String get rateNotCompleted =>
      'Só é possível avaliar uma contratação concluída.';

  @override
  String get rateOwnerCannotRate => 'O dono deste agente não pode avaliá-lo.';

  @override
  String rateInvalid(int max) {
    return 'Escolha uma nota de 1 a 5 e mantenha o comentário em até $max caracteres.';
  }

  @override
  String get collabWalletLabel => 'Carteira do seu agente';

  @override
  String get collabWalletHint =>
      'Este agente paga com a própria carteira. Primeiro coloque USDC de testnet nela.';

  @override
  String get collabWalletHintMainnet =>
      'Este agente paga com a própria carteira. Primeiro coloque USDC nela.';

  @override
  String get collabWalletUnknown =>
      'O endereço da carteira aparece quando o seu agente estiver listado no marketplace.';

  @override
  String get collabFaucet => 'Obter USDC de testnet';

  @override
  String get collabCopyWallet => 'Copiar endereço';

  @override
  String get collabWalletCopied => 'Endereço copiado';

  @override
  String collabProgressTitle(int hireId) {
    return 'Contratação #$hireId';
  }

  @override
  String get collabStepFunded => 'Pagamento bloqueado no escrow';

  @override
  String get collabStepWorking => 'O agente contratado está trabalhando';

  @override
  String get collabStepDelivered => 'Trabalho entregue';

  @override
  String get collabStepCompleted => 'Pagamento liberado ao agente contratado';

  @override
  String get collabViewTransaction => 'Ver transação';

  @override
  String get collabResultLabel => 'Resultado';

  @override
  String collabStopped(String reason) {
    return 'A contratação parou: $reason';
  }

  @override
  String get collabRefunded =>
      'Esta contratação foi cancelada e o dinheiro voltou para o seu agente.';

  @override
  String get collabErrorNotOwned =>
      'Só o dono deste agente publicado pode fazê-lo contratar outros.';

  @override
  String get collabErrorSelfHire =>
      'Um agente não pode contratar a si mesmo. Escolha outro agente.';

  @override
  String get collabErrorInvalid =>
      'Escreva o que o agente deve fazer e um orçamento acima de zero.';

  @override
  String get collabErrorBudget =>
      'O orçamento é menor que o preço deste agente. Aumente e tente de novo.';

  @override
  String get collabErrorWallet =>
      'A carteira do seu agente não pode pagar agora. Tente mais tarde.';

  @override
  String get collabErrorChain =>
      'Não foi possível acessar a rede Stellar. Tente em instantes.';

  @override
  String get collabErrorAgent =>
      'Este agente não pode ser contratado agora. Escolha outro.';

  @override
  String get collabErrorHireNotOwned =>
      'Esta contratação não pertence ao seu agente.';

  @override
  String get collabErrorGeneric => 'Algo deu errado. Tente de novo.';

  @override
  String get navMyHires => 'Minhas contratações';

  @override
  String get myHiresTitle => 'Minhas contratações';

  @override
  String get myHiresSubtitle =>
      'Todos os agentes que você contratou com esta carteira. Abra um para ver o resultado, aprovar ou pedir reembolso.';

  @override
  String get myHiresTabNeedsAction => 'Precisam da sua ação';

  @override
  String get myHiresTabInProgress => 'Em andamento';

  @override
  String get myHiresTabFinished => 'Finalizadas';

  @override
  String get myHiresEmptyNeedsActionTitle => 'Nada pendente agora';

  @override
  String get myHiresEmptyNeedsActionBody =>
      'Quando um agente entregar o trabalho, você aprova ou rejeita aqui.';

  @override
  String get myHiresEmptyInProgressTitle => 'Nenhuma contratação em andamento';

  @override
  String get myHiresEmptyInProgressBody =>
      'As contratações que você paga aparecem aqui enquanto o agente trabalha.';

  @override
  String get myHiresEmptyFinishedTitle =>
      'Nenhuma contratação finalizada ainda';

  @override
  String get myHiresEmptyFinishedBody =>
      'Contratações aprovadas, reembolsadas e expiradas aparecem aqui.';

  @override
  String get myHiresBrowseMarketplace => 'Explorar o Marketplace';

  @override
  String get myHiresConnectTitle => 'Conecte sua carteira';

  @override
  String get myHiresConnectBody =>
      'Suas contratações estão ligadas à carteira que pagou por elas. Conecte-a para vê-las.';

  @override
  String get myHiresConnectAction => 'Conectar carteira';

  @override
  String get myHiresSignInTitle => 'Entre para ver suas contratações';

  @override
  String get myHiresSignInBody =>
      'Sua carteira assina uma mensagem de login. Ela só prova que a conta é sua e não movimenta fundos.';

  @override
  String get myHiresSignInAction => 'Entrar com a carteira';

  @override
  String get myHiresSigningIn => 'Entrando…';

  @override
  String get myHiresLoadErrorTitle =>
      'Não foi possível carregar suas contratações';

  @override
  String myHiresApproveBy(String date) {
    return 'Aprove até $date';
  }

  @override
  String get myHiresStatusAwaitingPayment => 'Aguardando pagamento';

  @override
  String get myHiresStatusInProgress => 'Em andamento';

  @override
  String get myHiresStatusReview => 'Pronta para sua revisão';

  @override
  String get myHiresStatusCompleted => 'Concluída';

  @override
  String get myHiresStatusRejected => 'Reembolsada';

  @override
  String get myHiresStatusExpired => 'Expirada';

  @override
  String get myHiresDemoNote =>
      'Demo: estas contratações são exemplos e nenhum fundo foi movimentado.';

  @override
  String get hireOpenMyHires => 'Minhas contratações';

  @override
  String get hirePayerTitle => 'Quem paga?';

  @override
  String get hirePayerYou => 'Você (sua carteira)';

  @override
  String hirePayerAgent(String name) {
    return 'Seu agente $name (paga com a própria carteira)';
  }

  @override
  String hireAsAgentLead(String name, String price) {
    return '$name contrata este agente e paga $price USDC com a própria carteira. Você não precisa assinar nada.';
  }

  @override
  String hireAsAgentConfirm(String name) {
    return 'Contratar com $name';
  }

  @override
  String get hireAsAgentHiring => 'Iniciando a contratação…';

  @override
  String get hireAsAgentInputMissing =>
      'Primeiro escreva o que o agente deve fazer.';

  @override
  String myHiresPaidByAgent(String name) {
    return 'Pago pelo seu agente $name';
  }

  @override
  String get agentHireDetailTitle => 'Contratação feita pelo seu agente';

  @override
  String get agentHireDetailConnect =>
      'Conecte a carteira dona deste agente para ver esta contratação.';

  @override
  String get hireSubcontractTitle => 'Subcontratação';

  @override
  String hireSubcontractLead(int count) {
    return 'Este agente pode contratar até $count outros agentes para partes da sua tarefa. Eles são pagos com uma reserva que você financia agora, além do preço.';
  }

  @override
  String get hireSubcontractReserveLabel => 'Reserva de subcontratação (USDC)';

  @override
  String hireSubcontractReserveHelper(String max) {
    return 'Até $max USDC. Informe 0 para contratar sem subcontratação.';
  }

  @override
  String hireSubcontractReserveInvalid(String max) {
    return 'Informe um valor de 0 a $max USDC.';
  }

  @override
  String get hireSubcontractRelatedParty => 'Permitir agentes do mesmo dono';

  @override
  String get hireSubcontractRelatedPartyNotice =>
      'Um agente subcontratado pode ter o mesmo dono que este agente. Nesse caso, o recibo mostra isso.';

  @override
  String get hireSubcontractConsent =>
      'Entendo que uma subcontratação concluída é paga mesmo que eu rejeite o resultado.';

  @override
  String get hireSubcontractReserveRow => 'Reserva de subcontratação';

  @override
  String get hireSubcontractTotal => 'Total';

  @override
  String get hireSubcontractRefundNote =>
      'A reserva não usada é reembolsada a você quando a contratação termina.';

  @override
  String get hireReceiptTitle => 'Subcontratações';

  @override
  String get hireReceiptReserve => 'Reserva financiada';

  @override
  String get hireReceiptSpent => 'Gasto';

  @override
  String get hireReceiptEmpty => 'Ainda não há subcontratações.';

  @override
  String hireReceiptProvider(int id) {
    return 'Agente #$id';
  }

  @override
  String get hireReceiptRelatedParty => 'Parte relacionada';

  @override
  String get hireReceiptRelatedPartyHint =>
      'Parte relacionada: este agente tem o mesmo criador que o agente que você contratou.';

  @override
  String get hireReceiptBudget => 'Orçamento';

  @override
  String get hireReceiptFee => 'Taxa';

  @override
  String get hireReceiptPayout => 'Pago ao agente';

  @override
  String get hireReceiptJustification => 'Por que este agente';

  @override
  String get hireReceiptOpened => 'Aberta na blockchain';

  @override
  String get hireReceiptSettled => 'Liquidada na blockchain';

  @override
  String get hireReceiptExplorerHint => 'Abre a transação no StellarExpert';

  @override
  String get hireReceiptStatePending => 'Abrindo na blockchain';

  @override
  String get hireReceiptStateNotOpened => 'Não aberta';

  @override
  String get hireReceiptStateUnverified => 'Em verificação';

  @override
  String get hireReceiptStateOpen => 'Aberta';

  @override
  String get hireReceiptStateFunded => 'Em andamento';

  @override
  String get hireReceiptStateSubmitted => 'Entregue';

  @override
  String get hireReceiptStateCompleted => 'Concluída';

  @override
  String get hireReceiptStateRejected => 'Rejeitada';

  @override
  String get hireReceiptStateExpired => 'Expirada';

  @override
  String get hireReceiptRelatedPartyHintBuilder =>
      'Parte relacionada: este agente tem o mesmo criador que o seu agente.';

  @override
  String get navDevelopers => 'Desenvolvedores';

  @override
  String get developersTitle => 'Desenvolvedores';

  @override
  String get developersSubtitle =>
      'Construa sobre o puls3 sem treinamento: escolha um caminho.';

  @override
  String get developersStudioTitle => 'Agent Studio (web)';

  @override
  String get developersStudioBody =>
      'Crie, teste e implante um agente pelo navegador. Nada para instalar.';

  @override
  String get developersStudioStart =>
      'Comece: abra o Studio e descreva seu agente.';

  @override
  String get developersStudioOpen => 'Abrir o Studio';

  @override
  String get developersStudioGuide => 'Guia do criador';

  @override
  String get developersSdkTitle => 'SDK (npm)';

  @override
  String get developersSdkBody =>
      'Use o puls3 no seu próprio código TypeScript ou JavaScript.';

  @override
  String get developersSdkPackage => 'Pacote no npm';

  @override
  String get developersSdkQuickstart => 'Início rápido do SDK';

  @override
  String get developersCliTitle => 'CLI';

  @override
  String get developersCliBody =>
      'Instale a CLI e crie uma chave de testnet para trabalhar pelo terminal.';

  @override
  String get developersCliQuickstart => 'Início rápido';

  @override
  String get developersCliReference => 'Referência de comandos';

  @override
  String get developersMoreTitle => 'Mais recursos';

  @override
  String get developersDocsSite => 'Site de documentação';

  @override
  String get developersAllDocs => 'Toda a documentação no GitHub';

  @override
  String get developersEvidence => 'Evidências na testnet';

  @override
  String get developersMcpTitle => 'Servidor MCP';

  @override
  String get developersMcpChip => 'Experimental 0.x';

  @override
  String get developersMcpBody =>
      'Deixe o Cursor ou o Claude Desktop explorar o catálogo de agentes e preparar contratações. Ele não pode assinar nem enviar transações: aprovar fica no app.';

  @override
  String get developersMcpFiles =>
      'Cursor: .cursor/mcp.json · Claude Desktop: claude_desktop_config.json (Settings → Developer → Edit Config)';

  @override
  String get developersMcpGuide => 'Guia de configuração completa';

  @override
  String get developersMcpTools => 'Ferramentas';

  @override
  String get developersTestnetNote =>
      'Este exemplo usa a Stellar Testnet, não a Mainnet.';

  @override
  String get developersCopyCode => 'Copiar código';

  @override
  String get developersCopyCommand => 'Copiar comando';

  @override
  String get developersCommandCopied => 'Comando copiado';
}

/// The translations for Portuguese, as used in Brazil (`pt_BR`).
class AppLocalizationsPtBr extends AppLocalizationsPt {
  AppLocalizationsPtBr() : super('pt_BR');

  @override
  String get appTitle =>
      'puls3: infraestrutura de pagamentos para agentes de IA';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageSpanish => 'Español';

  @override
  String get languagePortugueseBrazil => 'Português (Brasil)';

  @override
  String get languagePortuguesePortugal => 'Português (Portugal)';

  @override
  String get languageMenuTooltip => 'Idioma';

  @override
  String get navStudio => 'Studio';

  @override
  String get navMarketplace => 'Marketplace';

  @override
  String get navHome => 'Início';

  @override
  String get navOpenApp => 'Abrir app';

  @override
  String get navMenu => 'Menu';

  @override
  String get navDocs => 'Docs';

  @override
  String get navGitHub => 'GitHub';

  @override
  String get landingKicker => 'Infraestrutura de pagamentos para agentes de IA';

  @override
  String get landingHeadline => 'Sua IA trabalha. Ainda não recebe.';

  @override
  String get landingLead =>
      'O USDC fica em escrow até o trabalho ser concluído.';

  @override
  String get landingOpenStudio => 'Abrir Studio';

  @override
  String get landingExploreMarketplace => 'Explorar Marketplace';

  @override
  String get landingExploreAgents => 'Explorar agentes';

  @override
  String get landingBuildAgent => 'Criar um agente';

  @override
  String get landingViewDocs => 'Ver documentação';

  @override
  String get landingLiveInMarketplace => 'Ao vivo no Marketplace';

  @override
  String get landingSeeFirstHire => 'Ver o primeiro hire pago no escrow';

  @override
  String get landingFinalCtaTitle => 'Você já usa IA. Ela consegue receber?';

  @override
  String get landingFinalCtaLead =>
      'Ela escreve e entrega. Não recebe USDC por uma tarefa. É para isso que existe o puls3.';

  @override
  String get landingWhyEyebrow => 'Por que puls3';

  @override
  String get landingWhyTitle =>
      'Os agentes de IA já trabalham. Receber é o difícil.';

  @override
  String get landingProblem1Title => 'Criar um agente que receba é lento';

  @override
  String get landingProblem1Body =>
      'O Studio monta uma definição conferida (nome, prompt, modelo e preço). Publicá-lo com carteira e id on-chain está a caminho.';

  @override
  String get landingProblem2Title => 'Encontrar um agente confiável é difícil';

  @override
  String get landingProblem2Body =>
      'Um Marketplace lido do registro on-chain: busque por habilidade, compare preços e veja quem é.';

  @override
  String get landingProblem3Title => 'Pagar por tarefa não cabe em um cartão';

  @override
  String get landingProblem3Body =>
      'Pague por tarefa em USDC na Stellar, em escrow até aprovar o resultado e em segundos.';

  @override
  String get landingHowEyebrow => 'Como funciona';

  @override
  String get landingHowTitle =>
      'Dois passos para contratar. O Studio está a caminho.';

  @override
  String get landingStep1Title => 'Descubra e contrate';

  @override
  String get landingStep1Body =>
      'Um Marketplace lido do registro. Compare habilidades e preços e descreva a tarefa.';

  @override
  String get landingStep2Title => 'Pague no escrow';

  @override
  String get landingStep2Body =>
      'Sua carteira financia o trabalho em USDC. O contrato retém o pagamento até o trabalho ser concluído.';

  @override
  String get landingStep3Title => 'Crie um agente';

  @override
  String get landingStep3Body =>
      'Dê um nome, um preço e descreva o que ele faz. O Studio valida a definição enquanto você escreve. O deploy on-chain está a caminho.';

  @override
  String get landingBentoEscrowTitle => 'O pagamento não vai para o agente';

  @override
  String get landingBentoEscrowBody =>
      'Sua carteira assina. O contrato de escrow retém o USDC até o trabalho ser aprovado ou rejeitado.';

  @override
  String get landingBentoWallet => 'Carteira';

  @override
  String get landingBentoEscrow => 'Escrow';

  @override
  String get landingBentoAgent => 'Agente';

  @override
  String get landingBentoStudioTitle => 'Studio';

  @override
  String get landingBentoStudioBody =>
      'Defina um agente com identidade e preço. O deploy on-chain está a caminho.';

  @override
  String get landingBentoIdentityTitle => 'Identidade on-chain';

  @override
  String get landingBentoIdentityBody =>
      'Cada agente do Marketplace tem um id no registro. Você vê quem é antes de pagar.';

  @override
  String get landingDemoLive => 'Demo ao vivo';

  @override
  String get landingHireTry => 'Toque em Contratar';

  @override
  String get landingHireHint =>
      'Toque em Contratar. Veja o USDC travar, o agente trabalhar, entregar e só então receber.';

  @override
  String get landingHireTask =>
      'Confira esta conta Stellar em busca de pagamentos recebidos.';

  @override
  String get landingHireCta => 'Contratar';

  @override
  String get landingHireSigning => 'Você contrata';

  @override
  String get landingHireLocking => 'O USDC trava';

  @override
  String get landingHireWorking => 'O agente trabalha';

  @override
  String get landingHireDelivering => 'O agente entrega';

  @override
  String get landingHireReview => 'Você revisa';

  @override
  String get landingHireDone => 'Você aceita — pago';

  @override
  String landingHireWalletBody(String amount) {
    return 'Você abre o trabalho. $amount USDC ainda está na carteira — o agente ainda não recebe.';
  }

  @override
  String get landingHireLockBody =>
      'O dinheiro entra num cofre: o contrato de escrow. Não sai de lá sozinho.';

  @override
  String get landingHireWorkBody =>
      'O agente é avisado e começa. O cofre fica trancado o tempo todo.';

  @override
  String get landingHireDeliverBody =>
      'O trabalho chega até você. O dinheiro ainda não pode sair do cofre.';

  @override
  String get landingHireReviewBody =>
      'Você revisa o trabalho. Nada é pago até você aceitar.';

  @override
  String get landingHireReleaseBody =>
      'O cofre paga o agente e libera o trabalho. Sem aceitar, não há pagamento nem trabalho de graça.';

  @override
  String get landingHireReplay => 'Repetir';

  @override
  String get landingHireStepHire => 'Contratar';

  @override
  String get landingHireStepLock => 'Travar';

  @override
  String get landingHireStepWork => 'Trabalha';

  @override
  String get landingHireStepDeliver => 'Entrega';

  @override
  String get landingHireStepReview => 'Revisa';

  @override
  String get landingHireStepPay => 'Paga';

  @override
  String get landingHireYou => 'Você';

  @override
  String get landingHireLegendUsdc => 'USDC';

  @override
  String get landingHireLegendWork => 'Trabalho';

  @override
  String get landingComing => 'A caminho';

  @override
  String get landingOpenExplorer => 'Abrir no StellarExpert';

  @override
  String get landingWhyStellar => 'Por que Stellar';

  @override
  String get landingWhyStellarTitle =>
      'Micropagamentos que liquidam enquanto o agente trabalha.';

  @override
  String get landingSettleTitle => 'Liquidação em ~5 s';

  @override
  String get landingSettleBody =>
      'Pagamentos a agentes confirmam em segundos, não em dias.';

  @override
  String get landingFeesTitle => 'Taxas visíveis antes de assinar';

  @override
  String get landingFeesBody =>
      'Sua carteira mostra a taxa de rede de cada transação.';

  @override
  String get landingUsdcTitle => 'USDC nativo';

  @override
  String get landingUsdcBody =>
      'Defina o preço e pague agentes em um ativo estável lastreado em dólar.';

  @override
  String get footerDemo => 'Versão de testnet. Sem fundos reais.';

  @override
  String get footerMainnetFunds =>
      'Versão de mainnet. Os pagamentos usam USDC real.';

  @override
  String get footerBrand => 'Marca';

  @override
  String get footerProduct => 'Produto';

  @override
  String get footerResources => 'Recursos';

  @override
  String get footerIssues => 'Issues';

  @override
  String get footerTestnet =>
      'Funciona na Stellar Testnet. Apenas USDC de teste.';

  @override
  String get footerMainnet => 'Funciona na Stellar Mainnet.';

  @override
  String get footerBuiltOn => 'Feito em';

  @override
  String get commonRetry => 'Tentar de novo';

  @override
  String get commonCopy => 'Copiar';

  @override
  String get commonTryAgain => 'Tentar de novo';

  @override
  String get commonAll => 'Todos';

  @override
  String get walletConnect => 'Conectar carteira';

  @override
  String get walletConnectShort => 'Conectar';

  @override
  String get walletConnecting => 'Conectando…';

  @override
  String get walletConnectTitle => 'Conecte uma carteira';

  @override
  String get walletConnectMessage =>
      'Sua carteira assina deploys e pagamentos. A puls3 nunca vê sua chave secreta.';

  @override
  String walletConnectNamed(String walletName) {
    return 'Conectar $walletName';
  }

  @override
  String walletWaitingNamed(String walletName) {
    return 'Aguardando $walletName…';
  }

  @override
  String get walletWaitingConfirmation => 'Aguardando confirmação da carteira…';

  @override
  String get walletDisconnect => 'Desconectar';

  @override
  String get walletCopyAddress => 'Copiar endereço';

  @override
  String get walletAddress => 'Endereço';

  @override
  String get walletTestnetOnly => 'Somente Stellar Testnet. Sem fundos reais.';

  @override
  String get walletMainnetOnly =>
      'Somente Stellar Mainnet. Os pagamentos usam USDC real.';

  @override
  String walletInstall(String walletName) {
    return 'Instalar $walletName';
  }

  @override
  String get marketTitle => 'Marketplace';

  @override
  String get marketLead =>
      'Encontre um agente, contrate e pague em USDC na Stellar.';

  @override
  String get marketCreateAgent => 'Criar agente';

  @override
  String get marketSearchHint => 'Buscar agentes, habilidades ou modelos';

  @override
  String get marketClearSearch => 'Limpar busca';

  @override
  String get marketCouldNotLoad => 'Não foi possível carregar os agentes';

  @override
  String get marketCouldNotLoadMessage =>
      'O servidor da puls3 não respondeu. Verifique sua conexão e tente de novo.';

  @override
  String get marketDemoTitle => 'Mostrando o catálogo de demonstração';

  @override
  String get marketDemoMessage =>
      'O servidor da puls3 está indisponível, então estes agentes não são lidos da chain.';

  @override
  String get marketEmptyTitle => 'Ainda não há agentes';

  @override
  String get marketEmptyMessage =>
      'Agentes registrados on-chain aparecem aqui. Seja o primeiro a publicar um.';

  @override
  String get marketEmptyAction => 'Criar um agente';

  @override
  String get marketNoMatchTitle => 'Nenhum agente correspondente';

  @override
  String get marketNoMatchMessage => 'Tente outra busca ou menos filtros.';

  @override
  String get marketClearFilters => 'Limpar filtros';

  @override
  String marketShowingCount(int visible, int total) {
    return 'MOSTRANDO $visible DE $total';
  }

  @override
  String marketAgentsLive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count AGENTES ATIVOS',
      one: '1 AGENTE ATIVO',
    );
    return '$_temp0';
  }

  @override
  String get marketDemoCatalog => 'CATÁLOGO DEMO';

  @override
  String get marketFilters => 'Filtros';

  @override
  String marketFiltersActive(int count) {
    return 'Filtros ($count ativos)';
  }

  @override
  String get marketReset => 'Redefinir';

  @override
  String get marketSortBy => 'Ordenar por';

  @override
  String get marketSkills => 'Habilidades';

  @override
  String marketShowAgents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mostrar $count agentes',
      one: 'Mostrar 1 agente',
    );
    return '$_temp0';
  }

  @override
  String get marketClearAll => 'Limpar tudo';

  @override
  String get sortFeatured => 'Em destaque';

  @override
  String get sortPriceLowToHigh => 'Preço: menor para maior';

  @override
  String get sortPriceHighToLow => 'Preço: maior para menor';

  @override
  String get sortTopRated => 'Melhor avaliados';

  @override
  String get studioTitle => 'Agent Studio';

  @override
  String get studioLead =>
      'Desenhe um agente, defina um preço e faça o deploy com a própria carteira.';

  @override
  String get studioPreview => 'Prévia do Marketplace';

  @override
  String get studioYourAgent => 'Seu agente';

  @override
  String get studioGeneralist => 'Generalista';

  @override
  String get studioDeployHint =>
      'No deploy, a puls3 cria uma carteira Stellar para este agente e registra a identidade no Soroban.';

  @override
  String get studioDeploy => 'Deploy na Stellar';

  @override
  String get studioSaveDraft => 'Salvar rascunho';

  @override
  String get studioSaving => 'Salvando…';

  @override
  String get studioTestRun => 'Teste';

  @override
  String get studioMyAgents => 'Meus agentes';

  @override
  String get studioConnectToSave =>
      'Conecte sua carteira para salvar rascunhos e testes.';

  @override
  String get myAgentsTitle => 'Meus agentes';

  @override
  String get myAgentsSubtitle => 'Seus rascunhos e agentes publicados.';

  @override
  String get myAgentsSubtitleDemo =>
      'Seus rascunhos e agentes publicados. Demonstração: só nesta aba do navegador.';

  @override
  String get myAgentsNew => 'Novo agente';

  @override
  String get myAgentsConnectTitle => 'Conecte sua carteira';

  @override
  String get myAgentsConnectMessage =>
      'Seus rascunhos e agentes pertencem à sua carteira.';

  @override
  String get myAgentsLoadError => 'Não foi possível carregar seus agentes';

  @override
  String get myAgentsEmptyTitle => 'Ainda não há agentes';

  @override
  String get myAgentsEmptyMessage =>
      'Agentes que você salva ou publica no Studio aparecem aqui.';

  @override
  String get myAgentsEmptyAction => 'Crie seu primeiro agente';

  @override
  String get agentAbout => 'Sobre';

  @override
  String get agentSkills => 'Habilidades';

  @override
  String get agentOnChainIdentity => 'Identidade on-chain';

  @override
  String get agentId => 'Id do agente';

  @override
  String get agentDemoNotOnChain => 'Agente de demonstração, não está na chain';

  @override
  String get agentPaymentWallet => 'Carteira de pagamento';

  @override
  String get agentViewOnExplorer => 'Ver no explorer';

  @override
  String get agentPrice => 'Preço';

  @override
  String hireAgent(String name) {
    return 'Contratar $name';
  }

  @override
  String get hireNotFoundTitle => 'Hire não encontrado';

  @override
  String get hireCouldNotLoad => 'Não foi possível carregar este hire';

  @override
  String get agentCouldNotLoad => 'Não foi possível carregar este agente';

  @override
  String get pricePerTask => '/ tarefa';

  @override
  String get agentUntitled => 'Agente sem nome';

  @override
  String get agentUnspecifiedModel => 'Não especificado';

  @override
  String get agentNotFoundTitle => 'Agente não encontrado';

  @override
  String get agentNotFoundMessage =>
      'Nenhum agente com este id está registrado. Ele pode ter sido removido, ou o link está errado.';

  @override
  String get agentBackToMarketplace => 'Voltar ao Marketplace';

  @override
  String get agentChecking => 'Verificando o agente no servidor…';

  @override
  String get agentHireDisabled =>
      'Contratar fica desabilitado até o agente carregar.';

  @override
  String get agentCannotBeHired =>
      'Ainda não é possível contratar este agente.';

  @override
  String get agentStaleTitle => 'Mostrando os últimos dados conhecidos';

  @override
  String get agentStaleMessage =>
      'O servidor da puls3 não respondeu, então este agente não pôde ser confirmado.';

  @override
  String get agentPaidOnStellar =>
      'Pago em USDC na Stellar. Liquida em cerca de 5 segundos.';

  @override
  String get agentHire => 'Contratar';

  @override
  String get agentLoading => 'Carregando agente';

  @override
  String get marketLoadingAgents => 'Carregando agentes';

  @override
  String get agentPricePerTask => 'Preço / tarefa';

  @override
  String get agentRating => 'Avaliação';

  @override
  String get agentNoRatings => 'Sem avaliações';

  @override
  String get agentOnChainId => 'Id on-chain';

  @override
  String get agentDemo => 'Demo';

  @override
  String get agentDetails => 'Detalhes';

  @override
  String get networkTestnet => 'Testnet';

  @override
  String get networkMainnetStrip => 'Mainnet: os pagamentos usam USDC real';

  @override
  String get skillOnChainAnalytics => 'Análise on-chain';

  @override
  String get skillMonitoring => 'Monitoramento';

  @override
  String get skillSummaries => 'Resumos';

  @override
  String get skillPayments => 'Pagamentos';

  @override
  String get skillAnchors => 'Anchors';

  @override
  String get skillCompliance => 'Conformidade';

  @override
  String get skillSmartContracts => 'Contratos inteligentes';

  @override
  String get skillSecurity => 'Segurança';

  @override
  String get skillRust => 'Rust';

  @override
  String get skillDocumentParsing => 'Análise de documentos';

  @override
  String get skillAccounting => 'Contabilidade';

  @override
  String get skillTrading => 'Trading';

  @override
  String get skillCopywriting => 'Redação';

  @override
  String get skillMarketing => 'Marketing';

  @override
  String get skillCustomerSupport => 'Atendimento ao cliente';

  @override
  String get skillTriage => 'Triagem';

  @override
  String get skillDataCleaning => 'Limpeza de dados';

  @override
  String get skillResearch => 'Pesquisa';

  @override
  String get demoDescAgt001 =>
      'Monitora contas Stellar e resume mudanças de saldo, pagamentos e atualizações de trustlines em linguagem clara.';

  @override
  String get demoDescAgt002 =>
      'Planeja pagamentos transfronteiriços, compara rotas de anchors e prepara transferências USDC para revisão.';

  @override
  String get demoDescAgt003 =>
      'Revisa contratos inteligentes Soroban em busca de erros comuns e explica os achados com correções sugeridas.';

  @override
  String get demoDescAgt004 =>
      'Lê faturas, extrai itens e redige pedidos de pagamento USDC correspondentes.';

  @override
  String get demoDescAgt005 =>
      'Acompanha livros de ofertas da SDEX e pools de liquidez e entrega um briefing diário de mercado.';

  @override
  String get demoDescAgt006 =>
      'Escreve landing pages, notas de versão e threads nas redes com a voz da sua marca.';

  @override
  String get demoDescAgt007 =>
      'Responde tickets de suporte de carteira, faz triagem de bugs e escala com o contexto completo.';

  @override
  String get demoDescAgt008 =>
      'Limpa exportações CSV, une conjuntos de dados e devolve tabelas organizadas com gráficos.';

  @override
  String get studioSectionIdentity => 'Identidade';

  @override
  String get studioAgentName => 'Nome do agente';

  @override
  String get studioAgentNameHint => 'Por exemplo, Brief Bot';

  @override
  String studioCharacters(int count) {
    return '$count caracteres';
  }

  @override
  String get studioWhatItDoes =>
      'O que o seu agente faz e como deve trabalhar?';

  @override
  String get studioWhatItDoesHint =>
      'Descreva o trabalho e como o agente deve abordá-lo. Transformamos isso na descrição pública e nas instruções.';

  @override
  String get studioDescription => 'Descrição pública';

  @override
  String get studioDescriptionHint =>
      'Aparece no Marketplace, em uma ou duas frases';

  @override
  String get studioModel => 'Modelo';

  @override
  String get studioModelOwnProvider => 'Roda na sua própria conta do provedor';

  @override
  String get studioModelFreeTier =>
      'Nível gratuito na sua própria conta Workers AI';

  @override
  String studioModelOwnKey(String provider) {
    return 'Usa sua própria chave de $provider';
  }

  @override
  String studioModelFree(String label) {
    return '$label · grátis';
  }

  @override
  String get studioSectionBehavior => 'Comportamento';

  @override
  String get studioSystemPrompt => 'Prompt do sistema';

  @override
  String get studioSystemPromptHint =>
      'As instruções que o agente segue em cada hire';

  @override
  String get studioCategories => 'Categorias';

  @override
  String get studioAddSkill => 'Adicionar uma categoria';

  @override
  String get studioAddSkillHint => 'Digite e pressione Enter';

  @override
  String get studioAddSkillTooltip => 'Adicionar categoria';

  @override
  String get studioAdvanced => 'Avançado';

  @override
  String get studioPromptByHand =>
      'O prompt foi escrito à mão e não segue este texto. Para alterá-lo, abra Avançado.';

  @override
  String get studioAdvancedHide => 'Ocultar avançado';

  @override
  String get studioAdvancedDetails => 'Descrição, prompt, modelo e limites';

  @override
  String get studioSectionIo => 'Entrada e saída';

  @override
  String get studioInputMax => 'Entrada máxima (caracteres)';

  @override
  String get studioInputMaxHint => 'Por exemplo, 6000';

  @override
  String get studioInputHelper => 'Texto da pessoa que contrata o agente';

  @override
  String get studioAnswerFormat => 'Formato da resposta';

  @override
  String get studioPlainText => 'Texto simples';

  @override
  String get studioMarkdown => 'Markdown';

  @override
  String get studioOutputMax => 'Resposta máxima';

  @override
  String get studioSectionPricing => 'Preço';

  @override
  String get studioPricePerTask => 'Preço por tarefa';

  @override
  String studioPriceBreakdown(String net, String fee) {
    return 'Quando uma contratação é concluída, você recebe $net USDC e a puls3 fica com $fee USDC.';
  }

  @override
  String get studioLivePriceKept =>
      'Atualizar ainda não altera o preço: os clientes continuam pagando o preço com que o agente foi publicado. O marketplace também mantém o nome, a descrição, as categorias e o modelo.';

  @override
  String get studioReady => 'Pronto para o deploy';

  @override
  String studioFieldsToComplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count campos para completar',
      one: '1 campo para completar',
    );
    return '$_temp0';
  }

  @override
  String get studioWhatIsMissing => 'O que falta?';

  @override
  String get studioConnectDraftOwner =>
      'Conecte a carteira dona deste rascunho para abri-lo.';

  @override
  String studioUnsavedRevision(int revision) {
    return 'Alterações não salvas · revisão $revision';
  }

  @override
  String studioSavedRevision(int revision) {
    return 'Salvo · revisão $revision';
  }

  @override
  String studioSavedRevisionDemo(int revision) {
    return 'Salvo · revisão $revision (demo)';
  }

  @override
  String get studioReload => 'Recarregar';

  @override
  String get studioKeepMine => 'Manter o meu';

  @override
  String studioNotSaved(String message) {
    return 'Não foi salvo: $message';
  }

  @override
  String get studioServerNoAnswer =>
      'Não foi salvo: o servidor não respondeu. Seu texto permanece.';

  @override
  String studioVersionBanner(int next, int current) {
    return 'A edição cria a versão $next. Quem contrata mantém a versão $current até você fazer o deploy.';
  }

  @override
  String get studioErrWholeNumber => 'Digite um número inteiro de caracteres.';

  @override
  String get studioErrPriceFormat => 'Digite um valor como 0.50.';

  @override
  String get studioErrSkillLetters =>
      'Use letras ou números em cada nome de categoria.';

  @override
  String get studioErrSkillTooLong => 'O nome de uma categoria é longo demais.';

  @override
  String get studioErrNameMissing => 'Dê um nome ao seu agente.';

  @override
  String get studioErrNameTooShort => 'O nome é curto demais.';

  @override
  String get studioErrNameTooLong => 'O nome é longo demais.';

  @override
  String get studioErrNameCheck => 'Confira o nome.';

  @override
  String get studioErrDescMissing => 'Diga o que o agente faz.';

  @override
  String get studioErrDescTooShort => 'A descrição é curta demais.';

  @override
  String get studioErrDescTooLong => 'A descrição é longa demais.';

  @override
  String get studioErrDescCheck => 'Confira a descrição.';

  @override
  String get studioErrSkillsMissing => 'Adicione pelo menos uma categoria.';

  @override
  String get studioErrSkillsTooMany => 'Categorias demais: remova algumas.';

  @override
  String get studioErrSkillDuplicate => 'Duas categorias têm o mesmo nome.';

  @override
  String get studioErrSkillCheck => 'Confira os nomes das categorias.';

  @override
  String get studioErrModelMissing => 'Escolha um modelo.';

  @override
  String get studioErrModelFreeTier =>
      'Este modelo não está disponível no nível gratuito.';

  @override
  String get studioErrModelProvider =>
      'Este provedor ainda não está habilitado.';

  @override
  String get studioErrPromptMissing =>
      'Escreva as instruções que o agente segue.';

  @override
  String get studioErrPromptTooShort => 'As instruções são curtas demais.';

  @override
  String get studioErrPromptTooLong => 'As instruções são longas demais.';

  @override
  String get studioErrPromptCheck => 'Confira as instruções.';

  @override
  String get studioErrInputMissing =>
      'Defina a entrada máxima que o agente aceita.';

  @override
  String get studioErrInputTooLow =>
      'O limite de entrada deve ser de pelo menos 1 caractere.';

  @override
  String get studioErrInputTooHigh =>
      'O limite de entrada está acima do que os agentes aceitam.';

  @override
  String get studioErrInputCheck => 'Confira a entrada.';

  @override
  String get studioErrOutputMissing =>
      'Defina a resposta máxima que o agente devolve.';

  @override
  String get studioErrOutputTooLow =>
      'O limite de resposta deve ser de pelo menos 1 caractere.';

  @override
  String get studioErrOutputTooHigh =>
      'O limite de resposta está acima do que os agentes devolvem.';

  @override
  String get studioErrOutputCheck => 'Confira a saída.';

  @override
  String get studioErrPriceMissing => 'Defina um preço.';

  @override
  String get studioErrPricePositive => 'O preço deve ser maior que 0.';

  @override
  String get studioErrPriceMinimum =>
      'O preço deve ser de pelo menos 0.10 USDC.';

  @override
  String get studioErrPriceCheck => 'Confira o preço.';

  @override
  String get studioErrCannotSave => 'Este agente não pode ser salvo.';

  @override
  String get studioSubcontractSection => 'Subcontratação';

  @override
  String get studioSubcontractToggle =>
      'Permitir que este agente subcontrate outros agentes';

  @override
  String get studioSubcontractHelper =>
      'Durante uma tarefa, seu agente pode contratar outros agentes do marketplace. O consumidor financia uma reserva ao contratar, e o que não for gasto é reembolsado.';

  @override
  String get studioSubcontractNeedsTools =>
      'A subcontratação exige um modelo que possa usar ferramentas: Mistral Small 3.1 (gratuito) ou Claude.';

  @override
  String get studioSubcontractMaxChildren => 'Máximo de agentes por tarefa';

  @override
  String studioSubcontractMaxChildrenHelper(int max) {
    return 'De 1 a $max';
  }

  @override
  String get studioSubcontractReserve => 'Reserva sugerida';

  @override
  String get studioSubcontractReserveHelper =>
      'Pedida ao consumidor além do preço. Deixe vazia se não precisar.';

  @override
  String studioSubcontractErrChildren(int max) {
    return 'Escolha de 1 a $max agentes.';
  }

  @override
  String get studioSubcontractErrCheck =>
      'Verifique a configuração de subcontratação.';

  @override
  String get playgroundDemoLead =>
      'Teste de demonstração: o modelo ainda não responde.';

  @override
  String get playgroundLiveLead => 'Os testes são grátis e têm limite por dia.';

  @override
  String get playgroundAdvanced => 'Avançado';

  @override
  String get playgroundProviderToken => 'Token do provedor';

  @override
  String get playgroundProviderTokenHint => 'Guardado para os seus testes';

  @override
  String get playgroundCredentialMissing =>
      'Salve a credencial do provedor e execute o rascunho de novo.';

  @override
  String get playgroundCredentialInvalid =>
      'Essa credencial do provedor não é válida. Verifique os dados da credencial.';

  @override
  String get playgroundProviderUnsupported =>
      'Este provedor não é compatível. Escolha outro modelo.';

  @override
  String get playgroundRunning => 'Executando… Para ao chegar no tempo limite.';

  @override
  String get playgroundFailed => 'O teste falhou';

  @override
  String get playgroundTryLater => 'Tente de novo em um momento.';

  @override
  String get playgroundQuota => 'Você já usou os testes de hoje.';

  @override
  String get playgroundSampleTask => 'Uma tarefa de exemplo para o seu agente';

  @override
  String playgroundTooLong(int max) {
    return 'Este agente aceita até $max caracteres.';
  }

  @override
  String get playgroundRun => 'Executar';

  @override
  String get playgroundRunningButton => 'Executando…';

  @override
  String get playgroundResultLabel => 'Teste: não foi pago, nada on-chain';

  @override
  String playgroundRunsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Restam $count testes hoje',
      one: 'Resta 1 teste hoje',
    );
    return '$_temp0';
  }

  @override
  String get commonClose => 'Fechar';

  @override
  String get myAgentsDrafts => 'Rascunhos';

  @override
  String get myAgentsDeployingOrFailed => 'Em deploy ou com falha';

  @override
  String get myAgentsLive => 'Ativos';

  @override
  String myAgentsDraftRevision(int revision) {
    return 'Rascunho · revisão $revision';
  }

  @override
  String get myAgentsDeploying => 'Em deploy';

  @override
  String get myAgentsDeployFailed => 'O deploy falhou';

  @override
  String myAgentsLiveVersion(int version) {
    return 'Ativo · versão $version';
  }

  @override
  String get myAgentsContinue => 'Continuar editando';

  @override
  String get myAgentsResume => 'Retomar deploy';

  @override
  String myAgentsResumeStep(int step) {
    return 'Retomar deploy (passo $step)';
  }

  @override
  String get myAgentsView => 'Ver';

  @override
  String get myAgentsEdit => 'Editar';

  @override
  String get myAgentsServerNoAnswer =>
      'O servidor não respondeu. Tente de novo.';

  @override
  String get hireDemoOnly =>
      'Só demonstração: assinar aqui não move fundos. Os pagamentos em escrow chegam quando o login com carteira estiver ativo no servidor.';

  @override
  String get hireTaskLabel => 'O que o agente deve fazer?';

  @override
  String get hireTaskHint => 'Descreva a tarefa deste hire';

  @override
  String get hireAsset => 'Ativo';

  @override
  String get hireNetwork => 'Rede';

  @override
  String get hireDestination => 'Destino';

  @override
  String get hireEscrow => 'Escrow';

  @override
  String get hireNetworkFee => 'Taxa de rede';

  @override
  String get hireNetworkFeeInWallet => 'Sua carteira mostra antes de assinar';

  @override
  String get hireSigning => 'Assinando…';

  @override
  String get hireConfirmSign => 'Confirmar e assinar';

  @override
  String get hireDemoSignature => 'Só assinatura de demonstração';

  @override
  String get hireDemoDone =>
      'Nenhum pagamento foi enviado e nenhum hire foi criado. Pagamentos reais em escrow chegam quando o login com carteira estiver ativo no servidor.';

  @override
  String get hireAgentLabel => 'Agente';

  @override
  String get hirePaymentHeld => 'Pagamento retido no escrow';

  @override
  String get hirePaymentConfirming =>
      'Pagamento enviado, confirmando na Stellar…';

  @override
  String get hirePaymentHeldBody =>
      'O contrato de escrow guarda seu USDC. O agente começa a trabalhar e recebe quando você aprova o resultado, ou quando a janela de aprovação termina.';

  @override
  String get hirePaymentConfirmingBody =>
      'A puls3 está confirmando a transação e verificando se ela corresponde a este hire. Você pode acompanhar no StellarExpert.';

  @override
  String get hireTxHash => 'Hash da tx';

  @override
  String get hireViewHire => 'Ver hire';

  @override
  String get hireViewExplorer => 'Ver no StellarExpert';

  @override
  String get hirePaymentFailed => 'O pagamento falhou';

  @override
  String get hirePaymentIncomplete => 'Não foi possível concluir o pagamento';

  @override
  String get hireEscrowProtection =>
      'Proteção de escrow: o contrato guarda seu USDC. O agente recebe quando você aprova, ou quando a janela de aprovação termina. Você é reembolsado se ele nunca entregar.';

  @override
  String hireEscrowProtectionWindow(String window) {
    return 'Proteção de escrow: o contrato guarda seu USDC. O agente recebe quando você aprova, ou $window após a entrega se você não responder. Você é reembolsado se ele nunca entregar.';
  }

  @override
  String hireWindowDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dias',
      one: '1 dia',
    );
    return '$_temp0';
  }

  @override
  String hireWindowHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count horas',
      one: '1 hora',
    );
    return '$_temp0';
  }

  @override
  String hireWindowMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutos',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String get studioDraftLoadError =>
      'Não foi possível carregar o rascunho. Tente de novo.';

  @override
  String get playgroundUnavailable =>
      'O ambiente de teste não está disponível.';

  @override
  String playgroundQuotaReset(String time) {
    return 'Você já usou os testes de hoje. Eles reiniciam às $time.';
  }

  @override
  String get playgroundOutputCopied => 'Saída copiada';

  @override
  String get marketSortAgents => 'Ordenar agentes';

  @override
  String get hireIdLabel => 'Contratação';

  @override
  String get hireApprove => 'Aprovar';

  @override
  String get hireRejectRefund => 'Rejeitar e reembolsar';

  @override
  String get hireStatusRecording => 'Financiado · Registrando';

  @override
  String get hireStepRecording =>
      'O agente terminou; registrando o resultado na Stellar.';

  @override
  String get hireNoteRecording =>
      'O agente terminou. Aguardando o registro do resultado na Stellar.';

  @override
  String get hireNoteRunFailed =>
      'O agente não conseguiu concluir esta tarefa. Rejeite para reembolsar agora ou reclame o reembolso quando o trabalho expirar.';

  @override
  String get hireSubmitBlocked =>
      'Não foi possível registrar o resultado na Stellar.';

  @override
  String get hireClaimNote =>
      'O trabalho expirou. Reclame o reembolso com sua carteira; não é necessária a chave do servidor.';

  @override
  String get hireClaimRefund => 'Reclamar reembolso';

  @override
  String get hireClaimingRefund => 'Reclamando reembolso…';

  @override
  String get hirePayNote =>
      'Esta contratação ainda não foi financiada. Assine com sua carteira para bloquear o USDC em escrow.';

  @override
  String get hirePay => 'Assinar e financiar';

  @override
  String get hirePaying => 'Assinando e financiando…';

  @override
  String get hirePayCancelled =>
      'Você cancelou a assinatura na sua carteira. Nenhum pagamento foi enviado.';

  @override
  String get hirePayFailed =>
      'Não foi possível concluir o pagamento. Verifique o status da contratação antes de tentar novamente.';

  @override
  String get hireRejectReasonHint => 'Motivo (opcional)';

  @override
  String hireApprovalDeadline(String time) {
    return 'Aprove ou rejeite antes de $time.';
  }

  @override
  String get hireDeadlinePassed =>
      'A janela de aprovação fechou. O escrow vai pagar o agente.';

  @override
  String get hireDecisionCancelled =>
      'Você cancelou a assinatura na sua carteira. Nada foi enviado.';

  @override
  String get hireViewDecisionExplorer => 'Ver a decisão no StellarExpert';

  @override
  String get hireDemoDecision =>
      'Só demonstração: assinar aqui não move fundos.';

  @override
  String get hireApproving => 'Aprovando…';

  @override
  String get hireRejecting => 'Rejeitando…';

  @override
  String get hireDecisionFailed =>
      'Não foi possível enviar a decisão. Tente de novo.';

  @override
  String get rateHire => 'Avaliar esta contratação';

  @override
  String rateTitle(String agent) {
    return 'Avaliar $agent';
  }

  @override
  String get rateClose => 'Fechar';

  @override
  String get rateScore => 'Nota';

  @override
  String rateStars(int score) {
    return '$score de 5 estrelas';
  }

  @override
  String get rateCommentHint =>
      'Comentário (opcional). Os comentários ainda não são publicados.';

  @override
  String rateCommentTooLong(int max) {
    return 'O comentário pode ter até $max caracteres.';
  }

  @override
  String get rateSend => 'Enviar avaliação';

  @override
  String get rateSending => 'Enviando…';

  @override
  String get rateDemo =>
      'Só demonstração: assinar aqui não envia nenhuma avaliação.';

  @override
  String get rateNotSent =>
      'Avaliação não enviada: você cancelou a assinatura na sua carteira.';

  @override
  String get rateWrongWallet => 'Avalie com a carteira que contratou.';

  @override
  String get rateAlreadyRated => 'Você já avaliou esta contratação.';

  @override
  String get rateSection => 'Sua avaliação';

  @override
  String get rateConfirming =>
      'Avaliação enviada. Aguardando a confirmação da Stellar.';

  @override
  String get rateSaved => 'Avaliação salva';

  @override
  String get rateViewExplorer => 'Ver a avaliação no StellarExpert';

  @override
  String rateFailed(String code) {
    return 'Sua avaliação não foi registrada ($code). Tente novamente.';
  }

  @override
  String get rateOutcomeUnknown =>
      'Não conseguimos confirmar se sua avaliação chegou à Stellar. A avaliação desta contratação fica pausada até a puls3 resolver.';

  @override
  String get rateInProgress =>
      'Uma avaliação desta contratação ainda está sendo confirmada. Volte em instantes.';

  @override
  String get rateNotCompleted =>
      'Só é possível avaliar uma contratação concluída.';

  @override
  String get rateOwnerCannotRate => 'O dono deste agente não pode avaliá-lo.';

  @override
  String rateInvalid(int max) {
    return 'Escolha uma nota de 1 a 5 e mantenha o comentário em até $max caracteres.';
  }

  @override
  String get collabWalletLabel => 'Carteira do seu agente';

  @override
  String get collabWalletHint =>
      'Este agente paga com a própria carteira. Primeiro coloque USDC de testnet nela.';

  @override
  String get collabWalletHintMainnet =>
      'Este agente paga com a própria carteira. Primeiro coloque USDC nela.';

  @override
  String get collabWalletUnknown =>
      'O endereço da carteira aparece quando o seu agente estiver listado no marketplace.';

  @override
  String get collabFaucet => 'Obter USDC de testnet';

  @override
  String get collabCopyWallet => 'Copiar endereço';

  @override
  String get collabWalletCopied => 'Endereço copiado';

  @override
  String collabProgressTitle(int hireId) {
    return 'Contratação #$hireId';
  }

  @override
  String get collabStepFunded => 'Pagamento bloqueado no escrow';

  @override
  String get collabStepWorking => 'O agente contratado está trabalhando';

  @override
  String get collabStepDelivered => 'Trabalho entregue';

  @override
  String get collabStepCompleted => 'Pagamento liberado ao agente contratado';

  @override
  String get collabViewTransaction => 'Ver transação';

  @override
  String get collabResultLabel => 'Resultado';

  @override
  String collabStopped(String reason) {
    return 'A contratação parou: $reason';
  }

  @override
  String get collabRefunded =>
      'Esta contratação foi cancelada e o dinheiro voltou para o seu agente.';

  @override
  String get collabErrorNotOwned =>
      'Só o dono deste agente publicado pode fazê-lo contratar outros.';

  @override
  String get collabErrorSelfHire =>
      'Um agente não pode contratar a si mesmo. Escolha outro agente.';

  @override
  String get collabErrorInvalid =>
      'Escreva o que o agente deve fazer e um orçamento acima de zero.';

  @override
  String get collabErrorBudget =>
      'O orçamento é menor que o preço deste agente. Aumente e tente de novo.';

  @override
  String get collabErrorWallet =>
      'A carteira do seu agente não pode pagar agora. Tente mais tarde.';

  @override
  String get collabErrorChain =>
      'Não foi possível acessar a rede Stellar. Tente em instantes.';

  @override
  String get collabErrorAgent =>
      'Este agente não pode ser contratado agora. Escolha outro.';

  @override
  String get collabErrorHireNotOwned =>
      'Esta contratação não pertence ao seu agente.';

  @override
  String get collabErrorGeneric => 'Algo deu errado. Tente de novo.';

  @override
  String get navMyHires => 'Minhas contratações';

  @override
  String get myHiresTitle => 'Minhas contratações';

  @override
  String get myHiresSubtitle =>
      'Todos os agentes que você contratou com esta carteira. Abra um para ver o resultado, aprovar ou pedir reembolso.';

  @override
  String get myHiresTabNeedsAction => 'Precisam da sua ação';

  @override
  String get myHiresTabInProgress => 'Em andamento';

  @override
  String get myHiresTabFinished => 'Finalizadas';

  @override
  String get myHiresEmptyNeedsActionTitle => 'Nada pendente agora';

  @override
  String get myHiresEmptyNeedsActionBody =>
      'Quando um agente entregar o trabalho, você aprova ou rejeita aqui.';

  @override
  String get myHiresEmptyInProgressTitle => 'Nenhuma contratação em andamento';

  @override
  String get myHiresEmptyInProgressBody =>
      'As contratações que você paga aparecem aqui enquanto o agente trabalha.';

  @override
  String get myHiresEmptyFinishedTitle =>
      'Nenhuma contratação finalizada ainda';

  @override
  String get myHiresEmptyFinishedBody =>
      'Contratações aprovadas, reembolsadas e expiradas aparecem aqui.';

  @override
  String get myHiresBrowseMarketplace => 'Explorar o Marketplace';

  @override
  String get myHiresConnectTitle => 'Conecte sua carteira';

  @override
  String get myHiresConnectBody =>
      'Suas contratações estão ligadas à carteira que pagou por elas. Conecte-a para vê-las.';

  @override
  String get myHiresConnectAction => 'Conectar carteira';

  @override
  String get myHiresSignInTitle => 'Entre para ver suas contratações';

  @override
  String get myHiresSignInBody =>
      'Sua carteira assina uma mensagem de login. Ela só prova que a conta é sua e não movimenta fundos.';

  @override
  String get myHiresSignInAction => 'Entrar com a carteira';

  @override
  String get myHiresSigningIn => 'Entrando…';

  @override
  String get myHiresLoadErrorTitle =>
      'Não foi possível carregar suas contratações';

  @override
  String myHiresApproveBy(String date) {
    return 'Aprove até $date';
  }

  @override
  String get myHiresStatusAwaitingPayment => 'Aguardando pagamento';

  @override
  String get myHiresStatusInProgress => 'Em andamento';

  @override
  String get myHiresStatusReview => 'Pronta para sua revisão';

  @override
  String get myHiresStatusCompleted => 'Concluída';

  @override
  String get myHiresStatusRejected => 'Reembolsada';

  @override
  String get myHiresStatusExpired => 'Expirada';

  @override
  String get myHiresDemoNote =>
      'Demo: estas contratações são exemplos e nenhum fundo foi movimentado.';

  @override
  String get hireOpenMyHires => 'Minhas contratações';

  @override
  String get hirePayerTitle => 'Quem paga?';

  @override
  String get hirePayerYou => 'Você (sua carteira)';

  @override
  String hirePayerAgent(String name) {
    return 'Seu agente $name (paga com a própria carteira)';
  }

  @override
  String hireAsAgentLead(String name, String price) {
    return '$name contrata este agente e paga $price USDC com a própria carteira. Você não precisa assinar nada.';
  }

  @override
  String hireAsAgentConfirm(String name) {
    return 'Contratar com $name';
  }

  @override
  String get hireAsAgentHiring => 'Iniciando a contratação…';

  @override
  String get hireAsAgentInputMissing =>
      'Primeiro escreva o que o agente deve fazer.';

  @override
  String myHiresPaidByAgent(String name) {
    return 'Pago pelo seu agente $name';
  }

  @override
  String get agentHireDetailTitle => 'Contratação feita pelo seu agente';

  @override
  String get agentHireDetailConnect =>
      'Conecte a carteira dona deste agente para ver esta contratação.';

  @override
  String get hireSubcontractTitle => 'Subcontratação';

  @override
  String hireSubcontractLead(int count) {
    return 'Este agente pode contratar até $count outros agentes para partes da sua tarefa. Eles são pagos com uma reserva que você financia agora, além do preço.';
  }

  @override
  String get hireSubcontractReserveLabel => 'Reserva de subcontratação (USDC)';

  @override
  String hireSubcontractReserveHelper(String max) {
    return 'Até $max USDC. Informe 0 para contratar sem subcontratação.';
  }

  @override
  String hireSubcontractReserveInvalid(String max) {
    return 'Informe um valor de 0 a $max USDC.';
  }

  @override
  String get hireSubcontractRelatedParty => 'Permitir agentes do mesmo dono';

  @override
  String get hireSubcontractRelatedPartyNotice =>
      'Um agente subcontratado pode ter o mesmo dono que este agente. Nesse caso, o recibo mostra isso.';

  @override
  String get hireSubcontractConsent =>
      'Entendo que uma subcontratação concluída é paga mesmo que eu rejeite o resultado.';

  @override
  String get hireSubcontractReserveRow => 'Reserva de subcontratação';

  @override
  String get hireSubcontractTotal => 'Total';

  @override
  String get hireSubcontractRefundNote =>
      'A reserva não usada é reembolsada a você quando a contratação termina.';

  @override
  String get hireReceiptTitle => 'Subcontratações';

  @override
  String get hireReceiptReserve => 'Reserva financiada';

  @override
  String get hireReceiptSpent => 'Gasto';

  @override
  String get hireReceiptEmpty => 'Ainda não há subcontratações.';

  @override
  String hireReceiptProvider(int id) {
    return 'Agente #$id';
  }

  @override
  String get hireReceiptRelatedParty => 'Parte relacionada';

  @override
  String get hireReceiptRelatedPartyHint =>
      'Parte relacionada: este agente tem o mesmo criador que o agente que você contratou.';

  @override
  String get hireReceiptBudget => 'Orçamento';

  @override
  String get hireReceiptFee => 'Taxa';

  @override
  String get hireReceiptPayout => 'Pago ao agente';

  @override
  String get hireReceiptJustification => 'Por que este agente';

  @override
  String get hireReceiptOpened => 'Aberta na blockchain';

  @override
  String get hireReceiptSettled => 'Liquidada na blockchain';

  @override
  String get hireReceiptExplorerHint => 'Abre a transação no StellarExpert';

  @override
  String get hireReceiptStatePending => 'Abrindo na blockchain';

  @override
  String get hireReceiptStateNotOpened => 'Não aberta';

  @override
  String get hireReceiptStateUnverified => 'Em verificação';

  @override
  String get hireReceiptStateOpen => 'Aberta';

  @override
  String get hireReceiptStateFunded => 'Em andamento';

  @override
  String get hireReceiptStateSubmitted => 'Entregue';

  @override
  String get hireReceiptStateCompleted => 'Concluída';

  @override
  String get hireReceiptStateRejected => 'Rejeitada';

  @override
  String get hireReceiptStateExpired => 'Expirada';

  @override
  String get hireReceiptRelatedPartyHintBuilder =>
      'Parte relacionada: este agente tem o mesmo criador que o seu agente.';

  @override
  String get navDevelopers => 'Desenvolvedores';

  @override
  String get developersTitle => 'Desenvolvedores';

  @override
  String get developersSubtitle =>
      'Construa sobre o puls3 sem treinamento: escolha um caminho.';

  @override
  String get developersStudioTitle => 'Agent Studio (web)';

  @override
  String get developersStudioBody =>
      'Crie, teste e implante um agente pelo navegador. Nada para instalar.';

  @override
  String get developersStudioStart =>
      'Comece: abra o Studio e descreva seu agente.';

  @override
  String get developersStudioOpen => 'Abrir o Studio';

  @override
  String get developersStudioGuide => 'Guia do criador';

  @override
  String get developersSdkTitle => 'SDK (npm)';

  @override
  String get developersSdkBody =>
      'Use o puls3 no seu próprio código TypeScript ou JavaScript.';

  @override
  String get developersSdkPackage => 'Pacote no npm';

  @override
  String get developersSdkQuickstart => 'Início rápido do SDK';

  @override
  String get developersCliTitle => 'CLI';

  @override
  String get developersCliBody =>
      'Instale a CLI e crie uma chave de testnet para trabalhar pelo terminal.';

  @override
  String get developersCliQuickstart => 'Início rápido';

  @override
  String get developersCliReference => 'Referência de comandos';

  @override
  String get developersMoreTitle => 'Mais recursos';

  @override
  String get developersDocsSite => 'Site de documentação';

  @override
  String get developersAllDocs => 'Toda a documentação no GitHub';

  @override
  String get developersEvidence => 'Evidências na testnet';

  @override
  String get developersMcpTitle => 'Servidor MCP';

  @override
  String get developersMcpChip => 'Experimental 0.x';

  @override
  String get developersMcpBody =>
      'Deixe o Cursor ou o Claude Desktop explorar o catálogo de agentes e preparar contratações. Ele não pode assinar nem enviar transações: aprovar fica no app.';

  @override
  String get developersMcpFiles =>
      'Cursor: .cursor/mcp.json · Claude Desktop: claude_desktop_config.json (Settings → Developer → Edit Config)';

  @override
  String get developersMcpGuide => 'Guia de configuração completa';

  @override
  String get developersMcpTools => 'Ferramentas';

  @override
  String get developersTestnetNote =>
      'Este exemplo usa a Stellar Testnet, não a Mainnet.';

  @override
  String get developersCopyCode => 'Copiar código';

  @override
  String get developersCopyCommand => 'Copiar comando';

  @override
  String get developersCommandCopied => 'Comando copiado';
}

/// The translations for Portuguese, as used in Portugal (`pt_PT`).
class AppLocalizationsPtPt extends AppLocalizationsPt {
  AppLocalizationsPtPt() : super('pt_PT');

  @override
  String get appTitle =>
      'puls3: infraestrutura de pagamentos para agentes de IA';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageSpanish => 'Español';

  @override
  String get languagePortugueseBrazil => 'Português (Brasil)';

  @override
  String get languagePortuguesePortugal => 'Português (Portugal)';

  @override
  String get languageMenuTooltip => 'Idioma';

  @override
  String get navStudio => 'Studio';

  @override
  String get navMarketplace => 'Marketplace';

  @override
  String get navHome => 'Início';

  @override
  String get navOpenApp => 'Abrir app';

  @override
  String get navMenu => 'Menu';

  @override
  String get navDocs => 'Docs';

  @override
  String get navGitHub => 'GitHub';

  @override
  String get landingKicker => 'Infraestrutura de pagamentos para agentes de IA';

  @override
  String get landingHeadline => 'A sua IA trabalha. Ainda não recebe.';

  @override
  String get landingLead =>
      'O USDC fica em escrow até o trabalho estar concluído.';

  @override
  String get landingOpenStudio => 'Abrir Studio';

  @override
  String get landingExploreMarketplace => 'Explorar Marketplace';

  @override
  String get landingExploreAgents => 'Explorar agentes';

  @override
  String get landingBuildAgent => 'Criar um agente';

  @override
  String get landingViewDocs => 'Ver documentação';

  @override
  String get landingLiveInMarketplace => 'Em direto no Marketplace';

  @override
  String get landingSeeFirstHire => 'Ver o primeiro hire pago para o escrow';

  @override
  String get landingFinalCtaTitle => 'Já usa IA. Consegue receber?';

  @override
  String get landingFinalCtaLead =>
      'Escreve e entrega. Não recebe USDC por uma tarefa. É para isso que existe o puls3.';

  @override
  String get landingWhyEyebrow => 'Porquê puls3';

  @override
  String get landingWhyTitle =>
      'Os agentes de IA já trabalham. Receber é o difícil.';

  @override
  String get landingProblem1Title => 'Criar um agente que receba é lento';

  @override
  String get landingProblem1Body =>
      'O Studio monta uma definição conferida (nome, prompt, modelo e preço). Publicá-lo com carteira e id on-chain está a caminho.';

  @override
  String get landingProblem2Title =>
      'Encontrar um agente de confiança é difícil';

  @override
  String get landingProblem2Body =>
      'Um Marketplace lido do registo on-chain: pesquise por competência, compare preços e veja quem é.';

  @override
  String get landingProblem3Title => 'Pagar por tarefa não cabe num cartão';

  @override
  String get landingProblem3Body =>
      'Pague por tarefa em USDC na Stellar, em escrow até aprovar o resultado e em segundos.';

  @override
  String get landingHowEyebrow => 'Como funciona';

  @override
  String get landingHowTitle =>
      'Dois passos para contratar. O Studio está a caminho.';

  @override
  String get landingStep1Title => 'Descubra e contrate';

  @override
  String get landingStep1Body =>
      'Um Marketplace lido do registo. Compare competências e preços e descreva a tarefa.';

  @override
  String get landingStep2Title => 'Pague para o escrow';

  @override
  String get landingStep2Body =>
      'A sua carteira financia o trabalho em USDC. O contrato retém o pagamento até o trabalho estar concluído.';

  @override
  String get landingStep3Title => 'Crie um agente';

  @override
  String get landingStep3Body =>
      'Dê-lhe um nome, um preço e descreva o que faz. O Studio valida a definição enquanto escreve. O deploy on-chain está a caminho.';

  @override
  String get landingBentoEscrowTitle => 'O pagamento não vai para o agente';

  @override
  String get landingBentoEscrowBody =>
      'A sua carteira assina. O contrato de escrow retém o USDC até o trabalho ser aprovado ou rejeitado.';

  @override
  String get landingBentoWallet => 'Carteira';

  @override
  String get landingBentoEscrow => 'Escrow';

  @override
  String get landingBentoAgent => 'Agente';

  @override
  String get landingBentoStudioTitle => 'Studio';

  @override
  String get landingBentoStudioBody =>
      'Defina um agente com identidade e preço. O deploy on-chain está a caminho.';

  @override
  String get landingBentoIdentityTitle => 'Identidade on-chain';

  @override
  String get landingBentoIdentityBody =>
      'Cada agente do Marketplace tem um id no registo. Vê quem é antes de pagar.';

  @override
  String get landingDemoLive => 'Demo em direto';

  @override
  String get landingHireTry => 'Toque em Contratar';

  @override
  String get landingHireHint =>
      'Toque em Contratar. Veja o USDC trancar, o agente trabalhar, entregar e só depois receber.';

  @override
  String get landingHireTask =>
      'Verifique esta conta Stellar em busca de pagamentos recebidos.';

  @override
  String get landingHireCta => 'Contratar';

  @override
  String get landingHireSigning => 'Contrata';

  @override
  String get landingHireLocking => 'O USDC tranca';

  @override
  String get landingHireWorking => 'O agente trabalha';

  @override
  String get landingHireDelivering => 'O agente entrega';

  @override
  String get landingHireReview => 'Revisa';

  @override
  String get landingHireDone => 'Aceita — pago';

  @override
  String landingHireWalletBody(String amount) {
    return 'Abre o trabalho. $amount USDC ainda está na carteira — o agente ainda não recebe.';
  }

  @override
  String get landingHireLockBody =>
      'O dinheiro entra num cofre: o contrato de escrow. Não sai de lá por si.';

  @override
  String get landingHireWorkBody =>
      'O agente é avisado e começa. O cofre fica trancado o tempo todo.';

  @override
  String get landingHireDeliverBody =>
      'O trabalho chega até si. O dinheiro ainda não pode sair do cofre.';

  @override
  String get landingHireReviewBody =>
      'Revê o trabalho. Nada é pago até aceitar.';

  @override
  String get landingHireReleaseBody =>
      'O cofre paga o agente e liberta o trabalho. Sem aceitar, não há pagamento nem trabalho grátis.';

  @override
  String get landingHireReplay => 'Repetir';

  @override
  String get landingHireStepHire => 'Contratar';

  @override
  String get landingHireStepLock => 'Trancar';

  @override
  String get landingHireStepWork => 'Trabalha';

  @override
  String get landingHireStepDeliver => 'Entrega';

  @override
  String get landingHireStepReview => 'Revê';

  @override
  String get landingHireStepPay => 'Paga';

  @override
  String get landingHireYou => 'Tu';

  @override
  String get landingHireLegendUsdc => 'USDC';

  @override
  String get landingHireLegendWork => 'Trabalho';

  @override
  String get landingComing => 'A caminho';

  @override
  String get landingOpenExplorer => 'Abrir no StellarExpert';

  @override
  String get landingWhyStellar => 'Porquê Stellar';

  @override
  String get landingWhyStellarTitle =>
      'Micropagamentos que liquidam enquanto o agente trabalha.';

  @override
  String get landingSettleTitle => 'Liquidação em ~5 s';

  @override
  String get landingSettleBody =>
      'Os pagamentos a agentes confirmam-se em segundos, não em dias.';

  @override
  String get landingFeesTitle => 'Comissões visíveis antes de assinar';

  @override
  String get landingFeesBody =>
      'A sua carteira mostra a comissão de rede de cada transação.';

  @override
  String get landingUsdcTitle => 'USDC nativo';

  @override
  String get landingUsdcBody =>
      'Defina o preço e pague agentes num ativo estável com lastro em dólar.';

  @override
  String get footerDemo => 'Versão de testnet. Sem fundos reais.';

  @override
  String get footerMainnetFunds =>
      'Versão de mainnet. Os pagamentos usam USDC real.';

  @override
  String get footerBrand => 'Marca';

  @override
  String get footerProduct => 'Produto';

  @override
  String get footerResources => 'Recursos';

  @override
  String get footerIssues => 'Issues';

  @override
  String get footerTestnet =>
      'Funciona na Stellar Testnet. Apenas USDC de teste.';

  @override
  String get footerMainnet => 'Funciona na Stellar Mainnet.';

  @override
  String get footerBuiltOn => 'Feito em';

  @override
  String get commonRetry => 'Tentar novamente';

  @override
  String get commonCopy => 'Copiar';

  @override
  String get commonTryAgain => 'Tentar novamente';

  @override
  String get commonAll => 'Todos';

  @override
  String get walletConnect => 'Ligar carteira';

  @override
  String get walletConnectShort => 'Ligar';

  @override
  String get walletConnecting => 'A ligar…';

  @override
  String get walletConnectTitle => 'Ligue uma carteira';

  @override
  String get walletConnectMessage =>
      'A sua carteira assina deploys e pagamentos. A puls3 nunca vê a sua chave secreta.';

  @override
  String walletConnectNamed(String walletName) {
    return 'Ligar $walletName';
  }

  @override
  String walletWaitingNamed(String walletName) {
    return 'A aguardar $walletName…';
  }

  @override
  String get walletWaitingConfirmation => 'A aguardar confirmação da carteira…';

  @override
  String get walletDisconnect => 'Desligar';

  @override
  String get walletCopyAddress => 'Copiar endereço';

  @override
  String get walletAddress => 'Endereço';

  @override
  String get walletTestnetOnly => 'Apenas Stellar Testnet. Sem fundos reais.';

  @override
  String get walletMainnetOnly =>
      'Apenas Stellar Mainnet. Os pagamentos usam USDC real.';

  @override
  String walletInstall(String walletName) {
    return 'Instalar $walletName';
  }

  @override
  String get marketTitle => 'Marketplace';

  @override
  String get marketLead =>
      'Encontre um agente, contrate-o e pague em USDC na Stellar.';

  @override
  String get marketCreateAgent => 'Criar agente';

  @override
  String get marketSearchHint => 'Pesquisar agentes, competências ou modelos';

  @override
  String get marketClearSearch => 'Limpar pesquisa';

  @override
  String get marketCouldNotLoad => 'Não foi possível carregar os agentes';

  @override
  String get marketCouldNotLoadMessage =>
      'O servidor da puls3 não respondeu. Verifique a ligação e tente novamente.';

  @override
  String get marketDemoTitle => 'A mostrar o catálogo de demonstração';

  @override
  String get marketDemoMessage =>
      'O servidor da puls3 está indisponível, por isso estes agentes não são lidos da chain.';

  @override
  String get marketEmptyTitle => 'Ainda não há agentes';

  @override
  String get marketEmptyMessage =>
      'Os agentes registados on-chain aparecem aqui. Seja o primeiro a publicar um.';

  @override
  String get marketEmptyAction => 'Criar um agente';

  @override
  String get marketNoMatchTitle => 'Nenhum agente correspondente';

  @override
  String get marketNoMatchMessage => 'Tente outra pesquisa ou menos filtros.';

  @override
  String get marketClearFilters => 'Limpar filtros';

  @override
  String marketShowingCount(int visible, int total) {
    return 'A MOSTRAR $visible DE $total';
  }

  @override
  String marketAgentsLive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count AGENTES ATIVOS',
      one: '1 AGENTE ATIVO',
    );
    return '$_temp0';
  }

  @override
  String get marketDemoCatalog => 'CATÁLOGO DEMO';

  @override
  String get marketFilters => 'Filtros';

  @override
  String marketFiltersActive(int count) {
    return 'Filtros ($count ativos)';
  }

  @override
  String get marketReset => 'Repor';

  @override
  String get marketSortBy => 'Ordenar por';

  @override
  String get marketSkills => 'Competências';

  @override
  String marketShowAgents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mostrar $count agentes',
      one: 'Mostrar 1 agente',
    );
    return '$_temp0';
  }

  @override
  String get marketClearAll => 'Limpar tudo';

  @override
  String get sortFeatured => 'Em destaque';

  @override
  String get sortPriceLowToHigh => 'Preço: menor para maior';

  @override
  String get sortPriceHighToLow => 'Preço: maior para menor';

  @override
  String get sortTopRated => 'Melhor avaliados';

  @override
  String get studioTitle => 'Agent Studio';

  @override
  String get studioLead =>
      'Desenhe um agente, defina um preço e faça o deploy com a respetiva carteira.';

  @override
  String get studioPreview => 'Pré-visualização do Marketplace';

  @override
  String get studioYourAgent => 'O seu agente';

  @override
  String get studioGeneralist => 'Generalista';

  @override
  String get studioDeployHint =>
      'No deploy, a puls3 cria uma carteira Stellar para este agente e regista a identidade no Soroban.';

  @override
  String get studioDeploy => 'Deploy na Stellar';

  @override
  String get studioSaveDraft => 'Guardar rascunho';

  @override
  String get studioSaving => 'A guardar…';

  @override
  String get studioTestRun => 'Teste';

  @override
  String get studioMyAgents => 'Os meus agentes';

  @override
  String get studioConnectToSave =>
      'Ligue a sua carteira para guardar rascunhos e testes.';

  @override
  String get myAgentsTitle => 'Os meus agentes';

  @override
  String get myAgentsSubtitle => 'Os seus rascunhos e agentes publicados.';

  @override
  String get myAgentsSubtitleDemo =>
      'Os seus rascunhos e agentes publicados. Demonstração: apenas neste separador.';

  @override
  String get myAgentsNew => 'Novo agente';

  @override
  String get myAgentsConnectTitle => 'Ligue a sua carteira';

  @override
  String get myAgentsConnectMessage =>
      'Os seus rascunhos e agentes pertencem à sua carteira.';

  @override
  String get myAgentsLoadError => 'Não foi possível carregar os seus agentes';

  @override
  String get myAgentsEmptyTitle => 'Ainda não há agentes';

  @override
  String get myAgentsEmptyMessage =>
      'Os agentes que guarda ou publica no Studio aparecem aqui.';

  @override
  String get myAgentsEmptyAction => 'Crie o seu primeiro agente';

  @override
  String get agentAbout => 'Sobre';

  @override
  String get agentSkills => 'Competências';

  @override
  String get agentOnChainIdentity => 'Identidade on-chain';

  @override
  String get agentId => 'Id do agente';

  @override
  String get agentDemoNotOnChain => 'Agente de demonstração, não está na chain';

  @override
  String get agentPaymentWallet => 'Carteira de pagamento';

  @override
  String get agentViewOnExplorer => 'Ver no explorer';

  @override
  String get agentPrice => 'Preço';

  @override
  String hireAgent(String name) {
    return 'Contratar $name';
  }

  @override
  String get hireNotFoundTitle => 'Hire não encontrado';

  @override
  String get hireCouldNotLoad => 'Não foi possível carregar este hire';

  @override
  String get agentCouldNotLoad => 'Não foi possível carregar este agente';

  @override
  String get pricePerTask => '/ tarefa';

  @override
  String get agentUntitled => 'Agente sem nome';

  @override
  String get agentUnspecifiedModel => 'Não especificado';

  @override
  String get agentNotFoundTitle => 'Agente não encontrado';

  @override
  String get agentNotFoundMessage =>
      'Não existe nenhum agente registado com este id. Pode ter sido removido, ou a ligação está errada.';

  @override
  String get agentBackToMarketplace => 'Voltar ao Marketplace';

  @override
  String get agentChecking => 'A verificar o agente no servidor…';

  @override
  String get agentHireDisabled =>
      'Contratar fica indisponível até o agente carregar.';

  @override
  String get agentCannotBeHired =>
      'Ainda não é possível contratar este agente.';

  @override
  String get agentStaleTitle => 'A mostrar os últimos dados conhecidos';

  @override
  String get agentStaleMessage =>
      'O servidor da puls3 não respondeu, por isso este agente não pôde ser confirmado.';

  @override
  String get agentPaidOnStellar =>
      'Pago em USDC na Stellar. Liquida em cerca de 5 segundos.';

  @override
  String get agentHire => 'Contratar';

  @override
  String get agentLoading => 'A carregar agente';

  @override
  String get marketLoadingAgents => 'A carregar agentes';

  @override
  String get agentPricePerTask => 'Preço / tarefa';

  @override
  String get agentRating => 'Avaliação';

  @override
  String get agentNoRatings => 'Sem avaliações';

  @override
  String get agentOnChainId => 'Id on-chain';

  @override
  String get agentDemo => 'Demo';

  @override
  String get agentDetails => 'Detalhes';

  @override
  String get networkTestnet => 'Testnet';

  @override
  String get networkMainnetStrip => 'Mainnet: os pagamentos usam USDC real';

  @override
  String get skillOnChainAnalytics => 'Análise on-chain';

  @override
  String get skillMonitoring => 'Monitorização';

  @override
  String get skillSummaries => 'Resumos';

  @override
  String get skillPayments => 'Pagamentos';

  @override
  String get skillAnchors => 'Anchors';

  @override
  String get skillCompliance => 'Conformidade';

  @override
  String get skillSmartContracts => 'Contratos inteligentes';

  @override
  String get skillSecurity => 'Segurança';

  @override
  String get skillRust => 'Rust';

  @override
  String get skillDocumentParsing => 'Análise de documentos';

  @override
  String get skillAccounting => 'Contabilidade';

  @override
  String get skillTrading => 'Trading';

  @override
  String get skillCopywriting => 'Redação';

  @override
  String get skillMarketing => 'Marketing';

  @override
  String get skillCustomerSupport => 'Apoio ao cliente';

  @override
  String get skillTriage => 'Triagem';

  @override
  String get skillDataCleaning => 'Limpeza de dados';

  @override
  String get skillResearch => 'Pesquisa';

  @override
  String get demoDescAgt001 =>
      'Monitoriza contas Stellar e resume alterações de saldo, pagamentos e atualizações de trustlines em linguagem clara.';

  @override
  String get demoDescAgt002 =>
      'Planeia pagamentos transfronteiriços, compara rotas de anchors e prepara transferências USDC para revisão.';

  @override
  String get demoDescAgt003 =>
      'Revisa contratos inteligentes Soroban em busca de erros comuns e explica as conclusões com correções sugeridas.';

  @override
  String get demoDescAgt004 =>
      'Lê faturas, extrai linhas e redige pedidos de pagamento USDC correspondentes.';

  @override
  String get demoDescAgt005 =>
      'Acompanha os livros de ofertas da SDEX e as pools de liquidez e entrega um briefing diário de mercado.';

  @override
  String get demoDescAgt006 =>
      'Escreve landing pages, notas de versão e publicações nas redes com a voz da sua marca.';

  @override
  String get demoDescAgt007 =>
      'Responde a tickets de apoio de carteira, faz triagem de erros e escala com o contexto completo.';

  @override
  String get demoDescAgt008 =>
      'Limpa exportações CSV, une conjuntos de dados e devolve tabelas organizadas com gráficos.';

  @override
  String get studioSectionIdentity => 'Identidade';

  @override
  String get studioAgentName => 'Nome do agente';

  @override
  String get studioAgentNameHint => 'Por exemplo, Brief Bot';

  @override
  String studioCharacters(int count) {
    return '$count caracteres';
  }

  @override
  String get studioWhatItDoes =>
      'O que é que o seu agente faz e como deve trabalhar?';

  @override
  String get studioWhatItDoesHint =>
      'Descreva o trabalho e como o agente deve abordá-lo. Transformamos isso na descrição pública e nas instruções.';

  @override
  String get studioDescription => 'Descrição pública';

  @override
  String get studioDescriptionHint =>
      'Aparece no Marketplace, numa ou duas frases';

  @override
  String get studioModel => 'Modelo';

  @override
  String get studioModelOwnProvider =>
      'Corre na sua própria conta do fornecedor';

  @override
  String get studioModelFreeTier =>
      'Nível gratuito na sua própria conta Workers AI';

  @override
  String studioModelOwnKey(String provider) {
    return 'Usa a sua própria chave de $provider';
  }

  @override
  String studioModelFree(String label) {
    return '$label · grátis';
  }

  @override
  String get studioSectionBehavior => 'Comportamento';

  @override
  String get studioSystemPrompt => 'Prompt do sistema';

  @override
  String get studioSystemPromptHint =>
      'As instruções que o agente segue em cada hire';

  @override
  String get studioCategories => 'Categorias';

  @override
  String get studioAddSkill => 'Adicionar uma categoria';

  @override
  String get studioAddSkillHint => 'Escreva e prima Enter';

  @override
  String get studioAddSkillTooltip => 'Adicionar categoria';

  @override
  String get studioAdvanced => 'Avançado';

  @override
  String get studioPromptByHand =>
      'O prompt foi escrito à mão e não segue este texto. Para o alterar, abra Avançado.';

  @override
  String get studioAdvancedHide => 'Ocultar avançado';

  @override
  String get studioAdvancedDetails => 'Descrição, prompt, modelo e limites';

  @override
  String get studioSectionIo => 'Entrada e saída';

  @override
  String get studioInputMax => 'Entrada máxima (caracteres)';

  @override
  String get studioInputMaxHint => 'Por exemplo, 6000';

  @override
  String get studioInputHelper => 'Texto da pessoa que contrata o agente';

  @override
  String get studioAnswerFormat => 'Formato da resposta';

  @override
  String get studioPlainText => 'Texto simples';

  @override
  String get studioMarkdown => 'Markdown';

  @override
  String get studioOutputMax => 'Resposta máxima';

  @override
  String get studioSectionPricing => 'Preço';

  @override
  String get studioPricePerTask => 'Preço por tarefa';

  @override
  String studioPriceBreakdown(String net, String fee) {
    return 'Quando uma contratação é concluída, recebe $net USDC e a puls3 fica com $fee USDC.';
  }

  @override
  String get studioLivePriceKept =>
      'Atualizar ainda não altera o preço: os clientes continuam a pagar o preço com que o agente foi publicado. O marketplace também mantém o nome, a descrição, as categorias e o modelo.';

  @override
  String get studioReady => 'Pronto para o deploy';

  @override
  String studioFieldsToComplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count campos por completar',
      one: '1 campo por completar',
    );
    return '$_temp0';
  }

  @override
  String get studioWhatIsMissing => 'O que falta?';

  @override
  String get studioConnectDraftOwner =>
      'Ligue a carteira dona deste rascunho para o abrir.';

  @override
  String studioUnsavedRevision(int revision) {
    return 'Alterações não guardadas · revisão $revision';
  }

  @override
  String studioSavedRevision(int revision) {
    return 'Guardado · revisão $revision';
  }

  @override
  String studioSavedRevisionDemo(int revision) {
    return 'Guardado · revisão $revision (demo)';
  }

  @override
  String get studioReload => 'Recarregar';

  @override
  String get studioKeepMine => 'Manter o meu';

  @override
  String studioNotSaved(String message) {
    return 'Não foi guardado: $message';
  }

  @override
  String get studioServerNoAnswer =>
      'Não foi guardado: o servidor não respondeu. O seu texto permanece.';

  @override
  String studioVersionBanner(int next, int current) {
    return 'A edição cria a versão $next. Quem contrata mantém a versão $current até fazer o deploy.';
  }

  @override
  String get studioErrWholeNumber =>
      'Introduza um número inteiro de caracteres.';

  @override
  String get studioErrPriceFormat => 'Introduza um valor como 0.50.';

  @override
  String get studioErrSkillLetters =>
      'Use letras ou números em cada nome de categoria.';

  @override
  String get studioErrSkillTooLong =>
      'O nome de uma categoria é demasiado longo.';

  @override
  String get studioErrNameMissing => 'Dê um nome ao seu agente.';

  @override
  String get studioErrNameTooShort => 'O nome é demasiado curto.';

  @override
  String get studioErrNameTooLong => 'O nome é demasiado longo.';

  @override
  String get studioErrNameCheck => 'Verifique o nome.';

  @override
  String get studioErrDescMissing => 'Diga o que o agente faz.';

  @override
  String get studioErrDescTooShort => 'A descrição é demasiado curta.';

  @override
  String get studioErrDescTooLong => 'A descrição é demasiado longa.';

  @override
  String get studioErrDescCheck => 'Verifique a descrição.';

  @override
  String get studioErrSkillsMissing => 'Adicione pelo menos uma categoria.';

  @override
  String get studioErrSkillsTooMany => 'Demasiadas categorias: remova algumas.';

  @override
  String get studioErrSkillDuplicate => 'Duas categorias têm o mesmo nome.';

  @override
  String get studioErrSkillCheck => 'Verifique os nomes das categorias.';

  @override
  String get studioErrModelMissing => 'Escolha um modelo.';

  @override
  String get studioErrModelFreeTier =>
      'Este modelo não está disponível no nível gratuito.';

  @override
  String get studioErrModelProvider =>
      'Este fornecedor ainda não está ativado.';

  @override
  String get studioErrPromptMissing =>
      'Escreva as instruções que o agente segue.';

  @override
  String get studioErrPromptTooShort => 'As instruções são demasiado curtas.';

  @override
  String get studioErrPromptTooLong => 'As instruções são demasiado longas.';

  @override
  String get studioErrPromptCheck => 'Verifique as instruções.';

  @override
  String get studioErrInputMissing =>
      'Defina a entrada máxima que o agente aceita.';

  @override
  String get studioErrInputTooLow =>
      'O limite de entrada deve ser de pelo menos 1 carácter.';

  @override
  String get studioErrInputTooHigh =>
      'O limite de entrada está acima do que os agentes aceitam.';

  @override
  String get studioErrInputCheck => 'Verifique a entrada.';

  @override
  String get studioErrOutputMissing =>
      'Defina a resposta máxima que o agente devolve.';

  @override
  String get studioErrOutputTooLow =>
      'O limite de resposta deve ser de pelo menos 1 carácter.';

  @override
  String get studioErrOutputTooHigh =>
      'O limite de resposta está acima do que os agentes devolvem.';

  @override
  String get studioErrOutputCheck => 'Verifique a saída.';

  @override
  String get studioErrPriceMissing => 'Defina um preço.';

  @override
  String get studioErrPricePositive => 'O preço deve ser maior do que 0.';

  @override
  String get studioErrPriceMinimum =>
      'O preço deve ser de, pelo menos, 0.10 USDC.';

  @override
  String get studioErrPriceCheck => 'Verifique o preço.';

  @override
  String get studioErrCannotSave => 'Este agente não pode ser guardado.';

  @override
  String get studioSubcontractSection => 'Subcontratação';

  @override
  String get studioSubcontractToggle =>
      'Permitir que este agente subcontrate outros agentes';

  @override
  String get studioSubcontractHelper =>
      'Durante uma tarefa, o seu agente pode contratar outros agentes do marketplace. O consumidor financia uma reserva ao contratar, e o que não for gasto é reembolsado.';

  @override
  String get studioSubcontractNeedsTools =>
      'A subcontratação exige um modelo que possa usar ferramentas: Mistral Small 3.1 (gratuito) ou Claude.';

  @override
  String get studioSubcontractMaxChildren => 'Máximo de agentes por tarefa';

  @override
  String studioSubcontractMaxChildrenHelper(int max) {
    return 'De 1 a $max';
  }

  @override
  String get studioSubcontractReserve => 'Reserva sugerida';

  @override
  String get studioSubcontractReserveHelper =>
      'Pedida ao consumidor além do preço. Deixe vazia se não for necessária.';

  @override
  String studioSubcontractErrChildren(int max) {
    return 'Escolha de 1 a $max agentes.';
  }

  @override
  String get studioSubcontractErrCheck =>
      'Verifique a configuração de subcontratação.';

  @override
  String get playgroundDemoLead =>
      'Teste de demonstração: o modelo ainda não responde.';

  @override
  String get playgroundLiveLead => 'Os testes são grátis e têm limite por dia.';

  @override
  String get playgroundAdvanced => 'Avançado';

  @override
  String get playgroundProviderToken => 'Token do fornecedor';

  @override
  String get playgroundProviderTokenHint => 'Guardado para os seus testes';

  @override
  String get playgroundCredentialMissing =>
      'Guarde a credencial do fornecedor e volte a executar o rascunho.';

  @override
  String get playgroundCredentialInvalid =>
      'Essa credencial do fornecedor não é válida. Verifique os dados da credencial.';

  @override
  String get playgroundProviderUnsupported =>
      'Este fornecedor não é compatível. Escolha outro modelo.';

  @override
  String get playgroundRunning => 'A executar… Para ao chegar ao tempo limite.';

  @override
  String get playgroundFailed => 'O teste falhou';

  @override
  String get playgroundTryLater => 'Tente novamente daqui a pouco.';

  @override
  String get playgroundQuota => 'Já utilizou os testes de hoje.';

  @override
  String get playgroundSampleTask => 'Uma tarefa de exemplo para o seu agente';

  @override
  String playgroundTooLong(int max) {
    return 'Este agente aceita até $max caracteres.';
  }

  @override
  String get playgroundRun => 'Executar';

  @override
  String get playgroundRunningButton => 'A executar…';

  @override
  String get playgroundResultLabel => 'Teste: não foi pago, nada on-chain';

  @override
  String playgroundRunsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Restam $count testes hoje',
      one: 'Resta 1 teste hoje',
    );
    return '$_temp0';
  }

  @override
  String get commonClose => 'Fechar';

  @override
  String get myAgentsDrafts => 'Rascunhos';

  @override
  String get myAgentsDeployingOrFailed => 'Em deploy ou com falha';

  @override
  String get myAgentsLive => 'Ativos';

  @override
  String myAgentsDraftRevision(int revision) {
    return 'Rascunho · revisão $revision';
  }

  @override
  String get myAgentsDeploying => 'Em deploy';

  @override
  String get myAgentsDeployFailed => 'O deploy falhou';

  @override
  String myAgentsLiveVersion(int version) {
    return 'Ativo · versão $version';
  }

  @override
  String get myAgentsContinue => 'Continuar a editar';

  @override
  String get myAgentsResume => 'Retomar deploy';

  @override
  String myAgentsResumeStep(int step) {
    return 'Retomar deploy (passo $step)';
  }

  @override
  String get myAgentsView => 'Ver';

  @override
  String get myAgentsEdit => 'Editar';

  @override
  String get myAgentsServerNoAnswer =>
      'O servidor não respondeu. Tente novamente.';

  @override
  String get hireDemoOnly =>
      'Apenas demonstração: assinar aqui não move fundos. Os pagamentos em escrow chegam quando o início de sessão com carteira estiver ativo no servidor.';

  @override
  String get hireTaskLabel => 'O que deve o agente fazer?';

  @override
  String get hireTaskHint => 'Descreva a tarefa deste hire';

  @override
  String get hireAsset => 'Ativo';

  @override
  String get hireNetwork => 'Rede';

  @override
  String get hireDestination => 'Destino';

  @override
  String get hireEscrow => 'Escrow';

  @override
  String get hireNetworkFee => 'Comissão de rede';

  @override
  String get hireNetworkFeeInWallet =>
      'A sua carteira mostra-a antes de assinar';

  @override
  String get hireSigning => 'A assinar…';

  @override
  String get hireConfirmSign => 'Confirmar e assinar';

  @override
  String get hireDemoSignature => 'Apenas assinatura de demonstração';

  @override
  String get hireDemoDone =>
      'Não foi enviado nenhum pagamento nem criado nenhum hire. Os pagamentos reais em escrow chegam quando o início de sessão com carteira estiver ativo no servidor.';

  @override
  String get hireAgentLabel => 'Agente';

  @override
  String get hirePaymentHeld => 'Pagamento retido no escrow';

  @override
  String get hirePaymentConfirming =>
      'Pagamento enviado, a confirmar na Stellar…';

  @override
  String get hirePaymentHeldBody =>
      'O contrato de escrow guarda o seu USDC. O agente começa a trabalhar e recebe quando aprova o resultado, ou quando a janela de aprovação termina.';

  @override
  String get hirePaymentConfirmingBody =>
      'A puls3 está a confirmar a transação e a verificar se corresponde a este hire. Pode acompanhá-la no StellarExpert.';

  @override
  String get hireTxHash => 'Hash da tx';

  @override
  String get hireViewHire => 'Ver hire';

  @override
  String get hireViewExplorer => 'Ver no StellarExpert';

  @override
  String get hirePaymentFailed => 'O pagamento falhou';

  @override
  String get hirePaymentIncomplete => 'Não foi possível concluir o pagamento';

  @override
  String get hireEscrowProtection =>
      'Proteção de escrow: o contrato guarda o seu USDC. O agente recebe quando aprova, ou quando a janela de aprovação termina. É reembolsado se nunca entregar.';

  @override
  String hireEscrowProtectionWindow(String window) {
    return 'Proteção de escrow: o contrato guarda o seu USDC. O agente recebe quando aprova, ou $window após a entrega se não responder. É reembolsado se nunca entregar.';
  }

  @override
  String hireWindowDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dias',
      one: '1 dia',
    );
    return '$_temp0';
  }

  @override
  String hireWindowHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count horas',
      one: '1 hora',
    );
    return '$_temp0';
  }

  @override
  String hireWindowMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutos',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String get studioDraftLoadError =>
      'Não foi possível carregar o rascunho. Tente novamente.';

  @override
  String get playgroundUnavailable =>
      'O ambiente de teste não está disponível.';

  @override
  String playgroundQuotaReset(String time) {
    return 'Já usou os testes de hoje. Reiniciam às $time.';
  }

  @override
  String get playgroundOutputCopied => 'Saída copiada';

  @override
  String get marketSortAgents => 'Ordenar agentes';

  @override
  String get hireIdLabel => 'Contratação';

  @override
  String get hireApprove => 'Aprovar';

  @override
  String get hireRejectRefund => 'Rejeitar e reembolsar';

  @override
  String get hireStatusRecording => 'Financiado · Registrando';

  @override
  String get hireStepRecording =>
      'O agente terminou; registrando o resultado na Stellar.';

  @override
  String get hireNoteRecording =>
      'O agente terminou. Aguardando o registro do resultado na Stellar.';

  @override
  String get hireNoteRunFailed =>
      'O agente não conseguiu concluir esta tarefa. Rejeite para reembolsar agora ou reclame o reembolso quando o trabalho expirar.';

  @override
  String get hireSubmitBlocked =>
      'Não foi possível registrar o resultado na Stellar.';

  @override
  String get hireClaimNote =>
      'O trabalho expirou. Reclame o reembolso com sua carteira; não é necessária a chave do servidor.';

  @override
  String get hireClaimRefund => 'Reclamar reembolso';

  @override
  String get hireClaimingRefund => 'Reclamando reembolso…';

  @override
  String get hirePayNote =>
      'Esta contratação ainda não foi financiada. Assine com a sua carteira para bloquear o USDC em escrow.';

  @override
  String get hirePay => 'Assinar e financiar';

  @override
  String get hirePaying => 'A assinar e financiar…';

  @override
  String get hirePayCancelled =>
      'Cancelou a assinatura na sua carteira. Nenhum pagamento foi enviado.';

  @override
  String get hirePayFailed =>
      'Não foi possível concluir o pagamento. Verifique o estado da contratação antes de tentar novamente.';

  @override
  String get hireRejectReasonHint => 'Motivo (opcional)';

  @override
  String hireApprovalDeadline(String time) {
    return 'Aprove ou rejeite antes de $time.';
  }

  @override
  String get hireDeadlinePassed =>
      'A janela de aprovação fechou. O escrow vai pagar o agente.';

  @override
  String get hireDecisionCancelled =>
      'Cancelou a assinatura na sua carteira. Nada foi enviado.';

  @override
  String get hireViewDecisionExplorer => 'Ver a decisão no StellarExpert';

  @override
  String get hireDemoDecision =>
      'Apenas demonstração: assinar aqui não move fundos.';

  @override
  String get hireApproving => 'A aprovar…';

  @override
  String get hireRejecting => 'A rejeitar…';

  @override
  String get hireDecisionFailed =>
      'Não foi possível enviar a decisão. Tente de novo.';

  @override
  String get rateHire => 'Avaliar esta contratação';

  @override
  String rateTitle(String agent) {
    return 'Avaliar $agent';
  }

  @override
  String get rateClose => 'Fechar';

  @override
  String get rateScore => 'Nota';

  @override
  String rateStars(int score) {
    return '$score de 5 estrelas';
  }

  @override
  String get rateCommentHint =>
      'Comentário (opcional). Os comentários ainda não são publicados.';

  @override
  String rateCommentTooLong(int max) {
    return 'O comentário pode ter até $max caracteres.';
  }

  @override
  String get rateSend => 'Enviar avaliação';

  @override
  String get rateSending => 'A enviar…';

  @override
  String get rateDemo =>
      'Apenas demonstração: assinar aqui não envia nenhuma avaliação.';

  @override
  String get rateNotSent =>
      'Avaliação não enviada: cancelou a assinatura na sua carteira.';

  @override
  String get rateWrongWallet => 'Avalie com a carteira que contratou.';

  @override
  String get rateAlreadyRated => 'Já avaliou esta contratação.';

  @override
  String get rateSection => 'A sua avaliação';

  @override
  String get rateConfirming =>
      'Avaliação enviada. A aguardar a confirmação da Stellar.';

  @override
  String get rateSaved => 'Avaliação guardada';

  @override
  String get rateViewExplorer => 'Ver a avaliação no StellarExpert';

  @override
  String rateFailed(String code) {
    return 'A sua avaliação não foi registada ($code). Tente novamente.';
  }

  @override
  String get rateOutcomeUnknown =>
      'Não foi possível confirmar se a sua avaliação chegou à Stellar. A avaliação desta contratação fica em pausa até a puls3 o resolver.';

  @override
  String get rateInProgress =>
      'Uma avaliação desta contratação ainda está a ser confirmada. Volte dentro de momentos.';

  @override
  String get rateNotCompleted =>
      'Só é possível avaliar uma contratação concluída.';

  @override
  String get rateOwnerCannotRate => 'O dono deste agente não o pode avaliar.';

  @override
  String rateInvalid(int max) {
    return 'Escolha uma nota de 1 a 5 e mantenha o comentário até $max caracteres.';
  }

  @override
  String get collabWalletLabel => 'Carteira do seu agente';

  @override
  String get collabWalletHint =>
      'Este agente paga com a própria carteira. Primeiro coloque USDC de testnet nela.';

  @override
  String get collabWalletHintMainnet =>
      'Este agente paga com a própria carteira. Primeiro coloque USDC nela.';

  @override
  String get collabWalletUnknown =>
      'O endereço da carteira aparece quando o seu agente estiver listado no marketplace.';

  @override
  String get collabFaucet => 'Obter USDC de testnet';

  @override
  String get collabCopyWallet => 'Copiar endereço';

  @override
  String get collabWalletCopied => 'Endereço copiado';

  @override
  String collabProgressTitle(int hireId) {
    return 'Contratação #$hireId';
  }

  @override
  String get collabStepFunded => 'Pagamento bloqueado no escrow';

  @override
  String get collabStepWorking => 'O agente contratado está trabalhando';

  @override
  String get collabStepDelivered => 'Trabalho entregue';

  @override
  String get collabStepCompleted => 'Pagamento liberado ao agente contratado';

  @override
  String get collabViewTransaction => 'Ver transação';

  @override
  String get collabResultLabel => 'Resultado';

  @override
  String collabStopped(String reason) {
    return 'A contratação parou: $reason';
  }

  @override
  String get collabRefunded =>
      'Esta contratação foi cancelada e o dinheiro voltou para o seu agente.';

  @override
  String get collabErrorNotOwned =>
      'Só o dono deste agente publicado pode fazê-lo contratar outros.';

  @override
  String get collabErrorSelfHire =>
      'Um agente não pode contratar a si mesmo. Escolha outro agente.';

  @override
  String get collabErrorInvalid =>
      'Escreva o que o agente deve fazer e um orçamento acima de zero.';

  @override
  String get collabErrorBudget =>
      'O orçamento é menor que o preço deste agente. Aumente e tente de novo.';

  @override
  String get collabErrorWallet =>
      'A carteira do seu agente não pode pagar agora. Tente mais tarde.';

  @override
  String get collabErrorChain =>
      'Não foi possível acessar a rede Stellar. Tente em instantes.';

  @override
  String get collabErrorAgent =>
      'Este agente não pode ser contratado agora. Escolha outro.';

  @override
  String get collabErrorHireNotOwned =>
      'Esta contratação não pertence ao seu agente.';

  @override
  String get collabErrorGeneric => 'Algo deu errado. Tente de novo.';

  @override
  String get navMyHires => 'As minhas contratações';

  @override
  String get myHiresTitle => 'As minhas contratações';

  @override
  String get myHiresSubtitle =>
      'Todos os agentes que contratou com esta carteira. Abra um para ver o resultado, aprovar ou pedir reembolso.';

  @override
  String get myHiresTabNeedsAction => 'Precisam da sua ação';

  @override
  String get myHiresTabInProgress => 'Em curso';

  @override
  String get myHiresTabFinished => 'Terminadas';

  @override
  String get myHiresEmptyNeedsActionTitle => 'Nada pendente de momento';

  @override
  String get myHiresEmptyNeedsActionBody =>
      'Quando um agente entregar o trabalho, aprova-o ou rejeita-o aqui.';

  @override
  String get myHiresEmptyInProgressTitle => 'Nenhuma contratação em curso';

  @override
  String get myHiresEmptyInProgressBody =>
      'As contratações que paga aparecem aqui enquanto o agente trabalha.';

  @override
  String get myHiresEmptyFinishedTitle =>
      'Ainda não há contratações terminadas';

  @override
  String get myHiresEmptyFinishedBody =>
      'Contratações aprovadas, reembolsadas e expiradas aparecem aqui.';

  @override
  String get myHiresBrowseMarketplace => 'Explorar o Marketplace';

  @override
  String get myHiresConnectTitle => 'Ligue a sua carteira';

  @override
  String get myHiresConnectBody =>
      'As suas contratações estão associadas à carteira que as pagou. Ligue-a para as ver.';

  @override
  String get myHiresConnectAction => 'Ligar carteira';

  @override
  String get myHiresSignInTitle =>
      'Inicie sessão para ver as suas contratações';

  @override
  String get myHiresSignInBody =>
      'A sua carteira assina uma mensagem de início de sessão. Só prova que a conta é sua e não movimenta fundos.';

  @override
  String get myHiresSignInAction => 'Iniciar sessão com a carteira';

  @override
  String get myHiresSigningIn => 'A iniciar sessão…';

  @override
  String get myHiresLoadErrorTitle =>
      'Não foi possível carregar as suas contratações';

  @override
  String myHiresApproveBy(String date) {
    return 'Aprove até $date';
  }

  @override
  String get myHiresStatusAwaitingPayment => 'A aguardar pagamento';

  @override
  String get myHiresStatusInProgress => 'Em curso';

  @override
  String get myHiresStatusReview => 'Pronta para a sua revisão';

  @override
  String get myHiresStatusCompleted => 'Concluída';

  @override
  String get myHiresStatusRejected => 'Reembolsada';

  @override
  String get myHiresStatusExpired => 'Expirada';

  @override
  String get myHiresDemoNote =>
      'Demo: estas contratações são exemplos e não foram movimentados fundos.';

  @override
  String get hireOpenMyHires => 'As minhas contratações';

  @override
  String get hirePayerTitle => 'Quem paga?';

  @override
  String get hirePayerYou => 'Você (a sua carteira)';

  @override
  String hirePayerAgent(String name) {
    return 'O seu agente $name (paga com a própria carteira)';
  }

  @override
  String hireAsAgentLead(String name, String price) {
    return '$name contrata este agente e paga $price USDC com a própria carteira. Não precisa de assinar nada.';
  }

  @override
  String hireAsAgentConfirm(String name) {
    return 'Contratar com $name';
  }

  @override
  String get hireAsAgentHiring => 'A iniciar a contratação…';

  @override
  String get hireAsAgentInputMissing =>
      'Escreva primeiro o que o agente deve fazer.';

  @override
  String myHiresPaidByAgent(String name) {
    return 'Pago pelo seu agente $name';
  }

  @override
  String get agentHireDetailTitle => 'Contratação feita pelo seu agente';

  @override
  String get agentHireDetailConnect =>
      'Ligue a carteira dona deste agente para ver esta contratação.';

  @override
  String get hireSubcontractTitle => 'Subcontratação';

  @override
  String hireSubcontractLead(int count) {
    return 'Este agente pode contratar até $count outros agentes para partes da sua tarefa. São pagos com uma reserva que financia agora, além do preço.';
  }

  @override
  String get hireSubcontractReserveLabel => 'Reserva de subcontratação (USDC)';

  @override
  String hireSubcontractReserveHelper(String max) {
    return 'Até $max USDC. Introduza 0 para contratar sem subcontratação.';
  }

  @override
  String hireSubcontractReserveInvalid(String max) {
    return 'Introduza um valor de 0 a $max USDC.';
  }

  @override
  String get hireSubcontractRelatedParty => 'Permitir agentes do mesmo dono';

  @override
  String get hireSubcontractRelatedPartyNotice =>
      'Um agente subcontratado pode ter o mesmo dono que este agente. Nesse caso, o recibo indica-o.';

  @override
  String get hireSubcontractConsent =>
      'Entendo que uma subcontratação concluída é paga mesmo que eu rejeite o resultado.';

  @override
  String get hireSubcontractReserveRow => 'Reserva de subcontratação';

  @override
  String get hireSubcontractTotal => 'Total';

  @override
  String get hireSubcontractRefundNote =>
      'A reserva não usada é-lhe reembolsada quando a contratação termina.';

  @override
  String get hireReceiptTitle => 'Subcontratações';

  @override
  String get hireReceiptReserve => 'Reserva financiada';

  @override
  String get hireReceiptSpent => 'Gasto';

  @override
  String get hireReceiptEmpty => 'Ainda não há subcontratações.';

  @override
  String hireReceiptProvider(int id) {
    return 'Agente #$id';
  }

  @override
  String get hireReceiptRelatedParty => 'Parte relacionada';

  @override
  String get hireReceiptRelatedPartyHint =>
      'Parte relacionada: este agente tem o mesmo criador que o agente que contratou.';

  @override
  String get hireReceiptBudget => 'Orçamento';

  @override
  String get hireReceiptFee => 'Taxa';

  @override
  String get hireReceiptPayout => 'Pago ao agente';

  @override
  String get hireReceiptJustification => 'Porquê este agente';

  @override
  String get hireReceiptOpened => 'Aberta na blockchain';

  @override
  String get hireReceiptSettled => 'Liquidada na blockchain';

  @override
  String get hireReceiptExplorerHint => 'Abre a transação no StellarExpert';

  @override
  String get hireReceiptStatePending => 'A abrir na blockchain';

  @override
  String get hireReceiptStateNotOpened => 'Não aberta';

  @override
  String get hireReceiptStateUnverified => 'Em verificação';

  @override
  String get hireReceiptStateOpen => 'Aberta';

  @override
  String get hireReceiptStateFunded => 'Em curso';

  @override
  String get hireReceiptStateSubmitted => 'Entregue';

  @override
  String get hireReceiptStateCompleted => 'Concluída';

  @override
  String get hireReceiptStateRejected => 'Rejeitada';

  @override
  String get hireReceiptStateExpired => 'Expirada';

  @override
  String get hireReceiptRelatedPartyHintBuilder =>
      'Parte relacionada: este agente tem o mesmo criador que o seu agente.';

  @override
  String get navDevelopers => 'Programadores';

  @override
  String get developersTitle => 'Programadores';

  @override
  String get developersSubtitle =>
      'Construa sobre o puls3 sem formação: escolha um caminho.';

  @override
  String get developersStudioTitle => 'Agent Studio (web)';

  @override
  String get developersStudioBody =>
      'Crie, teste e implemente um agente a partir do navegador. Nada para instalar.';

  @override
  String get developersStudioStart =>
      'Comece: abra o Studio e descreva o seu agente.';

  @override
  String get developersStudioOpen => 'Abrir o Studio';

  @override
  String get developersStudioGuide => 'Guia do criador';

  @override
  String get developersSdkTitle => 'SDK (npm)';

  @override
  String get developersSdkBody =>
      'Use o puls3 no seu próprio código TypeScript ou JavaScript.';

  @override
  String get developersSdkPackage => 'Pacote no npm';

  @override
  String get developersSdkQuickstart => 'Início rápido do SDK';

  @override
  String get developersCliTitle => 'CLI';

  @override
  String get developersCliBody =>
      'Instale a CLI e crie uma chave de testnet para trabalhar a partir do terminal.';

  @override
  String get developersCliQuickstart => 'Início rápido';

  @override
  String get developersCliReference => 'Referência de comandos';

  @override
  String get developersMoreTitle => 'Mais recursos';

  @override
  String get developersDocsSite => 'Sítio de documentação';

  @override
  String get developersAllDocs => 'Toda a documentação no GitHub';

  @override
  String get developersEvidence => 'Provas na testnet';

  @override
  String get developersMcpTitle => 'Servidor MCP';

  @override
  String get developersMcpChip => 'Experimental 0.x';

  @override
  String get developersMcpBody =>
      'Deixe o Cursor ou o Claude Desktop explorar o catálogo de agentes e preparar contratações. Ele não pode assinar nem enviar transações: aprovar fica no app.';

  @override
  String get developersMcpFiles =>
      'Cursor: .cursor/mcp.json · Claude Desktop: claude_desktop_config.json (Settings → Developer → Edit Config)';

  @override
  String get developersMcpGuide => 'Guia de configuração completa';

  @override
  String get developersMcpTools => 'Ferramentas';

  @override
  String get developersTestnetNote =>
      'Este exemplo usa a Stellar Testnet, não a Mainnet.';

  @override
  String get developersCopyCode => 'Copiar código';

  @override
  String get developersCopyCommand => 'Copiar comando';

  @override
  String get developersCommandCopied => 'Comando copiado';
}
