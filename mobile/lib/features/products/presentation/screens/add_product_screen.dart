import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/product_provider.dart';


/// Full color palette — name → hex value
const Map<String, Color> kColorMap = {
  // Reds
  'Red':        Color(0xFFEF5350),
  'Rose':       Color(0xFFEC407A),
  'Pink':       Color(0xFFF06292),
  'Crimson':    Color(0xFFC62828),
  // Oranges & Yellows
  'Orange':     Color(0xFFFF7043),
  'Amber':      Color(0xFFFFCA28),
  'Yellow':     Color(0xFFFDD835),
  'Lime':       Color(0xFFD4E157),
  // Greens
  'Green':      Color(0xFF43A047),
  'Teal':       Color(0xFF26A69A),
  'Mint':       Color(0xFF80CBC4),
  'Olive':      Color(0xFF827717),
  // Blues
  'Blue':       Color(0xFF1E88E5),
  'Sky':        Color(0xFF29B6F6),
  'Cyan':       Color(0xFF00BCD4),
  'Navy':       Color(0xFF1A237E),
  // Purples
  'Purple':     Color(0xFF8E24AA),
  'Violet':     Color(0xFF7E57C2),
  'Indigo':     Color(0xFF3949AB),
  'Lavender':   Color(0xFFCE93D8),
  // Browns & Neutrals
  'Brown':      Color(0xFF6D4C41),
  'Tan':        Color(0xFFBCAAA4),
  'Beige':      Color(0xFFF5E6C8),
  'Gold':       Color(0xFFFFD54F),
  // Blacks, Grays & White
  'Black':      Color(0xFF212121),
  'Charcoal':   Color(0xFF37474F),
  'Gray':       Color(0xFF757575),
  'Silver':     Color(0xFFBDBDBD),
  'White':      Color(0xFFF5F5F5),
  'Off-White':  Color(0xFFFAFAFA),
};

const List<String> kColorOptions = [
  'Red', 'Rose', 'Pink', 'Crimson',
  'Orange', 'Amber', 'Yellow', 'Lime',
  'Green', 'Teal', 'Mint', 'Olive',
  'Blue', 'Sky', 'Cyan', 'Navy',
  'Purple', 'Violet', 'Indigo', 'Lavender',
  'Brown', 'Tan', 'Beige', 'Gold',
  'Black', 'Charcoal', 'Gray', 'Silver', 'White', 'Off-White',
];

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
        // ── Label + selected swatch preview ──────────────────────────
        Row(
          children: [
            const Text('Color', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black54)),
            const SizedBox(width: 6),
            const Text('*', style: TextStyle(color: Color(0xFF2E7D32), fontWeight: FontWeight.bold)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: kColorMap[_selectedColor]!.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: kColorMap[_selectedColor]!, width: 1.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 12, height: 12,
                    decoration: BoxDecoration(
                      color: kColorMap[_selectedColor],
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.black12),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _selectedColor,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: kColorMap[_selectedColor]!.computeLuminance() > 0.6
                          ? const Color(0xFF424242)
                          : kColorMap[_selectedColor],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // ── Color grid palette ────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8F9FA),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE0E0E0)),
          ),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: kColorOptions.map((colorName) {
              final color = kColorMap[colorName]!;
              final isSelected = _selectedColor == colorName;
              final isLight = color.computeLuminance() > 0.75;
              return GestureDetector(
                onTap: () => setState(() => _selectedColor = colorName),
                child: Tooltip(
                  message: colorName,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF2E7D32)
                            : isLight ? const Color(0xFFBDBDBD) : Colors.transparent,
                        width: isSelected ? 2.5 : 1,
                      ),
                      boxShadow: isSelected
                          ? [BoxShadow(color: color.withValues(alpha: 0.45), blurRadius: 8, offset: const Offset(0, 3))]
                          : [],
                    ),
                    child: isSelected
                        ? Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: color.computeLuminance() > 0.6 ? Colors.black87 : Colors.white,
                          )
                        : null,
                  ),
                ),
              );
            }).toList(),
          ),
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
