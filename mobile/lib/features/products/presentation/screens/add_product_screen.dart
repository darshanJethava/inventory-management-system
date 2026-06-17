import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/product_provider.dart';


const List<String> kColorOptions = [
  'Red', 'Blue', 'Black', 'White', 'Green', 'Yellow', 'Gray', 'Brown',
];

const Map<String, Color> kColorMap = {
  'Red': Color(0xFFE53935),
  'Blue': Color(0xFF1E88E5),
  'Black': Color(0xFF212121),
  'White': Color(0xFFF5F5F5),
  'Green': Color(0xFF43A047),
  'Yellow': Color(0xFFFDD835),
  'Gray': Color(0xFF757575),
  'Brown': Color(0xFF6D4C41),
};

class AddProductScreen extends ConsumerStatefulWidget {
  const AddProductScreen({super.key});

  @override
  ConsumerState<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends ConsumerState<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();

  // Required fields
  final _nameController = TextEditingController();
  final _categoryController = TextEditingController();
  final _costController = TextEditingController();
  final _sellingController = TextEditingController();
  final _quantityController = TextEditingController();
  final _minStockController = TextEditingController(text: '5');
  String _selectedColor = 'Black';

  // Optional fields
  final _barcodeController = TextEditingController();
  final _descriptionController = TextEditingController();

  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _costController.dispose();
    _sellingController.dispose();
    _quantityController.dispose();
    _minStockController.dispose();
    _barcodeController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final payload = {
        'name': _nameController.text.trim(),
        'color': _selectedColor,
        'category': _categoryController.text.trim(),
        'costPrice': double.parse(_costController.text.trim()),
        'sellingPrice': double.parse(_sellingController.text.trim()),
        'quantity': int.parse(_quantityController.text.trim()),
        'lowStockAlert': int.parse(_minStockController.text.trim()),
        if (_barcodeController.text.trim().isNotEmpty) 'barcode': _barcodeController.text.trim(),
        if (_descriptionController.text.trim().isNotEmpty) 'description': _descriptionController.text.trim(),
      };

      await ref.read(productsProvider.notifier).addProduct(payload);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Text('Product added successfully!'),
              ],
            ),
            backgroundColor: Color(0xFF2E7D32),
            behavior: SnackBarBehavior.floating,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'Add Product',
          style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.5, fontSize: 20),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ─── Required Fields ───────────────────────────────────
                  _SectionHeader(title: 'Product Details', icon: Icons.inventory_2_outlined),
                  const SizedBox(height: 16),
                  _FormCard(children: [
                    _buildField(
                      label: 'Product Name',
                      controller: _nameController,
                      hint: 'e.g. Cotton T-Shirt',
                      required: true,
                    ),
                    const SizedBox(height: 20),
                    _buildField(
                      label: 'Category',
                      controller: _categoryController,
                      hint: 'e.g. Clothing, Electronics',
                      required: true,
                    ),
                    const SizedBox(height: 20),
                    _buildColorDropdown(),
                  ]),

                  const SizedBox(height: 28),
                  _SectionHeader(title: 'Pricing & Stock', icon: Icons.currency_rupee_rounded),
                  const SizedBox(height: 16),
                  _FormCard(children: [
                    Row(
                      children: [
                        Expanded(
                          child: _buildField(
                            label: 'Cost Price',
                            controller: _costController,
                            hint: '0.00',
                            required: true,
                            isNumber: true,
                            prefix: '₹',
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildField(
                            label: 'Selling Price',
                            controller: _sellingController,
                            hint: '0.00',
                            required: true,
                            isNumber: true,
                            prefix: '₹',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: _buildField(
                            label: 'Initial Stock',
                            controller: _quantityController,
                            hint: '0',
                            required: true,
                            isNumber: true,
                            isInt: true,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildField(
                            label: 'Low Stock Alert',
                            controller: _minStockController,
                            hint: '5',
                            required: true,
                            isNumber: true,
                            isInt: true,
                          ),
                        ),
                      ],
                    ),
                  ]),

                  const SizedBox(height: 28),
                  _SectionHeader(title: 'Optional Details', icon: Icons.info_outline_rounded),
                  const SizedBox(height: 16),
                  _FormCard(children: [
                    _buildField(
                      label: 'Barcode',
                      controller: _barcodeController,
                      hint: 'Scan or enter barcode',
                    ),
                    const SizedBox(height: 20),
                    _buildField(
                      label: 'Description',
                      controller: _descriptionController,
                      hint: 'Product details, size, specifications...',
                      maxLines: 3,
                    ),
                  ]),

                  const SizedBox(height: 36),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isLoading ? null : () => context.pop(),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            side: const BorderSide(color: Color(0xFFE0E0E0)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: const Text('Cancel', style: TextStyle(color: Colors.black54, fontWeight: FontWeight.w600)),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: _isLoading ? null : _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF2E7D32),
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 22, height: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                                )
                              : const Text('Save Product', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildColorDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Color', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black54)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: _selectedColor,
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFF2E7D32), width: 2),
            ),
            filled: true,
            fillColor: Colors.white,
          ),
          items: kColorOptions.map((color) {
            return DropdownMenuItem<String>(
              value: color,
              child: Row(
                children: [
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: kColorMap[color],
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.black12),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(color, style: const TextStyle(fontWeight: FontWeight.w500)),
                ],
              ),
            );
          }).toList(),
          onChanged: (val) => setState(() => _selectedColor = val ?? 'Black'),
          validator: (val) => (val == null || val.isEmpty) ? 'Please select a color' : null,
        ),
      ],
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    String? hint,
    bool required = false,
    bool isNumber = false,
    bool isInt = false,
    String? prefix,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black54)),
            if (required) ...[
              const SizedBox(width: 4),
              const Text('*', style: TextStyle(color: Color(0xFF2E7D32), fontWeight: FontWeight.bold)),
            ],
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: isNumber
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Colors.black26),
            prefixText: prefix != null ? '$prefix ' : null,
            prefixStyle: const TextStyle(color: Colors.black54, fontWeight: FontWeight.w600),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFF2E7D32), width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Colors.red),
            ),
            filled: true,
            fillColor: Colors.white,
          ),
          validator: required
              ? (val) {
                  if (val == null || val.trim().isEmpty) return 'Required';
                  if (isInt && int.tryParse(val.trim()) == null) return 'Enter a whole number';
                  if (isNumber && double.tryParse(val.trim()) == null) return 'Enter a valid number';
                  if (isNumber && double.parse(val.trim()) < 0) return 'Cannot be negative';
                  return null;
                }
              : (val) {
                  if (isNumber && val != null && val.isNotEmpty && double.tryParse(val.trim()) == null) return 'Invalid number';
                  return null;
                },
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  const _SectionHeader({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF2E7D32)),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
      ],
    );
  }
}

class _FormCard extends StatelessWidget {
  final List<Widget> children;
  const _FormCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEEEEEE)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }
}
