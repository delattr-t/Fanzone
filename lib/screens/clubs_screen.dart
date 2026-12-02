import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/club.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/event_card.dart';
import '../widgets/scarf.dart';
import '../widgets/share_sheet.dart';
import '../widgets/sticker.dart';
import 'club_admin_screen.dart';
import 'collectif_detail_screen.dart';
import 'event_detail_screen.dart';

/// Liste des clubs locaux : suivre un club = être alerté à chaque nouvel event.
class ClubsScreen extends StatelessWidget {
  const ClubsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final followed = state.clubs.where((c) => state.isFollowing(c.id)).toList();
    final others = state.clubs.where((c) => !state.isFollowing(c.id)).toList();

    return Scaffold(
      backgroundColor: FanZoneColors.background,
      appBar: AppBar(title: const Text('Clubs locaux')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Text(
            'Suis un club: tu reçois une alerte à chaque nouvel événement, et ses matchs remontent en haut de ton accueil.',
            style: fz(fontSize: 13, fontWeight: FontWeight.w500, color: FanZoneColors.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 14),
          if (followed.isNotEmpty) ...[
            const StickerLabel('⭐ Mes clubs'),
            ...followed.map((c) => _ClubCard(club: c)),
            const SizedBox(height: 10),
            const StickerLabel('Autres clubs'),
          ],
          ...others.map((c) => _ClubCard(club: c)),
        ],
      ),
    );
  }
}

class _ClubCard extends StatelessWidget {
  final Club club;
  const _ClubCard({required this.club});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final following = state.isFollowing(club.id);
    final next = state.eventsForClub(club.id).where((e) => !e.isPast).toList();
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ClubDetailScreen(clubId: club.id))),
      child: StickerBlock(
        margin: const EdgeInsets.only(bottom: 10),
        borderColor: following ? club.color : null,
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Monogram(name: club.name, color: club.color, size: 50),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(club.name, style: fzDisplay(fontSize: 18, color: FanZoneColors.dark)),
                  Text('${club.sport}, ${club.city}', style: fz(fontSize: 13, fontWeight: FontWeight.w500, color: FanZoneColors.textLight)),
                  const SizedBox(height: 4),
                  Text(
                    next.isEmpty
                        ? '${state.followersOf(club)} fans, pas d\'event prévu'
                        : '${state.followersOf(club)} fans, ${next.first.dateFormatted}: ${next.first.match}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: fz(fontSize: 13, fontWeight: FontWeight.w500, color: FanZoneColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _FollowButton(club: club, following: following, compact: true),
          ],
        ),
      ),
    );
  }
}

class _FollowButton extends StatelessWidget {
  final Club club;
  final bool following;
  final bool compact;
  const _FollowButton({required this.club, required this.following, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return GestureDetector(
      onTap: () async {
        await state.toggleFollowClub(club.id);
        if (context.mounted) {
          showFanToast(context, following ? 'Tu ne suis plus ${club.name}' : 'Tu suis ${club.name}.');
        }
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 18, vertical: compact ? 8 : 11),
        decoration: BoxDecoration(
          color: following ? FanZoneColors.hiVis : FanZoneColors.flare,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          following ? 'Suivi' : (compact ? 'Suivre' : 'Suivre le club'),
          style: fz(fontSize: 14, fontWeight: FontWeight.w700, color: following ? FanZoneColors.ink : Colors.white),
        ),
      ),
    );
  }
}

/// Page de club : écharpe, annonce, présentation, réseaux, matchs, collectifs.
class ClubDetailScreen extends StatelessWidget {
  final String clubId;
  const ClubDetailScreen({super.key, required this.clubId});

  Future<void> _openLink(BuildContext context, String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) showFanToast(context, 'Impossible d\'ouvrir ce lien.');
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final club = state.clubById(clubId);
    if (club == null) return const Scaffold(body: Center(child: Text('Club introuvable')));
    final following = state.isFollowing(club.id);
    final manages = state.managesClub(club.id);
    final pending = state.hasPendingClaim(club.id);
    final events = state.eventsForClub(club.id).where((e) => !e.isPast).toList();
    final cols = state.collectifs.where((c) => c.clubId == club.id).toList()
      ..sort((a, b) => (b.id == club.officialCollectifId ? 1 : 0) - (a.id == club.officialCollectifId ? 1 : 0));
    final fans = state.followersOf(club);

