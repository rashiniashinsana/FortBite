import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failures.dart';

abstract class VendorAdminRepository {
  Future<Either<Failure, Unit>> toggleMenuItemAvailability({
    required String itemId,
    required bool isAvailable,
  });
}
