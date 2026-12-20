import 'measurement_unit.dart';
import 'food_group.dart';

class DraftDataRelease {
  const DraftDataRelease({
    required this.dataReleaseId,
    required this.versionLabel,
    required this.sourceName,
  });

  final int dataReleaseId;
  final String versionLabel;
  final String sourceName;

  static DraftDataRelease fromJson(Map<String, dynamic> json) {
    return DraftDataRelease(
      dataReleaseId: json['data_release_id'] as int,
      versionLabel: json['version_label'] as String,
      sourceName: json['source_name'] as String,
    );
  }
}

class FoodItemLookups {
  const FoodItemLookups({
    required this.foodGroups,
    required this.draftReleases,
    required this.measurementUnits,
  });

  final List<FoodGroup> foodGroups;
  final List<DraftDataRelease> draftReleases;
  final List<MeasurementUnit> measurementUnits;
}