    return Scaffold(
      backgroundColor: FanZoneColors.background,
      appBar: AppBar(
        title: Text(club.name),
        actions: [
          IconButton(
            tooltip: 'Partager le club',
            icon: const Icon(Icons.ios_share_rounded),
            onPressed: () => showClubShareSheet(context, club, fans: fans, next: events.isEmpty ? null : events.first),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
            child: Scarf.club(club.color, label: club.name, height: 40),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(0, 16, 0, 32),
        children: [
          if (club.hasAnnouncement)
            _Pad(child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              decoration: BoxDecoration(color: FanZoneColors.night, borderRadius: BorderRadius.circular(22)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Le mot du club', style: fz(fontSize: 12, fontWeight: FontWeight.w700, color: FanZoneColors.hiVis)),
                  const SizedBox(height: 4),
                  Text(club.announcement!, style: fz(fontSize: 15, color: FanZoneColors.cream, height: 1.45)),
                ],
              ),
            )),
          _Pad(child: StickerBlock(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${club.sport}, ${club.city}', style: fz(fontSize: 14, fontWeight: FontWeight.w600, color: FanZoneColors.textSecondary)),
                const SizedBox(height: 6),
                Text(club.description, style: fz(fontSize: 15, height: 1.5)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    StickerPill('$fans fans', color: club.color),
                    if (club.homeVenue.isNotEmpty) StickerPill(club.homeVenue, color: FanZoneColors.dark),
                    if (manages) const StickerPill('Tu tiens cette page', color: FanZoneColors.success),
                  ],
                ),
                const SizedBox(height: 12),
                _FollowButton(club: club, following: following),
                if (club.links.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final e in club.links.entries)
                        _LinkChip(
                          label: ClubLink.byKey(e.key)?.label ?? e.key,
                          icon: _iconFor(e.key),
                          onTap: () => _openLink(context, e.value),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          )),
          const SizedBox(height: 12),
          _Pad(child: manages
              ? StickerButton(
                  label: 'Espace club',
                  color: FanZoneColors.ink,
                  outlined: true,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ClubAdminScreen(clubId: club.id))),
                )
              : pending
                  ? Text(
                      'Ta demande pour tenir cette page est en cours de vérification.',
                      textAlign: TextAlign.center,
                      style: fz(fontSize: 13, color: FanZoneColors.cement),
                    )
                  : Center(
                      child: TextButton(
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ClubClaimScreen(clubId: club.id))),
                        child: Text('Tu fais partie du club ? C\'est mon club', style: fz(fontSize: 14, fontWeight: FontWeight.w700, color: FanZoneColors.ink)),
                      ),
                    )),
          const SizedBox(height: 18),
          _Pad(child: StickerLabel('Prochains matchs (${events.length})')),
          if (events.isEmpty)
            const EmptyHint(emoji: '', text: 'Pas de match annoncé. Suis le club pour être alerté dès qu\'il en publie un.'),
          ...events.map((e) => EventCard(
                event: e,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => EventDetailScreen(event: e, onToggleJoin: () => state.toggleJoinEvent(e.id))),
                ),
                onJoin: () => state.toggleJoinEvent(e.id),
              )),
          const SizedBox(height: 10),
          _Pad(child: StickerLabel('Collectifs du club (${cols.length})')),
          if (cols.isEmpty)
            const EmptyHint(emoji: '', text: 'Aucun collectif pour ce club pour l\'instant. Lance le premier avec tes potes.'),
          ...cols.map((c) => _Pad(child: GestureDetector(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CollectifDetailScreen(collectifId: c.id))),
                child: StickerBlock(
                  margin: const EdgeInsets.only(bottom: 10),
                  borderColor: c.joined ? c.color : null,
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Monogram(name: c.name, color: c.color, size: 36),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.name, style: fz(fontSize: 14, fontWeight: FontWeight.w700, color: c.joined ? c.color : FanZoneColors.dark)),
                            Text(
                              c.id == club.officialCollectifId ? '${c.members} membres, collectif officiel du club' : '${c.members} membres',
                              style: fz(fontSize: 13, fontWeight: FontWeight.w500, color: FanZoneColors.textLight),
                            ),
                          ],
                        ),
                      ),
                      Text(c.joined ? 'Membre' : 'Voir', style: fz(fontSize: 12, fontWeight: FontWeight.w700, color: c.joined ? FanZoneColors.ink : FanZoneColors.flare)),
                    ],
                  ),
                ),
              ))),
        ],
      ),
    );
  }

  IconData _iconFor(String key) {
    switch (key) {
      case 'instagram':
        return Icons.camera_alt_rounded;
      case 'facebook':
        return Icons.facebook_rounded;
      case 'tiktok':
        return Icons.music_note_rounded;
      case 'tickets':
        return Icons.confirmation_number_rounded;
      case 'join':
        return Icons.how_to_reg_rounded;
      default:
        return Icons.language_rounded;
    }
  }
}

class _LinkChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const _LinkChip({required this.label, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: FanZoneColors.wall,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: FanZoneColors.ink),
            const SizedBox(width: 6),
            Text(label, style: fz(fontSize: 13, fontWeight: FontWeight.w700, color: FanZoneColors.ink)),
          ],
        ),
      ),
    );
  }
}

class _Pad extends StatelessWidget {
  final Widget child;
  const _Pad({required this.child});

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: child);
}
