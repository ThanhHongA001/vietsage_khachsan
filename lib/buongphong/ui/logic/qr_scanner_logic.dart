import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../api/api_client.dart';
import '../../api/api_manager.dart';
import '../../api/model/room_model.dart';
import '../../api/session_store.dart';
import '../views/qr_loading_dialog_view.dart';
import '../views/qr_manual_input_dialog_view.dart';
import '../views/qr_result_dialog_view.dart';
import '../views/qr_scanner_view.dart';
import 'task_detail_logic.dart';
import 'web_view_logic.dart';

class QrScannerLogicPage extends StatefulWidget {
  const QrScannerLogicPage({super.key});

  @override
  State<QrScannerLogicPage> createState() => _QrScannerLogicPageState();
}

class _QrScannerLogicPageState extends State<QrScannerLogicPage> {
  late final MobileScannerController _scannerController;
  bool _isFlashOn = false;
  bool _isHandling = false;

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

  void _handleQrResult(String content) {
    _showLoadingDialog('Đang tìm kiếm thông tin phòng...');

    final hotelId = _session.hotelId;

    final cleanNum = content.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanNum.isNotEmpty && cleanNum.length <= 4 && !content.contains('/')) {
      _lookupRoomByNumber(hotelId, cleanNum, content);
      return;
    }

    _api.request(
      'GET',
      '/hotels/housekeeping/rooms/by-qr/${Uri.encodeComponent(content)}',
      null,
      (data, error) {
        if (!mounted) return;
        _hideLoadingDialog();

        if (error == null && data != null && data['roomNumber'] != null) {
          final room = RoomModel.fromJson(data);
          _openTaskDetail(room);
          return;
        }

        _showResultDialog(content);
      },
    );
  }

  void _lookupRoomByNumber(String hotelId, String roomNum, String rawInput) {
    _api.request(
      'GET',
      '/hotels/${Uri.encodeComponent(hotelId)}/rooms?number=${Uri.encodeComponent(roomNum)}',
      null,
      (data, error) {
        if (!mounted) return;
        _hideLoadingDialog();

        if (error == null && data != null) {
          final items = data['items'] ?? data['data'];
          if (items is List && items.isNotEmpty) {
            final room = RoomModel.fromJson(items.first as Map<String, dynamic>);
            _openTaskDetail(room);
            return;
          }
        }
        _showResultDialog(rawInput);
      },
    );
  }

  void _openTaskDetail(RoomModel room) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => TaskDetailLogicPage(room: room)),
    );
  }

  void _showLoadingDialog(String message) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => QrLoadingDialogView(message: message),
    );
  }

  void _hideLoadingDialog() {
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
