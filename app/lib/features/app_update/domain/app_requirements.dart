class AppRequirements {
  const AppRequirements({required this.minBuild, required this.storeUrl});

  factory AppRequirements.fromJson(Map<String, dynamic> json) {
    return AppRequirements(
      minBuild: int.tryParse('${json['min_build'] ?? 0}') ?? 0,
      storeUrl: (json['store_url'] ?? '').toString().trim(),
    );
  }

  static const defaultPlayStoreUrl =
      'https://play.google.com/store/apps/details?id=com.maida.myapp';

  final int minBuild;
  final String storeUrl;

  String get effectiveStoreUrl =>
      storeUrl.isEmpty ? defaultPlayStoreUrl : storeUrl;

  bool requiresUpdate(int installedBuild) => installedBuild < minBuild;
}
