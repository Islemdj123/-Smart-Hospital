import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/lab_request_model.dart';
import '../services/labo_database_service.dart';
import '../services/pdf_text_service.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/hospital_settings.dart';

class DirectAnalysisScreen extends StatefulWidget {
  final LaboUser laboUser;

  const DirectAnalysisScreen({Key? key, required this.laboUser}) : super(key: key);

  @override
  State<DirectAnalysisScreen> createState() => _DirectAnalysisScreenState();
}

class _DirectAnalysisScreenState extends State<DirectAnalysisScreen> {
  final _dbService = LaboDatabaseService();
  final _formKey = GlobalKey<FormState>();
  
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _notesController = TextEditingController();
  
  Map<String, double> _availableTests = {};
  Map<String, bool> _selectedTests = {};
  Map<String, TextEditingController> _resultControllers = {};
  Map<String, TextEditingController> _unitControllers = {};
  
  bool _isLoading = true;
  bool _isSaving = false;
  int _currentStep = 0;

  @override
  void initState() {
    super.initState();
    _fetchTests();
  }

  Future<void> _fetchTests() async {
    final tests = await _dbService.getAllLabTests();
    if (mounted) {
      setState(() {
        _availableTests = tests;
        _isLoading = false;
      });
    }
  }

  double get _totalPrice {
    double total = 0;
    _selectedTests.forEach((name, selected) {
      if (selected) total += _availableTests[name] ?? 0;
    });
    return total;
  }

  void _submit(bool isPaid) async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedTests.values.where((v) => v).isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى اختيار تحليل واحد على الأقل'), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final results = <LabTestResult>[];
      _selectedTests.forEach((name, selected) {
        if (selected) {
          results.add(LabTestResult(
            name: name,
            value: _resultControllers[name]?.text ?? 'N/A',
            unit: _unitControllers[name]?.text ?? '',
            price: _availableTests[name],
          ));
        }
      });

