import 'dart:async';

import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/widgets/empty_state.dart';
import 'package:beacon_app/features/manage/presentation/widgets/manage_card.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Loads what a manager's or the Beacon team's page shows: a spinner first,
/// then the page, or a way to try again. Loading again keeps the page up.
class ManageLoader<T> extends StatefulWidget {
  const ManageLoader({
    super.key,
    required this.load,
    required this.failedTitle,
    required this.errorContext,
    required this.builder,
    this.footer,
  });

  final Future<T> Function() load;

  /// "Couldn't load …"
  final String failedTitle;

  /// Names the page in an error report.
  final String errorContext;

  /// Builds the page's sections. Call [reload] after changing something.
  final List<Widget> Function(
    BuildContext context,
    T data,
    Future<void> Function() reload,
  ) builder;

  /// Stays at the bottom of the page, below what scrolls. Large text would
  /// leave no room above it, so there it comes last in the page instead. Null
  /// for nothing.
  final Widget? Function(
    BuildContext context,
    T data,
    Future<void> Function() reload,
  )? footer;

  @override
  State<ManageLoader<T>> createState() => _ManageLoaderState<T>();
}

class _ManageLoaderState<T> extends State<ManageLoader<T>> {
  T? _data;
  bool _isLoading = true;
  bool _hasFailed = false;

  /// Counts loads, so that a slow one can't overwrite a later one.
  int _latest = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final load = ++_latest;
    try {
      final data = await widget.load();
      if (!mounted || load != _latest) return;
      setState(() {
        _data = data;
        _isLoading = false;
        _hasFailed = false;
      });
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: widget.errorContext,
      );
      if (!mounted || load != _latest) return;
      setState(() {
        _isLoading = false;
        _hasFailed = true;
      });
    }
  }

  void _retry() {
    setState(() => _isLoading = true);
    unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_hasFailed) {
      final l10n = AppLocalizations.of(context)!;
      return ManageMessage(
        icon: Icons.cloud_off_outlined,
        title: widget.failedTitle,
        message: l10n.commonCheckConnection,
        action: FilledButton(onPressed: _retry, child: Text(l10n.mapRetry)),
      );
    }
    final footer = widget.footer?.call(context, _data as T, _load);
    final isPinned = !hasLargeText(context);
    final page = RefreshIndicator(
      onRefresh: _load,
      // Clear of an iPhone Duo's strip, at the side of the closed phone.
      child: SafeArea(
        top: false,
        bottom: false,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            ...widget.builder(context, _data as T, _load),
            if (footer != null && !isPinned) footer,
          ],
        ),
      ),
    );
    return Column(
      children: [
        Expanded(child: page),
        if (footer != null && isPinned) footer,
      ],
    );
  }
}

/// An [EmptyState] in the middle of a page, which scrolls when large text
/// makes it taller than the screen.
class ManageMessage extends StatelessWidget {
  const ManageMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: icon,
            title: title,
            message: message,
            action: action,
          ),
        ),
      );
}
