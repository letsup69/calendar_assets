# Bilan de santé du code : Pilotage et portail (27/12)

Lecture seule. Aucun fichier des dépôts modifié (`git status` vide des deux côtés), ni suite de tests ni parcours lancés, aucun appel réseau.
Scripts d'analyse : ce dossier (`graph.mjs`, `rare.mjs`, `dead.mjs`, `routes2.mjs`, `css.mjs`, `fn.mjs`, `n1.mjs`, `plan.mjs`, `cols.mjs`).
Tailles « gz » : gzip fichier par fichier, en local (Cloudflare compresse autrement : ordre de grandeur).

## 1. Poids et démarrage

| | Pilotage | Portail |
|---|---|---|
| JS (hors pdfjs) | 191 fichiers, 3,15 Mo (1 047 Ko gz) | 52 fichiers, 577 Ko (208 Ko gz) |
| Imports statiques au démarrage | 158 modules, 2,35 Mo (796 Ko gz) | 19 modules, 134 Ko (54 Ko gz) |
| À la demande | 33 modules, 802 Ko (250 Ko gz) | 33 modules, 443 Ko (154 Ko gz) |
| `modulepreload` | 156 (= toute la chaîne statique) | 34, 378 Ko (137 Ko gz) : app.js + l'accueil, voulu (`tools/modules-preload.mjs`) |
| CSS | 10 fichiers, 655 Ko (135 Ko gz), dont `pilotage.css` 593 Ko (115 Ko gz) | 9 fichiers, 210 Ko (49 Ko gz), dont `style.css` 177 Ko |

### 15 plus gros JS de Pilotage (Ko) — B = au démarrage
contenu 138 B, agenda 125 B, finances 119, page-client 113 B, tournage 110 B, reglages 98, devis 91, pilotage.js 86 B, portail 69, publications 64 B, pipeline 58, montage 57 B, fiche-client 56 B, fiches/projet 50 B, edito 45 B.
CSS : pilotage 593, theme-noel 36, socle/jetons 6, feuille 5, facons 5, ma-journee 5, rubriques 2, etiquette 1, etats 1, champ 1.
Portail JS : tiroir 67, calendrier 40, planning 34, demo-donnees 34, medias 32, accueil 24, validation 22, app 21, televersement 20, rapport 18, reseau 14, regles 14, feed 14, socle-champ 12, photos-tournages 12.

### Constats
- **Les commentaires pèsent environ 28 % du JS transféré au démarrage** : en retirant seulement les lignes et blocs de commentaire entiers, 796 → 574 Ko gz (Pilotage), 53 → 31 Ko gz (portail), `pilotage.css` 116 → 91 Ko gz. Mesure par expression régulière (`rare.mjs`) : ordre de grandeur. `public/` est servi tel quel ; il faudrait une étape de construction au déploiement, sans dépendance npm.
- **Écrans rares chargés au démarrage** (`rare.mjs`, poids exclusif : ce qui disparaît de la chaîne si on les passe en `import()`) :
  - retouche photos, explorateur, recadrage, choix de photo, orthographe, export stories : 159 Ko (58 Ko gz) ;
  - les mêmes moins l'export, plus `story-rangee`, `aide` (34 Ko), `ads` (44 Ko), `stats` (31 Ko), `documents-tournage` (30 Ko), `script` : 323 Ko (108 Ko gz) ;
  - la fiche contenu (`vues/contenu.js`) et ses dépendances exclusives : 227 Ko (73 Ko gz), mais 6 modules l'importent.
- **Chaque ouverture revalide tous les fichiers** : `public/_headers` met `/assets/*` en `no-cache` (choix écrit et motivé, lignes 18-25), soit environ 165 requêtes conditionnelles. Le portail est lui en `immutable`. Le commentaire de `public/index.html` (au-dessus des feuilles de style) dit l'inverse (« gardé un an ») : périmé, comme l'en-tête de `tools/tests/assets-immutable.mjs`.

## 2. Code mort

