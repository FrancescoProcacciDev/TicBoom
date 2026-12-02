import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ticboom/core/styles/app_colors.dart';
import 'package:ticboom/core/styles/app_text_styles.dart';
import 'package:ticboom/core/view/widgets/app_bottom_nav.dart';
import 'package:ticboom/core/view/widgets/app_header.dart';
import 'package:ticboom/features/setup/view/controllers/setup_controller.dart';
import 'package:ticboom/features/setup/view/widgets/categories_section.dart';
import 'package:ticboom/features/setup/view/widgets/custom_categories_section.dart';
import 'package:ticboom/features/setup/view/widgets/custom_category_card.dart';
import 'package:ticboom/features/setup/view/widgets/detonator_row.dart';
import 'package:ticboom/features/setup/view/widgets/start_game_cta.dart';
import 'package:ticboom/l10n/app_localizations.dart';

/// Schermata di configurazione della partita: categorie attive e detonatore
/// casuale, con CTA "Inizia partita". Header overlay condiviso (come in home
/// e impostazioni) + nav a 2 voci; il body scorre sotto l'header.
class SetupPage extends StatelessWidget {
  const SetupPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = Get.find<SetupController>();
    // Schivata dell'header overlay: SafeArea del dispositivo + margine + altezza
    // barra (64), come in home e impostazioni.
    final topInset = MediaQuery.paddingOf(context).top + 16 + 64;

    return Scaffold(
      backgroundColor: AppColors.surface,
      // Nav ancorata al fondo dello schermo via Scaffold: il body termina
      // sopra la barra e la safe area inferiore è gestita dalla barra stessa.
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
            child: StartGameCta(controller: controller),
          ),
          const AppBottomNav(),
        ],
      ),
      body: Stack(
        children: [
          // Il viewport scrollabile riempie SEMPRE l'intero body (viewport
          // meno nav): Positioned.fill impone vincoli tight.
          Positioned.fill(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(top: topInset, bottom: 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 448),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.setupEyebrow,
                          style: AppTextStyles.labelMono.copyWith(
                            color: AppColors.primaryContainer,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.setupTitle,
                          style: AppTextStyles.headline.copyWith(
                            color: AppColors.onSurface,
                          ),
                        ),
                        // const SizedBox(height: 6),
                        // Text(
                        //   l10n.setupSubtitle,
                        //   style: AppTextStyles.body.copyWith(
                        //     color: AppColors.onSurfaceVariant,
                        //   ),
                        // ),
                        const SizedBox(height: 24),
                        // TODO(ripristino): nascondere il selettore giocatori finché non serve.
                        // PlayersCard(controller: controller),
                        // const SizedBox(height: 24),
                        CategoriesSection(controller: controller),
                        const SizedBox(height: 16),
                        CustomCategoriesSection(controller: controller),
                        const SizedBox(height: 16),
                        const CustomCategoryCard(),
                        const SizedBox(height: 24),
                        DetonatorRow(controller: controller),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Header fisso condiviso.
          const Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: AppHeader(),
          ),
        ],
      ),
    );
  }
}
