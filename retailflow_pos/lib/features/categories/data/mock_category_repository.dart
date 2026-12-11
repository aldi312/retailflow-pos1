import '../domain/category.dart';
import '../domain/category_repository.dart';

class MockCategoryRepository implements CategoryRepository {
  final List<Category> _categories = [
    const Category(
      id: 'cat-1',
      name: 'Beverages',
      description: 'Coffee, tea, bottled drinks, and fresh juices',
      productCount: 4,
    ),
    const Category(
      id: 'cat-2',
      name: 'Bakery & Snacks',
      description: 'Fresh pastries, chips, biscuits, and grab-and-go',
      productCount: 3,
    ),
    const Category(
      id: 'cat-3',
      name: 'Pantry & Grocery',
      description: 'Dry goods, grains, cooking oils, and dairy',
      productCount: 3,
    ),
    const Category(
      id: 'cat-4',
      name: 'Apparel & Basics',
      description: 'T-shirts, canvas totes, caps, and everyday accessories',
      productCount: 2,
    ),
    const Category(
      id: 'cat-5',
      name: 'Household',
      description: 'Cleaning supplies, paper goods, and home essentials',
      productCount: 2,
    ),
  ];

  @override
  Future<List<Category>> fetchCategories({String? search}) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    final q = search?.trim().toLowerCase() ?? '';
    if (q.isEmpty) return List.unmodifiable(_categories);
    return _categories
        .where(
          (c) =>
              c.name.toLowerCase().contains(q) ||
              c.description.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  Future<Category> createCategory({
    required String name,
    String description = '',
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final created = Category(
      id: 'cat-${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      description: description.trim(),
      productCount: 0,
    );
    _categories.add(created);
    return created;
  }

  @override
  Future<Category> updateCategory({
    required String id,
    required String name,
    String description = '',
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final index = _categories.indexWhere((c) => c.id == id);
    if (index == -1) return throw Exception('Category not found');
    final updated = _categories[index].copyWith(
      name: name.trim(),
      description: description.trim(),
    );
    _categories[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteCategory(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    _categories.removeWhere((c) => c.id == id);
  }
}
