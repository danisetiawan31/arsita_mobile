import '../../../utils/wib_time.dart';

/// Daily motivational quotes chosen locally by WIB greeting and shift.
abstract final class DailyQuotes {
  static const Map<String, List<String>> _quotesByShift = {
    'pagi': [
      'Awali tugas dengan senyum dan ketulusan melayani pasien.',
      'Langkah kecil yang disiplin hari ini menjaga keselamatan bersama.',
      'Semangat pagi! Kerja tim yang solid membuat pelayanan semakin baik.',
    ],
    'sore': [
      'Jaga fokus dan ketelitian di setiap pergantian tugas sore ini.',
      'Dedikasi Anda di jam pelayanan sore sangat berarti bagi pasien.',
      'Tetap tenang, teliti, dan saling mendukung rekan sejawat.',
    ],
    'malam': [
      'Terima kasih telah berjaga demi keselamatan pasien malam ini.',
      'Tetap waspada di shift malam dan jaga kondisi tubuh Anda.',
      'Pelayanan malam yang tulus adalah pengabdian terbaik bagi sesama.',
    ],
    'pulang': [
      'Terima kasih atas dedikasi Anda hari ini. Selamat beristirahat!',
      'Tugas hari ini tuntas dengan baik. Hati-hati di jalan pulang.',
      'Semoga lelah hari ini menjadi berkah. Sampai jumpa di shift berikutnya.',
    ],
  };

  /// Returns `(greetingLine, quoteBody)` for [nowInstant] in WIB.
  static ({String greeting, String quote}) forContext({
    required DateTime nowInstant,
    required String userName,
    required int? shiftNumber,
    required bool checkedOut,
  }) {
    final wib = WibTime.toWibWall(nowInstant);
    final hour = wib.hour;

    final String greetingPrefix;
    if (hour >= 4 && hour < 11) {
      greetingPrefix = 'Selamat pagi';
    } else if (hour >= 11 && hour < 15) {
      greetingPrefix = 'Selamat siang';
    } else if (hour >= 15 && hour < 18) {
      greetingPrefix = 'Selamat sore';
    } else {
      greetingPrefix = 'Selamat malam';
    }

    final displayName = userName.trim().isEmpty ? 'Pegawai' : userName.trim();
    final greeting = '$greetingPrefix, $displayName';

    final String bucket;
    if (checkedOut) {
      bucket = 'pulang';
    } else if (shiftNumber == 2) {
      bucket = 'sore';
    } else if (shiftNumber == 3) {
      bucket = 'malam';
    } else if (shiftNumber == 1) {
      bucket = 'pagi';
    } else if (hour >= 15 && hour < 19) {
      bucket = 'sore';
    } else if (hour >= 19 || hour < 5) {
      bucket = 'malam';
    } else {
      bucket = 'pagi';
    }

    final pool = _quotesByShift[bucket]!;
    final index = (wib.day + wib.month) % pool.length;
    return (greeting: greeting, quote: pool[index]);
  }
}
