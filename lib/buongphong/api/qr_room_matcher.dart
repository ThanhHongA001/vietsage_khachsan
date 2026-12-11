import 'dart:convert';

import 'model/room_model.dart';

/// Utilities for matching scanned QR content against rooms needing cleaning
/// and unwrapping room payloads from backend QR lookup endpoints.
class QrRoomMatcher {
  QrRoomMatcher._();

  static final RegExp _leadingRoomPrefix = RegExp(
    r'^(?:phòng|phong|room|rm)\s*[:#.\-]?\s*',
    caseSensitive: false,
  );

  static final RegExp _leadingShortPrefix = RegExp(
    r'^[pr][.\-:\s]*(?=\d)',
    caseSensitive: false,
  );

  static final RegExp _explicitRoomPattern = RegExp(
    r'(?:phòng|phong|room|rm|p\.?|r\.?)\s*[:#\-]?\s*([a-zA-Z0-9][a-zA-Z0-9\-]{0,15})',
    caseSensitive: false,
  );

  static const List<String> _idKeys = ['roomId', 'room_id', 'id', '_id'];
  static const List<String> _numberKeys = [
    'roomNumber',
    'room_number',
    'roomNo',
    'room_no',
    'room',
    'number',
    'roomCode',
    'code',
    'name',
  ];

  static bool isRoomNeedingClean(RoomModel room) {
    final s = room.status.toUpperCase();
    return s != 'AVAILABLE' &&
        s != 'COMPLETED' &&
        s != 'OCCUPIED' &&
        s != 'CANCELLED' &&
        s != 'CLEAN';
  }

  static String normalizeRoomNumber(String raw) {
    var s = raw.trim();
    if (s.isEmpty) return '';
    s = s.replaceFirst(_leadingRoomPrefix, '').trim();
    s = s.replaceFirst(_leadingShortPrefix, '').trim();
    s = s.replaceAll(RegExp(r'\s+'), '');
    return s.toUpperCase();
  }

  static bool _isSameRoomNumber(String candidate, RoomModel room) {
    final candTrim = candidate.trim().toUpperCase();
    final roomTrim = room.roomNumber.trim().toUpperCase();
    if (candTrim.isEmpty || roomTrim.isEmpty || roomTrim == '--') {
      return false;
    }
    if (candTrim == roomTrim) return true;

    final candNorm = normalizeRoomNumber(candTrim);
    final roomNorm = normalizeRoomNumber(roomTrim);
    return candNorm.isNotEmpty && roomNorm.isNotEmpty && candNorm == roomNorm;
  }

  static RoomModel? _findById(String candidate, List<RoomModel> rooms) {
    final clean = candidate.trim();
    if (clean.isEmpty) return null;
    final lower = clean.toLowerCase();
    for (final r in rooms) {
      if (r.id.isNotEmpty && r.id.toLowerCase() == lower) {
        return r;
      }
    }
    return null;
  }

  static RoomModel? _findByNumber(String candidate, List<RoomModel> rooms) {
    final clean = candidate.trim();
    if (clean.isEmpty) return null;
    for (final r in rooms) {
      if (_isSameRoomNumber(clean, r)) {
        return r;
      }
    }
    return null;
  }

