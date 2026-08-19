class TeamModel {
  final String name;
  final String shortName;
  final String? logo;

  const TeamModel({
    required this.name,
    required this.shortName,
    this.logo,
  });

  factory TeamModel.fromJson(Map<String, dynamic> json) {
    return TeamModel(
      name: json['name'] as String? ?? 'Unknown Team',
      shortName: json['shortName'] as String? ?? 'UNK',
      logo: json['logo'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'shortName': shortName,
      'logo': logo,
    };
  }

  TeamModel copyWith({
    String? name,
    String? shortName,
    String? logo,
  }) {
    return TeamModel(
      name: name ?? this.name,
      shortName: shortName ?? this.shortName,
      logo: logo ?? this.logo,
    );
  }
}