      await _dbService.saveDirectLabAnalysis(
        patientName: _nameController.text,
        patientAge: int.parse(_ageController.text),
        results: results,
        notes: _notesController.text,
        isPaid: isPaid,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حفظ التحاليل بنجاح'), backgroundColor: Colors.green),
        );
        _showPrintDialog(results, isPaid);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showPrintDialog(List<LabTestResult> results, bool isPaid) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text('تم الحفظ بنجاح', style: GoogleFonts.notoSansArabic()),
        content: Text('هل تريد طباعة النتائج والفاتورة الآن؟', style: GoogleFonts.notoSansArabic()),
        actions: [
          TextButton(
            onPressed: () {
              context.pop();
              context.pop();
            },
            child: const Text('إغلاق'),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              await _printDirectResult(results, isPaid);
              if (mounted) {
                context.pop();
                context.pop();
              }
            },
            icon: const Icon(Icons.print),
            label: const Text('طباعة'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 80,
        title: Text('تحليل لمريض خارجي', style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold)),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Stepper(
              currentStep: _currentStep,
              onStepContinue: () {
                if (_currentStep < 2) setState(() => _currentStep++);
              },
              onStepCancel: () {
                if (_currentStep > 0) setState(() => _currentStep--);
              },
              steps: [
                Step(
                  title: Text('بيانات المريض', style: GoogleFonts.notoSansArabic()),
                  content: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(labelText: 'اسم المريض الكامل'),
                          validator: (v) => v!.isEmpty ? 'يرجى إدخال الاسم' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _ageController,
                          decoration: const InputDecoration(labelText: 'العمر'),
                          keyboardType: TextInputType.number,
                          validator: (v) => v!.isEmpty ? 'يرجى إدخال العمر' : null,
                        ),
                      ],
                    ),
                  ),
                  isActive: _currentStep >= 0,
                ),
                Step(
                  title: Text('اختيار التحاليل', style: GoogleFonts.notoSansArabic()),
                  content: Column(
                    children: [
                      ..._availableTests.keys.map((name) {
                        return CheckboxListTile(
                          title: Text(name),
                          subtitle: Text('${_availableTests[name]} DA'),
                          value: _selectedTests[name] ?? false,
                          onChanged: (val) {
                            setState(() {
                              _selectedTests[name] = val!;
                              if (val) {
                                _resultControllers[name] = TextEditingController();
                                _unitControllers[name] = TextEditingController();
                              }
                            });
                          },
                        );
                      }).toList(),
                      const Divider(),
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('الإجمالي:', style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold)),
                            Text('$_totalPrice DA', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 18)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  isActive: _currentStep >= 1,
                ),
                Step(
                  title: Text('النتائج والحفظ', style: GoogleFonts.notoSansArabic()),
                  content: Column(
                    children: [
                      ..._selectedTests.entries.where((e) => e.value).map((e) {
                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          child: Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(e.key, style: const TextStyle(fontWeight: FontWeight.bold)),
                                Row(
                                  children: [
                                    Expanded(child: TextField(controller: _resultControllers[e.key], decoration: const InputDecoration(labelText: 'النتيجة'))),
                                    const SizedBox(width: 8),
                                    Expanded(child: TextField(controller: _unitControllers[e.key], decoration: const InputDecoration(labelText: 'الوحدة'))),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                      const SizedBox(height: 16),
                      TextField(controller: _notesController, decoration: const InputDecoration(labelText: 'ملاحظات إضافية'), maxLines: 2),
                      const SizedBox(height: 24),
                      if (_isSaving)
                        const CircularProgressIndicator()
                      else
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () => _submit(true),
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                                child: const Text('دفع الآن وحفظ', style: TextStyle(color: Colors.white)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => _submit(false),
                                child: const Text('حفظ (الدفع لدى الإدارة)'),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                  isActive: _currentStep >= 2,
                ),
              ],
            ),
    );
  }

  Future<void> _printDirectResult(List<LabTestResult> results, bool isPaid) async {
    final settings = await _dbService.getHospitalSettings();
    final pdf = pw.Document();

    // Load Arabic fonts
    final arabicFont = await PdfGoogleFonts.cairoRegular();
    final arabicBoldFont = await PdfGoogleFonts.cairoBold();

    final qrCodeImage = await _generateQRCode('DIRECT|${_nameController.text}|${DateTime.now().millisecondsSinceEpoch}');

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
        textDirection: pw.TextDirection.rtl, // Set RTL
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
                        pw.Text(settings.hospitalName, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, font: arabicBoldFont)),
                        pw.Text(settings.address, style: pw.TextStyle(fontSize: 10, font: arabicFont)),
                        pw.Text(settings.phone, style: pw.TextStyle(fontSize: 10, font: arabicFont)),
                      ],
                    ),
                    pw.SizedBox(width: 60),
                  ],
                ),
                pw.SizedBox(height: 10),
                pw.Center(
                  child: pw.Column(
                    children: [
                      pw.Text('تقرير نتائج تحاليل طبية - مريض خارجي', style: PdfTextService.arabicBoldStyle(fontSize: 14, font: arabicBoldFont)),
                      pw.Divider(),
                    ],
                  ),
                ),
                pw.SizedBox(height: 15),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('المريض: ${_nameController.text}', style: PdfTextService.arabicStyle(fontSize: 10, font: arabicFont)),
                        pw.Text('العمر: ${_ageController.text}', style: PdfTextService.arabicStyle(fontSize: 10, font: arabicFont)),
                        pw.Text('التاريخ: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}', style: PdfTextService.arabicStyle(fontSize: 10, font: arabicFont)),
                        pw.Text('المخبري: ${widget.laboUser.fullName ?? widget.laboUser.username}', style: PdfTextService.arabicStyle(fontSize: 10, font: arabicFont)),
                        pw.SizedBox(height: 8),
                        pw.Text('حالة الدفع: ${isPaid ? 'مدفوع في المخبر' : 'غير مدفوع (يرجى التوجه للإدارة)'}', 
                               style: PdfTextService.arabicBoldStyle(fontSize: 10, color: isPaid ? PdfColors.green : PdfColors.red, font: arabicBoldFont)),
                      ],
                    ),
                    pw.Container(width: 70, height: 70, child: pw.Image(pw.MemoryImage(qrCodeImage))),
                  ],
                ),
                pw.SizedBox(height: 25),
                pw.Text('نتائج التحاليل:', style: PdfTextService.arabicBoldStyle(fontSize: 12, font: arabicBoldFont)),
                pw.SizedBox(height: 10),
                pw.Divider(thickness: 0.5),
                ...results.map((r) => pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 4),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('- ${r.name}:', style: PdfTextService.arabicBoldStyle(fontSize: 11, font: arabicBoldFont)),
                      pw.Text('${r.value} ${r.unit}', style: PdfTextService.englishStyle(fontSize: 11)),
                    ],
                  ),
                )).toList(),
                pw.Divider(thickness: 0.5),
                pw.SizedBox(height: 20),
                if (_notesController.text.isNotEmpty) ...[
                  pw.SizedBox(height: 15),
                  pw.Text('ملاحظات:', style: PdfTextService.arabicBoldStyle(fontSize: 10, font: arabicBoldFont)),
                  pw.Text(_notesController.text, style: PdfTextService.arabicStyle(fontSize: 9, font: arabicFont)),
                ],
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
}
