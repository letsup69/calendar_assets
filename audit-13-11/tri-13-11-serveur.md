# Tri des 53 tâches de l'audit du 13/11 (serveur)

Lecture du code seulement : aucun test lancé, aucun serveur, aucun fichier des dépôts modifié.
P = `/home/user/pilotage_lets-up` ; C = `/home/user/portail-lets-up`.

| Verdict | Nombre |
|---|---|
| Fait | 16 |
| Reste (grave : 0, moyen : 14, mineur : 19) | 33 |
| Plus d'objet | 3 |
| Pas sûr | 1 |
| Total | 53 |

La gravité est celle que j'estime aujourd'hui.

## Reste

### Grave
Aucun.

### Moyen (14)

- **1.23** : en fermant la fiche d'une publication, le texte s'enregistre sans qu'on attende. Si ça échoue, le message s'écrit dans une fenêtre déjà retirée et le texte du client est perdu. C `public/assets/vues/tiroir.js` (`closeDrawer`, `brancherTexte`).
- **2.5** : si le passage en « Retouche » échoue, la demande du client est classée traitée avec la note « Commentaire déposé automatiquement… ». Elle n'apparaît pas dans les nouveaux retours (cloche et historique seulement). C `functions/api/proposals.js` (`appliquerRetouche`) ; P `lib/retours.js` (`A_VOIR_SQL`, `aVoir`).
- **2.7** : le client ne voit aucun repère « nouvelle réponse » quand l'équipe lui répond, et l'accueil n'en dit rien. C `public/assets/vues/accueil.js`, `calendrier.js`.
- **2.11** (en partie) : les mails one shot et feuille de route n'arrivent pas à une personne qui a deux espaces, pour l'espace qui n'est pas son premier. Le planning, lui, est corrigé. P `functions/api/envois.js` (envoi one shot et feuille de route), `lib/mail.js` (`adressesDuClient`).
- **2.18** : « Envoyer au client » envoie tout ce que le serveur trouve au moment du clic, pas la liste affichée. Un contenu ajouté entre-temps part sans avoir été vu. P `public/assets/vues/envois.js` (`ouvrirEnvoiClient`), `functions/api/envois.js` (`onRequestPost`).
- **4.14** : (a) une TVA à 0 est remplacée par montant/6 ; (b) le mois est pris en heure UTC ; (c) la photo de la prévision est gardée même si la lecture de Qonto est incomplète. P `lib/finances.js`, `functions/api/finances.js`, `lib/previsions.js`.
- **4.29** : une facture est comptée en abonnement dès que sa description dit « mois de … » suivi de n'importe quel mot. P `lib/finances.js` (`estAbonnement`, `MOIS_DE`).
- **4.30** : « prévu contre réalisé » compare deux choses différentes (financements exclus du réalisé, salaires placés sur le mois de paie). P `lib/previsions.js` (`comparer`).
- **4.31** : un virement qui paie plusieurs factures d'un coup n'est pas reconnu ; elles restent « à encaisser ». P `lib/finances.js` (`reglement`).
- **4.32** : un abonnement annuel ou trimestriel compte comme du mensuel. P `lib/finances.js`.
- **4.34** : le budget pub de la fiche compte encore pour un client parti, et « à compenser » retire la dépense au budget du mois entier, mois en cours compris. P `lib/ads.js` (`bilanAds`).
- **4.35** : des clients sans rien à montrer sont filtrés hors des statistiques. P `lib/stats.js` (filtre `c.sortis || c.aVenir || c.manques || c.avant`).
- **4.36** : « 12.131 » saisi est lu 12 ; une valeur illisible efface l'ancienne ; un mois futur est accepté par `moisValide`. Le client peut voir un faux chiffre. P `lib/audience.js` (`nombre`, `enregistrerAudience`).
- **5.7** : une carte posée ou arrivée dans « Livré » ne rend pas le projet « à facturer » ; il faut le bouton « Livraison faite ». P `functions/api/chaine.js` (`onRequestPatch`), `lib/pilotage.js` (`aFacturer`), `lib/chaine.js`.

