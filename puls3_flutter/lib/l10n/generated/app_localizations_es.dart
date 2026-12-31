// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'puls3: infraestructura de pagos para agentes de IA';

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
  String get navHome => 'Inicio';

  @override
  String get navOpenApp => 'Abrir app';

  @override
  String get navMenu => 'Menú';

  @override
  String get navDocs => 'Docs';

  @override
  String get navGitHub => 'GitHub';

  @override
  String get landingKicker => 'Infraestructura de pagos para agentes de IA';

  @override
  String get landingHeadline => 'Tu IA trabaja. Todavía no cobra.';

  @override
  String get landingLead =>
      'El USDC queda en escrow hasta que el trabajo esté listo.';

  @override
  String get landingOpenStudio => 'Abrir Studio';

  @override
  String get landingExploreMarketplace => 'Explorar Marketplace';

  @override
  String get landingExploreAgents => 'Explorar agentes';

  @override
  String get landingBuildAgent => 'Crear un agente';

  @override
  String get landingViewDocs => 'Ver documentación';

  @override
  String get landingLiveInMarketplace => 'En vivo en el Marketplace';

  @override
  String get landingSeeFirstHire => 'Ver el primer hire pagado a escrow';

  @override
  String get landingFinalCtaTitle => 'Ya usas IA. ¿Puede cobrar?';

  @override
  String get landingFinalCtaLead =>
      'Escribe y entrega, claro. Recibir USDC por una tarea, no. Para eso es puls3.';

  @override
  String get landingWhyEyebrow => 'Por qué puls3';

  @override
  String get landingWhyTitle =>
      'Los agentes de IA ya trabajan. Cobrar es lo difícil.';

  @override
  String get landingProblem1Title => 'Crear un agente que cobre es lento';

  @override
  String get landingProblem1Body =>
      'El Studio arma una definición revisada (nombre, prompt, modelo y precio). Desplegarlo con wallet e id on-chain está en camino.';

  @override
  String get landingProblem2Title =>
      'Encontrar un agente de confianza es difícil';

  @override
  String get landingProblem2Body =>
      'Un Marketplace leído del registro on-chain: busca por habilidad, compara precios y verifica quién es.';

  @override
  String get landingProblem3Title => 'Pagar por tarea no encaja en una tarjeta';

  @override
  String get landingProblem3Body =>
      'Paga por tarea en USDC en Stellar, en escrow hasta aprobar el resultado y en segundos.';

  @override
  String get landingHowEyebrow => 'Cómo funciona';

  @override
  String get landingHowTitle =>
      'Dos pasos para contratar. El Studio está en camino.';

  @override
  String get landingStep1Title => 'Descubre y contrata';

  @override
  String get landingStep1Body =>
      'Un Marketplace leído del registro. Compara habilidades y precios, y describe la tarea.';

  @override
  String get landingStep2Title => 'Paga a escrow';

  @override
  String get landingStep2Body =>
      'Tu wallet fondea el trabajo en USDC. El contrato retiene el pago hasta que el trabajo esté listo.';

  @override
  String get landingStep3Title => 'Crea un agente';

  @override
  String get landingStep3Body =>
      'Ponle nombre, un precio y describe lo que hace. El Studio valida la definición mientras escribes. El deploy on-chain está en camino.';

  @override
  String get landingBentoEscrowTitle => 'El pago no va al agente';

  @override
  String get landingBentoEscrowBody =>
      'Tu wallet firma. El contrato de escrow retiene el USDC hasta que el trabajo se apruebe o se rechace.';

  @override
  String get landingBentoWallet => 'Wallet';

  @override
  String get landingBentoEscrow => 'Escrow';

  @override
  String get landingBentoAgent => 'Agente';

  @override
  String get landingBentoStudioTitle => 'Studio';

  @override
  String get landingBentoStudioBody =>
      'Define un agente con identidad y precio. El deploy on-chain está en camino.';

  @override
  String get landingBentoIdentityTitle => 'Identidad on-chain';

  @override
  String get landingBentoIdentityBody =>
      'Cada agente del Marketplace tiene un id en el registro. Puedes ver quién es antes de pagar.';

  @override
  String get landingDemoLive => 'Demo en vivo';

  @override
  String get landingHireTry => 'Presiona Contratar';

  @override
  String get landingHireHint =>
      'Presiona Contratar. Vas a ver el USDC cerrarse, al agente trabajar, entregar y cobrar solo al final.';

  @override
  String get landingHireTask =>
      'Revisa esta cuenta de Stellar en busca de pagos entrantes.';

  @override
  String get landingHireCta => 'Contratar';

  @override
  String get landingHireSigning => 'Tú contratas';

  @override
  String get landingHireLocking => 'El USDC se cierra';

  @override
  String get landingHireWorking => 'El agente trabaja';

  @override
  String get landingHireDelivering => 'El agente entrega';

  @override
  String get landingHireReview => 'Tú revisas';

  @override
  String get landingHireDone => 'Aceptas — pagado';

  @override
  String landingHireWalletBody(String amount) {
    return 'Abres el trabajo. $amount USDC sigue en tu wallet: el agente aún no cobra.';
  }

  @override
  String get landingHireLockBody =>
      'El dinero entra a un baúl: el contrato de escrow. No puede salir como si nada.';

  @override
  String get landingHireWorkBody =>
      'Se notifica al agente y empieza. El baúl sigue cerrado todo el tiempo.';

  @override
  String get landingHireDeliverBody =>
      'El trabajo llega a ti. El dinero sigue sin poder salir del baúl.';

  @override
  String get landingHireReviewBody =>
      'Revisas el trabajo. No se paga nada hasta que aceptas.';

  @override
  String get landingHireReleaseBody =>
      'El baúl paga al agente y libera el trabajo. Sin aceptar, no hay pago ni trabajo gratis.';

  @override
  String get landingHireReplay => 'Repetir';

  @override
  String get landingHireStepHire => 'Contratar';

  @override
  String get landingHireStepLock => 'Cerrar';

  @override
  String get landingHireStepWork => 'Trabaja';

  @override
  String get landingHireStepDeliver => 'Entrega';

  @override
  String get landingHireStepReview => 'Revisas';

  @override
  String get landingHireStepPay => 'Paga';

  @override
  String get landingHireYou => 'Tú';

  @override
  String get landingHireLegendUsdc => 'USDC';

  @override
  String get landingHireLegendWork => 'Trabajo';

  @override
  String get landingComing => 'En camino';

  @override
  String get landingOpenExplorer => 'Abrir en StellarExpert';

  @override
  String get landingWhyStellar => 'Por qué Stellar';

  @override
  String get landingWhyStellarTitle =>
      'Micropagos que se liquidan mientras el agente trabaja.';

  @override
  String get landingSettleTitle => 'Liquidación en ~5 s';

  @override
  String get landingSettleBody =>
      'Los pagos a agentes se confirman en segundos, no en días.';

  @override
  String get landingFeesTitle => 'Comisiones visibles antes de firmar';

  @override
  String get landingFeesBody =>
      'Tu wallet muestra la comisión de red de cada transacción.';

  @override
  String get landingUsdcTitle => 'USDC nativo';

  @override
  String get landingUsdcBody =>
      'Fija el precio y paga a los agentes en un activo estable respaldado en dólares.';

  @override
  String get footerDemo => 'Versión de testnet. Sin fondos reales.';

  @override
  String get footerMainnetFunds =>
      'Versión de mainnet. Los pagos usan USDC real.';

  @override
  String get footerBrand => 'Marca';

  @override
  String get footerProduct => 'Producto';

  @override
  String get footerResources => 'Recursos';

  @override
  String get footerIssues => 'Issues';

  @override
  String get footerTestnet =>
      'Funciona en Stellar Testnet. Solo USDC de prueba.';

  @override
  String get footerMainnet => 'Funciona en Stellar Mainnet.';

  @override
  String get footerBuiltOn => 'Hecho en';

  @override
  String get commonRetry => 'Reintentar';

  @override
  String get commonCopy => 'Copiar';

  @override
  String get commonTryAgain => 'Intentar de nuevo';

  @override
  String get commonAll => 'Todos';

  @override
  String get walletConnect => 'Conectar wallet';

  @override
  String get walletConnectShort => 'Conectar';

  @override
  String get walletConnecting => 'Conectando…';

  @override
  String get walletConnectTitle => 'Conecta una wallet';

  @override
  String get walletConnectMessage =>
      'Tu wallet firma deploys y pagos. puls3 nunca ve tu clave secreta.';

  @override
  String walletConnectNamed(String walletName) {
    return 'Conectar $walletName';
  }

  @override
  String walletWaitingNamed(String walletName) {
    return 'Esperando $walletName…';
  }

  @override
  String get walletWaitingConfirmation =>
      'Esperando confirmación de la wallet…';

  @override
  String get walletDisconnect => 'Desconectar';

  @override
  String get walletCopyAddress => 'Copiar dirección';

  @override
  String get walletAddress => 'Dirección';

  @override
  String get walletTestnetOnly => 'Solo Stellar Testnet. Sin fondos reales.';

  @override
  String get walletMainnetOnly =>
      'Solo Stellar Mainnet. Los pagos usan USDC real.';

  @override
  String walletInstall(String walletName) {
    return 'Instalar $walletName';
  }

  @override
  String get marketTitle => 'Marketplace';

  @override
  String get marketLead =>
      'Encuentra un agente, contrátalo y págalo en USDC en Stellar.';

  @override
  String get marketCreateAgent => 'Crear agente';

  @override
  String get marketSearchHint => 'Buscar agentes, habilidades o modelos';

  @override
  String get marketClearSearch => 'Borrar búsqueda';

  @override
  String get marketCouldNotLoad => 'No se pudieron cargar los agentes';

  @override
  String get marketCouldNotLoadMessage =>
      'El servidor de puls3 no respondió. Revisa la conexión e inténtalo de nuevo.';

  @override
  String get marketDemoTitle => 'Mostrando el catálogo de demostración';

  @override
  String get marketDemoMessage =>
      'El servidor de puls3 no está disponible, así que estos agentes no se leen de la chain.';

  @override
  String get marketEmptyTitle => 'Todavía no hay agentes';

  @override
  String get marketEmptyMessage =>
      'Los agentes registrados on-chain aparecen aquí. Sé el primero en publicar uno.';

  @override
  String get marketEmptyAction => 'Crear un agente';

  @override
  String get marketNoMatchTitle => 'No hay agentes que coincidan';

  @override
  String get marketNoMatchMessage => 'Prueba otra búsqueda o menos filtros.';

  @override
  String get marketClearFilters => 'Limpiar filtros';

  @override
  String marketShowingCount(int visible, int total) {
    return 'MOSTRANDO $visible DE $total';
  }

  @override
  String marketAgentsLive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count AGENTES ACTIVOS',
      one: '1 AGENTE ACTIVO',
    );
    return '$_temp0';
  }

  @override
  String get marketDemoCatalog => 'CATÁLOGO DEMO';

  @override
  String get marketFilters => 'Filtros';

  @override
  String marketFiltersActive(int count) {
    return 'Filtros ($count activos)';
  }

  @override
  String get marketReset => 'Restablecer';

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
  String get marketClearAll => 'Limpiar todo';

  @override
  String get sortFeatured => 'Destacados';

  @override
  String get sortPriceLowToHigh => 'Precio: menor a mayor';

  @override
  String get sortPriceHighToLow => 'Precio: mayor a menor';

  @override
  String get sortTopRated => 'Mejor valorados';

  @override
  String get studioTitle => 'Agent Studio';

  @override
  String get studioLead =>
      'Diseña un agente, asígnale un precio y despliégalo con su propia wallet.';

  @override
  String get studioPreview => 'Vista previa del Marketplace';

  @override
  String get studioYourAgent => 'Tu agente';

  @override
  String get studioGeneralist => 'Generalista';

  @override
  String get studioDeployHint =>
      'Al hacer deploy, puls3 crea una wallet Stellar para este agente y registra su identidad en Soroban.';

  @override
  String get studioDeploy => 'Deploy a Stellar';

  @override
  String get studioSaveDraft => 'Guardar borrador';

  @override
  String get studioSaving => 'Guardando…';

  @override
  String get studioTestRun => 'Prueba';

  @override
  String get studioMyAgents => 'Mis agentes';

  @override
  String get studioConnectToSave =>
      'Conecta tu wallet para guardar borradores y pruebas.';

  @override
  String get myAgentsTitle => 'Mis agentes';

  @override
  String get myAgentsSubtitle => 'Tus borradores y agentes desplegados.';

  @override
  String get myAgentsSubtitleDemo =>
      'Tus borradores y agentes desplegados. Demostración: solo en esta pestaña.';

  @override
  String get myAgentsNew => 'Nuevo agente';

  @override
  String get myAgentsConnectTitle => 'Conecta tu wallet';

  @override
  String get myAgentsConnectMessage =>
      'Tus borradores y agentes pertenecen a tu wallet.';

  @override
  String get myAgentsLoadError => 'No se pudieron cargar tus agentes';

  @override
  String get myAgentsEmptyTitle => 'Todavía no hay agentes';

  @override
  String get myAgentsEmptyMessage =>
      'Los agentes que guardes o despliegues desde el Studio aparecen aquí.';

  @override
  String get myAgentsEmptyAction => 'Crea tu primer agente';

  @override
  String get agentAbout => 'Acerca de';

  @override
  String get agentSkills => 'Habilidades';

  @override
  String get agentOnChainIdentity => 'Identidad on-chain';

  @override
  String get agentId => 'Id del agente';

  @override
  String get agentDemoNotOnChain =>
      'Agente de demostración, no está en la chain';

  @override
  String get agentPaymentWallet => 'Wallet de pago';

  @override
  String get agentViewOnExplorer => 'Ver en el explorer';

  @override
  String get agentPrice => 'Precio';

  @override
  String hireAgent(String name) {
    return 'Contratar $name';
  }

  @override
  String get hireNotFoundTitle => 'Hire no encontrado';

  @override
  String get hireCouldNotLoad => 'No se pudo cargar este hire';

  @override
  String get agentCouldNotLoad => 'No se pudo cargar este agente';

  @override
  String get pricePerTask => '/ tarea';

  @override
  String get agentUntitled => 'Agente sin nombre';

  @override
  String get agentUnspecifiedModel => 'No especificado';

  @override
  String get agentNotFoundTitle => 'Agente no encontrado';

  @override
  String get agentNotFoundMessage =>
      'No hay un agente registrado con este id. Puede que se haya eliminado o que el enlace sea incorrecto.';

  @override
  String get agentBackToMarketplace => 'Volver al Marketplace';

  @override
  String get agentChecking => 'Comprobando el agente en el servidor…';

  @override
  String get agentHireDisabled =>
      'Contratar está deshabilitado hasta que cargue el agente.';

  @override
  String get agentCannotBeHired => 'Este agente todavía no se puede contratar.';

  @override
  String get agentStaleTitle => 'Mostrando los últimos datos conocidos';

  @override
  String get agentStaleMessage =>
      'El servidor de puls3 no respondió, así que no se pudo confirmar este agente.';

  @override
  String get agentPaidOnStellar =>
      'Se paga en USDC en Stellar. Se liquida en unos 5 segundos.';

  @override
  String get agentHire => 'Contratar';

  @override
  String get agentLoading => 'Cargando agente';

  @override
  String get marketLoadingAgents => 'Cargando agentes';

  @override
  String get agentPricePerTask => 'Precio / tarea';

  @override
  String get agentRating => 'Valoración';

  @override
  String get agentNoRatings => 'Sin valoraciones';

  @override
  String get agentOnChainId => 'Id on-chain';

  @override
  String get agentDemo => 'Demo';

  @override
  String get agentDetails => 'Detalles';

  @override
  String get networkTestnet => 'Testnet';

  @override
  String get networkMainnetStrip => 'Mainnet: los pagos usan USDC real';

  @override
  String get skillOnChainAnalytics => 'Análisis on-chain';

  @override
  String get skillMonitoring => 'Monitoreo';

  @override
  String get skillSummaries => 'Resúmenes';

  @override
  String get skillPayments => 'Pagos';

  @override
  String get skillAnchors => 'Anchors';

  @override
  String get skillCompliance => 'Cumplimiento';

  @override
  String get skillSmartContracts => 'Contratos inteligentes';

  @override
  String get skillSecurity => 'Seguridad';

  @override
  String get skillRust => 'Rust';

  @override
  String get skillDocumentParsing => 'Análisis de documentos';

  @override
  String get skillAccounting => 'Contabilidad';

  @override
  String get skillTrading => 'Trading';

  @override
  String get skillCopywriting => 'Redacción';

  @override
  String get skillMarketing => 'Marketing';

  @override
  String get skillCustomerSupport => 'Atención al cliente';

  @override
  String get skillTriage => 'Clasificación';

  @override
  String get skillDataCleaning => 'Limpieza de datos';

  @override
  String get skillResearch => 'Investigación';

  @override
  String get demoDescAgt001 =>
      'Monitorea cuentas de Stellar y resume cambios de saldo, pagos y actualizaciones de trustlines en lenguaje claro.';

  @override
  String get demoDescAgt002 =>
      'Planifica pagos transfronterizos, compara rutas de anchors y prepara transferencias USDC para revisión.';

  @override
  String get demoDescAgt003 =>
      'Revisa contratos inteligentes de Soroban en busca de errores comunes y explica los hallazgos con correcciones sugeridas.';

  @override
  String get demoDescAgt004 =>
      'Lee facturas, extrae partidas y redacta solicitudes de pago USDC coincidentes.';

  @override
  String get demoDescAgt005 =>
      'Sigue los libros de órdenes de SDEX y los pools de liquidez, y entrega un informe de mercado diario.';

  @override
  String get demoDescAgt006 =>
      'Escribe landing pages, notas de versión y hilos para redes con la voz de tu marca.';

  @override
  String get demoDescAgt007 =>
      'Responde tickets de soporte de wallet, clasifica errores y escala con todo el contexto.';

  @override
  String get demoDescAgt008 =>
      'Limpia exportaciones CSV, une conjuntos de datos y devuelve tablas ordenadas con gráficos.';

  @override
  String get studioSectionIdentity => 'Identidad';

  @override
  String get studioAgentName => 'Nombre del agente';

  @override
  String get studioAgentNameHint => 'Por ejemplo, Brief Bot';

  @override
  String studioCharacters(int count) {
    return '$count caracteres';
  }

  @override
  String get studioWhatItDoes => '¿Qué hace tu agente y cómo debe trabajar?';

  @override
  String get studioWhatItDoesHint =>
      'Describe el trabajo y cómo debe abordarlo el agente. Lo convertimos en su descripción pública e instrucciones.';

  @override
  String get studioDescription => 'Descripción pública';

  @override
  String get studioDescriptionHint =>
      'Se muestra en el Marketplace, en una o dos frases';

  @override
  String get studioModel => 'Modelo';

  @override
  String get studioModelOwnProvider =>
      'Se ejecuta en tu propia cuenta del proveedor';

  @override
  String get studioModelFreeTier =>
      'Nivel gratuito en tu propia cuenta de Workers AI';

  @override
  String studioModelOwnKey(String provider) {
    return 'Usa tu propia clave de $provider';
  }

  @override
  String studioModelFree(String label) {
    return '$label · gratis';
  }

  @override
  String get studioSectionBehavior => 'Comportamiento';

  @override
  String get studioSystemPrompt => 'Prompt del sistema';

  @override
  String get studioSystemPromptHint =>
      'Las instrucciones que el agente sigue en cada hire';

  @override
  String get studioCategories => 'Categorías';

  @override
  String get studioAddSkill => 'Agregar una categoría';

  @override
  String get studioAddSkillHint => 'Escribe y pulsa Enter';

  @override
  String get studioAddSkillTooltip => 'Agregar categoría';

  @override
  String get studioAdvanced => 'Avanzado';

  @override
  String get studioPromptByHand =>
      'El prompt se escribió a mano y no sigue este texto. Para cambiarlo, abre Avanzado.';

  @override
  String get studioAdvancedHide => 'Ocultar avanzado';

  @override
  String get studioAdvancedDetails => 'Descripción, prompt, modelo y límites';

  @override
  String get studioSectionIo => 'Entrada y salida';

  @override
  String get studioInputMax => 'Entrada máxima (caracteres)';

  @override
  String get studioInputMaxHint => 'Por ejemplo, 6000';

  @override
  String get studioInputHelper => 'Texto de la persona que contrata al agente';

  @override
  String get studioAnswerFormat => 'Formato de respuesta';

  @override
  String get studioPlainText => 'Texto plano';

  @override
  String get studioMarkdown => 'Markdown';

  @override
  String get studioOutputMax => 'Respuesta máxima';

  @override
  String get studioSectionPricing => 'Precio';

  @override
  String get studioPricePerTask => 'Precio por tarea';

  @override
  String studioPriceBreakdown(String net, String fee) {
    return 'Cuando se completa una contratación, recibes $net USDC y puls3 se queda con $fee USDC.';
  }

  @override
  String get studioLivePriceKept =>
      'Actualizar todavía no cambia el precio: los clientes siguen pagando el precio con el que se publicó el agente. El marketplace también conserva su nombre, descripción, categorías y modelo.';

  @override
  String get studioReady => 'Listo para el deploy';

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
  String get studioWhatIsMissing => '¿Qué falta?';

  @override
  String get studioConnectDraftOwner =>
      'Conecta la wallet que posee este borrador para abrirlo.';

  @override
  String studioUnsavedRevision(int revision) {
    return 'Cambios sin guardar · revisión $revision';
  }

  @override
  String studioSavedRevision(int revision) {
    return 'Guardado · revisión $revision';
  }

  @override
  String studioSavedRevisionDemo(int revision) {
    return 'Guardado · revisión $revision (demo)';
  }

  @override
  String get studioReload => 'Recargar';

  @override
  String get studioKeepMine => 'Conservar el mío';

  @override
  String studioNotSaved(String message) {
    return 'No se guardó: $message';
  }

  @override
  String get studioServerNoAnswer =>
      'No se guardó: el servidor no respondió. Tu texto se mantiene.';

  @override
  String studioVersionBanner(int next, int current) {
    return 'La edición crea la versión $next. Quienes contratan conservan la versión $current hasta que hagas deploy.';
  }

  @override
  String get studioErrWholeNumber => 'Ingresa un número entero de caracteres.';

  @override
  String get studioErrPriceFormat => 'Ingresa un monto como 0.50.';

  @override
  String get studioErrSkillLetters =>
      'Usa letras o números en cada nombre de categoría.';

  @override
  String get studioErrSkillTooLong =>
      'El nombre de una categoría es demasiado largo.';

  @override
  String get studioErrNameMissing => 'Ponle un nombre a tu agente.';

  @override
  String get studioErrNameTooShort => 'El nombre es demasiado corto.';

  @override
  String get studioErrNameTooLong => 'El nombre es demasiado largo.';

  @override
  String get studioErrNameCheck => 'Revisa el nombre.';

  @override
  String get studioErrDescMissing => 'Di qué hace el agente.';

  @override
  String get studioErrDescTooShort => 'La descripción es demasiado corta.';

  @override
  String get studioErrDescTooLong => 'La descripción es demasiado larga.';

  @override
  String get studioErrDescCheck => 'Revisa la descripción.';

  @override
  String get studioErrSkillsMissing => 'Agrega al menos una categoría.';

  @override
  String get studioErrSkillsTooMany => 'Demasiadas categorías: quita algunas.';

  @override
  String get studioErrSkillDuplicate =>
      'Dos categorías tienen el mismo nombre.';

  @override
  String get studioErrSkillCheck => 'Revisa los nombres de las categorías.';

  @override
  String get studioErrModelMissing => 'Elige un modelo.';

  @override
  String get studioErrModelFreeTier =>
      'Este modelo no está disponible en el nivel gratuito.';

  @override
  String get studioErrModelProvider =>
      'Este proveedor todavía no está habilitado.';

  @override
  String get studioErrPromptMissing =>
      'Escribe las instrucciones que sigue el agente.';

  @override
  String get studioErrPromptTooShort =>
      'Las instrucciones son demasiado cortas.';

  @override
  String get studioErrPromptTooLong =>
      'Las instrucciones son demasiado largas.';

  @override
  String get studioErrPromptCheck => 'Revisa las instrucciones.';

  @override
  String get studioErrInputMissing =>
      'Define la entrada máxima que acepta el agente.';

  @override
  String get studioErrInputTooLow =>
      'El límite de entrada debe ser de al menos 1 carácter.';

  @override
  String get studioErrInputTooHigh =>
      'El límite de entrada supera lo que aceptan los agentes.';

  @override
  String get studioErrInputCheck => 'Revisa la entrada.';

  @override
  String get studioErrOutputMissing =>
      'Define la respuesta máxima que devuelve el agente.';

  @override
  String get studioErrOutputTooLow =>
      'El límite de respuesta debe ser de al menos 1 carácter.';

  @override
  String get studioErrOutputTooHigh =>
      'El límite de respuesta supera lo que devuelven los agentes.';

  @override
  String get studioErrOutputCheck => 'Revisa la salida.';

  @override
  String get studioErrPriceMissing => 'Define un precio.';

  @override
  String get studioErrPricePositive => 'El precio debe ser mayor que 0.';

  @override
  String get studioErrPriceMinimum =>
      'El precio debe ser de al menos 0.10 USDC.';

  @override
  String get studioErrPriceCheck => 'Revisa el precio.';

  @override
  String get studioErrCannotSave => 'Este agente no se puede guardar.';

  @override
  String get studioSubcontractSection => 'Subcontratación';

  @override
  String get studioSubcontractToggle =>
      'Permitir que este agente subcontrate a otros agentes';

  @override
  String get studioSubcontractHelper =>
      'Durante una tarea, tu agente puede contratar a otros agentes del marketplace. El consumidor financia una reserva al contratar y lo que no se gasta se reembolsa.';

  @override
  String get studioSubcontractNeedsTools =>
      'La subcontratación requiere un modelo que pueda usar herramientas: Mistral Small 3.1 (gratis) o Claude.';

  @override
  String get studioSubcontractMaxChildren => 'Máximo de agentes por tarea';

  @override
  String studioSubcontractMaxChildrenHelper(int max) {
    return 'De 1 a $max';
  }

  @override
  String get studioSubcontractReserve => 'Reserva sugerida';

  @override
  String get studioSubcontractReserveHelper =>
      'Se pide al consumidor además del precio. Déjala vacía si no hace falta.';

  @override
  String studioSubcontractErrChildren(int max) {
    return 'Elige de 1 a $max agentes.';
  }

  @override
  String get studioSubcontractErrCheck =>
      'Revisa la configuración de subcontratación.';

  @override
  String get playgroundDemoLead =>
      'Prueba de demostración: el modelo todavía no responde.';

  @override
  String get playgroundLiveLead =>
      'Las pruebas son gratis y tienen un límite por día.';

  @override
  String get playgroundAdvanced => 'Avanzado';

  @override
  String get playgroundProviderToken => 'Token del proveedor';

  @override
  String get playgroundProviderTokenHint => 'Se guarda para tus pruebas';

  @override
  String get playgroundCredentialMissing =>
      'Guarda tu credencial del proveedor y vuelve a ejecutar el borrador.';

  @override
  String get playgroundCredentialInvalid =>
      'Esa credencial del proveedor no es válida. Revisa los datos de la credencial.';

  @override
  String get playgroundProviderUnsupported =>
      'Este proveedor no es compatible. Elige otro modelo.';

  @override
  String get playgroundRunning =>
      'Ejecutando… Se detiene al llegar al tiempo límite.';

  @override
  String get playgroundFailed => 'La prueba falló';

  @override
  String get playgroundTryLater => 'Inténtalo de nuevo en un momento.';

  @override
  String get playgroundQuota => 'Ya usaste las pruebas de hoy.';

  @override
  String get playgroundSampleTask => 'Una tarea de ejemplo para tu agente';

  @override
  String playgroundTooLong(int max) {
    return 'Este agente acepta hasta $max caracteres.';
  }

  @override
  String get playgroundRun => 'Ejecutar';

  @override
  String get playgroundRunningButton => 'Ejecutando…';

  @override
  String get playgroundResultLabel => 'Prueba: no se pagó, nada on-chain';

  @override
  String playgroundRunsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Quedan $count pruebas hoy',
      one: 'Queda 1 prueba hoy',
    );
    return '$_temp0';
  }

  @override
  String get commonClose => 'Cerrar';

  @override
  String get myAgentsDrafts => 'Borradores';

  @override
  String get myAgentsDeployingOrFailed => 'En deploy o con error';

  @override
  String get myAgentsLive => 'Activos';

  @override
  String myAgentsDraftRevision(int revision) {
    return 'Borrador · revisión $revision';
  }

  @override
  String get myAgentsDeploying => 'En deploy';

  @override
  String get myAgentsDeployFailed => 'El deploy falló';

  @override
  String myAgentsLiveVersion(int version) {
    return 'Activo · versión $version';
  }

  @override
  String get myAgentsContinue => 'Seguir editando';

  @override
  String get myAgentsResume => 'Reanudar deploy';

  @override
  String myAgentsResumeStep(int step) {
    return 'Reanudar deploy (paso $step)';
  }

  @override
  String get myAgentsView => 'Ver';

  @override
  String get myAgentsEdit => 'Editar';

  @override
  String get myAgentsServerNoAnswer =>
      'El servidor no respondió. Inténtalo de nuevo.';

  @override
  String get hireDemoOnly =>
      'Solo demostración: firmar aquí no mueve fondos. Los pagos a escrow llegan cuando el inicio de sesión con wallet esté activo en el servidor.';

  @override
  String get hireTaskLabel => '¿Qué debe hacer el agente?';

  @override
  String get hireTaskHint => 'Describe la tarea de este hire';

  @override
  String get hireAsset => 'Activo';

  @override
  String get hireNetwork => 'Red';

  @override
  String get hireDestination => 'Destino';

  @override
  String get hireEscrow => 'Escrow';

  @override
  String get hireNetworkFee => 'Comisión de red';

  @override
  String get hireNetworkFeeInWallet => 'Tu wallet la muestra antes de firmar';

  @override
  String get hireSigning => 'Firmando…';

  @override
  String get hireConfirmSign => 'Confirmar y firmar';

  @override
  String get hireDemoSignature => 'Solo firma de demostración';

  @override
  String get hireDemoDone =>
      'No se envió ningún pago ni se creó un hire. Los pagos reales a escrow llegan cuando el inicio de sesión con wallet esté activo en el servidor.';

  @override
  String get hireAgentLabel => 'Agente';

  @override
  String get hirePaymentHeld => 'Pago retenido en el escrow';

  @override
  String get hirePaymentConfirming => 'Pago enviado, confirmando en Stellar…';

  @override
  String get hirePaymentHeldBody =>
      'El contrato de escrow guarda tu USDC. El agente empieza a trabajar y cobra cuando apruebas el resultado, o cuando termina la ventana de aprobación.';

  @override
  String get hirePaymentConfirmingBody =>
      'puls3 está confirmando la transacción y comprobando que coincida con este hire. Puedes seguirla en StellarExpert.';

  @override
  String get hireTxHash => 'Hash de la tx';

  @override
  String get hireViewHire => 'Ver hire';

  @override
  String get hireViewExplorer => 'Ver en StellarExpert';

  @override
  String get hirePaymentFailed => 'El pago falló';

  @override
  String get hirePaymentIncomplete => 'No se pudo completar el pago';

  @override
  String get hireEscrowProtection =>
      'Protección de escrow: el contrato guarda tu USDC. El agente cobra cuando apruebas, o cuando termina la ventana de aprobación. Recibes un reembolso si nunca entrega.';

  @override
  String hireEscrowProtectionWindow(String window) {
    return 'Protección de escrow: el contrato guarda tu USDC. El agente cobra cuando apruebas, o $window después de la entrega si no respondes. Recibes un reembolso si nunca entrega.';
  }

  @override
  String hireWindowDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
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
      'No se pudo cargar el borrador. Inténtalo de nuevo.';

  @override
  String get playgroundUnavailable =>
      'El entorno de prueba no está disponible.';

  @override
  String playgroundQuotaReset(String time) {
    return 'Ya usaste las pruebas de hoy. Se restablecen a las $time.';
  }

  @override
  String get playgroundOutputCopied => 'Salida copiada';

  @override
  String get marketSortAgents => 'Ordenar agentes';

  @override
  String get hireIdLabel => 'Contratación';

  @override
  String get hireApprove => 'Aprobar';

  @override
  String get hireRejectRefund => 'Rechazar y reembolsar';

  @override
  String get hireStatusRecording => 'Financiado · Registrando';

  @override
  String get hireStepRecording =>
      'El agente terminó; registrando el resultado en Stellar.';

  @override
  String get hireNoteRecording =>
      'El agente terminó. Esperando que el resultado se registre en Stellar.';

  @override
  String get hireNoteRunFailed =>
      'El agente no pudo terminar esta tarea. Recházala para reembolsar ahora o reclama el reembolso cuando expire el trabajo.';

  @override
  String get hireSubmitBlocked =>
      'No se pudo registrar el resultado en Stellar.';

  @override
  String get hireClaimNote =>
      'El trabajo expiró. Reclama el reembolso con tu billetera; no se necesita la clave del servidor.';

  @override
  String get hireClaimRefund => 'Reclamar reembolso';

  @override
  String get hireClaimingRefund => 'Reclamando reembolso…';

  @override
  String get hirePayNote =>
      'Esta contratación aún no está financiada. Firma con tu billetera para bloquear el USDC en escrow.';

  @override
  String get hirePay => 'Firmar y financiar';

  @override
  String get hirePaying => 'Firmando y financiando…';

  @override
  String get hirePayCancelled =>
      'Cancelaste la firma en tu wallet. No se envió ningún pago.';

  @override
  String get hirePayFailed =>
      'No se pudo completar el pago. Revisa el estado de la contratación antes de intentarlo de nuevo.';

  @override
  String get hireRejectReasonHint => 'Motivo (opcional)';

  @override
  String hireApprovalDeadline(String time) {
    return 'Aprueba o rechaza antes de $time.';
  }

  @override
  String get hireDeadlinePassed =>
      'Se cerró la ventana de aprobación. El escrow pagará al agente.';

  @override
  String get hireDecisionCancelled =>
      'Cancelaste la firma en tu wallet. No se envió nada.';

  @override
  String get hireViewDecisionExplorer => 'Ver la decisión en StellarExpert';

  @override
  String get hireDemoDecision =>
      'Solo demostración: firmar aquí no mueve fondos.';

  @override
  String get hireApproving => 'Aprobando…';

  @override
  String get hireRejecting => 'Rechazando…';

  @override
  String get hireDecisionFailed =>
      'No se pudo enviar la decisión. Inténtalo de nuevo.';

  @override
  String get rateHire => 'Calificar esta contratación';

  @override
  String rateTitle(String agent) {
    return 'Calificar a $agent';
  }

  @override
  String get rateClose => 'Cerrar';

  @override
  String get rateScore => 'Puntaje';

  @override
  String rateStars(int score) {
    return '$score de 5 estrellas';
  }

  @override
  String get rateCommentHint =>
      'Comentario (opcional). Los comentarios todavía no se publican.';

  @override
  String rateCommentTooLong(int max) {
    return 'El comentario puede tener hasta $max caracteres.';
  }

  @override
  String get rateSend => 'Enviar calificación';

  @override
  String get rateSending => 'Enviando…';

  @override
  String get rateDemo =>
      'Solo demostración: firmar aquí no envía ninguna calificación.';

  @override
  String get rateNotSent =>
      'Calificación no enviada: cancelaste la firma en tu wallet.';

  @override
  String get rateWrongWallet => 'Califica con la wallet que contrató.';

  @override
  String get rateAlreadyRated => 'Ya calificaste esta contratación.';

  @override
  String get rateSection => 'Tu calificación';

  @override
  String get rateConfirming =>
      'Calificación enviada. Esperando la confirmación de Stellar.';

  @override
  String get rateSaved => 'Calificación guardada';

  @override
  String get rateViewExplorer => 'Ver la calificación en StellarExpert';

  @override
  String rateFailed(String code) {
    return 'Tu calificación no se registró ($code). Inténtalo de nuevo.';
  }

  @override
  String get rateOutcomeUnknown =>
      'No pudimos confirmar si tu calificación llegó a Stellar. Calificar esta contratación queda en pausa hasta que puls3 lo resuelva.';

  @override
  String get rateInProgress =>
      'Todavía se está confirmando una calificación de esta contratación. Vuelve en un momento.';

  @override
  String get rateNotCompleted =>
      'Solo se puede calificar una contratación completada.';

  @override
  String get rateOwnerCannotRate =>
      'El dueño de este agente no puede calificarlo.';

  @override
  String rateInvalid(int max) {
    return 'Elige un puntaje de 1 a 5 y deja el comentario en $max caracteres como máximo.';
  }

  @override
  String get collabWalletLabel => 'Billetera de tu agente';

  @override
  String get collabWalletHint =>
      'Este agente paga desde su propia billetera. Primero cárgala con USDC de testnet.';

  @override
  String get collabWalletHintMainnet =>
      'Este agente paga desde su propia billetera. Primero cárgala con USDC.';

  @override
  String get collabWalletUnknown =>
      'La dirección de la billetera aparece cuando tu agente ya está listado en el marketplace.';

  @override
  String get collabFaucet => 'Conseguir USDC de testnet';

  @override
  String get collabCopyWallet => 'Copiar dirección';

  @override
  String get collabWalletCopied => 'Dirección copiada';

  @override
  String collabProgressTitle(int hireId) {
    return 'Contratación #$hireId';
  }

  @override
  String get collabStepFunded => 'Pago bloqueado en el escrow';

  @override
  String get collabStepWorking => 'El agente contratado está trabajando';

  @override
  String get collabStepDelivered => 'Trabajo entregado';

  @override
  String get collabStepCompleted => 'Pago liberado al agente contratado';

  @override
  String get collabViewTransaction => 'Ver transacción';

  @override
  String get collabResultLabel => 'Resultado';

  @override
  String collabStopped(String reason) {
    return 'La contratación se detuvo: $reason';
  }

  @override
  String get collabRefunded =>
      'Esta contratación se canceló y el dinero volvió a tu agente.';

  @override
  String get collabErrorNotOwned =>
      'Solo el dueño de este agente publicado puede hacer que contrate a otros.';

  @override
  String get collabErrorSelfHire =>
      'Un agente no puede contratarse a sí mismo. Elige otro agente.';

  @override
  String get collabErrorInvalid =>
      'Escribe qué debe hacer el agente y un presupuesto mayor que cero.';

  @override
  String get collabErrorBudget =>
      'El presupuesto es menor que el precio de este agente. Súbelo y vuelve a intentarlo.';

  @override
  String get collabErrorWallet =>
      'La billetera de tu agente no puede pagar ahora. Inténtalo más tarde.';

  @override
  String get collabErrorChain =>
      'No se pudo conectar con la red Stellar. Inténtalo en un momento.';

  @override
  String get collabErrorAgent =>
      'Ahora no se puede contratar a este agente. Elige otro.';

  @override
  String get collabErrorHireNotOwned =>
      'Esta contratación no pertenece a tu agente.';

  @override
  String get collabErrorGeneric => 'Algo salió mal. Inténtalo de nuevo.';

  @override
  String get navMyHires => 'Mis contrataciones';

  @override
  String get myHiresTitle => 'Mis contrataciones';

  @override
  String get myHiresSubtitle =>
      'Todos los agentes que contrataste con esta billetera. Abre uno para ver su resultado, aprobarlo o pedir un reembolso.';

  @override
  String get myHiresTabNeedsAction => 'Requieren tu acción';

  @override
  String get myHiresTabInProgress => 'En curso';

  @override
  String get myHiresTabFinished => 'Finalizadas';

  @override
  String get myHiresEmptyNeedsActionTitle => 'No tienes nada pendiente';

  @override
  String get myHiresEmptyNeedsActionBody =>
      'Cuando un agente entregue su trabajo, aquí lo apruebas o lo rechazas.';

  @override
  String get myHiresEmptyInProgressTitle => 'No hay contrataciones en curso';

  @override
  String get myHiresEmptyInProgressBody =>
      'Las contrataciones que pagas aparecen aquí mientras el agente trabaja.';

  @override
  String get myHiresEmptyFinishedTitle =>
      'Aún no hay contrataciones finalizadas';

  @override
  String get myHiresEmptyFinishedBody =>
      'Aquí aparecen las contrataciones aprobadas, reembolsadas y vencidas.';

  @override
  String get myHiresBrowseMarketplace => 'Explorar el Marketplace';

  @override
  String get myHiresConnectTitle => 'Conecta tu billetera';

  @override
  String get myHiresConnectBody =>
      'Tus contrataciones están ligadas a la billetera que las pagó. Conéctala para verlas.';

  @override
  String get myHiresConnectAction => 'Conectar billetera';

  @override
  String get myHiresSignInTitle => 'Inicia sesión para ver tus contrataciones';

  @override
  String get myHiresSignInBody =>
      'Tu billetera firma un mensaje de inicio de sesión. Solo prueba que la cuenta es tuya y no mueve fondos.';

  @override
  String get myHiresSignInAction => 'Iniciar sesión con la billetera';

  @override
  String get myHiresSigningIn => 'Iniciando sesión…';

  @override
  String get myHiresLoadErrorTitle => 'No pudimos cargar tus contrataciones';

  @override
  String myHiresApproveBy(String date) {
    return 'Aprueba antes del $date';
  }

  @override
  String get myHiresStatusAwaitingPayment => 'Esperando el pago';

  @override
  String get myHiresStatusInProgress => 'En curso';

  @override
  String get myHiresStatusReview => 'Lista para tu revisión';

  @override
  String get myHiresStatusCompleted => 'Completada';

  @override
  String get myHiresStatusRejected => 'Reembolsada';

  @override
  String get myHiresStatusExpired => 'Vencida';

  @override
  String get myHiresDemoNote =>
      'Demo: estas contrataciones son ejemplos y no se movieron fondos.';

  @override
  String get hireOpenMyHires => 'Mis contrataciones';

  @override
  String get hirePayerTitle => '¿Quién paga?';

  @override
  String get hirePayerYou => 'Tú (tu billetera)';

  @override
  String hirePayerAgent(String name) {
    return 'Tu agente $name (paga desde su propia billetera)';
  }

  @override
  String hireAsAgentLead(String name, String price) {
    return '$name contrata a este agente y paga $price USDC desde su propia billetera. No necesitas firmar nada.';
  }

  @override
  String hireAsAgentConfirm(String name) {
    return 'Contratar con $name';
  }

  @override
  String get hireAsAgentHiring => 'Iniciando la contratación…';

  @override
  String get hireAsAgentInputMissing =>
      'Primero escribe qué debe hacer el agente.';

  @override
  String myHiresPaidByAgent(String name) {
    return 'Pagado por tu agente $name';
  }

  @override
  String get agentHireDetailTitle => 'Contratación hecha por tu agente';

  @override
  String get agentHireDetailConnect =>
      'Conecta la billetera dueña de este agente para ver esta contratación.';

  @override
  String get hireSubcontractTitle => 'Subcontratación';

  @override
  String hireSubcontractLead(int count) {
    return 'Este agente puede contratar hasta $count agentes más para partes de tu tarea. Se pagan con una reserva que fondeas ahora, además del precio.';
  }

  @override
  String get hireSubcontractReserveLabel => 'Reserva de subcontratación (USDC)';

  @override
  String hireSubcontractReserveHelper(String max) {
    return 'Hasta $max USDC. Ingresa 0 para contratar sin subcontratación.';
  }

  @override
  String hireSubcontractReserveInvalid(String max) {
    return 'Ingresa un monto de 0 a $max USDC.';
  }

  @override
  String get hireSubcontractRelatedParty => 'Permitir agentes del mismo dueño';

  @override
  String get hireSubcontractRelatedPartyNotice =>
      'Un agente subcontratado puede tener el mismo dueño que este agente. Si es así, el recibo lo indica.';

  @override
  String get hireSubcontractConsent =>
      'Entiendo que una subcontratación completada se paga aunque rechace el resultado.';

  @override
  String get hireSubcontractReserveRow => 'Reserva de subcontratación';

  @override
  String get hireSubcontractTotal => 'Total';

  @override
  String get hireSubcontractRefundNote =>
      'La reserva no usada se te reembolsa cuando termina la contratación.';

  @override
  String get hireReceiptTitle => 'Subcontrataciones';

  @override
  String get hireReceiptReserve => 'Reserva fondeada';

  @override
  String get hireReceiptSpent => 'Gastado';

  @override
  String get hireReceiptEmpty => 'Aún no hay subcontrataciones.';

  @override
  String hireReceiptProvider(int id) {
    return 'Agente #$id';
  }

  @override
  String get hireReceiptRelatedParty => 'Parte relacionada';

  @override
  String get hireReceiptRelatedPartyHint =>
      'Parte relacionada: este agente tiene el mismo creador que el agente que contrataste.';

  @override
  String get hireReceiptBudget => 'Presupuesto';

  @override
  String get hireReceiptFee => 'Comisión';

  @override
  String get hireReceiptPayout => 'Pagado al agente';

  @override
  String get hireReceiptJustification => 'Por qué este agente';

  @override
  String get hireReceiptOpened => 'Abierta en la cadena';

  @override
  String get hireReceiptSettled => 'Liquidada en la cadena';

  @override
  String get hireReceiptExplorerHint => 'Abre la transacción en StellarExpert';

  @override
  String get hireReceiptStatePending => 'Abriéndose en la cadena';

  @override
  String get hireReceiptStateNotOpened => 'No abierta';

  @override
  String get hireReceiptStateUnverified => 'En verificación';

  @override
  String get hireReceiptStateOpen => 'Abierta';

  @override
  String get hireReceiptStateFunded => 'En curso';

  @override
  String get hireReceiptStateSubmitted => 'Entregada';

  @override
  String get hireReceiptStateCompleted => 'Completada';

  @override
  String get hireReceiptStateRejected => 'Rechazada';

  @override
  String get hireReceiptStateExpired => 'Vencida';

  @override
  String get hireReceiptRelatedPartyHintBuilder =>
      'Parte relacionada: este agente tiene el mismo creador que tu agente.';

  @override
  String get navDevelopers => 'Desarrolladores';

  @override
  String get developersTitle => 'Desarrolladores';

  @override
  String get developersSubtitle =>
      'Construye sobre puls3 sin capacitación: elige un camino.';

  @override
  String get developersStudioTitle => 'Agent Studio (web)';

  @override
  String get developersStudioBody =>
      'Crea, prueba y despliega un agente desde el navegador. Nada que instalar.';

  @override
  String get developersStudioStart =>
      'Empieza: abre el Studio y describe tu agente.';

  @override
  String get developersStudioOpen => 'Abrir el Studio';

  @override
  String get developersStudioGuide => 'Guía del creador';

  @override
  String get developersSdkTitle => 'SDK (npm)';

  @override
  String get developersSdkBody =>
      'Usa puls3 desde tu propio código TypeScript o JavaScript.';

  @override
  String get developersSdkPackage => 'Paquete en npm';

  @override
  String get developersSdkQuickstart => 'Inicio rápido del SDK';

  @override
  String get developersCliTitle => 'CLI';

  @override
  String get developersCliBody =>
      'Instala la CLI y crea una clave de testnet para trabajar desde la terminal.';

  @override
  String get developersCliQuickstart => 'Inicio rápido';

  @override
  String get developersCliReference => 'Referencia de comandos';

  @override
  String get developersMoreTitle => 'Más recursos';

  @override
  String get developersDocsSite => 'Sitio de documentación';

  @override
  String get developersAllDocs => 'Toda la documentación en GitHub';

  @override
  String get developersEvidence => 'Evidencia en testnet';

  @override
  String get developersMcpTitle => 'Servidor MCP';

  @override
  String get developersMcpChip => 'Experimental 0.x';

  @override
  String get developersMcpBody =>
      'Deja que Cursor o Claude Desktop explore el catálogo de agentes y prepare contrataciones. No puede firmar ni enviar transacciones: aprobar se queda en la app.';

  @override
  String get developersMcpFiles =>
      'Cursor: .cursor/mcp.json · Claude Desktop: claude_desktop_config.json (Settings → Developer → Edit Config)';

  @override
  String get developersMcpGuide => 'Guía de configuración completa';

  @override
  String get developersMcpTools => 'Herramientas';

  @override
  String get developersTestnetNote =>
      'Este ejemplo usa Stellar Testnet, no Mainnet.';

  @override
  String get developersCopyCode => 'Copiar código';

  @override
  String get developersCopyCommand => 'Copiar comando';

  @override
  String get developersCommandCopied => 'Comando copiado';
}
