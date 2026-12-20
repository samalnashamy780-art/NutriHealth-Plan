import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../config/theme/admin_tokens.dart';
import '../data/health_indicator_repository.dart';
import '../domain/health_indicator.dart';

class HealthIndicatorsScreen extends StatefulWidget {
  const HealthIndicatorsScreen({required this.repository, super.key});

  final HealthIndicatorRepository repository;

  @override
  State<HealthIndicatorsScreen> createState() => _HealthIndicatorsScreenState();
}

class _HealthIndicatorsScreenState extends State<HealthIndicatorsScreen> {
  late Future<HealthIndicatorPage> _page;

  @override
  void initState() {
    super.initState();
    _page = widget.repository.list();
  }

  void _reload() {
    setState(() {
      _page = widget.repository.list();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Health indicators'),
        actions: [
          IconButton(
            tooltip: 'Create health indicator',
            onPressed: () async {
              final saved = await context.push<bool>('/health-indicators/new');
              if (saved == true) _reload();
            },
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: FutureBuilder<HealthIndicatorPage>(
        future: _page,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final indicators = snapshot.data!.indicators;
          if (indicators.isEmpty) {
            return const Center(child: Text('No health indicators found'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AdminTokens.spacingMd),
            itemCount: indicators.length,
            separatorBuilder: (_, _) => const Divider(),
            itemBuilder: (context, index) {
              final indicator = indicators[index];
              return ListTile(
                title: Text(
                  indicator.nameEn == null
                      ? indicator.nameAr
                      : '${indicator.nameAr} • ${indicator.nameEn}',
                ),
                subtitle: Text(
                  '${indicator.indicatorCode} • ${indicator.indicatorType} • ${indicator.valueKind}',
                ),
                onTap: () async {
                  final saved = await context.push<bool>(
                    '/health-indicators/edit',
                    extra: indicator,
                  );
                  if (saved == true) _reload();
                },
              );
            },
          );
        },
      ),
    );
  }
}
