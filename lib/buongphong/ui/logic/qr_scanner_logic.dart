import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../api/api_client.dart';
import '../../api/api_manager.dart';
import '../../api/model/room_model.dart';
import '../../api/qr_room_matcher.dart';
import '../../api/session_store.dart';
import '../views/qr_loading_dialog_view.dart';
import '../views/qr_manual_input_dialog_view.dart';
import '../views/qr_result_dialog_view.dart';
import '../views/qr_scanner_view.dart';
import 'task_detail_logic.dart';
import 'web_view_logic.dart';

class QrScannerLogicPage extends StatefulWidget {
  final List<RoomModel> roomsToClean;

  const QrScannerLogicPage({
    super.key,
    this.roomsToClean = const [],
  });

  @override
  State<QrScannerLogicPage> createState() => _QrScannerLogicPageState();
}

class _QrScannerLogicPageState extends State<QrScannerLogicPage> {
  late final MobileScannerController _scannerController;
  bool _isFlashOn = false;
  bool _isHandling = false;
  bool _isLoadingDialogVisible = false;

  late final SessionStore _session;
  late final ApiClient _api;

  @override
  void initState() {
    super.initState();
    _session = SessionStore.instance;
    _api = ApiManager.getInstance(_session).client;
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isHandling) return;
    final barcodes = capture.barcodes;
    if (barcodes.isNotEmpty) {
      final code = barcodes.first.rawValue;
      if (code != null && code.trim().isNotEmpty) {
        _isHandling = true;
        _handleQrResult(code.trim());
      }
    }
  }

  void _toggleFlash() {
    _scannerController.toggleTorch();
    setState(() => _isFlashOn = !_isFlashOn);
  }

  void _showManualInputDialog() {
    final textController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => QrManualInputDialogView(
        controller: textController,
        onCancel: () => Navigator.of(ctx).pop(),
        onSubmit: () {
          final val = textController.text.trim();
          Navigator.of(ctx).pop();
          if (val.isNotEmpty) {
            _isHandling = true;
            _handleQrResult(val);
          }
        },
      ),
    );
  }

  Future<void> _handleQrResult(String content) async {
    // 1. Instantly open if QR already identifies a room in the current cleaning list.
    final localMatch = QrRoomMatcher.matchRoomInList(
      content,
      widget.roomsToClean,
    );
    if (localMatch != null) {
      _openTaskDetail(localMatch);
      return;
    }

    _showLoadingDialog('Đang tìm kiếm thông tin phòng...');

    final hotelId = _session.hotelId;
    final candidateRoomNumber = QrRoomMatcher.extractRoomNumberCandidate(content);
    RoomModel? resolvedRoom;

    // 2. Direct room-number lookup if content is a plain room number/label (not a URL).
    if (candidateRoomNumber != null && !content.contains('://')) {
      resolvedRoom = await _lookupRoomByNumber(hotelId, candidateRoomNumber);
    }

    // 3. Backend QR lookup (full content, then extracted URL token if applicable).
    if (resolvedRoom == null) {
      resolvedRoom = await _lookupRoomByQr(content);
      if (resolvedRoom == null) {
        final token = QrRoomMatcher.extractQrTokenFromUrl(content);
        if (token != null && token != content) {
          resolvedRoom = await _lookupRoomByQr(token);
        }
      }
    }

    // 4. Fallback room-number lookup for URLs/JSON carrying a room number.
    if (resolvedRoom == null && candidateRoomNumber != null && content.contains('://')) {
      resolvedRoom = await _lookupRoomByNumber(hotelId, candidateRoomNumber);
    }

    // 5. Fallback: refresh rooms currently needing cleaning and match against QR.
    if (resolvedRoom == null) {
      final freshRooms = await _fetchProcessingRooms(hotelId);
      if (freshRooms.isNotEmpty) {
        resolvedRoom = QrRoomMatcher.matchRoomInList(content, freshRooms);
      }
    }

    if (!mounted) return;
    _hideLoadingDialog();

    if (resolvedRoom != null) {
      final merged = QrRoomMatcher.mergeWithCleaningRoom(
        resolvedRoom,
        widget.roomsToClean,
      );
      _openTaskDetail(merged);
      return;
    }

    _showResultDialog(content);
  }

  Future<RoomModel?> _lookupRoomByQr(String qrCode) {
    final completer = Completer<RoomModel?>();
    _api.request(
      'GET',
      '/hotels/housekeeping/rooms/by-qr/${Uri.encodeComponent(qrCode)}',
      null,
      (data, error) {
        if (error == null && data != null) {
          completer.complete(QrRoomMatcher.unwrapRoomResponse(data));
        } else {
          completer.complete(null);
        }
      },
    );
    return completer.future;
  }

  Future<RoomModel?> _lookupRoomByNumber(String hotelId, String roomNum) {
    final completer = Completer<RoomModel?>();
    _api.request(
      'GET',
      '/hotels/${Uri.encodeComponent(hotelId)}/rooms?number=${Uri.encodeComponent(roomNum)}',
      null,
      (data, error) {
        if (error == null && data != null) {
          final items = data['items'] ?? data['data'];
          if (items is List && items.isNotEmpty) {
            final parsed = <RoomModel>[];
            for (final item in items) {
              if (item is Map<String, dynamic>) {
                parsed.add(RoomModel.fromJson(item));
              }
            }
            if (parsed.isNotEmpty) {
              final exact = QrRoomMatcher.matchRoomInList(roomNum, parsed);
              completer.complete(exact ?? (parsed.length == 1 ? parsed.first : null));
              return;
            }
          }
        }
        completer.complete(null);
      },
    );
    return completer.future;
  }

  Future<List<RoomModel>> _fetchProcessingRooms(String hotelId) {
    final completer = Completer<List<RoomModel>>();
    _api.request(
      'GET',
      '/hotels/${Uri.encodeComponent(hotelId)}/rooms?status=PROCESSING&limit=100',
      null,
      (data, error) {
        final list = <RoomModel>[];
        if (error == null && data != null) {
          final items = data['items'] ?? data['data'];
          if (items is List) {
            for (final item in items) {
              if (item is Map<String, dynamic>) {
                list.add(RoomModel.fromJson(item));
              }
            }
          }
        }
        completer.complete(list);
      },
    );
    return completer.future;
  }

  void _openTaskDetail(RoomModel room) {
    unawaited(_scannerController.stop().catchError((_) {}));
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => TaskDetailLogicPage(room: room)),
    );
  }

  void _showLoadingDialog(String message) {
    if (_isLoadingDialogVisible) return;
    _isLoadingDialogVisible = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => QrLoadingDialogView(message: message),
    );
  }

  void _hideLoadingDialog() {
    if (!_isLoadingDialogVisible) return;
    _isLoadingDialogVisible = false;
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _showResultDialog(String content) {
    final isUrl = content.startsWith('http://') || content.startsWith('https://');

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => QrResultDialogView(
        qrContent: content,
        isUrl: isUrl,
        onCopy: () {
          Clipboard.setData(ClipboardData(text: content));
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Đã sao chép nội dung QR!')),
          );
        },
        onOpenLink: () {
          Navigator.of(ctx).pop();
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => WebViewLogicPage(targetUrl: content)),
          );
        },
        onClose: () {
          Navigator.of(ctx).pop();
          _isHandling = false;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return QrScannerView(
      controller: _scannerController,
      isFlashOn: _isFlashOn,
      onBackClick: () => Navigator.of(context).pop(),
      onToggleFlash: _toggleFlash,
      onManualInputClick: _showManualInputDialog,
      onDetect: _onDetect,
    );
  }
}
