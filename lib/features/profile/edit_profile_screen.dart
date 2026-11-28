import 'package:flutter/material.dart';
import 'package:run_to_claim/core/theme/app_theme.dart';
import 'package:run_to_claim/core/widgets/state_views.dart';
import 'package:run_to_claim/data/services/auth_service.dart';
import 'package:run_to_claim/data/services/avatar_service.dart';
import 'package:run_to_claim/data/services/preferences_service.dart';
import 'package:run_to_claim/data/services/session_service.dart';
import 'package:run_to_claim/features/profile/edit_profile_controller.dart';
import 'package:run_to_claim/features/profile/edit_profile_sections.dart';
import 'package:run_to_claim/features/profile/editable_avatar.dart';

/// Edits the runner's public identity. Text and color wait for Save; photos
/// and running preferences apply as soon as they're changed.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, this.authService, this.avatarService});

  final AuthService? authService;
  final AvatarService? avatarService;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _basicInfoKey = GlobalKey();
  late final EditProfileController _controller =
      EditProfileController(authService: widget.authService);

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Save lives in the top bar, so a failed field can be off-screen.
  void _revealErrors() {
    final context = _basicInfoKey.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        alignment: 0.1,
        duration: const Duration(milliseconds: 250),
      );
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      _revealErrors();
      return;
    }
    final saved = await _controller.save();
    if (!mounted) return;
    if (saved) {
      showAppSnackBar(context, 'Profile saved');
      Navigator.pop(context, true);
    } else if (_controller.usernameRejection != null) {
      _formKey.currentState!.validate();
      _revealErrors();
    } else if (_controller.saveError != null) {
      showAppSnackBar(context, _controller.saveError!, isError: true);
    }
  }

  Future<void> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text('Your edits haven\'t been saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            key: const Key('discard_changes'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Discard',
              style: TextStyle(color: Theme.of(ctx).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final merged = Listenable.merge([
      _controller,
      SessionService.instance,
      PreferencesService.instance,
    ]);
    return Theme(
      data: AppTheme.dark,
      child: ListenableBuilder(
        listenable: merged,
        builder: (context, _) {
          final c = _controller;
          return PopScope(
            canPop: !c.isDirty && !c.saving,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop && !c.saving) _confirmDiscard();
            },
            child: Scaffold(
              appBar: _EditProfileBar(controller: c, onSave: _save),
              body: SafeArea(child: _body(c)),
            ),
          );
        },
      ),
    );
  }

  Widget _body(EditProfileController c) {
    if (c.loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppTheme.lime));
    }
    if (c.loadError != null) {
      return ErrorStateView(message: c.loadError!, onRetry: c.load);
    }
    final user = SessionService.instance.user ?? c.profile!;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: EditableProfileAvatar(
                    user: user,
                    radius: 54,
                    color: AppTheme.fromHex(c.colorHex),
                    name: c.displayName,
                    avatarService: widget.avatarService,
                    showChangeButton: true,
                  ),
                ),
                const SizedBox(height: 12),
                BasicInfoCard(key: _basicInfoKey, controller: c),
                const SizedBox(height: 14),
                AppearanceCard(controller: c),
                const SizedBox(height: 14),
                RunningPreferencesCard(
                    preferences: PreferencesService.instance),
                const AccountActions(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EditProfileBar extends StatelessWidget implements PreferredSizeWidget {
  const _EditProfileBar({required this.controller, required this.onSave});

  final EditProfileController controller;
  final VoidCallback onSave;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      leading: IconButton(
        tooltip: 'Back',
        icon: const Icon(Icons.arrow_back),
        onPressed: () => Navigator.maybePop(context),
      ),
      title: const Text(
        'Edit Profile',
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: controller.saving
              ? const Padding(
                  padding: EdgeInsets.all(14),
                  child: SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.lime,
                      semanticsLabel: 'Saving',
                    ),
                  ),
                )
              : TextButton(
                  key: const Key('save_profile'),
                  onPressed: controller.canSave ? onSave : null,
                  child: const Text('Save'),
                ),
        ),
      ],
    );
  }
}
