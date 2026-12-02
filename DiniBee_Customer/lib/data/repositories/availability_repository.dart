import 'package:dio/dio.dart';
import '../../core/api_client.dart';

class AvailabilitySlot {
  final String startsAt;
  final String displayTime;
  const AvailabilitySlot({required this.startsAt, required this.displayTime});
}

class AvailableTableInfo {
  final String id;
  final String tableNumber;
  final String tableName;
  final int capacity;
  final String section;
  final int floor;
  const AvailableTableInfo({
    required this.id,
    required this.tableNumber,
    required this.tableName,
    required this.capacity,
    required this.section,
    required this.floor,
  });
}

class AvailabilityData {
  final List<AvailabilitySlot> timeSlots;
  final List<AvailableTableInfo> tables;
  final String reason;
  final String message;
  final bool available;
  const AvailabilityData({required this.timeSlots, required this.tables,
    this.reason = '', this.message = '', this.available = false});
}

class AvailabilityRepository {
  final Dio _dio = ApiClient().dio;

  Future<List<String>> availableTimes({
    required String restaurantId,
    required DateTime date,
    required int guests,
  }) async {
    final data = await getAvailabilityDetails(
      restaurantId: restaurantId,
      date: date,
      guests: guests,
    );
    return data.timeSlots.map((s) => s.displayTime).toList();
  }

  Future<AvailabilityData> getAvailabilityDetails({
    required String restaurantId,
    required DateTime date,
    required int guests,
    String? time,
  }) async {
    if (restaurantId.isEmpty) return const AvailabilityData(timeSlots: [], tables: []);
    final day = '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final queryParams = <String, dynamic>{'date': day, 'guests': guests};
    if (time != null && time.isNotEmpty) {
      queryParams['time'] = time;
    }

    final response = await _dio.get(
      '/restaurants/$restaurantId/availability',
      queryParameters: queryParams,
    );
    final envelope = response.data;
    final dynamic data = envelope is Map ? (envelope['data'] ?? envelope) : envelope;
    if (data is! Map) return const AvailabilityData(timeSlots: [], tables: []);

    final slotsRaw = data['availableTimeSlots'];
    final slots = <AvailabilitySlot>[];
    if (slotsRaw is List) {
      for (final s in slotsRaw) {
        if (s is Map) {
          final startsAt = s['startsAt']?.toString() ?? '';
          if (startsAt.isNotEmpty) {
            slots.add(AvailabilitySlot(
              startsAt: startsAt,
              displayTime: _displayTime(startsAt),
            ));
          }
        }
      }
    }

    final tablesRaw = data['availableTables'];
    final tables = <AvailableTableInfo>[];
    if (tablesRaw is List) {
      for (final t in tablesRaw) {
        if (t is Map) {
          tables.add(AvailableTableInfo(
            id: t['id']?.toString() ?? '',
            tableNumber: t['tableNumber']?.toString() ?? '',
            tableName: t['tableName']?.toString() ?? '',
            capacity: (t['capacity'] as num?)?.toInt() ?? 0,
            section: t['section']?.toString() ?? 'Indoor',
            floor: (t['floor'] as num?)?.toInt() ?? 1,
          ));
        }
      }
    }

    if (tables.isEmpty && slots.isNotEmpty && time == null) {
      final firstSlotStarts = slots.first.startsAt;
      final parsed = DateTime.tryParse(firstSlotStarts)?.toLocal();
      if (parsed != null) {
        final slotTimeParam = '${parsed.hour.toString().padLeft(2, '0')}:${parsed.minute.toString().padLeft(2, '0')}';
        try {
          final detailWithTable = await getAvailabilityDetails(
            restaurantId: restaurantId,
            date: date,
            guests: guests,
            time: slotTimeParam,
          );
          if (detailWithTable.tables.isNotEmpty) {
            return AvailabilityData(timeSlots: slots, tables: detailWithTable.tables, reason: data['reason']?.toString() ?? '', message: data['message']?.toString() ?? '', available: data['available'] == true);
          }
        } catch (_) {}
      }
    }

    return AvailabilityData(timeSlots: slots, tables: tables, reason: data['reason']?.toString() ?? '', message: data['message']?.toString() ?? '', available: data['available'] == true);
  }

  String _displayTime(String value) {
    final parsed = DateTime.tryParse(value)?.toLocal();
    if (parsed != null) return _format(parsed.hour, parsed.minute);
    return value;
  }

  String _format(int hour, int minute) {
    final suffix = hour >= 12 ? 'PM' : 'AM';
    final h = hour % 12 == 0 ? 12 : hour % 12;
    return '$h:${minute.toString().padLeft(2, '0')} $suffix';
  }
}
