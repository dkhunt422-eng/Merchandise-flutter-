import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/network/api_exception.dart';
import 'inventory_item.dart';
import 'inventory_repository.dart';

Color get _categoryInk => appInk;
Color get _categoryMuted => appMuted;
Color get _categoryLine => appLine;
const _categoryBlue = Color(0xFF2864FF);
const _categoryRed = Color(0xFFFF4050);

class InventoryCategoriesScreen extends StatefulWidget {
  const InventoryCategoriesScreen({super.key});

  @override
  State<InventoryCategoriesScreen> createState() =>
      _InventoryCategoriesScreenState();
}

class _InventoryCategoriesScreenState extends State<InventoryCategoriesScreen> {
  List<InventoryCategory> _categories = const [];
  bool _loading = true;
  String? _error;

  InventoryRepository get _repository => context.read<InventoryRepository>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final categories = await _repository.categories();
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Inventory categories could not be loaded.';
        _loading = false;
      });
    }
  }

  Future<void> _edit([InventoryCategory? category]) async {
    final formKey = GlobalKey<FormState>();
    var categoryName = category?.name ?? '';
    final savedName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(category == null ? 'Add category' : 'Edit category'),
        content: Form(
          key: formKey,
          child: TextFormField(
            initialValue: categoryName,
            autofocus: true,
            maxLength: 100,
            textCapitalization: TextCapitalization.words,
            onSaved: (value) => categoryName = value?.trim() ?? '',
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Enter a category name.'
                : null,
            decoration: const InputDecoration(labelText: 'Category name'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() == true) {
                formKey.currentState!.save();
                Navigator.pop(dialogContext, categoryName);
              }
            },
            child: Text(category == null ? 'Add' : 'Save'),
          ),
        ],
      ),
    );
    if (savedName == null) return;

    try {
      final saved = category == null
          ? await _repository.createCategory(savedName)
          : await _repository.updateCategory(category.id, savedName);
      if (!mounted) return;
      setState(() {
        _categories = [
          for (final item in _categories)
            if (item.id != saved.id) item,
          saved,
        ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      });
      _message(category == null ? 'Category added.' : 'Category updated.');
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    }
  }

  Future<void> _archive(InventoryCategory category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Archive category?'),
        content: Text(
          'Archive “${category.name}”? Categories assigned to active inventory items cannot be archived.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _categoryRed),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _repository.deleteCategory(category.id);
      if (!mounted) return;
      setState(() {
        _categories = _categories
            .where((item) => item.id != category.id)
            .toList(growable: false);
      });
      _message('Category archived.');
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final canManage =
        context.watch<AuthController>().user?.can(
          'inventory.categories.manage',
        ) ??
        false;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventory categories'),
        actions: [
          if (canManage)
            IconButton(
              tooltip: 'Add category',
              onPressed: () => _edit(),
              icon: Icon(Icons.add),
            ),
        ],
      ),
      body: _body(canManage),
    );
  }

  Widget _body(bool canManage) {
    if (_loading && _categories.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _categories.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_outlined, color: _categoryMuted),
              const SizedBox(height: 10),
              Text(_error!, textAlign: TextAlign.center),
              TextButton.icon(
                onPressed: _load,
                icon: Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    if (_categories.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(32),
          children: [
            const SizedBox(height: 90),
            Icon(Icons.category_outlined, size: 42, color: _categoryMuted),
            const SizedBox(height: 14),
            const Center(child: Text('No inventory categories yet.')),
            if (canManage)
              Center(
                child: TextButton.icon(
                  onPressed: () => _edit(),
                  icon: Icon(Icons.add),
                  label: const Text('Add category'),
                ),
              ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (_error != null)
            ListTile(
              title: Text(_error!, style: TextStyle(color: _categoryRed)),
              trailing: IconButton(
                tooltip: 'Retry',
                onPressed: _load,
                icon: Icon(Icons.refresh),
              ),
            ),
          for (final category in _categories)
            Card(
              color: Theme.of(context).colorScheme.surface,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: _categoryLine),
              ),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFEAF0FF),
                  child: Icon(Icons.category_outlined, color: _categoryBlue),
                ),
                title: Text(
                  category.name,
                  style: TextStyle(
                    color: _categoryInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(category.slug),
                trailing: canManage
                    ? Wrap(
                        spacing: 0,
                        children: [
                          IconButton(
                            tooltip: 'Edit category',
                            onPressed: () => _edit(category),
                            icon: Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: 'Archive category',
                            onPressed: () => _archive(category),
                            icon: Icon(
                              Icons.archive_outlined,
                              color: _categoryRed,
                            ),
                          ),
                        ],
                      )
                    : null,
              ),
            ),
        ],
      ),
    );
  }
}
