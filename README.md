```
   _._   
 o|- -|o This project is licensed under CC BY-NC-SA 4.0 international license.
  ( l )  http://sonaliwan.fr - SIRET 13033319800013
    =    Author: jean-marc "jihem" quere 2026          
```
> L'usage commercial n'est pas couvert par cette licence, contactez **metalab (at) sonaliwan.fr**.

[![](sqlstudio.png)]()

# SQL Studio

Analyser, concevoir, documenter et maintenir des systèmes SQL complexes - SQL Server,
Firebird et DuckDB - sur **une seule carte**, du niveau de l'entreprise jusqu'à
l'instruction SQL. Application Lexis+ multiplateforme (Linux, macOS, Windows), fondée sur
les analyses d'AtlasSQL et de VulcainSQL.

```
wdlexisrt principal.prg [dossier_du_projet] [--demo]
wdlexisrt principal.prg -S 127.0.0.1,1433 -U sa -d MaBase [script.sql …]     # ouvre l'onglet Serveur
wdlexisrt principal.prg -S 127.0.0.1,1433 -U sa -d MaBase -Q "select 1"      # mode texte (ou -i fichier.sql)
```

`--demo` charge un patrimoine fictif dans un projet vide.
Sans dossier, le projet est `~/SQLStudio/Projet` (ou le dernier ouvert).

## Une interface sans arbre ni éditeur central

Tout est un **nœud graphique** : tables, vues, vues matérialisées, procédures, fonctions,
déclencheurs, jobs, packages, types métier, API, flux ETL, fichiers externes, connecteurs.
Chaque nœud se voit, se relie, s'ouvre, s'explore et se modifie ; un nœud peut contenir un
sous-graphe, sans limite de profondeur (module › sous-module › package › procédure › blocs
› blocs imbriqués…).

### La carte fractale (onglet ▦ Carte)

| Niveau | Contenu |
| --- | --- |
| 0 · Entreprise | la carte résumée du patrimoine |
| 1 · Modules | domaines fonctionnels, bases, serveurs |
| 2 · Sous-modules | schémas ou domaines tirés des noms |
| 3 · Objets SQL | bandes de haut en bas : API · jobs · ETL → procédures → fonctions → vues → tables |
| 4 · Flux | les blocs du code (ou les colonnes d'une table), dans la carte même |
| 5 · Instructions SQL | le texte SQL de chaque bloc |

- **Zoom continu** à la molette, autour du pointeur ; un conteneur s'ouvre par fondu
  enchaîné quand il devient assez grand ; glisser pour se déplacer ; vols animés.
- **Liens agrégés au niveau visible** : flux entre modules de loin (avec leur nombre),
  entre objets de près ; couleur selon la nature (lecture, écriture, appel, déclencheur,
  E/S), pointillés pour les dépendances cachées ; sélection : amont en cyan, aval en ambre.
- Fil d'Ariane cliquable, échelle des niveaux 0 à 5, boutons de zoom, mini-carte, légende.
- **Dossiers intelligents** : une procédure complexe porte un onglet de dossier ; le
  double-clic ouvre ses blocs dans une nouvelle vue graphique. Un double-clic sur un appel de
  procédure dans la carte mène à la procédure appelée.
- Recherche instantanée (Ctrl+K), fiche du nœud sélectionné à droite (chemin, mesures,
  amont / aval cliquables, constats, colonnes, documentation).

- **Disposition** (`ST_DISPOSER`) : chaque conteneur range ses enfants dans sa propre
  surface — grille au rapport 1,55 pour les modules, bandes par couche pour les objets d'un
  sous-module ou d'un package. Les coordonnées "monde" rétrécissent avec la profondeur :
  la profondeur n'est limitée que par la précision des nombres.
- **Caméra** `{cx, cy, z}` : écran = (monde − centre) × z + demi-écran. Molette : zoom
  autour du pointeur ; vols animés (interpolation logarithmique du zoom, "bosse" de recul
  pour les grands déplacements).
- **Zoom sémantique** : un conteneur s'ouvre au-delà de ~430 px (fondu de 180 px), sa
  carte résumée s'efface plus vite ; un objet montre ses blocs au-delà de ~300 px, puis le
  SQL de chaque bloc quand un bloc dépasse ~44 px de haut.
- **Liens** : chaque extrémité est remplacée par son "représentant" (l'ancêtre le plus
  profond encore fermé au zoom courant), les liens de même paire sont agrégés ; liens
  ordinaires sous les nœuds, liens de la sélection par-dessus.
- **Rendu** : une minuterie unique (33 ms) dessine quand c'est nécessaire ; les
  événements ne font que demander un rendu (les gestionnaires wdgui pouvant s'exécuter dans
  le désordre, les positions finales sont reprises au relâchement du bouton). Le SVG est
  produit en coordonnées d'écran et chargé dans une toile en mode lecture ; les icônes
  utilisent JuliaMono (glyphes absents de Poppins).
- **Seul le visible est tracé** : un nœud hors fenêtre n'est pas parcouru (ni ses
  descendants), un bloc hors fenêtre est sauté avec toute sa descendance (sa hauteur est
  mise en cache), un lien n'est tracé que si le rectangle englobant de sa courbe touche la
  fenêtre. Ce qui ne dépend pas du déplacement est gardé d'une image à l'autre :
  agrégation des liens (recalculée seulement si le zoom ou la sélection changent), titres
  et pastilles des blocs, disposition de l'éditeur (refaite seulement après une
  modification), SVG de la palette.
