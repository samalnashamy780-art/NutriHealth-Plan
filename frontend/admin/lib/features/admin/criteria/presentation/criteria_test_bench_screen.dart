import 'package:flutter/material.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../core/api/api_consumer.dart';
import '../../../../shared/widgets/admin/design_system.dart';

class CriteriaTestBenchScreen extends StatefulWidget {
  const CriteriaTestBenchScreen({required this.apiConsumer, super.key});

  final ApiConsumer apiConsumer;

  @override
  State<CriteriaTestBenchScreen> createState() =>
      _CriteriaTestBenchScreenState();
}

class _CriteriaTestBenchScreenState extends State<CriteriaTestBenchScreen> {
  final _ageController = TextEditingController();
  String? _sex;
  String? _physiologicalState;
  bool _running = false;
  String? _error;
  Map<String, dynamic>? _result;

  @override
  void dispose() {
    _ageController.dispose();
    super.dispose();
  }

  Future<void> _runEvaluation() async {
    setState(() {
      _running = true;
      _error = null;
      _result = null;
    });
    final ageText = _ageController.text.trim();
    final body = <String, Object?>{
      'age_months': ageText.isEmpty ? null : int.tryParse(ageText),
      'sex': _sex,
      'physiological_state': _physiologicalState,
    };
    try {
      final response = await widget.apiConsumer.send(
        ApiRequest(
          path: '/staff/criteria/evaluate-profile',
          method: 'POST',
          body: body,
        ),
      );
      if (response.statusCode != 200) {
        throw StateError('Test bench failed: ${response.statusCode}');
      }
      final payload = response.body;
      if (payload is! Map<String, dynamic> || payload['data'] is! Map) {
        throw const FormatException('Invalid test bench response.');
      }
      if (!mounted) return;
      setState(() => _result = Map<String, dynamic>.from(payload['data'] as Map));
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  AdminStatusTone _tone(String applicability) {
    return switch (applicability) {
      'applicable' => AdminStatusTone.success,
      'not_applicable' => AdminStatusTone.neutral,
      _ => AdminStatusTone.warning,
    };
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode == 'ar'
        ? AdminLocale.ar
        : AdminLocale.en;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(AdminStrings.navLabel(locale, 'criteria_bench')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AdminTokens.spacingLg),
        children: [
          AdminSurfaceCard(
            padding: const EdgeInsets.all(AdminTokens.spacingMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  AdminStrings.benchNotice(locale),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AdminTokens.spacingMd),
                TextField(
                  controller: _ageController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: AdminStrings.benchAgeMonths(locale),
                  ),
                ),
                const SizedBox(height: AdminTokens.spacingSm),
                DropdownButtonFormField<String?>(
                  initialValue: _sex,
                  decoration: InputDecoration(
                    labelText: AdminStrings.benchSex(locale),
                  ),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(AdminStrings.criteriaLabel(locale, 'none')),
                    ),
                    DropdownMenuItem(
                      value: 'male',
                      child: Text(AdminStrings.criteriaLabel(locale, 'male')),
                    ),
                    DropdownMenuItem(
                      value: 'female',
                      child: Text(AdminStrings.criteriaLabel(locale, 'female')),
                    ),
                  ],
                  onChanged: (value) => setState(() => _sex = value),
                ),
                const SizedBox(height: AdminTokens.spacingSm),
                DropdownButtonFormField<String?>(
                  initialValue: _physiologicalState,
                  decoration: InputDecoration(
                    labelText: AdminStrings.benchPhysiologicalState(locale),
                  ),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(AdminStrings.criteriaLabel(locale, 'none')),
                    ),
                    DropdownMenuItem(
                      value: 'pregnancy',
                      child: Text(
                        AdminStrings.criteriaLabel(locale, 'pregnancy'),
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'lactation',
                      child: Text(
                        AdminStrings.criteriaLabel(locale, 'lactation'),
                      ),
                    ),
                  ],
                  onChanged: (value) =>
                      setState(() => _physiologicalState = value),
                ),
                const SizedBox(height: AdminTokens.spacingMd),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: FilledButton.icon(
                    onPressed: _running ? null : _runEvaluation,
                    icon: _running
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.play_arrow_outlined),
                    label: Text(AdminStrings.benchRun(locale)),
                  ),
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: AdminTokens.spacingMd),
            Text(_error!, style: TextStyle(color: colorScheme.error)),
          ],
          if (_result != null) ...[
            const SizedBox(height: AdminTokens.spacingMd),
            _buildResults(context, locale, _result!),
          ],
        ],
      ),
    );
  }

  Widget _buildResults(
    BuildContext context,
    AdminLocale locale,
    Map<String, dynamic> data,
  ) {
    final summary = Map<String, dynamic>.from(data['summary'] as Map);
    final results = (data['results'] as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final version = data['algorithm_version']?.toString() ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminSurfaceCard(
          padding: const EdgeInsets.all(AdminTokens.spacingMd),
          child: Wrap(
            spacing: AdminTokens.spacingSm,
            runSpacing: AdminTokens.spacingSm,
            children: [
              AdminStatusBadge(
                label:
                    '${AdminStrings.benchApplicable(locale)}: ${summary['applicable']}',
                icon: Icons.check_circle_outline,
                tone: AdminStatusTone.success,
              ),
              AdminStatusBadge(
                label:
                    '${AdminStrings.benchNotApplicable(locale)}: ${summary['not_applicable']}',
                icon: Icons.remove_circle_outline,
                tone: AdminStatusTone.neutral,
              ),
              AdminStatusBadge(
                label:
                    '${AdminStrings.benchUnknown(locale)}: ${summary['unknown']}',
                icon: Icons.help_outline,
                tone: AdminStatusTone.warning,
              ),
              Chip(label: Text(version)),
            ],
          ),
        ),
        const SizedBox(height: AdminTokens.spacingSm),
        if (results.isEmpty)
          AdminSurfaceCard(
            padding: const EdgeInsets.all(AdminTokens.spacingMd),
            child: Text(AdminStrings.benchEmpty(locale)),
          )
        else
          for (final item in results) ...[
            AdminSurfaceCard(
              padding: const EdgeInsets.all(AdminTokens.spacingMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AdminTokens.spacingSm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          '${item['criterion_code']}',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      AdminStatusBadge(
                        label: '${item['applicability']}',
                        icon: Icons.rule_outlined,
                        tone: _tone('${item['applicability']}'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('${item['kind']} • ${item['release_version']}'),
                  if (item['reason'] != null &&
                      item['reason'].toString().isNotEmpty)
                    Text(
                      '${item['reason']}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            const SizedBox(height: AdminTokens.spacingXs),
          ],
      ],
    );
  }
}
