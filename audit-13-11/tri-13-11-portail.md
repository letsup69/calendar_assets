# Tri du lot 3 de l'audit du 13/11 (affichage du portail), code du 24/12/2026

Méthode : lecture du code seulement. Rien n'a été lancé (ni serveur, ni test, ni navigateur). Les « reste » sont donc déduits du code, pas vus à l'écran.

## Comptes

| Verdict | Nombre | Tâches |
|---|---|---|
| Fait | 4 | 3.1, 3.2, 3.4, 3.8 |
| Reste | 20 (8 moyens, 12 mineurs, 0 grave) | voir ci-dessous |
| Plus d'objet | 2 | 3.11, 3.20 |
| Pas sûr | 0 (quelques détails à vérifier, listés plus bas) | |
| Total | 26 | |

Chemins : `public/...`, `lib/...`, `functions/...`, `tools/...` sont dans `/home/user/portail-lets-up`.

## Reste : grave

Aucun.

## Reste : moyen

- **3.3 Texte tapé perdu.** Le client écrit une réponse ou une retouche, puis touche « Je valide » (ou corrige un message) : le champ se vide. `public/assets/vues/tiroir.js`, `dessinerRetours` réécrit toute la zone.
- **3.6 « Nouvelle publication » décalée (720 px et moins).** La fenêtre est collée à gauche, 32 px vides à droite. `public/assets/style.css` : la règle générale `.fiche-planning { width: min(100% - 32px, 560px) }` écrase le mobile.
- **3.7 Dates en UTC.** Entre minuit et 1 h ou 2 h, « aujourd'hui » est la veille, et « Validé le » est daté de la veille. `public/assets/vues/tournages.js` (`renderTournages`), `medias.js` (`dessinerHorsReseaux`), `calendrier.js` (`ouvrirProposition`), `lib/ecriture-pilotage.js` (`validerCoteClient`), Pilotage `lib/portail/retours.js` (`validation`). Aussi : l'heure des tournages suit le fuseau de l'appareil (`accueil.js`, `tournages.js`), retard de facture calculé en UTC (`lib/qonto.js`), mois des statistiques en UTC (`lib/lecture-pages.js`, `derivedStats`).
- **3.13 Carrousel de la fiche au doigt.** Flèches invisibles sur téléphone, pas de balayage, points de 6 px, la hauteur s'écrase pendant le chargement, la vidéo continue quand on change de vue, pas de flèches du clavier. `public/assets/vues/tiroir.js` (`loadMedia`), `style.css` (`.carousel-arrow`). « Valider une par une » a son propre carrousel, correct.
- **3.14 Panne au démarrage.** Sans réseau ou avec `/api/me` en erreur, le client voit l'écran de connexion sans explication ni « Réessayer ». `public/assets/app.js`, `start().catch(... showLogin())`. La feuille de route (`public/assets/feuille.js`) peut encore afficher « Failed to fetch » ou « Erreur 502 ». Le reste des messages est réglé.
- **3.15 Bouton bloqué après un échec.** « Enregistrer » (correction d'un message, `tiroir.js`, `chargerFil`) et « Envoyer la demande » (`validation.js`, `demanderModification`) : en cas d'échec, `ev.currentTarget` est vide après l'attente, le bouton reste grisé et aucun message ne sort.
- **3.16 Vidéo lente remplacée par une erreur.** Au bout de 12 s, le lecteur est remplacé par « Cette vidéo ne peut pas être lue dans ce navigateur. » `tiroir.js`, `loadMedia` (`setTimeout(secours, 12000)`).
- **3.19 Idée du client invisible.** L'idée devient tout de suite une publication (Pilotage `lib/portail/idees-auto.js`), mais sans envoi ni geste « création ». Le portail la cache donc (`lib/publications.js`, `selonEnvois`) jusqu'à « Envoyer au client ». Le client lit « Enregistré » ou « Lu », sans la voir dans son calendrier. Le commentaire de `idees-auto.js` dit pourtant qu'il la voit. À confirmer par un test « idée proposée → présente dans `/api/calendar` ».

## Reste : mineur

- **3.5** L'accueil est réglé (titre et chiffres du même mois, « À venir d'ici la fin du mois » : `regles.js`, `ceMoisCi`). Mais l'écran Rapport dit encore « Déjà planifié » en ne comptant que les mois suivants (`regles.js`, `resumeProduction`).
- **3.9** Post sans réseau : visible au calendrier avec Instagram, absent du feed (`regles.js`, `projeterFeed`). Emoji « Facebook 📓 » dans la fiche (`tiroir.js`). « Lets Up » dans un texte d'aide (`lib/fiche.js`). Session expirée : la fiche reste par-dessus la connexion jusqu'à ce qu'on la ferme. L'heure coupée dans les cases est réglée.
- **3.12** La fiche se ferme avec Retour (réglé, `tiroir.js`, `popstate`). Mais pas « Nouvelle publication », « Proposer une publication », la visionneuse ni « Valider une par une ». F5 ne rouvre pas le post.
- **3.17** La confirmation avant suppression existe (`planning.js`, `demanderSuppression`). Il reste seulement 8 s pour « Annuler », effacé par tout autre message, et aucune ligne « Rétablir » ensuite.
- **3.18** L'aperçu montre maintenant les outils (réglé). « Revenir à Pilotage » va encore vers `/#portail`, qui tombe sur la To-do (`app.js`, `showPreviewBar` ; `functions/api/apercu.js`).
- **3.21** Si les demandes ne se chargent pas, « Votre retour » et le bandeau disparaissent sans message (`tiroir.js`, `monterRetours` ; `calendrier.js`, `monterBandeauValidation`). Le fil et « Actualiser » sont réglés.
- **3.22** Shootings : une photo par écran sur téléphone dans les dossiers partagés (`.drive-grille`), la visionneuse garde l'image d'avant pendant le chargement, une vidéo s'ouvre comme une image, un dossier de PDF dit « Ce dossier est vide. ». Les photos de tournage (3 colonnes) sont réglées.
- **3.23** Texte perdu en fermant « Proposer une publication » (clic à côté, Échap) ou la fiche (réponse, retouche). « Nouvelle publication » fermée sans titre : rien n'est créé, sans le dire. Aucun brouillon.
- **3.25** Sous 820 px, un post sans visuel reste une case grise sans titre (`style.css`, `.chip-text` masqué). Seul « À valider » a maintenant une marque visible.
- **3.26** Un tournage sans date n'apparaît nulle part (`tournages.js`). Un rendez-vous affiche « Feuille de route à venir ». `feuille.js` : session expirée sans lien de connexion. Les deux boutons sont en partie réglés (le second s'appelle « Document joint »).
- **3.27** Les messages sont annoncés et ne couvrent plus la barre ; les onglets sont corrigés. Après un déplacement ou une suppression, le focus ne revient pas sur la case ; à la connexion, pas de focus sur le premier champ.
- **3.28** « Prochaine publication » peut être un post déjà publié aujourd'hui (`accueil.js`). Déconnexion hors ligne sans effet (`app.js`). « Tout annuler » du feed annonce la réussite même en cas d'échec (`feed.js`). « vidéo à valider » pour un carrousel (`projet.js`). Changer d'espace ramène à l'accueil (`app.js`, `poserSelecteurEspace`). `deposer` sans `try` (`tiroir.js`). Les Stories de plus de six mois ne posent presque plus de problème.

