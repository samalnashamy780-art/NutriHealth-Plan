import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/recipe_repository.dart';
import '../domain/recipe.dart';

class RecipesScreen extends StatefulWidget {
  const RecipesScreen({required this.repository, super.key});

  final RecipeRepository repository;

  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen> {
  late Future<List<Recipe>> _recipes;

  @override
  void initState() {
    super.initState();
    _recipes = widget.repository.list();
  }

  void _reload() {
    setState(() {
      _recipes = widget.repository.list();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recipes'),
        actions: [
          IconButton(
            tooltip: 'Create recipe',
            onPressed: () async {
              final saved = await context.push<bool>('/recipes/new');
              if (saved == true) _reload();
            },
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: FutureBuilder<List<Recipe>>(
        future: _recipes,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final recipes = snapshot.data!;
          if (recipes.isEmpty) {
            return const Center(child: Text('No recipes'));
          }
          return ListView.separated(
            itemCount: recipes.length,
            separatorBuilder: (_, _) => const Divider(),
            itemBuilder: (context, index) {
              final recipe = recipes[index];
              return ListTile(
                title: Text(
                  recipe.recipeTitleEn == null
                      ? recipe.recipeTitleAr
                      : '${recipe.recipeTitleAr} • ${recipe.recipeTitleEn}',
                ),
                subtitle: Text(
                  'v${recipe.versionNo} • ${recipe.approvalStatus}',
                ),
                onTap: () async {
                  final saved = await context.push<bool>(
                    '/recipes/${recipe.recipeId}/edit',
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
