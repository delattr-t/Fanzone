import 'package:flutter/material.dart';

class Club {
  final String id;
  final String name;
  final String shortName;
  final String emoji;
  final String sport;
  final String city;
  final Color color;
  final Color bgColor;
  final String description;
  final int followersBase;
  final String homeVenue;

  /// Réseaux et liens du club, par clé : voir [ClubLink.all].
  final Map<String, String> links;

  /// Annonce épinglée par le club, affichée en haut de sa page.
  final String? announcement;
  final String? contactEmail;
  final String? officialCollectifId;

  const Club({
    required this.id,
    required this.name,
    required this.shortName,
    required this.emoji,
    required this.sport,
    required this.city,
    required this.color,
    required this.bgColor,
    required this.description,
    required this.followersBase,
    required this.homeVenue,
    this.links = const {},
    this.announcement,
    this.contactEmail,
    this.officialCollectifId,
  });

  bool get hasAnnouncement => announcement != null && announcement!.trim().isNotEmpty;

  Club copyWith({
    String? description,
    String? homeVenue,
    Map<String, String>? links,
    String? announcement,
    String? contactEmail,
    String? officialCollectifId,
    int? followersBase,
  }) {
    return Club(
      id: id,
      name: name,
      shortName: shortName,
      emoji: emoji,
      sport: sport,
      city: city,
      color: color,
      bgColor: bgColor,
      description: description ?? this.description,
      followersBase: followersBase ?? this.followersBase,
      homeVenue: homeVenue ?? this.homeVenue,
      links: links ?? this.links,
      announcement: announcement ?? this.announcement,
      contactEmail: contactEmail ?? this.contactEmail,
      officialCollectifId: officialCollectifId ?? this.officialCollectifId,
    );
  }
}

/// Un type de lien qu'un club peut afficher sur sa page.
class ClubLink {
  final String key;
  final String label;
  final String hint;
  const ClubLink(this.key, this.label, this.hint);

  static const all = [
    ClubLink('instagram', 'Instagram', 'https://instagram.com/…'),
    ClubLink('facebook', 'Facebook', 'https://facebook.com/…'),
    ClubLink('tiktok', 'TikTok', 'https://tiktok.com/@…'),
    ClubLink('website', 'Site du club', 'https://…'),
    ClubLink('tickets', 'Billetterie', 'https://…'),
    ClubLink('join', 'Adhésion', 'https://…'),
  ];

  static ClubLink? byKey(String key) {
    for (final l in all) {
      if (l.key == key) return l;
    }
    return null;
  }
}

/// Ne garde que les liens http(s) non vides, dans l'ordre du catalogue.
Map<String, String> cleanClubLinks(Map<String, String> raw) {
  final out = <String, String>{};
  for (final l in ClubLink.all) {
    var v = (raw[l.key] ?? '').trim();
    if (v.isEmpty) continue;
    if (!v.startsWith('http://') && !v.startsWith('https://')) v = 'https://$v';
    final host = Uri.tryParse(v)?.host ?? '';
    if (v.contains(' ') || !host.contains('.')) continue;
    out[l.key] = v;
  }
  return out;
}

/// Une demande « C'est mon club », en attente de vérification.
class ClubClaim {
  final String clubId;
  final String roleInClub;
  final String proof;
  final String status; // pending | accepted | rejected
  const ClubClaim({required this.clubId, required this.roleInClub, required this.proof, required this.status});
}

const sampleClubs = [
  Club(
    id: 'c1', name: 'AS Ménilmontant', shortName: 'Ménil', emoji: '⚽', sport: 'Football',
    city: 'Paris 20e', color: Color(0xFFE0251B), bgColor: Color(0xFFFBE7E7),
    description: "Club de quartier fondé en 1974. Deux équipes seniors, une école de foot et un kop qui ne lâche rien.",
    followersBase: 128, homeVenue: 'Terrain Émile Anthoine',
    links: {'instagram': 'https://instagram.com/asmenilmontant', 'website': 'https://asmenilmontant.fr'},
    announcement: 'Le derby approche : rendez-vous une heure avant pour préparer le tifo.',
  ),
  Club(
    id: 'c2', name: 'BC Saint-Denis', shortName: 'Saint-Denis', emoji: '🏀', sport: 'Basketball',
    city: 'Saint-Denis 93', color: Color(0xFFF0471F), bgColor: Color(0xFFFCE9E3),
    description: "Le basket dionysien de U9 à seniors. Les U21 visent le titre IDF cette saison.",
    followersBase: 96, homeVenue: 'Gymnase Géo-André',
  ),
  Club(
    id: 'c3', name: 'Volley Vincennes', shortName: 'Vincennes', emoji: '🏐', sport: 'Volleyball',
    city: 'Vincennes 94', color: Color(0xFF1F4FD8), bgColor: Color(0xFFE6ECFB),
    description: "Équipe féminine en Pro B, équipe masculine en Nationale 3. Ambiance familiale garantie.",
    followersBase: 74, homeVenue: 'Salle Polyvalente',
  ),
  Club(
    id: 'c4', name: 'Judo Club Aubervilliers', shortName: 'Aubervilliers', emoji: '🥋', sport: 'Judo',
    city: 'Aubervilliers 93', color: Color(0xFF6A2FB5), bgColor: Color(0xFFEFE7FA),
    description: "Un des plus gros clubs de judo du 93. Tournois inter-clubs tous les deux mois.",
    followersBase: 41, homeVenue: 'Dojo municipal',
  ),
  Club(
    id: 'c5', name: 'Run Club Pantin', shortName: 'Pantin', emoji: '🏃', sport: 'Course à pied',
    city: 'Pantin 93', color: Color(0xFF1F8A4C), bgColor: Color(0xFFE6F4EB),
    description: "Collectif de coureurs et organisateur du 10km de Pantin. Tous niveaux, toutes allures.",
    followersBase: 210, homeVenue: 'Place de la Mairie',
  ),
  Club(
    id: 'c6', name: 'Velo Club Vincennes', shortName: 'Vélo Vincennes', emoji: '🚴', sport: 'Cyclisme',
    city: 'Vincennes 94', color: Color(0xFFB8520A), bgColor: Color(0xFFFBEEE0),
    description: "Club cycliste amateur, critériums dans le Bois de Vincennes et sorties du dimanche.",
    followersBase: 63, homeVenue: 'Bois de Vincennes',
  ),
];
