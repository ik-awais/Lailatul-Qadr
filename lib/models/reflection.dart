class IslamicReflection {
  const IslamicReflection({
    required this.id,
    required this.text,
    required this.reference,
    required this.kind,
  });

  final String id;
  final String text;
  final String reference;
  final String kind;

  static const values = <IslamicReflection>[
    IslamicReflection(
      id: 'quran_4_103',
      text: 'Indeed, prayer has been decreed upon the believers a decree of specified times.',
      reference: 'Qur’an 4:103 · English translation',
      kind: 'QUR’AN',
    ),
    IslamicReflection(
      id: 'quran_2_238',
      text: 'Guard strictly the prayers, especially the middle prayer.',
      reference: 'Qur’an 2:238 · English translation',
      kind: 'QUR’AN',
    ),
    IslamicReflection(
      id: 'quran_20_14',
      text: 'And establish prayer for My remembrance.',
      reference: 'Qur’an 20:14 · English translation',
      kind: 'QUR’AN',
    ),
    IslamicReflection(
      id: 'hadith_bukhari_527',
      text: 'The prayer at its proper time is among the deeds most beloved to Allah.',
      reference: 'Sahih al-Bukhari 527 · translated meaning',
      kind: 'SUNNAH',
    ),
    IslamicReflection(
      id: 'hadith_bukhari_6464',
      text: 'The most beloved deeds to Allah are those done consistently, even if they are few.',
      reference: 'Sahih al-Bukhari 6464 · translated meaning',
      kind: 'SUNNAH',
    ),
  ];
}