Méthode : `export` croisés avec la présence du nom ailleurs. C'est une borne basse (un nom courant passe pour utilisé).
- Pilotage : 4 336 exports ; 522 exports inutiles (utilisés seulement dans leur fichier, sans effet sur le poids) ; 450 exportés pour les tests et utilisés aussi en interne (normal).
- **Morts, zéro usage** (vérifié par `grep -rnw`) : `titreAbsence` (`composants/absences-contenu.js:85`), `requetesEnCours` (`garde.js:28`), `etiqEnvoi` (`vues/envois.js:77`), alias `heureDeMinutes` (`preparation.js:122`).
- Utilisés par les seuls tests : 44 côté Pilotage (surtout des `oublier…` de remise à zéro, normaux). `lib/miroir/ecriture.js` entier : aucun code de production ne l'importe, seuls `tools/tests/schema-miroir.mjs` et `secret-chez-nous.mjs`.
- **Portail : environ 227 lignes de serveur ne servent plus qu'aux tests** : `lib/lecture-pages.js` 174 lignes (`fetchFiche:544`, `fetchPageFichiers:640`, `fetchFichiers:694`, `fetchPieceFichier:754`, `fetchContacts:794`, `fetchContact:836`, `adresseFraiche:80`) ; `lib/ecriture-pilotage.js` 53 lignes (`ecrireFiche:185`, `creerContact:206`, `modifierContact:220`, `archiverContact:233`, `creerFichierMarque:249`).
- **Portail : `public/assets/televersement.js`** (321 lignes, 19,6 Ko, 7 Ko gz, préchargé) : copie complète du composant de Pilotage, seul `tiroir.js:13` l'importe, pour `controlerFichiers` et `direRefus`.
- Fichiers jamais importés : aucun autre que ci-dessus.

### Routes
132 routes Pilotage, 38 portail : toutes sont nommées quelque part. En exigeant un appelant qui soit un écran, le portail, le cron ou un plugin :
- `/api/portail/methode` et `/api/portail/logo` : aucun appelant trouvé (seulement la liste d'accès `lib/equipe.js` et des tests). Candidates au retrait, à confirmer avec le patron (l'écran « Notre méthode » a-t-il disparu volontairement ?).
- `/api/medias/r2`, `/api/medias/nas` : aucun écran ; ce sont des gestes d'admin à la main (commentaires de `lib/nas.js:45,535`). À vérifier.
- Faux positifs écartés : `google/callback` (OAuth), `medias/depot|fichier`, `photos/explorer`, `portail/visuel`, `donnees-portail/photos/*` (adresses construites), `/api/document` du portail.

### CSS
- `pilotage.css` : 2 429 classes, **36 absentes de tout JS/HTML**, 73 règles entièrement mortes, 7,1 Ko (1,2 %). 83 autres classes peuvent venir d'un nom construit (`x-${…}`) : non comptées.
- Les 30 premières (classe:ligne) : phases:1009, filtres-ligne:1142, deduit:1246, pastille-compte:1706, pf:2007, a-creer:2615, alertes-membres:2904, formule-abonnement:3070, formule-oneshot:3071, programmer-tournage:4052, ft-quand:4191, ft-equipe:4192, ft-large:4199, ft-jusquau:4201, ft-ligne:4241, ft-statut:4338, billets-depot:4499, en-depot:4504, ftl-espace:4885, ftl-documents:4897, rv-aide-large:5434, ab-c-engagement:6368, tm:6462, tm-suit:6483, tm-minutes:6498, tm-nb:6500, tm-pied:6502, tm-espace:6503, zone-docs:6520, ph-sous-titre:6654.
- Portail : `public/assets/methode.css` (13 Ko) porte tout sous `.methode-doc`, classe que je n'ai trouvée dans aucune page ; aucune page trouvée ne charge ce fichier (90 règles, 11 Ko). `socle-etats.css` : 4 classes `vide-*` non utilisées au portail (normal, socle partagé).

