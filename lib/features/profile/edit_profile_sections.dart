import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:run_to_claim/core/theme/app_theme.dart';
import 'package:run_to_claim/core/widgets/app_text_field.dart';
import 'package:run_to_claim/core/widgets/section_card.dart';
import 'package:run_to_claim/core/widgets/state_views.dart';
import 'package:run_to_claim/data/models/run_preferences.dart';
import 'package:run_to_claim/data/services/preferences_service.dart';
import 'package:run_to_claim/features/profile/color_swatch_row.dart';
import 'package:run_to_claim/features/profile/edit_profile_controller.dart';

class BasicInfoCard extends StatelessWidget {
  const BasicInfoCard({super.key, required this.controller});

  final EditProfileController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final enabled = !c.saving;
    return SectionCard(
      title: 'Basic info',
      child: Column(
        children: [
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AppTextField(
                  key: const Key('first_name_field'),
                  controller: c.firstName,
                  label: 'First name',
                  enabled: enabled,
                  maxLength: 50,
                  validator: c.validateFirstName,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.givenName],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppTextField(
                  key: const Key('last_name_field'),
                  controller: c.lastName,
                  label: 'Last name',
                  enabled: enabled,
                  maxLength: 50,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.familyName],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          AppTextField(
            key: const Key('username_field'),
            controller: c.username,
            label: 'Username',
            hint: 'e.g. trailblazer',
            enabled: enabled,
            autocorrect: false,
            maxLength: 32,
            inputFormatters: const [LowerCaseTextFormatter()],
            validator: c.validateUsername,
            textInputAction: TextInputAction.next,
            suffixIcon: _UsernameStatusIcon(status: c.usernameStatus),
            helperText: c.usernameMessage ?? EditProfileController.usernameHint,
          ),
          const SizedBox(height: 16),
          AppTextField(
            key: const Key('city_field'),
            controller: c.city,
            label: 'City',
            hint: 'e.g. Chennai, India',
            enabled: enabled,
            maxLength: 60,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('bio_field'),
            controller: c.bio,
            enabled: enabled,
            maxLength: EditProfileController.bioLimit,
            // Over-long older bios stay intact and show an error instead of
            // being cut off when the runner edits them.
            maxLengthEnforcement: MaxLengthEnforcement.none,
            minLines: 2,
            maxLines: 4,
            validator: c.validateBio,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Bio',
              hintText: 'Conquering Marina Beach one mile at a time.',
              alignLabelWithHint: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _UsernameStatusIcon extends StatelessWidget {
  const _UsernameStatusIcon({required this.status});

  final UsernameStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return switch (status) {
      UsernameStatus.checking => Padding(
          padding: const EdgeInsets.all(14),
          child: SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: scheme.primary,
              semanticsLabel: 'Checking username',
            ),
          ),
        ),
      UsernameStatus.available => const Icon(
          Icons.check_circle_rounded,
          key: Key('username_available'),
          color: AppTheme.neonLime,
          semanticLabel: 'Username available',
        ),
      UsernameStatus.taken => Icon(
          Icons.cancel_rounded,
          key: const Key('username_taken'),
          color: scheme.error,
          semanticLabel: 'Username not available',
        ),
      UsernameStatus.idle => const SizedBox.shrink(),
    };
  }
}

class AppearanceCard extends StatelessWidget {
  const AppearanceCard({super.key, required this.controller});

  final EditProfileController controller;

  void _select(String hex) {
    HapticFeedback.selectionClick();
    controller.selectColor(hex);
  }

  Future<void> _pickCustom(BuildContext context) async {
    final hex = await showCustomColorSheet(
      context,
      initialHex: controller.colorHex,
      premiumNameFor: controller.premiumNameFor,
    );
    if (hex != null) _select(hex);
  }

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Identifier color',
      caption: 'This is how rivals see your bases. Saving a new color '
          'repaints all of them.',
      child: ColorSwatchRow(
        palette: controller.palette,
        selectedHex: controller.colorHex,
        isLocked: controller.isLocked,
        onSelected: _select,
        onCustom: () => _pickCustom(context),
      ),
    );
  }
}

/// Saves each change as it's made, independently of the Save button.
class RunningPreferencesCard extends StatelessWidget {
  const RunningPreferencesCard({super.key, required this.preferences});

  final PreferencesService preferences;

