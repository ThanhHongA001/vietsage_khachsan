import 'package:flutter/material.dart';

import '../update/auto_update_dialog.dart';
import '../update/auto_update_service.dart';
import 'unified_auth_models.dart';
import 'unified_auth_service.dart';
import 'unified_login_view.dart';

/// Logic wrapper around [UnifiedLoginView] that handles form state,
/// auto/explicit authentication for Scan & Buong Phong, and update checks.
class UnifiedLoginLogicPage extends StatefulWidget {
  const UnifiedLoginLogicPage({
    super.key,
    required this.onLoginSuccess,
    this.authService,
    this.updateService,
    this.loadVersionOnInit = true,
  });

  final ValueChanged<UnifiedLoginResult> onLoginSuccess;
  final UnifiedAuthService? authService;
  final AutoUpdateService? updateService;
  final bool loadVersionOnInit;

  @override
  State<UnifiedLoginLogicPage> createState() => _UnifiedLoginLogicPageState();
}

class _UnifiedLoginLogicPageState extends State<UnifiedLoginLogicPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isSubmitting = false;
  UnifiedLoginMode _selectedMode = UnifiedLoginMode.auto;
  String? _errorMessage;
  String? _statusHint;
  String? _versionLabel;

  UnifiedAuthService get _auth =>
      widget.authService ?? UnifiedAuthService.instance;
  AutoUpdateService get _updateService =>
      widget.updateService ?? AutoUpdateService.instance;

  @override
  void initState() {
    super.initState();
    _prefillLastEmail();
    if (widget.loadVersionOnInit) {
      _loadVersionLabel();
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _prefillLastEmail() async {
    final lastEmail = await _auth.getLastEmail();
    if (!mounted || lastEmail.isEmpty || _emailController.text.isNotEmpty) {
      return;
    }
    _emailController.text = lastEmail;
  }

  Future<void> _loadVersionLabel() async {
    try {
      final info = await _updateService.getCurrentAppVersion();
      if (!mounted) return;
      setState(() {
        _versionLabel = 'v${info.version} (Build ${info.buildNumber})';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _versionLabel = null;
      });
    }
  }

  Future<void> _handleSubmit() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _statusHint = 'Đang xác thực tài khoản...';
    });

    try {
      final result = await _auth.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        mode: _selectedMode,
        onStatusHint: (hint) {
          if (mounted) {
            setState(() => _statusHint = hint);
          }
        },
      );
      if (!mounted) return;
      widget.onLoginSuccess(result);
    } on UnifiedAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Đăng nhập thất bại: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _statusHint = null;
        });
      }
    }
  }

  Future<void> _handleCheckUpdate() async {
    await AutoUpdateDialog.checkAndShow(context, silentIfLatest: false);
  }

  @override
  Widget build(BuildContext context) {
    return UnifiedLoginView(
      formKey: _formKey,
      emailController: _emailController,
      passwordController: _passwordController,
      obscurePassword: _obscurePassword,
      isSubmitting: _isSubmitting,
      selectedMode: _selectedMode,
      onModeChanged: (mode) => setState(() {
        _selectedMode = mode;
        _errorMessage = null;
      }),
      onTogglePassword: () => setState(() {
        _obscurePassword = !_obscurePassword;
      }),
      onSubmit: _handleSubmit,
      onCheckUpdate: _handleCheckUpdate,
      errorMessage: _errorMessage,
      statusHint: _statusHint,
      versionLabel: _versionLabel,
    );
  }
}
