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

--[[ Plusieurs photos du même nom : on garde celles prises un jour du tournage (à un jour près).
     Rend { departages = n, doubles = { noms encore en plusieurs exemplaires } } et réduit `trouvees` en place. ]]
local function departager(catalog, demande, trouvees)
  local bilan = { departages = 0, doubles = {} }
  local aRegarder = {}
  for _, cle in ipairs(demande.ordre) do
    local liste = trouvees[cle]
    if liste and #liste > 1 then
      for _, photo in ipairs(liste) do aRegarder[#aRegarder + 1] = photo end
    end
  end
  if #aRegarder == 0 then return bilan end

  local ok, infos = LrTasks.pcall(function() return catalog:batchGetRawMetadata(aRegarder, { 'dateTimeOriginal', 'isVirtualCopy' }) end)
  if not ok then infos = nil end

  for _, cle in ipairs(demande.ordre) do
    local liste = trouvees[cle]
    if liste and #liste > 1 and nombreDOriginaux(liste, infos) > 1 then
      local periodes = demande.jours[cle]
      local gardees = {}
      if periodes and #periodes > 0 and infos then
        for _, photo in ipairs(liste) do
          local jour = jourDePrise(infos, photo)
          if jour and Liste.dansLesPeriodes(jour, periodes, 1) then gardees[#gardees + 1] = photo end
        end
      end
      if #gardees > 0 then
        trouvees[cle] = gardees
        if nombreDOriginaux(gardees, infos) > 1 then
          bilan.doubles[#bilan.doubles + 1] = demande.noms[cle]
        else
          bilan.departages = bilan.departages + 1
        end
      else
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
    local restantes = manquantes(demande, trouvees)
    progres:done()

    local photos = {}
    for _, cle in ipairs(demande.ordre) do
      for _, photo in ipairs(trouvees[cle] or {}) do photos[#photos + 1] = photo end
    end
    local nbNoms = #demande.ordre - #restantes

    if #photos == 0 then
      LrDialogs.message('Aucune photo trouvée',
        'Aucune des ' .. #demande.ordre .. ' photos du CSV n’est ' .. (partout and 'dans ce catalogue' or 'dans les photos affichées')
        .. '. Vérifie que le bon catalogue est ouvert et que le tournage y est importé.', 'warning')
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
    if #restantes > 0 then
      detail = detail .. '\n\nIntrouvable' .. (#restantes > 1 and 's' or '') .. (partout and ' dans ce catalogue : ' or ' dans les photos affichées : ') .. quelques(restantes, 15) .. '.'
    end
    LrDialogs.message('Photos à retoucher sélectionnées', detail, (#restantes > 0 or #bilan.doubles > 0) and 'warning' or 'info')
  end)
end

LrTasks.startAsyncTask(selectionner)
