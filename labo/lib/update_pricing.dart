import 'dart:convert';
import 'package:http/http.dart' as http;

class AppwriteConfig {
  static const String endpoint = 'https://cloud.appwrite.io/v1';
  static const String projectId = '67489568000452668516';
  static const String databaseId = '674895f3002b8040f252';
  static const String collectionPricingId = '6749896b0006da235882';
}

void main() async {
  print('--- بدء تحديث أسعار التحاليل عبر HTTP ---');

  final Map<String, String> nameMapping = {
    'سكر الدم': 'Glucose (سكر الدم)',
    'صورة الدم الكاملة': 'FNS (صورة الدم الكاملة)',
    'الكوليسترول': 'Cholesterol (الكوليسترول)',
    'حمض البوليك': 'Acide Urique (حمض البوليك)',
    'اليوريا': 'Urée (اليوريا)',
    'الكرياتينين': 'Créatinine (الكرياتينين)',
    'الدهون الثلاثية': 'Triglycérides (الدهون الثلاثية)',
    'وظائف الكبد': 'Bilan Hépatique (وظائف الكبد)',
    'مخزون السكر': 'HbA1c (مخزون السكر)',
    'هرمون الغدة الدرقية': 'TSH (هرمون الغدة الدرقية)',
    'فيتامين د': 'Vitamine D (فيتامين د)',
    'فصيلة الدم': 'Groupe Sanguin (فصيلة الدم)',
    'CRP': 'CRP (البروتين التفاعلي C)',
    'الحديد': 'Fer Sérique (الحديد)',
    'وظائف الكلى': 'Bilan Rénal (وظائف الكلى)',
  };

  final baseUrl = '${AppwriteConfig.endpoint}/databases/${AppwriteConfig.databaseId}/collections/${AppwriteConfig.collectionPricingId}/documents';
  final headers = {
    'X-Appwrite-Project': AppwriteConfig.projectId,
    'Content-Type': 'application/json',
  };

  try {
    // 1. Fetch documents
    final response = await http.get(Uri.parse(baseUrl), headers: headers);
    if (response.statusCode != 200) {
      throw Exception('فشل جلب البيانات: ${response.body}');
    }

    final data = jsonDecode(response.body);
    final documents = data['documents'] as List;
    print('تم العثور على ${documents.length} سجل.');

    int updatedCount = 0;
    for (var doc in documents) {
      final String docId = doc['\$id'];
      final String oldName = doc['name'];
      final String type = doc['type'];

      if (type == 'lab_test' && nameMapping.containsKey(oldName)) {
        final newName = nameMapping[oldName]!;
        print('تحديث: $oldName -> $newName');

        final updateRes = await http.patch(
          Uri.parse('$baseUrl/$docId'),
          headers: headers,
          body: jsonEncode({'data': {'name': newName}}),
        );

        if (updateRes.statusCode == 200) {
          updatedCount++;
        } else {
          print('فشل تحديث $docId: ${updateRes.body}');
        }
      } else if (type == 'diagnosis' && oldName == 'رسم التشخيص') {
        print('تحديث: رسم التشخيص -> Consultation (كشف طبي)');
        final updateRes = await http.patch(
          Uri.parse('$baseUrl/$docId'),
          headers: headers,
          body: jsonEncode({'data': {'name': 'Consultation (كشف طبي)'}}),
        );
        if (updateRes.statusCode == 200) {
          updatedCount++;
        }
      }
    }

    print('--- انتهى التحديث ---');
    print('إجمالي السجلات المحدثة: $updatedCount');
  } catch (e) {
    print('حدث خطأ: $e');
  }
}
