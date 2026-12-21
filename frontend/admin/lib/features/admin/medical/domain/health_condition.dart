class HealthCondition {
  const HealthCondition({
    required this.healthConditionId,
    required this.conditionCode,
    required this.nameAr,
    required this.nameEn,
    required this.conditionCategory,
    required this.description,
    required this.isActive,
  });

  final int healthConditionId;
  final String? conditionCode;
  final String nameAr;
  final String? nameEn;
  final String conditionCategory;
  final String? description;
  final bool isActive;

  static HealthCondition fromJson(Map<String, dynamic> json) => HealthCondition(
    healthConditionId: json['health_condition_id'] as int,
    conditionCode: json['condition_code'] as String?,
    nameAr: json['name_ar'] as String,
    nameEn: json['name_en'] as String?,
    conditionCategory: json['condition_category'] as String,
    description: json['description'] as String?,
    isActive: json['is_active'] as bool,
  );
}

class DiseaseStage {
  const DiseaseStage({
    required this.diseaseStageId,
    required this.healthConditionId,
    required this.classificationSystem,
    required this.stageCode,
    required this.nameAr,
    required this.nameEn,
    required this.stageDefinitionNotes,
    required this.displayOrder,
    required this.dataSourceId,
  });

  final int diseaseStageId;
  final int healthConditionId;
  final String classificationSystem;
  final String stageCode;
  final String nameAr;
  final String? nameEn;
  final String? stageDefinitionNotes;
  final int displayOrder;
  final int dataSourceId;

  static DiseaseStage fromJson(Map<String, dynamic> json) => DiseaseStage(
    diseaseStageId: json['disease_stage_id'] as int,
    healthConditionId: json['health_condition_id'] as int,
    classificationSystem: json['classification_system'] as String,
    stageCode: json['stage_code'] as String,
    nameAr: json['name_ar'] as String,
    nameEn: json['name_en'] as String?,
    stageDefinitionNotes: json['stage_definition_notes'] as String?,
    displayOrder: json['display_order'] as int,
    dataSourceId: json['data_source_id'] as int,
  );
}
