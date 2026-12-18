# ROGUE PROTOCOL — projet iOS

Application iPhone qui affiche le jeu en plein écran. Le menu, les commandes tactiles et les vidéos récompensées simulées sont ceux de `rogue-protocol/index.html`, copiés dans l’app. Aucun site publié n’est nécessaire.

Identifiant : `com.sevengevaudan.rogueprotocol` (à remplacer avant une fiche App Store).

Orientation : paysage.

## Ouvrir dans Xcode

Sur un Mac, avec Xcode 15 ou plus récent :

1. Ouvrir `rogue-protocol-ios/RogueProtocol.xcodeproj`.
2. Choisir la cible **RogueProtocol**, puis **Signing & Capabilities**.
3. Cocher la signature automatique et sélectionner une équipe.
4. Choisir un simulateur iPhone, ou un iPhone branché, puis lancer.

Au moment de la compilation, si le dossier voisin `rogue-protocol/index.html` est présent, il est recopié dans `RogueProtocol/game/` avant d’être embarqué. La copie déjà dans le projet suffit si ce dossier voisin est absent.

## Compte Apple

Un identifiant Apple gratuit permet en général de lancer l’app sur le simulateur et, avec des limites, sur un appareil personnel.

Un compte **Apple Developer Program** payant sera nécessaire plus tard pour TestFlight, un profil de distribution et l’envoi sur l’App Store. Cette étape ne couvre ni les publicités réelles, ni la soumission.

## Limite de cet environnement

Cette machine est sous Linux. Elle n’a pas Xcode ni le SDK iOS. Elle ne peut pas compiler l’app, ni produire un binaire signé, un `.ipa`, ou une archive prête pour l’App Store. Le projet est complet pour être ouvert dans Xcode sur un Mac.
