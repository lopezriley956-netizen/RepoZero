enum WeightUnit { kg, lb }

/// The integer always refers to the originally entered unit.
final class Weight {
  Weight(this.thousandths, this.unit) {
    if (thousandths < 0) throw RangeError.value(thousandths);
  }

  factory Weight.parse(String text, WeightUnit unit) {
    final parts = text.split('.');
    if (!RegExp(r'^\d+(\.\d{1,3})?$').hasMatch(text)) {
      throw const FormatException('Expected up to three decimal places');
    }
    final fraction = parts.length == 2 ? parts.last.padRight(3, '0') : '000';
    return Weight(int.parse(parts.first + fraction), unit);
  }

  final int thousandths;
  final WeightUnit unit;

  // 1 lb = 0.45359237 kg. Only round once, at the display boundary.
  String display(WeightUnit target) {
    var value = BigInt.from(thousandths);
    if (target != unit) {
      final pounds = BigInt.from(100000000);
      final kilograms = BigInt.from(45359237);
      final (top, bottom) = target == WeightUnit.kg
          ? (kilograms, pounds)
          : (pounds, kilograms);
      value = (value * top + (bottom >> 1)) ~/ bottom;
    }
    final digits = value.toString().padLeft(4, '0');
    final cut = digits.length - 3;
    final fraction = digits.substring(cut).replaceFirst(RegExp(r'0+$'), '');
    return digits.substring(0, cut) + (fraction.isEmpty ? '' : '.$fraction');
  }
}

String trainingDay(DateTime startedUtc, int offsetMinutes) {
  if (!startedUtc.isUtc || offsetMinutes.abs() > 14 * 60) {
    throw ArgumentError('Expected UTC time and original offset in minutes');
  }
  final local = startedUtc.add(Duration(minutes: offsetMinutes));
  return local.toIso8601String().split('T').first;
}

/// A frozen occurrence in this workout. Two occurrences can share a movement.
typedef Exercise = ({String id, String movementId, String name});

final class WorkoutSet {
  const WorkoutSet({
    required this.id,
    required this.exercise,
    required this.completed,
    this.weight,
    this.reps,
  });

  final String id;
  final Exercise exercise;
  final Weight? weight;
  final int? reps;
  final bool completed;
}

final class Workout {
  Workout({
    required this.id,
    required this.startedUtc,
    required this.offsetMinutes,
    required this.day,
    required this.revision,
    required this.finishedUtc,
    required this.planId,
    required this.planName,
    required List<WorkoutSet> sets,
  }) : sets = List.unmodifiable(sets);

  final String id;
  final DateTime startedUtc;
  final int offsetMinutes;
  final String day;
  final int revision;
  final DateTime? finishedUtc;
  final String? planId;
  final String? planName;
  final List<WorkoutSet> sets;

  int get completedCount => sets.where((s) => s.completed).length;
}
