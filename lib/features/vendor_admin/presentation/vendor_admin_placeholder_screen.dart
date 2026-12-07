import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

class VendorAdminPlaceholderScreen extends StatelessWidget {
  const VendorAdminPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'Vendor Admin Portal — Coming Soon',
        style: TextStyle(color: AppColors.mutedUmber),
      ),
    );
  }
}
