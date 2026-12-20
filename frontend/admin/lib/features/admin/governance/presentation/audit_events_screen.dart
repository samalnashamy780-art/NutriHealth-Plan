import 'package:flutter/material.dart';

import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../data/audit_event_repository.dart';
import '../domain/audit_event.dart';

class AuditEventsScreen extends StatefulWidget {
  const AuditEventsScreen({required this.repository, super.key});

  final AuditEventRepository repository;

  @override
  State<AuditEventsScreen> createState() => _AuditEventsScreenState();
}

class _AuditEventsScreenState extends State<AuditEventsScreen> {
  late Future<AuditEventPage> _events;

  @override
  void initState() {
    super.initState();
    _events = widget.repository.list();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Audit events')),
      body: FutureBuilder<AuditEventPage>(
        future: _events,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: AdminSurfaceCard(child: Text(snapshot.error.toString())),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final events = snapshot.data!.events;
          if (events.isEmpty) {
            return const Center(child: Text('No audit events.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AdminTokens.spacingMd),
            itemCount: events.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final event = events[index];
              final actor =
                  event.actorName ?? event.actorEmail ?? '${event.actorUserId}';
              return AdminSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${event.eventType}${event.reviewDecision == null ? '' : ' • ${event.reviewDecision}'}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AdminTokens.spacingSm),
                    Text('$actor • ${event.eventAt}'),
                    if (event.dataReleaseId != null)
                      Text('Release ${event.dataReleaseId}'),
                    if (event.comments != null && event.comments!.isNotEmpty)
                      Text(event.comments!),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
