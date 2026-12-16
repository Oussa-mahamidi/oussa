import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../profile/models/teacher_profile.dart';
import '../../sessions/models/session_model.dart';

class PdfGeneratorService {
  static Future<void> exportAndPreview({
    required TeacherProfile? profile,
    required List<SessionModel> sessions,
    required bool includeNotes,
    required bool includeImages,
    required bool includeStats,
    String title = 'دفتر الأستاذ الإلكتروني',
  }) async {
    final doc = pw.Document();
    final font = await PdfGoogleFonts.cairoRegular();
    final fontBold = await PdfGoogleFonts.cairoBold();

    final baseTheme = pw.ThemeData.withFont(base: font, bold: fontBold);
    final navy = PdfColor.fromHex('#0D1B2A');
    final gold = PdfColor.fromHex('#D4AF37');

    pw.MemoryImage? teacherPhoto;
    if (profile?.teacherPhotoPath != null && File(profile!.teacherPhotoPath!).existsSync()) {
      teacherPhoto = pw.MemoryImage(File(profile.teacherPhotoPath!).readAsBytesSync());
    }

    pw.MemoryImage? schoolLogo;
    if (profile?.schoolLogoPath != null && File(profile!.schoolLogoPath!).existsSync()) {
      schoolLogo = pw.MemoryImage(File(profile.schoolLogoPath!).readAsBytesSync());
    }

    final totalPresent = sessions.fold<int>(0, (sum, s) => sum + s.presentCount);
    final totalAbsent = sessions.fold<int>(0, (sum, s) => sum + s.absentCount);

    // Cover page
    doc.addPage(
      pw.Page(
        theme: baseTheme,
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        build: (ctx) => pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: gold, width: 3),
          ),
          padding: const pw.EdgeInsets.all(28),
          child: pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  if (schoolLogo != null)
                    pw.Image(schoolLogo, width: 70, height: 70)
                  else
                    pw.SizedBox(width: 70, height: 70),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text(profile?.schoolName ?? 'المؤسسة التربوية',
                          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: navy)),
                      pw.Text(profile?.provinceOrInspectorate ?? '',
                          style: const pw.TextStyle(fontSize: 12)),
                    ],
                  ),
                  if (teacherPhoto != null)
                    pw.ClipOval(child: pw.Image(teacherPhoto, width: 70, height: 70, fit: pw.BoxFit.cover))
                  else
                    pw.SizedBox(width: 70, height: 70),
                ],
              ),
              pw.Column(
                children: [
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                    decoration: pw.BoxDecoration(color: navy, borderRadius: pw.BorderRadius.circular(10)),
                    child: pw.Text(title,
                        style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: gold)),
                  ),
                  pw.SizedBox(height: 24),
                  pw.Text('الأستاذ(ة): ${profile?.fullName ?? 'غير محدد'}',
                      style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 8),
                  pw.Text('المادة: ${profile?.subjectName ?? ''} • الطور: ${profile?.educationStage ?? ''}',
                      style: const pw.TextStyle(fontSize: 14)),
                  pw.SizedBox(height: 6),
                  pw.Text('السنة الدراسية: ${profile?.academicYear ?? '2026/2027'}',
                      style: const pw.TextStyle(fontSize: 14)),
                  if (profile != null && profile.selectedLevels.isNotEmpty)
                    pw.Text('المستويات: ${profile.selectedLevels.join('، ')}',
                        style: const pw.TextStyle(fontSize: 13)),
                ],
              ),
              if (includeStats)
                pw.Container(
                  padding: const pw.EdgeInsets.all(14),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: navy),
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                    children: [
                      pw.Text('عدد الحصص: ${sessions.length}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      pw.Text('إجمالي الحضور: $totalPresent', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      pw.Text('إجمالي الغياب: $totalAbsent', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    // Sessions pages
    doc.addPage(
      pw.MultiPage(
        theme: baseTheme,
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        footer: (ctx) => pw.Align(
          alignment: pw.Alignment.centerLeft,
          child: pw.Text('صفحة ${ctx.pageNumber} من ${ctx.pagesCount}',
              style: const pw.TextStyle(fontSize: 10)),
        ),
        build: (ctx) => [
          for (final s in sessions) ...[
            pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 14),
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: navy, width: 1),
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('${s.sessionDate} (${s.startTime} - ${s.endTime})',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: navy)),
                      pw.Text('القسم: ${s.className ?? ''} | حضور: ${s.presentCount} | غياب: ${s.absentCount}',
                          style: const pw.TextStyle(fontSize: 10)),
                    ],
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text('المقطع: ${s.learningUnit} — المورد: ${s.knowledgeResource}',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                  if (s.activityText.isNotEmpty) pw.Text('النشاط: ${s.activityText}'),
                  if (s.summaryText.isNotEmpty) pw.Text('الحوصلة: ${s.summaryText}'),
                  if (s.exampleText.isNotEmpty) pw.Text('المثال: ${s.exampleText}'),
                  if (s.applicationText.isNotEmpty) pw.Text('التطبيق: ${s.applicationText}'),
                  if (includeNotes && s.teacherNotes.isNotEmpty)
                    pw.Text('ملاحظات الأستاذ: ${s.teacherNotes}',
                        style: const pw.TextStyle(color: PdfColors.grey700)),
                  if (includeImages && s.attachments.isNotEmpty) ...[
                    pw.SizedBox(height: 8),
                    pw.Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final att in s.attachments)
                          if (File(att.filePath).existsSync())
                            pw.Image(
                              pw.MemoryImage(File(att.filePath).readAsBytesSync()),
                              width: 110,
                              height: 80,
                              fit: pw.BoxFit.cover,
                            ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (_) async => doc.save());
  }
}
