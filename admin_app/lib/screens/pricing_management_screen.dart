import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/admin_database_service.dart';
import '../models/pricing_setting.dart';

class PricingManagementScreen extends StatefulWidget {
  const PricingManagementScreen({super.key});

  @override
  State<PricingManagementScreen> createState() => _PricingManagementScreenState();
}

class _PricingManagementScreenState extends State<PricingManagementScreen> {
  final _dbService = AdminDatabaseService();
  List<PricingSetting> _prices = [];
  bool _isLoading = true;

  final Map<String, List<String>> serviceNames = {
    'diagnosis': [
      'فحص عام شامل - Examen Clinique Complet',
      'تخطيط القلب - Électrocardiogramme (ECG)',
      'فحص الضغط - Mesure de la Tension Artérielle',
      'الأشعة السينية - Radiographie (Rayons X)',
      'التصوير بالموجات فوق الصوتية - Échographie',
      'التصوير المقطعي - Scanner (TDM)',
      'التصوير بالرنين المغناطيسي - IRM',
      'فحص قاع العين - Fond d\'Oeil',
      'تخطيط السمع - Audiométrie',
      'تخطيط الدماغ - Électroencéphalogramme (EEG)',
      'قياس التنفس - Spirométrie',
      'تنظير المعدة - Gastroscopie',
      'تنظير القولون - Coloscopie',
      'تصوير الثدي - Mammographie',
      'قياس كثافة العظام - Ostéodensitométrie',
      'فحص الكبد - Examen Hépatique',
      'فحص الكلى - Examen Rénal',
      'فحص الغدة الدرقية - Examen Thyroïdien',
      'فحص السكري - Examen de Diabète',
      'فحص المخ والأعصاب - Neurologie',
      'فحص المفاصل والعظام - Rhumatologie',
      'فحص الجهاز الهضمي - Gastro-entérologie',
      'فحص الجهاز التنفسي - Pneumologie',
      'فحص الجلد - Dermatologie',
      'فحص النساء والتوليد - Gynécologie',
      'فحص العيون - Ophtalmologie',
      'فحص الأنف والأذن والحنجرة - ORL',
      'فحص الطب النفسي - Psychiatrie',
      'فحص السمنة والتغذية - Nutrition',
      'فحص الحساسية - Allergologie',
    ],
    'lab_test': [
      'فحص الدم الكامل (CBC) - Numération Formule Sanguine (NFS)',
      'فحص سكر الدم - Glycémie',
      'فحص الكوليسترول - Cholestérol',
      'فحص وظائف الكبد - Bilan Hépatique',
      'فحص وظائف الكلى - Bilan Rénal',
      'فحص البول - Examen d\'Urine (ECBU)',
      'فحص الغدة الدرقية (TSH) - Bilan Thyroïdien (TSH)',
      'فحص الحديد - Bilan Martial (Ferritine)',
      'فحص فيتامين د - Vitamine D',
      'فحص الحمل (HCG) - Test de Grossesse (HCG)',
      'فحص فصيلة الدم - Groupage Sanguin',
      'فحص سرعة الترسيب - Vitesse de Sédimentation (VS)',
      'فحص البروتين التفاعلي C - Protéine C Réactive (CRP)',
      'فحص الدهون الثلاثية - Triglycérides',
      'فحص الهيموجلوبين السكري - Hémoglobine Glyquée (HbA1c)',
      'فحص اليوريا - Urée',
      'فحص الكرياتينين - Créatinine',
      'فحص حمض البوليك - Acide Urique',
      'فحص الكالسيوم - Calcium (Calcémie)',
      'فحص الصوديوم - Sodium (Natrémie)',
      'فحص البوتاسيوم - Potassium (Kaliémie)',
      'فحص المغنيسيوم - Magnésium (Magnésémie)',
      'فحص فوسفات الكالسيوم - Phosphore (Phosphatémie)',
      'فحص اختبار الزلال - Albumine',
      'فحص إنزيمات القلب (Troponin) - Troponine',
      'فحص عامل الروماتويد - Facteur Rhumatoïde',
      'فحص التهاب الكبد الفيروسي - Hépatite Virale',
      'فحص فيروس نقص المناعة البشرية (HIV) - VIH (SIDA)',
      'فحص الزهري - Syphilis (TPHA/VDRL)',
      'فحص الملاريا - Paludisme (Goutte épaisse)',
      'فحص كورونا (COVID-19) - COVID-19 (PCR/Antigénique)',
      'فحص الحساسية - Test d\'Allergie',
      'فحص مستضد البروستاتا النوعي - PSA (Prostate)',
      'فحص التخثر (PT/PTT) - Bilan d\'Hémostase (TP/TCA)',
      'فحص هرمون الحليب - Prolactine',
      'فحص الهرمون المنشط للحويصلة (FSH) - FSH',
      'فحص الهرمون المنشط للجسم الأصفر (LH) - LH',
      'فحص التستوستيرون - Testostérone',
      'فحص الاستراديول - Estradiol',
      'فحص البروجسترون - Progestérone',
      'فحص الفيتامينات - Bilan Vitaminique',
      'فحص الهرمونات الجنسية - Hormones Sexuelles',
      'فحص حساسية الألبان - Allergie au Lait',
      'فحص حساسية الفول السوداني - Allergie aux Arachides',
      'فحص حساسية المأكولات البحرية - Allergie aux Fruits de Mer',
      'فحص البروتين الدهني - Lipoprotéines',
      'فحص الزنك - Zinc',
      'فحص السيلينيوم - Sélénium',
      'فحص الغازات في الدم - Gaz du Sang',
      'فحص إنزيمات العضلات - CPK (Créatine Phosphokinase)',
      'فحص الأميليز - Amylase',
      'فحص الليباز - Lipase',
      'فحص الأمونيا - Ammoniaque',
      'فحص اللاكتات - Lactate',
      'فحص بروتين البول (24 ساعة) - Protéinurie des 24h',
      'فحص الخزعة - Biopsie',
      'فحص مسحة عنق الرحم - Frottis Cervico-Vaginal (FCV)',
      'فحص السائل المنوي - Spermogramme',
      'فحص فيتامين ب12 - Vitamine B12',
      'فحص حمض الفوليك - Acide Folique (Folates)',
      'فحص الأنسولين - Insuline',
      'فحص الكورتيزول - Cortisol',
      'فحص هرمون النمو - Hormone de Croissance (GH)',
      'فحص الأجسام المضادة للغدة الدرقية - Anti-TPO / Anti-TG',
      'فحص الواسمات الورامية - Marqueurs Tumoraux',
      'فحص مخزون الحديد - Ferritine',
      'فحص الكالسيوم المتأين - Calcium Ionisé',
      'فحص الكاتيكولامينات - Catécholamines',
      'فحص بيبتيد C - Peptide C',
      'فحص الهوموسيستين - Homocystéine',
    ],
  };

