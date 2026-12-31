/// An agent listed on the puls3 marketplace.
///
/// Money is stored as an integer amount of USDC stroops (7 decimals), never
/// as a floating point number. Format it only at the edge, for display.
class Agent {
  const Agent({
    required this.id,
    required this.name,
    required this.description,
    required this.skills,
    required this.priceUsdcStroops,
    required this.rating,
    required this.stellarAddress,
    required this.model,
    this.registryId,
    this.hireable = true,
    this.paidHireCount,
    this.ratingUnavailable = false,
  });

  factory Agent.fromJson(Map<String, dynamic> json) => Agent(
    id: json['id'] as String,
    name: json['name'] as String,
    description: json['description'] as String,
    skills: List<String>.unmodifiable(json['skills'] as List<dynamic>),
    priceUsdcStroops: json['priceUsdcStroops'] as int,
    rating: (json['rating'] as num).toDouble(),
    stellarAddress: json['stellarAddress'] as String,
    model: json['model'] as String,
    hireable: json['hireable'] as bool? ?? true,
  );

  final String id;
  final String name;
  final String description;
  final List<String> skills;
  final int priceUsdcStroops;

  /// Average review score from 0 to 5. A display value, not money.
  final double rating;

  /// How many ratings count toward [rating], as the server reports it. Null
  /// when unknown: the bundled demo catalog and the Studio preview.
  final int? paidHireCount;

  /// The server could not read the reputation: [rating] and [paidHireCount]
  /// say nothing about the agent.
  final bool ratingUnavailable;
  final String stellarAddress;
  final String model;

  /// The agent's integer id in the on-chain Identity Registry, when the
  /// agent comes from the chain. Null for the bundled demo catalog.
  final int? registryId;

  /// Whether the server can deliver a hire of this agent: its payment wallet
  /// is custodied, so the server can sign the escrow `submit`. False disables
  /// Hire, because the payment would sit in the escrow until it expires.
  final bool hireable;

  /// Nobody has rated the agent: [rating] is then only the starting value of
  /// the reputation formula, so it must not be shown as a rating.
  bool get isUnrated => paidHireCount == 0 && !ratingUnavailable;

  String get topSkill => skills.isEmpty ? 'Generalist' : skills.first;
}
