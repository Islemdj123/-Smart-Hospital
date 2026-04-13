import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../models/lab_request_model.dart';
import '../models/patient_with_requests.dart';
import 'lab_results_screen.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../services/labo_database_service.dart';
import '../services/pdf_text_service.dart';
import '../models/hospital_settings.dart';

class PatientDetailsScreen extends StatefulWidget {
  final PatientWithRequests patient;
  final LaboUser laboUser;

  const PatientDetailsScreen({
    Key? key,
    required this.patient,
    required this.laboUser,
  }) : super(key: key);

  @override
  State<PatientDetailsScreen> createState() => _PatientDetailsScreenState();
}

class _PatientDetailsScreenState extends State<PatientDetailsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _dbService = LaboDatabaseService();
  Map<String, double> _testPrices = {};
  bool _isPricesLoading = false;
  late List<LabRequestModel> _requests;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _requests = List.from(widget.patient.requests);
    _fetchPrices();
  }

  Future<void> _loadRequests() async {
    setState(() => _isLoading = true);
    try {
      final updatedRequests = await _dbService.getRequestsByPatientId(widget.patient.patientId);
      if (mounted) {
        setState(() {
          _requests = updatedRequests;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _fetchPrices() async {
    setState(() => _isPricesLoading = true);
    final allTestNames = _requests
        .expand((r) => r.tests.map((t) => t.name))
        .toSet()
        .toList();
    
    final prices = await _dbService.getTestPrices(allTestNames);
    if (mounted) {
      setState(() {
        _testPrices = prices;
        _isPricesLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pendingRequests = _requests
        .where((r) => r.status == 'ongoing' && r.type == 'lab_request')
        .toList();
    final completedRequests = _requests
        .where((r) => r.status == 'completed' && r.type == 'lab_result')
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        toolbarHeight: 80,
        title: Text(
          widget.patient.patientName,
          style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1E293B),
        actions: [
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadRequests,
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF8B5CF6),
          unselectedLabelColor: Colors.grey[500],
          indicatorColor: const Color(0xFF8B5CF6),
          indicatorWeight: 3,
          tabs: [
            Tab(
              child: Text(
                'التحاليل المعلقة',
                style: GoogleFonts.notoSansArabic(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Tab(
              child: Text(
                'التحاليل المكتملة',
                style: GoogleFonts.notoSansArabic(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPendingTab(pendingRequests),
          _buildCompletedTab(completedRequests),
        ],
      ),
    );
  }

  Widget _buildPendingTab(List<LabRequestModel> requests) {
    if (requests.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.hourglass_empty_outlined, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'لا توجد تحاليل معلقة',
              style: GoogleFonts.notoSansArabic(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey[400],
              ),
            ),
          ],
        ),
      ).animate().fadeIn();
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: requests.length,
      itemBuilder: (context, index) {
        final request = requests[index];
        return _buildRequestCard(request, index, isPending: true);
      },
    );
  }

  Widget _buildCompletedTab(List<LabRequestModel> requests) {
    if (requests.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'لا توجد تحاليل مكتملة',
              style: GoogleFonts.notoSansArabic(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey[400],
              ),
            ),
          ],
        ),
      ).animate().fadeIn();
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: requests.length,
      itemBuilder: (context, index) {
        final request = requests[index];
        return _buildRequestCard(request, index, isPending: false);
      },
    );
  }

  Widget _buildRequestCard(LabRequestModel request, int index,
      {required bool isPending}) {
    double totalCost = 0;
    for (var test in request.tests) {
      final name = test.name.trim();
      totalCost += _testPrices[name] ?? _testPrices[test.name] ?? 0;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            context.push('/results', extra: {
              'request': request,
              'laboUser': widget.laboUser,
              'testPrices': _testPrices,
            });
          },
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isPending ? 'طلب تحاليل' : 'نتائج التحاليل',
                          style: GoogleFonts.notoSansArabic(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat('dd MMM yyyy • HH:mm')
                              .format(request.requestDate),
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                    _buildStatusBadge(isPending),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0E7FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.person_outline,
                          size: 20, color: Color(0xFF8B5CF6)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'طلب من: ${request.doctorName ?? "طبيب بدون اسم"}',
                          style: GoogleFonts.notoSansArabic(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF475569),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.science_outlined,
                              size: 20, color: Color(0xFF8B5CF6)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '${request.tests.length} تحاليل',
                              style: GoogleFonts.notoSansArabic(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF475569),
                              ),
                            ),
                          ),
                          Text(
                            '$totalCost DA',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      if (request.tests.isNotEmpty) ...[
                        const Divider(height: 20),
                        ...request.tests.map((t) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  t.name,
                                  style: GoogleFonts.notoSansArabic(fontSize: 12, color: Colors.grey[600]),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                '${_testPrices[t.name.trim()] ?? _testPrices[t.name] ?? 0} DA',
                                style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[700]),
                              ),
                            ],
                          ),
                        )).toList(),
                      ],
                    ],
                  ),
                ),
                if (isPending) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            final result = await context.push('/results', extra: {
                              'request': request,
                              'laboUser': widget.laboUser,
                              'testPrices': _testPrices,
                            });
                            if (result == true) {
                              _loadRequests();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF8B5CF6),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'إدخال النتائج',
                            style: GoogleFonts.notoSansArabic(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () => _showPaymentConfirmationDialog(request),
                        icon: const Icon(Icons.payment, size: 18),
                        label: const Text('دفع هنا'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _printRequest(request),
                      icon: const Icon(Icons.print, size: 18),
                      label: const Text('طباعة الطلب والسعر'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _printRequest(request),
                          icon: const Icon(Icons.print),
                          label: const Text('طباعة النتائج'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _showPaymentConfirmationDialog(request),
                          icon: const Icon(Icons.payment),
                          label: const Text('تأكيد الدفع'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ).animate().fadeIn(delay: (index * 100).ms).slideY(begin: 0.1);
  }

  Widget _buildStatusBadge(bool isPending) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isPending
            ? Colors.orange.withOpacity(0.1)
            : Colors.green.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isPending ? 'قيد الانتظار' : 'مكتمل',
        style: GoogleFonts.notoSansArabic(
          color: isPending ? Colors.orange[700] : Colors.green[700],
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  void _showPaymentConfirmationDialog(LabRequestModel request) {
    double totalCost = 0;
    for (var test in request.tests) {
      final name = test.name.trim();
      totalCost += _testPrices[name] ?? _testPrices[test.name] ?? 0;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('تأكيد دفع التحاليل', style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('هل قام المريض بدفع مبلغ التحاليل؟', style: GoogleFonts.notoSansArabic()),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('المبلغ الإجمالي:', style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold)),
                  Text('$totalCost DA', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.green.shade700)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '* سيتم تعليم هذه التحاليل كمدفوعة في الفاتورة النهائية لدى الإدارة.',
              style: GoogleFonts.notoSansArabic(fontSize: 11, color: Colors.grey[600]),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: Text('إلغاء', style: GoogleFonts.notoSansArabic(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () async {
              context.pop();
              await _confirmPayment(request);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: Text('تأكيد الدفع الآن', style: GoogleFonts.notoSansArabic(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmPayment(LabRequestModel request) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      await _dbService.confirmLabPayment(
        appointmentId: request.appointmentId,
        patientId: request.patientId,
        requestId: request.documentId,
      );

      if (mounted) {
        context.pop(); // Close loading
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تأكيد الدفع بنجاح'), backgroundColor: Colors.green),
        );
        _loadRequests();
      }
    } catch (e) {
      if (mounted) {
        context.pop(); // Close loading
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _printRequest(LabRequestModel request) async {
    final settings = await _dbService.getHospitalSettings();
    final pdf = pw.Document();
    
    // Load Arabic font
    final arabicFont = await PdfGoogleFonts.cairoRegular();
    final arabicBoldFont = await PdfGoogleFonts.cairoBold();

    final qrCodeImage = await _generateQRCode('${widget.patient.patientId}|${request.documentId}');
    
    Uint8List? logoBytes;
    if (settings.logoId.isNotEmpty) {
      try {
        final response = await http.get(Uri.parse(_dbService.getLogoUrl(settings.logoId)));
        if (response.statusCode == 200) {
          logoBytes = response.bodyBytes;
        }
      } catch (e) {
        print('Error fetching logo for PDF: $e');
      }
    }

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl, // Set global text direction for Arabic
        build: (pw.Context context) {
          return pw.Container(
            padding: const pw.EdgeInsets.all(30),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    if (logoBytes != null)
                      pw.Container(
                        width: 60,
                        height: 60,
                        child: pw.Image(pw.MemoryImage(logoBytes)),
                      )
                    else
                      pw.SizedBox(width: 60),
                    pw.Column(
                      children: [
                        pw.Text(settings.hospitalName, style: PdfTextService.englishBoldStyle(fontSize: 18)),
                        pw.Text(settings.address, style: PdfTextService.englishStyle(fontSize: 10)),
                        pw.Text(settings.phone, style: PdfTextService.englishStyle(fontSize: 10)),
                      ],
                    ),
                    pw.SizedBox(width: 60),
                  ],
                ),
                pw.SizedBox(height: 10),
                pw.Center(
                  child: pw.Column(
                    children: [
                      pw.Text('طلب تحاليل طبية', style: PdfTextService.arabicBoldStyle(fontSize: 14, font: arabicBoldFont)),
                      pw.Divider(),
                    ],
                  ),
                ),
                pw.SizedBox(height: 15),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('المريض: ${widget.patient.patientName}', style: PdfTextService.arabicStyle(fontSize: 10, font: arabicFont)),
                          pw.Text('رقم المريض: ${widget.patient.patientId}', style: PdfTextService.arabicStyle(fontSize: 10, font: arabicFont)),
                          pw.SizedBox(height: 8),
                          pw.Text('الطبيب: ${request.doctorName ?? "طبيب"}', style: PdfTextService.arabicStyle(fontSize: 10, font: arabicFont)),
                          pw.SizedBox(height: 8),
                          pw.Text('فني المخبر: ${widget.laboUser.fullName ?? widget.laboUser.username}', style: PdfTextService.arabicStyle(fontSize: 10, font: arabicFont)),
                          pw.SizedBox(height: 8),
                          pw.Text('التاريخ: ${_formatPrintDate(request.requestDate)}', style: PdfTextService.arabicStyle(fontSize: 10, font: arabicFont)),
                        ],
                      ),
                    ),
                    pw.Column(
                      children: [
                        pw.Container(width: 80, height: 80, child: pw.Image(pw.MemoryImage(qrCodeImage))),
                        pw.Text('رمز QR', style: PdfTextService.arabicStyle(fontSize: 8, font: arabicFont)),
                      ],
                    ),
                  ],
                ),
                pw.SizedBox(height: 25),
                pw.Text('التحاليل المطلوبة:', style: PdfTextService.arabicBoldStyle(fontSize: 12, font: arabicBoldFont)),
                pw.SizedBox(height: 10),
                pw.Divider(thickness: 0.5),
                ...request.tests.map(
                  (test) => pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 4),
                    child: pw.Text('- ${test.name}', style: PdfTextService.arabicStyle(fontSize: 11, font: arabicFont)),
                  ),
                ).toList(),
                pw.Divider(thickness: 0.5),
                pw.SizedBox(height: 30),
              ],
            ),
          );
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
  }

  Future<Uint8List> _generateQRCode(String data) async {
    final qrPainter = QrPainter(data: data, version: QrVersions.auto, gapless: true);
    final image = await qrPainter.toImageData(150);
    return image!.buffer.asUint8List();
  }

  String _formatPrintDate(DateTime dateTime) {
    return '${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}
