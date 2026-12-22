--[[ La partie sans Lightroom : lire le CSV de Pilotage et comparer des noms de fichiers.
     Testable seule (aucun « import » de Lightroom ici). ]]
local Liste = {}

--- Le texte d'un fichier sans sa marque d'ordre d'octets (UTF-8).
function Liste.sansMarque(texte)
  if texte:sub(1, 3) == '\239\187\191' then return texte:sub(4) end
  return texte
end

--- Un CSV (séparateur « ; », guillemets doublés, lignes \r\n ou \n) en lignes de cellules.
function Liste.lireCsv(texte)
  texte = Liste.sansMarque(texte)
  local lignes, ligne, cellule = {}, {}, {}
  local dansGuillemets = false
  local i, n = 1, #texte
  local function finCellule() ligne[#ligne + 1] = table.concat(cellule); cellule = {} end
  local function finLigne()
    finCellule()
    if #ligne > 1 or ligne[1] ~= '' then lignes[#lignes + 1] = ligne end
    ligne = {}
  end
  while i <= n do
    local c = texte:sub(i, i)
    if dansGuillemets then
      if c == '"' then
        if texte:sub(i + 1, i + 1) == '"' then cellule[#cellule + 1] = '"'; i = i + 1 else dansGuillemets = false end
      else
        cellule[#cellule + 1] = c
      end
    elseif c == '"' then
      dansGuillemets = true
    elseif c == ';' then
      finCellule()
    elseif c == '\r' then
      -- ignoré : le \n qui suit finit la ligne
    elseif c == '\n' then
      finLigne()
    else
      cellule[#cellule + 1] = c
    end
    i = i + 1
  end
  if #cellule > 0 or #ligne > 0 then finLigne() end
  return lignes
end

--- Un nom de fichier sans dossier ni extension, en minuscules : « D:\x\DSC_1234.NEF » → « dsc_1234 ».
function Liste.cle(nom)
  nom = tostring(nom or '')
  nom = nom:gsub('^.*[/\\]', '')
  nom = nom:gsub('%.[^%.]+$', '')
  nom = nom:gsub('^%s+', ''):gsub('%s+$', '')
  return nom:lower()
end

local function colonne(entetes, mot)
  for i, e in ipairs(entetes) do
    if e:lower():gsub('^%s+', ''):gsub('%s+$', '') == mot then return i end
  end
  return nil
end

--- Les photos demandées par un CSV de Pilotage : { noms = { cle → nom affiché }, ordre = { cle, … }, clients = { cle → client } }.
--- Rend nil et un message si le fichier n'est pas un CSV de Pilotage.
function Liste.depuisCsv(texte)
  local lignes = Liste.lireCsv(texte)
  if #lignes < 1 then return nil, 'Le fichier est vide.' end
  local entetes = lignes[1]
  local cNom = colonne(entetes, 'sans extension') or colonne(entetes, 'nom du fichier')
  if not cNom then return nil, 'Ce fichier n’est pas le CSV « Photos à retoucher » de Pilotage (colonne « Nom du fichier » introuvable).' end
  local cClient = colonne(entetes, 'client')
  local cJours = colonne(entetes, 'date du tournage')
  local demande = { noms = {}, ordre = {}, clients = {}, jours = {}, avecJours = cJours ~= nil }
  for i = 2, #lignes do
    local brut = lignes[i][cNom]
    local cle = Liste.cle(brut)
    if cle ~= '' then
      if not demande.noms[cle] then
        demande.noms[cle] = brut
        demande.ordre[#demande.ordre + 1] = cle
        if cClient then demande.clients[cle] = lignes[i][cClient] end
      end
      -- Les jours de tournage de TOUTES les lignes de ce nom (le même nom chez deux clients : deux tournages).
      if cJours then
        for _, periode in ipairs(Liste.periodes(lignes[i][cJours])) do
          demande.jours[cle] = demande.jours[cle] or {}
          table.insert(demande.jours[cle], periode)
        end
      end
    end
  end
  if #demande.ordre == 0 then return nil, 'Le CSV ne contient aucune photo à retoucher.' end
  return demande
end

--- Le numéro d'un jour (jours juliens) : sert à comparer deux dates à un jour près. nil si la date n'en est pas une.
function Liste.numeroDuJour(texte)
  local a, m, j = tostring(texte or ''):match('^%s*(%d%d%d%d)%-(%d%d)%-(%d%d)')
  if not a then return nil end
  a, m, j = tonumber(a), tonumber(m), tonumber(j)
  if m < 1 or m > 12 or j < 1 or j > 31 then return nil end
  local x = math.floor((14 - m) / 12)
  local y = a + 4800 - x
  local z = m + 12 * x - 3
  return j + math.floor((153 * z + 2) / 5) + 365 * y + math.floor(y / 4) - math.floor(y / 100) + math.floor(y / 400) - 32045
end

--- « 2026-12-10 | 2026-12-12/2026-12-13 » → { { du = n, au = n }, … } (numéros de jour). Ce qui n'est pas une date est ignoré.
function Liste.periodes(texte)
  local liste = {}
  for morceau in (tostring(texte or '') .. '|'):gmatch('([^|]*)|') do
    local debut, fin = morceau:match('^%s*(%d%d%d%d%-%d%d%-%d%d)%s*/%s*(%d%d%d%d%-%d%d%-%d%d)')
    if not debut then debut = morceau:match('^%s*(%d%d%d%d%-%d%d%-%d%d)') end
    local du, au = Liste.numeroDuJour(debut), Liste.numeroDuJour(fin or debut)
    if du and au then liste[#liste + 1] = { du = math.min(du, au), au = math.max(du, au) } end
  end
  return liste
end

--- Ce jour (« AAAA-MM-JJ ») tombe-t-il dans une des périodes, à `marge` jours près (1 par défaut : minuit passé, fuseau de l'appareil) ?
function Liste.dansLesPeriodes(jour, periodes, marge)
  local n = Liste.numeroDuJour(jour)
  if not n then return false end
  marge = marge or 1
  for _, p in ipairs(periodes or {}) do
    if n >= p.du - marge and n <= p.au + marge then return true end
  end
  return false
end

--- Des paquets de noms pour la recherche (Lightroom cherche « l'un de ces mots ») : pas plus de `taille` noms par paquet.
function Liste.paquets(ordre, taille)
  local paquets, courant = {}, {}
  for _, cle in ipairs(ordre) do
    courant[#courant + 1] = cle
    if #courant >= taille then paquets[#paquets + 1] = courant; courant = {} end
  end
  if #courant > 0 then paquets[#paquets + 1] = courant end
  return paquets
end

return Liste
