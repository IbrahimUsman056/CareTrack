import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

// Shown when data could not be loaded (no internet, no permission ...)
class ErrorView extends StatelessWidget {
  final String message;

  const ErrorView({
    super.key,
    this.message = 'Could not load this information.\n'
        'Please check your internet connection and try again.',
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48, color: AppColors.red),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.greyText),
            ),
          ],
        ),
      ),
    );
  }
}