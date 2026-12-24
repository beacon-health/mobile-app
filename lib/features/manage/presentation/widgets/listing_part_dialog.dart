import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/widgets/content_width.dart';
import 'package:beacon_app/core/widgets/dialog_text_field.dart';
import 'package:beacon_app/features/manage/data/listing_repository.dart';
import 'package:beacon_app/features/manage/domain/listing.dart';
import 'package:beacon_app/features/manage/domain/listing_input.dart';
import 'package:beacon_app/features/manage/domain/listing_part.dart';
import 'package:beacon_app/features/manage/domain/weekly_hours.dart';
import 'package:beacon_app/features/manage/presentation/listing_text.dart';
import 'package:beacon_app/features/manage/presentation/widgets/answer_choice.dart';
import 'package:beacon_app/features/manage/presentation/widgets/closure_fields.dart';
import 'package:beacon_app/features/manage/presentation/widgets/hours_fields.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Opens the form for one [part] of [listing] and sends what changed for
/// review. True when something was sent, so the caller loads the listing again.
///
/// [closed] opens the status form with "Temporarily closed" already on.
Future<bool> showListingPartDialog(
  BuildContext context, {
  required ManagedListing listing,
  required ListingPart part,
  bool closed = false,
}) async {
  final sent = await showDialog<bool>(
    context: context,
    // A tap beside a half-filled form shouldn't lose it.
    barrierDismissible: false,
    builder: (_) => _ListingPartDialog(
      listing: listing,
      part: part,
      closed: closed,
    ),
  );
  return sent ?? false;
}

/// The name of a part, as its heading and its form's title.
String listingPartLabel(AppLocalizations l10n, ListingPart part) =>
    switch (part) {
      ListingPart.status => l10n.managePartStatus,
      ListingPart.name => l10n.correctionFieldName,
      ListingPart.address => l10n.correctionFieldAddress,
      ListingPart.contact => l10n.managePartContact,
      ListingPart.hours => l10n.cardHours,
      ListingPart.visit => l10n.visitTitle,
      ListingPart.cost => l10n.visitCost,
      ListingPart.audience => l10n.visitGoodToKnow,
      ListingPart.services => l10n.cardServices,
      ListingPart.access => l10n.managePartAccess,
    };

class _ListingPartDialog extends StatefulWidget {
  const _ListingPartDialog({
    required this.listing,
    required this.part,
    required this.closed,
  });

  final ManagedListing listing;
  final ListingPart part;
  final bool closed;

  @override
  State<_ListingPartDialog> createState() => _ListingPartDialogState();
}