## 3. Doublons
- `lib/socle/` : **identique** (`node tools/socle/recopier.mjs … --verifier` : « la copie exacte » ; `diff -rq` vide). Côté écran, seuls écarts : la réécriture des imports `./x.js` → `./socle-x.js`, attendue.
- Entre dépôts, hors socle : 47 groupes de fonctions au corps identique, environ 320 lignes en trop. Surtout le téléversement (`suiviEnvoi` 63 l, `brancherZoneDepot` 40, `envoyerPlusieurs` 32, `envoyerAvecProgres` 27…), `avecContenuAncien`, `getCookie`, `json`, `propositionDe`.
- Dans Pilotage : 31 groupes, seulement ~77 lignes (petits utilitaires d'une ligne) : `qui` (8 + 3 copies dans `functions/api/`), `empreinteTexte` (serveur et écran), `tableAbsente` (4), `horsReseaux` (3), `estTournage` (3), `prenomDe` (3), `court` (3).
- Formatage des euros : 5 `euros`, 3 `euro`, 2 `eur`, mais de sens différents (arrondi, centimes, affichage). Pas un vrai doublon, des noms trompeurs.
- Dates : 121 appels `toLocaleDateString` / `toLocaleTimeString` / `Intl.DateTimeFormat` dans 62 fichiers (portail : 19 dans 15), alors que `lib/socle/commun.js` a `dateFr`, `jourLong`, `jourCourtSemaine`. Je n'ai pas vérifié lesquels sont remplaçables.
- `sansAccents` : 15 `normalize('NFD')` hors socle dans Pilotage (dont `lib/billets.js:190`, `lib/trajets.js:19`, `lib/programmation.js:192`, `vues/pipeline.js:755`, `vues/devis.js:922`), 2 au portail.

## 4. Base de données
- 756 requêtes littérales extraites, 519 passées à `EXPLAIN QUERY PLAN` sur le schéma reconstruit (`tools/base-essai-schema.mjs`). 70 parcourent une table entière malgré un `WHERE` : toutes sur des tables petites à l'échelle d'une agence (`miroir_tournages` 10, `pilotage_journal` 6 purge bornée, `miroir_clients` 5, `clients` 5, `pilotage_parametres` 5 en `LIKE` préfixe, `medias_r2` 5). **Pas d'index à ajouter d'urgence.** `pilotage_parametres` sert de fourre-tout : sa taille réelle est à vérifier en production.
- N+1 : rien de net sur `planning`, `taches`, `tableau`, `notifications` (lectures par paquets, `parPaquets`). Restent des boucles bornées : `lib/communication.js:233` (10 au plus), `functions/api/tableau.js:231` (un projet par affaire signée, rare), `lib/google.js:814` (une page par tournage hors fenêtre, sous budget).
- `SELECT *` : 53, surtout sur des lignes lues une à une ou des tables courtes. `lib/miroir/lecture.js:245` lit toutes les colonnes (dont `brut`), nécessaire pour reconstruire les pages.
- 757 colonnes : 3 jamais nommées dans le code (`users.must_reset`, `pilotage_migrations.faite_le`, `medias_r2.page_modifiee_le`). `alert_recipients` reste en base sans servir (`functions/api/portail/alertes.js:7-8`). Gain nul en vitesse.

## 5. Fichiers et fonctions trop gros

| Fichier (lignes) | Ce qu'on pourrait en sortir |
|---|---|
| pilotage.css 7 364 | une feuille par écran, à commencer par les écrans d'admin chargés à la demande |
| vues/contenu.js 1 935 | les onglets de la fiche contenu (une seule fonction fait 1 463 lignes) |
| vues/finances.js 1 889 | abonnements, rangement/rapprochement Qonto, relances |
| vues/agenda.js 1 811 | la fiche d'événement (`ouvrirEvenement`, 488 l) |
| vues/page-client.js 1 731 | un module par section de la page |
| lib/finances.js 1 719 | `agregerFinances` (1 354 l) en une fonction par bloc de l'écran |
| vues/tournage.js 1 604 | la fiche (917 l) ; backup et cartes CF |
| pilotage.js 1 514 | routage d'adresse et thème/taille |
| vues/devis.js 1 406 | l'éditeur de devis, à part de la liste |
| vues/reglages.js 1 369 | santé, synchro, signalements, journal |
| lib/story-visuels.js 1 193 | rattrapages et reprises, à part de la rangée |
| lib/google.js 1 096 | OAuth, à part de la passe de synchro (`passe`, 310 l) |
| lib/pilotage.js 1 060 | le calcul du tableau (`agreger`, 701 l) |
| vues/portail.js 1 030 | un module par onglet |
| vues/publications.js 1 006 | calendrier de programmation, « à planifier » |
| lib/production.js 890, fiche-client.js 875, migrations.js 850, sauvegarde.js 843, pipeline.js 841, photos-nas.js 828, montage.js 826, photos-retouche.js 804 | respectivement : pipe ; charte ; les vieilles modifications déjà appliquées (tableau de ~680 l) ; la restauration ; feuilles de signature ; l'explorateur ; backups one-shot ; la demande de retouche |

Portail : `style.css` 4 664, `vues/tiroir.js` 1 371 (les retours, 256 l), `calendrier.js` 869, `lecture-pages.js` 862 (dont 174 mortes).

Fonctions de plus de 150 lignes : 25 dans Pilotage, 6 au portail. Top 15 : `ouvrirFicheContenu` contenu.js:367 (1 463) ; `agregerFinances` lib/finances.js:366 (1 354) ; `ouvrirFicheTournage` tournage.js:548 (917) ; `brancher` contenu.js:1011 (816, imbriquée dans la première) ; `agreger` lib/pilotage.js:360 (701) ; `ouvrirEvenement` agenda.js:499 (488) ; `monterRangee` story-rangee.js:73 (478) ; `ouvrirScript` script.js:38 (371) ; `ouvrirProjetFiche` fiches/projet.js:333 (317) ; `calculerDevis` devis/moteur.js:245 (315) ; `passe` google.js:787 (310) ; `monterBillets` billets.js:174 (271) ; `monterExplorateur` explorateur-photos.js:65 (269) ; `monter` documents-tournage.js:163 (268) ; `vueStats` stats.js:151 (220). (Longueurs mesurées à l'accolade fermante.)

## 6. Tests
- 342 entrées dans `tools/tests/`. Durée écrite dans `tools/tests/tous.sh:6-8` : plus de 7 minutes un par un, « à peine plus d'une » en parallèle. CI : plafonds de 10 min (tests) et 60 min (parcours, manuels).
- Attentes fixes : **464 `waitForTimeout` dans 36 fichiers**, 462 chiffrées pour **336 s cumulées** (environ 1 min 25 à quatre en parallèle). `parcours.mjs` : 286, et 15 238 lignes.
- 10 plus longues : `parcours-photos.mjs:267` 17 s ; `parcours.mjs:5367` 4,5 s ; `parcours.mjs:10882` 3,5 s ; `parcours-vignettes.mjs:213` 3,5 s ; `parcours.mjs:10966` 3 s ; `parcours.mjs:10822` 2,5 s ; `parcours.mjs:8908, 8871, 8862, 8843` 2,2 s chacune.
- Instabilité : aucun commentaire « instable / flaky » trouvé dans les tests, parcours, docs ou messages de commit cherchés. Un journal local du 24/12 (`e2e-echecs/acc-s-admin.log`, ignoré par git) montre « accès (admin) » en échec sur un délai de 5 s (`parcours.mjs:10970`), juste après des attentes fixes : cause non vérifiée.

## 7. Dette visible
- **Aucun `TODO` ni `FIXME`** dans `lib/`, `functions/`, `public/assets/` des deux dépôts.
- « ancien » : 731 lignes (Pilotage), 202 (portail), surtout de l'historique dans les commentaires (« l'ancienne table X n'est plus lue »), qui alourdit aussi ce qui est transféré côté écran.
- Par intérêt :
  1. portail `lib/http.js:94-101` : l'ancien cookie « session » devait être lu 30 jours ; ajouté le 18/11, délai passé. Retirable.
  2. `lib/orthographe.js:28` : modèle de vision « provisoire », à trancher avec le banc d'essai (décision du patron).
  3. `functions/api/portail/alertes.js:8` : table `alert_recipients` « à retirer plus tard ».
  4. portail `lib/miroir.js:114` : paramètre `garde(page)` documenté « plus utilisée ».
  5. commentaires périmés sur le cache `immutable` (point 1).