- **Peu de surface peinte** : la toile rastérise sur le processeur, et le coût suit la
  surface couverte plus que le nombre de formes. Une surface décorative qui couvre plus de
  30 % de la fenêtre (verre d'un conteneur, bandes de couches, carte d'un objet en gros
  plan) n'est donc pas remplie : seuls son bord, son filet et son titre sont tracés, et les
  bandes deviennent de simples filets. Mesure (fenêtre 1300 × 800) : niveau 1 ≈ 75 → 55 ms,
  niveau 3 ≈ 135 → 60 ms, niveau 5 ≈ 180 → 60 ms par image. Avec `STUDIO_DEBUG=1`, le temps de chaque image est
  écrit dans `studio_debug.log` (dossier temporaire).

#### Liens tirés du code

Pour chaque objet, le contexte des mots-clés (FROM / JOIN, INSERT INTO, UPDATE, DELETE,
MERGE, EXEC, en-tête de déclencheur, EXPORT / IMPORT) qualifie chaque nom connu du projet
(préférence au même module) ; un nom suivi d'une parenthèse est d'abord cherché parmi les
fonctions. Les chaînes qui ressemblent à du SQL sont relues : leurs noms donnent des
**dépendances cachées** ; écrire dans une table porteuse d'un déclencheur ajoute un lien
caché vers ce déclencheur.

#### Analyses

`AN_ANALYSER` (après chaque importation et chaque enregistrement) : déclencheurs implicites,
compteurs amont / aval, code mort et complexité (blocs), cycles (Tarjan itératif sur EXEC,
APPEL, DECLENCHEUR), inutilisés (parcours depuis API, jobs, ETL, connecteurs, déclencheurs ;
à défaut, objets sans appelant), dépendances cachées ; `statut` résume les constats pour les
pastilles de la carte.

### L'éditeur hybride (une vue par onglet, 5 vues par objet)

- **◆ Graphique** : blocs façon Scratch. Palette par familles et couleurs — SQL (bleu :
  SELECT, INSERT, UPDATE, DELETE, MERGE, UPSERT), Contrôle (vert : IF / ELSE, CASE,
  TRY / CATCH), Boucles (orange : WHILE, FOR, FOREACH, CURSOR), Procédures (violet : Call
  Procedure), Fonctions (cyan : Call Function), Données (rouge : Table, View, Materialized
  View), E/S (jaune : CSV, JSON, XML, REST, EMAIL, FTP) — plus une famille "Instructions"
  (DECLARE, SET, transaction, RETURN, RAISE, SQL libre). Glisser-déposer, blocs en C,
  pastilles de paramètres, notes (commentaires) en post-it, dépôt sur la palette pour
  supprimer. Un bloc composé s'ouvre comme un dossier dans son propre onglet.
