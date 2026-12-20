class DataRelease {
  const DataRelease({
    required this.dataReleaseId,
    required this.dataSourceId,
    required this.sourceCode,
    required this.sourceName,
    required this.versionLabel,
    required this.releaseDate,
    required this.importedAt,
    required this.releaseStatus,
    required this.notes,
    required this.publishedAt,
  });

  static const statuses = [
    'draft',
    'in_review',
    'approved',
    'published',
    'rejected',
    'archived',
  ];

  final int dataReleaseId;
  final int dataSourceId;
  final String? sourceCode;
  final String sourceName;
  final String versionLabel;
  final String? releaseDate;
  final String importedAt;
  final String releaseStatus;
  final String? notes;
  final String? publishedAt;

  bool get isDraft => releaseStatus == 'draft';

  static DataRelease fromJson(Map<String, dynamic> json) {
    final source = json['data_source'];
    if (source is! Map) {
      throw const FormatException('Missing data source on release.');
    }
    final dataSource = Map<String, dynamic>.from(source);

    return DataRelease(
      dataReleaseId: json['data_release_id'] as int,
      dataSourceId: json['data_source_id'] as int,
      sourceCode: dataSource['source_code'] as String?,
      sourceName: dataSource['source_name'] as String,
      versionLabel: json['version_label'] as String,
      releaseDate: json['release_date'] as String?,
      importedAt: json['imported_at'] as String,
      releaseStatus: json['release_status'] as String,
      notes: json['notes'] as String?,
      publishedAt: json['published_at'] as String?,
    );
  }
}

class DataReleasePage {
  const DataReleasePage({
    required this.releases,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  final List<DataRelease> releases;
  final int currentPage;
  final int lastPage;
  final int total;
}
