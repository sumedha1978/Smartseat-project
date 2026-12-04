import 'package:flutter/material.dart';

class CustomBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final bool isDark;

  const CustomBottomNav({super.key, required this.currentIndex, required this.onTap, this.isDark = true});

  @override
  Widget build(BuildContext context) {
    final bg = isDark ?const Color(0xFF0C2438) : Colors.white;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(0)),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.03) : Colors.black12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _NavItem(
            icon: Icons.grid_view,
            label: 'Dashboard',
            selected: currentIndex == 0,
            onTap: () => onTap(0),
            isDark: isDark,
          ),
          _NavItem(
            icon: Icons.sync_alt,
            label: 'Suspension',
            selected: currentIndex == 1,
            onTap: () => onTap(1),
            isDark: isDark,
          ),
          _NavItem(
            icon: Icons.event_seat,
            label: 'Lumbar',
            selected: currentIndex == 2,
            onTap: () => onTap(2),
            isDark: isDark,
          ),
          _NavItem(
            icon: Icons.thermostat_outlined,
            label: 'Climate',
            selected: currentIndex == 3,
            onTap: () => onTap(3),
            isDark: isDark,
          ),
          _NavItem(
            icon: Icons.mic,
            label: 'Voice',
            selected: currentIndex == 4,
            onTap: () => onTap(4),
            isDark: isDark,
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool isDark;

  const _NavItem({required this.icon, required this.label, required this.selected, required this.onTap, this.isDark = true});

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.lightBlueAccent : (isDark ? Colors.white70 : Colors.black54);
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(color: color, fontSize: 11)),
        ],
      ),
    );
  }
}
