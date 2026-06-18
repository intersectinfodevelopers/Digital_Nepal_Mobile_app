import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../shared/widgets/connectivity_banner.dart';
import '../../../../shared/widgets/step_indicator.dart';
import '../../../../shared/widgets/wizard_nav_bar.dart';
import '../controllers/citizen_registration_controller.dart';
import 'steps/disability_step.dart';
import 'steps/education_step.dart';
import 'steps/gps_step.dart';
import 'steps/photograph_step.dart';

/// Offline citizen-registration wizard.
///
/// Hosts the four field-capture steps (Disability → Photograph → Education →
/// Location) behind a shared banner / step-indicator / nav-bar chrome. The
/// [isOnline] flag is threaded straight into [ConnectivityBanner] so the exact
/// same screen serves the online build later; today it defaults to offline.
class CitizenRegistrationScreen extends StatefulWidget {
  const CitizenRegistrationScreen({super.key, this.isOnline = false});

  final bool isOnline;

  @override
  State<CitizenRegistrationScreen> createState() =>
      _CitizenRegistrationScreenState();
}

class _CitizenRegistrationScreenState extends State<CitizenRegistrationScreen> {
  final CitizenRegistrationController _controller =
      CitizenRegistrationController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onNext() async {
    if (_controller.isLastStep) {
      final ok = await _controller.submit();
      if (!mounted) return;
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Saved offline — will sync when back online.'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.of(context).pop();
      }
    } else {
      _controller.nextStep();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          return Column(
            children: [
              ConnectivityBanner(isOnline: widget.isOnline),
              StepIndicator(
                currentStep: _controller.currentStep,
                totalSteps: CitizenRegistrationController.totalSteps,
                labels: CitizenRegistrationController.stepLabels,
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                  child: _buildStep(_controller.currentStep),
                ),
              ),
              WizardNavBar(
                onBack: _controller.isFirstStep
                    ? null
                    : _controller.previousStep,
                onNext: _onNext,
                nextLabel: _controller.isLastStep ? 'Submit' : 'Next',
                isBusy: _controller.isSubmitting,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStep(int step) {
    return switch (step) {
      0 => DisabilityStep(controller: _controller),
      1 => PhotographStep(controller: _controller),
      2 => EducationStep(controller: _controller),
      _ => GpsStep(controller: _controller),
    };
  }
}
