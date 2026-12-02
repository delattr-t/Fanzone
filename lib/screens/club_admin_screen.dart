import 'package:flutter/material.dart';

import '../models/club.dart';
import '../models/event.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/scarf.dart';
import '../widgets/sticker.dart';
import 'create_event_screen.dart';
import 'event_detail_screen.dart';

/// « C'est mon club » : demande de prise en main, vérifiée à la main.
class ClubClaimScreen extends StatefulWidget {
  final String clubId;
  const ClubClaimScreen({super.key, required this.clubId});

  @override
  State<ClubClaimScreen> createState() => _ClubClaimScreenState();
}

class _ClubClaimScreenState extends State<ClubClaimScreen> {
  final _role = TextEditingController();
  final _proof = TextEditingController();
  final _message = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _role.dispose();
    _proof.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final state = AppScope.read(context);
    final error = await state.claimClub(widget.clubId, roleInClub: _role.text, proof: _proof.text, message: _message.text);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _busy = false;
        _error = error;
      });
      return;
    }
    final accepted = state.managesClub(widget.clubId);
    Navigator.pop(context);
    showFanToast(
      context,
      accepted ? 'C\'est ton club. L\'espace club est ouvert.' : 'Demande envoyée. On te répond sous 48 h.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final club = AppScope.of(context).clubById(widget.clubId);
    final user = AppScope.of(context).user;
    return Scaffold(
      backgroundColor: FanZoneColors.wool,
      appBar: AppBar(title: const Text('C\'est mon club')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            if (club != null) Scarf.club(club.color, label: club.name, height: 40),
            const SizedBox(height: 16),
            Text(
              'Tu fais partie du bureau, du staff ou des bénévoles de ${club?.name ?? 'ce club'} ? '
              'Dis-nous qui tu es et comment le vérifier. Une fois validé, tu tiens la page du club : '
              'présentation, réseaux, annonce, matchs.',
              style: fz(fontSize: 15, color: FanZoneColors.cement, height: 1.45),
            ),
            const SizedBox(height: 20),
            StickerField(controller: _role, label: 'Ton rôle dans le club', hint: 'Présidente, coach, bénévole…'),
            StickerField(
              controller: _proof,
              label: 'Pour vérifier',
              hint: 'contact@monclub.fr ou @monclub sur Instagram',
              keyboardType: TextInputType.emailAddress,
            ),
            Text(
              'Un email du club, ou le compte Instagram du club : on t\'y enverra un mot pour confirmer.',
              style: fz(fontSize: 13, color: FanZoneColors.cement),
            ),
            const SizedBox(height: 16),
            StickerField(controller: _message, label: 'Un mot pour nous (facultatif)', hint: 'Par exemple ce que tu comptes publier', maxLines: 3),
            if (user != null && !user.isSecured) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: FanZoneColors.warningBg, borderRadius: BorderRadius.circular(16)),
                child: Text(
                  'Pense à sécuriser ton compte avec un email (dans ton profil) : sans ça, l\'espace club est perdu si tu changes de téléphone.',
                  style: fz(fontSize: 13, color: FanZoneColors.warning, height: 1.4),
                ),
              ),
              const SizedBox(height: 16),
            ],
            StickerButton(label: _busy ? 'Envoi…' : 'Envoyer ma demande', onTap: _busy ? null : _send),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: FanZoneColors.errorBg, borderRadius: BorderRadius.circular(16)),
                child: Text(_error!, style: fz(fontSize: 14, color: FanZoneColors.error, height: 1.4)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Espace club : chiffres, matchs à valider, annonce, et la page à modifier.
class ClubAdminScreen extends StatelessWidget {
  final String clubId;
  const ClubAdminScreen({super.key, required this.clubId});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final club = state.clubById(clubId);
    if (club == null || !state.managesClub(clubId)) {
      return const Scaffold(body: Center(child: Text('Espace réservé aux responsables du club')));
    }
    final upcoming = state.eventsForClub(clubId).where((e) => !e.isPast).toList();
    final proposed = upcoming.where((e) => !e.verified).toList();
    final verified = upcoming.where((e) => e.verified).toList();

    return Scaffold(
      backgroundColor: FanZoneColors.wool,
      appBar: AppBar(title: const Text('Espace club')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Scarf.club(club.color, label: club.name, height: 44),
          const SizedBox(height: 16),
          StickerBlock(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                _Stat(value: '${state.followersOf(club)}', label: 'fans'),
                _Stat(value: '${upcoming.length}', label: upcoming.length > 1 ? 'matchs à venir' : 'match à venir'),
                _Stat(value: '${state.announcedSupportersOf(clubId)}', label: 'supporters annoncés'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          StickerButton(
            label: 'Modifier la page du club',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EditClubScreen(clubId: clubId))),
          ),
          const SizedBox(height: 10),
          StickerButton(
            label: 'Publier un match',
            color: FanZoneColors.ink,
            outlined: true,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CreateEventScreen(initialClubId: clubId))),
          ),
          const SizedBox(height: 24),
          StickerLabel('Proposés par des fans (${proposed.length})'),
          if (proposed.isEmpty)
            const EmptyHint(emoji: '', text: 'Rien à valider. Quand un fan propose un match de ton club, il apparaît ici.'),
          ...proposed.map((e) => _AdminEventRow(event: e, club: club)),
          const SizedBox(height: 18),
          StickerLabel('Publiés par le club (${verified.length})'),
          if (verified.isEmpty) const EmptyHint(emoji: '', text: 'Aucun match publié pour l\'instant.'),
          ...verified.map((e) => _AdminEventRow(event: e, club: club)),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: fzDisplay(fontSize: 28)),
          Text(label, textAlign: TextAlign.center, style: fz(fontSize: 12, color: FanZoneColors.cement)),
        ],
      ),
    );
  }
}

