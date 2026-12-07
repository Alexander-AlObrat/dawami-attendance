import 'package:flutter/material.dart';

class ShiftEntry {
  final String supermarketId;
  final TimeOfDay? actualCheckIn;
  final TimeOfDay? actualCheckOut;
  final String note;

  ShiftEntry({
    required this.supermarketId,
    this.actualCheckIn,
    this.actualCheckOut,
    this.note = '',
  });

  // Calculate worked hours for this shift
  double get workedHours {
    if (actualCheckIn == null || actualCheckOut == null) return 0.0;
    final inMinutes = actualCheckIn!.hour * 60 + actualCheckIn!.minute;
    final outMinutes = actualCheckOut!.hour * 60 + actualCheckOut!.minute;
    if (outMinutes <= inMinutes) return 0.0;
    return (outMinutes - inMinutes) / 60.0;
  }

  // Calculate delay in minutes compared to official start
  int calculateDelayMinutes(TimeOfDay officialStart) {
    if (actualCheckIn == null) return 0;
    final actualMinutes = actualCheckIn!.hour * 60 + actualCheckIn!.minute;
    final officialMinutes = officialStart.hour * 60 + officialStart.minute;
    return (actualMinutes > officialMinutes) ? (actualMinutes - officialMinutes) : 0;
  }

  Map<String, dynamic> toJson() => {
        'supermarketId': supermarketId,
        'checkInHour': actualCheckIn?.hour,
        'checkInMinute': actualCheckIn?.minute,
        'checkOutHour': actualCheckOut?.hour,
        'checkOutMinute': actualCheckOut?.minute,
        'note': note,
      };

  factory ShiftEntry.fromJson(Map<String, dynamic> json) {
    final inHour = json['checkInHour'] as int?;
    final inMin = json['checkInMinute'] as int?;
    final outHour = json['checkOutHour'] as int?;
    final outMin = json['checkOutMinute'] as int?;

    return ShiftEntry(
      supermarketId: json['supermarketId'] as String? ?? '',
      actualCheckIn: inHour != null && inMin != null ? TimeOfDay(hour: inHour, minute: inMin) : null,
      actualCheckOut: outHour != null && outMin != null ? TimeOfDay(hour: outHour, minute: outMin) : null,
      note: json['note'] as String? ?? '',
    );
  }

  ShiftEntry copyWith({
    String? supermarketId,
    TimeOfDay? actualCheckIn,
    TimeOfDay? actualCheckOut,
    String? note,
  }) {
    return ShiftEntry(
      supermarketId: supermarketId ?? this.supermarketId,
      actualCheckIn: actualCheckIn ?? this.actualCheckIn,
      actualCheckOut: actualCheckOut ?? this.actualCheckOut,
      note: note ?? this.note,
    );
  }
}
