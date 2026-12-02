import '../models/club.dart';
import '../models/collectif.dart';
import '../models/event.dart';
import '../models/social.dart';

/// Photo complète des données au chargement.
class DataSnapshot {
  final UserProfile? user;
  final List<Club> clubs;
  final List<Collectif> collectifs;
  final List<FanZoneEvent> events;
  final List<Chant> chants;
  final List<ChatMessage> messages;
  final Set<int> joinedEventIds;
  final Set<String> joinedCollectifIds;
  final Set<String> followedClubIds;
  final Set<String> votedChantIds;
  final Map<String, String> myRoles;

  /// Clubs dont l'utilisateur est responsable.
  final Set<String> managedClubIds;

  /// Demandes « C'est mon club » de l'utilisateur, par club.
  final Map<String, ClubClaim> myClaims;

  const DataSnapshot({
    required this.user,
    required this.clubs,
    required this.collectifs,
    required this.events,
    required this.chants,
    required this.messages,
    required this.joinedEventIds,
    required this.joinedCollectifIds,
    required this.followedClubIds,
    required this.votedChantIds,
    required this.myRoles,
    this.managedClubIds = const {},
    this.myClaims = const {},
  });
}

/// Source de données de l'app. Deux implémentations : locale et Supabase.
///
/// Contrat : les compteurs (`supporters`, `members`, `votes`, `followersBase`)
/// renvoyés dans le snapshot n'incluent PAS la contribution de l'utilisateur
/// courant ; `AppState` l'ajoute lui-même à partir des ensembles d'ids.
abstract class FanZoneRepository {
  Future<UserProfile?> currentUser();
  Future<UserProfile> signIn(String name);
  Future<void> updateName(String name);
  Future<void> signOut();

  /// Profil anonyme → compte : envoie un code à [email] pour le rattacher.
  Future<void> requestEmailLink(String email);

  /// Valide le code reçu ; le profil garde ses collectifs, chants et matchs.
  Future<UserProfile> confirmEmailLink(String email, String code);

  /// Nouveau téléphone : envoie un code de connexion à un compte existant.
  Future<void> requestLoginCode(String email);
  Future<UserProfile> confirmLogin(String email, String code);

  /// Pseudo et ville ; lève une erreur si le pseudo est déjà pris.
  Future<void> updateProfile({required String name, String? username, String? city});

  /// Efface le compte et toutes ses données personnelles (exigé par les stores).
  Future<void> deleteAccount();

  Future<DataSnapshot> load();

  Future<void> setEventJoined(int eventId, bool joined);
  Future<void> setCollectifJoined(String collectifId, bool joined);
  Future<void> setClubFollowed(String clubId, bool followed);
  Future<void> setRole(String collectifId, String? roleId);
  Future<ChatMessage> sendMessage(ChatMessage draft);
  Future<Chant> proposeChant(Chant draft);
  Future<void> setVote(String chantId, bool voted);
  Future<FanZoneEvent> createEvent(FanZoneEvent draft);

  /// Page de club : présentation, lieu, liens, annonce, contact (responsables seulement).
  Future<void> updateClub(Club club);

  /// Dépose une demande de prise en main du club, vérifiée à la main.
  Future<ClubClaim> submitClubClaim(String clubId, {required String roleInClub, required String proof, String? message});

  /// Valide ou retire un match de son club (responsables seulement).
  Future<void> setEventVerified(int eventId, bool verified);
  Future<void> deleteEvent(int eventId);

  /// Flux temps réel des messages d'un salon, ou `null` si non supporté.
  Stream<List<ChatMessage>>? watchChannel(String channel) => null;
}
