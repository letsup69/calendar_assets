# Let's Up – Photos à retoucher (module pour Lightroom Classic)

Le module lit le CSV « Photos à retoucher » de Pilotage et sélectionne ces photos dans Lightroom Classic.
Il ne modifie aucune photo, n'écrit rien dans le catalogue et n'utilise pas Internet.

## Installer (une seule fois)

1. Dézippe `LetsUp-Retouche-Lightroom.zip` : tu obtiens directement le dossier `LetsUpRetouche.lrplugin`. Range-le où tu veux (par exemple dans Documents), et ne le déplace plus.
2. Dans Lightroom Classic : **Fichier › Gestionnaire de modules externes…**
3. Clique **Ajouter**, choisis le dossier `LetsUpRetouche.lrplugin`, puis **Terminé**.

## Utiliser

1. Dans Pilotage : page du client › Médias › « Photos à retoucher » › **Exporter CSV**.
2. Dans Lightroom Classic : **Fichier › Modules externes - Extras › Sélectionner les photos à retoucher (CSV de Pilotage)…** (le même geste est aussi dans le menu Bibliothèque › Modules externes - Extras).
3. Choisis le CSV, puis dis où chercher :
   - **Dans les photos affichées** : clique d'abord sur le dossier du tournage (ou une collection) dans la Bibliothèque. C'est le plus sûr.
   - **Dans tout le catalogue** : pour un CSV de plusieurs clients.
   Le module sélectionne les photos du CSV.
4. Appuie sur **B** : elles vont dans la Collection rapide.
5. Retouche, exporte en JPEG **sans renommer**, puis glisse le dossier dans « Déposer les retouchées » de Pilotage.

Le message de fin dit combien de photos ont été retrouvées et lesquelles manquent (mauvais catalogue, tournage pas importé…).

## Si le menu n'apparaît pas

- Ouvre **Fichier › Gestionnaire de modules externes…** : « Let's Up – Photos à retoucher » doit être dans la liste de gauche, avec un point vert et « Installé et en cours d'exécution ».
- S'il n'y est pas : clique **Ajouter** et choisis le dossier `LetsUpRetouche.lrplugin` lui-même (pas le zip, pas le dossier qui le contient).
- S'il y est avec un point rouge ou gris : clique dessus, puis **Activer**. Un message d'erreur s'affiche à droite s'il n'a pas pu démarrer.
- Ce module marche dans **Lightroom Classic** seulement (pas dans « Lightroom », la version cloud, qui n'a pas de modules externes).

## Plusieurs photos du même nom

Un boîtier remis à zéro refait `DSC_0001` : le catalogue peut avoir plusieurs photos du même nom, de tournages différents. Le module ne garde que celles prises **le jour du tournage** (colonne « Date du tournage » du CSV, à un jour près).

- Aucune photo de ce nom n'a été prise ce jour-là : il n'en sélectionne aucune et te le dit (le plus souvent, le tournage n'est pas encore importé dans ce catalogue). Il te propose quand même « Les sélectionner quand même ».
- Deux boîtiers ont fait le même nom le même jour, ou le CSV n'a pas la colonne (vieux CSV, photo déposée à la main sans tournage) : il les sélectionne toutes et te donne leurs noms.

Le message de fin se termine par la version du module et dit si le CSV avait bien la date du tournage.

Pour mettre à jour le module : remplace le dossier `LetsUpRetouche.lrplugin` par le nouveau, au même endroit, puis dans le Gestionnaire de modules externes clique sur « Charger de nouveau le module ext. ».
