import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/materiel.dart';
import '../services/onele_api.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/common.dart';

class NewDemandeScreen extends StatefulWidget {
  /// Type présélectionné, et matériel déjà choisi le cas échéant : le
  /// catalogue amène ici avec la ligne déjà remplie.
  final String typeInitial;
  final int? materielInitialId;

  const NewDemandeScreen({
    super.key,
    this.typeInitial = 'conge',
    this.materielInitialId,
  });

  @override
  State<NewDemandeScreen> createState() => _NewDemandeScreenState();
}

class _NewDemandeScreenState extends State<NewDemandeScreen> {
  final _api = OneleApi();

  late String _type = widget.typeInitial;
  bool _submitting = false;
  String? _error;

  // Congé
  DateTime? _debut;
  DateTime? _fin;
  String _typeConge = 'annuel';
  final _nombreJours = TextEditingController();

  // Permission
  DateTime? _datePermission;
  TimeOfDay? _heureDebut;
  TimeOfDay? _heureFin;
  final _motifPermission = TextEditingController();

  // Matériel
  DateTime? _dateMateriel;
  List<Materiel> _materiels = [];
  Materiel? _materielChoisi;
  final _quantite = TextEditingController(text: '1');
  final _motifMateriel = TextEditingController();

  @override
  void initState() {
    super.initState();
    _chargerMateriels();
  }

  Future<void> _chargerMateriels() async {
    try {
      final m = await _api.materiels();
      if (!mounted) return;
      setState(() {
        _materiels = m;
        // La ligne choisie au catalogue n'est retrouvable qu'une fois
        // l'inventaire arrivé : la sélection se pose ici, pas à l'init.
        final vise = widget.materielInitialId;
        if (vise != null) {
          for (final materiel in m) {
            if (materiel.id == vise) _materielChoisi = materiel;
          }
        }
      });
    } catch (_) {
      // L'inventaire reste vide : le formulaire matériel affichera une liste sans option.
    }
  }

  @override
  void dispose() {
    _nombreJours.dispose();
    _motifPermission.dispose();
    _quantite.dispose();
    _motifMateriel.dispose();
    super.dispose();
  }

  Future<DateTime?> _choisirDate(DateTime? initiale) {
    final maintenant = DateTime.now();
    return showDatePicker(
      context: context,
      initialDate: initiale ?? maintenant,
      firstDate: maintenant.subtract(const Duration(days: 30)),
      lastDate: maintenant.add(const Duration(days: 365)),
      locale: const Locale('fr', 'FR'),
    );
  }

  Future<TimeOfDay?> _choisirHeure(TimeOfDay? initiale) {
    return showTimePicker(
      context: context,
      initialTime: initiale ?? TimeOfDay.now(),
    );
  }

  /// Une permission dure rarement zéro minute : l'heure de fin part une heure
  /// après le début, dans la limite de la journée.
  static TimeOfDay? _apres(TimeOfDay? debut) => debut == null
      ? null
      : debut.hour < 23
      ? TimeOfDay(hour: debut.hour + 1, minute: debut.minute)
      : const TimeOfDay(hour: 23, minute: 59);

