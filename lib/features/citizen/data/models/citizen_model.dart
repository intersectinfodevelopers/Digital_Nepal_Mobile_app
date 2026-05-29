import '../../domain/entities/citizen.dart';

class CitizenModel extends Citizen {
  const CitizenModel({required super.id, required super.fullName});

  factory CitizenModel.fromEntity(Citizen citizen) {
    return CitizenModel(id: citizen.id, fullName: citizen.fullName);
  }
}
