import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/format/formats.dart';
import '../../../core/glass/glass_backdrop.dart';
import '../../../core/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/async_states.dart';
import '../../../core/widgets/form_widgets.dart';
import '../../../core/widgets/glass_dialog.dart';
import '../../../core/widgets/glass_page.dart';
import '../../homework/data/homework_repository.dart';
import '../../homework/domain/homework.dart';
import '../../homework/presentation/attachment_tile.dart';
import '../../homework/presentation/draft_files.dart';
import '../../homework/presentation/homework_detail_screen.dart' show FactRow, InfoPanel;
import '../data/teacher_providers.dart';
import '../data/teacher_repository.dart';
import '../domain/roster.dart';
import 'assignment_draft.dart';

Future<void> _quietly(Future<void> Function() f) async {
  try {
    await f();
  } on Object {
    // Shown on the page.
  }
}

Future<void> _reloadHomework(WidgetRef ref) => _quietly(() async {
  ref.invalidate(myTeachingGroupsProvider);
  await ref.read(myTeachingGroupsProvider.future);
  ref.invalidate(teacherHomeworkProvider);
  await ref.read(teacherHomeworkProvider.future);
});

enum _Filter { toGrade, all }

/// Teacher Homework tab: assignments of their groups, the ones with work
/// to grade first; a button to set a new one.
class TeacherHomeworkScreen extends ConsumerStatefulWidget {
  const TeacherHomeworkScreen({super.key});

  @override
  ConsumerState<TeacherHomeworkScreen> createState() => _TeacherHomeworkScreenState();
}

class _TeacherHomeworkScreenState extends ConsumerState<TeacherHomeworkScreen> {
  _Filter _filter = _Filter.toGrade;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final value = ref.watch(teacherHomeworkProvider);
    final all = value.value?.data ?? const <TeacherAssignment>[];
    final toGrade = all.where((a) => a.ungraded > 0).length;

    return GlassPage(
      title: l.navHomework,
      onRefresh: () => _reloadHomework(ref),
      actions: [
        IconButton(
          tooltip: l.thwNew,
          icon: const Icon(Icons.add_rounded),
          onPressed: () => context.push('/teacher/homework/new'),
        ),
      ],
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.md),
          sliver: SliverToBoxAdapter(
            child: SegmentedButton<_Filter>(
              showSelectedIcon: false,
              expandedInsets: EdgeInsets.zero,
              segments: [
                ButtonSegment(
                  value: _Filter.toGrade,
                  label: Text(toGrade == 0 ? l.thwFilterToGrade : '${l.thwFilterToGrade} · $toGrade'),
                ),
                ButtonSegment(value: _Filter.all, label: Text(l.thwFilterAll)),
              ],
              selected: {_filter},
              onSelectionChanged: (v) => setState(() => _filter = v.first),
            ),
          ),
        ),
        ...snapshotSlivers(
          context,
          value,
          onRetry: () => ref.invalidate(teacherHomeworkProvider),
          data: (items) {
            final shown = _filter == _Filter.all ? items : items.where((a) => a.ungraded > 0).toList();
            if (shown.isEmpty) {
              return [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: EmptyState(
                      icon: _filter == _Filter.all ? Icons.assignment_outlined : Icons.task_alt_rounded,
                      title: _filter == _Filter.all ? l.thwEmpty : l.thwNothingToGrade,
                      action: FilledButton.icon(
                        onPressed: () => context.push('/teacher/homework/new'),
                        icon: const Icon(Icons.add_rounded),
                        label: Text(l.thwNew),
                      ),
                    ),
                  ),
                ),
              ];
            }
            return [
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Space.lg),
                sliver: SliverList.separated(
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => const SizedBox(height: Space.md),
                  itemBuilder: (context, i) => _AssignmentCard(
                    item: shown[i],
                    onTap: () => context.push('/teacher/homework/${shown[i].assignment.id}'),
                  ),
                ),
              ),
            ];
          },
        ),
      ],
    );
  }
}

