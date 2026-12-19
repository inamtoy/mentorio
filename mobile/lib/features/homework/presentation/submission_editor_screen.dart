import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/glass/glass_backdrop.dart';
import '../../../core/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/async_states.dart';
import '../../../core/widgets/form_widgets.dart';
import '../../../core/widgets/glass_dialog.dart';
import '../../../core/widgets/glass_page.dart';
import '../../student/data/student_providers.dart';
import '../data/homework_repository.dart';
import '../domain/homework.dart';
import 'draft_files.dart';
import 'submission_draft.dart';

/// Write or change the answer to one assignment: text and up to five files.
/// A full page rather than a sheet, so a long answer has room and nothing
/// is lost to an accidental swipe; leaving with changes asks first.
class SubmissionEditorScreen extends ConsumerStatefulWidget {
  const SubmissionEditorScreen({super.key, required this.assignmentId});
  final String assignmentId;

  @override
  ConsumerState<SubmissionEditorScreen> createState() => _SubmissionEditorScreenState();
}

class _SubmissionEditorScreenState extends ConsumerState<SubmissionEditorScreen> {
  SubmissionDraft? _draft;
  final _text = TextEditingController();
  bool _showEmptyError = false;

  @override
  void dispose() {
    _draft?.dispose();
    _text.dispose();
    super.dispose();
  }

  SubmissionDraft? _ensureDraft(HomeworkItem item) {
    if (_draft != null) return _draft;
    final user = ref.read(currentUserProvider);
    if (user == null) return null;
    _draft = SubmissionDraft(
      repository: ref.read(homeworkRepositoryProvider),
      organization: item.assignment.organization.isNotEmpty ? item.assignment.organization : user.organizationId,
      assignmentId: item.assignment.id,
      existing: item.submission,
    );
    _text.text = _draft!.text;
    return _draft;
  }

  Future<void> _send(SubmissionDraft draft) async {
    FocusScope.of(context).unfocus();
    if (draft.validate() == DraftProblem.empty) {
      setState(() => _showEmptyError = true);
      return;
    }
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final saved = await draft.send();
    if (saved == null) return;
    ref.invalidate(studentHomeworkProvider);
    messenger.showSnackBar(SnackBar(content: Text(draft.existing == null ? l.hwSent : l.hwUpdated)));
    router.pop();
  }

  Future<bool> _confirmLeave() {
    final l = context.l10n;
    return showGlassConfirm(
      context,
      title: l.hwLeaveTitle,
      body: l.hwLeaveBody,
      confirmLabel: l.hwLeaveConfirm,
      destructive: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final items = ref.watch(studentHomeworkProvider).value?.data;
    final item = items?.where((i) => i.assignment.id == widget.assignmentId).firstOrNull;
    final draft = item == null ? null : _ensureDraft(item);

    if (item == null || draft == null || !item.canEdit) {
      return GlassBackdrop(
        child: GlassPage(
          title: l.hwSubmitAction,
          showBack: true,
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: items == null
                    ? const CircularProgressIndicator()
                    : EmptyState(icon: Icons.lock_outline_rounded, title: l.hwCannotEdit),
              ),
            ),
          ],
        ),
      );
    }

    return ListenableBuilder(
      listenable: draft,
      builder: (context, _) => PopScope(
        canPop: !draft.isDirty && !draft.sending,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop || draft.sending) return;
          final router = GoRouter.of(context);
          if (await _confirmLeave()) router.pop();
        },
        child: GlassBackdrop(
          child: GlassPage(
            title: draft.existing == null ? l.hwSubmitAction : l.hwEditAction,
            showBack: true,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Space.page),
                sliver: SliverList.list(
                  children: [
                    Text(item.assignment.title, style: context.text.titleMedium),
                    const SizedBox(height: Space.lg),
                    TextField(
                      controller: _text,
                      enabled: !draft.sending,
                      minLines: 6,
                      maxLines: 16,
                      maxLength: 10000,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: l.hwAnswerLabel,
                        hintText: l.hwAnswerHint,
                        alignLabelWithHint: true,
                        errorText: _showEmptyError && draft.validate() == DraftProblem.empty ? l.hwAnswerEmpty : null,
                      ),
                      onChanged: (v) {
                        draft.setText(v);
                        if (_showEmptyError) setState(() {});
                      },
                    ),
                    const SizedBox(height: Space.md),
                    DraftFilesSection(draft: draft, busy: draft.sending),
                    if (draft.error != null) ...[
                      const SizedBox(height: Space.sm),
                      FormErrorBanner('${describeError(l, draft.error!)} ${l.hwDraftKept}'),
                    ],
                    const SizedBox(height: Space.lg),
                    BusyButton(
                      label: draft.existing == null ? l.hwSendButton : l.save,
                      busy: draft.sending,
                      onPressed: () => _send(draft),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
