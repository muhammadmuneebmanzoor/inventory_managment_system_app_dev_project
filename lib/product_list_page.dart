import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_theme.dart';
import 'add_product_page.dart';

class ProductListPage extends StatefulWidget {
  const ProductListPage({super.key});

  @override
  State<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage> {
  late Future<List<Map<String, dynamic>>> _productsFuture;

  @override
  void initState() {
    super.initState();
    _productsFuture = _fetchProducts();
  }

  Future<List<Map<String, dynamic>>> _fetchProducts() async {
    return await Supabase.instance.client
        .from('products')
        .select()
        .order('created_at', ascending: false);
  }

  Future<void> _refreshProducts() async {
    if (!mounted) return;

    final future = _fetchProducts();

    setState(() {
      _productsFuture = future;
    });

    try {
      await future;
    } catch (_) {}
  }

  Future<void> _editProduct(Map<String, dynamic> product) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => EditProductPage(product: product)),
    );

    if (updated == true && mounted) {
      await _refreshProducts();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Product updated successfully!')),
      );
    }
  }

  Widget _buildDetail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.textMuted,
              ),
            ),
          ),

          const SizedBox(width: 8),

          Expanded(
            child: Text(
              value.isEmpty ? 'N/A' : value,
              style: const TextStyle(color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(Map<String, dynamic> item) {
    final name = item['name']?.toString() ?? '';

    final price = double.tryParse(item['price'].toString()) ?? 0;

    final quantity = int.tryParse(item['quantity'].toString()) ?? 0;

    final supplier = item['supplier']?.toString() ?? '';

    final date = item['date']?.toString() ?? '';

    final description = item['description']?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.oasis,
                  child: Icon(Icons.inventory_2, color: AppColors.onPrimary),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        'PKR ${price.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.terracotta,
                        ),
                      ),
                    ],
                  ),
                ),

                IconButton(
                  tooltip: 'Edit Product',
                  onPressed: () => _editProduct(item),
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.terracotta,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            const Divider(color: AppColors.border),

            const SizedBox(height: 8),

            _buildDetail('Quantity', quantity.toString()),

            _buildDetail('Supplier', supplier),

            _buildDetail('Date', date),

            _buildDetail('Description', description),

            const SizedBox(height: 8),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: quantity > 0
                    ? AppColors.sage.withValues(alpha: 0.12)
                    : AppColors.rose.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                quantity > 0 ? 'In Stock' : 'Out of Stock',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: quantity > 0 ? AppColors.sage : AppColors.rose,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Product List'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddProductPage()),
              );

              if (mounted) {
                _refreshProducts();
              }
            },
          ),
        ],
      ),

      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _productsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final products = snapshot.data ?? [];

          if (products.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refreshProducts,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 150),
                  Center(
                    child: Text(
                      'No products added yet',
                      style: TextStyle(
                        fontSize: 16,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refreshProducts,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: products.length,
              itemBuilder: (context, index) {
                return _buildProductCard(products[index]);
              },
            ),
          );
        },
      ),
    );
  }
}

// EDIT PRODUCT SCREEN

class EditProductPage extends StatefulWidget {
  final Map<String, dynamic> product;

  const EditProductPage({super.key, required this.product});

  @override
  State<EditProductPage> createState() => _EditProductPageState();
}

