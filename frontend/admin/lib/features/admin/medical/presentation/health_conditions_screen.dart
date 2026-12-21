import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/health_condition_repository.dart';
import '../domain/health_condition.dart';

class HealthConditionsScreen extends StatefulWidget {
  const HealthConditionsScreen({
    required this.conditionRepository,
    required this.stageRepository,
    super.key,
  });

  final HealthConditionRepository conditionRepository;
  final DiseaseStageRepository stageRepository;

  @override
  State<HealthConditionsScreen> createState() => _HealthConditionsScreenState();
}

class _HealthConditionsScreenState extends State<HealthConditionsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late Future<List<HealthCondition>> _conditions;
  late Future<List<DiseaseStage>> _stages;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _reload();
  }

  void _reload() {
    setState(() {
      _conditions = widget.conditionRepository.listAll();
      _stages = widget.stageRepository.listAll();
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Health conditions'),
        actions: [
          IconButton(
            tooltip: 'Create',
            onPressed: () async {
              final saved = await context.push<bool>(
                _tabs.index == 0
                    ? '/health-conditions/new'
                    : '/disease-stages/new',
              );
              if (saved == true) _reload();
            },
            icon: const Icon(Icons.add),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Conditions'),
            Tab(text: 'Disease stages'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [_conditionsTab(), _stagesTab()],
      ),
    );
  }

  Widget _conditionsTab() {
    return FutureBuilder<List<HealthCondition>>(
      future: _conditions,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(snapshot.error.toString()));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final conditions = snapshot.data!;
        if (conditions.isEmpty) {
          return const Center(child: Text('No health conditions'));
        }
        return ListView.separated(
          itemCount: conditions.length,
          separatorBuilder: (_, _) => const Divider(),
          itemBuilder: (context, index) {
            final condition = conditions[index];
            return ListTile(
              title: Text(
                condition.nameEn == null
                    ? condition.nameAr
                    : '${condition.nameAr} • ${condition.nameEn}',
              ),
              subtitle: Text(
                '${condition.conditionCode ?? ''} • ${condition.conditionCategory}',
              ),
              onTap: () async {
                final saved = await context.push<bool>(
                  '/health-conditions/edit',
                  extra: condition,
                );
                if (saved == true) _reload();
              },
            );
          },
        );
      },
    );
  }

  Widget _stagesTab() {
    return FutureBuilder<List<DiseaseStage>>(
      future: _stages,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(snapshot.error.toString()));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final stages = snapshot.data!;
        if (stages.isEmpty) {
          return const Center(child: Text('No disease stages'));
        }
        return ListView.separated(
          itemCount: stages.length,
          separatorBuilder: (_, _) => const Divider(),
          itemBuilder: (context, index) {
            final stage = stages[index];
            return ListTile(
              title: Text(
                stage.nameEn == null
                    ? stage.nameAr
                    : '${stage.nameAr} • ${stage.nameEn}',
              ),
              subtitle: Text(
                '${stage.classificationSystem} • ${stage.stageCode} • order ${stage.displayOrder}',
              ),
              onTap: () async {
                final saved = await context.push<bool>(
                  '/disease-stages/edit',
                  extra: stage,
                );
                if (saved == true) _reload();
              },
            );
          },
        );
      },
    );
  }
}