  /// Matches [rawContent] from a QR scan against [rooms] (such as rooms
  /// currently needing cleaning). Returns the matched [RoomModel] or `null`.
  static RoomModel? matchRoomInList(String rawContent, List<RoomModel> rooms) {
    final content = rawContent.trim();
    if (content.isEmpty || rooms.isEmpty) return null;

    // Tier 1: Exact room ID match (whole string or delimited token for long IDs).
    final exactId = _findById(content, rooms);
    if (exactId != null) return exactId;

    // Tier 2: Structured JSON payload.
    if (content.startsWith('{') && content.endsWith('}')) {
      try {
        final decoded = jsonDecode(content);
        if (decoded is Map<String, dynamic>) {
          final match = _matchFromJsonMap(decoded, rooms);
          if (match != null) return match;
        }
      } catch (_) {
        // Not valid JSON; continue with other matchers.
      }
    }

    // Tier 3: URL query parameters and path segments.
    final uri = Uri.tryParse(content);
    if (uri != null &&
        (uri.hasScheme || content.contains('/') || content.contains('?'))) {
      for (final key in _idKeys) {
        final val = _getQueryParamIgnoreCase(uri.queryParameters, key);
        if (val != null) {
          final byId = _findById(val, rooms);
          if (byId != null) return byId;
        }
      }
      for (final key in _numberKeys) {
        final val = _getQueryParamIgnoreCase(uri.queryParameters, key);
        if (val != null) {
          final byNum = _findByNumber(val, rooms);
          if (byNum != null) return byNum;
        }
      }

      for (final segment in uri.pathSegments.reversed) {
        final decodedSegment = Uri.decodeComponent(segment).trim();
        if (decodedSegment.isEmpty) continue;
        final byId = _findById(decodedSegment, rooms);
        if (byId != null) return byId;
        final byNum = _findByNumber(decodedSegment, rooms);
        if (byNum != null) return byNum;
      }
    }

    // Tier 4: Explicit room label inside free-form text (e.g. "Phòng 305", "P305").
    for (final m in _explicitRoomPattern.allMatches(content)) {
      final captured = m.group(1);
      if (captured != null) {
        final byNum = _findByNumber(captured, rooms);
        if (byNum != null) return byNum;
      }
    }

    // Tier 5: Whole string as room number (e.g. "305", "P.305").
    final wholeNum = _findByNumber(content, rooms);
    if (wholeNum != null) return wholeNum;

    // Tier 6: Standalone delimited tokens in text (avoids partial digit matches
    // like "30500" matching "305").
    final tokens = content
        .split(RegExp(r'[^a-zA-Z0-9]+'))
        .where((t) => t.isNotEmpty)
        .toList();

    for (final token in tokens) {
      if (token.length >= 6) {
        final byId = _findById(token, rooms);
        if (byId != null) return byId;
      }
    }

    for (final token in tokens) {
      final byNum = _findByNumber(token, rooms);
      if (byNum != null) return byNum;
    }

    return null;
  }

  static RoomModel? _matchFromJsonMap(
    Map<String, dynamic> map,
    List<RoomModel> rooms,
  ) {
    final candidates = <Map<String, dynamic>>[map];
    if (map['room'] is Map<String, dynamic>) {
      candidates.add(map['room'] as Map<String, dynamic>);
    }
    if (map['data'] is Map<String, dynamic>) {
      final d = map['data'] as Map<String, dynamic>;
      candidates.add(d);
      if (d['room'] is Map<String, dynamic>) {
        candidates.add(d['room'] as Map<String, dynamic>);
      }
    }

    for (final m in candidates) {
      for (final key in _idKeys) {
        final v = m[key]?.toString();
        if (v != null && v.isNotEmpty) {
          final byId = _findById(v, rooms);
          if (byId != null) return byId;
        }
      }
      for (final key in _numberKeys) {
        final v = m[key]?.toString();
        if (v != null && v.isNotEmpty) {
          final byNum = _findByNumber(v, rooms);
          if (byNum != null) return byNum;
        }
      }
    }
    return null;
  }

  static String? _getQueryParamIgnoreCase(
    Map<String, String> params,
    String key,
  ) {
    final lowerKey = key.toLowerCase();
    for (final entry in params.entries) {
      if (entry.key.toLowerCase() == lowerKey && entry.value.trim().isNotEmpty) {
        return entry.value.trim();
      }
    }
    return null;
  }

  /// Extracts a probable room number (e.g. `"305"`) from QR content for server
  /// lookup when no local room matched.
  static String? extractRoomNumberCandidate(String rawContent) {
    final content = rawContent.trim();
    if (content.isEmpty) return null;

    if (content.startsWith('{') && content.endsWith('}')) {
      try {
        final decoded = jsonDecode(content);
        if (decoded is Map<String, dynamic>) {
          for (final key in _numberKeys) {
            final v = decoded[key]?.toString().trim();
            if (v != null && v.isNotEmpty) {
              return normalizeRoomNumber(v);
            }
          }
        }
      } catch (_) {}
    }

    final uri = Uri.tryParse(content);
    if (uri != null && uri.queryParameters.isNotEmpty) {
      for (final key in _numberKeys) {
        final val = _getQueryParamIgnoreCase(uri.queryParameters, key);
        if (val != null) {
          return normalizeRoomNumber(val);
        }
      }
    }

    final explicit = _explicitRoomPattern.firstMatch(content);
    if (explicit != null) {
      final captured = explicit.group(1);
      if (captured != null && RegExp(r'\d').hasMatch(captured)) {
        return normalizeRoomNumber(captured);
      }
    }

    if (!content.contains('/') && !content.contains('://')) {
      final normalized = normalizeRoomNumber(content);
      if (normalized.isNotEmpty &&
          normalized.length <= 6 &&
          RegExp(r'^[A-Z0-9\-]+$').hasMatch(normalized) &&
          RegExp(r'\d').hasMatch(normalized)) {
        return normalized;
      }
    }

    return null;
  }

