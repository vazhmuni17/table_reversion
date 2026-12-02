import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class UploadField extends StatelessWidget {
  final String label;
  final String title;
  final String description;
  final IconData icon;
  final VoidCallback onTap;
  final String? selectedFileName;

  const UploadField({
    super.key,
    required this.label,
    required this.title,
    required this.description,
    required this.onTap,
    this.icon = Icons.file_upload_outlined,
    this.selectedFileName,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.onboardingOrange.withValues(alpha: .55),
              ),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    color: AppColors.onboardingOrange,
                    size: 22,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    selectedFileName ?? title,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}