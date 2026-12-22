import 'package:flutter/material.dart';
import '../screens/calendar/calendar_screen.dart';
import '../screens/diary/diary_screen.dart';
import '../screens/diary/add_episode_screen.dart';
import '../screens/insights/insights_screen.dart';
import '../screens/medication/medication_screen.dart';
import '../screens/water/water_screen.dart';
import '../screens/reports/pdf_export_screen.dart';
import '../screens/emergency/emergency_contact_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/profile/profile_screen.dart';
import 'tools.dart';
import 'editor.dart';

final destinations = <String, (IconData, Widget Function())>{
  'Log episode': (Icons.add_circle_outline, () => const AddEpisodeScreen()),
  'Diary': (
    Icons.menu_book_rounded,
    () => framed('Entries', const DiaryScreen())
  ),
  'Calendar': (
    Icons.calendar_month,
    () => framed('Calendar', const CalendarScreen())
  ),
  'Insights': (Icons.insights, () => const InsightsScreen()),
  'Theme Studio': (Icons.palette_outlined, () => const ThemeStudio()),
  'Quiet mode': (Icons.dark_mode_outlined, () => const Attack()),
  'Emergency': (
    Icons.phone_in_talk_outlined,
    () => framed('Contact', const EmergencyContactScreen())
  ),
  'Zen Space': (Icons.spa_outlined, () => const Zen()),
  'Weather': (Icons.cloud_outlined, () => const Weather()),
  'Hydration': (Icons.water_drop_outlined, () => const WaterScreen()),
  'Medications': (Icons.medication_outlined, () => const MedicationScreen()),
  'Reports': (
    Icons.picture_as_pdf_outlined,
    () => framed('Reports', const PdfExportScreen())
  ),
  'Profile': (Icons.person_outline, () => const ProfileScreen()),
  'Settings': (Icons.settings_outlined, () => const SettingsScreen()),
};
void go(BuildContext context, String name) =>
    open(context, destinations[name]!.$2());
