import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/social.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/sticker.dart';

/// Les deux parcours par code reçu par email.
enum EmailFlow {
  /// Profil anonyme de ce téléphone → rattaché à un email.
  secure,

  /// Retrouver un compte existant sur un autre téléphone.
  login,
}

/// Email, puis code à 6 chiffres. Pas de mot de passe.
class EmailCodeScreen extends StatefulWidget {
  final EmailFlow flow;
  const EmailCodeScreen({super.key, required this.flow});

  @override
  State<EmailCodeScreen> createState() => _EmailCodeScreenState();
}

class _EmailCodeScreenState extends State<EmailCodeScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;
  String? _error;

  bool get _secure => widget.flow == EmailFlow.secure;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final state = AppScope.read(context);
    final error = _secure ? await state.requestEmailLink(_email.text) : await state.requestLoginCode(_email.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
      if (error == null) _codeSent = true;
    });
  }

  Future<void> _confirm() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final state = AppScope.read(context);
    final email = _email.text.trim();
    final error = _secure ? await state.confirmEmailLink(email, _code.text) : await state.confirmLogin(email, _code.text);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _busy = false;
        _error = error;
      });
      return;
    }
    final nav = Navigator.of(context);
    showFanToast(context, _secure ? 'Compte sécurisé. Tu peux le retrouver avec $email.' : 'Content de te revoir.');
    nav.popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final title = _secure ? 'Sécuriser mon compte' : 'Retrouver mon compte';
    final intro = _secure
        ? 'Ajoute ton email pour retrouver ton profil, tes collectifs et tes chants sur n\'importe quel téléphone. Pas de mot de passe : on t\'envoie un code.'
        : 'Entre l\'email de ton compte : on t\'envoie un code pour te connecter sur ce téléphone.';

    return Scaffold(
      backgroundColor: FanZoneColors.wool,
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Text(intro, style: fz(fontSize: 15, color: FanZoneColors.cement, height: 1.45)),
            const SizedBox(height: 24),
            StickerField(
              controller: _email,
              label: 'Ton email',
              hint: 'prenom@exemple.fr',
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) {
                if (_codeSent) setState(() => _codeSent = false);
              },
            ),
            if (!_codeSent)
              StickerButton(
                label: _busy ? 'Envoi…' : 'Recevoir un code',
                onTap: _busy ? null : _send,
              )
            else ...[
              Text(
                'Code envoyé à ${_email.text.trim()}. Il est valable une heure ; pense à regarder dans les indésirables.',
                style: fz(fontSize: 14, color: FanZoneColors.cement, height: 1.4),
              ),
              const SizedBox(height: 16),
              const StickerLabel('Le code à 6 chiffres'),
              TextField(
                controller: _code,
                autofocus: true,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                textAlign: TextAlign.center,
                style: fzDisplay(fontSize: 34, letterSpacing: 10),
                decoration: const InputDecoration(hintText: '000000'),
                onSubmitted: (_) => _confirm(),
              ),
              const SizedBox(height: 16),
              StickerButton(
                label: _busy ? 'Vérification…' : 'Valider',
                onTap: _busy ? null : _confirm,
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: _busy ? null : _send,
                  child: Text('Renvoyer un code', style: fz(fontSize: 14, fontWeight: FontWeight.w700, color: FanZoneColors.ink)),
                ),
              ),
            ],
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