- **⌨ SQL** : le texte généré dans le dialecte choisi (T-SQL, PSQL Firebird, PL/pgSQL
  DuckDB / PostgreSQL) ; "SQL → Graphe" relit le texte, "Graphe → SQL" le régénère.
- **⇄ Dépendances** : réseau amont / aval de l'objet.
- **≣ Documentation** : Markdown généré puis modifiable, enregistré dans le projet.
- **✦ IA** : expliquer, documenter, dépendances cachées, code mort, optimiser, expliquer le
  bloc sélectionné, place dans les processus, questions libres.

L'inspecteur montre le bloc sélectionné : icône, couleur, paramètres modifiables,
description, note, SQL associé (modifiable lui aussi) ; "Appliquer" réécrit le SQL.
"✓ Enregistrer" remet le code dans le projet : dépendances, analyses et carte suivent.

### Réseau de dépendances, analyses, processus

- **⇄ Réseau** : amont à gauche, aval à droite, profondeur 1 à 4, dépendances cachées
  affichables ; double-clic pour recentrer.
- **◎ Analyses** : cycles d'appels (Tarjan), code mort (instructions inaccessibles,
  conditions constantes, boucles jamais exécutées, blocs vides, variables inutiles), objets
  inutilisés (inaccessibles depuis les points d'entrée), dépendances cachées (SQL dynamique,
  déclencheurs implicites), complexité élevée.
- **☰ Processus** : schéma fonctionnel — chaque point d'entrée (API, job, flux, connecteur)
  suivi jusqu'aux données lues et écrites.
- Export de toute la documentation en Markdown (index, modules, objets, analyses, processus).

## L'atelier SQL (onglet ⛁ Serveur)

![](serveur.png)

L'onglet se connecte à **`serveur[.exe]`**, le serveur SQL en Nim, ou à SQL Server, et reprend toutes les
possibilités de l'application `console[.exe]`. La connexion est écrite en Lexis+ (protocole TDS,
`fils/session.lx`) : ni pilote, ni extension à installer.

| Domaine | Ce que l'on peut faire |
| --- | --- |
| Scripts | un onglet et **une session** par script : transaction, tables `#t`, base courante ; `GO` et `GO n` ; coloration, saisie assistée (tables, colonnes des alias, variables), recherche |
| Exécuter (F5) | la sélection ou tout le script, sans figer l'interface ; annuler (Maj+F5) ; erreurs soulignées dans le texte |
| Résultats | plusieurs jeux, cellule entière, copie, export `.csv`, `.tsv`, `.json` |
| Mesurer (F7) | arbre des volumes de chaque lot, et conseils avec leur script |
| Déboguer (Alt+F5) | pas à pas, entrer, sortir, points d'arrêt conditionnels, variables modifiables, espions, pile d'appels, flux, évaluation dans la session arrêtée |
| Explorateur | bases, tables, vues, procédures, fonctions, séquences, synonymes, schémas XML, index Lucene, déclencheurs, comptes, audits, serveurs liés, travaux de l'Agent |
| Actions (clic droit, Espace) | lire, compter, modèles, `ALTER`, `CREATE TABLE`, importer, sauvegarder, restaurer, index, débloquer un compte… |
| Outils (F2) | surveiller, entretenir, modèles de scripts |
| Définition (F12) | le code d'un module en `ALTER`, le script d'une table |

Une action ne modifie jamais les données d'elle-même : elle ouvre un script à relire avant F5. Seules les
lectures partent tout de suite, avec les ordres donnés à un travail de l'Agent.

Mot de passe : demandé à la connexion, ou lu dans la variable `SQLNIM_MDP` ; il n'est jamais enregistré.
Le débogueur, les conseils et les index Lucene demandent le serveur en Nim.

