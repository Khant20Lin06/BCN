import 'package:flutter/material.dart';

class FilterChipBar extends StatelessWidget {
  const FilterChipBar({
    super.key,
    required this.itemGroups,
    required this.selectedItemGroup,
    required this.onItemGroupChanged,
  });

  final List<String> itemGroups;
  final String? selectedItemGroup;
  final ValueChanged<String?> onItemGroupChanged;

  @override
  Widget build(BuildContext context) {
    final TextStyle chipLabelStyle =
        Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ) ??
            const TextStyle(fontWeight: FontWeight.w700);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text('All', style: chipLabelStyle),
              selected: selectedItemGroup == null,
              onSelected: (_) => onItemGroupChanged(null),
            ),
          ),
          ...itemGroups.map(
            (String group) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(group, style: chipLabelStyle),
                selected: selectedItemGroup == group,
                onSelected: (_) => onItemGroupChanged(group),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
