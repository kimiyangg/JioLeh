import 'package:flutter/material.dart';

import 'package:jio_leh/theme.dart';

class CurrentAreaBar extends StatelessWidget {
  const CurrentAreaBar({super.key, required this.locationName});

  final String locationName;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 20,
      right: 20,
      top: 10,
      child: SafeArea(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.lightSection,
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppShadows.field,
          ),
          child: Row(
            children: [
              const Icon(
                Icons.location_on,
                color: Color.fromARGB(255, 10, 250, 186),
                size: 30, 
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  locationName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: AppTextSizes.subtitle,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}