/// User-facing sound categories built on top of YAMNet's 521 AudioSet classes.
///
/// Pure Dart (no Flutter imports) so it can run inside the background
/// sound-monitoring isolate.
library;

enum SoundPriority { critical, high, normal }

class SoundCategory {
  const SoundCategory({
    required this.id,
    required this.name,
    required this.emoji,
    required this.priority,
    required this.threshold,
    required this.classes,
    this.minHits = 2,
    this.cooldownFactor = 1.0,
    this.description = '',
  });

  /// Stable identifier persisted in settings and the history log.
  final String id;
  final String name;
  final String emoji;
  final SoundPriority priority;

  /// Base score threshold (balanced sensitivity) on YAMNet's 0..1 scores.
  final double threshold;

  /// YAMNet class indices mapped to this category.
  final List<int> classes;

  /// How many of the last 4 analysis windows (~2 s) must exceed the
  /// threshold before an alert fires. A very strong single hit
  /// (1.6 × threshold) always fires immediately.
  final int minHits;

  /// Multiplier applied to the user's cooldown, e.g. speech alerts less often.
  final double cooldownFactor;
  final String description;

  bool get isCritical => priority == SoundPriority.critical;
}

class SoundCategories {
  const SoundCategories._();

  static const List<SoundCategory> all = [
    SoundCategory(
      id: 'fire_alarm',
      name: 'Fire / Smoke alarm',
      emoji: '🔥',
      priority: SoundPriority.critical,
      threshold: 0.25,
      classes: [393, 394],
      minHits: 1,
      cooldownFactor: 0.5,
      description: 'Smoke detectors and fire alarms',
    ),
    SoundCategory(
      id: 'siren',
      name: 'Emergency siren',
      emoji: '🚨',
      priority: SoundPriority.critical,
      threshold: 0.30,
      classes: [390, 391, 316, 317, 318, 319],
      cooldownFactor: 0.8,
      description: 'Police, ambulance, fire engine, civil defence',
    ),
    SoundCategory(
      id: 'glass',
      name: 'Glass breaking',
      emoji: '💥',
      priority: SoundPriority.critical,
      threshold: 0.30,
      classes: [437, 463, 464],
      minHits: 1,
      description: 'Shattering glass, crashes',
    ),
    SoundCategory(
      id: 'scream',
      name: 'Shouting / Screaming',
      emoji: '😱',
      priority: SoundPriority.critical,
      threshold: 0.35,
      classes: [6, 7, 9, 10, 11],
      description: 'Someone shouting, yelling or screaming',
    ),
    SoundCategory(
      id: 'baby',
      name: 'Baby crying',
      emoji: '👶',
      priority: SoundPriority.high,
      threshold: 0.25,
      classes: [20, 19, 21, 22],
      description: 'Infant crying, sobbing, whimpering',
    ),
    SoundCategory(
      id: 'doorbell',
      name: 'Doorbell',
      emoji: '🔔',
      priority: SoundPriority.high,
      threshold: 0.25,
      classes: [349, 350],
      minHits: 1,
      description: 'Doorbell and ding-dong chimes',
    ),
    SoundCategory(
      id: 'knock',
      name: 'Door knock',
      emoji: '🚪',
      priority: SoundPriority.high,
      threshold: 0.30,
      classes: [353, 348, 352],
      minHits: 1,
      description: 'Knocking, door slams',
    ),
    SoundCategory(
      id: 'phone',
      name: 'Phone ringing',
      emoji: '📞',
      priority: SoundPriority.high,
      threshold: 0.30,
      classes: [383, 384, 385],
      description: 'Landline and mobile ringtones',
    ),
    SoundCategory(
      id: 'alarm',
      name: 'Alarm / Buzzer',
      emoji: '⏰',
      priority: SoundPriority.high,
      threshold: 0.30,
      classes: [382, 389, 392, 304],
      description: 'Alarm clocks, buzzers, car alarms',
    ),
    SoundCategory(
      id: 'horn',
      name: 'Vehicle horn',
      emoji: '📯',
      priority: SoundPriority.high,
      threshold: 0.30,
      classes: [302, 312, 325, 395, 324],
      description: 'Car, truck and train horns',
    ),
    SoundCategory(
      id: 'speech',
      name: 'Someone speaking',
      emoji: '🗣️',
      priority: SoundPriority.normal,
      threshold: 0.50,
      classes: [0, 1, 2, 3, 65],
      minHits: 3,
      cooldownFactor: 4.0,
      description: 'Voices and conversation nearby',
    ),
    SoundCategory(
      id: 'dog',
      name: 'Dog barking',
      emoji: '🐕',
      priority: SoundPriority.normal,
      threshold: 0.35,
      classes: [69, 70, 75, 117],
      description: 'Barking, howling, whimpering',
    ),
    SoundCategory(
      id: 'water',
      name: 'Water running',
      emoji: '🚰',
      priority: SoundPriority.normal,
      threshold: 0.40,
      classes: [364, 365, 445, 446],
      minHits: 3,
      cooldownFactor: 3.0,
      description: 'Taps, sinks, overflowing water',
    ),
    SoundCategory(
      id: 'kettle',
      name: 'Kettle / Whistle',
      emoji: '🫖',
      priority: SoundPriority.normal,
      threshold: 0.35,
      classes: [396, 397, 450],
      description: 'Whistling kettle, pressure cooker, boiling',
    ),
    SoundCategory(
      id: 'appliance',
      name: 'Appliance beep',
      emoji: '📟',
      priority: SoundPriority.normal,
      threshold: 0.40,
      classes: [475, 476, 477, 362],
      description: 'Microwave, washing machine and timer beeps',
    ),
    SoundCategory(
      id: 'explosion',
      name: 'Bang / Explosion',
      emoji: '💣',
      priority: SoundPriority.critical,
      threshold: 0.45,
      classes: [420, 421, 422, 424, 430],
      description: 'Gunshots, explosions, loud bangs',
    ),
    SoundCategory(
      id: 'vehicle',
      name: 'Vehicle nearby',
      emoji: '🚗',
      priority: SoundPriority.normal,
      threshold: 0.45,
      classes: [300, 301, 308, 310, 315, 320],
      minHits: 3,
      cooldownFactor: 3.0,
      description: 'Cars, buses and motorbikes passing',
    ),
  ];

  static SoundCategory? byId(String id) {
    for (final c in all) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Sensitivity 0 = low, 1 = balanced, 2 = high → threshold multiplier.
  static double sensitivityFactor(int sensitivity) => switch (sensitivity) {
        0 => 1.35,
        2 => 0.7,
        _ => 1.0,
      };
}
