import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../core/constants/enums.dart';

/// Icon + colour per [PoiCategory] — shared by the map markers/chips and the
/// ward analytics facility directory, so the two never drift apart.
IconData poiCategoryIcon(PoiCategory category) => switch (category) {
      PoiCategory.hospital => Icons.local_hospital,
      PoiCategory.temple => Icons.temple_hindu,
      PoiCategory.school => Icons.school,
      PoiCategory.government => Icons.account_balance,
      PoiCategory.heritage => Icons.museum,
      PoiCategory.park => Icons.park,
      PoiCategory.other => Icons.place,
    };

Color poiCategoryColor(PoiCategory category) => switch (category) {
      PoiCategory.hospital => AppColors.danger,
      PoiCategory.temple => AppColors.crimson,
      PoiCategory.school => const Color(0xFF7C4DFF),
      PoiCategory.government => AppColors.navy,
      PoiCategory.heritage => const Color(0xFF8D6E63),
      PoiCategory.park => AppColors.success,
      PoiCategory.other => const Color(0xFF546E7A),
    };
