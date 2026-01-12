import 'dart:convert';
import 'package:flutter_quill/flutter_quill.dart' as quill;

class QuillHelper {
  /// Converts Quill delta JSON to plain text
  static String deltaToPlainText(String content) {
    try {
      // Try to parse as Quill delta JSON
      final delta = quill.Document.fromJson(jsonDecode(content));
      return delta.toPlainText();
    } catch (e) {
      // If parsing fails, return as is (backward compatibility with plain text notes)
      return content;
    }
  }

  /// Checks if content is in Quill delta format
  static bool isQuillFormat(String content) {
    try {
      jsonDecode(content);
      return true;
    } catch (e) {
      return false;
    }
  }
}