class _AssignmentCard extends StatelessWidget {
  const _AssignmentCard({required this.item, required this.onTap});
  final TeacherAssignment item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final a = item.assignment;
    final muted = context.colors.onSurfaceVariant;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Space.lg),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.title, style: context.text.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                    Text(a.groupName, style: context.text.bodyMedium?.copyWith(color: muted)),
                    const SizedBox(height: Space.sm),
                    Wrap(
                      spacing: Space.sm,
                      runSpacing: Space.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (item.ungraded > 0)
                          StatusChip(
                            label: l.thwToGrade(item.ungraded),
                            color: context.status.warning,
                            icon: Icons.rate_review_outlined,
                          )
                        else if (item.submissions.isNotEmpty)
                          StatusChip(label: l.thwAllGraded, color: context.status.success, icon: Icons.check_rounded),
                        if (!a.isActive) StatusChip(label: l.hwClosed, color: context.status.neutral),
                        Text(
                          '${l.hwDue(formatIsoDate(a.dueDate))} · ${l.thwHandedIn(item.submissions.length)}',
                          style: context.text.bodySmall?.copyWith(color: muted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// One assignment: the task, and every student of the group with their
/// hand-in (or that they haven't handed in yet).
class TeacherAssignmentScreen extends ConsumerWidget {
  const TeacherAssignmentScreen({super.key, required this.assignmentId});
  final String assignmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final value = ref.watch(teacherHomeworkProvider);
    final item = value.value?.data.where((a) => a.assignment.id == assignmentId).firstOrNull;
    final roster = item == null ? null : ref.watch(rosterProvider(item.assignment.group));

    return GlassBackdrop(
      child: GlassPage(
        title: l.hwDetailTitle,
        showBack: true,
        onRefresh: () => _quietly(() async {
          await _reloadHomework(ref);
          if (item != null) {
            ref.invalidate(rosterProvider(item.assignment.group));
            await ref.read(rosterProvider(item.assignment.group).future);
          }
        }),
        slivers: snapshotSlivers(
          context,
          value,
          onRetry: () => ref.invalidate(teacherHomeworkProvider),
          data: (_) {
            if (item == null) {
              return [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: EmptyState(icon: Icons.search_off_rounded, title: l.hwNotFound),
                  ),
                ),
              ];
            }
            final a = item.assignment;
            final members = roster?.value?.data ?? const <RosterMember>[];
            final byStudent = {for (final s in item.submissions) s.studentProfile: s};
            // Everyone in the group, plus anyone who handed in and has since
            // left it; ungraded first, then not handed in, then graded.
            final rows = <(String name, Submission? s)>[
              for (final m in members) (m.name, byStudent[m.studentProfile]),
              for (final s in item.submissions)
                if (!members.any((m) => m.studentProfile == s.studentProfile)) (s.studentName, s),
            ];
            int rank(Submission? s) => s == null ? 1 : (s.isGraded ? 2 : 0);
            rows.sort((x, y) {
              final r = rank(x.$2).compareTo(rank(y.$2));
              return r != 0 ? r : x.$1.toLowerCase().compareTo(y.$1.toLowerCase());
            });

            return [
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Space.lg),
                sliver: SliverToBoxAdapter(
                  child: InfoPanel(
                    children: [
                      Text(a.title, style: context.text.titleLarge),
                      const SizedBox(height: Space.xs),
                      Text(
                        a.groupName,
                        style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
                      ),
                      const SizedBox(height: Space.md),
                      FactRow(icon: Icons.event_rounded, text: l.hwDue(formatIsoDate(a.dueDate))),
                      FactRow(icon: Icons.star_outline_rounded, text: l.hwMaxScore(a.maxScore)),
                      if (a.description != null) ...[
                        const Divider(height: Space.xl),
                        SelectableText(a.description!, style: context.text.bodyLarge),
                      ],
                      if (a.attachments.isNotEmpty) ...[
                        const SizedBox(height: Space.lg),
                        for (final f in a.attachments)
                          Padding(
                            padding: const EdgeInsets.only(bottom: Space.sm),
                            child: AttachmentTile(attachment: f),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SectionHeader(
                  '${l.thwSubmissions} · ${item.submissions.length}/${members.isEmpty ? item.submissions.length : rows.length}',
                ),
              ),
              if (roster != null && roster.value == null && roster.isLoading)
                const SkeletonList(count: 4, itemHeight: 64)
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.lg),
                  sliver: SliverList.separated(
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => const SizedBox(height: Space.sm),
                    itemBuilder: (context, i) => _SubmissionRow(
                      name: rows[i].$1,
                      submission: rows[i].$2,
                      maxScore: a.maxScore,
                      onTap: rows[i].$2 == null
                          ? null
                          : () => context.push('/teacher/homework/$assignmentId/grade/${rows[i].$2!.id}'),
                    ),
                  ),
                ),
            ];
          },
        ),
      ),
    );
  }
}

class _SubmissionRow extends StatelessWidget {
  const _SubmissionRow({required this.name, required this.submission, required this.maxScore, required this.onTap});
  final String name;
  final Submission? submission;
  final int maxScore;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = submission;
    final muted = context.colors.onSurfaceVariant;
    final Widget trailing = s == null
        ? StatusChip(label: l.thwNotHandedIn, color: context.status.neutral)
        : s.isGraded
        ? Text('${s.score} / $maxScore', style: context.text.titleMedium?.copyWith(color: context.status.success))
        : StatusChip(label: l.thwNeedsGrade, color: context.status.warning);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(name, style: context.text.bodyLarge),
                      if (s?.submittedAt != null)
                        Text(
                          [formatDateTime(toTashkent(s!.submittedAt!)), if (s.isLate) l.hwLate].join(' · '),
                          style: context.text.bodySmall?.copyWith(color: s.isLate ? context.status.warning : muted),
                        ),
                    ],
                  ),
                ),
                trailing,
                if (onTap != null) Icon(Icons.chevron_right_rounded, color: muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Grade one hand-in: read the answer and files, set a score and feedback.
class GradeScreen extends ConsumerStatefulWidget {
  const GradeScreen({super.key, required this.assignmentId, required this.submissionId});
  final String assignmentId;
  final String submissionId;

  @override
  ConsumerState<GradeScreen> createState() => _GradeScreenState();
}

class _GradeScreenState extends ConsumerState<GradeScreen> {
  final _score = TextEditingController();
  final _feedback = TextEditingController();
  bool _initialised = false;
  bool _saving = false;
  bool _showErrors = false;
  Object? _error;
  String _initialScore = '';
  String _initialFeedback = '';

  @override
  void dispose() {
    _score.dispose();
    _feedback.dispose();
    super.dispose();
  }

  bool get _dirty => _score.text.trim() != _initialScore || _feedback.text.trim() != _initialFeedback;

  int? _scoreValue(int max) {
    final v = int.tryParse(_score.text.trim());
    return v == null || v < 0 || v > max ? null : v;
  }

  Future<void> _save(Submission s, int max) async {
    FocusScope.of(context).unfocus();
    final score = _scoreValue(max);
    if (score == null) {
      setState(() => _showErrors = true);
      return;
    }
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(teacherRepositoryProvider).grade(s.id, score: score, feedback: _feedback.text);
      ref.invalidate(teacherHomeworkProvider);
      unawaited(HapticFeedback.mediumImpact());
      messenger.showSnackBar(SnackBar(content: Text(l.gradeSaved)));
      _initialScore = _score.text.trim();
      _initialFeedback = _feedback.text.trim();
      router.pop();
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final item = ref
        .watch(teacherHomeworkProvider)
        .value
        ?.data
        .where((a) => a.assignment.id == widget.assignmentId)
        .firstOrNull;
    final s = item?.submissions.where((x) => x.id == widget.submissionId).firstOrNull;

    if (item == null || s == null) {
      return GlassBackdrop(
        child: GlassPage(
          title: l.gradeTitle,
          showBack: true,
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: item == null && ref.watch(teacherHomeworkProvider).isLoading
                    ? const CircularProgressIndicator()
                    : EmptyState(icon: Icons.search_off_rounded, title: l.hwNotFound),
              ),
            ),
          ],
        ),
      );
    }

    final max = item.assignment.maxScore;
    if (!_initialised) {
      _initialised = true;
      _initialScore = s.score?.toString() ?? '';
      _initialFeedback = s.feedback ?? '';
      _score.text = _initialScore;
      _feedback.text = _initialFeedback;
    }
    final muted = context.colors.onSurfaceVariant;

    return PopScope(
      canPop: !_dirty && !_saving,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || _saving) return;
        final router = GoRouter.of(context);
        final leave = await showGlassConfirm(
          context,
          title: l.gradeLeaveTitle,
          body: l.hwLeaveBody,
          confirmLabel: l.hwLeaveConfirm,
          destructive: true,
        );
        if (leave) {
          _initialScore = _score.text.trim();
          _initialFeedback = _feedback.text.trim();
          router.pop();
        }
      },
      child: GlassBackdrop(
        child: GlassPage(
          title: l.gradeTitle,
          showBack: true,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: Space.lg),
              sliver: SliverList.list(
                children: [
                  InfoPanel(
                    children: [
                      Text(s.studentName, style: context.text.titleLarge),
                      const SizedBox(height: Space.xs),
                      Text(item.assignment.title, style: context.text.bodyMedium?.copyWith(color: muted)),
                      if (s.submittedAt != null) ...[
                        const SizedBox(height: Space.md),
                        FactRow(
                          icon: Icons.schedule_rounded,
                          text: l.hwSubmittedAt(formatDateTime(toTashkent(s.submittedAt!))),
                        ),
                      ],
                      if (s.isLate)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: StatusChip(label: l.hwLate, color: context.status.warning),
                        ),
                      const Divider(height: Space.xl),
                      s.content == null
                          ? Text(l.gradeNoText, style: context.text.bodyMedium?.copyWith(color: muted))
                          : SelectableText(s.content!, style: context.text.bodyLarge),
                      if (s.attachments.isNotEmpty) ...[
                        const SizedBox(height: Space.lg),
                        for (final f in s.attachments)
                          Padding(
                            padding: const EdgeInsets.only(bottom: Space.sm),
                            child: AttachmentTile(attachment: f),
                          ),
                      ],
                    ],
                  ),
                  TextField(
                    controller: _score,
                    enabled: !_saving,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: l.gradeScoreLabel(max),
                      suffixText: '/ $max',
                      errorText: _showErrors && _scoreValue(max) == null ? l.gradeScoreError(max) : null,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: Space.md),
                  TextField(
                    controller: _feedback,
                    enabled: !_saving,
                    minLines: 3,
                    maxLines: 8,
                    maxLength: 2000,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(labelText: l.gradeFeedbackLabel, alignLabelWithHint: true),
                    onChanged: (_) => setState(() {}),
                  ),
                  if (_error != null) ...[const SizedBox(height: Space.sm), FormErrorBanner(describeError(l, _error!))],
                  const SizedBox(height: Space.lg),
                  BusyButton(label: l.gradeSave, busy: _saving, onPressed: () => _save(s, max)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Set a new assignment for one of the teacher's running groups.
class AssignmentCreateScreen extends ConsumerStatefulWidget {
  const AssignmentCreateScreen({super.key});

  @override
  ConsumerState<AssignmentCreateScreen> createState() => _AssignmentCreateScreenState();
}

class _AssignmentCreateScreenState extends ConsumerState<AssignmentCreateScreen> {
  late final AssignmentDraft _draft = AssignmentDraft(
    teacher: ref.read(teacherRepositoryProvider),
    files: ref.read(homeworkRepositoryProvider),
  );
  late final _maxScore = TextEditingController(text: _draft.maxScore);
  bool _showErrors = false;

  @override
  void dispose() {
    _draft.dispose();
    _maxScore.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateTime.parse(tashkentTodayIso());
    final current = _draft.dueDate == null ? today.add(const Duration(days: 7)) : DateTime.parse(_draft.dueDate!);
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked != null) _draft.update((d) => d.dueDate = isoDate(picked));
  }

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    if (_draft.validate().isNotEmpty) {
      setState(() => _showErrors = true);
      return;
    }
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final groups = ref.read(myTeachingGroupsProvider).value?.data ?? const [];
    final group = groups.where((g) => g.id == _draft.group).firstOrNull;
    final org = (group?.organization.isNotEmpty ?? false)
        ? group!.organization
        : ref.read(currentUserProvider)?.organizationId ?? '';
    final created = await _draft.send(organization: org);
    if (created == null) return;
    ref.invalidate(teacherHomeworkProvider);
    messenger.showSnackBar(SnackBar(content: Text(l.thwCreated)));
    router.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final groups = (ref.watch(myTeachingGroupsProvider).value?.data ?? const []).where((g) => g.isRunning).toList();
    if (_draft.group == null && groups.length == 1) _draft.group = groups.first.id;

    return ListenableBuilder(
      listenable: _draft,
      builder: (context, _) {
        final problems = _showErrors ? _draft.validate() : const <AssignmentProblem>{};
        return PopScope(
          canPop: !_draft.isDirty && !_draft.sending,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop || _draft.sending) return;
            final router = GoRouter.of(context);
            final leave = await showGlassConfirm(
              context,
              title: l.thwLeaveTitle,
              body: l.hwLeaveBody,
              confirmLabel: l.hwLeaveConfirm,
              destructive: true,
            );
            if (leave) {
              _draft.update((d) {
                d.title = '';
                d.description = '';
                d.files.clear();
              });
              router.pop();
            }
          },
          child: GlassBackdrop(
            child: GlassPage(
              title: l.thwNew,
              showBack: true,
              slivers: [
                if (groups.isEmpty && ref.watch(myTeachingGroupsProvider).value != null)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: EmptyState(icon: Icons.groups_outlined, title: l.thwNoRunningGroups),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.lg),
                    sliver: SliverList.list(
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: _draft.group,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: l.fieldGroup,
                            errorText: problems.contains(AssignmentProblem.noGroup) ? l.fieldRequired : null,
                          ),
                          items: [
                            for (final g in groups)
                              DropdownMenuItem(
                                value: g.id,
                                child: Text(
                                  g.courseName.isEmpty ? g.name : '${g.name} · ${g.courseName}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: _draft.sending ? null : (v) => _draft.update((d) => d.group = v),
                        ),
                        const SizedBox(height: Space.md),
                        TextField(
                          enabled: !_draft.sending,
                          maxLength: 255,
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: l.fieldTitle,
                            errorText: problems.contains(AssignmentProblem.noTitle) ? l.fieldRequired : null,
                          ),
                          onChanged: (v) => _draft.update((d) => d.title = v),
                        ),
                        const SizedBox(height: Space.sm),
                        TextField(
                          enabled: !_draft.sending,
                          minLines: 4,
                          maxLines: 12,
                          maxLength: 10000,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: InputDecoration(labelText: l.fieldDescription, alignLabelWithHint: true),
                          onChanged: (v) => _draft.update((d) => d.description = v),
                        ),
                        const SizedBox(height: Space.sm),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 3,
                              child: InkWell(
                                onTap: _draft.sending ? null : _pickDate,
                                borderRadius: BorderRadius.circular(Radii.md),
                                child: InputDecorator(
                                  decoration: InputDecoration(
                                    labelText: l.fieldDueDate,
                                    suffixIcon: const Icon(Icons.event_rounded),
                                    errorText: problems.contains(AssignmentProblem.noDueDate) ? l.fieldRequired : null,
                                  ),
                                  child: Text(_draft.dueDate == null ? '—' : formatIsoDate(_draft.dueDate!)),
                                ),
                              ),
                            ),
                            const SizedBox(width: Space.md),
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: _maxScore,
                                enabled: !_draft.sending,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(4),
                                ],
                                decoration: InputDecoration(
                                  labelText: l.fieldMaxScore,
                                  errorText: problems.contains(AssignmentProblem.badMaxScore)
                                      ? l.fieldMaxScoreError(AssignmentDraft.maxScoreLimit)
                                      : null,
                                  errorMaxLines: 2,
                                ),
                                onChanged: (v) => _draft.update((d) => d.maxScore = v),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: Space.lg),
                        DraftFilesSection(draft: _draft, busy: _draft.sending),
                        if (_draft.error != null) ...[
                          const SizedBox(height: Space.sm),
                          FormErrorBanner('${describeError(l, _draft.error!)} ${l.hwDraftKept}'),
                        ],
                        const SizedBox(height: Space.lg),
                        BusyButton(label: l.thwCreateButton, busy: _draft.sending, onPressed: _send),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
