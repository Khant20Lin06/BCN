import 'package:flutter/material.dart';

class PosHeader extends StatelessWidget {
  const PosHeader({
    super.key,
    required this.cartCount,
    required this.onMenuTap,
    required this.onCartTap,
    this.title = 'POS',
  });

  final int cartCount;
  final VoidCallback onMenuTap;
  final VoidCallback onCartTap;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      child: Row(
        children: <Widget>[
          IconButton(onPressed: onMenuTap, icon: const Icon(Icons.menu_rounded)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              IconButton.filled(
                onPressed: onCartTap,
                icon: const Icon(Icons.shopping_bag_rounded),
              ),
              if (cartCount > 0)
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.error,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$cartCount',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Theme.of(context).colorScheme.onError,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
