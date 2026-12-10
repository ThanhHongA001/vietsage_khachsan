import 'package:flutter/material.dart';

import '../../api/model/room_model.dart';
import '../../api/model/setup_item_model.dart';
import '../../api/session_store.dart';
import '../../api/setup_checklist_store.dart';
import '../views/setup_checklist_confirm_missing_dialog_view.dart';
import '../views/setup_checklist_missing_dialog_view.dart';
import '../views/setup_checklist_unchecked_dialog_view.dart';
import '../views/setup_checklist_view.dart';
import 'setup_product_manager_logic.dart';

class SetupChecklistLogicPage extends StatefulWidget {
  final RoomModel room;

  const SetupChecklistLogicPage({super.key, required this.room});

  @override
  State<SetupChecklistLogicPage> createState() => _SetupChecklistLogicPageState();
}

class _SetupChecklistLogicPageState extends State<SetupChecklistLogicPage> {
  late final SessionStore _session;
  late final SetupChecklistStore _store;
  late final TextEditingController _noteController;

  List<SetupProductModel> _products = [];
  Map<String, SetupItemCheckState> _checks = {};
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _session = SessionStore.instance;
    _store = SetupChecklistStore.instance;
    _noteController = TextEditingController();
    _noteController.addListener(_persistDraft);
    _loadData();
  }

  @override
  void dispose() {
    _noteController.removeListener(_persistDraft);
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    await _session.init();
    await _store.init();
    if (!mounted) return;
    final hotelId = _session.hotelId;
    final activeProducts = _store.getActiveProducts(hotelId);
    final draft = _store.getRoomDraft(hotelId, widget.room.id);

    setState(() {
      _products = activeProducts;
      _checks = Map<String, SetupItemCheckState>.from(draft.checks);
      if (_noteController.text != draft.note) {
        _noteController.text = draft.note;
      }
    });
  }

  void _reloadProductsKeepingChecks() {
    final hotelId = _session.hotelId;
    setState(() {
      _products = _store.getActiveProducts(hotelId);
    });
    _persistDraft();
  }

  void _persistDraft() {
    final draft = RoomSetupDraft(
      checks: _checks,
      note: _noteController.text.trim(),
    );
    _store.saveRoomDraft(_session.hotelId, widget.room.id, draft);
  }

  void _toggleProductOk(SetupProductModel product) {
    final current = _checks[product.id];
    final nextStatus = (current != null && current.status == SetupItemStatus.ok)
        ? SetupItemStatus.unchecked
        : SetupItemStatus.ok;

    setState(() {
      _checks[product.id] = SetupItemCheckState(
        productId: product.id,
        status: nextStatus,
        note: '',
      );
    });
    _persistDraft();
  }

  void _showReportMissingDialog(SetupProductModel product) {
    final current = _checks[product.id];
    final isCurrentlyMissing = current?.status == SetupItemStatus.missing;
    final reasonController = TextEditingController(
      text: isCurrentlyMissing ? current!.note : '',
    );

    showDialog<void>(
      context: context,
      builder: (ctx) => SetupChecklistMissingDialogView(
        product: product,
        reasonController: reasonController,
        isCurrentlyMissing: isCurrentlyMissing,
        onClearMissing: isCurrentlyMissing
            ? () {
                Navigator.of(ctx).pop();
                setState(() {
                  _checks[product.id] = SetupItemCheckState(
                    productId: product.id,
                    status: SetupItemStatus.unchecked,
                  );
                });
                _persistDraft();
              }
            : null,
        onCancel: () => Navigator.of(ctx).pop(),
        onConfirm: () {
          final reason = reasonController.text.trim();
          Navigator.of(ctx).pop();
          setState(() {
            _checks[product.id] = SetupItemCheckState(
              productId: product.id,
              status: SetupItemStatus.missing,
              note: reason,
            );
          });
          _persistDraft();
        },
      ),
    );
  }

  void _markAllOk() {
    setState(() {
      for (final p in _products) {
        _checks[p.id] = SetupItemCheckState(
          productId: p.id,
          status: SetupItemStatus.ok,
        );
      }
    });
    _persistDraft();
  }

  void _clearAll() {
    setState(() {
      _checks.clear();
    });
    _persistDraft();
  }

  Future<void> _openProductManager() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const SetupProductManagerLogicPage()),
    );
    if (!mounted) return;
    _reloadProductsKeepingChecks();
  }

  void _onConfirmClick() {
    final unchecked = <SetupProductModel>[];
    final missingLabels = <String>[];
    int okCount = 0;

    for (final p in _products) {
      final state = _checks[p.id];
      final status = state?.status ?? SetupItemStatus.unchecked;
      if (status == SetupItemStatus.ok) {
        okCount++;
      } else if (status == SetupItemStatus.missing) {
        final note = state?.note.trim() ?? '';
        missingLabels.add(note.isNotEmpty ? '${p.name} ($note)' : p.name);
      } else {
        unchecked.add(p);
      }
    }

    if (unchecked.isNotEmpty) {
      final preview = unchecked.take(6).map((e) => '• ${e.name} (${e.quantityLabel})').join('\n');
      final moreText =
          unchecked.length > 6 ? '\n... và ${unchecked.length - 6} sản phẩm khác.' : '';

      showDialog<void>(
        context: context,
        builder: (ctx) => SetupChecklistUncheckedDialogView(
          roomNumber: widget.room.roomNumber,
          uncheckedCount: unchecked.length,
          previewText: '$preview$moreText',
          onContinue: () => Navigator.of(ctx).pop(),
        ),
      );
      return;
    }

    final record = RoomSetupRecord(
      roomId: widget.room.id,
      roomNumber: widget.room.roomNumber,
      checkedBy: _session.staffName,
      checkedAt: DateTime.now().toIso8601String(),
      totalItems: _products.length,
      okCount: okCount,
      missingCount: missingLabels.length,
      missingItems: missingLabels,
      note: _noteController.text.trim(),
    );

    if (missingLabels.isNotEmpty) {
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => SetupChecklistConfirmMissingDialogView(
          roomNumber: widget.room.roomNumber,
          missingLabels: missingLabels,
          onCancel: () => Navigator.of(ctx).pop(),
          onConfirm: () {
            Navigator.of(ctx).pop();
            _completeWithRecord(record);
          },
        ),
      );
      return;
    }

    _completeWithRecord(record);
  }

  void _completeWithRecord(RoomSetupRecord record) {
    setState(() => _isSubmitting = true);
    Navigator.of(context).pop(record);
  }

  @override
  Widget build(BuildContext context) {
    return SetupChecklistView(
      room: widget.room,
      products: _products,
      checks: _checks,
      noteController: _noteController,
      isSubmitting: _isSubmitting,
      onBackClick: () => Navigator.of(context).pop(null),
      onManageProductsClick: _openProductManager,
      onMarkAllOkClick: _markAllOk,
      onClearAllClick: _clearAll,
      onToggleProductOk: _toggleProductOk,
      onReportMissingClick: _showReportMissingDialog,
      onConfirmClick: _onConfirmClick,
    );
  }
}
