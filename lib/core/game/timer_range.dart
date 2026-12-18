/// Range di durata della bomba selezionabile nella configurazione della
/// partita. Estremi inclusi; la durata estratta resta comunque segreta.
/// L'etichetta mostrata in UI (Corto / Classico) è localizzata e vive nei
/// file l10n, non qui: il modello resta puro.
class TimerRange {
  const TimerRange(this.minSecondi, this.maxSecondi);

  final int minSecondi;
  final int maxSecondi;

  /// Range corto: la bomba esplode tra 30 e 100 secondi.
  static const TimerRange corto = TimerRange(30, 100);

  /// Range classico: la bomba esplode tra 45 e 120 secondi.
  static const TimerRange classico = TimerRange(45, 120);
  // TIMER PER TEST
  // static const TimerRange classico = TimerRange(3, 3);

  /// Range disponibili in configurazione (facilmente estendibile).
  static const List<TimerRange> disponibili = [corto, classico];
}
