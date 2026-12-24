import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/features/manage/domain/weekly_hours.dart';
import 'package:beacon_app/features/manage/presentation/listing_text.dart';
import 'package:beacon_app/features/manage/presentation/widgets/answer_choice.dart';
import 'package:beacon_app/features/map/utils/facility_text.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// A week of opening hours, day by day.
class HoursFields extends StatefulWidget {
  const HoursFields({
    super.key,
    required this.value,
    required this.submitted,
    required this.onChanged,
  });

  final WeeklyHours value;

  /// What Beacon has. A day it doesn't know can go back to unanswered.
  final WeeklyHours submitted;
  final ValueChanged<WeeklyHours> onChanged;

  @override
  State<HoursFields> createState() => _HoursFieldsState();
}

class _HoursFieldsState extends State<HoursFields> {
  static const _usual = ('09:00', '17:00');
  static const _afternoon = ('13:00', '17:00');
  static const _friday = 4;

  late WeeklyHours _week = widget.value;
  late final List<TextEditingController> _notes = [
    for (final day in _week.days) TextEditingController(text: day.note),
  ];

  @override
  void dispose() {
    for (final note in _notes) {
      note.dispose();
    }
    super.dispose();
  }

  void _setDay(int index, DayHours day) {
    setState(() => _week = _week.withDay(index, day));
    widget.onChanged(_week);
  }

  void _setState(int index, DayState state) {
    final day = _week.days[index];
    _setDay(
      index,
      day.copyWith(
        state: state,
        ranges: state != DayState.open
            ? const []
            : day.ranges.isEmpty
                ? const [_usual]
                : null,
      ),
    );
  }

  /// Undoes an answer about a day that had none.
  void _clearDay(int index) {
    final day = widget.submitted.days[index];
    _notes[index].text = day.note ?? '';
    _setDay(index, day);
  }

  void _copyMonday() {
    final monday = _week.days.first;
    setState(() {
      for (var day = 1; day <= _friday; day++) {
        _week = _week.withDay(day, monday);
        _notes[day].text = monday.note ?? '';
      }
    });
    widget.onChanged(_week);
  }

  Future<void> _pickTime(int index, int range, {required bool opens}) async {
    final (from, to) = _week.days[index].ranges[range];
    final [hour, minute] = (opens ? from : to).split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.parse(hour), minute: int.parse(minute)),
    );
    if (picked == null || !mounted) return;
    final time = '${'${picked.hour}'.padLeft(2, '0')}:'
        '${'${picked.minute}'.padLeft(2, '0')}';
    final day = _week.days[index];
    _setDay(
      index,
      day.copyWith(
        ranges: [...day.ranges]..[range] = opens ? (time, to) : (from, time),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, day) in _week.days.indexed) ...[
          if (index > 0) const Divider(height: AppSpacing.xl),
          _buildDay(l10n, index, day),
          if (index == 0 && day.state != DayState.unknown)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: _copyMonday,
                child: Text(l10n.manageHoursCopy),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildDay(AppLocalizations l10n, int index, DayHours day) {
    final name = ListingText.weekday(l10n, index);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnswerChoice<DayState>(
          question: name,
          value: day.state,
          options: {
            DayState.open: l10n.statusOpen,
            DayState.closed: l10n.statusClosed,
          },
          onChanged: (state) => _setState(index, state),
          onCleared: widget.submitted.days[index].state == DayState.unknown
              ? () => _clearDay(index)
              : null,
        ),
        for (final (position, range) in day.ranges.indexed)
          _buildRange(l10n, name, index, position, range),
        if (day.state == DayState.open &&
            day.ranges.length < WeeklyHours.maxRanges)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Tooltip(
              message: l10n.manageHoursAddOn(name),
              child: TextButton.icon(
                icon: const Icon(Icons.add, size: AppIconSize.md),
                label: Text(l10n.manageHoursAdd),
                onPressed: () => _setDay(
                    index, day.copyWith(ranges: [...day.ranges, _afternoon])),
              ),
            ),
          ),
        if (day.state != DayState.unknown || day.note != null)
          TextFormField(
            controller: _notes[index],
            maxLength: WeeklyHours.maxNote,
            decoration: InputDecoration(
              labelText: l10n.manageHoursNote,
              isDense: true,
              counterText: '',
            ),
            style: Theme.of(context).textTheme.bodyMedium,
            onChanged: (note) => _setDay(
              index,
              // As it will be read back, so an untouched day still compares
              // equal.
              _week.days[index]
                  .copyWith(note: () => WeeklyHours.cleanNote(note)),
            ),
          ),
      ],
    );
  }

  Widget _buildRange(
    AppLocalizations l10n,
    String day,
    int index,
    int position,
    (String, String) range,
  ) {
    Widget time(String label, String value, {required bool opens}) => Tooltip(
          message: label,
          child: OutlinedButton(
            onPressed: () => _pickTime(index, position, opens: opens),
            child: Text(FacilityText.time(l10n, value)),
          ),
        );
    final ranges = _week.days[index].ranges;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          time(l10n.manageHoursOpens(day), range.$1, opens: true),
          const Text('-'),
          time(l10n.manageHoursCloses(day), range.$2, opens: false),
          if (ranges.length > 1)
            IconButton(
              icon: const Icon(Icons.close),
              tooltip:
                  l10n.manageHoursRemove(day, ListingText.range(l10n, range)),
              onPressed: () => _setDay(
                index,
                _week.days[index]
                    .copyWith(ranges: [...ranges]..removeAt(position)),
              ),
            ),
        ],
      ),
    );
  }
}
