import 'package:flutter/material.dart';

class BuiltInSample {
  const BuiltInSample({
    required this.id,
    required this.title,
    required this.icon,
    required this.accent,
  });

  final String id;
  final String title;
  final IconData icon;
  final Color accent;
}

const builtInSamples = <BuiltInSample>[
  BuiltInSample(
    id: 'garden',
    title: 'Garden',
    icon: Icons.local_florist_outlined,
    accent: Color(0xff15803d),
  ),
  BuiltInSample(
    id: 'rocket',
    title: 'Rocket',
    icon: Icons.rocket_launch_outlined,
    accent: Color(0xff2563eb),
  ),
  BuiltInSample(
    id: 'patterns',
    title: 'Patterns',
    icon: Icons.grid_4x4_outlined,
    accent: Color(0xffb45309),
  ),
];
