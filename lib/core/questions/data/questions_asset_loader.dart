import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'package:ticboom/core/questions/domain/models/question.dart';

/// Caricatore delle categorie built-in dagli asset JSON
/// `assets/data/questions_<codice lingua>.json`
/// (mappa `categoria -> lista di domande`; le chiavi di categoria sono
/// canoniche e identiche in ogni lingua; ogni domanda porta le sue
/// risposte di esempio).
abstract final class QuestionsAssetLoader {
  static const String assetBase = 'assets/data/questions';

  /// Legge l'asset della lingua indicata (già risolta su una lingua
  /// supportata dal chiamante) e lo normalizza: chiavi della mappa e
  /// liste di domande non modificabili.
  static Future<Map<String, List<Question>>> load({
    required String languageCode,
  }) async {
    final raw = await rootBundle.loadString('${assetBase}_$languageCode.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map(
      (categoria, domande) => MapEntry(
        categoria,
        (domande as List<dynamic>)
            .map(_daOggetto)
            .toList(growable: false),
      ),
    );
  }

  /// Normalizza un elemento dell'asset (`domanda` + `risposte` di esempio).
  static Question _daOggetto(dynamic elemento) {
    final oggetto = elemento as Map<String, dynamic>;
    return Question(
      domanda: oggetto['domanda'] as String,
      risposte: [
        for (final risposta
            in oggetto['risposte'] as List<dynamic>? ?? const <dynamic>[])
          risposta.toString(),
      ],
    );
  }
}
