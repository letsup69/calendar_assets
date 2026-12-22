--[[ Let's Up – Photos à retoucher : un module pour Lightroom Classic.
     Il lit le CSV « Photos à retoucher » exporté de Pilotage, retrouve ces photos dans le catalogue
     et les sélectionne (puis tente de les mettre dans la Collection rapide).
     Rien ne sort de l'ordinateur : aucun accès au réseau. ]]
return {
  LrSdkVersion = 6.0,
  LrSdkMinimumVersion = 5.0,
  LrToolkitIdentifier = 'fr.lets-up.retouche',
  LrPluginName = "Let's Up – Photos à retoucher",
  LrLibraryMenuItems = {
    { title = 'Sélectionner les photos à retoucher (CSV de Pilotage)…', file = 'Selectionner.lua' },
  },
  VERSION = { major = 1, minor = 0, revision = 0 },
}