/// Prénom, pseudo et ville.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final UserProfile _user = AppScope.read(context).user!;
  late final _name = TextEditingController(text: _user.name);
  late final _username = TextEditingController(text: _user.username ?? '');
  late final _city = TextEditingController(text: _user.city ?? '');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await AppScope.read(context).saveProfile(name: _name.text, username: _username.text, city: _city.text);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _busy = false;
        _error = error;
      });
      return;
    }
    Navigator.pop(context);
    showFanToast(context, 'Profil enregistré.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FanZoneColors.wool,
      appBar: AppBar(title: const Text('Mon profil')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            StickerField(controller: _name, label: 'Prénom ou surnom de tribune', hint: 'Thibaut'),
            StickerField(controller: _username, label: 'Pseudo, pour qu\'on te retrouve', hint: 'thibaut.menil'),
            Text(
              '3 à 20 caractères : lettres minuscules sans accent, chiffres, point ou tiret bas.',
              style: fz(fontSize: 13, color: FanZoneColors.cement),
            ),
            const SizedBox(height: 16),
            StickerField(controller: _city, label: 'Ta ville', hint: 'Montreuil'),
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

/// Bloc « Ton compte » du profil : sécuriser, modifier, se déconnecter, supprimer.
class AccountCard extends StatelessWidget {
  const AccountCard({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AppScope.of(context).user;
    if (user == null) return const SizedBox.shrink();
    final secured = user.isSecured;

    return StickerBlock(
      margin: const EdgeInsets.fromLTRB(16, 28, 16, 0),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ton compte', style: fzDisplay(fontSize: 24)),
          const SizedBox(height: 6),
          Text(
            secured
                ? 'Connecté avec ${user.email}${user.username == null ? '' : ', pseudo @${user.username}'}.'
                : 'Ton profil n\'existe que sur ce téléphone. Ajoute ton email pour ne rien perdre si tu en changes.',
            style: fz(fontSize: 14, color: FanZoneColors.cement, height: 1.4),
          ),
          const SizedBox(height: 14),
          if (!secured) ...[
            StickerButton(
              label: 'Sécuriser mon compte',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const EmailCodeScreen(flow: EmailFlow.secure)),
              ),
            ),
            const SizedBox(height: 10),
          ],
          StickerButton(
            label: 'Modifier mon profil',
            color: FanZoneColors.ink,
            outlined: true,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              if (secured)
                TextButton(
                  onPressed: () => _confirmSignOut(context),
                  child: Text('Se déconnecter', style: fz(fontSize: 14, fontWeight: FontWeight.w700, color: FanZoneColors.ink)),
                ),
              const Spacer(),
              TextButton(
                onPressed: () => confirmDeleteAccount(context, secured: secured),
                child: Text(
                  secured ? 'Supprimer mon compte' : 'Tout effacer',
                  style: fz(fontSize: 14, fontWeight: FontWeight.w700, color: FanZoneColors.error),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _confirmSignOut(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Se déconnecter ?', style: fzDisplay(fontSize: 22)),
        content: Text(
          'Tu pourras te reconnecter à tout moment avec ton email.',
          style: fz(fontSize: 14, color: FanZoneColors.cement, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Annuler', style: fz(fontWeight: FontWeight.w700, color: FanZoneColors.cement)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              AppScope.read(context).signOut();
            },
            child: Text('Se déconnecter', style: fz(fontWeight: FontWeight.w700, color: FanZoneColors.ink)),
          ),
        ],
      ),
    );
  }
}

/// Confirmation avant suppression définitive (exigée par l'App Store et Google Play).
Future<void> confirmDeleteAccount(BuildContext context, {required bool secured}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(secured ? 'Supprimer ton compte ?' : 'Tout effacer ?', style: fzDisplay(fontSize: 22)),
      content: Text(
        'Tes messages, chants, votes, collectifs, rôles et matchs suivis seront effacés pour de bon. '
        'Les matchs que tu as publiés restent en ligne, sans ton nom.',
        style: fz(fontSize: 14, color: FanZoneColors.cement, height: 1.4),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text('Annuler', style: fz(fontWeight: FontWeight.w700, color: FanZoneColors.cement)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text('Supprimer définitivement', style: fz(fontWeight: FontWeight.w700, color: FanZoneColors.error)),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;
  final error = await AppScope.read(context).deleteAccount();
  if (error != null && context.mounted) showFanToast(context, error);
}
