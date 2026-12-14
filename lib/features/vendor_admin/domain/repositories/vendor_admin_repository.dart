import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/vendor_menu_item.dart';

abstract class VendorAdminRepository {
  Future<Either<Failure, List<VendorMenuItem>>> getMenuItems();
  Future<Either<Failure, VendorMenuItem>> createMenuItem(VendorMenuItem item);
  Future<Either<Failure, VendorMenuItem>> updateMenuItem(VendorMenuItem item);
  Future<Either<Failure, Unit>> deleteMenuItem(int id);
}
