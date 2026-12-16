import 'package:flutter/material.dart';

class DurationUtils {
  static int calculateMinutes(TimeOfDay start, TimeOfDay end) {
    final startMins = start.hour * 60 + start.minute;
    final endMins = end.hour * 60 + end.minute;
    final diff = endMins - startMins;
    return diff > 0 ? diff : 0;
  }

  static String formatTimeOfDay(TimeOfDay time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  static TimeOfDay parseTimeOfDay(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return const TimeOfDay(hour: 8, minute: 0);
    return TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 8,
      minute: int.tryParse(parts[1]) ?? 0,
    );
  }

  static String formatArabicDuration(int minutes) {
    if (minutes <= 0) return '0 دقيقة';
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (hours == 0) return '$mins دقيقة';
    if (mins == 0) return '$hours ساعة';
    return '$hours سا و $mins د';
  }
}
