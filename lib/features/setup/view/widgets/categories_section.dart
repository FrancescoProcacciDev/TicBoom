import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ticboom/core/styles/app_colors.dart';
import 'package:ticboom/core/styles/app_text_styles.dart';
import 'package:ticboom/features/setup/view/controllers/setup_controller.dart';
import 'package:ticboom/features/setup/view/widgets/category_card.dart';
import 'package:ticboom/features/setup/view/widgets/pill_button.dart';
import 'package:ticboom/l10n/app_localizations.dart';

/// Sezione categorie: griglia 2 colonne con multi-selezione, estrazione
/// casuale e selezione/deselezione rapida.
class CategoriesSection extends StatelessWidget {
  const CategoriesSection({super.key, required this.controller});

  final SetupController controller;

  /// Card con selezione e toggle delegati al controller.
  Widget _card(SetupController controller, String categoria) {
    return CategoryCard(
      categoria: categoria,
      isSelected: controller.isSelected(categoria),
      onTap: () => controller.toggleCategory(categoria),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Obx(
      () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.scegliLeCategorie,
            style: AppTextStyles.titleCard.copyWith(color: AppColors.onSurface),
          ),
          const SizedBox(height: 12),
          // Card ad altezza intrinseca, composte a coppie: le due card di
          // ogni riga sono alte uguali (IntrinsicHeight + stretch) e
          // l'altezza segue il contenuto, senza overflow a qualsiasi
          // scala del testo.
          Column(
            children: [
              for (var i = 0; i < controller.categorieBuiltIn.length; i += 2) ...[
                if (i > 0) const SizedBox(height: 12),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _card(controller, controller.categorieBuiltIn[i]),
                      ),
                      if (i + 1 < controller.categorieBuiltIn.length) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: _card(
                            controller,
                            controller.categorieBuiltIn[i + 1],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              PillButton(
                icon: Icons.shuffle,
                label: l10n.categoriaCasuale,
                onPressed: controller.selectRandomBuiltIn,
              ),
              PillButton(
                icon: Icons.done_all,
                label: controller.allBuiltInSelected
                    ? l10n.deselezionaTutte
                    : l10n.selezionaTutte,
                onPressed: controller.allBuiltInSelected
                    ? controller.deselectAll
                    : controller.selectAll,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
