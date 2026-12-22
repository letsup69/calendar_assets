--[[ Fichier › Modules externes - Extras › « Sélectionner les photos à retoucher (CSV de Pilotage)… »

     1. on choisit le CSV exporté de Pilotage (« Photos à retoucher », d'un client ou de tous) ;
     2. on dit où chercher : dans les photos affichées (le dossier du tournage, une collection) ou dans tout le catalogue ;
     3. le module retrouve ces photos par leur nom de fichier (sans dossier ni extension, sans tenir compte des majuscules) ;
     4. PLUSIEURS photos du même nom (un boîtier remis à zéro refait DSC_0001) : il ne garde que celle prise le jour du tournage,
        donné par la colonne « Date du tournage » du CSV ; ce qu'il ne peut pas départager, il le dit ;
     5. il SÉLECTIONNE les photos trouvées : la touche B les met dans la Collection rapide.

     Il ne modifie aucune photo, n'écrit rien dans le catalogue et n'utilise pas le réseau. ]]
local LrApplication = import 'LrApplication'
local LrDialogs = import 'LrDialogs'
local LrTasks = import 'LrTasks'
local LrFunctionContext = import 'LrFunctionContext'
local LrProgressScope = import 'LrProgressScope'
local LrDate = import 'LrDate'
local Liste = require 'Liste'

local PAQUET = 40 -- noms par recherche

local function lireFichier(chemin)
  local f, err = io.open(chemin, 'rb')
  if not f then return nil, err end
  local texte = f:read('*a')
  f:close()
  return texte
end

--- Range une photo trouvée (une seule fois), sous la clé de son nom.
local function ranger(trouvees, vues, cle, photo)
  local id = photo.localIdentifier
  if vues[id] then return end
  vues[id] = true
  trouvees[cle] = trouvees[cle] or {}
  table.insert(trouvees[cle], photo)
end

--- La recherche rapide dans tout le catalogue : Lightroom cherche « le nom contient l'un de ces mots », on ne garde que les noms exacts.
local function chercherVite(catalog, demande, trouvees, vues, progres)
  local paquets = Liste.paquets(demande.ordre, PAQUET)
  for i, paquet in ipairs(paquets) do
    local photos = catalog:findPhotos { searchDesc = { criteria = 'filename', operation = 'any', value = table.concat(paquet, ' ') } }
    for _, photo in ipairs(photos or {}) do
      local cle = Liste.cle(photo:getFormattedMetadata('fileName'))
      if demande.noms[cle] then ranger(trouvees, vues, cle, photo) end
    end
    progres:setPortionComplete(i, #paquets + 1)
    if progres:isCanceled() then return end
  end
end

--- La recherche sûre : chaque photo de la liste donnée, une à une.
local function chercherDans(catalog, photos, demande, trouvees, vues)
  local noms = catalog:batchGetFormattedMetadata(photos, { 'fileName' })
  for _, photo in ipairs(photos) do
    local fiche = noms[photo]
    local cle = Liste.cle(fiche and fiche.fileName)
    if demande.noms[cle] then ranger(trouvees, vues, cle, photo) end
  end
end

local function manquantes(demande, trouvees)
  local liste = {}
  for _, cle in ipairs(demande.ordre) do
    if not trouvees[cle] then liste[#liste + 1] = demande.noms[cle] end
  end
  return liste
end

--- Le jour de prise de vue d'une photo, « AAAA-MM-JJ », ou nil si on ne le connaît pas.
local function jourDePrise(dates, photo)
  local fiche = dates and dates[photo]
  local quand = fiche and fiche.dateTimeOriginal
  if type(quand) ~= 'number' then return nil end
  local ok, jour = LrTasks.pcall(LrDate.timeToUserFormat, quand, '%Y-%m-%d')
  if ok and type(jour) == 'string' and jour:match('^%d%d%d%d%-%d%d%-%d%d$') then return jour end
  return nil
end

--- Le nombre de photos « vraies » d'une liste (une copie virtuelle n'est pas une autre photo).
local function nombreDOriginaux(photos, infos)
  local n = 0
  for _, photo in ipairs(photos) do
    local fiche = infos and infos[photo]
    if not (fiche and fiche.isVirtualCopy) then n = n + 1 end
  end
  return n
end

--[[ Le nom ne suffit pas : un boîtier remis à zéro refait DSC_0001, et le catalogue peut avoir la photo d'un AUTRE tournage sous le même nom.
     Quand le CSV donne le jour du tournage, on ne garde que les photos prises ce jour-là (à un jour près), même s'il n'y en a qu'une du nom.
       - une du bon jour (ou plusieurs)          → gardées ;
       - aucune du bon jour                      → mises de côté dans `autreDate` (le tournage n'est sans doute pas dans ce catalogue) ;
       - pas de jour dans le CSV, ou pas de date de prise de vue dans Lightroom → gardées telles quelles.
     Rend { departages, doubles = { noms encore en plusieurs exemplaires }, autreDate = { cle → photos }, nomsAutreDate = { noms } } et réduit `trouvees` en place. ]]
local function departager(catalog, demande, trouvees)
  local bilan = { departages = 0, doubles = {}, autreDate = {}, nomsAutreDate = {} }
  local aRegarder = {}
  for _, cle in ipairs(demande.ordre) do
    for _, photo in ipairs(trouvees[cle] or {}) do aRegarder[#aRegarder + 1] = photo end
  end
  if #aRegarder == 0 then return bilan end

  local ok, infos = LrTasks.pcall(function() return catalog:batchGetRawMetadata(aRegarder, { 'dateTimeOriginal', 'isVirtualCopy' }) end)
  if not ok then infos = nil end

  for _, cle in ipairs(demande.ordre) do
    local liste = trouvees[cle]
    if liste and #liste > 0 then
      local periodes = demande.jours[cle]
      local plusieurs = nombreDOriginaux(liste, infos) > 1
      if periodes and #periodes > 0 and infos then
        local bonJour, sansDate = {}, {}
        for _, photo in ipairs(liste) do
          local jour = jourDePrise(infos, photo)
          if not jour then
            sansDate[#sansDate + 1] = photo
          elseif Liste.dansLesPeriodes(jour, periodes, 1) then
            bonJour[#bonJour + 1] = photo
          end
        end
        if #bonJour > 0 then
          trouvees[cle] = bonJour
          if nombreDOriginaux(bonJour, infos) > 1 then
            bilan.doubles[#bilan.doubles + 1] = demande.noms[cle]
          elseif plusieurs then
            bilan.departages = bilan.departages + 1
          end
        elseif #sansDate > 0 then
          trouvees[cle] = sansDate -- Lightroom ne connaît pas leur date : on ne peut pas dire que ce ne sont pas elles
          if nombreDOriginaux(sansDate, infos) > 1 then bilan.doubles[#bilan.doubles + 1] = demande.noms[cle] end
        else
          bilan.autreDate[cle] = liste
          bilan.nomsAutreDate[#bilan.nomsAutreDate + 1] = demande.noms[cle]
          trouvees[cle] = nil
        end
      elseif plusieurs then
        bilan.doubles[#bilan.doubles + 1] = demande.noms[cle] -- pas de date pour trancher : on les garde toutes, et on le dit
      end
    end
  end
  return bilan
end

local function quelques(liste, combien)
  local montre = {}
  for i = 1, math.min(#liste, combien) do montre[i] = liste[i] end
  return table.concat(montre, ', ') .. (#liste > combien and (' et ' .. (#liste - combien) .. ' autres') or '')
end

local function selectionner()
  LrFunctionContext.callWithContext('Photos à retoucher', function(context)
    LrDialogs.attachErrorDialogToFunctionContext(context)

    local chemins = LrDialogs.runOpenPanel {
      title = 'Choisis le CSV « Photos à retoucher » exporté de Pilotage',
      canChooseFiles = true, canChooseDirectories = false, allowsMultipleSelection = false,
      fileTypes = { 'csv', 'txt' },
    }
    if not chemins or not chemins[1] then return end

    local texte, erreur = lireFichier(chemins[1])
    if not texte then LrDialogs.message('Le fichier ne s’ouvre pas', tostring(erreur), 'critical') return end
    local demande, pourquoi = Liste.depuisCsv(texte)
    if not demande then LrDialogs.message('Ce fichier ne convient pas', pourquoi, 'critical') return end

    local ou = LrDialogs.confirm('Où chercher les ' .. #demande.ordre .. ' photos du CSV ?',
      'Dans les photos affichées : clique d’abord sur le dossier du tournage (ou une collection) dans la Bibliothèque. C’est le plus sûr quand plusieurs photos portent le même nom.\n\nDans tout le catalogue : pour un CSV de plusieurs clients.',
      'Dans les photos affichées', 'Annuler', 'Dans tout le catalogue')
    if ou == 'cancel' then return end
    local partout = (ou == 'other')

    local catalog = LrApplication.activeCatalog()
    local progres = LrProgressScope { title = 'Recherche des photos à retoucher…', functionContext = context }
    local trouvees, vues = {}, {}

    if partout then
      -- 1. vite ; 2. s'il en manque (ou si la recherche rapide n'a pas marché), dans toutes les photos.
      local vite = LrTasks.pcall(chercherVite, catalog, demande, trouvees, vues, progres)
      if progres:isCanceled() then return end
      if not vite or #manquantes(demande, trouvees) > 0 then
        progres:setCaption('Recherche dans tout le catalogue…')
        chercherDans(catalog, catalog:getAllPhotos(), demande, trouvees, vues)
      end
    else
      -- Les photos de la vue en cours (dossier, collection, filtre compris). Une sélection de plusieurs photos la restreindrait : on la retire d'abord.
      local affichees
      LrTasks.pcall(function()
        local premiere = catalog:getTargetPhoto()
        if premiere then catalog:setSelectedPhotos(premiere, {}) end
      end)
      local ok, liste = LrTasks.pcall(function() return catalog:getMultipleSelectedOrAllPhotos() end)
      if ok and type(liste) == 'table' then affichees = liste end
      if not affichees or #affichees == 0 then
        progres:done()
        LrDialogs.message('Aucune photo affichée', 'Clique sur le dossier du tournage dans la Bibliothèque, puis relance. Ou choisis « Dans tout le catalogue ».', 'warning')
        return
      end
      chercherDans(catalog, affichees, demande, trouvees, vues)
    end

    local bilan = departager(catalog, demande, trouvees)
    progres:done()

    -- Des photos du bon NOM mais d'un autre JOUR : par défaut on ne les prend pas (ce sont presque toujours celles d'un autre tournage).
    local prisesQuandMeme = false
    if #bilan.nomsAutreDate > 0 then
      local n = #bilan.nomsAutreDate
      local choix = LrDialogs.confirm(n .. ' photo' .. (n > 1 and 's ont' or ' a') .. ' le bon nom, mais pas la bonne date',
        'Le catalogue a bien des photos nommées ' .. quelques(bilan.nomsAutreDate, 8) .. ', mais aucune n’a été prise le jour du tournage.'
        .. '\n\nLe plus souvent, le tournage n’est pas encore importé dans ce catalogue : ce sont les photos d’un autre tournage, faites avec le même numéro.',
        'Ne pas les sélectionner', 'Annuler', 'Les sélectionner quand même')
      if choix == 'cancel' then return end
      if choix == 'other' then
        prisesQuandMeme = true
        for cle, liste in pairs(bilan.autreDate) do trouvees[cle] = liste end
      end
    end
    local restantes = manquantes(demande, trouvees)

    local photos = {}
    for _, cle in ipairs(demande.ordre) do
      for _, photo in ipairs(trouvees[cle] or {}) do photos[#photos + 1] = photo end
    end
    local nbNoms = #demande.ordre - #restantes

    if #photos == 0 then
      LrDialogs.message('Aucune photo trouvée',
        'Aucune des ' .. #demande.ordre .. ' photos du CSV n’est ' .. (partout and 'dans ce catalogue' or 'dans les photos affichées')
        .. (#bilan.nomsAutreDate > 0 and (' à la date du tournage (' .. #bilan.nomsAutreDate .. ' existe' .. (#bilan.nomsAutreDate > 1 and 'nt' or '') .. ' sous le même nom, à une autre date)') or '')
        .. '. Vérifie que le bon catalogue est ouvert et que le tournage y est importé.\n\nModule 1.2.', 'warning')
      return
    end

    -- La sélection ne tient que si les photos sont à l'écran : pour tout le catalogue, on affiche « Toutes les photos ».
    if partout then LrTasks.pcall(function() catalog:setActiveSources({ catalog.kAllPhotos }) end) end
    catalog:setSelectedPhotos(photos[1], photos)

    local detail = nbNoms .. ' photo' .. (nbNoms > 1 and 's' or '') .. ' sur ' .. #demande.ordre .. ' retrouvée' .. (nbNoms > 1 and 's' or '')
      .. ' (' .. #photos .. ' image' .. (#photos > 1 and 's' or '') .. ' sélectionnée' .. (#photos > 1 and 's' or '') .. ', copies virtuelles comprises).'
    if bilan.departages > 0 then
      detail = detail .. '\n\n' .. bilan.departages .. ' nom' .. (bilan.departages > 1 and 's' or '') .. ' en plusieurs exemplaires : la photo du jour du tournage a été gardée.'
    end
    if #bilan.doubles > 0 then
      detail = detail .. '\n\nEncore en double (même nom, impossible de trancher) : ' .. quelques(bilan.doubles, 15)
        .. '. Elles sont toutes sélectionnées : retire celles qui ne sont pas les bonnes.'
    end
    detail = detail .. '\n\nAppuie sur B pour les mettre dans la Collection rapide.'
      .. '\nSi la sélection ne se voit pas, désactive le filtre de la bibliothèque (Cmd + L).'
    if prisesQuandMeme then
      detail = detail .. '\n\nPrises malgré leur date (à vérifier une à une) : ' .. quelques(bilan.nomsAutreDate, 15) .. '.'
    end
    if #restantes > 0 then
      detail = detail .. '\n\nIntrouvable' .. (#restantes > 1 and 's' or '') .. (partout and ' dans ce catalogue : ' or ' dans les photos affichées : ') .. quelques(restantes, 15) .. '.'
      if #bilan.nomsAutreDate > 0 and not prisesQuandMeme then
        detail = detail .. '\nDont ' .. #bilan.nomsAutreDate .. ' présente' .. (#bilan.nomsAutreDate > 1 and 's' or '') .. ' sous le même nom mais à une autre date (non sélectionnée' .. (#bilan.nomsAutreDate > 1 and 's' or '') .. ').'
      end
    end
    detail = detail .. '\n\nModule 1.2 · ' .. (demande.avecJours and 'CSV avec la date du tournage' or 'CSV SANS la date du tournage : réexporte-le depuis Pilotage pour départager les photos de même nom') .. '.'
    LrDialogs.message('Photos à retoucher sélectionnées', detail, (#restantes > 0 or #bilan.doubles > 0 or prisesQuandMeme) and 'warning' or 'info')
  end)
end

LrTasks.startAsyncTask(selectionner)
