import 'inventory_pdf.dart';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_theme.dart';

class SalesDetailPage extends StatefulWidget {
  const SalesDetailPage({super.key});

  @override
  State<SalesDetailPage> createState() => _SalesDetailPageState();
}

class _SalesDetailPageState extends State<SalesDetailPage> {
  late Future<List<Map<String, dynamic>>> _salesFuture;

  @override
  void initState() {
    super.initState();
    _salesFuture = _fetchSales();
  }

  Future<List<Map<String, dynamic>>> _fetchSales() async {
    return await Supabase.instance.client
        .from('sales')
        .select()
        .order('created_at', ascending: false);
  }

  Future<void> _refreshSales() async {
    final future = _fetchSales();

    setState(() {
      _salesFuture = future;
    });

    try {
      await future;
    } catch (_) {
      // FutureBuilder displays the error.
    }
  }

  double _getPrice(Map<String, dynamic> item) {
    return double.tryParse(item['price'].toString()) ?? 0;
  }

  int _getQuantity(Map<String, dynamic> item) {
    return int.tryParse(item['quantity'].toString()) ?? 0;
  }

  Map<String, List<Map<String, dynamic>>> _groupSales(
    List<Map<String, dynamic>> sales,
  ) {
    final Map<String, List<Map<String, dynamic>>> groups = {};

    for (final sale in sales) {
      final key = sale['sale_id']?.toString() ?? 'legacy-${sale['id']}';

      groups.putIfAbsent(key, () => []);
      groups[key]!.add(sale);
    }

    return groups;
  }

  Widget _buildSaleCard(List<Map<String, dynamic>> items, int index) {
    final first = items.first;

    final customer = first['customer_name']?.toString() ?? '';

    final contact = first['customer_contact']?.toString() ?? '';

    final date = first['date']?.toString() ?? '';

    double grandTotal = 0;

    for (final item in items) {
      grandTotal += _getPrice(item) * _getQuantity(item);
    }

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
                  backgroundColor: AppColors.terracotta,
                  child: Icon(Icons.receipt_long, color: AppColors.onPrimary),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Text(
                    'Sale #${index + 1}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),

                Text(date, style: const TextStyle(color: AppColors.textMuted)),
              ],
            ),

            const SizedBox(height: 16),

            Text(
              'Customer: $customer',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 6),

            Text('Contact: $contact'),

            const SizedBox(height: 12),

            const Divider(color: AppColors.border),

            const Text(
              'Purchased Products',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),

            const SizedBox(height: 12),

            ...items.map((item) {
              final name = item['product_name']?.toString() ?? '';

              final price = _getPrice(item);
              final quantity = _getQuantity(item);
              final subtotal = price * quantity;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.oasis,
                      child: Icon(
                        Icons.inventory_2,
                        size: 18,
                        color: AppColors.onPrimary,
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),

                          const SizedBox(height: 4),

                          Text(
                            '$quantity x PKR ${price.toStringAsFixed(2)}',
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),

                    Text(
                      'PKR ${subtotal.toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              );
            }),

            const Divider(color: AppColors.border),

            const SizedBox(height: 8),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Amount',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),

                Flexible(
                  child: Text(
                    'PKR ${grandTotal.toStringAsFixed(2)}',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.terracotta,
                    ),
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
      appBar: AppBar(title: const Text('Sales Detail')),

      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _salesFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  final sales = snapshot.data ?? [];

                  if (sales.isEmpty) {
                    return RefreshIndicator(
                      onRefresh: _refreshSales,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          SizedBox(height: 150),
                          Center(
                            child: Text(
                              'No sales recorded yet',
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

                  final groupedSales = _groupSales(sales).values.toList();

                  return RefreshIndicator(
                    onRefresh: _refreshSales,
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: groupedSales.length,
                      itemBuilder: (context, index) {
                        return _buildSaleCard(groupedSales[index], index);
                      },
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 16),

            ElevatedButton.icon(
              onPressed: () => InventoryPdf.export(context, isSales: true),
              icon: const Icon(Icons.download),
              label: const Text('Export'),
            ),
          ],
        ),
      ),
    );
  }
}
