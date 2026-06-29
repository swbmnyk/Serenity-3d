class Society {
  final String name;
  final String description;
  final String? wikiUrl;
  final String? website;
  final String? instagramUrl;

  const Society({
    required this.name,
    required this.description,
    this.wikiUrl,
    this.website,
    this.instagramUrl,
  });
}
