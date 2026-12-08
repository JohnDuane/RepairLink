import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:repairlink/auth/registration/reg4.dart';
import 'package:repairlink/auth/registration/reg_widgets.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/service/services.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';

/// Step 3: "Why are you using this app?" Saves the Firestore profile.
///
/// Leave the names empty when coming from Google sign-in (or from an
/// unfinished signup): they are filled from the account's display name.
class RegRole extends StatefulWidget {
  final String firstName;
  final String middleName;
  final String lastName;

  const RegRole({
    super.key,
    this.firstName = '',
    this.middleName = '',
    this.lastName = '',
  });

  @override
  State<RegRole> createState() => _RegRoleState();
}

class _RegRoleState extends State<RegRole> {
  final _services = Services();

  late String _first;
  late String _middle;
  late String _last;

  String? _selectedRole; // 'Customer', 'Technician' or 'Shop'
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    if (widget.firstName.isEmpty && widget.lastName.isEmpty) {
      final name = splitName(FirebaseAuth.instance.currentUser?.displayName);
      _first = name.first;
      _middle = name.middle;
      _last = name.last;
    } else {
      _first = widget.firstName;
      _middle = widget.middleName;
      _last = widget.lastName;
    }
  }

  Future<void> _save() async {
    final role = _selectedRole;
    if (role == null) {
      showAppSnack(context, 'Choose how you will use RepairLink.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      showAppSnack(context, 'Your session expired. Sign in again.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _services.addUser(
        uid: user.uid,
        firstName: _first,
        middleName: _middle,
        lastName: _last,
        email: user.email ?? '',
        role: role,
      );

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => RegDone(role: role)),
      );
    } catch (e) {
      debugPrint('Save profile error: $e');
      showAppSnack(context, 'Could not save your account. Try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _roleCard({
    required String role,
    required IconData icon,
    required String title,
    required String description,
  }) {
    final selected = _selectedRole == role;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _selectedRole = role),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected
                ? Colors.teal.withValues(alpha: 0.15)
                : AppColors.cardAlt,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? Colors.teal : Colors.white24,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 32,
                color: selected ? Colors.teal : Colors.white70,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected) const Icon(Icons.check_circle, color: Colors.teal),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // The account already exists at this point, so going back is disabled.
    return PopScope(
      canPop: false,
      child: RegScaffold(
        step: 2,
        child: Column(
          children: [
            const RegHeading(
              title: 'Why are you using this app?',
              subtitle: 'Choose the option that fits you best.',
            ),
            _roleCard(
              role: 'Customer',
              icon: Icons.person_search_outlined,
              title: 'Customer',
              description: "I'm finding technicians",
            ),
            _roleCard(
              role: 'Technician',
              icon: Icons.build_outlined,
              title: 'Independent mechanic',
              description: 'I repair devices on my own',
            ),
            _roleCard(
              role: 'Shop',
              icon: Icons.storefront_outlined,
              title: 'Tech shop',
              description: 'I run a repair shop',
            ),
            const SizedBox(height: 12),
            AppPrimaryButton(
              label: 'Continue',
              onPressed: _save,
              isLoading: _isLoading,
            ),
          ],
        ),
      ),
    );
  }
}