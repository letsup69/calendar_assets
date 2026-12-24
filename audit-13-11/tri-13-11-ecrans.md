# Tri du lot 7 (écrans de Pilotage), audit du 13/11/2026

Lecture seule du dépôt `/home/user/pilotage_lets-up` (HEAD a6357c8). Aucun test lancé, rien ouvert à l'écran : tous les verdicts viennent de la lecture du code.

| Verdict | Nombre |
|---|---|
| Reste | 34 (0 grave, 18 moyens, 16 mineurs) |
| Fait | 6 |
| Plus d'objet | 0 en entier (une partie de 7.17) |
| Pas sûr | 1 |
| Total | 41 |

Chemins relatifs à `/home/user/pilotage_lets-up` ; `vues/`, `composants/`, `fiches/` sont sous `public/assets/`.

## Reste : grave

Aucun.

## Reste : moyen

- **7.4** Au Montage et dans la fiche, « Annuler » après « Retouche » remet seulement la colonne « Livré » : les dates et le compteur de retouches restent modifiés. Pas de confirmation sur un post programmé ou publié. `vues/montage.js` renvoyerEnRetouche, `vues/contenu.js` case 'retouche'. Le mécanisme `restaurer` existe déjà (functions/api/montage.js), ces deux boutons ne l'utilisent pas.
- **7.9** Un rendez-vous ou autre événement « à confirmer » peut tomber dans un cas sans créneau et disparaître : « À poser » ne garde que les tournages. `vues/agenda.js` estACaler et tout() (creneau envoyé à la création seulement), functions/api/tournage.js preparerCreneau, functions/api/planning.js sansDate.
- **7.11** Le régime de TVA choisi dans le prévisionnel n'est jamais enregistré. `vues/finances.js` lireHypotheses.
- **7.12** Une dépense exceptionnelle d'un mois passé est déplacée sur le mois en cours à l'enregistrement (la liste des mois commence au mois courant). `vues/finances.js` formulairePrevi / lireHypotheses.
- **7.13** Le résumé des Finances donne d'autres chiffres que le détail : le solde oublie les autres entrées, les retards incluent l'intragroupe. `vues/finances.js` finResume, lib/finances.js.
- **7.14** Le texte de relance envoyé au client arrondit à l'euro (les centimes manquent). `vues/finances.js` texteRelance (euros() sans décimales), aussi le pointage.
- **7.15** Des lignes de tableaux (Marge, TVA) portent la classe `info`, dont le style les casse. `vues/finances.js` `<tr class="info">`, pilotage.css `.info`.
- **7.16** Sur téléphone, le tableau du mois des Finances est transformé en cartes et devient illisible : `tab-mois` manque à TABLEAUX_CROISES (`composants/telephone.js`).
- **7.17** Au Pipeline, le montant en tête de colonne ignore le filtre par personne et les affaires masquées (le nombre, lui, est juste). `vues/pipeline.js` colonne(). L'autre point (prospect perdu qui revient) est voulu : plus d'objet (lib/pilotage.js, commentaire sur la carte qui revient).
- **7.19** La cloche compte des retours clients déjà traités. lib/notifications.js retoursClients (ne lit pas handled_by), `composants/cloche.js`.
- **7.21** Après avoir tranché une demande dans les Retours, les écrans de contenu ne sont pas relus : ils peuvent montrer l'ancien état. `vues/retours.js` ecouterRetours (rafraichirVuesContenu non appelé). À confirmer à l'écran.
- **7.23** « En attente du client » s'affiche pour toute vidéo « Livré », même jamais envoyée. `public/assets/pilotage.js` etiqValidation (les cartes de /api/montage ne portent pas l'envoi).
- **7.27** Le menu « Feuille de route » d'un tournage placé le lundi est sans doute coupé à gauche dans la grille (menu de 260 px dans une colonne d'environ 156 px, cadre qui masque). pilotage.css `.evt-fdr .choix-fdr-menu`. Déduit du code, à confirmer à l'écran.
- **7.28** Dans la grille de l'Agenda, les mots sont coupés en plein milieu (`.evt-t { overflow-wrap: anywhere }`). Un peu mieux : le nom du client est en tête.
- **7.29** « Précédent » ferme maintenant la fiche d'un contenu ou d'un tournage (`composants/lien-fiche.js`). Mais après un changement de rubrique il quitte toujours Pilotage (allerA fait replaceState), et l'onglet d'une page client est perdu au rechargement.
- **7.30** Un employé arrive toujours sur la colonne « À attribuer » ; la sienne n'est pas remontée (`vues/taches.js`), et « Montage » n'est pas dans sa barre du bas par défaut (`composants/telephone.js` BAS_EMPLOYE). Atténué par « Ma journée » en tête et la barre personnalisable.
- **7.31** Sur téléphone, le planning d'un client s'ouvre au 1er du mois, pas sur aujourd'hui. `vues/edito.js` calendrierEdito (liste `.agenda-jour`, aucun défilement).
- **7.40** La feuille de route (dont celle du client) annonce un jour et des heures pour un tournage dont seule la semaine est connue. `public/assets/feuille.js` rendre / rendreClient ne lisent ni etat ni creneau.

## Reste : mineur

