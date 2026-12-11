import 'dart:async';

import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../api/api_manager.dart';
import '../../api/model/room_model.dart';
import '../../api/notification_helper.dart';
import '../../api/realtime_client.dart';
import '../../api/session_store.dart';
import '../../api/setup_checklist_store.dart';
import '../views/home_view.dart';
import '../views/theme/bp_strings.dart';
import 'profile_logic.dart';
import 'qr_scanner_logic.dart';
import 'task_detail_logic.dart';

class BuongPhongHomePage extends StatefulWidget {
  final VoidCallback? onLogout;

  const BuongPhongHomePage({
    super.key,
    this.onLogout,
  });

  @override
  State<BuongPhongHomePage> createState() => _BuongPhongHomePageState();
}

class _BuongPhongHomePageState extends State<BuongPhongHomePage>
    with WidgetsBindingObserver {
  final List<RoomModel> _rooms = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _statusFilter = 'ALL';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  late final SessionStore _session;
  ApiClient? _api;
  final RealtimeClient _realtime = RealtimeClient();
  final Set<String> _knownProcessingIds = {};
  bool _isFirstLoad = true;
  Timer? _periodicSyncTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _session = SessionStore.instance;
    _session.addListener(_onSessionChanged);
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _session.init();
    await SetupChecklistStore.instance.init();
    await NotificationHelper.init();

    if (!mounted) return;

    if (!_session.isLoggedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.onLogout?.call();
        }
      });
      return;
    }

    _api = ApiManager.getInstance(_session).client;

    loadRoomsAndTasks();
    _startRealtime();
    _fetchUserProfile();
    _startPeriodicSync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_session.active && _api != null) {
        _pollProcessingRooms();
        _startPeriodicSync();
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _periodicSyncTimer?.cancel();
      _periodicSyncTimer = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _session.removeListener(_onSessionChanged);
    _realtime.close();
    _periodicSyncTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSessionChanged() {
    if (mounted) setState(() {});
  }

  void _startPeriodicSync() {
    _periodicSyncTimer?.cancel();
    _periodicSyncTimer = Timer.periodic(const Duration(seconds: 25), (_) {
      if (_session.active && mounted) {
        _pollProcessingRooms();
      }
    });
  }

  void _startRealtime() {
    _realtime.connect(_session, (eventName, payload) {
      debugPrint('[BuongPhongHomePage] Realtime event: $eventName, payload=$payload');
      if (!mounted) return;

      if (eventName == 'room_status.updated' ||
          eventName == 'housekeeping_task.created' ||
          eventName == 'housekeeping_task.completed' ||
          eventName == 'housekeeping_task.started' ||
          eventName == 'housekeeping_task.claimed') {
        final status = (payload['status'] ?? '').toString();
        final roomNumber = (payload['roomNumber'] ?? payload['number'] ?? '').toString();

        if (status == 'PROCESSING' && roomNumber.isNotEmpty) {
          final notifId = roomNumber.hashCode.abs();
          NotificationHelper.showSystemNotification(
            id: notifId,
            title: '🔔 PHÒNG CẦN DỌN: PHÒNG $roomNumber',
            body: 'Phòng $roomNumber vừa check-out, cần dọn dẹp ngay!',
          );

          NotificationHelper.showAlertBanner(
            context,
            title: '🔔 PHÒNG CẦN DỌN: PHÒNG $roomNumber',
            message: 'Phòng $roomNumber vừa check-out, cần dọn dẹp ngay!',
            onTap: () => loadRoomsAndTasks(),
          );
        } else if (status == 'AVAILABLE' && roomNumber.isNotEmpty) {
          final notifId = roomNumber.hashCode.abs() + 10000;
          NotificationHelper.showSystemNotification(
            id: notifId,
            title: '✅ PHÒNG $roomNumber ĐÃ DỌN XONG',
            body: 'Phòng $roomNumber đã sẵn sàng đón khách.',
          );

          NotificationHelper.showAlertBanner(
            context,
            title: '✅ PHÒNG $roomNumber ĐÃ DỌN XONG',
            message: 'Phòng $roomNumber đã sẵn sàng đón khách.',
          );
        }

        loadRoomsAndTasks();
      }
    });
  }

  void _pollProcessingRooms() {
    final api = _api;
    if (api == null) return;
    final hotelId = _session.hotelId;
    api.request(
      'GET',
      '/hotels/${Uri.encodeComponent(hotelId)}/rooms?status=PROCESSING&limit=100',
      null,
      (data, error) {
        if (error != null || data == null || !mounted) return;
        final items = data['items'] ?? data['data'];
        if (items is! List) return;

        final currentIds = <String>{};
        for (final item in items) {
          if (item is Map<String, dynamic>) {
            final id = (item['id'] ?? item['_id'] ?? '').toString();
            currentIds.add(id);

            if (!_isFirstLoad && !_knownProcessingIds.contains(id)) {
              final roomNumber = (item['roomNumber'] ?? item['number'] ?? '--').toString();
              final floor = (item['floor'] ?? '--').toString();
              final notifId = roomNumber.hashCode.abs();

              NotificationHelper.showSystemNotification(
                id: notifId,
                title: '🔔 PHÒNG CẦN DỌN: PHÒNG $roomNumber',
                body: 'Phòng $roomNumber (Tầng $floor) vừa trả phòng, cần dọn dẹp!',
              );

              NotificationHelper.showAlertBanner(
                context,
                title: '🔔 PHÒNG CẦN DỌN: PHÒNG $roomNumber',
                message: 'Phòng $roomNumber (Tầng $floor) vừa trả phòng, cần dọn dẹp!',
                onTap: () => loadRoomsAndTasks(),
              );
            }
          }
        }

        _knownProcessingIds.clear();
        _knownProcessingIds.addAll(currentIds);
        _isFirstLoad = false;
      },
    );
  }

  void _fetchUserProfile() {
    final api = _api;
    if (api == null) return;
    api.fetchUserProfile((name, role, hotelId, hotelName, error) {
      if (error == null && mounted) {
        if (name.isNotEmpty && name != 'null') _session.setStaffName(name);
        if (role.isNotEmpty && role != 'null') _session.setStaffRole(role);
        if (hotelName.isNotEmpty) _session.setHotel(_session.hotelId, hotelName);
      }
    });
  }

  Future<void> loadRoomsAndTasks() async {
    final api = _api ?? ApiManager.getInstance(_session).client;
    _api = api;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final hotelId = _session.hotelId;
    final completer = Completer<void>();

    api.request(
      'GET',
      '/hotels/${Uri.encodeComponent(hotelId)}/rooms?status=PROCESSING&limit=100',
      null,
      (roomData, roomError) {
        if (!mounted) {
          completer.complete();
          return;
        }

        final mergedMap = <String, RoomModel>{};

        if (roomData != null) {
          final items = roomData['items'] ?? roomData['data'];
          if (items is List) {
            for (final it in items) {
              if (it is Map<String, dynamic>) {
                final r = RoomModel.fromJson(it);
                if (r.status == 'PROCESSING') {
                  mergedMap[r.id] = r;
                }
              }
            }
          }
        }

        api.request(
          'GET',
          '/hotels/${Uri.encodeComponent(hotelId)}/housekeeping/tasks?limit=100',
          null,
          (taskData, taskError) {
            if (!mounted) {
              completer.complete();
              return;
            }

            if (roomError != null && taskError != null) {
              setState(() {
                _isLoading = false;
                _errorMessage = 'Không thể kết nối máy chủ: ${roomError.message}';
              });
              completer.complete();
              return;
            }

            if (taskData != null) {
              final tItems = taskData['items'] ?? taskData['data'];
              if (tItems is List) {
                for (final it in tItems) {
                  if (it is Map<String, dynamic>) {
                    final status = (it['status'] ?? '').toString().toUpperCase();
                    if (status == 'COMPLETED' || status == 'CANCELLED' || status == 'AVAILABLE') {
                      continue;
                    }

                    final rId = (it['roomId'] ?? it['id'] ?? '').toString();
                    final existing = mergedMap[rId];
                    final effectiveStatus = (status == 'IN_PROGRESS' || status == 'CLAIMED')
                        ? status
                        : (existing?.status ?? 'PROCESSING');
                    final staffName = it['assignedToName']?.toString() ??
                        it['assignedName']?.toString() ??
                        existing?.assignedToName;

                    if (existing != null) {
                      mergedMap[rId] = existing.copyWith(
                        status: effectiveStatus,
                        taskId: it['id']?.toString(),
                        taskStatus: it['status']?.toString(),
                        priority: it['priority']?.toString(),
                        assignedTo: it['assignedTo']?.toString(),
                        assignedToName: staffName,
                        description: it['description']?.toString(),
                      );
                    } else {
                      mergedMap[rId] = RoomModel(
                        id: rId,
                        roomNumber: (it['roomNumber'] ?? it['number'] ?? '--').toString(),
                        floor: (it['floor'] ?? it['roomFloor'] ?? '').toString(),
                        roomType: (it['roomType'] ?? it['type'] ?? 'Tiêu chuẩn').toString(),
                        status: effectiveStatus,
                        taskId: it['id']?.toString(),
                        taskStatus: it['status']?.toString(),
                        priority: it['priority']?.toString(),
                        assignedTo: it['assignedTo']?.toString(),
                        assignedToName: staffName,
                        description: it['description']?.toString(),
                      );
                    }
                  }
                }
              }
            }

            final roomsToClean = mergedMap.values.where((r) {
              final s = r.status.toUpperCase();
              return s != 'AVAILABLE' && s != 'COMPLETED' && s != 'OCCUPIED' && s != 'CANCELLED';
            }).toList();

            int extractNumber(String s) {
              final match = RegExp(r'\d+').firstMatch(s);
              return match != null ? int.tryParse(match.group(0)!) ?? 0 : 0;
            }

            roomsToClean.sort((a, b) {
              final floorNumA = extractNumber(a.floor);
              final floorNumB = extractNumber(b.floor);
              if (floorNumA != floorNumB) {
                return floorNumA.compareTo(floorNumB);
              }
              final floorStrCmp = a.floor.compareTo(b.floor);
              if (floorStrCmp != 0) return floorStrCmp;

              final roomNumA = extractNumber(a.roomNumber);
              final roomNumB = extractNumber(b.roomNumber);
              if (roomNumA != roomNumB) {
                return roomNumA.compareTo(roomNumB);
              }
              return a.roomNumber.compareTo(b.roomNumber);
            });

            setState(() {
              _rooms
                ..clear()
                ..addAll(roomsToClean);
              _isLoading = false;
            });
            completer.complete();
          },
        );
      },
    );

    return completer.future;
  }

  List<RoomModel> get _filteredRooms {
    final q = _searchQuery.trim().toLowerCase();
    return _rooms.where((room) {
      final label = BpStrings.label(room.status);
      if (_statusFilter == 'NEED_CLEAN' && label != 'Cần dọn') {
        return false;
      }
      if (_statusFilter == 'CLEANING' && label != 'Đang dọn') {
        return false;
      }
      if (q.isNotEmpty) {
        final matchNumber = room.roomNumber.toLowerCase().contains(q);
        final matchFloor = room.floor.toLowerCase().contains(q);
        final matchType = room.roomType.toLowerCase().contains(q);
        final matchStaff = (room.assignedToName ?? '').toLowerCase().contains(q);
        if (!matchNumber && !matchFloor && !matchType && !matchStaff) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  void _openProfile() {
    ProfileLogicPage.show(context, onLogout: widget.onLogout);
  }

  Future<void> _openQrScanner() async {
    final result = await Navigator.of(context).push<dynamic>(
      MaterialPageRoute(
        builder: (_) => QrScannerLogicPage(
          roomsToClean: List<RoomModel>.unmodifiable(_rooms),
        ),
      ),
    );
    if (!mounted) return;
    if (result is RoomModel) {
      setState(() {
        final idx = _rooms.indexWhere((r) => r.id == result.id);
        if (idx != -1) {
          if (result.status == 'AVAILABLE' || result.status == 'COMPLETED') {
            _rooms.removeAt(idx);
          } else {
            _rooms[idx] = result;
          }
        }
      });
    }
    loadRoomsAndTasks();
  }

  Future<void> _openTaskDetail(RoomModel room) async {
    final result = await Navigator.of(context).push<dynamic>(
      MaterialPageRoute(builder: (_) => TaskDetailLogicPage(room: room)),
    );
    if (!mounted) return;
    if (result is RoomModel) {
      setState(() {
        final idx = _rooms.indexWhere((r) => r.id == result.id);
        if (idx != -1) {
          if (result.status == 'AVAILABLE' || result.status == 'COMPLETED') {
            _rooms.removeAt(idx);
          } else {
            _rooms[idx] = result;
          }
        }
      });
    }
    loadRoomsAndTasks();
  }

  @override
  Widget build(BuildContext context) {
    final staffSubtitle = _session.staffName.isNotEmpty && _session.staffName != _session.staffRole
        ? '${_session.staffName} (${_session.staffRole})'
        : _session.staffRole;

    final displayedRooms = _filteredRooms;
    final isFiltered = _statusFilter != 'ALL' || _searchQuery.trim().isNotEmpty;

    return HomeView(
      hotelName: _session.hotelName,
      staffSubtitle: staffSubtitle,
      rooms: displayedRooms,
      totalRoomsCount: _rooms.length,
      isLoading: _isLoading,
      isFiltered: isFiltered,
      errorMessage: _errorMessage,
      selectedStatusFilter: _statusFilter,
      searchController: _searchController,
      onStatusFilterChanged: (val) => setState(() => _statusFilter = val),
      onSearchChanged: (val) => setState(() => _searchQuery = val),
      onRefresh: loadRoomsAndTasks,
      onProfileClick: _openProfile,
      onScanQrClick: _openQrScanner,
      onRoomClick: _openTaskDetail,
    );
  }
}
