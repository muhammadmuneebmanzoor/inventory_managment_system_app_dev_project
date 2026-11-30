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
    _salesFuture = Supabase.instance.client.from('sales').select().order('created_at', ascending: false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sales Detail'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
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
                    return const Center(
                      child: Text(
                        'No sales recorded yet',
                        style: TextStyle(fontSize: 16, color: AppColors.textMuted),
                      ),
                    );
                  }
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.vertical,
                      child: DataTable(
                        border: TableBorder.all(color: AppColors.border),
                        headingRowColor: WidgetStateProperty.all(AppColors.surface),
                        columns: const [
                          DataColumn(
                            label: Text('No.', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                          DataColumn(
                            label: Text('Product Name', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                          DataColumn(
                            label: Text('Price', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                          DataColumn(
                            label: Text('Quantity', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                          DataColumn(
                            label: Text('Date', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                          DataColumn(
                            label: Text('Customer', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                          DataColumn(
                            label: Text('Contact', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ],
                        rows: sales.asMap().entries.map((entry) {
                          final idx = entry.key + 1;
                          final item = entry.value;
                          return DataRow(cells: [
                            DataCell(Text('$idx')),
                            DataCell(Text(item['product_name'] ?? '')),
                            DataCell(Text('\$${item['price']}')),
                            DataCell(Text('${item['quantity']}')),
                            DataCell(Text(item['date'] ?? '')),
                            DataCell(Text(item['customer_name'] ?? '')),
                            DataCell(Text(item['customer_contact'] ?? '')),
                          ]);
                        }).toList(),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.download),
              label: const Text('Export'),
            ),
          ],
        ),
      ),
    );
  }
}