  Future<void> _update(BuildContext context, RunPreferences next) async {
    HapticFeedback.selectionClick();
    final stored = await preferences.update(next);
    if (!stored && context.mounted) {
      showAppSnackBar(context, 'Couldn\'t save that on this device.',
          isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = preferences.value;
    final unit = p.unit.name;
    return SectionCard(
      title: 'Running preferences',
      caption: 'Saved on this device. Run and map screens still show km and '
          'min/km for now.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PreferenceRow(
            label: 'Distance unit',
            child: SegmentedButton<DistanceUnit>(
              key: const Key('unit_toggle'),
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: DistanceUnit.km, label: Text('km')),
                ButtonSegment(value: DistanceUnit.mi, label: Text('mi')),
              ],
              selected: {p.unit},
              onSelectionChanged: (v) =>
                  _update(context, p.copyWith(unit: v.first)),
            ),
          ),
          _PreferenceRow(
            label: 'Pace display',
            child: SegmentedButton<PaceDisplay>(
              key: const Key('pace_toggle'),
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                    value: PaceDisplay.pace, label: Text('min/$unit')),
                ButtonSegment(
                  value: PaceDisplay.speed,
                  label: Text(unit == 'km' ? 'km/h' : 'mph'),
                ),
              ],
              selected: {p.paceDisplay},
              onSelectionChanged: (v) =>
                  _update(context, p.copyWith(paceDisplay: v.first)),
            ),
          ),
          _PreferenceRow(
            label: 'Weekly goal',
            child: _GoalStepper(
              preferences: p,
              onChanged: (km) => _update(context, p.copyWith(weeklyGoalKm: km)),
            ),
          ),
          // Read-only until the API can enforce it: a private setting that
          // doesn't actually hide anything would mislead the runner.
          const _PreferenceRow(
            label: 'Privacy level',
            child: _ComingSoonValue(value: 'Public'),
          ),
        ],
      ),
    );
  }
}

/// Label and control side by side, wrapping onto two lines at large text
/// sizes.
class _PreferenceRow extends StatelessWidget {
  const _PreferenceRow({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 6,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _GoalStepper extends StatelessWidget {
  const _GoalStepper({required this.preferences, required this.onChanged});

  final RunPreferences preferences;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final km = preferences.weeklyGoalKm;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Decrease weekly goal',
          onPressed:
              km > 0 ? () => onChanged(km - RunPreferences.goalStepKm) : null,
          icon: const Icon(Icons.remove_circle_outline),
        ),
        Semantics(
          liveRegion: true,
          label: 'Weekly goal ${preferences.weeklyGoalLabel}',
          excludeSemantics: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 56),
            child: Text(
              preferences.weeklyGoalLabel,
              key: const Key('weekly_goal_value'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Increase weekly goal',
          onPressed: km < RunPreferences.maxWeeklyGoalKm
              ? () => onChanged(km + RunPreferences.goalStepKm)
              : null,
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}

class _ComingSoonValue extends StatelessWidget {
  const _ComingSoonValue({required this.value});

  final String value;

  @override
  Widget build(BuildContext context) {
    return Text(
      '$value · coming soon',
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontSize: 13,
      ),
    );
  }
}

/// Muted account rows. None of these has an API route yet, so each says so
/// rather than pretending to work.
class AccountActions extends StatelessWidget {
  const AccountActions({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(color: scheme.outline, height: 32),
        _AccountRow(
          label: 'Change Password',
          color: scheme.onSurfaceVariant,
          unavailable: 'Changing your password isn\'t available yet.',
        ),
        _AccountRow(
          label: 'Connected Apps',
          color: scheme.onSurfaceVariant,
          unavailable: 'Connected apps aren\'t available yet.',
        ),
        _AccountRow(
          label: 'Delete Account',
          color: scheme.error,
          unavailable: 'Deleting your account from the app isn\'t available '
              'yet.',
        ),
      ],
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({
    required this.label,
    required this.color,
    required this.unavailable,
  });

  final String label;
  final Color color;
  final String unavailable;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      minTileHeight: 48,
      title: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: const _ComingSoonLabel(),
      onTap: () => showAppSnackBar(context, unavailable),
    );
  }
}

class _ComingSoonLabel extends StatelessWidget {
  const _ComingSoonLabel();

  @override
  Widget build(BuildContext context) {
    return Text(
      'Coming soon',
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontSize: 12,
      ),
    );
  }
}
