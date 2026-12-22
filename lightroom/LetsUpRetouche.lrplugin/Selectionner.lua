--[[ Bibliothèque › Modules externes - Extras › « Sélectionner les photos à retoucher (CSV de Pilotage)… »

     1. on choisit le CSV exporté de Pilotage (« Photos à retoucher », d'un client ou de tous) ;
     2. le module retrouve ces photos dans le catalogue, par leur nom de fichier (sans dossier ni extension, sans tenir compte des majuscules) ;
     3. il affiche « Toutes les photos » et SÉLECTIONNE celles qu'il a trouvées : la touche B les met dans la Collection rapide.

     Il ne modifie aucune photo, n'écrit rien dans le catalogue et n'utilise pas le réseau. ]]
local LrApplication = import 'LrApplication'
local LrDialogs = import 'LrDialogs'
local LrTasks = import 'LrTasks'
local LrFunctionContext = import 'LrFunctionContext'
local LrProgressScope = import 'LrProgressScope'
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

--- La recherche rapide : Lightroom cherche « le nom contient l'un de ces mots », on ne garde que les noms exacts.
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

--- La recherche lente et sûre : chaque photo du catalogue, une à une (pour ce que la recherche rapide n'a pas trouvé).
local function chercherPartout(catalog, demande, trouvees, vues)
  local toutes = catalog:getAllPhotos()
  local noms = catalog:batchGetFormattedMetadata(toutes, { 'fileName' })
  for _, photo in ipairs(toutes) do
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

    local catalog = LrApplication.activeCatalog()
    local progres = LrProgressScope { title = 'Recherche des photos à retoucher…', functionContext = context }
    local trouvees, vues = {}, {}

    -- 1. vite ; 2. s'il en manque (ou si la recherche rapide n'a pas marché), partout.
    local vite = LrTasks.pcall(chercherVite, catalog, demande, trouvees, vues, progres)
    if progres:isCanceled() then return end
    local restantes = manquantes(demande, trouvees)
    if not vite or #restantes > 0 then
      progres:setCaption('Recherche dans tout le catalogue…')
      chercherPartout(catalog, demande, trouvees, vues)
      restantes = manquantes(demande, trouvees)
    end
    progres:done()

    local photos = {}
    for _, cle in ipairs(demande.ordre) do
      for _, photo in ipairs(trouvees[cle] or {}) do photos[#photos + 1] = photo end
    end
    local nbNoms = #demande.ordre - #restantes

    if #photos == 0 then
      LrDialogs.message('Aucune photo trouvée',
        'Aucune des ' .. #demande.ordre .. ' photos du CSV n’est dans ce catalogue. Vérifie que le bon catalogue est ouvert et que le tournage y est importé.', 'warning')
      return
    end

    -- La sélection ne tient que si les photos sont à l'écran : on affiche « Toutes les photos ».
    LrTasks.pcall(function() catalog:setActiveSources({ catalog.kAllPhotos }) end)
    catalog:setSelectedPhotos(photos[1], photos)

    local detail = nbNoms .. ' photo' .. (nbNoms > 1 and 's' or '') .. ' sur ' .. #demande.ordre .. ' retrouvée' .. (nbNoms > 1 and 's' or '')
      .. ' (' .. #photos .. ' image' .. (#photos > 1 and 's' or '') .. ' sélectionnée' .. (#photos > 1 and 's' or '') .. ', copies virtuelles comprises).'
      .. '\n\nAppuie sur B pour les mettre dans la Collection rapide.'
      .. '\nSi la sélection ne se voit pas, désactive le filtre de la bibliothèque (Cmd + L).'
    if #restantes > 0 then
      local montre = {}
      for i = 1, math.min(#restantes, 15) do montre[i] = restantes[i] end
      detail = detail .. '\n\nIntrouvable' .. (#restantes > 1 and 's' or '') .. ' dans ce catalogue : ' .. table.concat(montre, ', ')
        .. (#restantes > 15 and (' et ' .. (#restantes - 15) .. ' autres') or '') .. '.'
    end
    LrDialogs.message('Photos à retoucher sélectionnées', detail, #restantes > 0 and 'warning' or 'info')
  end)
end

LrTasks.startAsyncTask(selectionner)
