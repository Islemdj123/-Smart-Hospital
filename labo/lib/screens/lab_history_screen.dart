import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/lab_request_model.dart';
import '../services/labo_database_service.dart';

class LabHistoryScreen extends StatefulWidget {
  final LaboUser laboUser;

  const LabHistoryScreen({Key? key, required this.laboUser}) : super(key: key);

  @override
  State<LabHistoryScreen> createState() => _LabHistoryScreenState();
}

class _LabHistoryScreenState extends State<LabHistoryScreen> {
  final _dbService = LaboDatabaseService();
  bool _isLoading = true;
  List<LabRequestModel> _history = [];
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    try {
      final history = await _dbService.getAllAnalysesHistory();
      if (mounted) {
        setState(() {
          _history = history;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في تحميل السجل: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredHistory = _history.where((h) {
      final name = h.patientName?.toLowerCase() ?? '';
      return name.contains(_searchQuery.toLowerCase());
    }).toList();

    final Map<String, List<LabRequestModel>> grouped = {};
    for (var h in filteredHistory) {
      final name = h.patientName ?? 'مريض غير معروف';
      if (!grouped.containsKey(name)) {
        grouped[name] = [];
      }
      grouped[name]!.add(h);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        toolbarHeight: 80,
        title: Text('سجل التحاليل المكتملة', style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold)),
        elevation: 0,
      ),
      body: Column(
        children: [
          _buildSearchBox(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredHistory.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: grouped.length,
                        itemBuilder: (context, index) {
                          final patientName = grouped.keys.elementAt(index);
                          final patientRequests = grouped[patientName]!;
                          return _buildPatientGroup(patientName, patientRequests);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBox() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
        ),
        child: TextField(
          onChanged: (v) => setState(() => _searchQuery = v),
          decoration: InputDecoration(
            hintText: 'البحث باسم المريض...',
            prefixIcon: const Icon(Icons.search),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ),
    );
  }

  Widget _buildPatientGroup(String name, List<LabRequestModel> requests) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blue.shade100,
          child: Text(name.isNotEmpty ? name.substring(0, 1) : '?', 
                style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold)),
        ),
        title: Text(name, style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold)),
        subtitle: Text('${requests.length} تحاليل مكتملة', style: GoogleFonts.notoSansArabic(fontSize: 12)),
        children: requests.map((r) => _buildResultItem(r)).toList(),
      ),
    );
  }

  Widget _buildResultItem(LabRequestModel result) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      title: Text(
        DateFormat('dd/MM/yyyy HH:mm').format(result.requestDate),
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${result.tests.length} اختبارات', style: const TextStyle(fontSize: 12)),
          Wrap(
            spacing: 4,
            children: result.tests.take(3).map((t) => Chip(
              label: Text(t.name, style: const TextStyle(fontSize: 10)),
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
            )).toList(),
          ),
        ],
      ),
      trailing: const Icon(Icons.visibility, color: Colors.blue),
      onTap: () => _showResultDetails(result),
    );
  }

  void _showResultDetails(LabRequestModel result) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'تفاصيل النتائج',
                  style: GoogleFonts.notoSansArabic(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                IconButton(onPressed: () => context.pop(), icon: const Icon(Icons.close)),
              ],
            ),
            const Divider(),
            Expanded(
              child: ListView(
                children: [
                  _buildDetailRow('المريض', result.patientName ?? 'غير معروف'),
                  _buildDetailRow('التاريخ', DateFormat('dd/MM/yyyy HH:mm').format(result.requestDate)),
                  const SizedBox(height: 16),
                  Text('النتائج:', style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Table(
                    border: TableBorder.all(color: Colors.grey.shade300),
                    children: [
                      TableRow(
                        decoration: BoxDecoration(color: Colors.grey.shade100),
                        children: [
                          _buildTableCell('الاختبار', isHeader: true),
                          _buildTableCell('الوحدة', isHeader: true),
                          _buildTableCell('النطاق المرجعي', isHeader: true),
                        ],
                      ),
                      ...result.tests.map((t) => TableRow(
                        children: [
                          _buildTableCell(t.name),
                          _buildTableCell(t.unit ?? '-'),
                          _buildTableCell(t.referenceRange ?? '-'),
                        ],
                      )),
                    ],
                  ),
                  if (result.notes.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text('ملاحظات:', style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold)),
                    Text(result.notes, style: GoogleFonts.notoSansArabic()),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('وظيفة الطباعة ستتوفر قريباً')));
                },
                icon: const Icon(Icons.print),
                label: const Text('إعادة طباعة'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text('$label: ', style: GoogleFonts.notoSansArabic(color: Colors.grey.shade600)),
          Text(value, style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildTableCell(String text, {bool isHeader = false, bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Text(
        text,
        style: GoogleFonts.notoSansArabic(
          fontSize: 12,
          fontWeight: isHeader || isBold ? FontWeight.bold : FontWeight.normal,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history, size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text('لا يوجد سجل تحاليل بعد', style: GoogleFonts.notoSansArabic(color: Colors.grey)),
        ],
      ),
    );
  }
}
