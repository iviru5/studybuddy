import 'dart:math';

enum Mood {
  energetic('Energetic'),
  calm('Calm'),
  tired('Tired'),
  stressed('Stressed');

  const Mood(this.label);
  final String label;
}

/// When something is said.
enum Moment { hello, start, pause, taskDone, sessionDone, longStudy, breakTime }

class Phrase {
  const Phrase(this.moment, this.text, [this.moods]);
  final Moment moment;
  final String text;

  /// The moods it suits. Null suits every day, including a skipped check-in.
  final Set<Mood>? moods;
}

const _up = {Mood.energetic, Mood.calm};
const _soft = {Mood.tired, Mood.stressed};

const builtInPhrases = [
  Phrase(Moment.hello, 'Hi! I saved you a seat.'),
  Phrase(Moment.hello, 'Ready when you are.'),
  Phrase(Moment.hello, 'You have good energy today. Let’s use it!', {Mood.energetic}),
  Phrase(Moment.hello, 'Nice and steady today.', {Mood.calm}),
  Phrase(Moment.hello, 'Tired days count too. Ten minutes is plenty.', {Mood.tired}),
  Phrase(Moment.hello, 'One small thing at a time. I’m right here.', {Mood.stressed}),

  Phrase(Moment.start, 'Okay, pens out.'),
  Phrase(Moment.start, 'I’ll work on mine while you work on yours.'),
  Phrase(Moment.start, 'Let’s go! Pick the big one first.', {Mood.energetic}),
  Phrase(Moment.start, 'Just start. It gets easier after a few lines.', _up),
  Phrase(Moment.start, 'No rush. We can go slowly.', _soft),
  Phrase(Moment.start, 'Take a breath first. Then just the next line.', {Mood.stressed}),

  Phrase(Moment.pause, 'I’ll keep your place.'),
  Phrase(Moment.pause, 'Good time for a sip of something.'),
  Phrase(Moment.pause, 'Resting is allowed.', _soft),

  Phrase(Moment.taskDone, 'One less thing to think about.'),
  Phrase(Moment.taskDone, 'Crossed off! So satisfying.'),
  Phrase(Moment.taskDone, 'You’re on a roll!', _up),
  Phrase(Moment.taskDone, 'You did that even on a hard day.', _soft),

  Phrase(Moment.sessionDone, 'That was good work.'),
  Phrase(Moment.sessionDone, 'Done! Stretch with me.'),
  Phrase(Moment.sessionDone, 'Look at you go!', {Mood.energetic}),
  Phrase(Moment.sessionDone, 'You showed up, and that’s the hard part.', _soft),

  Phrase(Moment.longStudy, 'That was a long one. I’m really impressed.'),
  Phrase(Moment.longStudy, 'All that focus! Future you says thanks.'),
  Phrase(Moment.longStudy, 'You could teach this by now.', _up),
  Phrase(Moment.longStudy, 'You did so much. Be kind to yourself tonight.', _soft),

  Phrase(Moment.breakTime, 'You’ve been focused for 45 minutes! Time for a quick sip of water.'),
  Phrase(Moment.breakTime, '45 minutes already! Grab a light snack.'),
  Phrase(Moment.breakTime, '45 minutes done. Stand up and stretch your shoulders!'),
  Phrase(Moment.breakTime, '45 minutes! Look at something far away and rest your eyes.'),
];

/// Picks something to say. Once she has written her own lines, they are said
/// about half the time, except in the break prompt, which always has to suggest
/// a break.
String pickPhrase(Moment moment, {Mood? mood, List<String> own = const [], String? last, Random? random}) {
  final r = random ?? Random();
  if (own.isNotEmpty && moment != Moment.breakTime && r.nextBool()) {
    final others = own.where((t) => t != last).toList();
    if (others.isNotEmpty) return others[r.nextInt(others.length)];
  }
  final fits = builtInPhrases.where((p) => p.moment == moment);
  final options = [
    for (final p in fits)
      if (p.moods == null || p.moods!.contains(mood)) ...[
        p.text,
        // Phrases written for today's mood come up three times as often.
        if (p.moods != null) ...[p.text, p.text],
      ],
  ];
  final fresh = options.where((t) => t != last).toList();
  final from = fresh.isEmpty ? options : fresh;
  return from[r.nextInt(from.length)];
}