**Le lien avec la carte.** Clic droit sur une base › *Importer dans la carte* (ou ⇣ Importer › *Base du
serveur connecté*) : une nouvelle importation remplace la précédente et garde les documentations écrites. Dans l'éditeur
hybride, **⛁ Publier** ouvre le code des blocs en `CREATE OR ALTER`, prêt à être exécuté.

## Importer un patrimoine

| Source | Ce qui est repris |
| --- | --- |
| Projet AtlasSQL (`atlas.duckdb`) | objets SQL Server, définitions, colonnes, dépendances, jobs |
| Projet VulcainSQL (`vulcain.duckdb`) | idem pour Firebird (PSQL) |
| Base DuckDB | tables, vues, macros, séquences, clés primaires et étrangères |
| Scripts `.sql` | un fichier ou un dossier : T-SQL (GO), PSQL (SET TERM), SQL DuckDB |
| Base du serveur connecté | onglet Serveur : serveur SQL en Nim ou SQL Server, sans extension |
| SQL Server en direct | extension DuckDB "mssql" (lecture seule) |
| Firebird en direct | pilote natif du runtime (lecture seule) |

Après chaque importation, la carte, les dépendances, les graphes internes et la
documentation sont générés automatiquement. Les bases d'origine ne sont jamais modifiées ;
aucun mot de passe n'est enregistré.

## Concevoir à partir d'une description

"✦ Concevoir" génère une procédure complète à partir d'une phrase, par exemple
*Créer une procédure de génération de facture avec contrôle TVA et validation client* :
contrôles en tête (client existant et actif, taux de TVA valide), calcul des montants,
transaction, en-tête et lignes, mise à jour de la commande, gestion d'erreurs. Les tables
et colonnes du projet sont reconnues par leur nom. La procédure s'ouvre en brouillon dans
l'éditeur hybride, dans le dialecte choisi.

## Assistant

Le moteur intégré (sans modèle) fournit toujours les faits : il lit les blocs, les liens et
les constats. Menu IA › Moteur de l'assistant : un **modèle local GGUF** (paquet llm, rien
ne quitte le poste) ou un **serveur compatible OpenAI** (Ollama, LM Studio, llama.cpp,
mlx_lm.server…) peut rédiger les réponses à partir de ces faits et générer les procédures ;
la clé éventuelle est lue dans une variable d'environnement.
IA › Arrêter la rédaction interrompt un modèle local en cours de calcul : la réponse du
moteur intégré est alors affichée. Fermer la fenêtre pendant une rédaction l'interrompt
aussi, sans attendre la fin du calcul.

## Raccourcis

Molette : zoom · glisser : déplacer · double-clic : entrer / ouvrir · clic droit : actions ·
Entrée : ouvrir · Échap : remonter · Origine : vue globale · Ctrl+1…6 : niveaux 0 à 5 ·
Ctrl+K : chercher · Ctrl+S : enregistrer · Ctrl+W : fermer l'éditeur · F5 : analyses.

Dans l'onglet Serveur : F5 exécuter · Maj+F5 annuler · F7 mesurer · Alt+F5 déboguer · F9 point d'arrêt ·
F10, F11, Maj+F11 pas, entrer, sortir · F12 définition · F2 outils · Alt+1…5 volets (liste complète :
Aide › Raccourcis clavier).

## Limites connues

- La conversion entre dialectes est **assistée** : structure de contrôle, variables,
  appels, transactions et erreurs sont traduits ; les fonctions propres à un moteur
  (SCOPE_IDENTITY, TOP, DATEADD…) restent à relire. Le texte généré l'indique.
- Les blocs reconnaissent les formes courantes de T-SQL, PSQL et PL/pgSQL ; un passage non
  reconnu est conservé tel quel dans un bloc "SQL".
- Dépendances : les noms cités dans le code et dans les chaînes (SQL dynamique) ; un nom
  construit à l'exécution reste invisible.
- Les connexions directes (SQL Server, Firebird) suivent les mêmes chemins qu'AtlasSQL et
  VulcainSQL ; l'import d'un projet AtlasSQL / VulcainSQL est la voie recommandée pour les gros patrimoines.

