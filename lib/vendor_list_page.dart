import 'package:flutter/services.dart';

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
    _vendorsFuture = _fetchVendors();
  }

  Future<List<Map<String, dynamic>>> _fetchVendors() async {
    return await Supabase.instance.client
        .from('vendors')
        .select()
        .order('created_at', ascending: false);
  }

  Future<void> _refreshVendors() async {
    if (!mounted) return;

    final future = _fetchVendors();

    setState(() {
      _vendorsFuture = future;
    });

    try {
      await future;
    } catch (_) {}
  }

  Future<void> _editVendor(Map<String, dynamic> vendor) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => EditVendorPage(vendor: vendor)),
    );

    if (updated == true && mounted) {
      await _refreshVendors();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vendor updated successfully!')),
      );
    }
  }

  Widget _buildDetail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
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
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVendorCard(Map<String, dynamic> item) {
    final company = item['company']?.toString() ?? '';

    final name = item['name']?.toString() ?? '';

    final address = item['address']?.toString() ?? '';

    final contact = item['contact']?.toString() ?? '';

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
                  backgroundColor: AppColors.terracotta,
                  child: Icon(Icons.business, color: AppColors.onPrimary),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Text(
                    company,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),

                IconButton(
                  tooltip: 'Edit Vendor',
                  onPressed: () => _editVendor(item),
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

            _buildDetail('Supplier Name', name),

            _buildDetail('Address', address),

            _buildDetail('Contact No', contact),
          ],
        ),
      ),
    );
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
                MaterialPageRoute(builder: (_) => const AddVendorPage()),
              );

              if (mounted) {
                _refreshVendors();
              }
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
            return RefreshIndicator(
              onRefresh: _refreshVendors,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 150),
                  Center(
                    child: Text(
                      'No vendors added yet',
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
            onRefresh: _refreshVendors,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: vendors.length,
              itemBuilder: (context, index) {
                return _buildVendorCard(vendors[index]);
              },
            ),
          );
        },
      ),
    );
  }
}

// EDIT VENDOR SCREEN

class EditVendorPage extends StatefulWidget {
  final Map<String, dynamic> vendor;

  const EditVendorPage({super.key, required this.vendor});

  @override
  State<EditVendorPage> createState() => _EditVendorPageState();
}

class _EditVendorPageState extends State<EditVendorPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _companyController;
  late final TextEditingController _addressController;
  late final TextEditingController _contactController;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    final vendor = widget.vendor;

    _nameController = TextEditingController(
      text: vendor['name']?.toString() ?? '',
    );

    _companyController = TextEditingController(
      text: vendor['company']?.toString() ?? '',
    );

    _addressController = TextEditingController(
      text: vendor['address']?.toString() ?? '',
    );

    _contactController = TextEditingController(
      text: vendor['contact']?.toString() ?? '',
    );
  }

  Future<void> _updateVendor() async {
    if (_isLoading) return;

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final updated = await Supabase.instance.client
          .from('vendors')
          .update({
            'name': _nameController.text.trim(),
            'company': _companyController.text.trim(),
            'address': _addressController.text.trim(),
            'contact': _contactController.text.trim(),
          })
          .eq('id', widget.vendor['id'])
          .select('id');

      if (updated.isEmpty) {
        throw Exception('Vendor could not be updated');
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
    _companyController.dispose();
    _addressController.dispose();
    _contactController.dispose();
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
            keyboardType: keyboardType == TextInputType.phone
                ? TextInputType.number
                : keyboardType,
            inputFormatters: keyboardType == TextInputType.phone
                ? [FilteringTextInputFormatter.digitsOnly]
                : null,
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
      appBar: AppBar(title: const Text('Edit Vendor')),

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
                    Icons.business,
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
                    _buildField('Supplier Name', _nameController),

                    _buildField('Company', _companyController),

                    _buildField('Address', _addressController),

                    _buildField(
                      'Contact No',
                      _contactController,
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Required';
                        }

                        if (RegExp(r'[^0-9]').hasMatch(value) ||
                            value.trim().length < 8) {
                          return 'Enter a valid contact number';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 8),

                    ElevatedButton(
                      onPressed: _isLoading ? null : _updateVendor,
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

                          const Text('Update Vendor'),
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
