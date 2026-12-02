import 'dart:math';

import '../models/club.dart';
import '../models/collectif.dart';
import '../models/event.dart';
import '../models/social.dart';
import 'local_store.dart';
import 'repository.dart';

/// Implémentation 100 % locale : données de démo + blob JSON dans [FanZoneStore].
class LocalRepository extends FanZoneRepository {
  LocalRepository(this._store);

  final FanZoneStore _store;
  final _rng = Random();

  UserProfile? _user;
  final List<FanZoneEvent> _createdEvents = [];
  final Set<int> _joinedEvents = {};
  final Set<String> _joinedCollectifs = {};
  final Set<String> _followedClubs = {};
  final Set<String> _votedChants = {};
  final Map<String, String> _roles = {};
  final List<ChatMessage> _userMessages = [];
  final List<Chant> _userChants = [];
  final Set<String> _managedClubs = {};
  final Map<String, Map<String, dynamic>> _clubEdits = {};
  final Set<int> _verifiedEvents = {};
  final Set<int> _deletedEvents = {};
  bool _loaded = false;

  String _newId(String prefix) =>
      '$prefix-${DateTime.now().millisecondsSinceEpoch}-${_rng.nextInt(99999)}';

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    final data = await _store.load();
    if (data == null) return;
    final u = data['user'];
    if (u is Map<String, dynamic>) _user = UserProfile.fromJson(u);
    for (final e in (data['createdEvents'] as List? ?? const [])) {
      if (e is Map<String, dynamic>) _createdEvents.add(FanZoneEvent.fromJson(e));
    }
    _joinedEvents.addAll(List<num>.from(data['joinedEventIds'] as List? ?? const []).map((n) => n.toInt()));
    _joinedCollectifs.addAll(List<String>.from(data['joinedCollectifIds'] as List? ?? const []));
    _followedClubs.addAll(List<String>.from(data['followedClubIds'] as List? ?? const []));
    _votedChants.addAll(List<String>.from(data['votedChantIds'] as List? ?? const []));
    final roles = data['myRoles'];
    if (roles is Map) roles.forEach((k, v) => _roles[k.toString()] = v.toString());
    for (final m in (data['userMessages'] as List? ?? const [])) {
      if (m is Map<String, dynamic>) _userMessages.add(ChatMessage.fromJson(m));
    }
    for (final c in (data['userChants'] as List? ?? const [])) {
      if (c is Map<String, dynamic>) _userChants.add(Chant.fromJson(c));
    }
    _managedClubs.addAll(List<String>.from(data['managedClubIds'] as List? ?? const []));
    final edits = data['clubEdits'];
    if (edits is Map) edits.forEach((k, v) => _clubEdits[k.toString()] = Map<String, dynamic>.from(v as Map));
    _verifiedEvents.addAll(List<num>.from(data['verifiedEventIds'] as List? ?? const []).map((n) => n.toInt()));
    _deletedEvents.addAll(List<num>.from(data['deletedEventIds'] as List? ?? const []).map((n) => n.toInt()));
  }

  Future<void> _save() => _store.save({
        'user': _user?.toJson(),
        'createdEvents': _createdEvents.map((e) => e.toJson()).toList(),
        'joinedEventIds': _joinedEvents.toList(),
        'joinedCollectifIds': _joinedCollectifs.toList(),
        'followedClubIds': _followedClubs.toList(),
        'votedChantIds': _votedChants.toList(),
        'myRoles': _roles,
        'userMessages': _userMessages.map((m) => m.toJson()).toList(),
        'userChants': _userChants.map((c) => c.toJson()).toList(),
        'managedClubIds': _managedClubs.toList(),
        'clubEdits': _clubEdits,
        'verifiedEventIds': _verifiedEvents.toList(),
        'deletedEventIds': _deletedEvents.toList(),
      });

  @override
  Future<UserProfile?> currentUser() async {
    await _ensureLoaded();
    return _user;
  }

  @override
  Future<UserProfile> signIn(String name) async {
    await _ensureLoaded();
    _user ??= UserProfile(id: _newId('u'), name: name, createdAt: DateTime.now());
    _user!.name = name;
    await _save();
    return _user!;
  }

  @override
  Future<void> updateName(String name) async {
    if (_user == null) return;
    _user!.name = name;
    await _save();
  }

  String? _pendingEmail;

  /// Mode local (démo, tests) : pas d'envoi d'email, tout code à 6 chiffres est accepté.
  @override
  Future<void> requestEmailLink(String email) async {
    await _ensureLoaded();
    _pendingEmail = email.trim();
  }

  @override
  Future<UserProfile> confirmEmailLink(String email, String code) async {
    if (_user == null || _pendingEmail != email.trim()) throw StateError('invalid otp');
    _user!.email = _pendingEmail;
    _pendingEmail = null;
    await _save();
    return _user!;
  }

  @override
  Future<void> requestLoginCode(String email) async {
    await _ensureLoaded();
    if (_user?.email != email.trim()) throw StateError('user not found');
  }

  @override
  Future<UserProfile> confirmLogin(String email, String code) async {
    await _ensureLoaded();
    if (_user?.email != email.trim()) throw StateError('user not found');
    return _user!;
  }

  @override
  Future<void> updateProfile({required String name, String? username, String? city}) async {
    if (_user == null) return;
    _user!
      ..name = name
      ..username = username
      ..city = city;
    await _save();
  }

  @override
  Future<void> deleteAccount() => signOut();

  @override
  Future<void> signOut() async {
    _user = null;
    _createdEvents.clear();
    _joinedEvents.clear();
    _joinedCollectifs.clear();
    _followedClubs.clear();
    _votedChants.clear();
    _roles.clear();
    _userMessages.clear();
    _userChants.clear();
    _managedClubs.clear();
    _clubEdits.clear();
    _verifiedEvents.clear();
    _deletedEvents.clear();
    await _save();
  }

  @override
  Future<DataSnapshot> load() async {
    await _ensureLoaded();
    // Copies : AppState mutera les compteurs (supporters, votes) des objets
    // qu'il reçoit, et ces mutations ne doivent pas être persistées ici.
    final events = [...buildSampleEvents(), ..._createdEvents.map((e) => e.copyWith())]
        .where((e) => !_deletedEvents.contains(e.id))
        .map((e) => _verifiedEvents.contains(e.id) ? e.copyWith(verified: true) : e)
        .toList();
    return DataSnapshot(
      user: _user,
      clubs: sampleClubs.map(_withEdits).toList(),
      collectifs: buildSampleCollectifs(),
      events: events,
      chants: [...buildSampleChants(), ..._userChants.map((c) => Chant.fromJson(c.toJson()))],
      messages: [...buildSampleMessages(), ..._userMessages],
      joinedEventIds: {..._joinedEvents},
      joinedCollectifIds: {..._joinedCollectifs},
      followedClubIds: {..._followedClubs},
      votedChantIds: {..._votedChants},
      myRoles: {..._roles},
      managedClubIds: {..._managedClubs},
    );
  }

  Club _withEdits(Club c) {
    final e = _clubEdits[c.id];
    if (e == null) return c;
    return c.copyWith(
      description: e['description'] as String?,
      homeVenue: e['homeVenue'] as String?,
      links: (e['links'] as Map?)?.map((k, v) => MapEntry(k.toString(), v.toString())),
      announcement: e['announcement'] as String?,
      contactEmail: e['contactEmail'] as String?,
      officialCollectifId: e['officialCollectifId'] as String?,
    );
  }

  @override
  Future<void> setEventJoined(int eventId, bool joined) async {
    joined ? _joinedEvents.add(eventId) : _joinedEvents.remove(eventId);
    await _save();
  }

  @override
  Future<void> setCollectifJoined(String collectifId, bool joined) async {
    if (joined) {
      _joinedCollectifs.add(collectifId);
    } else {
      _joinedCollectifs.remove(collectifId);
      _roles.remove(collectifId);
    }
    await _save();
  }

  @override
  Future<void> setClubFollowed(String clubId, bool followed) async {
    followed ? _followedClubs.add(clubId) : _followedClubs.remove(clubId);
    await _save();
  }

  @override
  Future<void> setRole(String collectifId, String? roleId) async {
    roleId == null ? _roles.remove(collectifId) : _roles[collectifId] = roleId;
    await _save();
  }

  @override
  Future<ChatMessage> sendMessage(ChatMessage draft) async {
    final m = ChatMessage(
      id: _newId('um'),
      channel: draft.channel,
      authorId: draft.authorId,
      authorName: draft.authorName,
      text: draft.text,
      sentAt: DateTime.now(),
    );
    _userMessages.add(m);
    await _save();
    return m;
  }

  @override
  Future<Chant> proposeChant(Chant draft) async {
    final c = Chant(
      id: _newId('uch'),
      collectifId: draft.collectifId,
      title: draft.title,
      lyrics: draft.lyrics,
      rhythm: draft.rhythm,
      authorId: draft.authorId,
      authorName: draft.authorName,
      votes: 0,
      createdAt: DateTime.now(),
    );
    _userChants.add(c);
    await _save();
    return Chant.fromJson(c.toJson());
  }

  @override
  Future<void> setVote(String chantId, bool voted) async {
    voted ? _votedChants.add(chantId) : _votedChants.remove(chantId);
    await _save();
  }

  @override
  Future<FanZoneEvent> createEvent(FanZoneEvent draft) async {
    final ev = draft.copyWith(
      id: DateTime.now().millisecondsSinceEpoch,
      supporters: 0,
      createdBy: _user?.id ?? 'local',
    );
    _createdEvents.add(ev);
    await _save();
    return ev.copyWith();
  }

  @override
  Future<void> updateClub(Club club) async {
    _clubEdits[club.id] = {
      'description': club.description,
      'homeVenue': club.homeVenue,
      'links': club.links,
      'announcement': club.announcement,
      'contactEmail': club.contactEmail,
      'officialCollectifId': club.officialCollectifId,
    };
    await _save();
  }

  /// En mode local, la demande est acceptée tout de suite : on peut essayer l'espace club.
  @override
  Future<ClubClaim> submitClubClaim(String clubId, {required String roleInClub, required String proof, String? message}) async {
    _managedClubs.add(clubId);
    await _save();
    return ClubClaim(clubId: clubId, roleInClub: roleInClub, proof: proof, status: 'accepted');
  }

  @override
  Future<void> setEventVerified(int eventId, bool verified) async {
    verified ? _verifiedEvents.add(eventId) : _verifiedEvents.remove(eventId);
    await _save();
  }

  @override
  Future<void> deleteEvent(int eventId) async {
    _deletedEvents.add(eventId);
    _createdEvents.removeWhere((e) => e.id == eventId);
    await _save();
  }
}