  String _fmtDate(DateTime? d) =>
      d == null ? 'Choisir une date' : formaterPeriode(d, d);
  String _fmtHeure(TimeOfDay? t) => t == null ? 'Choisir' : t.format(context);
  String _versApi(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _submit() async {
    setState(() => _error = null);

    try {
      switch (_type) {
        case 'conge':
          if (_debut == null || _fin == null || _nombreJours.text.isEmpty) {
            throw 'Indiquez les dates et le nombre de jours.';
          }
          if (_fin!.isBefore(_debut!)) {
            throw 'La date de fin tombe avant la date de début.';
          }
          setState(() => _submitting = true);
          await _api.creerDemandeConge(
            debut: _debut!,
            fin: _fin!,
            typeConge: _typeConge,
            nombreJours: int.parse(_nombreJours.text),
          );
        case 'permission':
          if (_datePermission == null ||
              _heureDebut == null ||
              _heureFin == null ||
              _motifPermission.text.trim().isEmpty) {
            throw 'Il manque une information : tous les champs sont nécessaires.';
          }
          if (_versApi(_heureFin!).compareTo(_versApi(_heureDebut!)) <= 0) {
            throw 'L’heure de fin doit venir après l’heure de début.';
          }
          setState(() => _submitting = true);
          await _api.creerDemandePermission(
            date: _datePermission!,
            heureDebut: _versApi(_heureDebut!),
            heureFin: _versApi(_heureFin!),
            motif: _motifPermission.text,
          );
        case 'materiel':
          if (_dateMateriel == null ||
              _materielChoisi == null ||
              _quantite.text.isEmpty ||
              _motifMateriel.text.trim().isEmpty) {
            throw 'Il manque une information : tous les champs sont nécessaires.';
          }
          setState(() => _submitting = true);
          await _api.creerDemandeMateriel(
            date: _dateMateriel!,
            materielId: _materielChoisi!.id,
            quantite: int.parse(_quantite.text),
            motif: _motifMateriel.text,
          );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nouvelle demande')),
      body: SafeArea(
        left: false,
        right: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            margeLaterale(context, minimum: 16),
            0,
            margeLaterale(context, minimum: 16),
            28,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const TitreSection('Que demandez-vous ?'),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _carteType('conge'),
                    const SizedBox(width: 8),
                    _carteType('permission'),
                    const SizedBox(width: 8),
                    _carteType('materiel'),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              if (_error != null) ...[
                ErrorBanner(message: _error!),
                const SizedBox(height: 18),
              ],

              if (_type == 'conge') _formulaireConge(),
              if (_type == 'permission') _formulairePermission(),
              if (_type == 'materiel') _formulaireMateriel(),

              const SizedBox(height: 28),
              PrimaryButton(
                libelle: 'Envoyer la demande',
                onPressed: _submitting ? null : _submit,
                chargement: _submitting,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Sélecteur de type : trois cases tactiles plutôt qu'un segment étroit.
  Widget _carteType(String type) {
    final actif = _type == type;
    final couleur = actif ? AppColors.encre : AppColors.texte2;

    return Expanded(
      child: Semantics(
        button: true,
        selected: actif,
        child: Material(
          color: actif ? AppColors.encreVoile : AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.controle),
            side: BorderSide(
              color: actif ? AppColors.encre : AppColors.traitFort,
              width: actif ? 1.5 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => setState(() {
              _type = type;
              _error = null;
            }),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
              child: Column(
                children: [
                  Icon(typeIcon(type), size: 22, color: couleur),
                  const SizedBox(height: 6),
                  Text(
                    typeLabel(type),
                    textAlign: TextAlign.center,
                    style: AppText.corps.copyWith(
                      color: actif ? AppColors.texte : AppColors.texte2,
                      fontWeight: actif ? FontWeight.w500 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _formulaireConge() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _typeConge,
          decoration: const InputDecoration(labelText: 'Type de congé'),
          items: const [
            DropdownMenuItem(value: 'annuel', child: Text('Annuel')),
            DropdownMenuItem(value: 'maladie', child: Text('Maladie')),
            DropdownMenuItem(
              value: 'exceptionnel',
              child: Text('Exceptionnel'),
            ),
          ],
          onChanged: (v) => setState(() => _typeConge = v!),
        ),
        const SizedBox(height: 14),
        _champDate('Date de début', _fmtDate(_debut), _debut != null, () async {
          final d = await _choisirDate(_debut);
          if (d != null) setState(() => _debut = d);
        }),
        const SizedBox(height: 14),
        _champDate('Date de fin', _fmtDate(_fin), _fin != null, () async {
          final d = await _choisirDate(_fin ?? _debut);
          if (d != null) setState(() => _fin = d);
        }),
        const SizedBox(height: 14),
        TextField(
          controller: _nombreJours,
          decoration: const InputDecoration(
            labelText: 'Nombre de jours',
            helperText: 'Jours ouvrés, sans les week-ends',
          ),
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
      ],
    );
  }

  Widget _formulairePermission() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _champDate(
          'Date',
          _fmtDate(_datePermission),
          _datePermission != null,
          () async {
            final d = await _choisirDate(_datePermission);
            if (d != null) setState(() => _datePermission = d);
          },
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _champDate(
                'Heure de début',
                _fmtHeure(_heureDebut),
                _heureDebut != null,
                () async {
                  final t = await _choisirHeure(_heureDebut);
                  if (t != null) setState(() => _heureDebut = t);
                },
                icone: Icons.schedule_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _champDate(
                'Heure de fin',
                _fmtHeure(_heureFin),
                _heureFin != null,
                () async {
                  final t = await _choisirHeure(
                    _heureFin ?? _apres(_heureDebut),
                  );
                  if (t != null) setState(() => _heureFin = t);
                },
                icone: Icons.schedule_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _motifPermission,
          decoration: const InputDecoration(
            labelText: 'Motif',
            helperText: 'Rendez-vous médical, démarche administrative…',
          ),
          maxLines: 2,
          textCapitalization: TextCapitalization.sentences,
        ),
      ],
    );
  }

  Widget _formulaireMateriel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _champDate(
          'Date souhaitée',
          _fmtDate(_dateMateriel),
          _dateMateriel != null,
          () async {
            final d = await _choisirDate(_dateMateriel);
            if (d != null) setState(() => _dateMateriel = d);
          },
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<Materiel>(
          initialValue: _materielChoisi,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Matériel'),
          hint: const Text('Choisir dans l’inventaire'),
          items: _materiels
              .map(
                (m) => DropdownMenuItem(
                  value: m,
                  child: Text(
                    '${m.nom} (${m.quantiteDisponible} en stock)',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => _materielChoisi = v),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _quantite,
          decoration: const InputDecoration(labelText: 'Quantité'),
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _motifMateriel,
          decoration: const InputDecoration(
            labelText: 'Motif',
            helperText: 'Équipement du poste, présentation client…',
          ),
          maxLines: 2,
          textCapitalization: TextCapitalization.sentences,
        ),
      ],
    );
  }

  /// Champ tactile ouvrant un sélecteur : rendu identique aux autres champs.
  Widget _champDate(
    String label,
    String valeur,
    bool rempli,
    VoidCallback onTap, {
    IconData icone = Icons.calendar_today_outlined,
  }) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () {
          // Sans cela, le clavier du champ précédent revient après le choix.
          FocusManager.instance.primaryFocus?.unfocus();
          onTap();
        },
        borderRadius: BorderRadius.circular(AppRadius.controle),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            suffixIcon: Icon(icone, size: 19, color: AppColors.texte2),
          ),
          child: Text(
            valeur,
            style: TextStyle(
              fontSize: 15,
              color: rempli ? AppColors.texte : AppColors.texte3,
            ),
          ),
        ),
      ),
    );
  }
}
