import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../api/api_manager.dart';
import '../../api/model/room_model.dart';
import '../../api/model/setup_item_model.dart';
import '../../api/session_store.dart';
import '../../api/setup_checklist_store.dart';
import '../views/task_complete_success_dialog_view.dart';
import '../views/task_detail_view.dart';
import '../views/task_reclean_confirm_dialog_view.dart';
import 'setup_checklist_logic.dart';

class TaskDetailLogicPage extends StatefulWidget {
  final RoomModel room;
  final bool enableRoomSetup;

  const TaskDetailLogicPage({
    super.key,
    required this.room,
    this.enableRoomSetup = false,
  });

  @override
  State<TaskDetailLogicPage> createState() => _TaskDetailLogicPageState();
}

class _TaskDetailLogicPageState extends State<TaskDetailLogicPage> {
  late RoomModel _currentRoom;
  bool _isBusy = false;
  String? _errorMessage;
  int _setupCheckedCount = 0;
  int _setupTotalCount = 0;
  RoomSetupRecord? _setupRecord;

  late final SessionStore _session;
  late final SetupChecklistStore _setupStore;
  late final ApiClient _api;

  @override
  void initState() {
    super.initState();
    _currentRoom = widget.room;
    _session = SessionStore.instance;
    _setupStore = SetupChecklistStore.instance;
    _api = ApiManager.getInstance(_session).client;

    if (widget.enableRoomSetup) {
      _loadSetupSummary();
    }
    _loadLatestRoomInfo();
  }

  Future<void> _loadSetupSummary() async {
    await _session.init();
    await _setupStore.init();
    if (!mounted) return;
    final hotelId = _session.hotelId;
    final activeProducts = _setupStore.getActiveProducts(hotelId);
    final draft = _setupStore.getRoomDraft(hotelId, _currentRoom.id);
    final record = _setupStore.getLatestRoomRecord(hotelId, _currentRoom.id);
    setState(() {
      _setupTotalCount = activeProducts.length;
      _setupCheckedCount = draft.reviewedCountFor(activeProducts);
      _setupRecord = record;
    });
  }

  void _loadLatestRoomInfo() {
    final hotelId = _session.hotelId;
    _api.request(
      'GET',
      '/hotels/${Uri.encodeComponent(hotelId)}/rooms/${Uri.encodeComponent(_currentRoom.id)}',
      null,
      (data, error) {
        if (!mounted) return;
        if (error == null && data != null) {
          setState(() {
            _currentRoom = RoomModel.fromJson(data).copyWith(
              taskId: _currentRoom.taskId,
              taskStatus: _currentRoom.taskStatus,
              priority: _currentRoom.priority,
              assignedToName: _currentRoom.assignedToName,
            );
          });
        }
      },
    );

    if (_currentRoom.taskId != null && _currentRoom.taskId!.isNotEmpty) {
      _api.request(
        'GET',
        '/hotels/${Uri.encodeComponent(hotelId)}/housekeeping/tasks/${Uri.encodeComponent(_currentRoom.taskId!)}',
        null,
        (tData, tError) {
          if (!mounted) return;
          if (tError == null && tData != null) {
            setState(() {
              _currentRoom = _currentRoom.copyWith(
                taskStatus: tData['status']?.toString(),
                priority: tData['priority']?.toString(),
                assignedToName:
                    tData['assignedToName']?.toString() ?? tData['assignedName']?.toString(),
                description: tData['description']?.toString(),
              );
            });
          }
        },
      );
    }
  }

