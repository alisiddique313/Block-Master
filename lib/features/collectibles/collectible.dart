// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

enum CollectibleType { ruby, amber, sapphire, emerald, amethyst, gold }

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
    type: CollectibleType.amber,
    name: 'Amber',
    color: Color(0xFFF0A03A),
    highlight: Color(0xFFFFD089),
    shadow: Color(0xFF8A4E10),
  ),
  CollectibleDefinition(
    type: CollectibleType.sapphire,
    name: 'Sapphire',
    color: Color(0xFF2F7BFF),
    highlight: Color(0xFF9FCBFF),
    shadow: Color(0xFF123A8A),
  ),
  CollectibleDefinition(
    type: CollectibleType.emerald,
    name: 'Emerald',
    color: Color(0xFF2FBF71),
    highlight: Color(0xFF9AEEC0),
    shadow: Color(0xFF0F5A34),
  ),
  CollectibleDefinition(
    type: CollectibleType.amethyst,
    name: 'Amethyst',
    color: Color(0xFF9B59D0),
    highlight: Color(0xFFD7B4F5),
    shadow: Color(0xFF4A2170),
  ),
  CollectibleDefinition(
    type: CollectibleType.gold,
    name: 'Gold',
    color: Color(0xFFE0B12A),
    highlight: Color(0xFFFFE08A),
    shadow: Color(0xFF7A5A08),
  ),
];

CollectibleDefinition collectibleAt(int index) =>
    collectibles[index.clamp(0, collectibles.length - 1)];
