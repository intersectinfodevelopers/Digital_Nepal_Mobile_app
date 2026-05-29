import '../entities/citizen.dart';

abstract class CitizenRepository {
  Future<void> registerCitizen(Citizen citizen);
}