  void _startCleanImmediately() {
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });

    final hotelId = _session.hotelId;

    void performClaimAndStart(String tId, int tVersion) {
      _api.request(
        'POST',
        '/hotels/${Uri.encodeComponent(hotelId)}/housekeeping/tasks/${Uri.encodeComponent(tId)}/claim',
        {'expectedVersion': tVersion},
        (cData, cErr) {
          _api.request(
            'POST',
            '/hotels/${Uri.encodeComponent(hotelId)}/housekeeping/tasks/${Uri.encodeComponent(tId)}/start',
            {'expectedVersion': tVersion},
            (sData, sErr) {
              if (!mounted) return;
              setState(() {
                _isBusy = false;
                _currentRoom = _currentRoom.copyWith(
                  status: 'IN_PROGRESS',
                  taskStatus: 'IN_PROGRESS',
                  taskId: tId,
                  assignedToName: _session.staffName,
                );
              });

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Bắt đầu dọn phòng ${_currentRoom.roomNumber}!'),
                  backgroundColor: const Color(0xFF0F766E),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          );
        },
      );
    }

    if (_currentRoom.taskId != null && _currentRoom.taskId!.isNotEmpty) {
      performClaimAndStart(_currentRoom.taskId!, _currentRoom.version);
    } else {
      final body = {
        'roomId': _currentRoom.id,
        'priority': _currentRoom.priority ?? 'NORMAL',
        'notes': 'Yêu cầu dọn dẹp buồng phòng',
      };
      _api.request('POST', '/hotels/${Uri.encodeComponent(hotelId)}/housekeeping/tasks', body,
          (data, error) {
        if (!mounted) return;
        if (error != null || data == null) {
          setState(() {
            _isBusy = false;
            _currentRoom = _currentRoom.copyWith(
              status: 'IN_PROGRESS',
              assignedToName: _session.staffName,
            );
          });
          return;
        }

        final newTaskId = (data['id'] ?? data['_id'] ?? '').toString();
        final newVersion = data['version'] is int ? data['version'] as int : 1;
        if (newTaskId.isNotEmpty) {
          performClaimAndStart(newTaskId, newVersion);
        } else {
          setState(() {
            _isBusy = false;
            _currentRoom = _currentRoom.copyWith(
              status: 'IN_PROGRESS',
              assignedToName: _session.staffName,
            );
          });
        }
      });
    }
  }

  Future<void> _handleCompleteClick() async {
    if (!widget.enableRoomSetup) {
      _markRoomReady(null);
      return;
    }
    await _openSetupChecklist();
  }

  Future<void> _openSetupChecklist() async {
    final result = await Navigator.of(context).push<RoomSetupRecord>(
      MaterialPageRoute(
        builder: (_) => SetupChecklistLogicPage(room: _currentRoom),
      ),
    );
    if (!mounted) return;

    if (result != null) {
      _markRoomReady(result);
    } else {
      _loadSetupSummary();
    }
  }

  void _markRoomReady(RoomSetupRecord? setupRecord) {
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });
    final hotelId = _session.hotelId;

    void finalizeReady() {
      final path =
          '/hotels/${Uri.encodeComponent(hotelId)}/rooms/${Uri.encodeComponent(_currentRoom.id)}/ready';
      _api.request('PATCH', path, {}, (data, error) async {
        if (!mounted) return;
        setState(() => _isBusy = false);
        if (error != null) {
          setState(() => _errorMessage = 'Lỗi cập nhật: ${error.message}');
          return;
        }

        if (setupRecord != null) {
          await _setupStore.saveRoomRecord(hotelId, setupRecord);
        }
        await _setupStore.clearRoomDraft(hotelId, _currentRoom.id);

        if (!mounted) return;
        setState(() {
          _setupRecord = setupRecord;
          _setupCheckedCount = 0;
          _currentRoom = _currentRoom.copyWith(
            status: 'AVAILABLE',
            taskStatus: 'COMPLETED',
          );
        });

        final summaryLine = setupRecord == null
            ? ''
            : (setupRecord.isFullyOk
                ? 'Đã kiểm tra setup đủ ${setupRecord.okCount}/${setupRecord.totalItems} sản phẩm.'
                : 'Đã kiểm tra setup (${setupRecord.okCount}/${setupRecord.totalItems} đủ, ${setupRecord.missingCount} món báo thiếu).');

        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => TaskCompleteSuccessDialogView(
            roomNumber: _currentRoom.roomNumber,
            summaryLine: summaryLine,
            onClose: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop(_currentRoom);
            },
          ),
        );
      });
    }

    if (_currentRoom.taskId != null && _currentRoom.taskId!.isNotEmpty) {
      final completePath =
          '/hotels/${Uri.encodeComponent(hotelId)}/housekeeping/tasks/${Uri.encodeComponent(_currentRoom.taskId!)}/complete';
      _api.request('POST', completePath, {'expectedVersion': _currentRoom.version}, (cData, cErr) {
        finalizeReady();
      });
    } else {
      finalizeReady();
    }
  }

  void _confirmReclean() {
    showDialog<void>(
      context: context,
      builder: (ctx) => TaskRecleanConfirmDialogView(
        roomNumber: _currentRoom.roomNumber,
        onCancel: () => Navigator.of(ctx).pop(),
        onConfirm: () {
          Navigator.of(ctx).pop();
          _recleanRoom();
        },
      ),
    );
  }

  void _recleanRoom() {
    setState(() => _isBusy = true);
    final hotelId = _session.hotelId;
    final path =
        '/hotels/${Uri.encodeComponent(hotelId)}/rooms/${Uri.encodeComponent(_currentRoom.id)}/re-clean';

    _api.request('POST', path, {}, (data, error) async {
      if (!mounted) return;
      setState(() => _isBusy = false);
      if (error != null) {
        setState(() => _errorMessage = error.message);
        return;
      }
      await _setupStore.clearRoomDraft(hotelId, _currentRoom.id);
      await _setupStore.clearRoomRecord(hotelId, _currentRoom.id);
      if (!mounted) return;
      setState(() {
        _setupRecord = null;
        _setupCheckedCount = 0;
        _currentRoom = _currentRoom.copyWith(status: 'PROCESSING');
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Phòng ${_currentRoom.roomNumber} đã chuyển về Cần dọn')),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.of(context).pop(_currentRoom);
      },
      child: TaskDetailView(
        room: _currentRoom,
        isBusy: _isBusy,
        errorMessage: _errorMessage,
        showRoomSetup: widget.enableRoomSetup,
        setupCheckedCount: _setupCheckedCount,
        setupTotalCount: _setupTotalCount,
        setupRecord: _setupRecord,
        onBackClick: () => Navigator.of(context).pop(_currentRoom),
        onStartCleanClick: _startCleanImmediately,
        onCompleteClick: _handleCompleteClick,
        onRecleanClick: _confirmReclean,
      ),
    );
  }
}
