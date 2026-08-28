import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/widgets/otp_input_field.dart';
import '../../../../shared/widgets/primary_button.dart';

/// Arguments accepted by [OtpVerificationScreen] via the route.
class OtpArgs {
  const OtpArgs({this.sentTo = '+977 98XXXXXXX12'});

  /// Masked phone/email the code was sent to (shown in the subtitle).
  final String sentTo;
}

enum _OtpStage { input, verifying, success }

/// OTP verification screen reached after requesting a password reset.
///
/// One screen covers every design state: the empty *default*, partially
/// *typing*, the *error* outline + message, the expired-timer *resend* link,
/// and the *success* confirmation. Verification is simulated against
/// [correctCode] until a backend is wired in.
class OtpVerificationScreen extends StatefulWidget {
  const OtpVerificationScreen({
    super.key,
    this.args = const OtpArgs(),
    this.correctCode = '123456',
    this.resendSeconds = 45,
  });

  final OtpArgs args;
  final String correctCode;
  final int resendSeconds;

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final GlobalKey<OtpInputFieldState> _otpKey =
      GlobalKey<OtpInputFieldState>();

  String _code = '';
  bool _hasError = false;
  _OtpStage _stage = _OtpStage.input;

  Timer? _timer;
  int _secondsLeft = 0;

  bool get _isComplete => _code.length == 6;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _secondsLeft = widget.resendSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  String get _timerLabel {
    final m = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final s = (_secondsLeft % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _onCodeChanged(String value) {
    setState(() {
      _code = value;
      if (_hasError) _hasError = false; // clear error as soon as user edits
    });
  }

  Future<void> _verify() async {
    if (!_isComplete || _stage == _OtpStage.verifying) return;
    FocusScope.of(context).unfocus();
    setState(() => _stage = _OtpStage.verifying);

    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;

    if (_code == widget.correctCode) {
      setState(() => _stage = _OtpStage.success);
    } else {
      setState(() {
        _stage = _OtpStage.input;
        _hasError = true;
      });
    }
  }

  void _resend() {
    _otpKey.currentState?.clear();
    setState(() {
      _code = '';
      _hasError = false;
    });
    _startCountdown();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('A new verification code has been sent.')),
    );
  }

  void _onContinue() {
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRouter.homeRoute,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        foregroundColor: AppColors.navy,
        leading: _stage == _OtpStage.success
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: _stage == _OtpStage.success
              ? _SuccessView(onContinue: _onContinue)
              : _buildInputView(),
        ),
      ),
    );
  }

  Widget _buildInputView() {
    final bool timerActive = _secondsLeft > 0;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Spacer(),
        const Text(
          'Verify OTP',
          style: TextStyle(
            color: AppColors.navy,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          "We've sent a 6-digit verification code to\n${widget.args.sentTo}",
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 13,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 28),
        OtpInputField(
          key: _otpKey,
          onChanged: _onCodeChanged,
          onCompleted: (_) => _verify(),
          hasError: _hasError,
          enabled: _stage != _OtpStage.verifying,
        ),
        if (_hasError) ...[
          const SizedBox(height: 12),
          const Text(
            'Invalid code. Please try again.',
            style: TextStyle(
              color: AppColors.danger,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const Spacer(),
        PrimaryButton(
          label: 'Verify',
          onPressed: _isComplete && _stage != _OtpStage.verifying
              ? _verify
              : null,
        ),
        const SizedBox(height: 16),
        if (timerActive)
          Text(
            'Resend code in $_timerLabel',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          )
        else
          TextButton(
            onPressed: _resend,
            style: TextButton.styleFrom(foregroundColor: AppColors.crimson),
            child: const Text(
              'Resend verification code',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _SuccessView extends StatelessWidget {
  const _SuccessView({required this.onContinue});

  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Spacer(),
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppColors.navy.withValues(alpha: 0.08),
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.navy, width: 1.5),
          ),
          child: const Icon(Icons.check, color: AppColors.navy, size: 28),
        ),
        const SizedBox(height: 18),
        const Text(
          'Verification Successful',
          style: TextStyle(
            color: AppColors.navy,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Your credentials have been authenticated.\nProceed to the dashboard.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textMuted,
            fontSize: 13,
            height: 1.4,
          ),
        ),
        const Spacer(),
        PrimaryButton(label: 'Continue', onPressed: onContinue),
        const SizedBox(height: 8),
      ],
    );
  }
}