class _ListingPartDialogState extends State<_ListingPartDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};

  /// What the form holds, starting from the change already waiting.
  late final Map<ListingField, Object?> _values = {
    for (final field in widget.part.fields) field: widget.listing.draft(field),
  };

  bool _isSending = false;
  bool _hasFailed = false;

  @override
  void initState() {
    super.initState();
    if (widget.closed) {
      _values[ListingField.closure] = {
        'kind': 'temporary',
        'reopens_on': null,
      };
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _controller(String key, Object? initial) =>
      _controllers.putIfAbsent(
        key,
        () => TextEditingController(text: initial as String? ?? ''),
      );

  Object? _addressPart(String key) =>
      (widget.listing.draft(ListingField.address) as Map?)?[key];

  /// Whether a text field still says what it said when the form opened. Such
  /// a value is left alone: an old one may not pass today's checks, and that
  /// shouldn't stop someone changing the field beside it.
  bool _isUntouched(ListingField field) =>
      _controllers[field.key]?.text ==
      (widget.listing.draft(field) as String? ?? '');

  /// Reads the text fields into [_values]; the others write there themselves.
  void _collectText() {
    String text(String key) => _controllers[key]!.text;
    for (final field in widget.part.fields) {
      if (field == ListingField.address) {
        _values[field] = {
          'street': ListingInput.text(text('street')),
          'city': ListingInput.text(text('city')),
          'state': _addressPart('state'),
          'postal_code': text('zip').trim(),
        };
      } else if (_controllers.containsKey(field.key) && !_isUntouched(field)) {
        final typed = ListingInput.text(text(field.key));
        _values[field] = typed == null
            ? null
            : switch (field) {
                ListingField.phone => ListingInput.phone(typed),
                ListingField.website => ListingInput.website(typed),
                _ => typed,
              };
      }
    }
  }

  Future<void> _send() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _collectText();
    final changes = {
      for (final MapEntry(key: field, :value) in _values.entries)
        if (!ListingInput.isSame(field, value, widget.listing.draft(field)))
          field: value,
    };
    final l10n = AppLocalizations.of(context)!;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    void finish(String message, {required bool sent}) {
      navigator.pop(sent);
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }

    if (changes.isEmpty) {
      finish(l10n.manageUnchanged, sent: false);
      return;
    }
    final repository = context.read<ListingRepository>();
    setState(() {
      _isSending = true;
      _hasFailed = false;
    });
    try {
      final result = await repository.submit(widget.listing.id, changes);
      if (!mounted) return;
      // "Unchanged" can still have dropped an edit that was waiting, so the
      // caller loads again whatever the answer.
      finish(
        switch (result) {
          SubmitResult.sent => l10n.manageSent,
          SubmitResult.unchanged => l10n.manageUnchanged,
          SubmitResult.notManager => l10n.manageNotYours,
        },
        sent: true,
      );
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'ListingPartDialog._send',
      );
      if (!mounted) return;
      // The form stays open: what was typed is worth keeping.
      setState(() {
        _isSending = false;
        _hasFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(listingPartLabel(l10n, widget.part)),
      scrollable: true,
      content: SizedBox(
        width: ContentWidth.form,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Room for the first field's label, which sits on its border.
              const SizedBox(height: AppSpacing.sm),
              ..._buildFields(l10n),
              if (_hasFailed)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.manageFailed,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSending ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _isSending ? null : _send,
          child: Text(l10n.manageSend),
        ),
      ],
    );
  }

  List<Widget> _buildFields(AppLocalizations l10n) => switch (widget.part) {
        ListingPart.status => [
            ClosureFields(
              value: ListingText.parseClosure(_values[ListingField.closure]),
              onChanged: (closure) => setState(
                () => _values[ListingField.closure] =
                    ListingText.closureValue(closure),
              ),
            ),
          ],
        ListingPart.address => _buildAddress(l10n),
        ListingPart.hours => [
            HoursFields(
              value: WeeklyHours.parse(_values[ListingField.hours] as String?),
              onChanged: (hours) =>
                  _values[ListingField.hours] = hours.toSource(),
            ),
          ],
        ListingPart.visit => [
            _buildWalkIns(l10n),
            for (final field in widget.part.fields.skip(2)) _buildAnswer(field),
          ],
        _ => [
            for (final field in widget.part.fields)
              if (field.isAnswer)
                _buildAnswer(field)
              else
                _buildText(l10n, field),
          ],
      };

  Widget _buildAnswer(ListingField field) {
    final l10n = AppLocalizations.of(context)!;
    return AnswerChoice<String>(
      question: ListingText.label(l10n, field),
      value: _values[field] as String? ?? 'U',
      options: {
        for (final answer in const ['Y', 'N', 'U'])
          answer: ListingText.answer(l10n, answer),
      },
      onChanged: (answer) => setState(() => _values[field] = answer),
    );
  }

  Widget _buildWalkIns(AppLocalizations l10n) => AnswerChoice<WalkInAnswer>(
        question: l10n.manageAskWalkIn,
        value: WalkInAnswer.of(
          _values[ListingField.walkIns],
          _values[ListingField.appointmentOnly],
        ),
        options: {
          WalkInAnswer.yes: l10n.answerYes,
          WalkInAnswer.byAppointment: l10n.answerByAppointment,
          WalkInAnswer.notSure: l10n.answerNotSure,
        },
        onChanged: (answer) => setState(() {
          _values[ListingField.walkIns] = answer.walkIns;
          _values[ListingField.appointmentOnly] = answer.appointmentOnly;
        }),
      );

  Widget _buildText(AppLocalizations l10n, ListingField field) {
    final isLong = (field.maxLength ?? 0) > 200;
    return DialogTextField(
      controller: _controller(field.key, widget.listing.draft(field)),
      label: ListingText.label(l10n, field),
      enabled: !_isSending,
      maxLines: isLong ? 5 : 1,
      maxLength: field == ListingField.name ? 200 : field.maxLength,
      keyboardType: switch (field) {
        ListingField.phone => TextInputType.phone,
        ListingField.website => TextInputType.url,
        _ => null,
      },
      validator: (text) {
        final typed = text?.trim() ?? '';
        if (typed.isNotEmpty && _isUntouched(field)) return null;
        if (typed.isEmpty) {
          return field == ListingField.name ? l10n.manageRequired : null;
        }
        return switch (field) {
          ListingField.phone when ListingInput.phone(typed) == null =>
            l10n.managePhoneInvalid,
          ListingField.website when ListingInput.website(typed) == null =>
            l10n.manageWebsiteInvalid,
          _ => null,
        };
      },
    );
  }

  List<Widget> _buildAddress(AppLocalizations l10n) {
    String? required(String? text) =>
        (text?.trim() ?? '').length < 2 ? l10n.manageRequired : null;
    return [
      DialogTextField(
        controller: _controller('street', _addressPart('street')),
        label: l10n.manageStreet,
        enabled: !_isSending,
        keyboardType: TextInputType.streetAddress,
        validator: required,
      ),
      DialogTextField(
        controller: _controller('city', _addressPart('city')),
        label: l10n.manageCity,
        enabled: !_isSending,
        validator: required,
      ),
      DialogTextField(
        controller: _controller('state', _addressPart('state')),
        label: l10n.manageState,
        enabled: false,
        helper: l10n.manageAddressHint,
      ),
      DialogTextField(
        controller: _controller('zip', _addressPart('postal_code')),
        label: l10n.manageZip,
        enabled: !_isSending,
        keyboardType: TextInputType.number,
        validator: (text) =>
            ListingInput.isZip(text ?? '') ? null : l10n.manageZipInvalid,
      ),
    ];
  }
}
