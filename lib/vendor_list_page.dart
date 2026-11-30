import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app_theme.dart';
import 'add_vendor_page.dart';

class VendorListPage extends StatefulWidget {
  const VendorListPage({super.key});

  @override
  State<VendorListPage> createState() => _VendorListPageState();
}

class _VendorListPageState extends State<VendorListPage> {
  late Future<List<Map<String, dynamic>>> _vendorsFuture;

  @override
  void initState() {
    super.initState();
    _refreshVendors();
  }

  void _refreshVendors() {
    setState(() {
      _vendorsFuture = Supabase.instance.client.from('vendors').select().order('created_at', ascending: false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vendor List'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AddVendorPage()),
              );
              _refreshVendors();
            },
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _vendorsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final vendors = snapshot.data ?? [];
          if (vendors.isEmpty) {
            return const Center(
              child: Text(
                'No vendors added yet',
                style: TextStyle(fontSize: 16, color: AppColors.textMuted),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: vendors.length,
            itemBuilder: (context, index) {
              final item = vendors[index];
              final company = item['company'] ?? '';
              final name = item['name'] ?? '';
              final contact = item['contact'] ?? '';

              return Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.terracotta,
                    child: Icon(Icons.business, color: AppColors.onPrimary),
                  ),
                  title: Text(company),
                  subtitle: Text('Contact: $name • $contact'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
