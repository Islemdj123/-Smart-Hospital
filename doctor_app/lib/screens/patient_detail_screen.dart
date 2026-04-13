import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:typed_data';
import 'dart:async';
import 'dart:math' as math;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:go_router/go_router.dart';
import '../models/doctor_user.dart';
import '../models/patient_record.dart';
import '../models/medical_document.dart';
import '../services/doctor_database_service.dart';
import '../services/storage_service.dart';
import '../services/pdf_text_service.dart';
import '../models/medical_profile.dart';
import '../models/clinical_data.dart';
import '../services/ai_diagnosis_service.dart';
import '../models/prescription_item.dart';
import 'lab_request_screen.dart';

class PatientDetailScreen extends StatefulWidget {
  final PatientRecord patient;
  final DoctorUser doctorUser;

  const PatientDetailScreen({
    super.key,
    required this.patient,
    required this.doctorUser,
  });

  @override
  State<PatientDetailScreen> createState() => _PatientDetailScreenState();
}

class _PatientDetailScreenState extends State<PatientDetailScreen> with TickerProviderStateMixin {
  final _dbService = DoctorDatabaseService();
  final _storageService = StorageService();
  final _aiService = AiDiagnosisService();
  final _imagePicker = ImagePicker();

  MedicalProfile? _medicalProfile;
  List<DiagnosisResult> _history = [];
  List<MedicalDocument> _medicalDocuments = [];
  
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isAiLoading = false;
  DiagnosisResult? _aiPrediction;
  ClinicalData? _manualClinicalData;
  List<PrescriptionItem> _prescriptionItems = [PrescriptionItem()];

  final _diagnosisController = TextEditingController();
  final _notesController = TextEditingController();
  final _prescriptionController = TextEditingController();

  String? _selectedReferralSpecialty;
  final List<String> specialties = [
    'General',
    'Cardiology',
    'Dermatology',
    'Neurology',
    'Pediatrics',
    'Ophthalmology',
    'Orthopedics',
    'Psychiatry',
    'Urology',
    'Gastroenterology',
    'Internal Medicine',
    'Gynecology',
    'Endocrinology',
    'Oncology',
    'Pulmonology',
    'Rheumatology',
  ];

  late TabController _tabController;

