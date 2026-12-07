import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failures.dart';
import '../domain/vendor_admin_repository.dart';

class VendorAdminRepositoryImpl implements VendorAdminRepository {
  @override
  Future<Either<Failure, Unit>> toggleMenuItemAvailability({
    required String itemId,
    required bool isAvailable,
  }) async {
    return const Right(unit);
  }
}
