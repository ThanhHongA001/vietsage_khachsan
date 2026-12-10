import 'package:flutter/material.dart';

class SetupProductFormDialogView extends StatelessWidget {
  final bool isEditing;
  final TextEditingController nameController;
  final TextEditingController qtyController;
  final TextEditingController unitController;
  final String selectedCategory;
  final List<String> categories;
  final ValueChanged<String> onCategoryChanged;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  const SetupProductFormDialogView({
    super.key,
    required this.isEditing,
    required this.nameController,
    required this.qtyController,
    required this.unitController,
    required this.selectedCategory,
    required this.categories,
    required this.onCategoryChanged,
    required this.onCancel,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        isEditing ? 'Chỉnh sửa sản phẩm' : 'Thêm sản phẩm setup',
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17.5),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Tên sản phẩm *',
                hintText: 'VD: Nước suối đóng chai, Khăn tắm...',
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: selectedCategory,
              decoration: const InputDecoration(labelText: 'Nhóm sản phẩm'),
              items: categories
                  .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                  .toList(),
              onChanged: (val) {
                if (val != null) {
                  onCategoryChanged(val);
                }
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: qtyController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'SL chuẩn',
                      hintText: '2',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: unitController,
                    decoration: const InputDecoration(
                      labelText: 'Đơn vị',
                      hintText: 'cái, chai, bộ...',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: onCancel,
          child: const Text('Hủy'),
        ),
        ElevatedButton(
          onPressed: onSave,
          child: Text(isEditing ? 'Lưu' : 'Thêm'),
        ),
      ],
    );
  }
}