- **7.7** Le cas de minuit est réglé. Il reste un risque d'afficher « Enregistré ✓ » alors que rien n'est créé (formulaire incomplet) : `fiche.js` enregistrementAuto, quand calculer() rend null.
- **7.10** L'absence d'une personne est signalée dans la fiche du tournage (`composants/alerte-absence.js`). Rien pour deux tournages en même temps, ni au glisser, ni pour un rendez-vous.
- **7.32** Une réponse envoyée au client ne se corrige ni ne se retire depuis l'écran. `vues/retours.js` ligneConversation, genre « nous ».
- **7.35** Pas d'« Annuler » sur « Backup fait », « Livraison faite », « Feuille de route envoyée ». Annuler un déplacement de chaîne ne rend pas l'étape exacte du projet ; annuler sur la frise d'un one shot remet les dates à aujourd'hui. Réglé : un fichier retiré se remet (« Retirés récemment »).
- **7.36** Plusieurs fichiers lâchés sur un champ qui n'en prend qu'un : seul le premier part, sans message (`composants/televersement.js` poserFichiers). « Relier N contenus » : rien coché au Suivi, tout coché dans la fiche projet. Le reste est réglé (ecrireMontage rend tout, « sans parole » plus coché d'office ; liens Notion d'une heure : plus d'objet).
- **7.37** Les événements d'un jour sont triés comme du texte, avec des dates écrites en `Z` et en `+01:00` : ordre parfois faux. `vues/agenda.js` evenementsDuJour.
- **7.38** Un événement qui finit à minuit pile apparaît aussi le lendemain. `vues/agenda.js` evenementsDuJour et creneauDe.
- **7.42** « Annuler » après « Retirer la date » perd le « créneau à confirmer » (remettreSansDate, functions/api/actions.js). Annuler « Pas de date » sur un post lui fait perdre son heure (`vues/edito.js` deplacerPost).
- **7.43** Les calendriers des Publications et du planning client se vident sans le dire au-delà de la période lue. `vues/publications.js`, `vues/edito.js`. Les Stories sont bornées.
- **7.44** Restent : stories d'un même jour sans ordre stable (lib/programmation.js) ; pas de « Pas programmé » sur la carte (`vues/publications.js` gestesPub) ; préparation coupée sans le dire (lib/preparations.js) ; zip de plus de 4 Go au total illisible (seul un fichier de plus de 4 Go est refusé) ; tournage sans date non « à confirmer » invisible (functions/api/planning.js). À vérifier : le portail n'est pas prévenu au dépôt d'une feuille de route. Réglés : « Annuler » après un lot, en-tête d'« À poser ».
- **7.49** Sur portable, la grille de l'Agenda défile dans la page et rien n'annonce les événements plus bas. pilotage.css `.ah-corps`.
- **7.51** La cloche affiche une date brute (2026-11-27) et « pour le 13/11/2026 ». lib/notifications.js retoursClients, lib/taches.js prevenir. Le compteur : voir 7.19.
- **7.52** La carte « Publié » n'a plus « Envoyer », mais un post publié sans envoi compte encore dans « pas envoyés » et « Envoyer au client (n) ». lib/envois.js concerne.
- **7.53** Sûr : « déplacé au 9 déc.. » avec deux points (`vues/edito.js` deplacerPost). Réglés : message à la fermeture par Échap (brouillons.js), pied de la fenêtre « Envoyer au client ». Le reste est visuel, non vérifié (libellé « Abonnement HT / mois » à la signature, axe et tableau des Finances, colonnes de la To-do, petites zones tactiles, « Formule : 12 »).
- **7.54** Un commentaire d'équipe tapé mais pas envoyé disparaît à la fermeture (le champ n'a pas de nom, il n'est pas gardé). `vues/commentaires.js`, brouillons.js champGarde.
- **7.55** Restent : « ↔ c'est un one shot » dans la fiche du tournage (au premier rang, message sans « Annuler ») et « Archiver » dans la fiche projet (`fiches/projet.js`). Réglés : bascule de la page client (rangée dans l'onglet Général) et « Archiver » du tournage (menu « ⋯ »).

## Pas sûr

- **7.50** Débordements de page. À vérifier à l'écran (1440 px et 390 px, A et A+). `.kanban` n'a toujours pas `position: relative` et les textes `.sr` sont en absolu : le débordement de la To-do « Par personne » est probable. Le filtre client sur téléphone (max-width 46vw) et le titre de la fiche client (retour à la ligne) semblent réglés. Sélecteur de société et menus sur tablette : non vérifiés.

## Fait

- **7.18** La recherche trouve les tournages : `composants/recherche.js` itemsDistants (`/tournage|shooting/i`).
- **7.22** La miniature fait passer le contenu « Livré » et le dit : lib/feuille-de-route.js deposerMiniature, lib/miniature-etat.js, test tools/tests/miniature-etat.mjs.
- **7.25** L'état d'enregistrement ne recouvre plus le titre : `fiche.js` etatEnregistrement, parcours tools/e2e/parcours.mjs et parcours-script.mjs.
- **7.26** Les boutons de la fiche ne bougent plus : pilotage.css `.fenetre-fixe`, tools/e2e/parcours-tournage-fiche.mjs.
- **7.33** « + Créer un accès » avec une adresse déjà ouverte est refusé : functions/api/portail/acces.js onRequestPost (409), test tools/tests/portail.mjs « 7.33 ».
- **7.34** Le Suivi se relit après un geste dans la fiche : `public/assets/lectures.js` rafraichirVuesContenu, parcours « 7.34 ».

## Plus d'objet

Aucune tâche entière. Seulement : le retour d'une affaire perdue dans 7.17 (choix voulu) et les liens d'une heure de 7.36 (Notion n'est plus lu).