class _EditProductPageState extends State<EditProductPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _quantityController;
  late final TextEditingController _dateController;
  late final TextEditingController _descriptionController;

  String? _selectedSupplier;
  List<String> _suppliers = [];

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    final product = widget.product;

    _nameController = TextEditingController(
      text: product['name']?.toString() ?? '',
    );

    _priceController = TextEditingController(
      text: product['price']?.toString() ?? '',
    );

    _quantityController = TextEditingController(
      text: product['quantity']?.toString() ?? '',
    );

    _dateController = TextEditingController(
      text: product['date']?.toString() ?? '',
    );

    _descriptionController = TextEditingController(
      text: product['description']?.toString() ?? '',
    );

    final supplier = product['supplier']?.toString() ?? '';

    if (supplier.isNotEmpty) {
      _selectedSupplier = supplier;
      _suppliers = [supplier];
    }

    _fetchSuppliers();
  }

  Future<void> _fetchSuppliers() async {
    try {
      final data = await Supabase.instance.client
          .from('vendors')
          .select('company');

      final suppliers = data
          .map((item) => item['company']?.toString() ?? '')
          .where((name) => name.isNotEmpty)
          .toSet();

      if (_selectedSupplier != null) {
        suppliers.add(_selectedSupplier!);
      }

      if (!mounted) return;

      setState(() {
        _suppliers = suppliers.toList()..sort();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to load supplier list')),
        );
      }
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );

    if (picked != null && mounted) {
      setState(() {
        _dateController.text = '${picked.day}/${picked.month}/${picked.year}';
      });
    }
  }

  Future<void> _updateProduct() async {
    if (_isLoading) return;

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final client = Supabase.instance.client;

      final quantity = int.parse(_quantityController.text.trim());

      final oldQuantity = int.tryParse(widget.product['quantity'].toString());

      final updates = <String, dynamic>{
        'name': _nameController.text.trim(),
        'price': double.parse(_priceController.text.trim()),
        'date': _dateController.text.trim(),
        'supplier': _selectedSupplier,
        'description': _descriptionController.text.trim(),
      };

      // Only change stock if the quantity was edited.
      if (quantity != oldQuantity) {
        updates['quantity'] = quantity;
      }

      var query = client
          .from('products')
          .update(updates)
          .eq('id', widget.product['id']);

      // Prevent overwriting stock that changed during editing.
      if (quantity != oldQuantity) {
        if (oldQuantity == null) {
          query = query.isFilter('quantity', null);
        } else {
          query = query.eq('quantity', oldQuantity);
        }
      }

      final updated = await query.select('id');

      if (updated.isEmpty) {
        throw Exception(
          'Product could not be updated. '
          'Stock may have changed. '
          'Go back, refresh and try again.',
        );
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    _dateController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Widget _buildField(
    String label,
    TextEditingController controller, {
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),

          const SizedBox(height: 6),

          TextFormField(
            controller: controller,
            enabled: !_isLoading,
            keyboardType: keyboardType,
            validator:
                validator ??
                (value) {
                  return value == null || value.trim().isEmpty
                      ? 'Required'
                      : null;
                },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Product')),

      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: AppColors.surface,
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Container(
                  width: 120,
                  height: 100,
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    Icons.inventory_2,
                    size: 40,
                    color: AppColors.terracotta,
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildField('Product Name', _nameController),

                    _buildField(
                      'Product Price (PKR)',
                      _priceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (value) {
                        final price = double.tryParse(value?.trim() ?? '');

                        if (price == null || !price.isFinite || price <= 0) {
                          return 'Enter a valid price';
                        }

                        return null;
                      },
                    ),

                    _buildField(
                      'Quantity',
                      _quantityController,
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        final quantity = int.tryParse(value?.trim() ?? '');

                        if (quantity == null || quantity < 0) {
                          return 'Enter a valid quantity';
                        }

                        return null;
                      },
                    ),

                    const Text(
                      'Date',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),

                    const SizedBox(height: 6),

                    TextFormField(
                      controller: _dateController,
                      readOnly: true,
                      enabled: !_isLoading,
                      onTap: _selectDate,
                      decoration: const InputDecoration(
                        suffixIcon: Icon(Icons.calendar_today),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Required'
                          : null,
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Supplier',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),

                    const SizedBox(height: 6),

                    DropdownButtonFormField<String>(
                      initialValue: _selectedSupplier,
                      isExpanded: true,
                      dropdownColor: AppColors.surface,
                      hint: const Text('Select Supplier'),
                      items: _suppliers.map((supplier) {
                        return DropdownMenuItem<String>(
                          value: supplier,
                          child: Text(supplier),
                        );
                      }).toList(),
                      onChanged: _isLoading
                          ? null
                          : (value) {
                              setState(() {
                                _selectedSupplier = value;
                              });
                            },
                      validator: (value) => value == null || value.isEmpty
                          ? 'Select Supplier'
                          : null,
                    ),

                    const SizedBox(height: 16),

                    _buildField('Description', _descriptionController),

                    const SizedBox(height: 8),

                    ElevatedButton(
                      onPressed: _isLoading ? null : _updateProduct,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (_isLoading)
                            const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          else
                            const Icon(Icons.check),

                          const SizedBox(width: 8),

                          const Text('Update Product'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
