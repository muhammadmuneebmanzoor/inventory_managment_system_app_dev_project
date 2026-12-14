import 'inventory_pdf.dart';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_theme.dart';

class PurchaseDetailPage extends StatefulWidget {
  const PurchaseDetailPage({super.key});

  @override
  State<PurchaseDetailPage> createState() => _PurchaseDetailPageState();
}

class _PurchaseDetailPageState extends State<PurchaseDetailPage> {
  late Future<List<Map<String, dynamic>>> _purchasesFuture;

  @override
  void initState() {
    super.initState();
    _purchasesFuture = Supabase.instance.client
        .from('purchases')
        .select()
        .order('created_at', ascending: false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Purchase Detail')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _purchasesFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  final purchases = snapshot.data ?? [];

                  if (purchases.isEmpty) {
                    return const Center(
                      child: Text(
                        'No purchases recorded yet',
                        style: TextStyle(
                          fontSize: 16,
                          color: AppColors.textMuted,
                        ),
                      ),
                    );
                  }

                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.vertical,
                      child: DataTable(
                        border: TableBorder.all(color: AppColors.border),
                        headingRowColor: WidgetStateProperty.all(
                          AppColors.surface,
                        ),
                        columns: const [
                          DataColumn(
                            label: Text(
                              'No.',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),

                          DataColumn(
                            label: Text(
                              'Product Name',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),

                          DataColumn(
                            label: Text(
                              'Price (PKR)',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),

                          DataColumn(
                            label: Text(
                              'Quantity',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),

                          DataColumn(
                            label: Text(
                              'Total Amount',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),

                          DataColumn(
                            label: Text(
                              'Date',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),

                          DataColumn(
                            label: Text(
                              'Supplier',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),

                          DataColumn(
                            label: Text(
                              'Description',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],

                        rows: purchases.asMap().entries.map((entry) {
                          final index = entry.key + 1;
                          final item = entry.value;

                          final price =
                              double.tryParse(item['price'].toString()) ?? 0;

                          final quantity =
                              int.tryParse(item['quantity'].toString()) ?? 0;

                          final total = price * quantity;

                          return DataRow(
                            cells: [
                              DataCell(Text('$index')),

                              DataCell(
                                Text(item['product_name']?.toString() ?? ''),
                              ),

                              DataCell(Text('PKR ${price.toStringAsFixed(2)}')),

                              DataCell(Text('$quantity')),

                              DataCell(
                                Text(
                                  'PKR ${total.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),

                              DataCell(Text(item['date']?.toString() ?? '')),

                              DataCell(
                                Text(item['supplier']?.toString() ?? ''),
                              ),

                              DataCell(
                                Text(item['description']?.toString() ?? ''),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 16),

            ElevatedButton.icon(
              onPressed: () => InventoryPdf.export(context, isSales: false),
              icon: const Icon(Icons.download),
              label: const Text('Export'),
            ),
          ],
        ),
      ),
    );
  }
}
