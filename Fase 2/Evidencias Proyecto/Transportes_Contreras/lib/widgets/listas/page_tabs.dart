import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Una pestaña de [PageTabs].
class PageTabItem {
  const PageTabItem({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

/// Pestañas de página con ícono (ej. "Registros" ↔ "Cartola histórica").
/// Reutilizable en cualquier pantalla que alterne entre vistas: la pantalla
/// guarda el índice seleccionado y se entera de los cambios con [onChanged].
class PageTabs extends StatelessWidget {
  const PageTabs({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
  });

  final List<PageTabItem> items;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < items.length; i++) _Pestana(item: items[i], activa: i == selected, onTap: () => onChanged(i)),
          ],
        ),
      ),
    );
  }
}

class _Pestana extends StatelessWidget {
  const _Pestana({required this.item, required this.activa, required this.onTap});

  final PageTabItem item;
  final bool activa;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = activa ? AppColors.primary : AppColors.textSecondary;
    return InkWell(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: activa ? AppColors.primary : Colors.transparent, width: 3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(item.icon, size: 18, color: color),
            const SizedBox(width: 8),
            Text(
              item.label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: activa ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}