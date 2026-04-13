import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class PdfTextService {
  static pw.TextStyle arabicStyle({
    double fontSize = 12,
    pw.FontWeight fontWeight = pw.FontWeight.normal,
    pw.TextDecoration decoration = pw.TextDecoration.none,
    double? height,
    PdfColor color = const PdfColor(0, 0, 0),
    pw.Font? font,
  }) {
    return pw.TextStyle(
      font: font,
      fontSize: fontSize,
      fontWeight: fontWeight,
      decoration: decoration,
      height: height,
      color: color,
    );
  }

  static pw.TextStyle arabicBoldStyle({
    double fontSize = 12,
    pw.TextDecoration decoration = pw.TextDecoration.none,
    double? height,
    PdfColor color = const PdfColor(0, 0, 0),
    pw.Font? font,
  }) {
    return arabicStyle(
      fontSize: fontSize,
      fontWeight: pw.FontWeight.bold,
      decoration: decoration,
      height: height,
      color: color,
      font: font,
    );
  }

  static pw.TextStyle englishStyle({
    double fontSize = 12,
    pw.FontWeight fontWeight = pw.FontWeight.normal,
    pw.TextDecoration decoration = pw.TextDecoration.none,
    double? height,
    PdfColor color = const PdfColor(0, 0, 0),
  }) {
    return pw.TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      decoration: decoration,
      height: height,
      color: color,
    );
  }

  static pw.TextStyle englishBoldStyle({
    double fontSize = 12,
    pw.TextDecoration decoration = pw.TextDecoration.none,
    double? height,
    PdfColor color = const PdfColor(0, 0, 0),
  }) {
    return englishStyle(
      fontSize: fontSize,
      fontWeight: pw.FontWeight.bold,
      decoration: decoration,
      height: height,
      color: color,
    );
  }
}
