# Onélé

Application web et mobile de gestion des demandes de congés, permissions et matériel.

Trois composants, une seule API :

```
┌──────────────┐                          ┌──────────────┐
│    Mobile    │                          │     Web      │
│   (Flutter)  │                          │   (React)    │
│    Employé   │                          │  Admin / RH  │
└──┬────────┬──┘                          └──┬────────┬──┘
   │        │                                │        │
   │        └────── WebSocket ───┐  ┌────────┘        │
   │  REST/JSON                  ▼  ▼       REST/JSON │
   │                      ┌─────────────────┐         │
   │                      │  Reverb  :8080  │         │
   │                      │  canaux privés  │         │
   │                      └────────▲────────┘         │
   │                               │ diffusion        │
   └──────────────▶┌───────────────┴──────┐◀──────────┘
                   │  API Laravel  :8000  │
                   │    (Sanctum auth)    │
                   └──────────┬───────────┘
                              ▼
              SQLite — un fichier, rien à installer
                  (MySQL en option, voir plus bas)
```

Les deux clients gardent une liaison WebSocket ouverte : une décision prise dans
l'espace web arrive sur le téléphone de l'employé en quelques dizaines de
millisecondes, et inversement (voir [Temps réel](#temps-réel)).

## Démarrage rapide

**Sous Windows, une seule commande, et rien à installer au préalable** :
`onele.bat` télécharge lui-même ce qui manque. Et aucun serveur de base de
données nulle part — Onélé tourne sur SQLite, c'est-à-dire un simple fichier
créé automatiquement.

**Windows** — une seule commande, qui installe ce qui manque puis lance tout,
le mobile compris. Le plus simple est le double-clic sur `onele.bat` depuis
l'Explorateur. Dans un terminal :

```powershell
.\onele.bat        # PowerShell : le préfixe .\ est obligatoire
```

```bat
onele.bat          REM Invite de commandes (cmd.exe)
```

PowerShell refuse par sécurité de lancer un programme du dossier courant sans ce
`.\` : sans lui, il répond « le terme n'est pas reconnu ».

Elle est rejouable sans dommage : ce qui est déjà installé n'est pas réinstallé,
et un service déjà en route n'est pas lancé deux fois.

#### Où cloner, sous Windows

Deux contraintes, faciles à respecter d'un coup :

- **pas dans `C:\Windows\System32`** — protégé en écriture ; c'est le dossier où
  atterrit un PowerShell ouvert en administrateur, d'où l'erreur classique ;
- **un chemin court**. L'archive Flutter contient un chemin de 204 caractères et
  Windows plafonne à 260 : il reste 56 caractères pour le dossier du projet.
  `C:\Users\vous\onele` en consomme 20, tout va bien ; un clone dans
  `OneDrive\Documents\GitHub\...` dépasserait. Le script le vérifie **avant** de
  télécharger et le dit, plutôt que d'échouer après 1,8 Go.

En pratique, `C:\Users\vous\onele` ou `C:\onele` conviennent parfaitement.

**macOS / Linux** — la même chose :

```bash
./scripts/onele.sh
```

Dans les deux cas, une seule commande démarre l'API, le serveur temps réel,
l'espace d'administration **et** l'application mobile, puis affiche l'adresse à
ouvrir sur un téléphone. `Ctrl-C` arrête l'ensemble sous Unix ; sous Windows, il
suffit de fermer les fenêtres.

### Si vous préférez les étapes séparées

| | Windows | macOS / Linux |
|---|---|---|
| Installer seulement | `.\setup.bat` | `./scripts/setup.sh` |
| Démarrer le web | `.\start.bat` | `./scripts/start.sh` |
| Lancer le mobile | `.\mobile.bat` | `cd mobile && flutter run` |

Sur macOS et Linux, Flutter n'est pas téléchargé automatiquement — il s'installe
en une commande avec `brew` ou le gestionnaire de paquets. Sans lui,
`onele.sh` démarre le web et le signale, sans échouer.

`setup` installe les dépendances des trois composants, écrit les fichiers `.env`,
crée la base et y charge le jeu de démonstration. `start` lance l'API, le serveur
temps réel et l'espace d'administration, chacun dans sa fenêtre, puis ouvre
`http://localhost:5173`. Tous sont rejouables sans dommage : rien n'est
réinstallé deux fois, et les données de démonstration ne sont pas recréées.

### Ce qu'il faut avoir avant

#### Sous Windows : rien

`setup.bat` inspecte la machine et **installe lui-même ce qui manque** — PHP,
Node et Composer — dans le dossier `tools\` du dépôt. Il le fait aussi quand les
versions déjà présentes sont trop anciennes : un PHP 8.2, celui de XAMPP par
exemple, est ignoré au profit de celui qu'Onélé télécharge.

Trois propriétés de ce mécanisme méritent d'être dites :

- **rien n'est installé dans le système** — pas de `Program Files`, pas de
  registre, pas de `PATH` modifié ; supprimer le dossier du projet ne laisse
  aucune trace ;
- **aucun droit administrateur** n'est demandé ;
- **rien n'est cassé** : une installation PHP ou Node déjà en place continue de
  fonctionner exactement comme avant, Onélé ne l'utilise simplement pas.

Comptez environ 70 Mo de téléchargement la première fois, une seule fois.

**Flutter** est traité à part, dans `mobile.bat` : l'archive pèse 1,8 Go, on ne
l'impose donc pas à qui veut seulement voir l'espace d'administration. Le
mécanisme est le même — téléchargement automatique dans `tools\`, rien dans le
système.

#### Sous macOS / Linux

Là, les outils sont attendus sur la machine — ils s'y installent en une commande
avec `brew` ou le gestionnaire de paquets de la distribution :

| Outil | Version | Pour quoi |
|---|---|---|
| **PHP** | 8.3 ou plus, extension `pdo_sqlite` active | l'API |
| **Composer** | 2 | les dépendances PHP |
| **Node.js** | 20 ou plus | l'espace d'administration |
| **Flutter** | canal stable, Dart 3.13+ | l'application mobile — *facultatif* |

`./scripts/setup.sh` vérifie chacun de ces points **avant** de commencer et
indique quoi installer, avec le lien, si l'un manque. Le minimum de PHP n'est pas
une exigence d'Onélé : c'est celui de Laravel 13.

### Puis l'application mobile

Une fois `start` en route, dans un quatrième terminal :

```powershell
.\mobile.bat          REM Windows
```

```bash
cd mobile && flutter run    # macOS / Linux
```

`onele.bat` installe Flutter s'il manque, puis choisit sa cible tout seul : un
téléphone Android branché en USB s'il y en a un, sinon un émulateur déjà
démarré, sinon le navigateur.

### Sur un vrai téléphone, sans rien installer dessus

C'est le plus intéressant, et ça ne demande aucune manipulation. Quand
l'application est servie dans le navigateur, elle l'est **sur tout le réseau
local** : le terminal affiche une seconde adresse, du genre

```
Sur un téléphone   http://192.168.1.42:8090
```

Ouvrez-la dans le navigateur du téléphone, sur le même Wi-Fi que le PC. Rien à
installer côté téléphone, pas d'APK, pas de compte.

Aucune configuration non plus : sur le web, l'application déduit l'adresse de
l'API de **celle qui lui a servi la page**. Servie depuis `192.168.1.42:8090`,
elle s'adresse à `192.168.1.42:8000` pour l'API et à `192.168.1.42:8080` pour le
temps réel — voir `hoteServeur` dans
[`mobile/lib/services/api_client.dart`](mobile/lib/services/api_client.dart).

#### Si le téléphone n'y arrive pas

C'est presque toujours le réseau, jamais l'application. Deux causes, dans cet
ordre de fréquence.

**Le pare-feu Windows.** Il bloque les connexions entrantes par défaut : le PC
voit l'application, le téléphone non. `onele.bat` pose la règle lui-même s'il
tourne en administrateur ; sinon il affiche la commande à coller dans un
PowerShell administrateur :

```powershell
New-NetFirewallRule -DisplayName 'Onele (developpement)' -Direction Inbound `
    -Action Allow -Protocol TCP -LocalPort 8000,8080,8090 -Profile Private
```

**L'isolation client.** Les réseaux d'entreprise, d'école et les Wi-Fi publics
empêchent les appareils de se joindre entre eux : chacun accède à Internet, mais
aucun ne voit son voisin. Aucun réglage ne contourne cela.

Le test qui tranche : ouvrez `http://<adresse-du-PC>:8000` sur le téléphone.
C'est une page HTML de 3 Ko, sans JavaScript — si elle échoue alors que le PC
l'affiche, le chemin réseau est bloqué. Pensez à taper le **port** : sans lui, le
navigateur essaie le port 80 et se plaint d'un serveur injoignable.

**La parade universelle : le câble.** Branchez le téléphone au PC en USB et
activez le partage de connexion. Il n'y a plus que deux appareils sur une liaison
directe, sans pare-feu ni isolation possible. L'adresse du PC passe en
`172.20.10.x` — c'est celle-là qu'il faut utiliser. Le Wi-Fi peut rester actif
pour Internet.

Dernière chose à savoir : quand ça marche, **n'importe qui sur le même réseau**
peut ouvrir l'application. Ce sont des données de démonstration, mais autant le
savoir.

*Et non, Expo ne convient pas ici : c'est l'outillage de React Native, alors que
le mobile d'Onélé est écrit en Flutter. L'adresse ci-dessus rend le même
service — l'application sur un vrai téléphone, en quelques secondes.*

---

## Structure du dépôt

| Dossier    | Rôle                                              | Stack                    |
|------------|----------------------------------------------------|---------------------------|
| `backend/` | API REST, authentification, diffusion, base de données | Laravel 13, PHP 8.3+, SQLite ou MySQL, Reverb |
| `web/`     | Interface d'administration (RH / Admin)             | React 19, Vite            |
| `mobile/`  | Application employé (congés, permissions, matériel) | Flutter (Dart 3.13+)      |
| `scripts/` | Installation, démarrage et mobile, Windows et Unix   | PowerShell, Bash          |

## Comptes de démonstration

Chargés par `setup` (ou `php artisan onele:installer`) :

| Rôle    | Email                             | Mot de passe |
|---------|-----------------------------------|--------------|
| Admin   | `admin@onele.test`          | `password`   |
| RH      | `fatou.kone@onele.test`     | `password`   |
| Employé | `moussa.ndiaye@onele.test`  | `password`   |

Le seed crée six comptes (`fatou.kone`, `moussa.ndiaye`, `aminata.traore`, `ibrahim.bamba`, `mariam.sow`, `seydou.camara`, tous en `@onele.test`) et, pour chacun, cinq demandes couvrant les trois types et les trois statuts — de quoi remplir toutes les vues dès le premier lancement.

L'app **web** n'accepte que les comptes `admin` / `rh`. L'app **mobile** est réservée aux comptes `employe`.

---

## 1. Backend (API Laravel)

> Le [démarrage rapide](#démarrage-rapide) fait tout ceci pour vous. Cette
> section décrit ce qui se passe dessous, et comment s'en écarter.

### Prérequis
- PHP 8.3+ avec l'extension `pdo_sqlite` (livrée activée dans les paquets
  officiels Windows, macOS et Linux)
- Composer 2

### Installation

```bash
cd backend
composer install
php artisan onele:installer
```

`onele:installer` fait tout le reste, et sait qu'on peut le relancer :

- crée `.env` depuis `.env.example` s'il manque ;
- génère `APP_KEY` si elle est vide ;
- crée le fichier SQLite `database/database.sqlite` ;
- joue les migrations ;
- charge le jeu de démonstration **uniquement si la base est vide**.

Pour repartir de zéro : `php artisan onele:installer --fresh`.

### Travailler sur MySQL à la place

SQLite est le défaut parce qu'il ne demande aucune installation. Pour MySQL,
décommentez le bloc `DB_*` de `backend/.env`, remplacez la première ligne par
`DB_CONNECTION=mysql`, puis :

```bash
mysql -u root -e "CREATE DATABASE onele CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
php artisan onele:installer --fresh
```

Rien d'autre ne change : les requêtes d'agrégation du tableau de bord sont
écrites pour tourner à l'identique sur les deux moteurs, et la suite de tests
s'exécute sur SQLite.

### Temps réel

Les identifiants du serveur WebSocket sont déjà dans `.env.example` :

```
BROADCAST_CONNECTION=reverb
REVERB_APP_ID=100000
REVERB_APP_KEY=onele-dev-key
REVERB_APP_SECRET=onele-dev-secret
REVERB_HOST=127.0.0.1        # et non « localhost » : voir ci-dessous
REVERB_PORT=8080
REVERB_SCHEME=http
REVERB_SERVER_HOST=0.0.0.0
REVERB_SERVER_PORT=8080
```

`REVERB_HOST` est écrit en `127.0.0.1` et non en `localhost` : sous Windows,
« localhost » se résout d'abord en `::1` alors que Reverb écoute en IPv4, et
les diffusions échoueraient silencieusement.

`php artisan reverb:install` regénère ces valeurs si besoin — il faut alors les
reporter dans `web/.env` (`VITE_REVERB_APP_KEY`) et, pour le mobile, les passer
au lancement : `flutter run --dart-define=REVERB_APP_KEY=…`.

### Lancer le serveur

```bash
php artisan serve --port=8000     # l'API REST
php artisan reverb:start          # le serveur WebSocket, dans un autre terminal
```

L'API est alors disponible sur `http://127.0.0.1:8000/api`, et le serveur de
diffusion sur `ws://127.0.0.1:8080`. Sans ce second processus l'application
reste pleinement utilisable, simplement sans mise à jour instantanée : les
interfaces l'annoncent (« Hors ligne » dans le menu latéral du web).

### Tests

```bash
php artisan test
```

33 tests d'intégration couvrent le flux métier central (soumission, validation,
refus, contrôle d'accès, décrément du stock matériel, double-traitement interdit,
rédaction des notifications de verdict), la diffusion temps réel (évènements émis
sur les bons canaux, cloisonnement des canaux privés, serveur temps réel arrêté), les agrégats de pilotage
(taux, délai, activité hebdomadaire, solde de congés, cloisonnement des activités)
et le compte de l'utilisateur (fiche, mot de passe, sessions ouvertes,
notifications soldées d'un coup).

### Points d'entrée principaux

| Endpoint | Méthode | Accès |
|---|---|---|
| `/api/register`, `/api/login` | POST | Public |
| `/api/demandes` | GET, POST | Authentifié |
| `/api/demandes/{id}/statut` | PATCH | Admin / RH |
| `/api/materiels` | GET, POST, PUT, DELETE | Lecture: tous · Écriture: Admin |
| `/api/utilisateurs` | GET, POST, PUT, DELETE | Admin / RH |
| `/api/notifications` | GET | Propriétaire |
| `/api/notifications/lues` | PATCH | Propriétaire (solde toute la pile) |
| `/api/notifications/{id}/lue` | PATCH | Propriétaire |
| `/api/dashboard`, `/api/historiques` | GET | Admin / RH |
| `/api/mon-activite` | GET | Authentifié (son propre résumé) |
| `/api/profil` | PUT | Authentifié (sa propre fiche) |
| `/api/profil/mot-de-passe` | PUT | Authentifié (exige le mot de passe actuel) |
| `/api/profil/sessions` | GET, DELETE | Authentifié (ses appareils connectés) |
| `/api/broadcasting/auth` | POST | Authentifié (signe l'accès à un canal privé) |

---

## 2. Web (interface d'administration)

### Prérequis
- Node.js 20+

### Installation et lancement

```bash
cd web
cp .env.example .env
npm install
npm run dev
```

Application disponible sur `http://localhost:5173`. `web/.env` porte l'adresse de
l'API et celle du serveur WebSocket :

```
VITE_API_BASE=http://127.0.0.1:8000/api
VITE_REVERB_APP_KEY=onele-dev-key
VITE_REVERB_HOST=127.0.0.1
VITE_REVERB_PORT=8080
VITE_REVERB_SCHEME=http
```

`VITE_REVERB_APP_KEY` doit refléter le `REVERB_APP_KEY` de `backend/.env`.

### Build de production

```bash
npm run build
```

---

## 3. Mobile (application employé)

### Les quatre onglets

| Onglet | Ce qu'on y fait |
|--------|-----------------|
| **Demandes** | Planning de ses absences sur quatre semaines, congés validés dans l'année, délai de réponse moyen, prochaine échéance, liste filtrable par statut, dépôt d'une demande. |
| **Matériel** | Le catalogue de l'inventaire : recherche, filtres par catégorie, état du stock en trois paliers, et dépôt d'une demande avec la référence déjà choisie. |
| **Alertes** | Les notifications reçues, lues ou non. |
| **Profil** | Fiche du compte, activité des six derniers mois, modification des informations, changement de mot de passe, appareils connectés, réglage des alertes en direct, déconnexion. |

Écrans secondaires : détail d'une demande (avec son historique), nouvelle
demande, mes informations, mot de passe, appareils connectés.

### Prérequis
- Flutter, canal stable (Dart 3.13 ou plus)
- Chrome, un émulateur Android, ou un simulateur iOS sur Mac

Il n'y a pas de cible Windows de bureau : sous Windows, `flutter run -d chrome`
est le chemin le plus court — aucun émulateur ni Visual Studio à installer.

### Installation et lancement

```bash
cd mobile
flutter pub get
flutter run          # choisit automatiquement un appareil connecté
```

La clé Reverb par défaut est celle de `.env.example`; pour une autre
installation :

```bash
flutter run --dart-define=REVERB_APP_KEY=votre-cle
```

L'URL de l'API s'adapte automatiquement à la plateforme (voir `lib/services/api_client.dart`) :
- Chrome / simulateur iOS / macOS / Windows → `http://127.0.0.1:8000/api`
- Émulateur Android → `http://10.0.2.2:8000/api` (alias réseau vers l'hôte)
- **Téléphone physique** → l'adresse donnée au lancement par
  `--dart-define=ONELE_HOTE=…` (nom ou IP de la machine qui héberge l'API).

### Installer l'application sur un iPhone

Depuis un Mac avec Xcode, l'iPhone branché en USB et sur le même Wi-Fi :

```bash
./scripts/onele.sh     # dans un premier terminal : API et temps réel
./scripts/iphone.sh    # dans un second : compile et installe
```

Le script désigne le Mac par son nom local (`….local`), qui reste valable quand
son adresse IP change. Si le réseau ne résout pas ces noms, donnez l'IP :
`./scripts/iphone.sh 192.168.1.42`.

Avant la première installation :

1. Sur le Mac, Xcode → Settings → Accounts : ajoutez votre identifiant Apple,
   puis Manage Certificates → + → Apple Development.
2. Sur l'iPhone, activez Réglages → Confidentialité et sécurité → Mode
   développeur.
3. Après l'installation, approuvez le certificat dans Réglages → Général →
   VPN et gestion de l'appareil, et acceptez l'accès au réseau local au premier
   lancement.

Avec un compte Apple gratuit, l'application cesse de s'ouvrir au bout de
7 jours : relancez le script pour la réinstaller.

### Tests et analyse statique

```bash
flutter analyze
flutter test
```

---

---

## Temps réel

Une décision prise dans l'espace web atteint le téléphone de l'employé sans
qu'il ait à rafraîchir quoi que ce soit — et une demande déposée depuis le
mobile apparaît aussitôt dans la liste des RH.

**Transport.** [Laravel Reverb](https://reverb.laravel.com), le serveur
WebSocket officiel de Laravel, tourne à côté de l'API sur le port 8080. Il parle
le protocole Pusher.

**Évènements diffusés** — tous en `ShouldBroadcastNow`, donc sans file d'attente
ni *worker* à faire tourner :

| Évènement | Canal | Déclencheur |
|---|---|---|
| `demande.deposee` | `private-administration` | Un employé dépose une demande |
| `demande.traitee` | `private-utilisateur.{id}` + `private-administration` | Un RH valide ou refuse |
| `notification.recue` | `private-utilisateur.{id}` | Toute notification écrite en base |

Leur charge utile a exactement la forme des réponses REST (`DemandeResource`,
`NotificationResource`) : les clients réutilisent leur parseur sans code
supplémentaire.

**Panne.** Les trois évènements sont aussi en `ShouldRescue` : si Reverb est
arrêté, la demande ou le verdict aboutit quand même et l'échec va au journal.
Chaque annonce attend 2 secondes au plus.

**Autorisation.** Les canaux sont privés. La signature passe par
`POST /api/broadcasting/auth`, placée sous `auth:sanctum` et sous le préfixe
`/api` — les clients à jeton n'ont pas de session web, et le préfixe les fait
bénéficier de la politique CORS déjà en place. Les règles tiennent en deux
lignes dans [`backend/routes/channels.php`](backend/routes/channels.php) : on
n'écoute que son propre canal, et le canal d'administration exige un rôle
`admin` ou `rh`.

**Côté web** ([`web/src/context/RealtimeContext.jsx`](web/src/context/RealtimeContext.jsx)) :
`laravel-echo` + `pusher-js`, une seule connexion pour la session, redistribuée
aux pages par le hook `useRealtimeEvent`. À l'écran : le menu affiche « En
direct », son compteur de demandes en attente bouge, une ligne qui arrive ou
change de statut s'illumine brièvement, et un bandeau annonce chaque dépôt.

**Côté mobile** ([`mobile/lib/services/realtime_client.dart`](mobile/lib/services/realtime_client.dart)) :
le protocole Pusher est parlé directement au-dessus de `web_socket_channel`
(connexion, signature du canal, abonnement, battement de cœur, reconnexion à
intervalle croissant). Ce choix évite un greffon natif, qui aurait exclu Flutter
web. À l'écran : un message en bas d'écran, la pastille rouge sur l'onglet
Alertes, la demande qui change de statut sur place, et le planning qui suit.

Si Reverb n'est pas lancé, les deux applications fonctionnent normalement en
mode requête/réponse ; seules les mises à jour instantanées manquent.

---

## Démo rapide (les trois composants ensemble)

Le plus simple reste `start.bat` (Windows) ou `./scripts/start.sh` (macOS,
Linux), qui ouvre les trois premiers. À la main :

```bash
# Terminal 1 — API
cd backend && php artisan serve --port=8000

# Terminal 2 — Serveur temps réel
cd backend && php artisan reverb:start

# Terminal 3 — Web admin
cd web && npm run dev

# Terminal 4 — Mobile
cd mobile && flutter run -d chrome   # ou -d <id-simulateur/émulateur>
```

Se connecter côté web avec le compte admin, côté mobile avec un compte employé (ou en créer un via "Créer un compte").

**Pour voir le temps réel :** placez les deux fenêtres côte à côte, puis validez
depuis le web une demande appartenant au compte employé connecté sur le mobile.
La bannière et le changement de statut arrivent sur le téléphone sans le
toucher. Dans l'autre sens, déposez une demande depuis le mobile : la ligne
apparaît en tête du tableau des RH.

## Si ça coince

| Symptôme | Cause la plus fréquente | Quoi faire |
|---|---|---|
| `VCRUNTIME140.dll est introuvable` sous Windows | le PHP téléchargé a besoin de la bibliothèque Visual C++ | Installez [vc_redist.x64.exe](https://aka.ms/vs/17/release/vc_redist.x64.exe) puis relancez `setup.bat`. |
| `'php' n'est pas reconnu…` | macOS/Linux : PHP absent du `PATH`, ou terminal ouvert avant l'installation | Rouvrez un terminal ; le `PATH` n'est lu qu'au démarrage. (Sous Windows, `setup.bat` s'en charge seul.) |
| `could not find driver` | macOS/Linux : l'extension `pdo_sqlite` est commentée dans `php.ini` | Décommentez `extension=pdo_sqlite` puis relancez. |
| Le `.ps1` refuse de démarrer | politique d'exécution PowerShell | Passez par `setup.bat` / `start.bat`, qui la contournent proprement. |
| `setup.bat n'est pas reconnu…` sous PowerShell | PowerShell ne lance rien depuis le dossier courant sans préfixe | Tapez `.\setup.bat` (avec le `.\`), ou passez par l'Explorateur. |
| `Accès refusé` / `Permission denied` pendant l'installation | dépôt cloné dans un dossier protégé, `C:\Windows\System32` typiquement | Déplacez-le dans votre dossier personnel, puis relancez. |
| `Address already in use` sur 8000, 8080, 5173 ou 8090 | un ancien lancement tourne encore | Rien à faire : le script réutilise ce qui tourne déjà. Pour repartir de zéro, fermez les fenêtres restées ouvertes. |
| L'espace web affiche « Hors ligne » | `php artisan reverb:start` n'est pas lancé | Démarrez-le ; l'application reste utilisable sans, simplement sans direct. |
| Le mobile ne joint pas l'API depuis un émulateur Android | l'émulateur a son propre `localhost` | Rien à faire : le code bascule seul sur `10.0.2.2`. Sur un **téléphone réel**, lancez avec `--dart-define=ONELE_HOTE=…` ou, pour un iPhone, `./scripts/iphone.sh`. |
| `SQLSTATE… database is locked` | deux processus écrivent en même temps dans SQLite | Rare ici (sessions et cache sont sur fichier). Si cela persiste, passez sur MySQL. |

## Limites connues

- Sur le mobile, une session expirée pendant la consultation d'une demande affiche un message d'erreur générique plutôt qu'une redirection automatique vers l'écran de connexion.
- Pas de tests automatisés pour le web (React) et le mobile au-delà d'un test de rendu — les parcours et l'adaptation aux écrans ont été vérifiés en pilotant les applications réelles dans un navigateur et un simulateur.
- Les notifications temps réel sont **dans l'application** : elles supposent que
  l'app mobile est ouverte. Une notification système reçue téléphone verrouillé
  demanderait de brancher APNs / Firebase Cloud Messaging, ce qui sort du cadre
  du projet ; l'historique reste consultable à la réouverture.
- Reverb tourne ici en clair (`ws://`) sur le réseau local. En production il
  faudrait le placer derrière TLS (`wss://`) et ajuster `REVERB_SCHEME`.
- La réinitialisation de mot de passe par email n'est pas branchée : un compte
  dont on a perdu le mot de passe se remet en marche depuis l'espace
  d'administration. Le changement volontaire, lui, se fait depuis l'onglet
  Profil de l'application mobile.
- Pas de déploiement en production ; le projet est prévu pour un usage local/démo.

## Documentation complémentaire

- **[Guide utilisateur](docs/guide-utilisateur.md)** — parcours détaillé pour les employés (mobile) et pour les RH et administrateurs (web).

## Adaptation aux écrans

Les deux interfaces sont conçues pour tenir du petit téléphone à l'écran large,
en portrait comme en paysage. Vérifié de 320 px à 1920 px de large.

### Web

| Largeur | Navigation | Tableaux |
|---|---|---|
| > 1080 px | menu latéral | grille classique |
| 861 à 1080 px | menu latéral resserré | fiches dès que la colonne se resserre |
| ≤ 860 px | barre haute, onglets défilants | fiches |
| ≤ 560 px | barre compacte (pastille et déconnexion en icônes) | fiches, modales en feuille remontante |

Le passage du tableau à la fiche ne dépend **pas** de la largeur de la fenêtre
mais de celle réellement offerte au tableau, mesurée par une *container query*
sur `.tableau`. C'est nécessaire : le menu bascule à un autre seuil, et les
deux valeurs divergeraient. En mode fiche, chaque cellule reprend son en-tête de
colonne comme étiquette, via `data-label`, dans une colonne de largeur fixe pour
que l'œil relie l'étiquette à sa valeur.

Deux réglages système sont respectés : le thème sombre et « animations
réduites ». Sur écran tactile (`pointer: coarse`), les cibles sont élargies.

### Mobile

Une largeur de lecture commune (560 px) est appliquée par
[`margeLaterale()`](mobile/lib/widgets/common.dart) : sur téléphone elle vaut la
marge habituelle, sur tablette elle recentre le contenu au lieu de l'étirer. La
marge se pose sur le `padding` des listes, ce qui garde le geste de défilement
sur toute la largeur.

Sur écran bas de plafond (téléphone en paysage), la recherche du catalogue et le
calendrier de l'écran de connexion s'effacent pour rendre la hauteur au contenu. L'agrandissement système du texte est honoré jusqu'à 1,4x, au-delà
duquel les lignes déborderaient.

---

## Charte graphique

Onélé reprend deux objets que tout service RH connaît : le planning mural et le
registre des absences. L'interface reste grise et plate ; la couleur ne sert
qu'à agir, à sélectionner et à montrer une absence.

| Jeton | Clair | Sombre (web) | Usage |
|---|---|---|---|
| Fond | `#F6F6F5` | `#111111` | Fond des pages |
| Surface | `#FFFFFF` | `#181818` | Blocs, tableaux, champs |
| Texte | `#1A1A19` / `#52524F` / `#6B6B67` | `#EDEDEC` / `#B0B0AD` / `#92928F` | Trois niveaux, pas un de plus |
| Encre | `#17506E` | `#7DB7D3` | Action principale, sélection, absences du planning |
| Vert / Ocre / Rouge | `#23714A` / `#8A5A0B` / `#B0352C` | `#6FC096` / `#D9A650` / `#EC8A80` | **Réservés aux statuts** (validée / en attente / refusée) |

Pas de dégradé ni de halo. Deux rayons : 8 px pour les contrôles, 12 px pour les
blocs. Les espacements suivent une grille de 4 px.

### Deux éléments communs

- **Le planning des absences.** Quatre semaines, par personne pour les RH, en
  page de calendrier pour l'employé. Une absence validée est pleine, une absence
  en attente est hachurée : la différence se lit sans la couleur.
- **Le feuillet de calendrier.** Le jour en grand, le mois dessous. Il ouvre
  chaque demande dans l'application mobile, et sur le web celles à traiter.

### Typographie

Une seule famille, **IBM Plex Sans** (400, 500 et 600). Les fichiers sont
embarqués des deux côtés, dans `web/src/polices/` et `mobile/fonts/` :
l'affichage ne dépend d'aucun service extérieur.

### Logotype

Un anneau surmonté de son accent, le « Ó » d'Onélé réduit à deux formes. Il est
dessiné (SVG sur le web, `CustomPaint` sur le mobile) et non écrit. L'icône de
l'application reprend le même tracé.

### Statuts et graphiques

Un statut s'écrit toujours en toutes lettres, précédé d'un point : plein quand
la décision est prise, évidé tant qu'elle est attendue. Les graphiques n'ont
qu'une teinte, l'encre, avec un gris pour la série de comparaison, et chacun
donne ses valeurs en texte pour les lecteurs d'écran.

Les définitions vivent dans [`web/src/index.css`](web/src/index.css) (variables
CSS, thèmes clair et sombre) et
[`mobile/lib/theme/app_theme.dart`](mobile/lib/theme/app_theme.dart) (classes
`AppColors` et `AppText`). Les rares animations sont courtes et respectent, sur
le web, le réglage système « animations réduites ».