- Onglet Serveur : la connexion se fait **en clair**, ou chiffrée en TDS 8 si le poste reconnaît le certificat
  du serveur (un certificat auto-signé doit être ajouté à ceux du système). Le chiffrement TDS 7, celui des
  serveurs qui l'exigent sans accepter TDS 8, n'est pas pris en charge.
- Onglet Serveur : 100 000 lignes gardées par résultat (export), 5 000 affichées ; `varchar` des pages de
  codes asiatiques non décodé (les `nvarchar` le sont).

## Modules

| Fichier | Rôle |
| --- | --- |
| `principal.prg` | fenêtre, barre d'outils (recherche, niveaux 0–5), onglets, fiche, commandes |
| `menus.prg` | menus, raccourcis, dialogues d'importation et de conception, projets |
| `entrepot.prg` | projet DuckDB `studio.duckdb`, réglages `~/.sqlstudio.json`, outils de texte |
| `catalogue.prg` | genres de nœuds, couches, familles de blocs, thèmes sombre / clair |
| `modele.prg` | modèle en mémoire (`STU`), disposition fractale |
| `carte.prg` | carte fractale : caméra, zoom sémantique, liens agrégés, habillage, souris, clavier |
| `reseau.prg` | réseau amont / aval (onglet Réseau et vue Dépendances des éditeurs) |
| `blocs.prg` | moteur de blocs : SQL → modèle → SQL, trois dialectes |
| `editeur.prg` | éditeur hybride : blocs Scratch, inspecteur, SQL, dépendances, documentation, IA |
| `importation.prg` | AtlasSQL, VulcainSQL, DuckDB, scripts, SQL Server, Firebird ; liens tirés du code |
| `analyses.prg` | cycles, code mort, inutilisés, dépendances cachées, processus, voisinage |
| `ia.prg` | assistant : moteur intégré, modèle GGUF ou serveur OpenAI, génération de procédures |
| `documentation.prg` | fiches Markdown, export, onglet Processus (schéma fonctionnel) |
| `demo.prg` | patrimoine de démonstration fictif |
| `serveur.prg` | onglet Serveur : connexion, scripts, exécution, résultats, arbre des volumes, conseils, mode texte |
| `explorateur.prg` | explorateur, actions, outils, définition, lien avec la carte |
| `debogueur.prg` | débogueur T-SQL pas à pas |
| `fils/session.lx` | code du fil d'une session SQL (protocole TDS) ; lu comme un fichier de données |

## Projet (`studio.duckdb`)

| Table | Contenu |
| --- | --- |
| `noeuds` | tout nœud : `id`, `parent`, `niveau`, `genre`, `nom`, `module`, `sousmodule`, `dialecte`, `definition`, `doc`, mesures, `statut`, `couche` |
| `liens` | `de`, `vers`, `nature` (SELECT, INSERT, UPDATE, DELETE, MERGE, EXEC, APPEL, DECLENCHEUR, FK, ES), `cachee`, `origine` |
| `colonnes` | colonnes des tables et vues (`pk`, `fk_vers`, `nullable`) |
| `constats` | résultats des analyses (`genre`, `niveau`, `message`, `detail`) |
| `sources` | importations réalisées |
| `ia_cache`, `meta`, `journal` | divers |

La hiérarchie est uniforme : ENTREPRISE (niveau 0) › MODULE (1) › SOUSMODULE (2) › objets
(3, et 4 dans un package). Les niveaux 4 "Flux" et 5 "Instructions" sont calculés à la
volée à partir du code (modèle de blocs mis en cache par objet).

### Encore une chose !
Un p'tit geste qui peut - grandement - nous aider... \[La caféïne c'est important pour une équipe de neuro-atypiques : TSA, TDAH, TAG, HPI et/ou THPI (membres de **mensa.fr** et de **triplenine.org**).\]

[![Buy Me a Coffee](buymeacoffe-fre.png)](https://buymeacoffee.com/sonaliwan.fr)
