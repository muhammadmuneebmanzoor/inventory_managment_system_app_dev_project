import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_theme.dart';

class AddProductPage extends StatefulWidget {
  const AddProductPage({super.key});

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  String? _selectedSupplier;
  List<String> _suppliers = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchSuppliers();
  }

  Future<void> _fetchSuppliers() async {
    try {
      final data = await Supabase.instance.client
          .from('vendors')
          .select('company');

      if (mounted) {
        setState(() {
          _suppliers = List<String>.from(
            data.map((item) => item['company'] as String),
          ).toSet().toList();
        });
      }
    } catch (_) {}
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );

    if (picked != null && mounted) {
      setState(() {
        _dateController.text = "${picked.day}/${picked.month}/${picked.year}";
      });
    }
  }

  Future<void> _saveProduct() async {
    if (_isLoading) return;

    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        final client = Supabase.instance.client;

        final name = _nameController.text.trim();
        final price = double.parse(_priceController.text.trim());
        final quantity = int.parse(_quantityController.text.trim());
        final date = _dateController.text.trim();
        final supplier = _selectedSupplier ?? '';
        final description = _descriptionController.text.trim();

        await client.from('products').insert({
          'name': name,
          'price': price,
          'quantity': quantity,
          'date': date,
          'supplier': supplier,
          'description': description,
        });

        await client.from('purchases').insert({
          'product_name': name,
          'price': price,
          'quantity': quantity,
          'date': date,
          'supplier': supplier,
          'description': description,
        });

        await client.from('transactions').insert({
          'title': 'Purchase: $name',
          'subtitle':
              'Supplier: $supplier\n'
              'Product: $name\n'
              'Quantity: $quantity\n'
              'Unit Price: PKR ${price.toStringAsFixed(2)}\n'
              'Date: $date',
          'amount': '-PKR ${(price * quantity).toStringAsFixed(2)}',
          'type': 'purchase',
        });

        if (mounted) {
          Navigator.pop(context);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Product')),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: AppColors.surface,
              padding: const EdgeInsets.symmetric(vertical: 20.0),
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
              padding: const EdgeInsets.all(20.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Product Name',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),

                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(hintText: 'Ex: Bag'),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Product Price (PKR)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),

                    TextFormField(
                      controller: _priceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Ex: 500',
                        prefixText: 'PKR ',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Required';
                        }

                        final price = double.tryParse(v.trim());

                        if (price == null || !price.isFinite || price <= 0) {
                          return 'Enter a valid price';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Quantity',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),

                    TextFormField(
                      controller: _quantityController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(hintText: 'Ex: 20'),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Required';
                        }

                        final quantity = int.tryParse(v.trim());

                        if (quantity == null || quantity <= 0) {
                          return 'Enter a valid quantity';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Date',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),

                    TextFormField(
                      controller: _dateController,
                      readOnly: true,
                      onTap: () => _selectDate(context),
                      decoration: const InputDecoration(
                        hintText: 'Tap to select date',
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Supplier',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),

                    DropdownButtonFormField<String>(
                      dropdownColor: AppColors.surface,
                      initialValue: _selectedSupplier,
                      isExpanded: true,
                      hint: const Text('Select Supplier'),
                      items: _suppliers.isEmpty
                          ? null
                          : _suppliers.map((String supplier) {
                              return DropdownMenuItem<String>(
                                value: supplier,
                                child: Text(supplier),
                              );
                            }).toList(),
                      onChanged: _suppliers.isEmpty
                          ? null
                          : (newValue) {
                              setState(() {
                                _selectedSupplier = newValue;
                              });
                            },
                      validator: (v) =>
                          v == null || v.isEmpty ? 'Required' : null,
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Description',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),

                    TextFormField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(
                        hintText: 'Enter product description',
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                    ),

                    const SizedBox(height: 24),

                    ElevatedButton(
                      onPressed: _isLoading ? null : _saveProduct,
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
                          const Text('Save Product'),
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
