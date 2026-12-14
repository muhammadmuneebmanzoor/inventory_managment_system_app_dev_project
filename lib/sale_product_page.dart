import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_theme.dart';

class SaleProductPage extends StatefulWidget {
  const SaleProductPage({super.key});

  @override
  State<SaleProductPage> createState() => _SaleProductPageState();
}

class _SaleItem {
  String? productId;
  int quantity = 1;
}

class _SaleProductPageState extends State<SaleProductPage> {
  final _formKey = GlobalKey<FormState>();

  final _dateController = TextEditingController();
  final _customerNameController = TextEditingController();
  final _customerContactController = TextEditingController();

  List<Map<String, dynamic>> _products = [];
  final List<_SaleItem> _items = [_SaleItem()];

  bool _isLoading = false;
  bool _loadingProducts = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _fetchProducts();
  }

  Future<void> _fetchProducts() async {
    setState(() {
      _loadingProducts = true;
      _loadError = null;
    });

    try {
      final data = await Supabase.instance.client
          .from('products')
          .select('id, name, price, quantity')
          .order('name');

      if (!mounted) return;

      setState(() {
        _products = List<Map<String, dynamic>>.from(data);
        _loadingProducts = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loadError = e.toString();
        _loadingProducts = false;
      });
    }
  }

  Map<String, dynamic>? _getProduct(String? id) {
    if (id == null) return null;

    for (final product in _products) {
      if (product['id'].toString() == id) {
        return product;
      }
    }

    return null;
  }

  int _availableStock(_SaleItem item) {
    final product = _getProduct(item.productId);

    return int.tryParse(product?['quantity'].toString() ?? '') ?? 0;
  }

  bool _isAvailable(Map<String, dynamic> product) {
    final quantity = int.tryParse(product['quantity'].toString()) ?? 0;

    final price = double.tryParse(product['price'].toString());

    return quantity > 0 && price != null && price.isFinite && price >= 0;
  }

  int _unitPriceInCents(_SaleItem item) {
    final product = _getProduct(item.productId);

    final price = double.tryParse(product?['price'].toString() ?? '') ?? 0;

    if (!price.isFinite || price < 0) return 0;

    return (price * 100).round();
  }

  double _unitPrice(_SaleItem item) {
    return _unitPriceInCents(item) / 100;
  }

  double _subtotal(_SaleItem item) {
    return (_unitPriceInCents(item) * item.quantity) / 100;
  }

  double get _grandTotal {
    int total = 0;

    for (final item in _items) {
      total += _unitPriceInCents(item) * item.quantity;
    }

    return total / 100;
  }

  bool _selectedElsewhere(String id, _SaleItem current) {
    return _items.any((item) => item != current && item.productId == id);
  }

  void _addItem() {
    final availableProducts = _products.where(_isAvailable).length;

    if (_items.length >= availableProducts) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No more available products to add')),
      );
      return;
    }

    setState(() {
      _items.add(_SaleItem());
    });
  }

  void _removeItem(_SaleItem item) {
    if (_items.length <= 1) return;

    setState(() {
      _items.remove(item);
    });
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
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

  Future<void> _completeSale() async {
    if (_isLoading) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      final client = Supabase.instance.client;

      final saleItems = _items.map((item) {
        return {'product_id': item.productId, 'quantity': item.quantity};
      }).toList();

      final result = await client.rpc(
        'record_inventory_sale',
        params: {
          'p_items': saleItems,
          'p_date': _dateController.text.trim(),
          'p_customer_name': _customerNameController.text.trim(),
          'p_customer_contact': _customerContactController.text.trim(),
        },
      );

      final total = double.tryParse(result.toString()) ?? _grandTotal;

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Success'),
          content: Text(
            'Sale recorded successfully!\n\n'
            'Total Amount: PKR ${total.toStringAsFixed(2)}',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to save sale: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _dateController.dispose();
    _customerNameController.dispose();
    _customerContactController.dispose();
    super.dispose();
  }

  Widget _buildItem(_SaleItem item, int index) {
    final availableStock = _availableStock(item);

    return Card(
      key: ObjectKey(item),
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Item ${index + 1}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),

                if (_items.length > 1)
                  IconButton(
                    onPressed: _isLoading ? null : () => _removeItem(item),
                    icon: const Icon(
                      Icons.delete_outline,
                      color: AppColors.terracotta,
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 12),

            const Text(
              'Product Name',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 6),

            DropdownButtonFormField<String>(
              initialValue: item.productId,
              dropdownColor: AppColors.surface,
              isExpanded: true,
              decoration: const InputDecoration(hintText: 'Select Product'),
              items: _products.map((product) {
                final id = product['id'].toString();
                final name = product['name'].toString();

                final enabled =
                    _isAvailable(product) && !_selectedElsewhere(id, item);

                return DropdownMenuItem<String>(
                  value: id,
                  enabled: enabled,
                  child: Text(
                    '$name (Stock: ${product['quantity']})',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: enabled
                          ? AppColors.textPrimary
                          : AppColors.textMuted,
                    ),
                  ),
                );
              }).toList(),
              onChanged: _isLoading
                  ? null
                  : (value) {
                      setState(() {
                        item.productId = value;
                        item.quantity = 1;
                      });
                    },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Select a product';
                }

                if (_selectedElsewhere(value, item)) {
                  return 'Product already selected';
                }

                if (availableStock <= 0) {
                  return 'Product is out of stock';
                }

                return null;
              },
            ),

            const SizedBox(height: 16),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Unit Price',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),

                      const SizedBox(height: 6),

                      InputDecorator(
                        decoration: const InputDecoration(),
                        child: Text(
                          'PKR ${_unitPrice(item).toStringAsFixed(2)}',
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Quantity',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),

                      const SizedBox(height: 6),

                      TextFormField(
                        key: ValueKey(item.productId),
                        initialValue: item.quantity == 0
                            ? ''
                            : item.quantity.toString(),
                        enabled: item.productId != null && !_isLoading,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(hintText: 'Quantity'),
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,

                          TextInputFormatter.withFunction((oldValue, newValue) {
                            if (newValue.text.isEmpty) {
                              return newValue;
                            }

                            final quantity = int.tryParse(newValue.text);

                            if (quantity == null || quantity > availableStock) {
                              return oldValue;
                            }

                            return newValue;
                          }),
                        ],
                        onChanged: (value) {
                          setState(() {
                            item.quantity = int.tryParse(value) ?? 0;
                          });
                        },
                        validator: (value) {
                          if (item.productId == null) {
                            return null;
                          }

                          final quantity = int.tryParse(value ?? '');

                          if (quantity == null || quantity <= 0) {
                            return 'Invalid quantity';
                          }

                          if (quantity > availableStock) {
                            return 'Max: $availableStock';
                          }

                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            Text(
              'Available Stock: $availableStock',
              style: TextStyle(
                color: availableStock > 0 ? AppColors.sage : AppColors.rose,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            const Divider(color: AppColors.border),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Subtotal',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),

                Text(
                  'PKR ${_subtotal(item).toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: AppColors.terracotta,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sale Product')),

      body: _loadingProducts
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Error: $_loadError'),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _fetchProducts,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          : !_products.any(_isAvailable)
          ? const Center(child: Text('No products available in stock'))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Sale Items',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 16),

                    for (int i = 0; i < _items.length; i++)
                      _buildItem(_items[i], i),

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton.icon(
                        onPressed: _isLoading ? null : _addItem,
                        icon: const Icon(
                          Icons.add,
                          color: AppColors.terracotta,
                        ),
                        label: const Text(
                          'Add Item',
                          style: TextStyle(
                            color: AppColors.terracotta,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.terracotta),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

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
                        hintText: 'Tap to select date',
                        suffixIcon: Icon(Icons.calendar_today),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Required'
                          : null,
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Customer Name',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),

                    const SizedBox(height: 6),

                    TextFormField(
                      controller: _customerNameController,
                      enabled: !_isLoading,
                      decoration: const InputDecoration(
                        hintText: 'Ex: John Doe',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Required'
                          : null,
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Customer Contact',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),

                    const SizedBox(height: 6),

                    TextFormField(
                      controller: _customerContactController,
                      enabled: !_isLoading,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        hintText: 'Ex: 923214567890',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Required';
                        }

                        if (RegExp(r'[^0-9]').hasMatch(value) ||
                            value.trim().length < 8) {
                          return 'Enter a valid contact';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 24),

                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Grand Total',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                            Flexible(
                              child: Text(
                                'PKR ${_grandTotal.toStringAsFixed(2)}',
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  color: AppColors.terracotta,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    ElevatedButton(
                      onPressed: _isLoading ? null : _completeSale,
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

                          const Text('Save Sale'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
