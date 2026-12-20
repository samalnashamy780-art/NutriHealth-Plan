class DataSource {
  const DataSource({
    required this.dataSourceId,
    required this.sourceCode,
    required this.sourceName,
    required this.publisher,
    required this.publisherType,
    required this.description,
    required this.sourceType,
    required this.publicationYear,
    required this.sourceUrl,
    required this.citationText,
    required this.accessedOn,
    required this.licenseNote,
  });

  static const publisherTypes = [
    'government',
    'international_body',
    'professional_society',
    'academic',
    'commercial',
    'internal',
    'other',
  ];

  static const sourceTypes = [
    'food_database',
    'nutrient_reference',
    'guideline',
    'literature',
    'other',
  ];

  final int dataSourceId;
  final String? sourceCode;
  final String sourceName;
  final String? publisher;
  final String publisherType;
  final String? description;
  final String sourceType;
  final int? publicationYear;
  final String? sourceUrl;
  final String? citationText;
  final String? accessedOn;
  final String? licenseNote;

  static DataSource fromJson(Map<String, dynamic> json) {
    return DataSource(
      dataSourceId: json['data_source_id'] as int,
      sourceCode: json['source_code'] as String?,
      sourceName: json['source_name'] as String,
      publisher: json['publisher'] as String?,
      publisherType: json['publisher_type'] as String,
      description: json['description'] as String?,
      sourceType: json['source_type'] as String,
      publicationYear: json['publication_year'] as int?,
      sourceUrl: json['source_url'] as String?,
      citationText: json['citation_text'] as String?,
      accessedOn: json['accessed_on'] as String?,
      licenseNote: json['license_note'] as String?,
    );
  }
}

class DataSourcePage {
  const DataSourcePage({
    required this.sources,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  final List<DataSource> sources;
  final int currentPage;
  final int lastPage;
  final int total;
}
