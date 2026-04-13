import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/admin_database_service.dart';
import '../models/pricing_setting.dart';
import '../models/invoice.dart';

class CreateInvoiceScreen extends StatefulWidget {
  final Map<String, dynamic> record;

  const CreateInvoiceScreen({super.key, required this.record});

  @override
  State<CreateInvoiceScreen> createState() => _CreateInvoiceScreenState();
}

class _CreateInvoiceScreenState extends State<CreateInvoiceScreen> {
  final _dbService = AdminDatabaseService();
  List<PricingSetting> _availablePrices = [];
  final List<InvoiceItem> _selectedItems = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPricing();
  }

  Future<void> _loadPricing() async {
    final prices = await _dbService.getPricingSettings();
    setState(() {
      _availablePrices = prices;
      _isLoading = false;
      
      final diagnosisPrice = prices.where((p) => p.type == 'diagnosis').firstOrNull;
      if (diagnosisPrice != null) {
        _selectedItems.add(InvoiceItem(name: diagnosisPrice.name, price: diagnosisPrice.price));
      }
    });
  }

  double get _total => _selectedItems.fold(0, (sum, item) => sum + item.price);

  Future<void> _generateInvoice() async {
    setState(() => _isLoading = true);
    try {
      final invoice = Invoice(
        id: '',
        patientId: widget.record['patientId'] ?? widget.record['userId'],
        patientName: widget.record['patientName'] ?? 'مريض',
        items: _selectedItems,
        totalAmount: _total,
        status: 'unpaid',
        createdAt: DateTime.now(),
        appointmentId: widget.record[r'$id'],
        recordId: widget.record[r'$id'],
      );

      await _dbService.createInvoice(invoice);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إصدار الفاتورة بنجاح'), backgroundColor: Colors.green),
        );
        context.pop();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 80,
        title: Text('إصدار فاتورة', style: GoogleFonts.notoSansArabic()),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildPatientHeader(),
                  const SizedBox(height: 20),
                  Text('الخدمات المضافة:', style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold)),
                  Expanded(
                    child: ListView.builder(
                      itemCount: _selectedItems.length,
                      itemBuilder: (context, index) {
                        final item = _selectedItems[index];
                        return ListTile(
                          title: Text(item.name),
                          trailing: Text('${item.price} DA'),
                          onLongPress: () => setState(() => _selectedItems.removeAt(index)),
                        );
                      },
                    ),
                  ),
                  const Divider(),
                  _buildAddServiceSection(),
                  const SizedBox(height: 20),
                  _buildTotalSection(),
                ],
              ),
            ),
    );
  }

  Widget _buildPatientHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const CircleAvatar(child: Icon(Icons.person)),
          const SizedBox(width: 15),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.record['patientName'] ?? 'مريض', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              Text('ID: ${widget.record['patientId'] ?? widget.record['userId']}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAddServiceSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('إضافة خدمة من القائمة:', style: GoogleFonts.notoSansArabic(fontSize: 14)),
        SizedBox(
          height: 50,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _availablePrices.length,
            itemBuilder: (context, index) {
              final p = _availablePrices[index];
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: ActionChip(
                  label: Text('${p.name} (${p.price} DA)'),
                  onPressed: () {
                    setState(() {
                      _selectedItems.add(InvoiceItem(name: p.name, price: p.price));
                    });
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTotalSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('الإجمالي الكلي:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text('$_total DA', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.green)),
            ],
          ),
          const SizedBox(height: 15),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _selectedItems.isEmpty ? null : _generateInvoice,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
              child: const Text('تأكيد وإصدار الفاتورة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}