  /// Extracts the last path segment token from a room QR URL (e.g. `/g/<token>`
  /// or `/rooms/<token>`), or `null` if not applicable.
  static String? extractQrTokenFromUrl(String rawContent) {
    final content = rawContent.trim();
    final uri = Uri.tryParse(content);
    if (uri == null || !uri.hasScheme || uri.pathSegments.isEmpty) {
      return null;
    }
    final nonEmpty =
        uri.pathSegments.where((s) => s.trim().isNotEmpty).toList();
    if (nonEmpty.isEmpty) return null;
    final last = Uri.decodeComponent(nonEmpty.last).trim();
    return last.isNotEmpty ? last : null;
  }

  /// Safely unwraps a room object from various backend response shapes:
  /// flat `{id, roomNumber}`, `{room: {...}}`, `{data: {...}}`, or
  /// `{data: {room: {...}}}`.
  static RoomModel? unwrapRoomResponse(Map<String, dynamic>? data) {
    if (data == null) return null;

    Map<String, dynamic>? roomJson;
    if (data['room'] is Map<String, dynamic>) {
      roomJson = data['room'] as Map<String, dynamic>;
    } else if (data['data'] is Map<String, dynamic>) {
      final inner = data['data'] as Map<String, dynamic>;
      if (inner['room'] is Map<String, dynamic>) {
        roomJson = inner['room'] as Map<String, dynamic>;
      } else {
        roomJson = inner;
      }
    } else {
      roomJson = data;
    }

    final hasRoomHint = roomJson['roomNumber'] != null ||
        roomJson['number'] != null ||
        roomJson['roomId'] != null ||
        roomJson['id'] != null ||
        roomJson['_id'] != null;
    if (!hasRoomHint) return null;

    final room = RoomModel.fromJson(roomJson);
    if (room.id.isEmpty && (room.roomNumber.isEmpty || room.roomNumber == '--')) {
      return null;
    }
    return room;
  }

  /// Merges a room returned from QR/server lookup with its active cleaning task
  /// metadata from [roomsToClean] if present.
  static RoomModel mergeWithCleaningRoom(
    RoomModel fetched,
    List<RoomModel> roomsToClean,
  ) {
    RoomModel? existing;
    for (final r in roomsToClean) {
      if ((fetched.id.isNotEmpty && r.id == fetched.id) ||
          _isSameRoomNumber(fetched.roomNumber, r)) {
        existing = r;
        break;
      }
    }
    if (existing == null) return fetched;

    final status = isRoomNeedingClean(fetched) ? fetched.status : existing.status;
    return existing.copyWith(
      id: fetched.id.isNotEmpty ? fetched.id : existing.id,
      roomNumber: (fetched.roomNumber.isNotEmpty && fetched.roomNumber != '--')
          ? fetched.roomNumber
          : existing.roomNumber,
      floor: fetched.floor.isNotEmpty ? fetched.floor : existing.floor,
      roomType: (fetched.roomType.isNotEmpty && fetched.roomType != 'Tiêu chuẩn')
          ? fetched.roomType
          : existing.roomType,
      status: status,
      updatedAt:
          fetched.updatedAt.isNotEmpty ? fetched.updatedAt : existing.updatedAt,
      taskId: fetched.taskId ?? existing.taskId,
      taskStatus: fetched.taskStatus ?? existing.taskStatus,
      priority: fetched.priority ?? existing.priority,
      assignedTo: fetched.assignedTo ?? existing.assignedTo,
      assignedToName:
          (fetched.assignedToName != null && fetched.assignedToName!.isNotEmpty)
              ? fetched.assignedToName
              : existing.assignedToName,
      description:
          (fetched.description != null && fetched.description!.isNotEmpty)
              ? fetched.description
              : existing.description,
    );
  }
}
