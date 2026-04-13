import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/lab_request_model.dart';
import '../services/labo_database_service.dart';

class LabResultsScreen extends StatefulWidget {
  final LabRequestModel request;
  final LaboUser laboUser;
  final Map<String, double> testPrices;

  const LabResultsScreen({
    Key? key,
    required this.request,
    required this.laboUser,
    this.testPrices = const {},
  }) : super(key: key);

  @override
  State<LabResultsScreen> createState() => _LabResultsScreenState();
}

class _LabResultsScreenState extends State<LabResultsScreen> {
  final _dbService = LaboDatabaseService();
  late Map<String, TextEditingController> _resultControllers;
  late Map<String, TextEditingController> _unitControllers;
  late Map<String, TextEditingController> _referenceControllers;
  final _notesController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _initializeControllers();
  }

  void _initializeControllers() {
    _resultControllers = {};
    _unitControllers = {};
    _referenceControllers = {};

    for (final test in widget.request.tests) {
      _resultControllers[test.name] = TextEditingController();
      _unitControllers[test.name] = TextEditingController(text: test.unit ?? '');
      _referenceControllers[test.name] = TextEditingController(text: test.referenceRange ?? '');
    }
  }

  @override
  void dispose() {
    _resultControllers.forEach((_, controller) => controller.dispose());
    _unitControllers.forEach((_, controller) => controller.dispose());
    _referenceControllers.forEach((_, controller) => controller.dispose());
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submitResults() async {
    if (_resultControllers.values.any((controller) => controller.text.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء إدخال جميع النتائج')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final results = <LabTestResult>[];

      for (final test in widget.request.tests) {
        final value = _resultControllers[test.name]?.text;
        if (value != null && value.isNotEmpty) {
          results.add(
            LabTestResult(
              name: test.name,
              value: value,
              unit: _unitControllers[test.name]?.text ?? '',
              referenceRange: _referenceControllers[test.name]?.text,
              interpretation: _interpretValue(value),
              price: widget.testPrices[test.name.trim()] ?? widget.testPrices[test.name],
            ),
          );
        }
      }

      await _dbService.saveLabResults(
        documentId: widget.request.documentId!,
        patientId: widget.request.patientId,
        doctorId: widget.request.doctorId,
        results: results,
        notes: _notesController.text,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حفظ النتائج بنجاح')),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _interpretValue(String value) {
    // Simple interpretation logic - can be enhanced
    try {
      final numValue = double.parse(value);
      if (numValue > 100) return 'مرتفع';
      if (numValue < 10) return 'منخفض';
      return 'طبيعي';
    } catch (_) {
      return 'طبيعي';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        toolbarHeight: 80,
        title: Text('معالجة نتائج التحاليل', style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold)),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1E293B),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildRequestInfoCard(),
            const SizedBox(height: 24),
            _buildTestResultsSection(),
            const SizedBox(height: 24),
            _buildNotesSection(),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _submitResults,
                icon: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Icon(Icons.save),
                label: Text(
                  _isLoading ? 'جاري الحفظ...' : 'حفظ النتائج',
                  style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8B5CF6),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestInfoCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'معلومات الطلب',
              style: GoogleFonts.notoSansArabic(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            _buildInfoRow('معرف الطلب', widget.request.documentId?.substring(0, 12) ?? 'N/A'),
            _buildInfoRow('تاريخ الطلب', DateFormat('dd/MM/yyyy HH:mm').format(widget.request.requestDate)),
            _buildInfoRow('ملاحظات الطبيب', widget.request.notes.isEmpty ? 'لا توجد' : widget.request.notes),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.notoSansArabic(
              color: Colors.grey[600],
              fontSize: 13,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.notoSansArabic(
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTestResultsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'النتائج',
          style: GoogleFonts.notoSansArabic(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 12),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: widget.request.tests.length,
          itemBuilder: (context, index) {
            final test = widget.request.tests[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      test.name,
                      style: GoogleFonts.notoSansArabic(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _resultControllers[test.name],
                      keyboardType: TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'القيمة',
                        hintText: 'أدخل نتيجة التحليل',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _unitControllers[test.name],
                            decoration: InputDecoration(
                              labelText: 'الوحدة',
                              hintText: 'مثال: mg/dL',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _referenceControllers[test.name],
                            decoration: InputDecoration(
                              labelText: 'المرجع',
                              hintText: 'مثال: 70-100',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildNotesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ملاحظات إضافية',
          style: GoogleFonts.notoSansArabic(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _notesController,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'أضف أي ملاحظات مهمة عن النتائج',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ],
    );
  }
}
