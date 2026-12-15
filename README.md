# project-noplay

Un jeu auquel on ne joue pas. Un être minuscule, entre l'organisme unicellulaire et le petit
robot, dérive dans une eau vue du dessus. Il rencontre d'autres petits êtres et les assimile :
chacun devient une partie de lui, placée en harmonie avec celles qu'il porte déjà.

En ligne : `https://<domaine>/project-noplay/` (page d'accueil, bouton « Jouer dans le navigateur »)
et le jeu à `https://<domaine>/project-noplay/play/`, sur la machine des autres jeux du studio.

## Ce qu'il y a dedans

- **La page d'entrée** : on choisit un pseudo, un pseudo généré est proposé (↻ pour un autre). Il
  est gardé dans le navigateur, et la couleur de départ de l'organisme en dépend.
- **Il vit sans nous** : l'organisme est gardé dans le navigateur sous le pseudo, et il continue
  de vivre en noplay quand personne ne regarde. Revenir avec le même pseudo le rend tel qu'il est
  devenu : le temps passé dehors est vécu d'un coup (une créature assimilée toutes les 5 s
  environ, comme en noplay, jusqu'à 60 jours), il a grandi, changé de forme et de couleurs, dérivé
  ailleurs. Pareil quand l'onglet revient au premier plan après avoir été caché. Un autre pseudo
  a son propre organisme.
- **noplay** (par défaut) : l'organisme vit seul. Il se laisse porter par le courant, s'intéresse à
  une créature, puis à une autre, avec des humeurs plus ou moins vives.
- **play** : le bouton en haut à droite (ou Espace) ; on clique ou on touche l'écran et il y va,
  tant que le doigt est posé. L'organisme reste toujours au centre de l'écran.
- **Six sortes de créatures**, chacune avec sa forme et sa façon de bouger, et ce qu'elle devient
  une fois assimilée :

  | Créature | Comportement | Devient |
  |---|---|---|
  | Amibe | dérive molle | une vacuole qui orbite à l'intérieur |
  | Flagellé | file par à-coups | un flagelle |
  | Cilié | glisse en tournant | une touffe de cils sur la membrane |
  | Rouage (petite machine) | lignes droites, pauses, quarts de tour | un engrenage, qui tourne en sens inverse de son voisin |
  | Œil | regarde l'organisme et s'écarte, timide | un œil qui regarde où il va |
  | Diatomée | presque immobile, vitreuse | une plaque de la coque extérieure |

- **L'harmonie** : les parties d'une même sorte partagent un anneau et s'y répartissent à
  intervalles égaux ; chaque nouvelle arrivée fait glisser les autres vers une symétrie à un
  membre de plus. Les anneaux des différentes sortes sont décalés de l'angle d'or. Les couleurs se
  fondent peu à peu dans une palette construite sur la teinte de l'organisme (qui elle-même dérive
  un peu vers celles qu'il assimile). Au-delà de huit parties d'une sorte, une nouvelle créature
  renforce les parties existantes au lieu d'en ajouter. L'organisme grandit doucement, la vue
  recule avec lui.
- **La forme** : la membrane prend peu à peu la forme de ce que l'organisme mange, chaque sorte
  pesant selon sa part dans son régime : lobes mous (amibes), goutte effilée vers l'arrière
  (flagellés), frange crénelée (ciliés), dents qui tournent (rouages), lentille bombée vers l'avant
  (œils), hexagone rigide qui ne respire presque plus (diatomées). Un régime mêlé donne une forme
  hybride ; les premières proies ne font que l'esquisser.

## Mobile d'abord

Pensé pour un téléphone, tenu en portrait ou en paysage, et la rotation en cours de partie :

- L'organisme a la même taille à l'écran dans les deux sens : la vue se règle sur le **petit côté**
  de l'écran (12 rayons de l'organisme), le grand côté montre simplement plus d'eau.
- **Plein écran** au toucher sur ENTRER (Android), et le bouton ⤢ du HUD pour en sortir ou y revenir.
  Sur iPhone, Safari ne permet pas le plein écran d'une page : l'**ajout à l'écran d'accueil**
  (manifeste, icônes) l'ouvre sans les barres du navigateur, dans les deux orientations.
- **L'écran reste allumé** (Wake Lock) : en noplay, personne ne le touche.
- La résolution est plafonnée à **2 pixels par pixel CSS** : au-delà, le téléphone chaufferait
  pour des traits qu'on ne distingue pas.
