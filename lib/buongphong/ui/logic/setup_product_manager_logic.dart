import 'package:flutter/material.dart';

import '../../api/model/setup_item_model.dart';
import '../../api/session_store.dart';
import '../../api/setup_checklist_store.dart';
import '../views/setup_product_delete_dialog_view.dart';
import '../views/setup_product_form_dialog_view.dart';
import '../views/setup_product_manager_view.dart';
import '../views/setup_product_reset_dialog_view.dart';

class SetupProductManagerLogicPage extends StatefulWidget {
  const SetupProductManagerLogicPage({super.key});

  @override
  State<SetupProductManagerLogicPage> createState() => _SetupProductManagerLogicPageState();
}

class _SetupProductManagerLogicPageState extends State<SetupProductManagerLogicPage> {
  late final SessionStore _session;
  late final SetupChecklistStore _store;
  List<SetupProductModel> _products = [];

  @override
  void initState() {
    super.initState();
    _session = SessionStore.instance;
    _store = SetupChecklistStore.instance;
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    await _session.init();
    await _store.init();
    if (!mounted) return;
    setState(() {
      _products = _store.getProducts(_session.hotelId);
    });
  }

  Future<void> _toggleActive(SetupProductModel product, bool isActive) async {
    await _store.updateProduct(_session.hotelId, product.copyWith(isActive: isActive));
    _loadProducts();
  }

  void _showProductFormDialog({SetupProductModel? existing}) {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final qtyController = TextEditingController(text: (existing?.quantity ?? 1).toString());
    final unitController = TextEditingController(text: existing?.unit ?? 'cái');
    String selectedCategory = existing?.category ?? SetupChecklistStore.categories.first;
    if (!SetupChecklistStore.categories.contains(selectedCategory)) {
      selectedCategory = SetupChecklistStore.categories.first;
    }

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => SetupProductFormDialogView(
          isEditing: existing != null,
          nameController: nameController,
          qtyController: qtyController,
          unitController: unitController,
          selectedCategory: selectedCategory,
          categories: SetupChecklistStore.categories,
          onCategoryChanged: (val) {
            setDialogState(() => selectedCategory = val);
          },
          onCancel: () => Navigator.of(ctx).pop(),
          onSave: () async {
            final name = nameController.text.trim();
            if (name.isEmpty) return;
            final qty = int.tryParse(qtyController.text.trim()) ?? 1;
            final safeQty = qty > 0 ? qty : 1;
            final unit = unitController.text.trim().isEmpty ? 'cái' : unitController.text.trim();

            Navigator.of(ctx).pop();

            if (existing == null) {
              final newItem = SetupProductModel(
                id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                name: name,
                category: selectedCategory,
                quantity: safeQty,
                unit: unit,
                isActive: true,
              );
              await _store.addProduct(_session.hotelId, newItem);
            } else {
              await _store.updateProduct(
                _session.hotelId,
                existing.copyWith(
                  name: name,
                  category: selectedCategory,
                  quantity: safeQty,
                  unit: unit,
                ),
              );
            }
            _loadProducts();
          },
        ),
      ),
    );
  }

  void _confirmDelete(SetupProductModel product) {
    showDialog<void>(
      context: context,
      builder: (ctx) => SetupProductDeleteDialogView(
        productName: product.name,
        onCancel: () => Navigator.of(ctx).pop(),
        onConfirm: () async {
          Navigator.of(ctx).pop();
          await _store.deleteProduct(_session.hotelId, product.id);
          _loadProducts();
        },
      ),
    );
  }

  void _confirmResetDefaults() {
    showDialog<void>(
      context: context,
      builder: (ctx) => SetupProductResetDialogView(
        onCancel: () => Navigator.of(ctx).pop(),
        onConfirm: () async {
          Navigator.of(ctx).pop();
          await _store.resetToDefaults(_session.hotelId);
          _loadProducts();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Đã khôi phục danh sách sản phẩm mặc định')),
            );
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SetupProductManagerView(
      products: _products,
      onBackClick: () => Navigator.of(context).pop(),
      onAddProductClick: () => _showProductFormDialog(),
      onResetDefaultClick: _confirmResetDefaults,
      onToggleActive: _toggleActive,
      onEditProduct: (p) => _showProductFormDialog(existing: p),
      onDeleteProduct: _confirmDelete,
    );
  }
}
