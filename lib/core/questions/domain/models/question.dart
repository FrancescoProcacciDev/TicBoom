/// Una domanda del gioco, con le risposte di esempio mostrate nel
/// riepilogo a fine partita.
///
/// Le categorie built-in portano le risposte nell'asset JSON; le categorie
/// personalizzate sono solo testo, quindi hanno `risposte` vuota e nel
/// riepilogo la sezione "possibili risposte" non viene mostrata.
class Question {
  const Question({required this.domanda, this.risposte = const []});

  /// Testo della domanda, fisso per tutta la durata della manche.
  final String domanda;

  /// Risposte di esempio (brevi, in tema con la domanda).
  final List<String> risposte;
}
