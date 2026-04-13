class FrenchValidator {
  static const String _frenchCharsPattern = r"^[a-zA-Z0-9àâäçèéêëîïôùûüœæ\s\-\']+$";

  static bool isFrenchOnly(String text) {
    if (text.isEmpty) {
      return false;
    }
    final regex = RegExp(_frenchCharsPattern);
    return regex.hasMatch(text);
  }

  static String? validateUsername(String username) {
    if (username.isEmpty) {
      return 'اسم المستخدم مطلوب';
    }

    if (username.length < 3) {
      return 'اسم المستخدم يجب أن يكون 3 أحرف على الأقل';
    }

    if (username.length > 20) {
      return 'اسم المستخدم يجب أن يكون 20 حرف على الأكثر';
    }

    if (!isFrenchOnly(username)) {
      return 'اسم المستخدم يجب أن يحتوي على أحرف فرنسية فقط';
    }

    return null;
  }
}