## Pas sûr (détails non tranchés, aucune tâche entière)

- 3.7, côté Pilotage : l'Agenda suit encore l'heure du navigateur (`public/assets/dates-locales.js`) et « Livraison faite » écrit la date en UTC (`public/assets/fiches/projet.js`). Le reste de la partie Pilotage n'a pas été parcouru. Les pauses d'alerte (`joignable`) n'ont pas été retrouvées dans le portail.
- 3.17 : retour de la mention « Ajouté par vous » après « Annuler » une suppression, non vérifié.
- Tous les « reste » : à confirmer à l'écran si besoin, surtout 3.6, 3.13, 3.19 et 3.22 (sur téléphone).

## Fait

- **3.1** Mois abrégés : table `moisCourt` (`public/assets/vues/formats.js`), gardée par `tools/tests/lot1-audit.mjs`.
- **3.2** « Bonjour We » : `prenomDe` (`vues/accueil.js`) rend rien pour un nom de société ou un email ; `tools/tests/lot1-audit.mjs`.
- **3.4** Après une retouche : `apresRetouche` (`vues/contenus.js`) met « En retouche », la fiche, le calendrier et les comptes suivent (`portail:geste`, `vues/comptes.js`), « Je valide » disparaît ; `tools/tests/validation-ecran.mjs`.
- **3.8** Fenêtres et clavier : `pieger()` (`public/assets/socle-dialogue.js`) dans la fiche, le planning, la proposition, la visionneuse et la validation ; `tools/e2e/parcours-fenetres.mjs`.

## Plus d'objet

- **3.11** Le bouton « Actualiser » du calendrier et des stories a été retiré (commentaire dans `vues/calendrier.js`, `barreMois` ; `pouls.js` relit tout seul). Celui de l'accueil projet vérifie que l'écran est toujours là (`vues/projet.js`).
- **3.20** Décision contraire du 17/11 : en aperçu les boutons restent actifs, rien n'est envoyé, message « Aperçu : rien n'est enregistré » (`vues/reseau.js`, `api`).
