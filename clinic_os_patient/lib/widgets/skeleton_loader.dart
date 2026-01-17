import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../theme/app_theme.dart';

/// Base skeleton loader widget with shimmer effect
class SkeletonLoader extends StatelessWidget {
  final double width;
  final double height;
  final BorderRadius? borderRadius;
  final EdgeInsets? margin;

  const SkeletonLoader({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade300,
        highlightColor: Colors.grey.shade100,
        period: const Duration(milliseconds: 1200),
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: Colors.grey.shade300,
            borderRadius: borderRadius ?? BorderRadius.circular(AppTheme.radiusM),
          ),
        ),
      ),
    );
  }
}

/// Premium skeleton loader for doctor cards
class DoctorCardSkeleton extends StatelessWidget {
  const DoctorCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppTheme.spacingM,
        vertical: AppTheme.spacingS,
      ),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusL),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radiusL),
            boxShadow: AppTheme.shadowSoft,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spacingM),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Avatar skeleton
                    const SkeletonLoader(
                      width: 60,
                      height: 60,
                      borderRadius: BorderRadius.all(Radius.circular(30)),
                    ),
                    const SizedBox(width: AppTheme.spacingM),
                    
                    // Doctor info skeleton
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SkeletonLoader(width: 140, height: 18),
                          const SizedBox(height: AppTheme.spacingS),
                          const SkeletonLoader(width: 90, height: 14),
                          const SizedBox(height: AppTheme.spacingS),
                          Row(
                            children: [
                              const SkeletonLoader(width: 60, height: 14),
                              const SizedBox(width: AppTheme.spacingM),
                              const SkeletonLoader(width: 50, height: 14),
                            ],
                          ),
                        ],
                      ),
                    ),
                    
                    // Button skeleton
                    const SkeletonLoader(
                      width: 60,
                      height: 32,
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),
                  ],
                ),
                
                const SizedBox(height: AppTheme.spacingM),
                
                // Working hours skeleton
                const SkeletonLoader(
                  width: double.infinity,
                  height: 40,
                  borderRadius: BorderRadius.all(Radius.circular(8)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Skeleton loader for the entire list
class DoctorsListSkeleton extends StatelessWidget {
  const DoctorsListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: 5, // Show 5 skeleton cards
      itemBuilder: (context, index) {
        return const DoctorCardSkeleton();
      },
    );
  }
}

/// Empty state widget for when no doctors are found
class EmptyDoctorsState extends StatelessWidget {
  const EmptyDoctorsState({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(32),
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.local_hospital,
              size: 80,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 24),
            Text(
              'No doctors found',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try changing your city or adjusting your filters',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
