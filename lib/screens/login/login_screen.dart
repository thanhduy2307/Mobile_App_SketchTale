import 'package:flutter/material.dart';

import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/kid_friendly_alert.dart';
import 'components/login_form_card.dart';
import 'components/login_header_brand.dart';
import 'components/login_security_note.dart';
import 'dialogs/login_error_dialog.dart';
import 'dialogs/login_time_limit_dialog.dart';
import 'login_controller.dart';

export 'login_controller.dart';
export 'login_styles.dart';

/// Man hinh Dang Nhap Cua Be (LoginScreen)
/// Da tai cau truc theo mo hinh Component hoa tinh gon:
/// - Controller: [LoginController]
/// - Stylesheet: [LoginStyles]
/// - Components: [LoginHeaderBrand], [LoginFormCard], [LoginSecurityNote]
/// - Dialogs: [LoginErrorDialog], [LoginTimeLimitDialog]
class LoginScreen extends StatefulWidget {
  final AppState appState;
  final VoidCallback onLoginSuccess;

  const LoginScreen({
    super.key,
    required this.appState,
    required this.onLoginSuccess,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final LoginController _controller;

  @override
  void initState() {
    super.initState();
    _controller = LoginController();
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showToast(String message) {
    if (!mounted) return;
    KidFriendlyAlert.showToast(context, message: message);
  }

  void _handleLogin() {
    _controller.login(
      appState: widget.appState,
      onSuccess: () {
        _showToast('Đăng nhập thành công! Chúc bé đọc truyện vui vẻ.');
        widget.onLoginSuccess();
      },
      onError: (msg) {
        if (msg.contains('Bé ơi')) {
          _showToast(msg);
        } else {
          LoginErrorDialog.show(context, msg);
        }
      },
      onTimeLimit: () {
        LoginTimeLimitDialog.show(context, onAcknowledge: widget.onLoginSuccess);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    final bgImagePath = isMobile
        ? 'assets/images/login-bg-mobile.png'
        : 'assets/images/login-bg.png';

    return Scaffold(
      backgroundColor: AppColors.surface,
      resizeToAvoidBottomInset: true,
      body: LayoutBuilder(
        builder: (context, screenConstraints) {
          final screenW = screenConstraints.maxWidth;
          final screenH = screenConstraints.maxHeight;

          // Tọa độ khớp chính xác 100% với khung bảng màu kem vẽ trong ảnh login-bg.png (2624x1632):
          // - Mép ngoài khung kem trong ảnh: Trái = 31.4%, Phải = 70.9% (Tâm X = 51.15%)
          // - Đầu ngón tay bé trai bên trái = 34.6%, Đầu ngón tay bé gái bên phải = 67.7%
          // - Vùng an toàn tuyệt đối trong lòng khung kem (không chạm tay nhân vật):
          //   Trái = 36.0%, Phải = 66.3% (Rộng = 30.3% màn hình, Tâm X = 51.15%)
          // - Chiều dọc khung kem: Mép trên = 24.5% (chân Rồng/Gấu ở 27.3%), Mép dưới = 87.8%
          final double cardLeft = isMobile ? 24.0 : screenW * 0.360;
          final double cardRight = isMobile ? 24.0 : screenW * (1.0 - 0.663);
          final double cardTop = isMobile ? 24.0 : screenH * 0.275;
          final double cardBottom = isMobile ? 24.0 : screenH * (1.0 - 0.865);
          final double verticalSpacing = isMobile ? 12.0 : 14.0;

          return Stack(
            fit: StackFit.expand,
            children: [
              // 1. Ảnh nền trang đăng nhập phủ kín khung hình
              Positioned.fill(
                child: Image.asset(
                  bgImagePath,
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  errorBuilder: (_, _, _) => Image.asset(
                    'assets/images/login-bg.png',
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),

              // 2. Khối Form Login đặt khớp tuyệt đối vào tọa độ lòng khung kem của ảnh nền
              AppLoadingOverlay(
                isLoading: _controller.isLoading,
                label: 'Đang mở cổng kỳ diệu...',
                child: Padding(
                  padding: EdgeInsets.only(
                    left: cardLeft,
                    right: cardRight,
                  ),
                  child: Center(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.only(
                        top: cardTop,
                        bottom: cardBottom,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: isMobile ? 330.0 : 410.0,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // 1. Logo & Khẩu hiệu nằm gọn dưới chân Rồng con và Gấu con
                            const LoginHeaderBrand(),

                            SizedBox(height: verticalSpacing),

                            // 2. Form nhập tài khoản, mật khẩu & Nút vào thế giới kỳ diệu
                            LoginFormCard(
                              nameController: _controller.nameController,
                              passwordController:
                                  _controller.passwordController,
                              obscurePassword: _controller.obscurePassword,
                              isLoading: _controller.isLoading,
                              onToggleObscure:
                                  _controller.toggleObscurePassword,
                              onSubmit: _handleLogin,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
