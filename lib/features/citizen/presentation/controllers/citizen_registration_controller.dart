import 'package:flutter/foundation.dart';

class CitizenRegistrationController extends ChangeNotifier {
  bool _isSubmitting = false;

  bool get isSubmitting => _isSubmitting;

  Future<void> submit() async {
    _isSubmitting = true;
    notifyListeners();
    _isSubmitting = false;
    notifyListeners();
  }
}
