import 'package:flutter/material.dart';
import 'package:repairlink/components/business_fields.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/posted_business_editor.dart';
import 'package:repairlink/service/business_service.dart';
import 'package:repairlink/views/provider/technician/profile/servicearea.dart';

/// Technician "Services and rates": edits the posted photo, name,
/// specialties, description, warranty and availability.
class TechnicianServicesRates extends StatelessWidget {
  const TechnicianServicesRates({super.key});

  @override
  Widget build(BuildContext context) {
    return PostedBusinessEditor(
      title: 'Services and rates',
      saveLabel: 'Save changes',
      fields: (profile) => BusinessDetailsFields(profile: profile),
      validate: (profile) => profile.detailsError(),
      onSave: BusinessService().updateDetails,
      footer: AppOutlinedButton(
        label: 'Want to change the business location?',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ServiceAreaPage()),
        ),
      ),
    );
  }
}