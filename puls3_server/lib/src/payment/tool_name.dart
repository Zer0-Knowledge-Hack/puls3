/// The longest tool name every model provider accepts.
const maxToolNameLength = 64;

/// The tool name the model calls for an operation:
/// `<integration>__<operation>`, with the integration's hyphens as
/// underscores, since provider tool names allow neither dots nor hyphens
/// everywhere. It never collides with the subcontract tools, which have no
/// double underscore.
String toolNameOf(String integration, String operation) =>
    '${integration.replaceAll('-', '_')}__$operation';