### Mineur (19)

- **1.26** (en partie) : les fichiers sont sauvegardés, sauf les photos jointes à une demande de retouche (dossier `retouches/`, absent de `PREFIXES_FICHIERS`). C `functions/api/proposition-visuel.js` ; P `lib/sauvegarde.js`.
- **2.12** : pas de bouton « Renvoyer le mail » ni de mention « mail pas parti » ; il faut Reprendre puis renvoyer. P `public/assets/vues/contenu.js`.
- **2.21** : la liste des retours cache les validations de contenus publiés ou annulés, mais les compteurs les comptent encore. P `lib/retours.js` (`compterRetours`), `functions/api/portail/espaces.js`, `lib/ma-journee.js`, `lib/notifications.js`.
- **2.22** : un geste du client complété après son import n'est jamais repris dans Pilotage. P `lib/portail/gestes.js` (`importerGestes`, `g.id > dernier`) ; C `lib/gestes.js` (`noterGeste`).
- **4.33** (en partie) : l'écran « Clients Qonto » suit les renommages, mais le lien manuel des Finances garde seulement le nom. P `public/assets/vues/finances.js` (`enregistrerCorrespondance`), `functions/api/correspondances.js`.
- **4.37** : quand Qonto est lu en partie, le message dit « les plus récentes manquent » alors que ce sont les plus anciennes. P `lib/finances.js` (`manques`).
- **4.47** (en partie) : les visuels joints sont supprimés avec la demande, mais la purge efface encore des demandes jamais vues de plus de 90 jours. P `functions/api/portail/retours.js` (`onRequestDelete`).
- **4.48** : « Noter un échange » peut se dédoubler si la date ne s'écrit pas après le commentaire, et la page visée n'est pas vérifiée. P `functions/api/note.js`, `lib/ecriture.js` (`noterEchange`).
- **4.52** : corriger le seul début d'une campagne change aussi son mois de facturation. P `lib/ads.js` (`datesDe`, `modifierAd`).
- **4.53** : la photo de la prévision n'est prise que si quelqu'un ouvre les Finances dans le mois. P `functions/api/finances.js`.
- **4.54** (lot de petits points) : encore vus : « décembre 2025 et janvier 2026 » mal lu ; jusqu'à 6 jours manquants dans les stats par période ; « vs mois précédent » compare au dernier mois rempli ; les objectifs sont toujours réenregistrés ; contribution divisée par 12 ; « payées sur le compte » en cache un jour ; billets (mots de 2 lettres, seul le premier fichier ouvert) ; contrôle de doublon pour un prospect seulement, pas à la création d'un client. Non vérifiés : « salaire réglé le 1er », « Facturé HT ».
- **5.1** (en partie) : mots encore différents entre Pilotage et portail (« a écrit sur » / « a répondu dans le fil de », « Validation transmise » / « Validée » / « Pris en compte », compte « publications planifiées », deux formulaires d'ajout). La table des statuts, elle, est commune.
- **5.11** : la phrase sur l'onglet « Ma marque » est toujours là, et l'adresse du portail est écrite en dur dans le message d'identifiants. P `public/assets/vues/fiche-client.js`, `portail.js`.
- **5.12** (en partie) : le test `assets-versionnes` vérifie que le `?v=` existe et concorde, pas qu'il change quand le fichier change. Avec le cache d'un an, un oubli laisse l'ancien fichier chez le client. C `tools/tests/assets-versionnes.mjs`, `public/_headers`.
- **5.17** (en partie) : la recherche montre encore les états bruts (« Uploadé »…), et on lit à la fois « à arbitrer » et « à trancher ». P `public/assets/composants/recherche.js`, `composants/cloche.js`, `vues/retours.js`.
- **8.22** (en partie) : les modules sont préchargés, mais la police vient toujours de Google. C `public/index.html`.
- **8.23** (en partie) : l'écran se met à jour seul (`pouls.js`), mais je n'ai vu aucun signal quand une facture change dans Qonto : elle peut rester « En retard » jusqu'au rechargement. C `public/assets/app.js` (`relireEcran`), `functions/api/invoices.js`.
- **8.24** : les vidéos d'un carrousel se chargent toutes, et « Enregistrer dans Photos » charge les fichiers entiers en mémoire. C `public/assets/vues/tiroir.js` (carrousel, `fichierPourPhotos`).
- **8.27** : les Finances relisent encore 13 mois chez Qonto à chaque calcul (avec un cache). P `lib/qonto.js` (`lireQonto`).

## Pas sûr

- **1.28** : `C/wrangler.toml` et le README disent que les préversions sont protégées par Cloudflare Access (décision du 14/11). À vérifier dans Cloudflare : ouvrir une adresse de préversion en navigation privée doit demander une connexion, et vérifier quelle base elle utilise.

## Fait

- **1.3** : version vérifiée à l'écriture, réponse 409 et écran de conflit (P `lib/preparations.js` `ecrireSiVersion`, `vues/tournage.js` `montrerConflit`).
- **1.6** : sauvegarde par `rowid`, morceaux chiffrés, effacés en cas d'échec (P `lib/sauvegarde.js` `etapeD1` ; test `sauvegarde.mjs`).
- **1.13** : seul l'événement Google actuel du tournage est pris en compte (P `lib/google.js` `passe` ; test `google.mjs`).
- **1.17** : tables créées d'abord, parents avant enfants (P `lib/sauvegarde.js` `ordreDesTables`, `sqlDeRestauration` ; test `sauvegarde.mjs`).
- **1.25** : index, vues et déclencheurs sauvegardés (P `lib/sauvegarde.js` ; test `sauvegarde.mjs`).
- **2.9** : « validée » ne suit que la case (C `public/assets/vues/tiroir.js`, `valide = Boolean(pub.clientValide)`).
- **2.13** : bouton « Rouvrir » et journal (P `lib/portail/rouvrir.js` ; test `retours-rouvrir.mjs`).
- **4.20** : routes retirées, 404 en JSON (C `functions/api/[[chemin]].js`).
- **4.25** : l'agenda passe avant la préparation, horaires oubliés au changement (P `lib/preparations.js` `planningPreparation`, `oublierHorairesPreparation`).
- **4.56** : coûts refusés au rôle production (P `functions/api/production.js`, `PRODUCTION_ARGENT` ; test `equipe.mjs`, 403).
- **5.9** : les projets à facturer s'affichent dans Argent › Vue d'ensemble, les retards aussi (P `public/assets/vues/direction.js` `lignesArgent`). Des calculs inutilisés restent dans le code.
- **8.2** : même lecture par `rowid`, une passe sur deux laissée à la synchro (P `lib/sauvegarde.js` `cederLaMain`).
- **8.21** : les gestes du portail passent par Pilotage, qui vide ses caches (P `functions/api/donnees-portail/ecrire.js` `purgerApresPortail` ; `lib/planning-edito.js` `purgerContenus`).
- **8.32** : il ne reste que 11 classes non trouvées, qui ressemblent à des classes composées par le code ; Médias a « Voir plus ancien » (C `public/assets/vues/medias.js`).
- **9.1** : les trois outils existent (P `lib/connecteur.js` ; test `connecteur.mjs`).
- **9.3** : le plugin existe, avec le mode essai (P `plugins/lets-up-stats-clients/` ; test `plugin-stats.mjs`). La planification mensuelle n'est pas vérifiable dans le code.

## Plus d'objet

- **2.1** : « un message du client met en retouche » est voulu (C `functions/api/fil.js` `basculerSiLivre`).
- **2.6** : la fiche, les contacts et les fichiers de fiche ne s'écrivent plus depuis le portail ; les libellés existent (P `lib/notifications.js` `RETOUR_CLIENT`).
- **9.5** : variante donnée pour information, à ne pas coder sans accord.
