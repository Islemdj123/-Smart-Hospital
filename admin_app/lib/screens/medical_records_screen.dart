import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/admin_database_service.dart';
import 'create_invoice_screen.dart';
import 'patient_profile_screen.dart';

class MedicalRecordsScreen extends StatefulWidget {
  const MedicalRecordsScreen({super.key});

  @override
  State<MedicalRecordsScreen> createState() => _MedicalRecordsScreenState();
}

class _MedicalRecordsScreenState extends State<MedicalRecordsScreen>
    with SingleTickerProviderStateMixin {
  final _dbService = AdminDatabaseService();
  late TabController _tabController;
  final _searchController = TextEditingController();

  List<Map<String, dynamic>> _documents = [];
  List<Map<String, dynamic>> _records = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final docs = await _dbService.getAllMedicalDocuments();
      final records = await _dbService.getAllMedicalRecords();
      setState(() {
        _documents = docs;
        _records = records;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في تحميل البيانات: $e')),
        );
      }
    }
  }

  List<Map<String, dynamic>> _filterList(List<Map<String, dynamic>> list) {
    if (_searchQuery.isEmpty) return list;
    final query = _searchQuery.toLowerCase();
    return list.where((item) {
      final patientName = (item['patientName'] ?? '').toString().toLowerCase();
      final patientId = (item['patientId'] ?? item['userId'] ?? '').toString().toLowerCase();
      return patientName.contains(query) || patientId.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 80,
        title: Text(
          'السجلات والمستندات الطبية',
          style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold),
        ),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'المستندات'),
            Tab(text: 'الإجراءات/السجلات'),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText: 'بحث باسم المريض أو معرفه (ID)...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildList(_filterList(_documents), isDocument: true),
                      _buildList(_filterList(_records), isDocument: false),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(List<Map<String, dynamic>> items, {required bool isDocument}) {
    if (items.isEmpty) {
      return Center(
        child: Text(
          _searchQuery.isEmpty ? 'لا توجد بيانات' : 'لا توجد نتائج للبحث',
          style: GoogleFonts.notoSansArabic(color: Colors.grey),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: ListTile(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => PatientProfileScreen(
                    patientId: item['patientId'] ?? item['userId'] ?? '',
                    patientName: item['patientName'] ?? 'مريض غير معروف',
                  ),
                ),
              );
            },
            leading: CircleAvatar(
              backgroundColor: isDocument ? Colors.blue[50] : Colors.green[50],
              child: Icon(
                isDocument ? Icons.description : Icons.medical_information,
                color: isDocument ? Colors.blue : Colors.green,
              ),
            ),
            title: Text(
              item['patientName'] ?? 'مريض غير معروف',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ID: ${item['patientId'] ?? item['userId'] ?? 'N/A'}'),
                if (isDocument)
                  Text('الملف: ${item['fileName'] ?? 'وثيقة'}')
                else
                  Text('النوع: ${item['type'] ?? 'إجراء'} - ${item['reason'] ?? ''}'),
              ],
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  (item['uploadedAt'] ?? item['timestamp'] ?? item['appointmentDate'] ?? '')
                      .toString()
                      .split('T')[0],
                  style: const TextStyle(fontSize: 10),
                ),
                if (!isDocument)
                  IconButton(
                    icon: const Icon(Icons.receipt_long, color: Colors.blue, size: 20),
                    tooltip: 'إصدار فاتورة',
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => CreateInvoiceScreen(record: item),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }
}
