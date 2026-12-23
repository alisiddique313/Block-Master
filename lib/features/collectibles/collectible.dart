// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

enum CollectibleType { ruby, sapphire, obsidian }

class CollectibleDefinition {
  const CollectibleDefinition({
    required this.type,
    required this.name,
    required this.color,
    required this.highlight,
    required this.shadow,
  });

  final CollectibleType type;
  final String name;
  final Color color;
  final Color highlight;
  final Color shadow;

  String get label => name.toUpperCase();
}

const collectibles = <CollectibleDefinition>[
  CollectibleDefinition(
    type: CollectibleType.ruby,
    name: 'Ruby',
    color: Color(0xFFE1264A),
    highlight: Color(0xFFFF8AA3),
    shadow: Color(0xFF7A1028),
  ),
  CollectibleDefinition(
    type: CollectibleType.sapphire,
    name: 'Sapphire',
    color: Color(0xFF2F7BFF),
    highlight: Color(0xFF9FCBFF),
    shadow: Color(0xFF123A8A),
  ),
  CollectibleDefinition(
    type: CollectibleType.obsidian,
    name: 'Obsidian',
    color: Color(0xFF4B3A78),
    highlight: Color(0xFFB7A6E8),
    shadow: Color(0xFF161022),
  ),
];

CollectibleDefinition collectibleAt(int index) => collectibles[index];