- Les boutons font au moins 44 px, le HUD évite l'encoche et la barre du bas (safe areas), et la
  page d'entrée se resserre en paysage et défile si le clavier ne lui laisse pas la place.
- En play, le doigt posé guide l'organisme tant qu'il reste posé. Le pincement et le double
  toucher ne zooment pas la page.

## Technique

Rust et Bevy 0.19 (la même pile que project-racing), en 2D : des disques remplis (maillages
partagés, dont un à bord adouci pour les halos) et des tracés au gizmo pour les membranes, cils,
engrenages ; HDR et bloom pour les lueurs. Pas de serveur : des fichiers statiques.

```
src/main.rs        l'application, la caméra
src/organism.rs    l'organisme : déplacement, assimilation, parties, dessin
src/shape.rs       sa forme, tirée de ce qu'il a assimilé
src/creatures.rs   les créatures : naissance, comportement, dessin
src/background.rs  l'eau : poussières en parallaxe, nuages lointains
src/draw.rs        disques, couleurs lumineuses, ondes
src/bridge.rs      ce que la page et le jeu se disent (noplay, compteur, pseudo, organisme gardé)
src/save.rs        l'organisme gardé entre deux visites (quelques lignes de texte)
site/index.html    la page d'accueil (`__VERSION__` remplacé par celle de Cargo.toml)
web/index.html     la page du jeu : pseudo, chargement, HUD, plein écran, écran allumé
web/manifest.webmanifest, web/icon-*.png   l'ajout à l'écran d'accueil
deploy/            construction web et mise en ligne
```

Construire le site (dans `target/deploy/web` : la page d'accueil, et le jeu dans `play/`) :

```sh
rustup target add wasm32-unknown-unknown
./deploy/tools.sh        # wasm-bindgen à la version de Cargo.lock, wasm-opt récent
./deploy/build-web.sh    # ~6 min la première fois ; --dev pour un essai rapide non optimisé
```

Essayer le jeu en local dans le navigateur : `./run.ps1 -Web` (`./run.sh --web`), sur
`http://localhost:8000/` ; `-Debug` pour un essai rapide non optimisé.
`?play` dans l'adresse démarre en play, `?speed=8` accélère le temps pour voir l'organisme grandir.

En natif : `./run.ps1` sous Windows, `./run.sh` sous Linux et macOS, en release sauf avec `-Debug` ;
`-Test` lance les tests, `-Help` liste les options. Espace bascule play / noplay, `NOPLAY_PSEUDO` donne le pseudo, `NOPLAY_SPEED` accélère le temps.
L'organisme y est gardé dans le dossier temporaire du système (`noplay.organism.<pseudo>.txt`).

## Mise en ligne

Comme project-racing : Apache sur la machine, la page d'accueil servie sous `/project-noplay/`, le jeu
sous `/project-noplay/play/`.

**À faire une fois, dans GitHub** (Settings → Secrets and variables → Actions) :

1. Secret `DEPLOY_HOST` = le domaine de la machine (une variable `DEPLOY_HOST` marche aussi).
2. Secret `DEPLOY_SSH_KEY` = une clé privée que root accepte sur cette machine (la même que pour
   project-mmo convient).
3. Secret `DEPLOY_USER`, facultatif : l'utilisateur de connexion, `root` par défaut (la première
   mise en place en a besoin).

Puis pousser un tag de version (`v` + la version de `Cargo.toml`, par exemple `v0.1.0`) : le
workflow **CI** construit la version web (job **Build**) puis la met en ligne (job **Deploy**). Il
ne tourne sur rien d'autre qu'un tag. Une fois en ligne, il publie la release GitHub du même tag, avec la version web en archive. Le premier déploiement prépare la machine
(`deploy/setup.sh` : le dossier `/var/www/html/project-noplay`, `/etc/apache2/project-noplay.conf`
inclus dans le virtual host TLS, vérifié par `apache2ctl configtest` et annulé s'il échoue) ; les
suivants ne font que remplacer les fichiers (`deploy/install.sh`).

Depuis une machine Linux ou macOS : `./deploy/deploy.sh --server root@<domaine>`.

Prérequis côté machine : Apache avec un virtual host `*:443` (le certificat existe déjà pour
project-racing), `mod_alias` ; `mod_headers` et `mod_deflate` si disponibles (le module wasm fait
14 Mo, 4,5 Mo compressé).
