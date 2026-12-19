import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../../../orders/domain/entities/order.dart';
import '../entities/vendor_menu_item.dart';

abstract class VendorAdminRepository {
  /// Online: fresh from the server (and cached). Offline: the last cached copy.
  Future<Either<Failure, List<VendorMenuItem>>> getMenuItems();
  Future<Either<Failure, VendorMenuItem>> createMenuItem(VendorMenuItem item);
  Future<Either<Failure, VendorMenuItem>> updateMenuItem(VendorMenuItem item);
  Future<Either<Failure, Unit>> deleteMenuItem(int id);
  Future<Either<Failure, List<OrderEntity>>> getCafeOrders();
  Future<Either<Failure, OrderEntity>> advanceOrder(OrderEntity order);
}