  @override
  void initState() {
    super.initState();
    _loadPrices();
  }

  Future<void> _loadPrices() async {
    setState(() => _isLoading = true);
    final prices = await _dbService.getPricingSettings();
    setState(() {
      _prices = prices;
      _isLoading = false;
    });
  }

  void _showAddPriceDialog() {
    final priceController = TextEditingController();
    String type = 'diagnosis';
    String? selectedName;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('إضافة خدمة / تحليل جديد', style: GoogleFonts.notoSansArabic()),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('نوع الخدمة:', style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                DropdownButton<String>(
                  value: type,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(value: 'diagnosis', child: Text('تشخيص / كشف')),
                    DropdownMenuItem(value: 'lab_test', child: Text('تحليل مخبري')),
                  ],
                  onChanged: (val) {
                    setDialogState(() {
                      type = val!;
                      selectedName = null;
                    });
                  },
                ),
                const SizedBox(height: 16),
                Text('اختر الخدمة:', style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                DropdownButton<String>(
                  value: selectedName,
                  isExpanded: true,
                  hint: Text('اختر ${type == 'diagnosis' ? 'التشخيص' : 'التحليل'}'),
                  items: serviceNames[type]!.map((name) {
                    return DropdownMenuItem(value: name, child: Text(name));
                  }).toList(),
                  onChanged: (val) => setDialogState(() => selectedName = val),
                ),
                const SizedBox(height: 16),
                Text('السعر:', style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                TextField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'السعر (DA)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => context.pop(), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () async {
                if (selectedName == null || selectedName!.isEmpty) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('يرجى اختيار ${type == 'diagnosis' ? 'التشخيص' : 'التحليل'}'),
                        backgroundColor: Colors.orange,
                      ),
                    );
                  }
                  return;
                }
                if (priceController.text.isEmpty) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('يرجى إدخال السعر'), backgroundColor: Colors.orange),
                    );
                  }
                  return;
                }
                try {
                  final newSetting = PricingSetting(
                    id: '',
                    type: type,
                    name: selectedName!,
                    price: double.parse(priceController.text),
                  );
                  await _dbService.addPricingSetting(newSetting);
                  if (mounted) {
                    context.pop();
                    await _loadPrices();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم حفظ الخدمة بنجاح'), backgroundColor: Colors.green),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
                    );
                  }
                }
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 80,
        title: Text('إدارة أسعار الخدمات', style: GoogleFonts.notoSansArabic()),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _prices.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.list_alt, size: 80, color: Colors.grey.shade300),
                      const SizedBox(height: 16),
                      Text('لا توجد خدمات مضافة بعد', style: GoogleFonts.notoSansArabic(color: Colors.grey)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: _prices.length,
                  itemBuilder: (context, index) {
                    final price = _prices[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        leading: Icon(
                          price.type == 'diagnosis' ? Icons.medical_services : Icons.biotech,
                          color: price.type == 'diagnosis' ? Colors.blue : Colors.green,
                        ),
                        title: Text(price.name, style: GoogleFonts.notoSansArabic()),
                        subtitle: Text(
                          price.type == 'diagnosis' ? 'كشف طبي' : 'تحليل مخبري',
                          style: GoogleFonts.notoSansArabic(fontSize: 12),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${price.price} DA',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.green),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.orange, size: 20),
                              onPressed: () => _showEditPriceDialog(price),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                              onPressed: () => _showDeleteConfirm(price),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddPriceDialog,
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showEditPriceDialog(PricingSetting price) {
    final priceController = TextEditingController(text: price.price.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('تعديل السعر', style: GoogleFonts.notoSansArabic()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(price.name, style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(
              controller: priceController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'السعر الجديد (DA)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              try {
                await _dbService.updatePricingSetting(price.id, double.parse(priceController.text));
                if (mounted) {
                  context.pop();
                  _loadPrices();
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
              }
            },
            child: const Text('تحديث'),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirm(PricingSetting price) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text('هل أنت متأكد من حذف سعر "${price.name}"؟'),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('إلغاء')),
          TextButton(
            onPressed: () async {
              try {
                await _dbService.deletePricingSetting(price.id);
                if (mounted) {
                  context.pop();
                  _loadPrices();
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
              }
            },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
