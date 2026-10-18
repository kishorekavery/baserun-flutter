import 'package:flutter/material.dart';

import '../app_theme.dart';

class BrandHeader extends StatelessWidget {
  const BrandHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppTheme.navy,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.directions_run, color: AppTheme.lime),
            ),
            const SizedBox(width: 10),
            const Text(
              'RUN TO CLAIM',
              style: TextStyle(
                color: AppTheme.navy,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
                fontSize: 13,
              ),
            ),
          ],
        ),
        const SizedBox(height: 30),
        Text(
          eyebrow.toUpperCase(),
          style: const TextStyle(
            color: AppTheme.muted,
            letterSpacing: 1.4,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: const TextStyle(
            color: AppTheme.navy,
            fontSize: 30,
            height: 1.12,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppTheme.muted,
            fontSize: 14,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}
