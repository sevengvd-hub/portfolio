# ROGUE PROTOCOL — version web mobile

Jeu d’action roguelite jouable dans un navigateur de téléphone, en paysage.

Cette livraison est une **version web mobile**. L’environnement ne peut pas produire de builds App Store ou Google Play.

## Lancer

Depuis ce dossier, servir les fichiers en HTTP (les modules ES ne fonctionnent pas toujours en `file://`) :

```bash
python3 -m http.server 8080
```

Puis ouvrir, sur le téléphone en paysage :

`http://<adresse-de-la-machine>:8080/rogue-protocol/`

Le fichier à ouvrir est `rogue-protocol/index.html`. Il n’y a pas d’URL publique : cette version n’est pas publiée. Un navigateur de téléphone doit charger ce dossier en HTTP, parce que les modules JavaScript ne se lancent pas de façon fiable en `file://`.

## Commandes

Disposition à deux pouces :

- Bas gauche : joystick virtuel (déplacement 360°)
- Bas droite : Attaque (maintien possible)
- À côté : Esquive
- Haut droite : Recharger, si besoin
- Haut : Pause

Les commandes se déplacent, se redimensionnent et changent d’opacité dans Paramètres.

Clavier de secours : ZQSD / WASD / flèches, Espace, Maj, R, Échap.

## Boucle

Menu → tutoriel facultatif → salles à difficulté croissante → cartes de récompense → résultat → recommencer.

Le temps du monde suit la vitesse de déplacement.

## Limites connues

- Pas de builds natifs iOS / Android.
- Pas de SDK publicitaire réel : les vidéos récompensées sont une simulation locale d’environ 30 secondes. Aucun réseau publicitaire ni crédit serveur n’existe dans cette version.
- Une vue simulée n’accorde la récompense que si elle va au bout ; une interruption n’accorde rien ; chaque identifiant de vue n’est crédité qu’une fois, en local.
- Sauvegarde locale uniquement (`localStorage`), sans compte ni serveur.
- Pas de coopération en ligne : le solo est le mode de la v1.
- La boutique est cosmétique et ne bloque pas le gameplay.
