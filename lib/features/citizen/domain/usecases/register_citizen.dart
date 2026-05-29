import '../entities/citizen.dart';
import '../repositories/citizen_repository.dart';

class RegisterCitizen {
  const RegisterCitizen(this.repository);

  final CitizenRepository repository;

  Future<void> call(Citizen citizen) {
    return repository.registerCitizen(citizen);
  }
}