class _AdminEventRow extends StatelessWidget {
  final FanZoneEvent event;
  final Club club;
  const _AdminEventRow({required this.event, required this.club});

  Future<void> _remove(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Retirer ce match ?', style: fzDisplay(fontSize: 22)),
        content: Text(
          '${event.match} disparaît de FanZone. Les supporters annoncés ne seront pas prévenus.',
          style: fz(fontSize: 14, color: FanZoneColors.cement, height: 1.4),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Annuler', style: fz(fontWeight: FontWeight.w700, color: FanZoneColors.cement))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('Retirer', style: fz(fontWeight: FontWeight.w700, color: FanZoneColors.error))),
        ],
      ),
    );
    if (ok == true && context.mounted) await AppScope.read(context).removeEvent(event.id);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    return StickerBlock(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Pressable(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => EventDetailScreen(event: event, onToggleJoin: () => state.toggleJoinEvent(event.id))),
            ),
            child: Row(
              children: [
                DateBlock(isoDate: event.date),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(event.match, style: fzDisplay(fontSize: 17), maxLines: 2, overflow: TextOverflow.ellipsis),
                      Text('${event.time}, ${event.venue}, ${event.supporters} supporters', style: fz(fontSize: 13, color: FanZoneColors.cement)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (!event.verified)
                TextButton(
                  onPressed: () => state.setEventVerified(event.id, true),
                  child: Text('Valider', style: fz(fontSize: 14, fontWeight: FontWeight.w700, color: FanZoneColors.success)),
                )
              else
                TextButton(
                  onPressed: () => state.setEventVerified(event.id, false),
                  child: Text('Repasser en proposé', style: fz(fontSize: 14, fontWeight: FontWeight.w700, color: FanZoneColors.cement)),
                ),
              const Spacer(),
              TextButton(
                onPressed: () => _remove(context),
                child: Text('Retirer', style: fz(fontSize: 14, fontWeight: FontWeight.w700, color: FanZoneColors.error)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Présentation, lieu, réseaux, annonce, contact, collectif officiel.
class EditClubScreen extends StatefulWidget {
  final String clubId;
  const EditClubScreen({super.key, required this.clubId});

  @override
  State<EditClubScreen> createState() => _EditClubScreenState();
}

class _EditClubScreenState extends State<EditClubScreen> {
  late final Club _club = AppScope.read(context).clubById(widget.clubId)!;
  late final _description = TextEditingController(text: _club.description);
  late final _venue = TextEditingController(text: _club.homeVenue);
  late final _announcement = TextEditingController(text: _club.announcement ?? '');
  late final _contact = TextEditingController(text: _club.contactEmail ?? '');
  late final Map<String, TextEditingController> _links = {
    for (final l in ClubLink.all) l.key: TextEditingController(text: _club.links[l.key] ?? ''),
  };
  late String? _official = _club.officialCollectifId;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _description.dispose();
    _venue.dispose();
    _announcement.dispose();
    _contact.dispose();
    for (final c in _links.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final draft = _club.copyWith(
      description: _description.text,
      homeVenue: _venue.text,
      announcement: _announcement.text,
      contactEmail: _contact.text,
      links: {for (final e in _links.entries) e.key: e.value.text},
      officialCollectifId: _official,
    );
    final error = await AppScope.read(context).saveClub(draft);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _busy = false;
        _error = error;
      });
      return;
    }
    Navigator.pop(context);
    showFanToast(context, 'Page du club enregistrée.');
  }

  @override
  Widget build(BuildContext context) {
    final cols = AppScope.of(context).collectifs.where((c) => c.clubId == widget.clubId).toList();
    return Scaffold(
      backgroundColor: FanZoneColors.wool,
      appBar: AppBar(title: const Text('Page du club')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            StickerField(controller: _description, label: 'Présentation', hint: 'Qui vous êtes, vos équipes, votre ambiance', maxLines: 5),
            StickerField(controller: _venue, label: 'Lieu habituel', hint: 'Stade, gymnase, salle'),
            StickerField(controller: _announcement, label: 'Annonce épinglée', hint: 'Un mot aux supporters, affiché en haut de la page', maxLines: 3),
            StickerField(controller: _contact, label: 'Email de contact', hint: 'contact@monclub.fr', keyboardType: TextInputType.emailAddress),
            if (cols.isNotEmpty) ...[
              const StickerLabel('Collectif officiel du club'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Choice(label: 'Aucun', selected: _official == null, onTap: () => setState(() => _official = null)),
                  ...cols.map((c) => _Choice(label: c.name, selected: _official == c.id, onTap: () => setState(() => _official = c.id))),
                ],
              ),
              const SizedBox(height: 20),
            ],
            Text('Réseaux et liens', style: fzDisplay(fontSize: 22)),
            const SizedBox(height: 4),
            Text('Affichés en boutons sur la page. Laisse vide ce que vous n\'avez pas.', style: fz(fontSize: 13, color: FanZoneColors.cement)),
            const SizedBox(height: 14),
            ...ClubLink.all.map((l) => StickerField(controller: _links[l.key]!, label: l.label, hint: l.hint, keyboardType: TextInputType.url)),
            StickerButton(label: _busy ? 'Enregistrement…' : 'Enregistrer', onTap: _busy ? null : _save),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: FanZoneColors.errorBg, borderRadius: BorderRadius.circular(16)),
                child: Text(_error!, style: fz(fontSize: 14, color: FanZoneColors.error, height: 1.4)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _Choice({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? FanZoneColors.hiVis : FanZoneColors.paper,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? FanZoneColors.hiVis : FanZoneColors.wallDeep, width: 1.5),
        ),
        child: Text(label, style: fz(fontSize: 14, fontWeight: FontWeight.w700, color: FanZoneColors.ink)),
      ),
    );
  }
}
