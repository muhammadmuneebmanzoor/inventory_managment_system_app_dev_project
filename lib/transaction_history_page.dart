import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app_theme.dart';

class TransactionHistoryPage extends StatefulWidget {
  const TransactionHistoryPage({super.key});

  @override
  State<TransactionHistoryPage> createState() => _TransactionHistoryPageState();
}

class _TransactionHistoryPageState extends State<TransactionHistoryPage> {
  late Future<List<Map<String, dynamic>>> _transactionsFuture;

  @override
  void initState() {
    super.initState();
    _transactionsFuture = Supabase.instance.client.from('transactions').select().order('created_at', ascending: false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction History'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _transactionsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final transactions = snapshot.data ?? [];
          if (transactions.isEmpty) {
            return const Center(
              child: Text(
                'No transactions recorded yet',
                style: TextStyle(fontSize: 16, color: AppColors.textMuted),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: transactions.length,
            itemBuilder: (context, index) {
              final item = transactions[index];
              final title = item['title'] ?? '';
              final subtitle = item['subtitle'] ?? '';
              final amount = item['amount'] ?? '';
              final type = item['type'] ?? 'sale';
              final isSale = type == 'sale';

              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isSale ? AppColors.sage : AppColors.terracotta,
                    child: Icon(
                      isSale ? Icons.arrow_downward : Icons.arrow_upward,
                      color: AppColors.onPrimary,
                    ),
                  ),
                  title: Text(title),
                  subtitle: Text(subtitle),
                  trailing: Text(
                    amount,
                    style: TextStyle(
                      color: isSale ? AppColors.sage : AppColors.terracotta,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
