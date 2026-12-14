import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class InventoryPdf {
  static bool _isExporting = false;

  static final PdfColor _primary = PdfColor.fromHex('#B84F2E');

  static final PdfColor _surface = PdfColor.fromHex('#F5E9D8');

  static double _price(Map<String, dynamic> item) {
    return double.tryParse(item['price'].toString()) ?? 0;
  }

  static int _quantity(Map<String, dynamic> item) {
    return int.tryParse(item['quantity'].toString()) ?? 0;
  }

  static String _money(double amount) {
    return 'PKR ${amount.toStringAsFixed(2)}';
  }

  static String _text(dynamic value) {
    return value?.toString() ?? '-';
  }

  static Future<List<Map<String, dynamic>>> _fetchRecords(String table) async {
    final records = <Map<String, dynamic>>[];
    int offset = 0;

    while (true) {
      final batch = await Supabase.instance.client
          .from(table)
          .select()
          .order('created_at', ascending: false)
          .order('id')
          .range(offset, offset + 499);

      if (batch.isEmpty) break;

      records.addAll(batch);
      offset += batch.length;
    }

    return records;
  }

  static Future<void> export(
    BuildContext context, {
    required bool isSales,
  }) async {
    if (_isExporting) return;

    _isExporting = true;

    try {
      final records = await _fetchRecords(isSales ? 'sales' : 'purchases');

      if (!context.mounted) return;

      if (records.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No records available to export')),
        );
        return;
      }

      final now = DateTime.now();

      final generatedDate = '${now.day}/${now.month}/${now.year}';

      final reportTitle = isSales ? 'Sales Report' : 'Purchase Report';

      final List<String> headers;
      final List<List<String>> rows = [];

      double grandTotal = 0;
      int totalQuantity = 0;

      for (final item in records) {
        grandTotal += _price(item) * _quantity(item);
        totalQuantity += _quantity(item);
      }

      if (isSales) {
        headers = [
          'Sale No.',
          'Product',
          'Unit Price',
          'Qty',
          'Subtotal',
          'Date',
          'Customer',
          'Contact',
          'Sale Total',
        ];

        final groups = <String, List<Map<String, dynamic>>>{};

        for (final item in records) {
          final key = item['sale_id']?.toString() ?? 'legacy-${item['id']}';

          groups.putIfAbsent(key, () => []);
          groups[key]!.add(item);
        }

        int saleNumber = 1;

        for (final items in groups.values) {
          double saleTotal = 0;

          for (final item in items) {
            saleTotal += _price(item) * _quantity(item);
          }

          for (int i = 0; i < items.length; i++) {
            final item = items[i];

            rows.add([
              '$saleNumber',
              _text(item['product_name']),
              _money(_price(item)),
              '${_quantity(item)}',
              _money(_price(item) * _quantity(item)),
              _text(item['date']),
              _text(item['customer_name']),
              _text(item['customer_contact']),
              i == items.length - 1 ? _money(saleTotal) : '',
            ]);
          }

          saleNumber++;
        }
      } else {
        headers = [
          'No.',
          'Product',
          'Unit Price',
          'Quantity',
          'Total',
          'Date',
          'Supplier',
          'Description',
        ];

        for (int i = 0; i < records.length; i++) {
          final item = records[i];

          rows.add([
            '${i + 1}',
            _text(item['product_name']),
            _money(_price(item)),
            '${_quantity(item)}',
            _money(_price(item) * _quantity(item)),
            _text(item['date']),
            _text(item['supplier']),
            _text(item['description']),
          ]);
        }
      }

      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(28),
          maxPages: 1000,

          header: (pageContext) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(18),
                  color: _primary,
                  child: pw.Column(
                    children: [
                      pw.Text(
                        'M&K INVENTORY MANAGEMENT SYSTEM',
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 22,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 6),
                      pw.Text(
                        reportTitle,
                        style: const pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),

                pw.SizedBox(height: 14),

                pw.Text(
                  'Generated Date: $generatedDate',
                  style: const pw.TextStyle(fontSize: 10),
                ),

                pw.SizedBox(height: 14),
              ],
            );
          },

          footer: (pageContext) {
            return pw.Column(
              children: [
                pw.Divider(color: _primary),

                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'M&K Inventory Management System',
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey700,
                      ),
                    ),

                    pw.Text(
                      'Page ${pageContext.pageNumber} '
                      'of ${pageContext.pagesCount}',
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  ],
                ),
              ],
            );
          },

          build: (pageContext) => [
            pw.TableHelper.fromTextArray(
              headers: headers,
              data: rows,

              headerDecoration: pw.BoxDecoration(color: _primary),

              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
                fontSize: 10,
              ),

              cellStyle: const pw.TextStyle(fontSize: 9),

              cellPadding: const pw.EdgeInsets.all(7),

              oddRowDecoration: pw.BoxDecoration(color: _surface),

              border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),

              cellAlignment: pw.Alignment.centerLeft,
            ),

            pw.SizedBox(height: 20),

            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: _surface,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Report Summary',
                    style: pw.TextStyle(
                      fontSize: 15,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),

                  pw.SizedBox(height: 10),

                  pw.Text('Total Product Entries: ${records.length}'),

                  pw.SizedBox(height: 5),

                  pw.Text('Total Quantity: $totalQuantity'),

                  pw.SizedBox(height: 10),

                  pw.Divider(),

                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'Grand Total',
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),

                      pw.Text(
                        _money(grandTotal),
                        style: pw.TextStyle(
                          color: _primary,
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );

      final bytes = await pdf.save();

      await Printing.layoutPdf(
        name: isSales ? 'MK_Sales_Report.pdf' : 'MK_Purchase_Report.pdf',
        format: PdfPageFormat.a4.landscape,
        dynamicLayout: false,
        onLayout: (_) async => bytes,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('PDF Export Error: $e')));
      }
    } finally {
      _isExporting = false;
    }
  }
}
