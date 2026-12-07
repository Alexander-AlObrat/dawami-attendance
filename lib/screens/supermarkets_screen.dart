import 'package:flutter/material.dart';
import '../models/supermarket.dart';
import '../services/storage_service.dart';

class SupermarketsScreen extends StatefulWidget {
  final StorageService storageService;
  final VoidCallback onUpdated;

  const SupermarketsScreen({
    super.key,
    required this.storageService,
    required this.onUpdated,
  });

  @override
  State<SupermarketsScreen> createState() => SupermarketsScreenState();
}

class SupermarketsScreenState extends State<SupermarketsScreen> {
  late List<Supermarket> _supermarkets;

  final List<Color> _availableColors = [
    Colors.blue.shade700,
    Colors.green.shade700,
    Colors.purple.shade700,
    Colors.orange.shade800,
    Colors.teal.shade700,
    Colors.pink.shade700,
    Colors.indigo.shade700,
    Colors.brown.shade700,
  ];

  @override
  void initState() {
    super.initState();
    _supermarkets = widget.storageService.loadSupermarkets();
  }

  void reloadData() {
    setState(() {
      _supermarkets = widget.storageService.loadSupermarkets();
    });
  }

  void _showAddEditDialog([Supermarket? existing]) async {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final locationController = TextEditingController(text: existing?.location ?? '');
    int selectedColor = existing?.colorValue ?? _availableColors[0].toARGB32();

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'إضافة سوبر ماركت جديد' : 'تعديل بيانات السوبر'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'اسم السوبر ماركت',
                    hintText: 'مثال: سوبر ماركت السلام',
                    border: OutlineInputBorder(),
                  ),
                  autofocus: true,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: locationController,
                  decoration: const InputDecoration(
                    labelText: 'الفرع / الموقع (اختياري)',
                    hintText: 'مثال: الفرع الشمالي، شارع فلسطين...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('اختر لوناً مميزاً للسوبر:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: _availableColors.map((color) {
                    final isSelected = selectedColor == color.toARGB32();
                    return GestureDetector(
                      onTap: () {
                        setDialogState(() => selectedColor = color.toARGB32());
                      },
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: isSelected ? Border.all(color: Colors.black, width: 3) : null,
                        ),
                        child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 20) : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () {
                if (nameController.text.trim().isEmpty) return;
                Navigator.pop(ctx, true);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      final name = nameController.text.trim();
      final location = locationController.text.trim();
      setState(() {
        if (existing == null) {
          final newSupermarket = Supermarket(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            name: name,
            location: location,
            colorValue: selectedColor,
          );
          _supermarkets.add(newSupermarket);
        } else {
          final index = _supermarkets.indexWhere((s) => s.id == existing.id);
          if (index != -1) {
            _supermarkets[index] = Supermarket(
              id: existing.id,
              name: name,
              location: location,
              colorValue: selectedColor,
            );
          }
        }
      });
      await widget.storageService.saveSupermarkets(_supermarkets);
      widget.onUpdated();
    }
  }

  void _deleteSupermarket(Supermarket supermarket) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text('هل أنت متأكد من حذف "${supermarket.name}"؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        _supermarkets.removeWhere((s) => s.id == supermarket.id);
      });
      await widget.storageService.saveSupermarkets(_supermarkets);
      widget.onUpdated();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة أماكن الدوام (السوبرات)'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add_business),
        label: const Text('إضافة سوبر'),
        onPressed: () => _showAddEditDialog(),
      ),
      body: _supermarkets.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.storefront_outlined, size: 72, color: Theme.of(context).hintColor.withValues(alpha: 0.5)),
                    const SizedBox(height: 14),
                    const Text(
                      'لا توجد سوبرات مضافة بعد',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'أضف أسماء السوبرات أو أماكن العمل التي تداوم فيها لتتمكن من تسجيل حضورك عليها.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13),
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      icon: const Icon(Icons.add_business),
                      label: const Text('إضافة أول سوبر'),
                      onPressed: () => _showAddEditDialog(),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _supermarkets.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final sm = _supermarkets[index];
                return Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Color(sm.colorValue),
                      child: const Icon(Icons.store, color: Colors.white),
                    ),
                    title: Text(sm.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(sm.location.isNotEmpty ? sm.location : 'بدون موقع محدد'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => _showAddEditDialog(sm),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () => _deleteSupermarket(sm),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
