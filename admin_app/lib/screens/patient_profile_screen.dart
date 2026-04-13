import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/admin_database_service.dart';
import '../models/invoice.dart';

class PatientProfileScreen extends StatefulWidget {
  final String patientId;
  final String patientName;

  const PatientProfileScreen({
    super.key,
    required this.patientId,
    required this.patientName,
  });

  @override
  State<PatientProfileScreen> createState() => _PatientProfileScreenState();
}

class _PatientProfileScreenState extends State<PatientProfileScreen>
    with SingleTickerProviderStateMixin {
  final _dbService = AdminDatabaseService();
  late TabController _tabController;

  List<Map<String, dynamic>> _patientDocuments = [];
  List<Map<String, dynamic>> _doctorDocuments = [];
  List<Map<String, dynamic>> _medicalRecords = [];
  List<Invoice> _invoices = [];
  Map<String, dynamic>? _patientProfile;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _dbService.getUserProfile(widget.patientId).catchError((e) {
          print('Error profile: $e');
          return null;
        }),
        _dbService.getPatientMedicalDocuments(widget.patientId).catchError((e) {
          print('Error docs: $e');
          return <Map<String, dynamic>>[];
        }),
        _dbService.getPatientMedicalRecords(widget.patientId).catchError((e) {
          print('Error records: $e');
          return <Map<String, dynamic>>[];
        }),
        _dbService.getPatientInvoices(widget.patientId).catchError((e) {
          print('Error invoices: $e');
          return <Invoice>[];
        }),
      ]);

      setState(() {
        _patientProfile = results[0] as Map<String, dynamic>?;
        final allDocs = results[1] as List<Map<String, dynamic>>;
        _medicalRecords = results[2] as List<Map<String, dynamic>>;
        _invoices = results[3] as List<Invoice>;

        // Filter documents: patient uploads vs doctor uploads
        _patientDocuments = allDocs.where((doc) => 
          doc['doctorId'] == 'none' || doc['doctorId'] == null || doc['doctorId'] == ''
        ).toList();
        _doctorDocuments = allDocs.where((doc) => 
          doc['doctorId'] != 'none' && doc['doctorId'] != null && doc['doctorId'] != ''
        ).toList();
        
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ عام في تحميل البيانات: $e')),
        );
      }
    }
  }

  Future<void> _confirmInvoice(String invoiceId) async {
    try {
      await _dbService.confirmInvoice(invoiceId);
      _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تأكيد الفاتورة بنجاح')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e')),
        );
      }
    }
  }

  Future<void> _payInvoice(String invoiceId) async {
    try {
      await _dbService.markInvoiceAsPaid(invoiceId);
      _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تأكيد الدفع بنجاح')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e')),
        );
      }
    }
  }

  bool _isSyncing = false;

  Future<void> _syncInvoices() async {
    setState(() => _isSyncing = true);
    try {
      await _dbService.syncMissingInvoices(widget.patientId, widget.patientName);
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تمت مزامنة الفواتير القديمة بنجاح'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ أثناء المزامنة: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 100,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.patientName, style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold)),
            Text('ID: ${widget.patientId}', style: const TextStyle(fontSize: 12)),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'المعلومات الشخصية'),
            Tab(text: 'مستندات المريض'),
            Tab(text: 'سجلات ووصفات الطبيب'),
            Tab(text: 'نتائج المخبر'),
            Tab(text: 'الفواتير'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildPersonalInfoTab(),
                _buildDocumentsList(_patientDocuments),
                _buildDoctorRecordsAndDocsTab(),
                _buildRecordsList(_medicalRecords.where((r) => r['type'] == 'lab_result').toList()),
                _buildInvoicesList(_invoices),
              ],
            ),
    );
  }

  Widget _buildPersonalInfoTab() {
    if (_patientProfile == null) return _buildEmptyState();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInfoRow(Icons.person, 'الاسم الكامل', _patientProfile!['fullName'] ?? 'N/A'),
              _buildInfoRow(Icons.email, 'البريد الإلكتروني', _patientProfile!['email'] ?? 'N/A'),
              _buildInfoRow(Icons.phone, 'رقم الهاتف', _patientProfile!['phone'] ?? 'غير متوفر'),
              _buildInfoRow(Icons.cake, 'تاريخ الميلاد', _patientProfile!['birthDate'] ?? 'غير متوفر'),
              _buildInfoRow(Icons.wc, 'الجنس', _patientProfile!['gender'] ?? 'غير متوفر'),
              _buildInfoRow(Icons.location_on, 'العنوان', _patientProfile!['address'] ?? 'غير متوفر'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue, size: 20),
          const SizedBox(width: 12),
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  String _cleanFileName(String? fileName) {
    if (fileName == null || fileName.isEmpty) return 'مستند';
    if (fileName.startsWith('Prescription_')) return 'وصفة طبية';
    if (fileName.startsWith('LabResult_')) return 'نتيجة مخبرية';
    return fileName;
  }

  Widget _buildDoctorRecordsAndDocsTab() {
    final diagnosisRecords = _medicalRecords.where((r) => r['type'] == 'diagnosis').toList();
    
    if (diagnosisRecords.isEmpty && _doctorDocuments.isEmpty) return _buildEmptyState();
    
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_doctorDocuments.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Text('وصفات طبية ومستندات مرفوعة', style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold, color: Colors.blue)),
          ),
          ..._doctorDocuments.map((doc) => Card(
            child: ListTile(
              leading: const Icon(Icons.description, color: Colors.orange),
              title: Text(_cleanFileName(doc['fileName'])),
              subtitle: Text('تاريخ الرفع: ${doc['uploadedAt']?.toString().split('T')[0] ?? ''}'),
              trailing: const Icon(Icons.download_rounded),
            ),
          )).toList(),
          const SizedBox(height: 20),
        ],
        if (diagnosisRecords.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Text('سجلات المعاينة والتشخيص', style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold, color: Colors.green)),
          ),
          ...diagnosisRecords.map((record) => _buildRecordCard(record)).toList(),
        ],
      ],
    );
  }

  String _translateReason(String? reason) {
    if (reason == null || reason.isEmpty) return 'سجل طبي';
    
    final Map<String, String> translations = {
      'Consultation': 'معاينة طبية',
      'Lab Test Request': 'طلب تحاليل مخبرية',
      'Follow-up': 'متابعة',
      'Emergency': 'حالة طارئة',
      'Routine Checkup': 'فحص روتيني',
    };

    if (translations.containsKey(reason)) {
      return translations[reason]!;
    }

    // Handle unregistered patients case
    if (reason.startsWith('unregistered:')) {
      return 'فحص خارجي: ${reason.split(':')[1]}';
    }

    return reason;
  }

  Widget _buildRecordCard(Map<String, dynamic> record) {
    return Card(
      child: ExpansionTile(
        leading: Icon(
          record['type'] == 'lab_result' ? Icons.biotech : Icons.medical_information,
          color: record['type'] == 'lab_result' ? Colors.purple : Colors.green,
        ),
        title: Text(_translateReason(record['reason'])),
        subtitle: Text(record['timestamp']?.toString().split('T')[0] ?? ''),
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (record['diagnosis'] != null && record['diagnosis'].toString().isNotEmpty) 
                  _buildDetailRow('التشخيص المعتمد', record['diagnosis']),
                
                // Show lab tests if available in clinical_data
                if (record['clinical_data'] != null)
                  _buildLabTests(record['clinical_data']),

                if (record['treatmentPlan'] != null && record['treatmentPlan'].toString().isNotEmpty) 
                  _buildDetailRow('الوصفة الطبية / خطة العلاج', record['treatmentPlan']),
                if (record['note'] != null && record['note'].toString().isNotEmpty) 
                  _buildDetailRow('ملاحظات الطبيب', record['note']),
                if (record['doctorName'] != null) 
                  _buildDetailRow('الطبيب المعالج', record['doctorName']),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentsList(List<Map<String, dynamic>> docs) {
    if (docs.isEmpty) return _buildEmptyState();
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: docs.length,
      itemBuilder: (context, index) {
        final doc = docs[index];
        return Card(
          child: ListTile(
            leading: const Icon(Icons.file_present, color: Colors.blue),
            title: Text(_cleanFileName(doc['fileName'])),
            subtitle: Text('تاريخ الرفع: ${doc['uploadedAt']?.toString().split('T')[0] ?? ''}'),
            trailing: const Icon(Icons.download_rounded),
          ),
        );
      },
    );
  }

  Widget _buildRecordsList(List<Map<String, dynamic>> records) {
    if (records.isEmpty) return _buildEmptyState();
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: records.length,
      itemBuilder: (context, index) {
        return _buildRecordCard(records[index]);
      },
    );
  }

  Widget _buildLabTests(dynamic clinicalData) {
    List<dynamic> tests = [];
    try {
      if (clinicalData is String) {
        tests = jsonDecode(clinicalData);
      } else if (clinicalData is List) {
        tests = clinicalData;
      }
    } catch (e) {
      return const SizedBox.shrink();
    }

    if (tests.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('التحاليل المطلوبة/النتائج:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.purple)),
        const SizedBox(height: 4),
        ...tests.map((test) {
          final name = test['name'] ?? 'تحليل';
          final value = test['value'];
          final unit = test['unit'] ?? '';
          return Padding(
            padding: const EdgeInsets.only(left: 8.0, bottom: 2.0),
            child: Text(
              value != null ? '• $name: $value $unit' : '• $name',
              style: const TextStyle(fontSize: 13),
            ),
          );
        }).toList(),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.blue)),
          Text(value, style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _buildInvoicesList(List<Invoice> invoices) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isSyncing ? null : _syncInvoices,
              icon: _isSyncing 
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.sync),
              label: Text(_isSyncing ? 'جاري المزامنة...' : 'مزامنة وتوليد الفواتير القديمة المفقودة'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ),
        if (invoices.isEmpty) 
          Expanded(child: _buildEmptyState())
        else
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: invoices.length,
              itemBuilder: (context, index) {
                final invoice = invoices[index];
                return Card(
                  child: ExpansionTile(
                    title: Text('إجمالي: ${invoice.totalAmount} د.ج'),
                    subtitle: Text('التاريخ: ${invoice.createdAt.toString().split(' ')[0]}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (invoice.labPaid)
                          Container(
                            margin: const EdgeInsets.only(left: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.blue[50],
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.blue.shade200),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.biotech, size: 14, color: Colors.blue[700]),
                                const SizedBox(width: 4),
                                Text('مدفوع مخبرياً', style: TextStyle(color: Colors.blue[900], fontSize: 10, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: invoice.status == 'paid' ? Colors.green[100] : Colors.orange[100],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            invoice.status == 'paid' ? 'مدفوعة' : 'غير مدفوعة',
                            style: TextStyle(color: invoice.status == 'paid' ? Colors.green[900] : Colors.orange[900], fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    children: [
                      const Divider(),
                      if (invoice.labPaid)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.blue.shade100),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.info_outline, color: Colors.blue, size: 20),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'تم دفع تكاليف التحاليل المخبرية مباشرة في المخبر. المبلغ المتبقي (إن وجد) هو للخدمات الأخرى.',
                                  style: GoogleFonts.notoSansArabic(fontSize: 12, color: Colors.blue[900]),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ...invoice.items.map((item) => ListTile(
                        dense: true,
                        title: Text(item.name),
                        trailing: Text('${item.price} د.ج'),
                      )).toList(),
                      const Divider(),
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (!invoice.isConfirmed)
                              ElevatedButton(
                                onPressed: () => _confirmInvoice(invoice.id),
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                                child: const Text('تأكيد وإرسال للمريض'),
                              ),
                            const SizedBox(width: 8),
                            if (invoice.status != 'paid')
                              ElevatedButton(
                                onPressed: () => _payInvoice(invoice.id),
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                                child: const Text('تأكيد الدفع'),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Text('لا توجد بيانات', style: GoogleFonts.notoSansArabic(color: Colors.grey)),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}
