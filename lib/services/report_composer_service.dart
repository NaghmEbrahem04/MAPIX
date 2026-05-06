class ReportComposerDraft {
  final String composedText;
  final List<String> followUpQuestions;
  final List<String> detectedSignals;

  const ReportComposerDraft({
    required this.composedText,
    required this.followUpQuestions,
    required this.detectedSignals,
  });
}

/// "AI Report Composer" (local) – turns a short user sentence into a
/// structured, professional municipal report description.
///
/// This is intentionally deterministic and on-device.
/// Later you can swap the internals with your own trained model
/// (same input/output shape) without changing UI code.
class ReportComposerService {
  const ReportComposerService();

  ReportComposerDraft compose({
    required String userText,
    required String? address,
    required String? categoryId,
    required String? priority,
    required bool hasImage,
  }) {
    final raw = userText.trim();
    final signals = <String>[];
    final questions = <String>[];

    final what = _inferWhat(raw, signals);
    final where = (address ?? '').trim().isNotEmpty ? address!.trim() : null;
    final when = _inferWhen(raw, signals);
    final risk = _inferRisk(raw, signals);

    if (raw.isEmpty) {
      questions.add('מה הבעיה בדיוק? (למשל: בור בכביש / תאורה לא עובדת)');
    }
    if (where == null) {
      questions.add('איפה בדיוק זה נמצא? (רחוב/צומת/ליד מה?)');
    }
    if (when == null) {
      questions.add('ממתי הבעיה קיימת? (היום/אתמול/שבוע)');
    }
    if (risk == null) {
      questions.add('האם יש סכנה מיידית? (סכנת נפילה/תאונה/חשמל חשוף)');
    }
    if (!hasImage) {
      questions.add('אפשר לצרף תמונה ברורה של המפגע? זה מזרז טיפול.');
    }
    if ((categoryId ?? '').isEmpty) {
      questions.add('איזו קטגוריה הכי מתאימה למפגע?');
    }
    if ((priority ?? '').isEmpty) {
      questions.add('מה רמת הדחיפות? (נמוך/בינוני/גבוה)');
    }

    final composed = _buildComposedText(
      raw: raw,
      what: what,
      where: where,
      when: when,
      risk: risk,
      categoryId: categoryId,
      priority: priority,
      hasImage: hasImage,
    );

    return ReportComposerDraft(
      composedText: composed,
      followUpQuestions: questions.take(6).toList(),
      detectedSignals: signals.take(6).toList(),
    );
  }

  String _buildComposedText({
    required String raw,
    required String? what,
    required String? where,
    required String? when,
    required String? risk,
    required String? categoryId,
    required String? priority,
    required bool hasImage,
  }) {
    final b = StringBuffer();
    b.writeln('תיאור מקצועי (נוצר אוטומטית):');
    b.writeln();

    b.writeln('מה: ${what ?? (raw.isEmpty ? 'לא צוין' : raw)}');
    b.writeln('איפה: ${where ?? 'לא צוין'}');
    b.writeln('מתי: ${when ?? 'לא צוין'}');
    b.writeln('סיכון/השפעה: ${risk ?? 'לא צוין'}');

    final meta = <String>[];
    if ((categoryId ?? '').isNotEmpty) meta.add('קטגוריה: $categoryId');
    if ((priority ?? '').isNotEmpty) meta.add('דחיפות: $priority');
    meta.add(hasImage ? 'מצורפת תמונה' : 'ללא תמונה');
    if (meta.isNotEmpty) {
      b.writeln();
      b.writeln('פרטים נוספים: ${meta.join(' | ')}');
    }

    return b.toString().trim();
  }

  String? _inferWhat(String text, List<String> signals) {
    if (text.isEmpty) return null;
    final t = text.toLowerCase();
    const keywords = <String, String>{
      'בור': 'בור/שקע בכביש',
      'שקע': 'שקע/שקיעה בכביש',
      'סדק': 'סדק/שבר בתשתית',
      'תאורה': 'תקלה בתאורה',
      'פנס': 'פנס רחוב לא תקין',
      'זבל': 'מפגע ניקיון/אשפה',
      'אשפה': 'מפגע ניקיון/אשפה',
      'גרפיטי': 'גרפיטי/השחתה',
      'ריח': 'מפגע תברואתי (ריח חריג)',
      'נזילה': 'נזילת מים/ביוב',
      'הצפה': 'הצפה/מים עומדים',
      'חשמל': 'סכנה/תקלה חשמלית',
      'חוט': 'חוט/כבל חשוף',
      'עץ': 'מפגע צמחייה/עץ',
      'ענף': 'ענף מסוכן/נפול',
      'רכב': 'רכב נטוש/חוסם',
      'חסום': 'חסימה/מכשול בדרך',
    };
    for (final e in keywords.entries) {
      if (t.contains(e.key)) {
        signals.add('זוהה סוג מפגע: ${e.value}');
        return e.value;
      }
    }
    return null;
  }

  String? _inferWhen(String text, List<String> signals) {
    final t = text.toLowerCase();
    if (t.contains('היום')) {
      signals.add('זוהה זמן: היום');
      return 'היום';
    }
    if (t.contains('אתמול')) {
      signals.add('זוהה זמן: אתמול');
      return 'אתמול';
    }
    if (t.contains('שבוע') || t.contains('שבועיים') || t.contains('חודש')) {
      signals.add('זוהה זמן: תקופה');
      return 'כבר תקופה (לא צוין במדויק)';
    }
    return null;
  }

  String? _inferRisk(String text, List<String> signals) {
    final t = text.toLowerCase();
    if (t.contains('מסוכן') || t.contains('סכנה')) {
      signals.add('זוהה סיכון: סכנה');
      return 'קיימת סכנה לציבור';
    }
    if (t.contains('תאונה') || t.contains('נפילה')) {
      signals.add('זוהה סיכון: תאונה/נפילה');
      return 'חשש לתאונה/נפילה';
    }
    if (t.contains('חשמל') || t.contains('חוט')) {
      signals.add('זוהה סיכון: חשמל');
      return 'חשש לסכנת התחשמלות';
    }
    return null;
  }
}

