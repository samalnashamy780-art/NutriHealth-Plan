import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/theme/admin_tokens.dart';
import '../data/allergen_repository.dart';
import '../domain/allergen.dart';

class AllergensScreen extends StatefulWidget {
  const AllergensScreen({required this.repository, super.key});

  final AllergenRepository repository;

  @override
  State<AllergensScreen> createState() => _AllergensScreenState();
}

class _AllergensScreenState extends State<AllergensScreen> {
  late Future<AllergenPage> _page;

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
        title: const Text('Allergens'),
        actions: [
          IconButton(
            tooltip: 'Create allergen',
            onPressed: () async {
              final saved = await context.push<bool>('/allergens/new');
              if (saved == true) _reload();
            },
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: FutureBuilder<AllergenPage>(
        future: _page,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final allergens = snapshot.data!.allergens;
          if (allergens.isEmpty) {
            return const Center(child: Text('No allergens found'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AdminTokens.spacingMd),
            itemCount: allergens.length,
            separatorBuilder: (_, _) => const Divider(),
            itemBuilder: (context, index) {
              final allergen = allergens[index];
              return ListTile(
                title: Text(
                  allergen.nameEn == null
                      ? allergen.nameAr
                      : '${allergen.nameAr} • ${allergen.nameEn}',
                ),
                subtitle: Text(
                  '${allergen.allergenCode ?? ''} • ${allergen.isActive ? 'Active' : 'Inactive'}',
                ),
                onTap: () async {
                  final saved = await context.push<bool>(
                    '/allergens/edit',
                    extra: allergen,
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