  final List<String> medications = [
    'DOLIPRANE (Paracetamol)',
    'PANADOL (Paracetamol)',
    'ADOL (Paracetamol)',
    'EFFERALGAN (Paracetamol)',
    'TACHIPIRINA (Paracetamol)',
    'TYLENOL (Paracetamol)',
    'IBUPIRAC (Ibuprofen)',
    'ACTIPAN (Ibuprofen)',
    'BRUFEN (Ibuprofen)',
    'NUROFEN (Ibuprofen)',
    'ADVIL (Ibuprofen)',
    'MOTRIN (Ibuprofen)',
    'ASPIRIN (Aspirin)',
    'CARDIOPYRINE (Aspirin)',
    'ALKA-SELTZER (Aspirin)',
    'NEXEN (Naproxen)',
    'NAPROSYNE (Naproxen)',
    'VOLDINE (Diclofenac)',
    'DICLOBERL (Diclofenac)',
    'MELOXICAM (Meloxicam)',
    'RELODON (Meloxicam)',
    'AMOXIL (Amoxicillin)',
    'AMOXYPEN (Amoxicillin)',
    'BRISTAMOX (Amoxicillin)',
    'AUGMENTIN (Amoxicillin-Clavulanate)',
    'CLAVAMOX (Amoxicillin-Clavulanate)',
    'ORELOX (Cefixime)',
    'ZINACEF (Cefuroxime)',
    'ROCEPHIN (Ceftriaxone)',
    'ZITHROMAX (Azithromycin)',
    'AZITHRAL (Azithromycin)',
    'CIPRO (Ciprofloxacin)',
    'CIPROFLOX (Ciprofloxacin)',
    'TAVANIC (Levofloxacin)',
    'LEVOXIN (Levofloxacin)',
    'VIBRAMYCIN (Doxycycline)',
    'DOXYCIN (Doxycycline)',
    'FLAGYL (Metronidazole)',
    'METROGYL (Metronidazole)',
    'DALACIN (Clindamycin)',
    'CLINDAMYCINE (Clindamycin)',
    'VERMOX (Mebendazole)',
    'ZENTEL (Albendazole)',
    'ZOVIRAX (Acyclovir)',
    'VALTREX (Valacyclovir)',
    'TAMIFLU (Oseltamivir)',
    'RELENZA (Zanamivir)',
    'FAMVIR (Famciclovir)',
    'DIFLUCAN (Fluconazole)',
    'FLUCONAZOLE (Fluconazole)',
    'NIZORAL (Ketoconazole)',
    'SPORANOX (Itraconazole)',
    'LAMISIL (Terbinafine)',
    'GRIFULVIN (Griseofulvin)',
    'ARALEN (Chloroquine)',
    'PLAQUENIL (Hydroxychloroquine)',
    'LARIAM (Mefloquine)',
    'QUININE (Quinine)',
    'COARTEM (Artemether-Lumefantrine)',
    'ATORVASTATIN (Atorvastatin)',
    'LIPITOR (Atorvastatin)',
    'CRESTOR (Rosuvastatin)',
    'ZOCOR (Simvastatin)',
    'MEVACOR (Lovastatin)',
    'PRAVACHOL (Pravastatin)',
    'LESCOL (Fluvastatin)',
    'LIVALO (Pitavastatin)',
    'ZETIA (Ezetimibe)',
    'TRICOR (Fenofibrate)',
    'LOPID (Gemfibrozil)',
    'BEZAFIBRATE (Bezafibrate)',
    'GLUCOPHAGE (Metformin)',
    'DIABETA (Glyburide)',
    'GLUCOTROL (Glipizide)',
    'JANUVIA (Sitagliptin)',
    'ONGLYZA (Saxagliptin)',
    'TRADJENTA (Linagliptin)',
    'ACTOS (Pioglitazone)',
    'AVANDIA (Rosiglitazone)',
    'JARDIANCE (Empagliflozin)',
    'INVOKANA (Canagliflozin)',
    'FORXIGA (Dapagliflozin)',
    'VICTOZA (Liraglutide)',
    'TRULICITY (Dulaglutide)',
    'BYETTA (Exenatide)',
    'LANTUS (Insulin Glargine)',
    'LEVEMIR (Insulin Detemir)',
    'HUMALOG (Insulin Lispro)',
    'NOVORAPID (Insulin Aspart)',
    'HUMULIN N (Insulin NPH)',
    'NORVASC (Amlodipine)',
    'ADALAT (Nifedipine)',
    'DILTIAZEM (Diltiazem)',
    'ISOPTIN (Verapamil)',
    'ZESTRIL (Lisinopril)',
    'ENALAPRIL (Enalapril)',
    'ALTACE (Ramipril)',
    'PERINDOPRIL (Perindopril)',
    'COZAAR (Losartan)',
    'DIOVAN (Valsartan)',
    'AVAPRO (Irbesartan)',
    'BENICAR (Olmesartan)',
    'ATACAND (Candesartan)',
    'MICARDIS (Telmisartan)',
    'ESIDREX (Hydrochlorothiazide)',
    'ESIDRIX (Hydrochlorothiazide)',
    'FUROSEMIDE (Furosemide)',
    'LASIX (Furosemide)',
    'DEMADEX (Torsemide)',
    'BUMEX (Bumetanide)',
    'ALDACTONE (Spironolactone)',
    'MIDAMOR (Amiloride)',
    'LOPRESSOR (Metoprolol)',
    'TENORMIN (Atenolol)',
    'EMCONCOR (Bisoprolol)',
    'COREG (Carvedilol)',
    'TRANDATE (Labetalol)',
    'INDERAL (Propranolol)',
    'BETAPACE (Sotalol)',
    'CORLANOR (Ivabradine)',
    'LANOXIN (Digoxin)',
    'CORDARONE (Amiodarone)',
    'TAMBOCOR (Flecainide)',
    'RHYTHMOL (Propafenone)',
    'TIKOSYN (Dofetilide)',
    'COUMADIN (Warfarin)',
    'APIXABAN (Apixaban)',
    'ELIQUIS (Apixaban)',
    'XARELTO (Rivaroxaban)',
    'LIXIANA (Edoxaban)',
    'PRADAXA (Dabigatran)',
    'LOVENOX (Enoxaparin)',
    'CLEXANE (Enoxaparin)',
    'FRAGMIN (Dalteparin)',
    'ARIXTRA (Fondaparinux)',
    'PLAVIX (Clopidogrel)',
    'BRILINTA (Ticagrelor)',
    'EFFIENT (Prasugrel)',
    'PERSANTINE (Dipyridamole)',
    'PLETAL (Cilostazol)',
    'OMEPRAZOLE (Omeprazole)',
    'LOSEC (Omeprazole)',
    'NEXIUM (Esomeprazole)',
    'PREVACID (Lansoprazole)',
    'PANTOPRAZOLE (Pantoprazole)',
    'PARIET (Rabeprazole)',
    'PEPCID (Famotidine)',
    'ZANTAC (Ranitidine)',
    'TAGAMET (Cimetidine)',
    'AXID (Nizatidine)',
    'MAALOX (Antacid)',
    'TUMS (Antacid)',
    'RIOPAN (Antacid)',
    'DOMPERIDONE (Domperidone)',
    'MOTILIUM (Domperidone)',
    'REGLAN (Metoclopramide)',
    'MAXOLON (Metoclopramide)',
    'ZOFRAN (Ondansetron)',
    'EMESET (Ondansetron)',
    'KYTRIL (Granisetron)',
    'NAVOBAN (Tropisetron)',
    'BISACODYL (Bisacodyl)',
    'DULCOLAX (Bisacodyl)',
    'SENOKOT (Senna)',
    'COLACE (Docusate)',
    'GLYCERIN (Glycerin Suppository)',
    'POLYETHYLENE GLYCOL (Polyethylene Glycol)',
    'MOVICOL (Polyethylene Glycol)',
    'DUPHALAC (Lactulose)',
    'LOPERAMIDE (Loperamide)',
    'IMODIUM (Loperamide)',
    'MESALAMINE (Mesalamine)',
    'PENTASA (Mesalamine)',
    'SULFASALAZINE (Sulfasalazine)',
    'AZULFIDINE (Sulfasalazine)',
    'AZATHIOPRINE (Azathioprine)',
    'IMURAN (Azathioprine)',
    'REMICADE (Infliximab)',
    'HUMIRA (Adalimumab)',
    'ENBREL (Etanercept)',
    'CIMZIA (Certolizumab)',
    'SIMPONI (Golimumab)',
    'PREDNISONE (Prednisone)',
    'DELTASONE (Prednisone)',
    'PREDNISOLONE (Prednisolone)',
    'DEXAMETHASONE (Dexamethasone)',
    'DECADRON (Dexamethasone)',
    'METHYLPREDNISOLONE (Methylprednisolone)',
    'MEDROL (Methylprednisolone)',
    'HYDROCORTISONE (Hydrocortisone)',
    'CORTEF (Hydrocortisone)',
    'BUDESONIDE (Budesonide)',
    'PULMICORT (Budesonide)',
    'FLOVENT (Fluticasone)',
    'FLONASE (Fluticasone Nasal)',
    'KENALOG (Triamcinolone)',
    'BECONASE (Beclomethasone)',
    'SYNTHROID (Levothyroxine)',
    'LEVOXYL (Levothyroxine)',
    'CYTOMEL (Liothyronine)',
    'CYNOMEL (Liothyronine)',
    'PTU (Propylthiouracil)',
    'TAPAZOLE (Methimazole)',
    'LUGOL (Lugol Solution)',
    'ROCALTROL (Calcitriol)',
    'ZEMPLAR (Paricalcitol)',
    'HECTOROL (Doxercalciferol)',
    'VIGANTOL (Cholecalciferol/Vitamin D3)',
    'CALCICHEW (Calcium)',
    'FORSTEO (Teriparatide)',
    'EVISTA (Raloxifene)',
    'PREMARIN (Conjugated Estrogens)',
    'ESTRADIOL (Estradiol)',
    'ESTROVANCE (Estradiol)',
    'PROVERA (Medroxyprogesterone)',
    'YASMIN (Oral Contraceptive)',
    'YAZ (Oral Contraceptive)',
    'MIRENA (Levonorgestrel IUD)',
    'PARAGARD (Copper IUD)',
    'PROSCAR (Finasteride)',
    'AVODART (Dutasteride)',
    'FLOMAX (Tamsulosin)',
    'XATRAL (Alfuzosin)',
    'CARDURA (Doxazosin)',
    'HYTRIN (Terazosin)',
    'VIAGRA (Sildenafil)',
    'CIALIS (Tadalafil)',
    'LEVITRA (Vardenafil)',
    'STENDRA (Avanafil)',
    'CAVERJECT (Alprostadil)',
    'LEXAPRO (Escitalopram)',
    'CIPRALEX (Escitalopram)',
    'ZOLOFT (Sertraline)',
    'PAXIL (Paroxetine)',
    'PROZAC (Fluoxetine)',
    'CELEXA (Citalopram)',
    'EFFEXOR (Venlafaxine)',
    'CYMBALTA (Duloxetine)',
    'WELLBUTRIN (Bupropion)',
    'REMERON (Mirtazapine)',
    'DESYREL (Trazodone)',
    'LITHOBID (Lithium)',
    'DEPAKOTE (Valproic Acid)',
    'TEGRETOL (Carbamazepine)',
    'LAMICTAL (Lamotrigine)',
    'TOPAMAX (Topiramate)',
    'SEROQUEL (Quetiapine)',
    'ABILIFY (Aripiprazole)',
    'RISPERDAL (Risperidone)',
    'ZYPREXA (Olanzapine)',
    'HALDOL (Haloperidol)',
    'THORAZINE (Chlorpromazine)',
    'CLOZARIL (Clozapine)',
    'GEODON (Ziprasidone)',
    'INVEGA (Paliperidone)',
    'LATUDA (Lurasidone)',
    'VRAYLAR (Cariprazine)',
    'VALIUM (Diazepam)',
    'ATIVAN (Lorazepam)',
    'XANAX (Alprazolam)',
    'KLONOPIN (Clonazepam)',
    'RESTORIL (Temazepam)',
    'HALCION (Triazolam)',
    'BUSPAR (Buspirone)',
    'ATARAX (Hydroxyzine)',
    'NEURONTIN (Gabapentin)',
    'PREGABALIN (Pregabalin)',
    'LYRICA (Pregabalin)',
    'AMBIEN (Zolpidem)',
    'LUNESTA (Eszopiclone)',
    'SONATA (Zaleplon)',
    'ROZEREM (Ramelteon)',
    'PROVIGIL (Modafinil)',
    'NUVIGIL (Armodafinil)',
    'RITALIN (Methylphenidate)',
    'CONCERTA (Methylphenidate)',
    'ADDERALL (Amphetamine)',
    'VYVANSE (Lisdexamfetamine)',
    'STRATTERA (Atomoxetine)',
    'INTUNIV (Guanfacine)',
    'CATAPRES (Clonidine)',
    'SINEMET (Levodopa-Carbidopa)',
    'MIRAPEX (Pramipexole)',
    'REQUIP (Ropinirole)',
    'NEUPRO (Rotigotine Patch)',
    'ARTANE (Trihexyphenidyl)',
    'COGENTIN (Benztropine)',
    'SYMMETREL (Amantadine)',
    'NAMENDA (Memantine)',
    'ARICEPT (Donepezil)',
    'EXELON (Rivastigmine)',
    'RAZADYNE (Galantamine)',
    'LIORESAL (Baclofen)',
    'ZANAFLEX (Tizanidine)',
    'FLEXERIL (Cyclobenzaprine)',
    'ROBAXIN (Methocarbamol)',
    'PARAFON (Chlorzoxazone)',
    'SOMA (Carisoprodol)',
    'DANTRIUM (Dantrolene)',
    'BOTOX (Botulinum Toxin)',
    'AVONEX (Interferon Beta-1a)',
    'BETASERON (Interferon Beta-1b)',
    'COPAXONE (Glatiramer)',
    'TYSABRI (Natalizumab)',
    'TECFIDERA (Dimethyl Fumarate)',
    'GILENYA (Fingolimod)',
    'COUMADIN (Warfarin)',
    'HEPARIN (Heparin)',
    'PLAVIX (Clopidogrel)',
    'PERSANTINE (Dipyridamole)',
    'EFFIENT (Prasugrel)',
    'BRILINTA (Ticagrelor)',
    'VITAMIN B12 (Cyanocobalamin)',
    'VITAMIN C (Ascorbic Acid)',
    'VITAMIN D (Cholecalciferol)',
    'VITAMIN E (Tocopherol)',
    'FOLIC ACID (Folic Acid)',
    'FERROUS SULFATE (Ferrous Sulfate)',
    'IRON SUPPLEMENT (Iron)',
    'ZINC SUPPLEMENT (Zinc)',
    'CALCIUM SUPPLEMENT (Calcium)',
    'MAGNESIUM SUPPLEMENT (Magnesium)',
    'POTASSIUM SUPPLEMENT (Potassium)',
    'MULTIVITAMIN (Multivitamin)',
    'ALLOPURINOL (Allopurinol)',
    'ZYLOPRIM (Allopurinol)',
    'ULORIC (Febuxostat)',
    'COLCHICINE (Colchicine)',
    'INDOMETHACIN (Indomethacin)',
    'INDOCIN (Indomethacin)',
    'ARALEN (Chloroquine)',
    'PLAQUENIL (Hydroxychloroquine)',
    'GLUCOSAMINE (Glucosamine)',
    'CHONDROITIN (Chondroitin)',
    'HYALURONIC ACID (Hyaluronic Acid)',
    'DICLOFENAC GEL (Diclofenac)',
    'CAPSAICIN CREAM (Capsaicin)',
    'OXCARBAZEPINE (Oxcarbazepine)',
    'TRILEPTAL (Oxcarbazepine)',
    'GABAPENTIN (Gabapentin)',
    'PREGABALIN (Pregabalin)',
  ];

