import 'user.dart';

class HistoriqueEntry {
  final String action;
  final String? commentaire;
  final DateTime dateAction;
  final AppUser? acteur;

  HistoriqueEntry({
    required this.action,
    required this.commentaire,
    required this.dateAction,
    required this.acteur,
  });

  factory HistoriqueEntry.fromJson(Map<String, dynamic> json) {
    return HistoriqueEntry(
      action: json['action'] as String,
      commentaire: json['commentaire'] as String?,
      dateAction: DateTime.parse(json['date_action'] as String).toLocal(),
      acteur:
          json['acteur'] is Map<String, dynamic> &&
              (json['acteur'] as Map).isNotEmpty
          ? AppUser.fromJson(json['acteur'] as Map<String, dynamic>)
          : null,
    );
  }
}

class Demande {
  final int id;
  final String type;
  final DateTime dateDebut;
  final DateTime dateFin;
  final String statut;
  final String? commentaire;
  final AppUser? utilisateur;
  final AppUser? validateur;
  final Map<String, dynamic>? detail;
  final DateTime createdAt;
  final List<HistoriqueEntry> historiques;

  Demande({
    required this.id,
    required this.type,
    required this.dateDebut,
    required this.dateFin,
    required this.statut,
    required this.commentaire,
    required this.utilisateur,
    required this.validateur,
    required this.detail,
    required this.createdAt,
    this.historiques = const [],
  });

  /// L'API renvoie « 14:00:00 » ; on écrit « 14 h » ou « 14 h 30 »,
  /// en espaces insécables pour que l'heure ne se coupe pas en fin de ligne.
  static String _heure(Object? valeur) {
    final parties = (valeur?.toString() ?? '').split(':');
    if (parties.length < 2) return '';
    final heure = int.tryParse(parties[0]) ?? 0;
    return parties[1] == '00'
        ? '$heure\u00A0h'
        : '$heure\u00A0h\u00A0${parties[1]}';
  }

  static String _capitaliser(Object? valeur) {
    final texte = valeur?.toString() ?? '';
    return texte.isEmpty ? texte : texte[0].toUpperCase() + texte.substring(1);
  }

  String get resumeDetail {
    if (detail == null) return '';
    switch (type) {
      case 'conge':
        final jours = detail!['nombre_jours'];
        return '${_capitaliser(detail!['type_conge'])}, $jours jour${jours == 1 ? '' : 's'}';
      case 'permission':
        final motif = detail!['motif']?.toString() ?? '';
        final heures =
            '${_heure(detail!['heure_debut'])} à ${_heure(detail!['heure_fin'])}';
        return motif.isEmpty ? heures : '$motif, $heures';
      case 'materiel':
        final nom =
            (detail!['materiel'] as Map<String, dynamic>?)?['nom'] ?? '';
        final quantite = detail!['quantite'];
        return quantite == 1 ? '$nom' : '$nom, $quantite unités';
      default:
        return '';
    }
  }

  factory Demande.fromJson(Map<String, dynamic> json) {
    return Demande(
      id: json['id'] as int,
      type: json['type'] as String,
      dateDebut: DateTime.parse(json['date_debut'] as String),
      dateFin: DateTime.parse(json['date_fin'] as String),
      statut: json['statut'] as String,
      commentaire: json['commentaire'] as String?,
      utilisateur:
          json['utilisateur'] is Map<String, dynamic> &&
              (json['utilisateur'] as Map).isNotEmpty
          ? AppUser.fromJson(json['utilisateur'] as Map<String, dynamic>)
          : null,
      validateur:
          json['validateur'] is Map<String, dynamic> &&
              (json['validateur'] as Map).isNotEmpty
          ? AppUser.fromJson(json['validateur'] as Map<String, dynamic>)
          : null,
      detail: json['detail'] as Map<String, dynamic>?,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      historiques: (json['historiques'] as List<dynamic>? ?? [])
          .map((e) => HistoriqueEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
