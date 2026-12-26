import 'package:material_ui/material_ui.dart';
import '../models/category.dart';
import '../theme/app_colors.dart';

/// Core medicine categories shown on Home and in Search filters.
const List<MedicineCategory> sampleCategories = [
  MedicineCategory(
    id: 'pain_relief',
    name: 'Pain Relief',
    subtitle: 'Fever, aches & inflammation',
    icon: Icons.healing_rounded,
    tintColor: AppColors.secondary,
    iconColor: AppColors.primary,
    itemCount: 18,
  ),
  MedicineCategory(
    id: 'vitamins',
    name: 'Vitamins',
    subtitle: 'Daily immunity & bone health',
    icon: Icons.wb_sunny_rounded,
    tintColor: AppColors.warningContainer,
    iconColor: Color(0xFFD08400),
    itemCount: 24,
  ),
  MedicineCategory(
    id: 'respiratory',
    name: 'Respiratory',
    subtitle: 'Inhalers, allergy & cough care',
    icon: Icons.air_rounded,
    tintColor: AppColors.infoContainer,
    iconColor: Color(0xFF1A84BD),
    itemCount: 14,
  ),
  MedicineCategory(
    id: 'diabetes_care',
    name: 'Diabetes Care',
    subtitle: 'Glucose monitoring & strips',
    icon: Icons.bloodtype_rounded,
    tintColor: AppColors.errorContainer,
    iconColor: AppColors.error,
    itemCount: 16,
  ),
  MedicineCategory(
    id: 'first_aid',
    name: 'First Aid',
    subtitle: 'Antiseptics, bandages & kits',
    icon: Icons.medical_services_rounded,
    tintColor: AppColors.successContainer,
    iconColor: Color(0xFF0E966F),
    itemCount: 21,
  ),
  MedicineCategory(
    id: 'personal_care',
    name: 'Personal Care',
    subtitle: 'Dermatology & gentle hygiene',
    icon: Icons.spa_rounded,
    tintColor: AppColors.surfaceContainer,
    iconColor: AppColors.accent,
    itemCount: 19,
  ),
];