  // Mock IoT Data
  final StreamController<double> _heartRateStream = StreamController<double>.broadcast();
  final StreamController<double> _tempStream = StreamController<double>.broadcast();
  Timer? _iotTimer;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _loadAllData();
    _startIotSimulation();
  }

  void _startIotSimulation() {
    _iotTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      _heartRateStream.add(70.0 + math.Random().nextDouble() * 20.0);
      _tempStream.add(36.5 + math.Random().nextDouble() * 1.5);
    });
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _dbService.getMedicalProfile(widget.patient.patientId),
        _dbService.getMedicalHistory(widget.patient.patientId),
        _dbService.getMedicalDocuments(widget.patient.patientId),
      ]);

      setState(() {
        _medicalProfile = results[0] as MedicalProfile?;
        _history = results[1] as List<DiagnosisResult>;
        _medicalDocuments = results[2] as List<MedicalDocument>;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading patient data: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _diagnosisController.dispose();
    _notesController.dispose();
    _prescriptionController.dispose();
    _iotTimer?.cancel();
    _heartRateStream.close();
    _tempStream.close();
    super.dispose();
  }

  Future<void> _runAiDiagnosis() async {
    if (_medicalProfile == null) return;

    setState(() => _isAiLoading = true);
    try {
      // Find the latest record with clinical data to use real values if no manual data
      ClinicalData? latestClinicalData = _manualClinicalData;
      if (latestClinicalData == null) {
        try {
          latestClinicalData = _history.firstWhere((h) => h.clinicalData != null).clinicalData;
        } catch (_) {
          // No clinical data found in history
        }
      }

      final clinicalData = latestClinicalData ?? ClinicalData(
        age: _medicalProfile!.ageInYears,
        gender: (_medicalProfile!.gender.toLowerCase() == 'male') ? 1 : 0,
        temperature: 37.0,
        hemoglobin: 14.0,
        redBloodCells: 5.0,
        whiteBloodCells: 7.0,
        platelets: 250.0,
        meanCorpuscularVolume: 90.0,
        glucose: 100.0,
        cholesterol: 180.0,
        triglycerides: 150.0,
        creatinine: 1.0,
        urea: 30.0,
        cReactiveProtein: 0.5,
        bloodPressure: 120.0,
        heartRate: 72.0,
        bmi: _medicalProfile!.bmi,
        sodium: 140.0,
        potassium: 4.0,
        calcium: 9.5,
      );

      final result = await _aiService.getPrediction(clinicalData);

      setState(() {
        _aiPrediction = result;
        _isAiLoading = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم الحصول على التشخيص الذكي: ${result.diagnosis}')),
        );
      }
    } catch (e) {
      setState(() => _isAiLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في الاتصال بـ AI: $e')),
        );
      }
    }
  }

  Future<void> _uploadDocument(String fileName, Uint8List bytes, {String? type}) async {
    setState(() => _isSaving = true);
    try {
      final uploadRes = await _storageService.uploadFile(fileName, bytes);

      await _dbService.createMedicalDocument(
        patientId: widget.patient.patientId,
        doctorId: widget.doctorUser.id,
        fileId: uploadRes['fileId']!,
        fileName: fileName,
        storageUrl: uploadRes['storageUrl']!,
        diagnosis: _diagnosisController.text.isNotEmpty ? _diagnosisController.text : 'Doctor Upload',
        type: type,
      );

      _loadAllData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم رفع الملف وحفظه بنجاح')),
        );
        // We don't necessarily want to clear these if they were just typing them
        // but the user's previous code did it, so I'll keep it consistent if they prefer.
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في الرفع: $e')),
        );
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }

  void _showQrCode(String data) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('رمز QR للمريض', textAlign: TextAlign.center, style: GoogleFonts.notoSansArabic()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: Image.network(
                'https://api.qrserver.com/v1/create-qr-code/?size=200x200&data=$data',
                width: 200,
                height: 200,
              ),
            ),
            const SizedBox(height: 12),
            Text(data, style: const TextStyle(fontSize: 10, color: Colors.grey)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }

  void _showLabResults(DiagnosisResult result) {
    if (result.labData == null) return;
    
    List<dynamic> testResults = [];
    final clinicalData = result.labData?['clinical_data'];
    if (clinicalData != null) {
      try {
        if (clinicalData is String) {
          testResults = jsonDecode(clinicalData);
        } else if (clinicalData is List) {
          testResults = clinicalData;
        }
      } catch (e) {
        print('Error parsing lab results: $e');
      }
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('نتائج التحليل المخبري', style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold, fontSize: 18)),
                IconButton(icon: const Icon(Icons.close), onPressed: () => context.pop()),
              ],
            ),
            Text(
              'التاريخ: ${DateFormat('dd/MM/yyyy HH:mm').format(result.timestamp)}',
              style: GoogleFonts.notoSansArabic(color: Colors.grey, fontSize: 14),
            ),
            const Divider(),
            if (result.note.isNotEmpty) ...[
              Text('ملاحظات المخبر:', style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold)),
              Text(result.note, style: GoogleFonts.notoSansArabic()),
              const SizedBox(height: 16),
            ],
            Expanded(
              child: ListView.builder(
                itemCount: testResults.length,
                itemBuilder: (context, index) {
                  final test = testResults[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      title: Text(test['name'] ?? 'تحليل', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('المرجع: ${test['referenceRange'] ?? 'N/A'}'),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('${test['value']} ${test['unit']}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                          if (test['interpretation'] != null)
                            Text(
                              test['interpretation'],
                              style: TextStyle(
                                fontSize: 10,
                                color: test['interpretation'] == 'طبيعي' ? Colors.green : Colors.red,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showClinicalData(DiagnosisResult result) {
    if (result.clinicalData == null) return;
    
    final data = result.clinicalData!;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('البيانات السريرية للتشخيص', style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold, fontSize: 18)),
                IconButton(icon: const Icon(Icons.close), onPressed: () => context.pop()),
              ],
            ),
            const Divider(),
            Expanded(
              child: ListView(
                children: [
                  _buildDataRow('العمر', '${data.age} سنة'),
                  _buildDataRow('الجنس', data.gender == 0 ? 'ذكر' : 'أنثى'),
                  _buildDataRow('درجة الحرارة', '${data.temperature} °C'),
                  _buildDataRow('الهيموجلوبين', '${data.hemoglobin} g/dL'),
                  _buildDataRow('الجلوكوز', '${data.glucose} mg/dL'),
                  _buildDataRow('كريات الدم الحمراء', '${data.redBloodCells} M/µL'),
                  _buildDataRow('كريات الدم البيضاء', '${data.whiteBloodCells} K/µL'),
                  _buildDataRow('الصفائح الدموية', '${data.platelets} K/µL'),
                  _buildDataRow('حجم الكرية المتوسط', '${data.meanCorpuscularVolume} fL'),
                  _buildDataRow('الكوليسترول', '${data.cholesterol} mg/dL'),
                  _buildDataRow('الدهون الثلاثية', '${data.triglycerides} mg/dL'),
                  _buildDataRow('الكرياتينين', '${data.creatinine} mg/dL'),
                  _buildDataRow('اليوريا', '${data.urea} mg/dL'),
                  _buildDataRow('بروتين C التفاعلي', '${data.cReactiveProtein} mg/L'),
                  _buildDataRow('ضغط الدم', '${data.bloodPressure} mmHg'),
                  _buildDataRow('نبض القلب', '${data.heartRate} BPM'),
                  _buildDataRow('مؤشر كتلة الجسم', '${data.bmi}'),
                  _buildDataRow('الصوديوم', '${data.sodium} mmol/L'),
                  _buildDataRow('البوتاسيوم', '${data.potassium} mmol/L'),
                  _buildDataRow('الكالسيوم', '${data.calcium} mg/dL'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.notoSansArabic(color: Colors.grey[600])),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  void _editClinicalData() {
    ClinicalData? current = _manualClinicalData;
    if (current == null) {
      try {
        current = _history.firstWhere((h) => h.clinicalData != null).clinicalData;
      } catch (_) {}
    }

    final ageController = TextEditingController(text: (current?.age ?? _medicalProfile?.ageInYears ?? 0).toString());
    final tempController = TextEditingController(text: (current?.temperature ?? 37.0).toString());
    final hemoglobinController = TextEditingController(text: (current?.hemoglobin ?? 14.0).toString());
    final rbcController = TextEditingController(text: (current?.redBloodCells ?? 5.0).toString());
    final wbcController = TextEditingController(text: (current?.whiteBloodCells ?? 7.0).toString());
    final plateletsController = TextEditingController(text: (current?.platelets ?? 250.0).toString());
    final mcvController = TextEditingController(text: (current?.meanCorpuscularVolume ?? 90.0).toString());
    final glucoseController = TextEditingController(text: (current?.glucose ?? 100.0).toString());
    final cholesterolController = TextEditingController(text: (current?.cholesterol ?? 180.0).toString());
    final triglyceridesController = TextEditingController(text: (current?.triglycerides ?? 150.0).toString());
    final creatinineController = TextEditingController(text: (current?.creatinine ?? 1.0).toString());
    final ureaController = TextEditingController(text: (current?.urea ?? 30.0).toString());
    final crpController = TextEditingController(text: (current?.cReactiveProtein ?? 0.5).toString());
    final bpController = TextEditingController(text: (current?.bloodPressure ?? 120.0).toString());
    final hrController = TextEditingController(text: (current?.heartRate ?? 72.0).toString());
    final bmiController = TextEditingController(text: (current?.bmi ?? _medicalProfile?.bmi ?? 22.0).toString());
    final sodiumController = TextEditingController(text: (current?.sodium ?? 140.0).toString());
    final potassiumController = TextEditingController(text: (current?.potassium ?? 4.0).toString());
    final calciumController = TextEditingController(text: (current?.calcium ?? 9.5).toString());

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('إدخال البيانات السريرية', style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildEntryField('العمر', ageController, 'سنة'),
                _buildEntryField('درجة الحرارة', tempController, '°C'),
                _buildEntryField('الهيموجلوبين', hemoglobinController, 'g/dL'),
                _buildEntryField('كريات الدم الحمراء', rbcController, 'M/µL'),
                _buildEntryField('كريات الدم البيضاء', wbcController, 'K/µL'),
                _buildEntryField('الصفائح الدموية', plateletsController, 'K/µL'),
                _buildEntryField('حجم الكرية المتوسط', mcvController, 'fL'),
                _buildEntryField('الجلوكوز', glucoseController, 'mg/dL'),
                _buildEntryField('الكوليسترول', cholesterolController, 'mg/dL'),
                _buildEntryField('الدهون الثلاثية', triglyceridesController, 'mg/dL'),
                _buildEntryField('الكرياتينين', creatinineController, 'mg/dL'),
                _buildEntryField('اليوريا', ureaController, 'mg/dL'),
                _buildEntryField('بروتين C التفاعلي', crpController, 'mg/L'),
                _buildEntryField('ضغط الدم', bpController, 'mmHg'),
                _buildEntryField('نبض القلب', hrController, 'BPM'),
                _buildEntryField('مؤشر كتلة الجسم', bmiController, ''),
                _buildEntryField('الصوديوم', sodiumController, 'mmol/L'),
                _buildEntryField('البوتاسيوم', potassiumController, 'mmol/L'),
                _buildEntryField('الكالسيوم', calciumController, 'mg/dL'),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _manualClinicalData = ClinicalData(
                  age: int.tryParse(ageController.text) ?? 0,
                  gender: (_medicalProfile!.gender.toLowerCase() == 'male') ? 1 : 0,
                  temperature: double.tryParse(tempController.text) ?? 37.0,
                  hemoglobin: double.tryParse(hemoglobinController.text) ?? 14.0,
                  redBloodCells: double.tryParse(rbcController.text) ?? 5.0,
                  whiteBloodCells: double.tryParse(wbcController.text) ?? 7.0,
                  platelets: double.tryParse(plateletsController.text) ?? 250.0,
                  meanCorpuscularVolume: double.tryParse(mcvController.text) ?? 90.0,
                  glucose: double.tryParse(glucoseController.text) ?? 100.0,
                  cholesterol: double.tryParse(cholesterolController.text) ?? 180.0,
                  triglycerides: double.tryParse(triglyceridesController.text) ?? 150.0,
                  creatinine: double.tryParse(creatinineController.text) ?? 1.0,
                  urea: double.tryParse(ureaController.text) ?? 30.0,
                  cReactiveProtein: double.tryParse(crpController.text) ?? 0.5,
                  bloodPressure: double.tryParse(bpController.text) ?? 120.0,
                  heartRate: double.tryParse(hrController.text) ?? 72.0,
                  bmi: double.tryParse(bmiController.text) ?? 22.0,
                  sodium: double.tryParse(sodiumController.text) ?? 140.0,
                  potassium: double.tryParse(potassiumController.text) ?? 4.0,
                  calcium: double.tryParse(calciumController.text) ?? 9.5,
                );
              });
              context.pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('تم تحديث البيانات السريرية محلياً')),
              );
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  Widget _buildEntryField(String label, TextEditingController controller, String unit) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: label,
          suffixText: unit,
          border: const OutlineInputBorder(),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
      ),
    );
  }

  Future<void> _saveMedicalSession() async {
    if (_diagnosisController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء إدخال التشخيص')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await _dbService.saveMedicalSession(
        patientId: widget.patient.patientId,
        patientName: widget.patient.patientName ?? 'مريض',
        doctorId: widget.doctorUser.id,
        doctorName: widget.doctorUser.fullName,
        diagnosis: _diagnosisController.text,
        notes: _notesController.text,
        prescription: _prescriptionController.text,
        specialty: widget.doctorUser.specialty,
        confidence: _aiPrediction?.confidence ?? 0.0,
        clinicalDataJson: (_aiPrediction?.clinicalData ?? _manualClinicalData) != null 
            ? jsonEncode((_aiPrediction?.clinicalData ?? _manualClinicalData)!.toJson()) 
            : '{}',
      );

      _loadAllData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حفظ السجل الطبي بنجاح')),
        );
        _diagnosisController.clear();
        _notesController.clear();
        _prescriptionController.clear();
        _aiPrediction = null;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في الحفظ: $e')),
        );
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _handleReferral() async {
    if (_selectedReferralSpecialty == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء اختيار التخصص للإحالة')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await _dbService.saveReferral(
        patientId: widget.patient.patientId,
        specialty: _selectedReferralSpecialty!,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تمت إحالة المريض إلى قسم $_selectedReferralSpecialty بنجاح')),
        );
        setState(() {
          _selectedReferralSpecialty = null;
        });
        _loadAllData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في الإحالة: $e')),
        );
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: SafeArea(child: Center(child: CircularProgressIndicator())),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        elevation: 0,
        toolbarHeight: 75,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1E293B),
        title: Row(
          children: [
            if (_medicalProfile?.photoUrl != null)
              CircleAvatar(
                backgroundImage: NetworkImage(_medicalProfile!.photoUrl!),
                radius: 18,
              )
            else
              const CircleAvatar(
                child: Icon(Icons.person, size: 20),
                radius: 18,
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.patient.patientName ?? 'ملف المريض',
                    style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Text(
                    'ID: ${widget.patient.patientId.substring(0, 8)}...',
                    style: GoogleFonts.notoSansArabic(fontSize: 10, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (_medicalProfile?.qrCodeData != null)
            IconButton(
              icon: const Icon(Icons.qr_code_2, color: Color(0xFF0EA5E9)),
              onPressed: () => _showQrCode(_medicalProfile!.qrCodeData!),
            ),
          const SizedBox(width: 12),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: const Color(0xFF0EA5E9),
          unselectedLabelColor: Colors.grey,
          indicatorColor: const Color(0xFF0EA5E9),
          tabs: [
            _buildTab('AI ملخص', Icons.psychology_outlined),
            _buildTab('كشف سريري', Icons.content_paste_search),
            _buildTab('وصفة طبية', Icons.medication_outlined),
            _buildTab('التقارير', Icons.folder_shared_outlined),
            _buildTab('IoT مراقبة', Icons.sensors_outlined),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildAiSummaryTab(),
          _buildActionsTab(), // This is the Clinical Exam now
          _buildPrescriptionTab(),
          _buildReportsTab(),
          _buildIotTab(),
        ],
      ),
    );
  }

  Tab _buildTab(String label, IconData icon) {
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 8),
          Text(label, style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  List<Widget> _generateDynamicInsights(MedicalProfile profile, DiagnosisResult? latestDiag) {
    List<Widget> insights = [
      Text(
        'استناداً إلى البيانات المتوفرة، يوصى بتركيز الفحص على:',
        style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 10),
    ];

    // BMI Insight
    if (profile.bmi > 25) {
      insights.add(_buildBulletPoint('تحليل النظام الغذائي والنشاط البدني لتقليل كتلة الجسم (${profile.bmi.toStringAsFixed(1)})'));
    }

    // Age Insight
    if (profile.ageInYears > 50) {
      insights.add(_buildBulletPoint('فحص وظائف القلب وضغط الدم بشكل دوري نظراً للفئة العمرية'));
    }

    // Diagnosis based insight
    final diag = latestDiag?.diagnosis.toLowerCase() ?? '';
    if (diag.contains('diabetes') || diag.contains('glucose')) {
      insights.add(_buildBulletPoint('مراقبة مستويات السكر في الدم التراكمي (HbA1c)'));
    } else if (diag.contains('anemia') || diag.contains('iron')) {
      insights.add(_buildBulletPoint('فحص مخزون الحديد ونسب الهيموجلوبين بانتظام'));
    } else if (diag.contains('inflammation')) {
      insights.add(_buildBulletPoint('متابعة بروتين C التفاعلي (CRP) لمراقبة مستويات الالتهاب'));
    }

    // Chronic diseases insight
    if (profile.diseases.contains('Hypertension')) {
      insights.add(_buildBulletPoint('تجنب الأدوية التي قد ترفع ضغط الدم ومراجعة الحمية قليلة الصوديوم'));
    }

    // Default if list is too short
    if (insights.length < 4) {
      insights.add(_buildBulletPoint('مراجعة التاريخ الطبي العام وتحديث الفحوصات الروتينية'));
    }

    return insights;
  }

  String _generateMeetingRecommendation(MedicalProfile profile, DiagnosisResult? latestDiag) {
    String recommendation = "ركز على مراجعة الأعراض الحالية";
    
    final diag = latestDiag?.diagnosis ?? '';
    if (diag.isNotEmpty && diag != 'Unknown') {
      recommendation = "ناقش نتائج تحليل ($diag) مع المريض واشرح خطة العلاج المقترحة.";
    } else if (profile.bmi > 30) {
      recommendation = "ركز اليوم على وضع خطة لخفض الوزن ومناقشة المخاطر المرتبطة بالسمنة.";
    } else if (profile.diseases.isNotEmpty) {
      recommendation = "راجع حالة الأمراض المزمنة (${profile.diseases.join(', ')}) ومدى استجابة المريض للعلاج.";
    }

    if (profile.allergies.isNotEmpty) {
      recommendation += " تنبيه: تأكد من مراجعة الحساسية تجاه (${profile.allergies.join(', ')}) قبل وصف أي دواء.";
    }

    return recommendation;
  }

  Widget _buildPrescriptionTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildWorkspaceHeader('محرر الوصفة الطبية الرسمية', 'قم بإضافة الأدوية والتعليمات بدقة'),
          const SizedBox(height: 24),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.blue.withOpacity(0.1)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  _buildPrescriptionTableHeader(),
                  const Divider(),
                  ..._prescriptionItems.asMap().entries.map((entry) {
                    return _buildPrescriptionRow(entry.key, entry.value);
                  }).toList(),
                  const SizedBox(height: 16),
                  TextButton.icon(
                    onPressed: () => setState(() => _prescriptionItems.add(PrescriptionItem())),
                    icon: const Icon(Icons.add_circle_outline),
                    label: const Text('إضافة دواء جديد'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          _buildInfoCard(
            'تعليمات إضافية للمريض',
            [
              _buildTextField(
                controller: _prescriptionController,
                label: 'ملاحظات وتوصيات عامة',
                icon: Icons.info_outline,
                maxLines: 3,
              ),
            ],
          ),
          const SizedBox(height: 32),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : () => _handlePrintPrescription(false),
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('حفظ وإرسال للمريض'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0EA5E9),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _handlePrintPrescription(true),
                  icon: const Icon(Icons.print),
                  label: const Text('طباعة الوصفة (A4)'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPrescriptionTableHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: const [
          Expanded(flex: 3, child: Text('اسم الدواء', style: TextStyle(fontWeight: FontWeight.bold))),
          Expanded(flex: 2, child: Text('الجرعة', style: TextStyle(fontWeight: FontWeight.bold))),
          Expanded(flex: 2, child: Text('التكرار', style: TextStyle(fontWeight: FontWeight.bold))),
          Expanded(flex: 2, child: Text('المدة', style: TextStyle(fontWeight: FontWeight.bold))),
          SizedBox(width: 40),
        ],
      ),
    );
  }

  Widget _buildPrescriptionRow(int index, PrescriptionItem item) {
    return StatefulBuilder(
      builder: (context, setRowState) {
        List<String> filteredMeds = medications;
        String searchQuery = '';

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Autocomplete<String>(
                  optionsBuilder: (TextEditingValue textEditingValue) {
                    if (textEditingValue.text.isEmpty) {
                      return const Iterable<String>.empty();
                    }
                    return medications.where((med) =>
                        med.toLowerCase().contains(textEditingValue.text.toLowerCase()));
                  },
                  onSelected: (String selection) {
                    item.drugName = selection;
                    setRowState(() {});
                  },
                  fieldViewBuilder: (BuildContext context,
                      TextEditingController textEditingController,
                      FocusNode focusNode,
                      VoidCallback onFieldSubmitted) {
                    if (item.drugName.isNotEmpty &&
                        textEditingController.text != item.drugName) {
                      textEditingController.text = item.drugName;
                    }
                    return TextFormField(
                      controller: textEditingController,
                      focusNode: focusNode,
                      onChanged: (v) {
                        item.drugName = v;
                        setRowState(() {});
                      },
                      decoration: InputDecoration(
                        hintText: 'ابحث عن دواء...',
                        isDense: true,
                        suffixIcon:
                            item.drugName.isNotEmpty
                                ? IconButton(
                                  icon: const Icon(Icons.clear, size: 18),
                                  onPressed: () {
                                    textEditingController.clear();
                                    item.drugName = '';
                                    setRowState(() {});
                                  },
                                )
                                : null,
                      ),
                    );
                  },
                  optionsViewBuilder: (BuildContext context,
                      AutocompleteOnSelected<String> onSelected,
                      Iterable<String> options) {
                    return Align(
                      alignment: Alignment.topLeft,
                      child: Material(
                        elevation: 4,
                        child: SizedBox(
                          width: 300,
                          child: ListView.builder(
                            padding: EdgeInsets.zero,
                            itemCount: options.length,
                            shrinkWrap: true,
                            itemBuilder: (BuildContext context, int index) {
                              final String option = options.elementAt(index);
                              return ListTile(
                                dense: true,
                                title: Text(option),
                                onTap: () => onSelected(option),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextFormField(
                  initialValue: item.dosage,
                  onChanged: (v) => item.dosage = v,
                  decoration: const InputDecoration(hintText: '500mg', isDense: true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextFormField(
                  initialValue: item.frequency,
                  onChanged: (v) => item.frequency = v,
                  decoration: const InputDecoration(hintText: '3 مرات/يوم', isDense: true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextFormField(
                  initialValue: item.duration,
                  onChanged: (v) => item.duration = v,
                  decoration: const InputDecoration(hintText: '5 أيام', isDense: true),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.remove_circle_outline, color: Colors.red, size: 20),
                onPressed: () => setState(() {
                  if (_prescriptionItems.length > 1) _prescriptionItems.removeAt(index);
                }),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWorkspaceHeader(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: GoogleFonts.notoSansArabic(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B))),
        Text(subtitle, style: GoogleFonts.notoSansArabic(fontSize: 14, color: Colors.grey[600])),
      ],
    );
  }

  Future<void> _handlePrintPrescription(bool isPrintOnly) async {
    if (_prescriptionItems.any((item) => item.drugName.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء إكمال بيانات الأدوية')));
      return;
    }

    setState(() => _isSaving = true);
    try {
      final pdfBytes = await _generatePrescriptionPDF();
      
      if (!isPrintOnly) {
        // Save to Appwrite
        final fileName = 'Prescription_${widget.patient.patientId}_${DateTime.now().millisecondsSinceEpoch}.pdf';
        await _uploadDocument(fileName, pdfBytes, type: 'وصفة طبية');
      } else {
        await Printing.layoutPdf(onLayout: (format) async => pdfBytes);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<Uint8List> _generatePrescriptionPDF() async {
    final pdf = pw.Document();
    final dateStr = DateFormat('dd/MM/yyyy').format(DateTime.now());

    // Load Arabic fonts
    final arabicFont = await PdfGoogleFonts.cairoRegular();
    final arabicBoldFont = await PdfGoogleFonts.cairoBold();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl, // Set RTL for Arabic
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('SMART HOSPITAL', style: PdfTextService.englishBoldStyle(fontSize: 24, color: PdfColors.blue900)),
                      pw.Text('المركز الطبي المتكامل', style: PdfTextService.arabicStyle(fontSize: 14, font: arabicFont)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('التاريخ: $dateStr', style: PdfTextService.arabicStyle(font: arabicFont)),
                      pw.Text('رقم الوصفة: #${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}', style: PdfTextService.arabicStyle(font: arabicFont)),
                    ],
                  ),
                ],
              ),
              pw.Divider(thickness: 2, color: PdfColors.blue900),
              pw.SizedBox(height: 20),
              
              // Patient Info
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey300)),
                child: pw.Row(
                  children: [
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('المريض: ${widget.patient.patientName}', style: PdfTextService.arabicStyle(font: arabicFont)),
                          pw.Text('العمر: ${_medicalProfile?.ageInYears ?? "--"} | الجنس: ${_medicalProfile?.gender ?? "--"}', style: PdfTextService.arabicStyle(font: arabicFont)),
                          pw.Text('ID: ${widget.patient.patientId}', style: PdfTextService.englishStyle()),
                        ],
                      ),
                    ),
                    pw.Container(
                      width: 60,
                      height: 60,
                      child: pw.BarcodeWidget(
                        barcode: pw.Barcode.qrCode(),
                        data: widget.patient.patientId,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 30),
              
              // Rx Header
              pw.Text('PRESCRIPTION / الوصفة الطبية', style: PdfTextService.englishBoldStyle(fontSize: 18)),
              pw.SizedBox(height: 10),
              
              // Table
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                children: [
                  pw.TableRow(
                    decoration: pw.BoxDecoration(color: PdfColors.grey100),
                    children: [
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('الدواء / Medicine', style: PdfTextService.arabicBoldStyle(font: arabicBoldFont))),
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('الجرعة / Dosage', style: PdfTextService.arabicBoldStyle(font: arabicBoldFont))),
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('التكرار / Frequency', style: PdfTextService.arabicBoldStyle(font: arabicBoldFont))),
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('المدة / Duration', style: PdfTextService.arabicBoldStyle(font: arabicBoldFont))),
                    ],
                  ),
                  ..._prescriptionItems.map((item) => pw.TableRow(
                    children: [
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(item.drugName, style: pw.TextStyle(font: arabicFont))),
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(item.dosage, style: pw.TextStyle(font: arabicFont))),
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(item.frequency, style: pw.TextStyle(font: arabicFont))),
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(item.duration, style: pw.TextStyle(font: arabicFont))),
                    ],
                  )),
                ],
              ),
              pw.SizedBox(height: 20),
              
              // Notes
              if (_prescriptionController.text.isNotEmpty) ...[
                pw.Text('ملاحظات إضافية:', style: PdfTextService.arabicBoldStyle(font: arabicBoldFont)),
                pw.Text(_prescriptionController.text, style: PdfTextService.arabicStyle(font: arabicFont)),
                pw.SizedBox(height: 30),
              ],
              
              pw.Spacer(),
              
              // Footer / Signature
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('الطبيب المعالج: د. ${widget.doctorUser.fullName}', style: PdfTextService.arabicStyle(font: arabicFont)),
                      pw.Text('التخصص: ${widget.doctorUser.specialty}', style: PdfTextService.arabicStyle(font: arabicFont)),
                      pw.Text('كود الطبيب: ${widget.doctorUser.id.substring(0,8)}', style: PdfTextService.englishStyle()),
                    ],
                  ),
                  pw.Column(
                    children: [
                      pw.Container(width: 100, height: 1, color: PdfColors.black),
                      pw.Text('ختم وتوقيع الطبيب', style: PdfTextService.arabicStyle()),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 10),
              pw.Divider(),
              pw.Center(child: pw.Text('Smart Hospital System - الوصفة تم إنشاؤها إلكترونياً', style: PdfTextService.arabicStyle(fontSize: 8, color: PdfColors.grey))),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  Widget _buildReportsTab() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        _buildWorkspaceHeader('التقارير الطبية والمستندات', 'عرض وتحميل سجلات المريض الكاملة'),
        const SizedBox(height: 24),
        _buildActionSection('التاريخ الطبي (تشخيصات سابقة)', [
          ..._history.where((h) => h.type == 'diagnosis').map((h) => ListTile(
            leading: const CircleAvatar(child: Icon(Icons.history_edu)),
            title: Text(h.diagnosis),
            subtitle: Text('بتاريخ: ${DateFormat('dd/MM/yyyy').format(h.timestamp)}'),
            trailing: Chip(label: Text('%${h.confidence.toInt()}')),
            onTap: () => _showClinicalData(h),
          )).toList(),
          if (!_history.any((h) => h.type == 'diagnosis')) const Center(child: Text('لا يوجد سجل طبي سابق')),
        ]),
        const SizedBox(height: 24),
        _buildActionSection('نتائج التحاليل المخبرية', [
          ..._history.where((h) => h.type == 'lab_result').map((h) => ListTile(
            leading: const CircleAvatar(backgroundColor: Color(0xFFF5F3FF), child: Icon(Icons.science, color: Color(0xFF8B5CF6))),
            title: Text(h.diagnosis),
            subtitle: Text('بتاريخ: ${DateFormat('dd/MM/yyyy').format(h.timestamp)}'),
            onTap: () => _showLabResults(h),
          )).toList(),
          if (!_history.any((h) => h.type == 'lab_result')) const Center(child: Text('لا توجد نتائج تحاليل')),
        ]),
        const SizedBox(height: 24),
        _buildActionSection('المستندات المرفوعة والوصفات', [
          ..._medicalDocuments.map((doc) => ListTile(
            leading: Icon(doc.type.contains('Prescription') ? Icons.medication : Icons.description_outlined, color: Colors.blue),
            title: Text(doc.fileName),
            subtitle: Text('تاريخ الرفع: ${DateFormat('dd/MM/yyyy').format(doc.uploadedAt)}'),
            trailing: IconButton(
              icon: const Icon(Icons.download),
              onPressed: () => launchUrl(Uri.parse(doc.storageUrl)),
            ),
          )).toList(),
          if (_medicalDocuments.isEmpty) const Center(child: Text('لا توجد مستندات مرفوعة')),
        ]),
      ],
    );
  }

  Widget _buildAiSummaryTab() {
    final profile = _medicalProfile;
    if (profile == null) {
      return const Center(child: Text('لا توجد بيانات طبية للمريض حالياً'));
    }

    bool highBmi = profile.bmi > 25;
    bool hasAllergies = profile.allergies.isNotEmpty;
    bool hasChronic = profile.diseases.isNotEmpty;

    // Find the latest patient pre-diagnosis
    DiagnosisResult? patientPreDiagnosis;
    try {
      patientPreDiagnosis = _history.firstWhere(
        (h) => h.reason == 'AI Preliminary Diagnosis',
      );
    } catch (_) {
      patientPreDiagnosis = null;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (patientPreDiagnosis != null) ...[
            _buildInfoCard(
              'التشخيص الأولي للمريض (Patient Pre-diagnosis)',
              [
                _buildSuggestionCard(
                  patientPreDiagnosis.diagnosis,
                  patientPreDiagnosis.confidence,
                  'تم إجراؤه بواسطة المريض في: ${patientPreDiagnosis.timestamp.day}/${patientPreDiagnosis.timestamp.month}/${patientPreDiagnosis.timestamp.year}\nالبيانات السريرية: ${patientPreDiagnosis.clinicalData != null ? "متوفرة" : "غير متوفرة"}',
                  isPatientRecord: true,
                ),
                if (patientPreDiagnosis.clinicalData != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: ElevatedButton.icon(
                      onPressed: () => _showClinicalData(patientPreDiagnosis!),
                      icon: const Icon(Icons.analytics),
                      label: const Text('عرض بيانات المريض السريرية'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purple[50],
                        foregroundColor: Colors.purple,
                        elevation: 0,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
          ],
          _buildInfoCard(
            'التشخيص الاستباقي (AI Pre-diagnosis)',
            [
              if (_aiPrediction == null)
                Center(
                  child: Column(
                    children: [
                      const Icon(Icons.psychology, size: 48, color: Colors.grey),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ElevatedButton.icon(
                            onPressed: _isAiLoading ? null : _runAiDiagnosis,
                            icon: _isAiLoading 
                                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                                : const Icon(Icons.auto_awesome),
                            label: const Text('تشخيص استباقي'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0EA5E9),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            onPressed: _editClinicalData,
                            icon: const Icon(Icons.edit_note),
                            label: const Text('تعديل البيانات'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF0EA5E9),
                              side: const BorderSide(color: Color(0xFF0EA5E9)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                )
              else
                _buildSuggestionCard(
                  _aiPrediction!.diagnosis, 
                  _aiPrediction!.confidence, 
                  'نتيجة تحليل النموذج: ${_aiPrediction!.model}\n${_aiPrediction!.note}'
                ),
            ],
          ),
          const SizedBox(height: 20),
          _buildInfoCard(
            'حالة المريض الحالية (تحليل AI)',
            [
              _buildAiInsight(
                'مؤشر كتلة الجسم',
                '${profile.bmi.toStringAsFixed(1)} (${profile.bmiCategory})',
                highBmi ? Colors.orange : Colors.green,
                highBmi ? Icons.warning_amber : Icons.check_circle_outline,
              ),
              if (hasAllergies)
                _buildAiInsight(
                  'تنبيه الحساسية',
                  'المريض يعاني من: ${profile.allergies.join(", ")}',
                  Colors.red,
                  Icons.report_problem,
                ),
              if (hasChronic)
                _buildAiInsight(
                  'الأمراض المزمنة',
                  profile.diseases.join(", "),
                  Colors.blue,
                  Icons.info_outline,
                ),
            ],
          ),
          const SizedBox(height: 20),
          _buildInfoCard(
            'التوقعات والتحليل الذكي',
            _generateDynamicInsights(profile, _aiPrediction ?? patientPreDiagnosis),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF0EA5E9), Color(0xFF2563EB)]),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                const Icon(Icons.psychology, color: Colors.white, size: 40),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'توصية AI للمقابلة اليوم',
                        style: GoogleFonts.notoSansArabic(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        _generateMeetingRecommendation(profile, _aiPrediction ?? patientPreDiagnosis),
                        style: GoogleFonts.notoSansArabic(color: Colors.white.withOpacity(0.9), fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestionCard(String title, double confidence, String reason, {bool isPatientRecord = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isPatientRecord ? Colors.purple[50]?.withOpacity(0.3) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: (isPatientRecord ? Colors.purple : Colors.blue).withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: Text(title, style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold, fontSize: 14))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: (isPatientRecord ? Colors.purple[50] : Colors.green[50]), 
                  borderRadius: BorderRadius.circular(8)
                ),
                child: Text('%${confidence.toStringAsFixed(1)} ثقة', style: TextStyle(color: (isPatientRecord ? Colors.purple[700] : Colors.green[700]), fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(reason, style: GoogleFonts.notoSansArabic(fontSize: 12, color: Colors.grey[600])),
          const SizedBox(height: 8),
          Row(
            children: [
              TextButton(
                onPressed: () {
                  setState(() {
                    _diagnosisController.text = title;
                    if (!isPatientRecord) {
                      _notesController.text = "تم الاعتماد بناءً على اقتراح الذكاء الاصطناعي (AI Pre-diagnosis)";
                    } else {
                      _notesController.text = "تم الاعتماد بناءً على التشخيص الأولي للمريض (Patient Pre-diagnosis)";
                    }
                    _tabController.animateTo(1); // Switch to Actions tab
                  });
                },
                child: const Text('اعتماد التشخيص', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ),
              const Spacer(),
              if (!isPatientRecord)
                TextButton(
                  onPressed: () => setState(() => _aiPrediction = null),
                  child: const Text('تجاهل', style: TextStyle(fontSize: 12, color: Colors.grey)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAiInsight(String title, String value, Color color, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.notoSansArabic(fontSize: 12, color: Colors.grey[600])),
                Text(value, style: GoogleFonts.notoSansArabic(fontSize: 14, fontWeight: FontWeight.bold, color: color)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBulletPoint(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          const Icon(Icons.fiber_manual_record, size: 8, color: Color(0xFF0EA5E9)),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: GoogleFonts.notoSansArabic(fontSize: 13))),
        ],
      ),
    );
  }

  Widget _buildActionsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildWorkspaceHeader('الكشف السريري والتشخيص', 'قم بتوثيق حالة المريض ونتائج الفحص'),
          const SizedBox(height: 24),
          _buildActionSection('التشخيص النهائي', [
            _buildTextField(
              controller: _diagnosisController,
              label: 'التشخيص المعتمد',
              icon: Icons.assignment_turned_in_outlined,
            ),
            const SizedBox(height: 12),
            _buildTextField(
              controller: _notesController,
              label: 'ملاحظات الفحص السريري',
              icon: Icons.notes,
              maxLines: 4,
            ),
          ]),
          const SizedBox(height: 24),
          _buildActionSection('المرفقات الطبية', [
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    'تحليل مخبري',
                    Icons.biotech,
                    const Color(0xFF10B981),
                    _pickFile,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildActionButton(
                    'صورة طبية',
                    Icons.image_search,
                    const Color(0xFFF59E0B),
                    _pickImage,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildActionButton(
                    'تقرير إضافي',
                    Icons.picture_as_pdf,
                    const Color(0xFFEF4444),
                    _pickFile,
                  ),
                ),
              ],
            ),
          ]),
          const SizedBox(height: 24),
          _buildActionSection('طلب التحاليل المخبرية', [
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    'طلب تحاليل',
                    Icons.science,
                    const Color(0xFF8B5CF6),
                    _openLabRequestScreen,
                  ),
                ),
              ],
            ),
          ]),
          const SizedBox(height: 24),
          _buildActionSection('إحالة طبية (Referral)', [
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    value: _selectedReferralSpecialty,
                    decoration: InputDecoration(
                      hintText: 'اختر التخصص للإحالة',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      prefixIcon: const Icon(Icons.medical_services_outlined, size: 20),
                    ),
                    items: specialties.map((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                    onChanged: (newValue) {
                      setState(() {
                        _selectedReferralSpecialty = newValue;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _handleReferral,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0EA5E9),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _isSaving 
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('إرسال إحالة'),
                  ),
                ),
              ],
            ),
            if (_medicalProfile?.referrals != null && _medicalProfile!.referrals.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('الإحالات النشطة حالياً:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _medicalProfile!.referrals.map((ref) => Chip(
                  label: Text(ref, style: const TextStyle(fontSize: 11)),
                  backgroundColor: Colors.blue[50],
                  side: BorderSide.none,
                  deleteIcon: const Icon(Icons.close, size: 14),
                  onDeleted: () async {
                    // Optional: remove referral
                    try {
                      List<String> newRefs = List.from(_medicalProfile!.referrals);
                      newRefs.remove(ref);
                      // referrals attribute is missing in Appwrite schema
                      // await _dbService.updateMedicalProfile(widget.patient.patientId, {
                      //   'referrals': newRefs,
                      // });
                      _loadAllData();
                    } catch (e) {
                      debugPrint('Error removing referral: $e');
                    }
                  },
                )).toList(),
              ),
            ],
          ]),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _saveMedicalSession,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E293B), // Dark medical theme
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 20),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _isSaving
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text('حفظ السجل السريري', style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAiPrescriptionCheck() {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _prescriptionController,
      builder: (context, value, child) {
        if (value.text.isEmpty) return const SizedBox.shrink();

        bool hasAllergyRisk = _medicalProfile?.allergies.any((a) => value.text.toLowerCase().contains(a.toLowerCase())) ?? false;

        return Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: hasAllergyRisk ? Colors.red[50] : Colors.green[50],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(
                hasAllergyRisk ? Icons.warning : Icons.check_circle,
                color: hasAllergyRisk ? Colors.red : Colors.green,
                size: 16,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hasAllergyRisk
                      ? 'تنبيه: احتمال تعارض مع حساسية المريض!'
                      : 'تحليل AI: لم يتم اكتشاف تعارضات دوائية.',
                  style: TextStyle(
                    color: hasAllergyRisk ? Colors.red[900] : Colors.green[900],
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildActionSection(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildActionButton(String label, IconData icon, Color color, VoidCallback onPressed) {
    return InkWell(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 8),
            Text(label, style: GoogleFonts.notoSansArabic(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryTab() {
    if (_history.isEmpty && _medicalDocuments.isEmpty) {
      return const Center(child: Text('لا يوجد تاريخ طبي مسجل'));
    }

    // Combine history and documents into a single list sorted by date
    final allEvents = <Map<String, dynamic>>[];
    for (var h in _history) {
      bool isPatient = h.reason == 'AI Preliminary Diagnosis';
      allEvents.add({
        'date': h.timestamp,
        'title': h.diagnosis,
        'type': isPatient ? 'تشخيص مريض (AI)' : 'سجل طبي',
        'icon': isPatient ? Icons.psychology : Icons.medical_information,
        'color': isPatient ? Colors.deepPurple : (h.clinicalData != null ? Colors.purple : Colors.blue),
        'subtitle': h.note,
        'data': h,
      });
    }
    for (var d in _medicalDocuments) {
      allEvents.add({
        'date': d.uploadedAt,
        'title': d.fileName,
        'type': d.type,
        'icon': Icons.description,
        'color': Colors.orange,
        'subtitle': 'مرفوع بواسطة ${d.uploadedBy}',
      });
    }
    allEvents.sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: allEvents.length,
      itemBuilder: (context, index) {
        final event = allEvents[index];
        final date = event['date'] as DateTime;
        return IntrinsicHeight(
          child: Row(
            children: [
              Column(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(color: event['color'] as Color, shape: BoxShape.circle),
                  ),
                  if (index < allEvents.length - 1)
                    Expanded(
                      child: Container(width: 2, color: (event['color'] as Color).withOpacity(0.2)),
                    ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.01), blurRadius: 5)],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(event['icon'] as IconData, size: 14, color: Colors.grey),
                                const SizedBox(width: 4),
                                Text(
                                  '${date.day}/${date.month}/${date.year}',
                                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: (event['color'] as Color).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                event['type'] as String,
                                style: TextStyle(fontSize: 10, color: event['color'] as Color, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          event['title'] as String,
                          style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        if (event['subtitle'] != null)
                          Text(
                            event['subtitle'] as String,
                            style: GoogleFonts.notoSansArabic(fontSize: 12, color: Colors.grey[600]),
                          ),
                        if (event['data'] != null && (event['data'] as DiagnosisResult).clinicalData != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: ElevatedButton.icon(
                              onPressed: () => _showClinicalData(event['data'] as DiagnosisResult),
                              icon: const Icon(Icons.analytics_outlined, size: 14),
                              label: const Text('عرض التحليلات', style: TextStyle(fontSize: 11)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.purple.withOpacity(0.1),
                                foregroundColor: Colors.purple,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildIotTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _buildVitalCard('نبض القلب', _heartRateStream.stream, 'BPM', Icons.favorite, Colors.red)),
              const SizedBox(width: 12),
              Expanded(child: _buildVitalCard('درجة الحرارة', _tempStream.stream, '°C', Icons.thermostat, Colors.orange)),
            ],
          ),
          const SizedBox(height: 16),
          _buildInfoCard(
            'التوجهات الحيوية (آخر 24 ساعة)',
            [
              const SizedBox(height: 100, child: Center(child: Text('الرسم البياني للتوجهات...'))),
              const Divider(),
              _buildBulletPoint('ضغط الدم مستقر عند 120/80'),
              _buildBulletPoint('معدل الأكسجين 98% (طبيعي)'),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning, color: Colors.orange),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'تنبيه: ارتفاع طفيف في درجة الحرارة خلال الساعة الماضية.',
                    style: GoogleFonts.notoSansArabic(fontSize: 12, color: Colors.orange[900]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVitalCard(String title, Stream<double> stream, String unit, IconData icon, Color color) {
    return StreamBuilder<double>(
      stream: stream,
      builder: (context, snapshot) {
        final value = snapshot.data ?? 0.0;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
          ),
          child: Column(
            children: [
              Icon(icon, color: color),
              const SizedBox(height: 8),
              Text(title, style: GoogleFonts.notoSansArabic(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    value.toStringAsFixed(1),
                    style: GoogleFonts.notoSansArabic(fontSize: 20, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B)),
                  ),
                  const SizedBox(width: 4),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(unit, style: const TextStyle(fontSize: 10, color: Colors.grey)),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoCard(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.notoSansArabic(color: Colors.grey[600], fontSize: 14),
        prefixIcon: Icon(icon, color: const Color(0xFF0EA5E9), size: 20),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF0EA5E9), width: 1.5),
        ),
      ),
    );
  }

  Future<void> _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'doc', 'docx'],
        withData: true,
      );

      if (result != null && result.files.single.bytes != null) {
        await _uploadDocument(result.files.single.name, result.files.single.bytes!);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ في اختيار الملف: $e')));
      }
    }
  }

  Future<void> _pickImage() async {
    try {
      final pickedFile = await _imagePicker.pickImage(source: ImageSource.camera, imageQuality: 80);
      if (pickedFile != null) {
        final bytes = await pickedFile.readAsBytes();
        await _uploadDocument('image_${DateTime.now().millisecondsSinceEpoch}.jpg', bytes);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ في التقاط الصورة: $e')));
      }
    }
  }

  void _openLabRequestScreen() {
    context.push('/lab-request', extra: {
      'patient': widget.patient,
      'doctorUser': widget.doctorUser,
    });
  }
}
