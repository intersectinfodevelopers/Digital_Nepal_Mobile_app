import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../shared/widgets/connectivity_banner.dart';
import '../../../../shared/widgets/step_indicator.dart';
import '../../../../shared/widgets/wizard_nav_bar.dart';
import '../../domain/repositories/citizen_repository.dart';
import '../controllers/citizen_registration_controller.dart';
import 'steps/consent_step.dart';
import 'steps/disability_step.dart';
import 'steps/education_step.dart';
import 'steps/employment_step.dart';
import 'steps/family_step.dart';
import 'steps/gps_step.dart';
import 'steps/household_step.dart';
import 'steps/identity_step.dart';
import 'steps/photograph_step.dart';
import 'steps/review_step.dart';

/// Census citizen-registration wizard (doc §7.2 registration sequence).
///
/// Ten steps: Consent → Identity → Family → Employment → Education →
/// Disability → Household → Photograph → Location → Review. Each step is
/// validated before advancing; submit branches online-direct vs. offline-queue
/// in the repository and reports the outcome.
class CitizenRegistrationScreen extends StatefulWidget {
  const CitizenRegistrationScreen({super.key});

  @override
  State<CitizenRegistrationScreen> createState() =>
      _CitizenRegistrationScreenState();
}

class _CitizenRegistrationScreenState extends State<CitizenRegistrationScreen> {
  final CitizenRegistrationController _controller =
      CitizenRegistrationController();
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _onNext() async {
    final error = _controller.validateStep(_controller.currentStep);
    if (error != null) {
      _showSnack(error, color: AppColors.danger);
      return;
    }
    if (!_controller.isLastStep) {
      _controller.nextStep();
      _scroll.jumpTo(0);
      return;
    }

    // Final step — submit.
    try {
      final outcome = await _controller.submit();
      if (!mounted) return;
      final message = outcome == SubmissionOutcome.syncedOnline
          ? 'Citizen registered and synced to the server.'
          : 'Saved on device — will sync automatically when online.';
      _showSnack(message, color: AppColors.success);
      Navigator.of(context).pop();
    } on DuplicateRecordException catch (e) {
      if (mounted) _showSnack(e.message, color: AppColors.danger);
    } on AppException catch (e) {
      if (mounted) _showSnack(e.message, color: AppColors.danger);
    }
  }

  void _showSnack(String message, {required Color color}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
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
              const LiveConnectivityBanner(),
              StepIndicator(
                currentStep: _controller.currentStep,
                totalSteps: CitizenRegistrationController.totalSteps,
                labels: CitizenRegistrationController.stepLabels,
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                  child: _buildStep(_controller.currentStep),
                ),
              ),
              WizardNavBar(
                // On the first step there's no previous step to go back to —
                // Back instead leaves the wizard and returns to the
                // dashboard (works the same online and offline: the caller
                // pushed this screen either way, so popping just returns to
                // it).
                onBack: _controller.isFirstStep
                    ? () => Navigator.of(context).pop()
                    : () {
                        _controller.previousStep();
                        _scroll.jumpTo(0);
                      },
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
      0 => ConsentStep(controller: _controller),
      1 => IdentityStep(controller: _controller),
      2 => FamilyStep(controller: _controller),
      3 => EmploymentStep(controller: _controller),
      4 => EducationStep(controller: _controller),
      5 => DisabilityStep(controller: _controller),
      6 => HouseholdStep(controller: _controller),
      7 => PhotographStep(controller: _controller),
      8 => GpsStep(controller: _controller),
      _ => ReviewStep(controller: _controller),
    };
  }
}
