import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/lab_request.dart';
import '../models/patient_record.dart';
import '../models/doctor_user.dart';
import '../models/hospital_settings.dart';
import '../services/doctor_database_service.dart';
import '../services/pdf_text_service.dart';

class LabRequestScreen extends StatefulWidget {
  final PatientRecord patient;
  final DoctorUser doctorUser;
  final String? appointmentId;

  const LabRequestScreen({
    Key? key,
    required this.patient,
    required this.doctorUser,
    this.appointmentId,
  }) : super(key: key);

  @override
  State<LabRequestScreen> createState() => _LabRequestScreenState();
}

class _LabRequestScreenState extends State<LabRequestScreen> {
  final _dbService = DoctorDatabaseService();
  final _notesController = TextEditingController();
  final List<LabTest> _selectedTests = [];
  bool _isLoading = false;
  List<String> _availableTests = [];
  String _testSearchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchAvailableTests();
  }

  Future<void> _fetchAvailableTests() async {
    setState(() => _isLoading = true);
    try {
      final tests = await _dbService.getAvailableLabTests();
      if (mounted) {
        setState(() {
          _availableTests = tests;
        });
      }
    } catch (e) {
      print('Error loading tests: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _addTest(String testName) {
    if (!_selectedTests.any((t) => t.name == testName)) {
      setState(() {
        _selectedTests.add(LabTest(name: testName));
      });
    }
  }

  void _removeTest(int index) {
    setState(() {
      _selectedTests.removeAt(index);
    });
  }

  Future<void> _submitRequest() async {
    if (_selectedTests.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez choisir au moins une analyse')),
      );
      return;
    }

    if (_isLoading) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _dbService.saveLabRequest(
        patientId: widget.patient.patientId,
        patientName: widget.patient.patientName ?? 'Patient',
        doctorId: widget.doctorUser.id,
        doctorName: widget.doctorUser.fullName,
        specialty: widget.doctorUser.specialty,
        tests: _selectedTests,
        notes: _notesController.text,
        appointmentId: widget.appointmentId,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Demande envoyée avec succès')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _previewPrint() async {
    if (_selectedTests.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez choisir au moins une analyse')),
      );
      return;
    }

    final settings = await _dbService.getHospitalSettings();
    final pdf = pw.Document();

    // Load Arabic fonts
    final arabicFont = await PdfGoogleFonts.cairoRegular();
    final arabicBoldFont = await PdfGoogleFonts.cairoBold();

    final qrCodeImage = await _generateQRCode(
      '${widget.patient.patientId}|${DateTime.now().millisecondsSinceEpoch}',
    );
    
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
                      pw.Text('Demande d\'Analyses Laboratoires', style: PdfTextService.arabicBoldStyle(fontSize: 14, font: arabicBoldFont)),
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
                        pw.Text('Patient: ${widget.patient.patientName}', style: PdfTextService.arabicStyle(fontSize: 10, font: arabicFont)),
                        pw.Text('ID Patient: ${widget.patient.patientId}', style: PdfTextService.arabicStyle(fontSize: 10, font: arabicFont)),
                        pw.SizedBox(height: 8),
                        pw.Text('Médecin: ${widget.doctorUser.fullName}', style: PdfTextService.arabicStyle(fontSize: 10, font: arabicFont)),
                        pw.Text('Spécialité: ${widget.doctorUser.specialty}', style: PdfTextService.arabicStyle(fontSize: 10, font: arabicFont)),
                      ],
                    ),
                    pw.Column(
                      children: [
                        pw.Container(width: 80, height: 80, child: pw.Image(pw.MemoryImage(qrCodeImage))),
                        pw.Text('Code QR', style: PdfTextService.arabicStyle(fontSize: 8, font: arabicFont)),
                      ],
                    ),
                  ],
                ),
                pw.SizedBox(height: 25),
                pw.Text('Analyses Demandées:', style: PdfTextService.arabicBoldStyle(fontSize: 12, font: arabicBoldFont)),
                pw.SizedBox(height: 10),
                pw.Divider(thickness: 0.5),
                ..._selectedTests.map(
                  (test) {
                    String displayName = test.name.trim();
                    if (displayName.contains(' - ')) {
                      displayName = displayName.split(' - ').last.trim();
                    } else {
                      final Map<String, String> translations = {
                        'فحص الغدة الدرقية (TSH)': 'Bilan Thyroïdien (TSH)',
                        'فحص الغدة الدرقية': 'Bilan Thyroïdien',
                        'فحص الفيتامينات': 'Bilan Vitaminique',
                        'فحص الحديد': 'Bilan Martial',
                        'فحص هرمون البروجسترون': 'Progestérone',
                        'فحص هرمون الاستروجين': 'Estrogène',
                        'فحص التستوستيرون': 'Testostérone',
                        'فحص الأجسام المضادة': 'Anticorps',
                        'فحص الكالسيوم': 'Calcium',
                        'فحص سكر الدم': 'Glycémie',
                        'فحص الصوديوم والبوتاسيوم': 'Sodium et Potassium',
                        'فحص الدم الكامل (CBC)': 'NFS (Hémogramme)',
                        'فحص الكوليسترول': 'Cholestérol',
                        'فحص وظائف الكبد': 'Bilan Hépatique',
                        'فحص وظائف الكلى': 'Bilan Rénal',
                        'فحص البول': 'Examen d\'Urine',
                      };
                      displayName = translations[displayName] ?? displayName;
                    }
                    return pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(vertical: 4),
                      child: pw.Text('- $displayName', style: PdfTextService.arabicStyle(fontSize: 11, font: arabicFont)),
                    );
                  },
                ).toList(),
                pw.Divider(thickness: 0.5),
                if (_notesController.text.isNotEmpty) ...[
                  pw.SizedBox(height: 15),
                  pw.Text(
                    'Notes:',
                    style: PdfTextService.arabicBoldStyle(fontSize: 11, font: arabicBoldFont),
                  ),
                  pw.Text(
                    _notesController.text,
                    style: PdfTextService.arabicStyle(fontSize: 9, font: arabicFont),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }

  Future<Uint8List> _generateQRCode(String data) async {
    final qrPainter = QrPainter(
      data: data,
      version: QrVersions.auto,
      gapless: true,
    );
    final image = await qrPainter.toImageData(150);
    return image!.buffer.asUint8List();
  }

  String _formatPrintDate(DateTime dateTime) {
    return '${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Demande d\'Analyses Labo'), elevation: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info, color: Colors.blue),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Patient: ${widget.patient.patientName}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          'ID Patient: ${widget.patient.patientId}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Choisir les analyses',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: (value) => setState(() => _testSearchQuery = value),
              decoration: InputDecoration(
                hintText: 'Rechercher une analyse...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              ),
            ),
            const SizedBox(height: 12),
            if (_isLoading && _availableTests.isEmpty)
              const Center(child: CircularProgressIndicator())
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _availableTests
                    .where((test) => test.toLowerCase().contains(_testSearchQuery.toLowerCase()))
                    .map((test) {
                  final isSelected = _selectedTests.any((t) => t.name == test);
                  // Translate test name if possible
                  String displayName = test.trim();
                  if (displayName.contains(' - ')) {
                    displayName = displayName.split(' - ').last.trim();
                  } else {
                    final Map<String, String> translations = {
                      'فحص الغدة الدرقية (TSH)': 'Bilan Thyroïdien (TSH)',
                      'فحص الغدة الدرقية': 'Bilan Thyroïdien',
                      'فحص الفيتامينات': 'Bilan Vitaminique',
                      'فحص الحديد': 'Bilan Martial',
                      'فحص هرمون البروجسترون': 'Progestérone',
                      'فحص هرمون الاستروجين': 'Estrogène',
                      'فحص التستوستيرون': 'Testostérone',
                      'فحص الأجسام المضادة': 'Anticorps',
                      'فحص الكالسيوم': 'Calcium',
                      'فحص سكر الدم': 'Glycémie',
                      'فحص الصوديوم والبوتاسيوم': 'Sodium et Potassium',
                      'فحص الدم الكامل (CBC)': 'NFS (Hémogramme)',
                      'فحص الكوليسترول': 'Cholestérol',
                      'فحص وظائف الكبد': 'Bilan Hépatique',
                      'فحص وظائف الكلى': 'Bilan Rénal',
                      'فحص البول': 'Examen d\'Urine',
                    };
                    displayName = translations[displayName] ?? displayName;
                  }

                  return FilterChip(
                    label: Text(displayName),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) {
                        _addTest(test);
                      } else {
                        setState(() {
                          _selectedTests.removeWhere((t) => t.name == test);
                        });
                      }
                    },
                    backgroundColor: Colors.grey[200],
                    selectedColor: Colors.blue.withOpacity(0.2),
                  );
                }).toList(),
              ),
            const SizedBox(height: 24),
            if (_selectedTests.isNotEmpty) ...[
              Text(
                'Analyses Sélectionnées',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _selectedTests.length,
                itemBuilder: (context, index) {
                  final test = _selectedTests[index];
                  String displayName = test.name.trim();
                  if (displayName.contains(' - ')) {
                    displayName = displayName.split(' - ').last.trim();
                  } else {
                    final Map<String, String> translations = {
                      'فحص الغدة الدرقية (TSH)': 'Bilan Thyroïdien (TSH)',
                      'فحص الغدة الدرقية': 'Bilan Thyroïdien',
                      'فحص الفيتامينات': 'Bilan Vitaminique',
                      'فحص الحديد': 'Bilan Martial',
                      'فحص هرمون البروجسترون': 'Progestérone',
                      'فحص هرمون الاستروجين': 'Estrogène',
                      'فحص التستوستيرون': 'Testostérone',
                      'فحص الأجسام المضادة': 'Anticorps',
                      'فحص الكالسيوم': 'Calcium',
                      'فحص سكر الدم': 'Glycémie',
                      'فحص الصوديوم والبوتاسيوم': 'Sodium et Potassium',
                      'فحص الدم الكامل (CBC)': 'NFS (Hémogramme)',
                      'فحص الكوليسترول': 'Cholestérol',
                      'فحص وظائف الكبد': 'Bilan Hépatique',
                      'فحص وظائف الكلى': 'Bilan Rénal',
                      'فحص البول': 'Examen d\'Urine',
                    };
                    displayName = translations[displayName] ?? displayName;
                  }
                  return Card(
                    child: ListTile(
                      title: Text(displayName),
                      trailing: IconButton(
                        icon: const Icon(Icons.close, color: Colors.red),
                        onPressed: () => _removeTest(index),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
            ],
            Text(
              'Notes du Médecin',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Ajouter des notes ou instructions spéciales',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.send_rounded),
                      label: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Envoyer la demande'),
                      onPressed: _isLoading ? null : _submitRequest,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.visibility_rounded),
                    label: const Text('Aperçu'),
                    onPressed: _isLoading ? null : _previewPrint,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
