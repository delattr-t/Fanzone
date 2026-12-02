import 'package:fanzone/data/local_repository.dart';
import 'package:fanzone/data/local_store.dart';
import 'package:fanzone/models/account.dart';
import 'package:fanzone/models/club.dart';
import 'package:fanzone/models/event.dart';
import 'package:fanzone/screens/create_event_screen.dart';
import 'package:fanzone/state/app_state.dart';
import 'package:fanzone/widgets/share_sheet.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryStore implements FanZoneStore {
  Map<String, dynamic>? data;
  @override
  Future<Map<String, dynamic>?> load() async => data;
  @override
  Future<void> save(Map<String, dynamic> d) async => data = d;
}

AppState _state(_MemoryStore store) =>
    AppState(LocalRepository(store), alertsStore: _MemoryStore());

void main() {
  test('rejoindre un event incrémente la jauge et persiste', () async {
    final store = _MemoryStore();
    final state = _state(store);
    await state.load();
    await state.signIn('Thibaut');

    final ev = state.events.first;
    final before = ev.supporters;
    await state.toggleJoinEvent(ev.id);
    expect(ev.joined, isTrue);
    expect(ev.supporters, before + 1);
    expect(state.lastError, isNull);

    // Rechargement depuis le store : l'état est conservé.
    final state2 = _state(store);
    await state2.load();
    expect(state2.userName, 'Thibaut');
    expect(state2.eventById(ev.id)!.joined, isTrue);
    expect(state2.eventById(ev.id)!.supporters, before + 1);
  });

  test('un seul rôle par collectif, capacité respectée', () async {
    final state = _state(_MemoryStore());
    await state.load();
    await state.signIn('Léa');
    final col = state.collectifs.first; // chef déjà pris (1/1)
    await state.toggleJoinCollectif(col.id);
    expect(state.roleIsFull(col, 'chef'), isTrue);
    await state.setRole(col.id, 'tambour');
    expect(state.myRoleIn(col.id), 'tambour');
    await state.setRole(col.id, 'ultra');
    expect(state.myRoleIn(col.id), 'ultra');
    expect(state.roleTaken(col, 'tambour'), col.roleTakenBase['tambour']);
  });

  test('vote sur un chant idempotent après rechargement', () async {
    final store = _MemoryStore();
    final state = _state(store);
    await state.load();
    await state.signIn('Nico');
    final chant = state.chants.first;
    final base = chant.votes;
    await state.toggleVote(chant.id);
    expect(chant.votes, base + 1);
    await state.proposeChant(collectifId: chant.collectifId, title: 'Test', lyrics: 'la la', rhythm: '');
    expect(state.chants.firstWhere((c) => c.title == 'Test').votes, 1);

    final state2 = _state(store);
    await state2.load();
    expect(state2.chants.firstWhere((c) => c.id == chant.id).votes, base + 1);
    expect(state2.chants.firstWhere((c) => c.title == 'Test').votes, 1);
  });

  test('créer un event puis le rejoindre, compteur stable après rechargement', () async {
    final store = _MemoryStore();
    final state = _state(store);
    await state.load();
    await state.signIn('Sofia');
    final draft = state.events.first.copyWith(id: 0);
    final ev = await state.createEvent(draft);
    expect(ev.supporters, 0);
    await state.toggleJoinEvent(ev.id);
    expect(state.eventById(ev.id)!.supporters, 1);

    final state2 = _state(store);
    await state2.load();
    expect(state2.eventById(ev.id)!.supporters, 1);
    expect(state2.eventById(ev.id)!.joined, isTrue);
  });

  test('lien de partage : aller-retour vers l\'identifiant du match', () {
    final ev = buildSampleEvents().first;
    final link = matchLink(ev);
    expect(link, endsWith('#/match/${ev.id}'));
    expect(matchIdFromUri(Uri.parse(link)), ev.id);
    expect(matchIdFromUri(Uri.parse('https://exemple.fr/#/')), isNull);
    expect(matchIdFromUri(Uri.parse('https://exemple.fr/?typo=gazette#/match/12')), 12);
    expect(matchInvite(ev), contains(shareUrl(ev)));
  });

  test('le type de lieu suit le sport choisi', () {
    expect(venueKindForSport('Basketball'), 'gymnase');
    expect(venueKindForSport('Trail'), 'route');
    expect(venueKindForSport('Football'), 'stade');
  });

  test('lien de partage : passe par le service d\'aperçu quand il est configuré', () {
    final ev = buildSampleEvents().first;
    expect(shareUrl(ev, service: ''), matchLink(ev));
    expect(shareUrl(ev, service: 'https://fz.example'), 'https://fz.example/m/${ev.id}');
    expect(shareUrl(ev, service: 'https://fz.example/'), 'https://fz.example/m/${ev.id}');
  });

  test('règles du compte : pseudo, email, code, messages d\'erreur', () {
    expect(validUsername('thibaut.menil'), isTrue);
    expect(validUsername('@Thibaut_93'), isTrue);
    expect(validUsername('th'), isFalse);
    expect(validUsername('thibaut ménil'), isFalse);
    expect(looksLikeEmail('thibaut@exemple.fr'), isTrue);
    expect(looksLikeEmail('thibaut@exemple'), isFalse);
    expect(normalizeCode('123 456'), '123456');
    expect(normalizeCode('12345'), isNull);
    expect(friendlyAuthError(Exception('Email address not authorized')), contains('bêta'));
    expect(friendlyAuthError(Exception('Token has expired or is invalid')), contains('Code incorrect'));
    expect(friendlyAuthError(Exception('duplicate key value violates unique constraint "profiles_username_key"')),
        'Ce pseudo est déjà pris.');
  });

  test('sécuriser son compte, modifier son profil, puis tout supprimer', () async {
    final store = _MemoryStore();
    final state = _state(store);
    await state.load();
    await state.signIn('Thibaut');
    expect(state.user!.isSecured, isFalse);

    expect(await state.requestEmailLink('pas-un-email'), isNotNull);
    expect(await state.requestEmailLink('thibaut@exemple.fr'), isNull);
    expect(await state.confirmEmailLink('thibaut@exemple.fr', '12'), isNotNull);
    expect(await state.confirmEmailLink('thibaut@exemple.fr', '123456'), isNull);
    expect(state.user!.isSecured, isTrue);

    expect(await state.saveProfile(name: 'Thibaut', username: 'Th'), isNotNull);
    expect(await state.saveProfile(name: 'Thibaut', username: '@Thibaut.Menil', city: 'Montreuil'), isNull);
    expect(state.user!.username, 'thibaut.menil');

    final ev = state.events.first;
    await state.toggleJoinEvent(ev.id);
    expect(await state.deleteAccount(), isNull);
    expect(state.user, isNull);
    expect(state.joinedEventIds, isEmpty);
  });

  test('liens de club : propres, et le lien de partage ouvre la page du club', () {
    final club = sampleClubs.first;
    expect(cleanClubLinks({'instagram': 'instagram.com/asmenil', 'website': '  ', 'tiktok': 'pas un lien'}),
        {'instagram': 'https://instagram.com/asmenil'});
    expect(clubIdFromUri(Uri.parse(clubLink(club))), club.id);
    expect(clubIdFromUri(Uri.parse('https://exemple.fr/#/match/3')), isNull);
    expect(shareClubUrl(club, service: 'https://fz.example'), 'https://fz.example/c/${club.id}');
    expect(clubInvite(club, fans: 12), contains(shareClubUrl(club)));
  });

  test('page de club : demande, modification, validation d\'un match proposé', () async {
    final store = _MemoryStore();
    final state = _state(store);
    await state.load();
    await state.signIn('Thibaut');
    final club = state.clubs.first;
    expect(state.managesClub(club.id), isFalse);
    expect(await state.saveClub(club.copyWith(description: 'x')), isNotNull);

    expect(await state.claimClub(club.id, roleInClub: 'P', proof: 'contact@club.fr'), isNotNull);
    expect(await state.claimClub(club.id, roleInClub: 'Présidente', proof: 'contact@club.fr'), isNull);
    expect(state.managesClub(club.id), isTrue);

    expect(await state.saveClub(club.copyWith(contactEmail: 'pas-un-email')), isNotNull);
    expect(
      await state.saveClub(club.copyWith(
        announcement: '  Derby samedi  ',
        links: {'instagram': 'instagram.com/club', 'facebook': ''},
        contactEmail: 'contact@club.fr',
      )),
      isNull,
    );
    final saved = state.clubById(club.id)!;
    expect(saved.announcement, 'Derby samedi');
    expect(saved.links, {'instagram': 'https://instagram.com/club'});

    final draft = buildSampleEvents().first;
    final ev = await state.createEvent(draft.copyWith(id: 0));
    expect(ev.verified, isFalse);
    await state.setEventVerified(ev.id, true);
    expect(state.eventById(ev.id)!.verified, isTrue);
    expect(state.proposedEventsOf(ev.clubId).any((e) => e.id == ev.id), isFalse);

    final again = _state(store);
    await again.load();
    expect(again.managesClub(club.id), isTrue);
    expect(again.clubById(club.id)!.announcement, 'Derby samedi');
    expect(again.eventById(ev.id)!.verified, isTrue);

    await again.removeEvent(ev.id);
    expect(again.eventById(ev.id), isNull);
  });
}
