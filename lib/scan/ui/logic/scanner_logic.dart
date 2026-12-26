import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:vietsage_khachsan/core/update/auto_update_service.dart';
import 'package:path/path.dart' as p;
import 'package:permission_handler/permission_handler.dart';

import '../../api/camera_input_converter.dart';
import '../../api/database_service.dart';
import '../../api/document_analyzer.dart';
import '../../api/model/auth_session.dart';
import '../../api/model/scan_record.dart';
import '../../api/parsers/cccd_qr_parser.dart';
import '../../api/parsers/mrz_parser.dart';
import '../../api/parsers/vneid_ocr_parser.dart';
import '../../api/vietsage_api_service.dart';
import '../views/scanner_view.dart';
import 'account_settings_logic.dart';
import 'recent_scans_logic.dart';
import 'scan_result_logic.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({
    super.key,
    required this.isActive,
    required this.onRecordSaved,
    this.onLogout,
  });

  final bool isActive;
  final VoidCallback onRecordSaved;
  final VoidCallback? onLogout;

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  CameraController? _cameraController;
  CameraDescription? _cameraDescription;

  late final BarcodeScanner _barcodeScanner;
  late final TextRecognizer _textRecognizer;
  late final AnimationController _laserController;

  static const int _autoCaptureHoldMs = 1500;
  static const int _autoCaptureCooldownSeconds = 4;

  bool _isInitializing = true;
  bool _isCameraInitInProgress = false;
  bool _isRequestingPermission = false;
  bool _permissionDenied = false;
  bool _torchOn = false;
  bool _isProcessingFrame = false;
  bool _isResultScreenOpen = false;
  bool _isPickingImage = false;
  bool _isCapturingPhoto = false;
  String? _errorMessage;
  String? _liveNotice;
  Timer? _noticeTimer;

  DateTime _lastFrameAnalyzedAt = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime? _docDetectedSince;
  int _nonDocFrames = 0;
  DateTime _lastAutoCapturedUnreadableAt = DateTime.fromMillisecondsSinceEpoch(
    0,
  );
  String? _lastScannedKey;
  DateTime _lastScannedAt = DateTime.fromMillisecondsSinceEpoch(0);

  // 2-frame consistency buffers for live MRZ & VNeID OCR so a single blurry
  // frame cannot misread an unprotected name line (e.g. TA<< -> TAK<).
  String? _pendingMrzSignature;
  String? _pendingMrzDocNumber;
  int _pendingMrzSameDocCount = 0;
  String? _pendingOcrSignature;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _barcodeScanner = BarcodeScanner(formats: [BarcodeFormat.all]);
    _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
    _laserController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    if (widget.isActive) {
      _initCamera();
    }
  }

  @override
  void didUpdateWidget(covariant ScannerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _initCamera();
    } else if (!widget.isActive && oldWidget.isActive) {
      _disposeCamera();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.isActive || _isRequestingPermission) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _disposeCamera();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _noticeTimer?.cancel();
    _laserController.dispose();
    _disposeCamera();
    _barcodeScanner.close();
    _textRecognizer.close();
    super.dispose();
  }

  bool _isIdentityDocument(ScanRecord record) {
    return record.documentType == DocumentType.cccd ||
        record.documentType == DocumentType.passport;
  }

  void _clearDocumentDetectionState({bool notify = true}) {
    final hadDoc = _docDetectedSince != null;
    _docDetectedSince = null;
    _nonDocFrames = 0;
    if (notify && hadDoc && mounted) {
      setState(() {});
    }
  }

  Future<void> _initCamera() async {
    if (_isCameraInitInProgress) return;
    if (_cameraController != null && _cameraController!.value.isInitialized) {
      return;
    }

    _isCameraInitInProgress = true;
    try {
      if (mounted) {
        setState(() {
          _isInitializing = true;
          _errorMessage = null;
          _permissionDenied = false;
        });
      }

      _isRequestingPermission = true;
      PermissionStatus status;
      try {
        status = await Permission.camera.status;
        if (!status.isGranted) {
          status = await Permission.camera.request();
        }
      } finally {
        _isRequestingPermission = false;
      }

      if (!mounted || !widget.isActive) return;

      if (!status.isGranted) {
        setState(() {
          _isInitializing = false;
          _permissionDenied = true;
        });
        return;
      }

      await _disposeCamera();

      final cameras = await availableCameras();
      if (!mounted || !widget.isActive) return;

      if (cameras.isEmpty) {
        setState(() {
          _isInitializing = false;
          _errorMessage = 'Không tìm thấy camera trên thiết bị này.';
        });
        return;
      }

      final backCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        backCamera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );

      await controller.initialize();
      if (!mounted || !widget.isActive) {
        await controller.dispose();
        return;
      }

      try {
        await controller.setFocusMode(FocusMode.continuous);
      } catch (_) {}

      _cameraDescription = backCamera;
      _cameraController = controller;

      await controller.startImageStream(_onCameraFrame);
      _clearDocumentDetectionState(notify: false);

      if (mounted) {
        setState(() {
          _isInitializing = false;
          _torchOn = false;
        });
      }
    } catch (e) {
      await _disposeCamera();
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _errorMessage = 'Không thể khởi động camera: $e';
        });
      }
    } finally {
      _isCameraInitInProgress = false;
    }
  }

  Future<void> _disposeCamera() async {
    _clearDocumentDetectionState(notify: false);
    final ctrl = _cameraController;
    _cameraController = null;
    if (ctrl != null) {
      try {
        if (ctrl.value.isStreamingImages) {
          await ctrl.stopImageStream();
        }
      } catch (_) {}
      try {
        await ctrl.dispose();
      } catch (_) {}
    }
  }

  void _showLiveNotice(String message) {
    if (!mounted) return;
    setState(() => _liveNotice = message);
    _noticeTimer?.cancel();
    _noticeTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _liveNotice = null);
    });
  }

  Future<void> _onCameraFrame(CameraImage image) async {
    if (!widget.isActive ||
        _isResultScreenOpen ||
        _isProcessingFrame ||
        _isPickingImage ||
        _isCapturingPhoto ||
        _cameraController == null ||
        _cameraDescription == null) {
      return;
    }

    final now = DateTime.now();
    if (now.difference(_lastFrameAnalyzedAt).inMilliseconds < 160) {
      return;
    }
    _lastFrameAnalyzedAt = now;
    _isProcessingFrame = true;

    ScanRecord? decodedRecord;
    bool triggerAutoCapture = false;

    try {
      final inputImage = CameraInputConverter.fromCameraImage(
        image: image,
        camera: _cameraDescription!,
        deviceOrientation: _cameraController!.value.deviceOrientation,
      );
      if (inputImage == null) return;

      final analysis = await _analyzeInputImage(inputImage, isLiveStream: true);
      final record = analysis.record;

      if (record != null && mounted && !_isResultScreenOpen) {
        final dedupeKey =
            '${record.documentType.code}:${record.documentNumber}';
        if (_lastScannedKey == dedupeKey &&
            DateTime.now().difference(_lastScannedAt).inSeconds < 3) {
          return;
        }
        _lastScannedKey = dedupeKey;
        _lastScannedAt = DateTime.now();
        _pendingMrzSignature = null;
        _pendingMrzDocNumber = null;
        _pendingMrzSameDocCount = 0;
        _pendingOcrSignature = null;
        _clearDocumentDetectionState();

        _isResultScreenOpen = true;
        decodedRecord = record;
      } else if (analysis.seesDocument && mounted && !_isResultScreenOpen) {
        final frameNow = DateTime.now();
        _nonDocFrames = 0;
        if (_docDetectedSince == null) {
          _docDetectedSince = frameNow;
          setState(() {});
        } else {
          final heldMs = frameNow.difference(_docDetectedSince!).inMilliseconds;
          final sinceLastAutoSec = frameNow
              .difference(_lastAutoCapturedUnreadableAt)
              .inSeconds;
          if (heldMs >= _autoCaptureHoldMs &&
              sinceLastAutoSec >= _autoCaptureCooldownSeconds) {
            _docDetectedSince = null;
            _lastAutoCapturedUnreadableAt = frameNow;
            triggerAutoCapture = true;
          }
        }
      } else if (mounted && _docDetectedSince != null) {
        _nonDocFrames++;
        if (_nonDocFrames >= 3) {
          _clearDocumentDetectionState();
        }
      }
    } catch (e) {
      debugPrint('VietSageScan frame error: $e');
    } finally {
      _isProcessingFrame = false;
    }

    if (decodedRecord != null) {
      await HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.click);
      if (_isIdentityDocument(decodedRecord)) {
        await _captureAndSaveLivePhoto(
          documentNumber: decodedRecord.documentNumber,
        );
      }
      if (!mounted) {
        _isResultScreenOpen = false;
        return;
      }
      await _handleScanDetected(decodedRecord, feedbackAlreadyPlayed: true);
    } else if (triggerAutoCapture) {
      await _captureAndAnalyzeStillPhoto(isAutomatic: true);
    }
  }

  Future<({ScanRecord? record, bool seesDocument})> _analyzeInputImage(
    InputImage inputImage, {
    required bool isLiveStream,
    bool fromGallery = false,
  }) async {
    Barcode? fallbackBarcode;
    bool hasVneidEncryptedQr = false;

    final barcodes = await _barcodeScanner.processImage(inputImage);
    for (final barcode in barcodes) {
      final raw = DocumentAnalyzer.decodeBarcodeText(barcode).trim();
      if (raw.isEmpty) continue;

      final result = CccdQrParser.parse(raw);
      if (result.status == CccdQrStatus.success && result.record != null) {
        final rec = fromGallery
            ? result.record!.copyWith(scanSource: ScanSource.gallery)
            : result.record;
        return (record: rec, seesDocument: true);
      } else if (result.status == CccdQrStatus.vneidEncryptedQr ||
          result.status == CccdQrStatus.malformedDocumentQr) {
        hasVneidEncryptedQr = true;
        if (isLiveStream && result.message != null) {
          _showLiveNotice(result.message!);
        }
        continue;
      }

      fallbackBarcode ??= barcode;
    }

    final recognized = await _textRecognizer.processImage(inputImage);
    final stitchedText = DocumentAnalyzer.extractStitchedOcrText(recognized);
    if (stitchedText.trim().isNotEmpty) {
      final mrzRecord = MrzParser.parseFromOcrText(
        stitchedText,
        allowPassport: true,
        allowIdCard: true,
      );
      if (mrzRecord != null) {
        if (!isLiveStream) {
          final rec = fromGallery
              ? mrzRecord.copyWith(scanSource: ScanSource.gallery)
              : mrzRecord;
          return (record: rec, seesDocument: true);
        }
        final sig = '${mrzRecord.documentNumber}|${mrzRecord.fullName}';
        if (_pendingMrzSignature == sig) {
          _pendingMrzSignature = null;
          _pendingMrzDocNumber = null;
          _pendingMrzSameDocCount = 0;
          return (record: mrzRecord, seesDocument: true);
        }
        if (_pendingMrzDocNumber == mrzRecord.documentNumber) {
          _pendingMrzSameDocCount++;
          if (_pendingMrzSameDocCount >= 4) {
            _pendingMrzSignature = null;
            _pendingMrzDocNumber = null;
            _pendingMrzSameDocCount = 0;
            return (record: mrzRecord, seesDocument: true);
          }
        } else {
          _pendingMrzDocNumber = mrzRecord.documentNumber;
          _pendingMrzSameDocCount = 1;
        }
        _pendingMrzSignature = sig;
        return (record: null, seesDocument: true);
      }

      final ocrRecord = VneidOcrParser.parseFromOcrText(recognized.text);
      if (ocrRecord != null) {
        if (!isLiveStream) {
          final rec = fromGallery
              ? ocrRecord.copyWith(scanSource: ScanSource.gallery)
              : ocrRecord;
          return (record: rec, seesDocument: true);
        }
        final sig = '${ocrRecord.documentNumber}|${ocrRecord.fullName}';
        if (_pendingOcrSignature == sig) {
          _pendingOcrSignature = null;
          return (record: ocrRecord, seesDocument: true);
        } else {
          _pendingOcrSignature = sig;
          return (record: null, seesDocument: true);
        }
      }
    }

    if (fallbackBarcode != null) {
      final raw = DocumentAnalyzer.decodeBarcodeText(fallbackBarcode).trim();
      if (raw.isNotEmpty) {
        final rec = DocumentAnalyzer.buildGenericBarcodeRecord(
          raw: raw,
          format: fallbackBarcode.format,
          isLiveStream: !fromGallery,
        );
        return (record: rec, seesDocument: _isIdentityDocument(rec));
      }
    }

    final looksLikeDoc = DocumentAnalyzer.looksLikeDocumentOrCode(
      ocrText: '$stitchedText\n${recognized.text}',
      barcodeCount: barcodes.length,
      hasVneidEncryptedQr: hasVneidEncryptedQr,
    );
    return (record: null, seesDocument: looksLikeDoc);
  }

  Future<void> _captureAndSaveLivePhoto({String? documentNumber}) async {
    final ctrl = _cameraController;
    if (_isCapturingPhoto || ctrl == null || !ctrl.value.isInitialized) {
      return;
    }

    if (mounted) {
      setState(() => _isCapturingPhoto = true);
    } else {
      _isCapturingPhoto = true;
    }

    File? tempFile;
    try {
      if (ctrl.value.isStreamingImages) {
        await ctrl.stopImageStream();
        await Future<void>.delayed(const Duration(milliseconds: 120));
      }
      if (!mounted || !widget.isActive || _cameraController != ctrl) return;

      final xfile = await ctrl.takePicture();
      tempFile = File(xfile.path);
      await _savePhotoToDeviceGallery(
        xfile.path,
        documentNumber: documentNumber,
      );
    } catch (e) {
      debugPrint('VietSageScan live photo save error: $e');
    } finally {
      if (tempFile != null) {
        try {
          if (await tempFile.exists()) {
            await tempFile.delete();
          }
        } catch (_) {}
      }

      if (mounted &&
          widget.isActive &&
          _cameraController == ctrl &&
          ctrl.value.isInitialized &&
          !ctrl.value.isStreamingImages) {
        try {
          await ctrl.startImageStream(_onCameraFrame);
        } catch (e) {
          debugPrint('VietSageScan restart stream after live save error: $e');
        }
      }

      if (mounted) {
        setState(() => _isCapturingPhoto = false);
      } else {
        _isCapturingPhoto = false;
      }
    }
  }

  Future<void> _captureAndAnalyzeStillPhoto({required bool isAutomatic}) async {
    final ctrl = _cameraController;
    if (_isCapturingPhoto ||
        _isResultScreenOpen ||
        _isPickingImage ||
        ctrl == null ||
        !ctrl.value.isInitialized) {
      return;
    }

    setState(() => _isCapturingPhoto = true);
    _clearDocumentDetectionState(notify: false);

    File? tempFile;
    ScanRecord? detectedRecord;
    bool seesDocument = false;
    String? savedGalleryPath;

    try {
      if (ctrl.value.isStreamingImages) {
        await ctrl.stopImageStream();
        await Future<void>.delayed(const Duration(milliseconds: 120));
      }
      int waitCycles = 0;
      while (_isProcessingFrame && waitCycles < 15) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        waitCycles++;
      }

      if (!mounted || !widget.isActive || _cameraController != ctrl) return;

      await HapticFeedback.lightImpact();
      final xfile = await ctrl.takePicture();
      tempFile = File(xfile.path);

      final inputImage = InputImage.fromFilePath(xfile.path);
      final inspection = await _analyzeInputImage(
        inputImage,
        isLiveStream: false,
      );
      detectedRecord = inspection.record;
      seesDocument = inspection.seesDocument;

      final shouldSavePhoto =
          (detectedRecord != null && _isIdentityDocument(detectedRecord)) ||
          (detectedRecord == null && seesDocument);
      if (shouldSavePhoto) {
        savedGalleryPath = await _savePhotoToDeviceGallery(
          xfile.path,
          documentNumber: detectedRecord?.documentNumber,
        );
      }
    } catch (e) {
      debugPrint('VietSageScan still photo capture error: $e');
      if (mounted) {
        _showLiveNotice('Chụp ảnh thất bại ($e). Đang tiếp tục quét...');
      }
    } finally {
      if (tempFile != null) {
        try {
          if (await tempFile.exists()) {
            await tempFile.delete();
          }
        } catch (_) {}
      }

      if (mounted &&
          widget.isActive &&
          _cameraController == ctrl &&
          ctrl.value.isInitialized &&
          !ctrl.value.isStreamingImages) {
        try {
          await ctrl.startImageStream(_onCameraFrame);
        } catch (e) {
          debugPrint('VietSageScan restart image stream error: $e');
        }
      }

      if (mounted) {
        setState(() => _isCapturingPhoto = false);
      }
    }

    if (!mounted || !widget.isActive) return;

    if (detectedRecord != null) {
      await _handleScanDetected(
        savedGalleryPath != null
            ? detectedRecord.copyWith(imagePath: savedGalleryPath)
            : detectedRecord,
      );
    } else if (seesDocument) {
      final failMsg = savedGalleryPath != null
          ? 'Không đọc được mã • Đã lưu ảnh ($savedGalleryPath)'
          : 'Phát hiện giấy tờ nhưng chưa đọc được mã.';
      try {
        await DatabaseService.instance.insertStatusLog(
          ScanRecord(
            documentType: DocumentType.cccd,
            scanSource: ScanSource.vneidOcr,
            documentNumber: '',
            fullName: 'Không đọc được giấy tờ',
            scanStatus: ScanStatus.failed,
            statusMessage: failMsg,
            imagePath: savedGalleryPath ?? '',
            scannedAt: DateTime.now(),
          ),
        );
        widget.onRecordSaved();
      } catch (e) {
        debugPrint('VietSageScan failed status log error: $e');
      }
      _showLiveNotice(
        savedGalleryPath != null
            ? 'Không đọc được mã • Đã tự chụp & lưu ảnh vào Thư viện (DCIM/VietSageScan)'
            : 'Phát hiện giấy tờ nhưng chưa đọc được mã (chưa lưu được ảnh vào máy).',
      );
    } else if (!isAutomatic) {
      _showLiveNotice(
        'Không thấy CCCD, VNeID hay Hộ chiếu trong khung hình (không lưu ảnh).',
      );
    }
  }

  Future<String?> _savePhotoToDeviceGallery(
    String tempImagePath, {
    String? documentNumber,
  }) async {
    if (!Platform.isAndroid) return null;
    try {
      final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final cleanDoc = (documentNumber ?? '')
          .replaceAll(RegExp(r'[^A-Za-z0-9]'), '')
          .toUpperCase();
      final fileName = cleanDoc.isNotEmpty
          ? 'VietSageScan_${cleanDoc}_$stamp.jpg'
          : 'VietSageScan_$stamp.jpg';
      return await AutoUpdateService.instance.saveImageToGallery(
        tempImagePath,
        fileName: fileName,
      );
    } catch (e) {
      debugPrint('VietSageScan saveImageToGallery error: $e');
      return null;
    }
  }

  Future<void> _handleScanDetected(
    ScanRecord record, {
    bool feedbackAlreadyPlayed = false,
  }) async {
    _isResultScreenOpen = true;
    _clearDocumentDetectionState();
    if (!feedbackAlreadyPlayed) {
      await HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.click);
    }

    ScanRecord savedRecord = record;
    bool wasAutoSaved = false;
    bool isDuplicateToday = false;
    try {
      final insertResult = await DatabaseService.instance
          .insertIfNotDuplicateToday(
            record,
            logDuplicateAttempt: true,
            duplicateReason: 'Đã quét trùng trong ngày',
            duplicateImagePath: record.imagePath,
          );
      savedRecord = insertResult.record;
      isDuplicateToday = insertResult.isDuplicateToday;
      wasAutoSaved = !isDuplicateToday && savedRecord.id != null;
      if (wasAutoSaved || isDuplicateToday) {
        widget.onRecordSaved();
      }
    } catch (e) {
      debugPrint('VietSageScan auto-save error: $e');
    }

    if (!mounted) {
      _isResultScreenOpen = false;
      return;
    }

    if (!wasAutoSaved && !isDuplicateToday) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Không thể tự động lưu lịch sử. Vui lòng thử quét lại.',
          ),
          backgroundColor: Colors.deepOrange,
        ),
      );
    }

    final updated = await ScanResultScreen.open(
      context,
      record: savedRecord,
      isEditingExisting: wasAutoSaved || isDuplicateToday,
      autoSaved: wasAutoSaved,
      isDuplicateToday: isDuplicateToday,
    );
    _lastScannedAt = DateTime.now();
    _isResultScreenOpen = false;
    _clearDocumentDetectionState();

    if (updated != null) {
      widget.onRecordSaved();
      if (mounted) {
        final label = updated.fullName.isNotEmpty
            ? '${updated.fullName} (${updated.documentNumber})'
            : updated.documentNumber;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              wasAutoSaved ? 'Đã cập nhật: $label' : 'Đã lưu: $label',
            ),
            backgroundColor: const Color(0xFF0F766E),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _toggleTorch() async {
    final ctrl = _cameraController;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    try {
      final next = !_torchOn;
      await ctrl.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      if (mounted) setState(() => _torchOn = next);
    } catch (_) {}
  }

  Future<void> _scanFromGallery() async {
    if (_isPickingImage || _isResultScreenOpen) return;
    setState(() => _isPickingImage = true);

    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked == null) return;

      final inputImage = InputImage.fromFilePath(picked.path);
      final analysis = await _analyzeInputImage(
        inputImage,
        isLiveStream: false,
        fromGallery: true,
      );
      if (analysis.record != null) {
        await _handleScanDetected(
          analysis.record!.copyWith(imagePath: picked.path),
        );
      } else {
        try {
          await DatabaseService.instance.insertStatusLog(
            ScanRecord(
              documentType: DocumentType.cccd,
              scanSource: ScanSource.gallery,
              documentNumber: '',
              fullName: p.basename(picked.path),
              scanStatus: ScanStatus.failed,
              statusMessage:
                  'Không đọc được QR, Mã vạch, CCCD/VNeID hay Hộ chiếu trong ảnh.',
              imagePath: picked.path,
              scannedAt: DateTime.now(),
            ),
          );
          widget.onRecordSaved();
        } catch (e) {
          debugPrint('VietSageScan gallery failed status log error: $e');
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Không đọc được QR, Mã vạch, CCCD/VNeID hay Hộ chiếu trong ảnh này. Đã ghi nhận lỗi vào Lịch sử.',
              ),
              backgroundColor: Colors.deepOrange,
            ),
          );
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isPickingImage = false);
      }
      _clearDocumentDetectionState(notify: false);
    }
  }

  Future<void> _openRecentScans() async {
    if (_isResultScreenOpen) return;
    _isResultScreenOpen = true;
    _clearDocumentDetectionState();
    final changed = await RecentScansScreen.open(context);
    _isResultScreenOpen = false;
    _clearDocumentDetectionState();
    if (changed == true) {
      widget.onRecordSaved();
    }
  }

  Future<void> _openAccountSheet() async {
    if (_isResultScreenOpen) return;
    _isResultScreenOpen = true;
    _clearDocumentDetectionState();
    await AccountSettingsSheet.show(context, onLogout: widget.onLogout);
    _isResultScreenOpen = false;
    _clearDocumentDetectionState();
  }

  Widget? _buildCameraPreviewWidget(BuildContext context) {
    final ctrl = _cameraController;
    if (_isInitializing || ctrl == null || !ctrl.value.isInitialized) {
      return null;
    }
    final size = MediaQuery.of(context).size;
    final previewSize = ctrl.value.previewSize;
    if (previewSize == null) {
      return CameraPreview(ctrl);
    }

    final previewRatio = previewSize.height / previewSize.width;
    final screenRatio = size.width / size.height;
    var scale = previewRatio / screenRatio;
    if (scale < 1) scale = 1 / scale;

    return ClipRect(
      child: Transform.scale(
        scale: scale,
        child: Center(child: CameraPreview(ctrl)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isCameraReady =
        !_isInitializing &&
        _cameraController != null &&
        _cameraController!.value.isInitialized;
    final showDocDetectedPill =
        isCameraReady && !_isCapturingPhoto && _docDetectedSince != null;
    final cameraPreview = isCameraReady
        ? _buildCameraPreviewWidget(context)
        : null;

    return ValueListenableBuilder<AuthSession?>(
      valueListenable: VietSageApiService.instance.sessionNotifier,
      builder: (context, session, _) {
        return ScannerView(
          isCameraReady: isCameraReady,
          permissionDenied: _permissionDenied,
          errorMessage: _errorMessage,
          cameraPreview: cameraPreview,
          laserAnimation: _laserController,
          hotelName: session?.selectedHotel?.name ?? '',
          isHotelDeskScope: session?.isHotelDeskScope ?? false,
          liveNotice: _liveNotice,
          isCapturingPhoto: _isCapturingPhoto,
          showDocDetectedPill: showDocDetectedPill,
          torchOn: _torchOn,
          onOpenAppSettings: () {
            openAppSettings();
          },
          onRetryInit: _initCamera,
          onTapAccountPill: _openAccountSheet,
          onScanFromGallery: _scanFromGallery,
          onCapturePhoto: () =>
              _captureAndAnalyzeStillPhoto(isAutomatic: false),
          onToggleTorch: _toggleTorch,
          onOpenRecentScans: _openRecentScans,
        );
      },
    );
  }
}
