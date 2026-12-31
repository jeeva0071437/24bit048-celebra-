import 'package:material_ui/material_ui.dart';

/// Recent activity / history row item displaying a saved estimate summary.
class CalculationListTile extends StatelessWidget {
  const CalculationListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.trailingValue,
    this.trailingCaption,
    this.leadingIcon = Icons.water_drop_outlined,
    this.isFavorite = false,
    this.onToggleFavorite,
    this.onEdit,
    this.onDelete,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final String? trailingValue;
  final String? trailingCaption;
  final IconData leadingIcon;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: colors.secondaryContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(leadingIcon, color: colors.onSecondaryContainer),
        ),
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: subtitle == null
            ? null
            : Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (trailingValue != null)
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    trailingValue!,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (trailingCaption != null)
                    Text(
                      trailingCaption!,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            if (onToggleFavorite != null)
              IconButton(
                tooltip: isFavorite ? 'Remove favorite' : 'Add to favorites',
                onPressed: onToggleFavorite,
                icon: Icon(
                  isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: isFavorite ? colors.tertiary : colors.onSurfaceVariant,
                ),
              ),
            if (onEdit != null || onDelete != null)
              PopupMenuButton<String>(
                tooltip: 'More options',
                onSelected: (value) {
                  if (value == 'edit') {
                    onEdit?.call();
                  } else if (value == 'delete') {
                    onDelete?.call();
                  }
                },
                itemBuilder: (context) => <PopupMenuEntry<String>>[
                  if (onEdit != null)
                    const PopupMenuItem<String>(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 10),
                          Text('Edit estimate'),
                        ],
                      ),
                    ),
                  if (onDelete != null)
                    PopupMenuItem<String>(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: colors.error,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Delete estimate',
                            style: TextStyle(color: colors.error),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
