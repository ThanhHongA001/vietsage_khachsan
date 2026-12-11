import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationHelper {
  NotificationHelper._();

  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static OverlayEntry? _activeBannerEntry;

  static Future<void> init() async {
    if (_initialized) return;

    try {
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      );

      await _notificationsPlugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (details) {
          debugPrint('[NotificationHelper] Notification tapped: ${details.payload}');
        },
      );

      final androidImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await androidImplementation?.requestNotificationsPermission();

      final darwinImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      await darwinImplementation?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );

      _initialized = true;
    } catch (e) {
      debugPrint('[NotificationHelper] Warning initializing notifications: $e');
    }
  }

  static Future<void> showSystemNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      if (!_initialized) await init();

      const androidDetails = AndroidNotificationDetails(
        'vietsage_housekeeping_alerts',
        'Thông báo dọn phòng',
        channelDescription: 'Thông báo phòng cần dọn hoặc khách trả phòng',
        importance: Importance.max,
        priority: Priority.high,
        showWhen: true,
        enableVibration: true,
        playSound: true,
        icon: '@mipmap/ic_launcher',
      );

      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
      );

      await _notificationsPlugin.show(
        id,
        title,
        body,
        notificationDetails,
        payload: payload,
      );
    } catch (e) {
      debugPrint('[NotificationHelper] Error showing system notification: $e');
    }
  }

  static void dismissAlertBanner() {
    final entry = _activeBannerEntry;
    _activeBannerEntry = null;
    entry?.remove();
  }

  static void showAlertBanner(
    BuildContext context, {
    required String title,
    required String message,
    VoidCallback? onTap,
    Duration displayDuration = const Duration(seconds: 4),
    Duration fadeOutDuration = const Duration(milliseconds: 900),
  }) {
    if (!context.mounted) return;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    dismissAlertBanner();

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _TopFadeAlertBanner(
        title: title,
        message: message,
        onTap: onTap,
        displayDuration: displayDuration,
        fadeOutDuration: fadeOutDuration,
        onDismissed: () {
          if (_activeBannerEntry == entry) {
            _activeBannerEntry = null;
          }
          if (entry.mounted) {
            entry.remove();
          }
        },
      ),
    );

    _activeBannerEntry = entry;
    overlay.insert(entry);
  }
}

class _TopFadeAlertBanner extends StatefulWidget {
  const _TopFadeAlertBanner({
    required this.title,
    required this.message,
    required this.displayDuration,
    required this.fadeOutDuration,
    required this.onDismissed,
    this.onTap,
  });

  final String title;
  final String message;
  final Duration displayDuration;
  final Duration fadeOutDuration;
  final VoidCallback onDismissed;
  final VoidCallback? onTap;

  @override
  State<_TopFadeAlertBanner> createState() => _TopFadeAlertBannerState();
}

class _TopFadeAlertBannerState extends State<_TopFadeAlertBanner>
    with TickerProviderStateMixin {
  late final AnimationController _enterController;
  late final AnimationController _fadeOutController;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _enterOpacity;
  late final Animation<double> _exitOpacity;
  Timer? _autoHideTimer;
  bool _isDismissing = false;

  @override
  void initState() {
    super.initState();
    _enterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _fadeOutController = AnimationController(
      vsync: this,
      duration: widget.fadeOutDuration,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _enterController, curve: Curves.easeOutCubic),
    );
    _enterOpacity = CurvedAnimation(
      parent: _enterController,
      curve: Curves.easeOut,
    );
    _exitOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _fadeOutController, curve: Curves.easeInOut),
    );

    _fadeOutController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onDismissed();
      }
    });

    _enterController.forward();
    _autoHideTimer = Timer(widget.displayDuration, _startFadeOut);
  }

  void _startFadeOut({Duration? overrideDuration}) {
    if (_isDismissing || !mounted) return;
    _isDismissing = true;
    _autoHideTimer?.cancel();
    if (overrideDuration != null) {
      _fadeOutController.duration = overrideDuration;
    }
    _fadeOutController.forward();
  }

  @override
  void dispose() {
    _autoHideTimer?.cancel();
    _enterController.dispose();
    _fadeOutController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: AnimatedBuilder(
                animation: Listenable.merge([_enterController, _fadeOutController]),
                builder: (context, child) {
                  final opacity = (_enterOpacity.value * _exitOpacity.value)
                      .clamp(0.0, 1.0);
                  return Opacity(
                    opacity: opacity,
                    child: SlideTransition(
                      position: _slideAnimation,
                      child: child,
                    ),
                  );
                },
                child: GestureDetector(
                  onVerticalDragEnd: (details) {
                    if ((details.primaryVelocity ?? 0) < -120) {
                      _startFadeOut(
                        overrideDuration: const Duration(milliseconds: 180),
                      );
                    }
                  },
                  onTap: () {
                    widget.onTap?.call();
                    _startFadeOut(
                      overrideDuration: const Duration(milliseconds: 180),
                    );
                  },
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F766E),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.22),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.title,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.message,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.92),
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (widget.onTap != null) ...[
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: () {
                                widget.onTap?.call();
                                _startFadeOut(
                                  overrideDuration:
                                      const Duration(milliseconds: 180),
                                );
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                'Xem',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
