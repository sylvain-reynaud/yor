# Windows et Linux face au Mac : ce qui manque

Ce que Cra fait sur Mac, et où en est chaque chose sous Windows et Linux. Relevé du 22 décembre 2026, fait en lisant le code des deux
côtés, de l'interface au moteur, sans relancer le navigateur. « Fait » veut donc dire : le code est là d'un bout à l'autre.
Les approximations déjà connues sont dans [windows-linux-plan.md](windows-linux-plan.md).

## En bref

| État | Lignes | Sens |
|---|---|---|
| fait | 153 | le code est là, de l'interface au moteur |
| partiel | 59 | marche, mais il manque ce que dit la ligne |
| absent | 8 | rien à l'écran |
| en cours | 9 | un autre agent y travaille en ce moment |
| sans objet | 16 | n'a pas de sens hors du Mac |
| **total** | **245** | |

Il reste donc **67 lignes** à faire : 44 petites (S), 20 moyennes (M), 3 grandes (L). 34 demandent du C++, donc une
recompilation du moteur. Une ligne « fait » en regroupe souvent plusieurs du Mac : ces nombres comparent des sujets, pas un pourcentage.

Le même relevé, compté dans les sources :

| Quoi | Total | Fait | Partiel | Absent | Sans objet ou interne |
|---|---|---|---|---|---|
| Commandes (annexe A) | 136 | 129 | 0 | 6 | 1 |
| Réglages enregistrés (annexe B) | 194 | 136 | 2 | 21 | 35 |
| Patchs du moteur du Mac (annexe C) | 116 | 59 | 0 | 21 à reprendre, 6 à trier | 30 |

Tailles : S, une ligne, un menu ou un petit geste ; M, un sujet entier avec ses essais ; L, plusieurs écrans ou un nouveau morceau du moteur.
« Lot » renvoie aux lots de travail, à la fin.

## 1. Fenêtre, démarrage et menus

| Sur Mac | État | Ce qui manque | C++ | Taille | Lot | Où |
|---|---|---|---|---|---|---|
| Boutons de la fenêtre | en cours | Dessinés comme sur Mac, à gauche ; il les faut à droite, comme sous Windows | oui | S |  | `Lights.svelte` |
| Une seule barre d'adresse | en cours | Deux adresses se voient à la fois | non | S |  | `Sidebar.svelte`, `PaneBar.svelte` |
| Rouvrir après un arrêt brutal | en cours | La barre « Restaurer » de Chrome s'affiche | oui | S |  | `cra_layout.cc`, `apply-desktop.py` |
| Déplacer la fenêtre par le haut de la barre | fait |  |  |  |  | `cra_view.cc` (Drags) |
| Plusieurs fenêtres, navigation privée, Blank Window | fait |  |  |  |  | `windows_test` |
| Rouvrir les fenêtres et onglets au démarrage | partiel | Sous Wayland, la place n'est pas retrouvée (une application n'y sait pas où elle est) | non | S |  | `Shell.swift`, `commands_test` |
| Menu de l'application (Fichier, Édition, Présentation, Espaces, Onglets, Archive, Extensions, Fenêtre, Aide) | fait | Le bouton « ⋯ » a les huit menus du Mac, avec leurs touches et leurs cases |  |  |  | `DesktopAppMenu.swift`, `Shell+AppMenu.swift`, `commands_test` |
| Undo, Redo, Copier, Coller, Tout sélectionner | fait | Par les touches et le menu de la page |  |  |  | moteur |
| À propos de Cra, version copiée d'un clic | fait | La version de Cra et celle du moteur, dans Réglages ▸ Système |  |  |  | `DesktopSettings.swift`, `troubleshooting_test` |
| Aide ▸ Essential Keyboard Shortcuts | fait | Sur la fenêtre, pas dans une fenêtre à elle |  |  |  | `Essentials.svelte` |
| Aide ▸ Dépannage (données, infos, diagnostics) | fait | Les diagnostics sont un ZIP, sans noms de sites si on le veut |  |  |  | `DesktopDiagnostics.swift`, `Shell+Troubleshooting.swift`, `troubleshooting_test` |
| Fenêtre ▸ Stay On Top | fait | Absent du menu sous Wayland, qui ne le permet pas |  |  |  | `Shell+Commands.swift`, `cra_view.cc` |
| Plein écran de la fenêtre | fait | Barre latérale à sa place, ou cachée et sortie du bord ; la page remplit alors l'écran |  |  |  | `cra_layout.cc`, `look_test` (pas encore lancé) |
| Quitter : question, téléchargements en cours | fait | Fermer la dernière fenêtre pendant un téléchargement pose la question de Cra |  |  |  | `Shell+Dialog.swift`, `downloads.cc`, `quit_test` |
| Premier lancement : animation, import, favoris, thème | partiel | Dans la fenêtre du navigateur et non la sienne ; « Try It for a Week » manque | non | S | H | `Shell+Onboarding.swift` |
| Import de Zen | en cours | Les espaces ne viennent pas | non | M |  | `ZenImporter.swift`, `Shell+Import.swift` |
| Import d'Arc, Dia, Chrome, Edge, Firefox | partiel | Dia sous Windows sans ses espaces (fichier chiffré) ; mots de passe de Chrome sous Windows par un fichier CSV ; extensions proposées en pages du magasin | non | M | H | `DesktopBrowsers.swift` |
| Import de Safari, Crest, Phi, Yab, Ardia | sans objet | Ces navigateurs n'existent que sur Mac |  |  |  | `Services/Import` |
| Menu du Dock, icône dans la barre des menus | sans objet | Remplacés par la liste de la barre des tâches (partie 15) |  |  |  | `MenuBarItem.swift` |
| Lueur qui monte au lancement | fait | Par-dessus la page aussi, une fois par fenêtre |  |  |  | `App.svelte`, `Shared.swift` |
| Choisir l'icône de Cra | partiel | La page et l'icône du lanceur de Linux marchent ; celle des fenêtres et des raccourcis de Windows est écrite, à compiler et à essayer | oui | S | L | `AppIcons.svelte`, `Shell+AppIcon.swift`, `app_icon.cc` |
| Ombres, coins et contour de fenêtre de macOS | sans objet | C'est le bureau qui les dessine |  |  |  | `WindowRimLayer.swift` |

## 2. Barre latérale

| Sur Mac | État | Ce qui manque | C++ | Taille | Lot | Où |
|---|---|---|---|---|---|---|
| Favoris, onglets épinglés, onglets du jour, dossiers | fait |  |  |  |  | `Sidebar.svelte`, `browser_test` |
| Glisser pour ranger, ranger dans un dossier, faire un split | fait |  |  |  |  | `TabRow.svelte`, `drop.ts` |
| Choisir plusieurs onglets (⌘-clic, ⇧-clic) | fait |  |  |  |  | `Shell+Picks.swift`, `sidebar_test` |
| Balayer à deux doigts pour changer d'espace | fait |  |  |  |  | `swipe.ts`, `pager.svelte.ts`, `wheels.cc` |
| Boutons de souris pour changer d'espace | fait |  |  |  |  | `App.svelte` |
| Balayer jusqu'à la Bibliothèque ou au nouvel espace | fait |  |  |  |  | `pager.svelte.ts`, `NewSpacePlus.svelte` |
| Déposer un lien, un texte ou un fichier dans la barre | fait |  |  |  |  | `drop.ts`, `Shell+Rows.swift` |
| Sortir un onglet dans sa propre fenêtre en le glissant | fait |  |  |  |  | `Shell+TearOff.swift` |
| Glisser un onglet vers une autre fenêtre | fait |  |  |  |  | `drop.ts`, `TabRow.svelte` |
| ⌥-clic : ouvrir à côté ; ⌥-glisser : copier | fait | Ctrl copie aussi |  |  |  | `TabRow.svelte` |
| Clic du milieu sur un onglet : le fermer | fait | Pas sur un favori |  |  |  | `TabRow.svelte` |
| Favori : clic du milieu, double-clic, ⌘-clic | fait |  |  |  |  | `hand.svelte.ts`, `Shell+Rows.swift` |
| Double-clic sur le vide : nouvel onglet ; sur un nom : renommer | fait |  |  |  |  | `hand.svelte.ts` |
| Carte au survol d'un onglet (titre, adresse, mémoire) | fait | Settings ▸ Tab card on hover, éteinte au départ comme sur Mac |  |  |  | `TabCard.svelte` |
| Bulles d'aide d'Arc, avec le raccourci | partiel | Faites pour la barre, la Bibliothèque et les Little Windows ; celles du système en haut de la barre, dans l'adresse, la barre de la page et les réglages | non | S | B | `Tips.svelte`, `hangs.ts` |
| Pastille de messages non lus sur un favori | fait |  |  |  |  | `Shell+Previews.swift`, `FavoriteBadge` |
| Favoris aux couleurs du site | fait | Couleur du site, Tile Color ▸, Colorful favorite outline |  |  |  | `tints.ts`, `look.test.ts` |
| Haut-parleur, muet, onglet non lu, point d'enregistrement | fait |  |  |  |  | `TabRow.svelte`, `player_test` |
| Bouton « aller à l'onglet ouvert » quand la liste défile | fait |  |  |  |  | `JumpButton.svelte` |
| Cartes de dossier (groupes façon Dia) | fait |  |  |  |  | `Shell+Rows.swift`, `TabRow.svelte` |
| Aperçu d'un dossier au survol | fait | La carte est opaque, là où le Mac floute la page |  |  |  | `FolderPreview.svelte`, `Shell+Previews.swift` |
| Dossiers dynamiques (GitHub, Jira, RSS…) | partiel | L'essai dans le navigateur n'a pas été lancé ; pas de plugin à installer | non | M | I | `Shell+LiveFolders.swift`, `livefolders_test` |
| Onglets non chargés estompés | fait |  |  |  |  | `DesktopFade`, `look.test.ts` |
| Barre latérale à droite | fait | Les boutons de la fenêtre restent à droite, au-dessus d'elle |  |  |  | `App.svelte`, `Shell+Floating.swift`, `look_test` (pas encore lancé) |
| Barre flottante quand elle est cachée | partiel | Fond opaque ; sous Wayland, le pointeur hors de la fenêtre n'est pas connu | oui | M | G | `Shell+Floating.swift` |
| Largeur, double-clic pour revenir, navigation au clavier | fait |  |  |  |  | `floating_test`, `Shell+KeyRing.swift` |
| Taille des onglets, texte, barre étroite | fait |  |  |  |  | `DesktopAppearance`, `look.test.ts` |
| Lecteur en bas de la barre | fait | Voir la partie 12 |  |  |  | `Player.svelte`, `player_test` |
| Annuler « Clear Today » | fait | Ctrl+Z hors d'un champ ; le Mac n'a pas de bouton non plus |  |  |  | `sidebar_checks.inc` |

## 3. Menus du clic droit

| Sur Mac | État | Ce qui manque | C++ | Taille | Lot | Où |
|---|---|---|---|---|---|---|
| Onglet : copier, renommer, icône, muet, split, dupliquer, favori, archiver | fait |  |  |  |  | `menus.ts` |
| Onglet : Share… | fait |  |  |  |  | `menus.ts`, `Shell+Capture.swift` |
| Onglet : New Folder with Tab, Move to Folder, New Space… | fait |  |  |  |  | `menus.ts` |
| Onglet : Archive Tabs Above | fait |  |  |  |  | `menus.ts` |
| Onglet épinglé : Edit Pinned URL… | fait |  |  |  |  | `Shell+Rows.swift` |
| Onglet : couleur, New Group with Tab, Move to Group | fait |  |  |  |  | `Shell+Rows.swift` |
| Onglet : Cast…, Notify Me… | fait |  |  |  |  | `menus.ts`, `Shell+Watch.swift` |
| Onglet : Move to Container | fait |  |  |  |  | `DesktopContainers.swift`, `Shell+Containers.swift` |
| Plusieurs onglets choisis | fait |  |  |  |  | `Shell+Picks.swift` |
| Dossier | fait |  |  |  |  | `menus.ts` |
| Split | fait |  |  |  |  | `menus.ts` |
| Espace | fait |  |  |  |  | `DesktopSpaceMenu.swift`, `Shell+Containers.swift` |
| Bouton + | fait | Avec New Easel |  |  |  | `menus.ts` |
| Lien dans une page : ouvrir en onglet, split, Little Window, fenêtre, privé | fait | Split View et Little Window sous New Window ; sans les lignes en trop de Chrome |  |  |  | `page_menu.cc`, `pages_test` |
| Image : chercher avec son moteur, Capture Image… | fait | La recherche suit le moteur choisi (en anglais, comme sur Mac) |  |  |  | `page_menu.cc`, `Shell+Capture.swift` |
| Texte choisi : Search … for au-dessus de Copy | fait |  |  |  |  | `page_menu.cc` |
| Page : Translate, View Source, Inspect | fait |  |  |  |  | `page_menu.cc` |
| Extension (barre et centre de contrôle) | fait | Avec ses propres lignes et son accès au site ; à vérifier par `extension_menu_test` sur un moteur reconstruit |  |  |  | `DesktopExtensions.swift`, `extensions.cc` |
| Précédent et Suivant, appui long : l'historique de l'onglet | fait | Aussi au clic droit ; Ctrl-clic sur un bouton : la page dans un nouvel onglet |  |  |  | `pages.svelte.ts`, `PageOver.svelte`, `pages_test`, `taken_test` |
| Recharger, appui long : vider le cache… | fait | Clic droit sur Recharger dans la barre de la page, comme sur Mac |  |  |  | `Shell+Address.swift`, `PaneBar.svelte` |
| Téléchargement | fait |  |  |  |  | `Downloads.svelte`, `Shell+Downloads.swift` |
| Bibliothèque : archives, espaces, Boosts, médias | partiel | Les Easels y sont ; Share Boost à vérifier avec l'agent Boosts | non | S | K | `Library.svelte` |
| Services, dictée, partage de macOS dans les menus | sans objet | Fonctions de macOS |  |  |  | `AppDelegate.swift` |

## 4. Barre de commande et raccourcis

| Sur Mac | État | Ce qui manque | C++ | Taille | Lot | Où |
|---|---|---|---|---|---|---|
| Onglets, historique, archives, recherche, commandes, espaces, dossiers | fait |  |  |  |  | `Shell+Bar.swift`, `search_test` |
| Recherche dans un site (Tab), un espace, les onglets | fait |  |  |  |  | `SuggestionEngine.swift` |
| Ouvrir en arrière-plan ou à côté depuis la barre | fait |  |  |  |  | `BarField.svelte` |
| Les commandes du Mac qui manquaient | partiel | 13 restent (annexe A), chacune attend sa fonction | non | M | | `KeyBindings.swift` → `Shell+Perform.swift` |
| Edit Theme, Rename Space, Delete Space, Mute Tab par la barre | fait |  |  |  |  | `Shell+Commands.swift` |
| Paste and Go | fait |  |  |  |  | `Shell+Commands.swift`, `cra_view.cc` |
| Copy URL as Quote | fait |  |  |  |  | `Shell+Commands.swift` |
| Copy URL : ligne choisie dans la barre, ou plusieurs onglets | fait |  |  |  |  | `Shell+Commands.swift` |
| Quick Actions (mots-clés à soi) | fait |  |  |  |  | `QuickActions.svelte`, `Shell+Routes.swift` |
| New ChatGPT Message | partiel | La commande marche ; son interrupteur (Max) n'est pas dans les réglages | non | S | D | `Shell+Commands.swift` |
| Commandes d'extensions dans la barre | fait |  |  |  |  | `ExtensionCommand`, `Shell+SiteControls.swift` |
| Couleur du site sur la ligne choisie | fait |  |  |  |  | `DesktopScopeLook`, `CommandBar.svelte` |
| Raccourcis modifiables, priorité page ou Cra | fait |  |  |  |  | `DesktopKeys.swift`, `settings_test` |
| Un raccourci sur les autres claviers (AZERTY…) | partiel | Le moteur donne la lettre tapée ; jamais essayé sur Windows | non | S | H | `KeyboardLayoutCharacters.swift` |
| Raccourci Little Window depuis une autre application | partiel | Linux : `cra cra-boost:little-window`, à lier à une touche du bureau, ouvre la Little Window vide ; Cra ne prend pas la touche lui-même | oui | M | H | `GlobalHotkey.swift` → partie 15, `DesktopLittle.swift` |
| Air Traffic Control : tel site dans tel espace | fait |  |  |  |  | `Routes.svelte`, `Shell+Routes.swift` |
| Liens d'autres applications vers Cra | fait |  |  |  |  | `little_test` |
| Clic sur un lien qui part dans un autre navigateur | en cours | Chrome s'est ouvert à côté | oui | S |  | `g_external_link` |
| Demander avant d'ouvrir une application (mailto, Zoom) | fait | La question est celle de Cra ; les sites qui ouvrent des liens sont dans les réglages, comme sur Mac, qui n'a pas de liste des applications |  |  |  | `page_tells.cc`, `link_handlers.cc`, `LinkHandlers.svelte`, `taken_test` |

## 5. Adresse, navigation et page

| Sur Mac | État | Ce qui manque | C++ | Taille | Lot | Où |
|---|---|---|---|---|---|---|
| Barre au-dessus de la page, avec les extensions épinglées | fait |  |  |  |  | `PaneBar.svelte` |
| Modifier l'adresse sur place, avec suggestions | fait | Le panneau d'Arc sur l'adresse, la saisie sur place et les suggestions sous la barre ; pas la barre de développeur |  |  |  | `Shell+Address.swift`, `AddressEdit.svelte`, `commands_test` |
| Cacher la barre jusqu'à ce qu'on en ait besoin | fait |  |  |  |  | `DesktopFloatingBar`, `Shell+Toolbar.swift`, `Hang.svelte`, `look_test` (pas encore lancé) |
| Barre de chargement | fait |  |  |  |  | `LoadingBar.svelte`, `DesktopLoadingLook.swift` |
| Adresse d'un lien survolé | fait |  |  |  |  | `DesktopPageTurn.swift`, `PageOver.svelte`, `pages_test` |
| Chercher dans la page | fait | Avec « Use Selection to Find » et « Jump to Selection » |  |  |  | `PageOver.svelte`, `cra_view.cc`, `pages_test` |
| Zoom, avec son avis | fait |  |  |  |  | `cra_view.cc`, `pages_test` |
| Balayer à deux doigts pour revenir | fait | Celui de Chromium, avec sa flèche ; ferme aussi l'onglet venu d'un lien et la Little Window. Jamais essayé sur un vrai pavé tactile |  |  |  | `page_edits.py`, `page_tells.cc`, `Shell+Page.swift` |
| Précédent, sur un onglet ouvert par un lien : le ferme et revient | fait |  |  |  |  | `Shell+Page.swift`, `shell_test` |
| « Quitter le site ? » en fermant un onglet, un Peek, en quittant | fait | Onglet, onglet épinglé, Peek, archivage : la question vient avant que l'onglet parte ; fenêtre et sortie : celle de Chrome |  |  |  | `DesktopPageLeaves.swift`, `cra_view.cc`, `leave_test` |
| Page qui ne répond plus ; page plantée | fait | La page plantée a la carte d'Arc ; celle qui ne répond plus a la fenêtre de Chrome et n'empêche pas de fermer son onglet |  |  |  | `PageOver.svelte`, `Shell+Page.swift`, `pages_test`, `leave_test` |
| Pop-ups bloqués : avis, et ouvrir | fait | Un bouton dans l'adresse : ouvrir, tout ouvrir, toujours permettre |  |  |  | `Popups.svelte`, `page_tells.cc`, `pages_test` |
| Pop-ups demandés par une page (connexion) | fait | Un onglet, ou un Peek depuis un onglet épinglé ; la page qui l'a ouvert reçoit sa réponse |  |  |  | `Shell+Links.swift`, `page_edits.py`, `taken_test` |
| Certificat, cadenas, « Not Secure » | fait | Cadenas rouge dans l'adresse d'une page http ; la fiche du certificat est celle de Chrome |  |  |  | `Address.svelte`, `SiteControls.svelte`, `privacy.cc` |
| Page Historique sans limite de temps | fait |  |  |  |  | `cra-history-no-expiry.patch` |
| La page mesure sa vraie largeur | fait |  |  |  |  | `cra_view.cc`, `pages_test` |
| Page d'accueil : recherche, sites, fonds, astuces | partiel | Ni la lumière à l'arrivée, ni dictée, ni fond du bureau | non | S | L | `Home.svelte` |
| Enregistrer la page (HTML, une seule page, PDF) | fait | Par la fenêtre de Chrome : HTML seul, un seul fichier, page complète ; un PDF s'enregistre tel quel, une page en PDF passe par Imprimer |  |  |  | `Shell+Perform.swift` |
| Imprimer | fait | Aperçu de Chrome |  |  |  | `Shell+Perform.swift` |
| Outils de développement | partiel | Ceux de Chrome, ancrés sans la poignée ni les coins d'Arc | oui | S | J | `EmbeddedDevTools.swift` |
| Mode développeur par site, sa barre, ses captures | fait |  |  |  |  | `DesktopDeveloperBar.swift`, `Shell+Developer.swift`, `DeveloperBar.svelte`, `devtools.cc`, `developer_test` |
| En-têtes modifiés, avec leur bandeau | absent | L'outil `browser_headers` des agents, et le bandeau qui le dit : rien à montrer sans MCP. À faire avec lui, lot L | oui | M | L | `BrowserHeadersService.swift`, `HeaderOverrideBanner.swift` |

## 6. Ce que les pages demandent au navigateur

| Sur Mac | État | Ce qui manque | C++ | Taille | Lot | Où |
|---|---|---|---|---|---|---|
| Notifications, position, caméra, micro : la question | fait | Dessinée par Cra |  |  |  | `permission_prompt.cc`, `chrome_ui_test` |
| Une question attend que son onglet soit devant | fait |  |  |  |  | `Shell+Permissions.swift` |
| Alertes et questions des pages | fait | Dans la feuille de Cra, sur leur page |  |  |  | `page_asks.cc`, `Shell+Asks.swift`, `asks_test` |
| Connexion HTTP, FedCM, paiement, certificat client | partiel | Fenêtres de Chrome, comme sur Mac pour la connexion HTTP ; FedCM, paiement et certificat client jamais essayés ici | oui | M | A | `Tests/web-features.tsv`, `asks_test` |
| Enregistrer un mot de passe | fait | Dans la feuille de Cra |  |  |  | `page_asks.cc`, `Shell+Asks.swift`, `asks_test` |
| Remplir un mot de passe | fait | Par Chromium |  |  |  | moteur |
| Menus, dates, couleurs, pipette, choix de fichiers | fait | Ceux de Chrome et du bureau |  |  |  | moteur |
| USB, série, HID, Bluetooth | partiel | Fenêtres de Chrome attachées à une barre cachée ; l'essai est écrit, à lancer, et rien n'a été fait avec un vrai appareil | oui | S | A | `g_popup_anchor`, `choosers_test` |
| Partager son écran ou un onglet | partiel | Fenêtre de Chrome (portail du bureau sous Wayland) ; pas les marques d'onglet partagé | oui | M | C | `TabSharing` |
| Clés de sécurité | fait | Fenêtre de Chrome ou de Windows Hello |  |  |  | moteur |
| Passkeys du trousseau iCloud, Touch ID | sans objet | Fonctions d'Apple |  |  |  | `PasskeyAccessService.swift` |
| Codes reçus par SMS remplis tout seuls | sans objet | Viennent de l'iPhone par macOS |  |  |  | `VerificationField.swift` |
| Cast | partiel | Fenêtre de Chrome ; à essayer sur un vrai appareil | oui | S | J | `cra-cast-dialog.patch` |
| Partager depuis une page (navigator.share) | partiel | Windows a son panneau ; Linux n'en a pas | oui | S | E | `SharingService.swift` |
| Plein écran et pointeur : l'avis | fait | Le message de Cra ; Échap deux fois si la page tient aussi le clavier |  |  |  | `DesktopPageTaken.swift`, `Shell+Page.swift`, `taken_test` |
| Déposer un fichier dans une page | fait |  |  |  |  | moteur |
| Films protégés (Widevine) | partiel | Le module est là ; jamais essayé avec un vrai film | non | S | H | `widevine_test` |

## 7. Split View, Peek et Little Window

| Sur Mac | État | Ce qui manque | C++ | Taille | Lot | Où |
|---|---|---|---|---|---|---|
| Split : ajouter, fermer, tourner, grille, piles, focus au clavier | fait |  |  |  |  | `Shell+Split.swift`, `split_test` |
| Split : saisir un séparateur | fait |  |  |  |  | `Panes.svelte` |
| Split : image d'un onglet glissé, animation d'ouverture | partiel | La ligne suit le pointeur, pas la carte : ni Windows ni Linux ne changent l'image d'un glisser en cours. Le Mac n'anime pas l'ouverture | non | S | G | `SplitPaneTransition.swift` |
| Split renommé : rouvrir le dernier volet utilisé | fait |  |  |  |  | `Shell+Split.swift` |
| Peek : Maj-clic, liens d'autres sites, agrandir, fermer | fait |  |  |  |  | `Shell+Peek.swift`, `peek_test` |
| Peek : fermer en balayant | partiel | Deux doigts vers la droite le ferment, avec les seuils du Mac ; la carte ne suit pas les doigts. À essayer sur un vrai pavé tactile | oui | S | G | `Peek.svelte`, `Shell+Peek.swift` |
| Peek : barre qui se cache | fait |  |  |  |  | `DesktopFloatingBar`, `Peek.svelte` |
| Little Window : ouvrir, déplacer dans un espace, extensions | fait |  |  |  |  | `Little.svelte`, `little_test` |
| Little Window : profil du site | fait | La page se recharge dans l'autre profil, comme sur Mac ; à essayer dans le navigateur |  |  |  | `Shell+Little.swift`, `Little.svelte` |
| Little Window : animation, balayage, barre qui se cache | partiel | La barre se cache, le balayage recule ou avance ; il manque l'animation d'ouverture | oui | S | G | `LittleToolbarView.swift` |
| Little Window : archivée après un temps | fait |  |  |  |  | `Shell+Little.swift` |

## 8. Espaces, profils, thèmes et synchro

| Sur Mac | État | Ce qui manque | C++ | Taille | Lot | Où |
|---|---|---|---|---|---|---|
| Créer, renommer, ranger, supprimer, exporter un espace | fait |  |  |  |  | `Shell+SpaceMenu.swift` |
| Glisser les espaces en bas de la barre | fait |  |  |  |  | `Dock.svelte` |
| Profils séparés, un par espace | fait |  |  |  |  | `profiles_test` |
| Éditeur de thème, grain, clair et sombre | partiel | Le panneau est opaque | non | S | G | `ThemeEditor.svelte` |
| Fenêtre translucide | absent | Le bureau ne se voit pas à travers (Mica ou Acrylic sous Windows ; flou de KDE) | oui | M | G | `SidebarBackdrop` |
| Verre liquide | sans objet | Matière de macOS 26 |  |  |  | `ArcGlassImage.swift` |
| Conteneurs (cookies séparés par onglet) | partiel | Les extensions non empaquetées n'y vont pas ; une Little Window ouverte depuis un conteneur n'y reste pas. Les liens `ext+container:` attendent un moteur reconstruit | non | S | J | `DesktopContainers.swift`, `Shell+Containers.swift`, `Containers.svelte` |
| Synchro par iCloud | sans objet | iCloud n'existe pas ici ; un dossier partagé la remplace |  |  |  | `CloudKitSyncTransport.swift` |
| Synchro par un dossier | partiel | Marche ; jamais essayée avec un vrai Mac, invisible de l'iPhone | non | S | H | `Shell+Sync.swift`, `sync_test` |
| Handoff | sans objet | Entre appareils Apple |  |  |  | `HandoffPublisher.swift` |

## 9. Bibliothèque et téléchargements

| Sur Mac | État | Ce qui manque | C++ | Taille | Lot | Où |
|---|---|---|---|---|---|---|
| Bouton de la Bibliothèque | en cours | Un clic en bas fait planter Cra | oui | S |  | `LibraryButton.svelte` |
| Téléchargements, archives, espaces | fait |  |  |  |  | `library_test` |
| Médias | en cours | L'essai n'avait pas été lancé | non | S |  | `media_test` |
| Boosts dans la Bibliothèque | en cours | L'essai n'avait pas été lancé | non | S |  | `boosts_test` |
| Easels | fait | La page de la Bibliothèque ; voir la partie 14 |  |  |  | `EaselGrid.svelte`, `easels_test` |
| Téléchargement : animation, vignette, glisser le fichier dehors | fait |  |  |  |  | `DownloadFlight.svelte`, `drag_file.cc` |
| Téléchargement : renommer, annuler le nom | fait |  |  |  |  | `DownloadRenameCard.svelte`, `Shell+Downloads.swift` |
| Noms de téléchargement remis au propre | sans objet | Fait par Apple Intelligence |  |  |  | `TidyDownloadsService.swift` |
| Captures d'écran récentes dans la liste | fait |  |  |  |  | `DesktopDownloads.swift`, `Shell+Downloads.swift` |
| Share Cra, carte de membre | fait | Un lien à copier : pas de menu de partage du système |  |  |  | `MemberCard.svelte`, `ShareCra.svelte`, `Shell+Member.swift`, `troubleshooting_test` |

## 10. Extensions

| Sur Mac | État | Ce qui manque | C++ | Taille | Lot | Où |
|---|---|---|---|---|---|---|
| Installer du Chrome Web Store, retirer, options | fait |  |  |  |  | `extensions_test`, `webstore_test` |
| Clic sur une extension, sa fenêtre | partiel | Fenêtre de Chrome ; pas les coins, l'accroche ni la taille gardée d'Arc | oui | M | F | `ExtensionPopupWindow.swift` |
| Épingler, ordre, pastille de nombre | fait |  |  |  |  | `extensions.cc` |
| Page Extensions des réglages | fait | Liste par profil, dossier ou fichier .crx, dans le profil de l'espace affiché ; à vérifier par `extension_menu_test` sur un moteur reconstruit |  |  |  | `Extensions.svelte`, `Shell+Extensions.swift`, `profile_extensions.cc` |
| Raccourcis des extensions | partiel | Réglables par la page de Chrome. Une commande de Cra garde sa touche, sauf si elle est réglée sur « le site d'abord » : l'extension la prend alors avant elle, pas sur le Mac | oui | S | F | `ExtensionCommands` |
| Panneaux latéraux d'extension | partiel | Celui de Chrome, à droite de la page ; pas les coins ni l'en-tête du Mac, ni dans la page d'un autre profil ; à vérifier par `extension_menu_test` sur un moteur reconstruit | oui | M | F | `cra_layout.cc` |
| Anciennes extensions (Manifest V2, uBlock Origin) | fait | Le patch du Mac, tel quel ; à vérifier par `extension_menu_test` sur un moteur reconstruit |  |  |  | `mac_patches.py` |
| Partager une extension entre profils | fait | Les patchs du Mac, tels quels ; l'installation depuis le magasin est à essayer sur un moteur reconstruit |  |  |  | `DesktopExtensionList.swift`, `Shell+Extensions.swift`, `profile_extensions.cc` |
| Accès aux sites | fait | À vérifier par `extension_menu_test` sur un moteur reconstruit |  |  |  | `ExtensionSiteAccess`, `extensions.cc` |
| Programmes liés (1Password, etc.) | partiel | Dossiers propres à Chromium ; ceux de Chrome ne sont pas lus | oui | S | F | `NativeMessagingHosts.swift` |
| Extensions voient les bons onglets et la bonne fenêtre | partiel | Les patchs du Mac pour les onglets cachés n'ont pas été repris | oui | M | F | `cra-hidden-pages-tabs-query.patch`, `cra-tabs-shown-index.patch` |

## 11. Centre de contrôle, Boosts et vie privée

| Sur Mac | État | Ce qui manque | C++ | Taille | Lot | Où |
|---|---|---|---|---|---|---|
| Panneau du site : extensions, Boosts, pubs, PiP, données | fait |  |  |  |  | `SiteControls.svelte` |
| Panneau du site : partager, capturer | fait |  |  |  |  | `SiteControls.svelte` |
| Panneau du site : Developer Mode, Dark Website | fait |  |  |  |  | `Shell+SiteControls.swift` |
| Panneau du site : More dans un Peek | fait |  |  |  |  | `Shell+SiteControls.swift` |
| Boosts : couleurs, polices, zap, code | fait | Essai en cours par un autre agent |  |  |  | `Shell+Boosts.swift` |
| Blocage : Standard, Strict, listes, cookies, « My filters » | partiel | La toute première seconde peut passer | non | S | G | `Shell+Blocking.swift`, `adblock_test` |
| HTTPS seulement | fait |  |  |  |  | `Shell+Settings.swift` |
| DNS sécurisé | fait | Dans Réglages ▸ Privacy |  |  |  | `DesktopSecureDNS.swift`, `privacy.cc`, `asks_test` |
| Protection contre l'empreinte | fait | Le patch du Mac, tel quel, et son réglage |  |  |  | `mac_patches.py`, `blocking.cc` |
| Couper les appels de Chromium à Google | fait | 13 des 14 patchs du Mac, tels quels ; le 14e (RLZ) ne sert qu'à un Chrome de marque. En plus, Google n'est plus interrogé au démarrage sur les comptes des cookies ; à vérifier par `network_test` sur un moteur reconstruit |  |  |  | `mac_patches.py`, `page_edits.py`, `network_test` |
| Safe Browsing | partiel | Celui de Chromium, avec les patchs du Mac pour ses mises à jour. Sans clé Google dans la construction, les listes ne se mettent peut-être pas à jour : une clé est à fournir | non | S | A | `mac_patches.py` |
| Statistiques et rapports d'arrêt, si on accepte | sans objet | Rien n'est envoyé ici ; à décider avant d'ajouter |  |  |  | `SharingService.swift` |

## 12. Vidéo, son et mémoire

| Sur Mac | État | Ce qui manque | C++ | Taille | Lot | Où |
|---|---|---|---|---|---|---|
| Picture in Picture automatique et ses boutons | partiel | Sous Wayland, le bureau place la fenêtre ; ni lancer, ni pincer, ni fenêtre couverte ; appels dans la fenêtre de Chrome (`auto-pip-tab-hidden`) | oui | M | C | `picture_controls.cc` |
| Lecteur : titre, pochette, pause, suivant, volume | partiel | Pas la variante avec pochette, avancement et sauts de 15 s (« Player with artwork ») | non | M | C | `DesktopPlayer.swift`, `Shell+Player.swift`, `Player.svelte`, `now_playing.cc` |
| Lecteur pendant un appel : micro, caméra | fait |  |  |  |  | `PlayerCall`, `player_test` |
| Pause All Media | fait |  |  |  |  | `Shell+Player.swift`, `now_playing.cc` |
| Couper le son d'un onglet | fait |  |  |  |  | `Shell+Menu.swift` |
| Vidéo plein écran dans son propre bureau | sans objet | Mission Control |  |  |  | `VideoSpaceWindow.swift` |
| Endormir les onglets inutilisés | fait | Sauf l'original d'un onglet épinglé dont un split montre la copie : il reste en mémoire comme les autres |  |  |  | `DesktopTabSleep.swift`, `Shell+Sleep.swift`, `tab_sleep.cc`, `sleep_test` |
| Garder des sites éveillés | fait | La même liste que chrome://settings/performance |  |  |  | `DesktopKeepActive.swift`, `KeepActive.svelte` |
| Économie d'énergie | absent | Chromium la règle seul | oui | S | C | `PowerSource.swift` |
| Pages d'avance pour ouvrir plus vite | absent | Tout | oui | S | L | `SparePages.swift` |

## 13. Réglages

| Sur Mac | État | Ce qui manque | C++ | Taille | Lot | Où |
|---|---|---|---|---|---|---|
| Fenêtre des réglages | partiel | Un panneau sur la page, pas une fenêtre | non | S | L | `Settings.svelte` |
| Recherche, raccourcis, profils, moteurs, vie privée | fait |  |  |  |  | `settings_test`, `profile_settings_test` |
| Apparence : translucide, taille, couleurs, coins, marge | partiel | Il manque la fenêtre translucide | oui | M | G | `DesignPages.swift` |
| Sites sombres, et sites gardés clairs | fait |  |  |  |  | `DesktopDarkWebsites`, `Shell+DarkWebsites.swift`, `cra_desktop/dark_websites.cc`, `look_test` (pas encore lancé) |
| Aperçus (dossiers, agenda, mail, Notion, GitHub) | fait |  |  |  |  | `DesktopSitePreview`, `Shell+SitePreviews.swift`, `cra_desktop/hidden_pages.cc`, `previews_test` |
| Liens : ouvrir devant, applications, sites, Air Traffic Control | partiel | Air Traffic Control et les sites y sont ; ouvrir devant et les applications non | non | S | D | `DesktopSettings.swift` |
| Onglets : ⌃Tab entre espaces, onglets non chargés | fait | Un clic depuis une autre application ouvre toujours l'onglet, comme partout sous Windows et Linux |  |  |  | `Shell+Switcher.swift`, `DesktopFade` |
| Barre d'adresse : édition sur place, suggestions, Reader | fait |  |  |  |  | `DesktopSettings.swift` |
| Système : mémoire, énergie, sons | partiel | La mémoire y est ; pas l'énergie ni les sons de Cra, qui n'ont pas d'effet ici | non | S | C | `SystemPages.swift` → `DesktopSettings.swift` |
| Traduction, langue | partiel | Langues et correcteur oui ; traduction non | oui | M | J | `TranslatePopover.swift` |
| Mises à jour et canal | partiel | Le canal New/Stable ; à sa place, un choix : seules, seulement prévenir, jamais | non | S | H | `SystemPages.swift`, `DesktopUpdate.swift` |
| Mesure des performances | absent | Tout | non | M | L | `PerformancePane.swift` |
| Retour haptique du pavé tactile | sans objet | Pavés tactiles d'Apple |  |  |  | `SidebarModel.swift` |
| Moteur de Safari par site | sans objet | WebKit d'Apple |  |  |  | `SiteEnginesView.swift` |

## 14. Captures, Easels, lecture, agents et IA

| Sur Mac | État | Ce qui manque | C++ | Taille | Lot | Où |
|---|---|---|---|---|---|---|
| Capturer une partie de la page | partiel | Manque l'éditeur (Edit) ; pas de son ; une molette sur un cadre d'un autre site ne le fait pas défiler | non | M | K | `Capture.svelte`, `Shell+Capture.swift`, `capture.cc`, `capture_test` |
| Capturer toute la page, en portrait | fait | Le fond d'écran n'est pas proposé comme fond du portrait |  |  |  | `Portrait.svelte`, `capture.cc`, `capture_test` |
| Capturer une image, une fenêtre | fait | Une image par son menu ; la fenêtre par l'outil du système, Cra n'en a qu'une à prendre |  |  |  | `Capture.svelte`, `page_menu.cc` |
| Partager une page, un dossier, un split | fait | La page par le panneau de Windows ; sous Linux, copier le lien ou l'envoyer par e-mail |  |  |  | `share.cc`, `Shell+Capture.swift` |
| Easels : dessiner, coller, page vivante | fait |  |  |  |  | `Easel.svelte`, `Shell+Easels.swift`, `easel_live.cc`, `easels_test` |
| Lecteur de texte (Reader) | fait | L'article est posé dans la page, sans les styles ni les scripts du site |  |  |  | `DesktopReader.swift`, `Reader.svelte`, `reader_test` |
| Traduire une page | absent | Le Mac traduit sur le Mac, avec Apple ; rien d'équivalent ici, et la traduction de Google enverrait le texte. Piste locale à décider : l'API Translator de Chromium (paquets de langue téléchargés de Google, texte gardé sur l'ordinateur), sinon Bergamot | oui | L | J | `TranslatePopover.swift`, `translate-ui.patch` |
| Être prévenu quand une page change | partiel | Sans Apple Intelligence : les prix, les nombres et les mots de la phrase sont comparés par des règles, en anglais et en français ; le moteur reste à recompiler pour l'essayer | oui | S | J | `PageWatchWords.swift`, `watched_pages.cc`, `watch_test` |
| Installer un site comme application | fait | Les applications web de Chrome, avec la fenêtre de question de Cra ; le moteur reste à recompiler pour l'essayer |  |  |  | `web_apps.cc`, `Shell+WebApps.swift`, `apps_test` |
| Prochaine réunion, Join Meeting | fait |  |  |  |  | `Shell+SitePreviews.swift`, `SitePreview.svelte`, `previews_test` |
| Agents : MCP, contrôle des pages, marques | absent | Tout | oui | L | L | `Services/MCP*.swift`, `AgentsPane.swift` |
| Rangement, titres, résumés, questions sur la page | sans objet | Apple Intelligence ; le projet n'accepte pas d'IA en ligne |  |  |  | `MaxPane.swift` |
| AppleScript, Événements Apple | sans objet | Automatisation de macOS |  |  |  | `AppleScripting.swift` |

## 15. À la place d'une chose du Mac (Windows et Linux)

| Sur Mac | État | Ce qui manque | C++ | Taille | Lot | Où |
|---|---|---|---|---|---|---|
| Mises à jour automatiques (Sparkle) | partiel | Le redémarrage tout seul quand la personne est absente, la reprise d'un téléchargement. Jamais essayé sur un vrai Windows ni depuis GitHub, et rien n'est installé tant que la clé publique manque ([desktop-updates.md](desktop-updates.md)) | non | L | H | `SoftwareUpdater.swift` → `Updates.swift`, `DesktopUpdate.swift` |
| Notifications du système | partiel | Celles de Chromium ; celle de Windows, une fois Cra fermé, n'a pas été essayée | oui | S | H | `SystemNotificationCenter.swift`, `registration.py` |
| Touches de lecture du clavier, panneau de lecture du système | partiel | Chromium parle à Windows et à MPRIS. À essayer sur un vrai bureau : lecture et piste suivante au clavier, onglet caché ; le nom affiché, qui peut être Chromium | oui | S | C | `NowPlaying.swift` |
| Liste de la barre des tâches (menu du Dock) | partiel | Linux : New Window et Incognito. Windows : celle de Chromium, à vérifier ; ni Little Window ni espaces | oui | S | H | `cra.desktop` |
| Avancée et pastille sur l'icône | partiel | Chromium le fait sous Windows ; à vérifier sous Linux | oui | S | H | `cra-download-dock-badge.patch` |
| Clair ou sombre du système | partiel | Suivi au travers de Chromium ; à essayer sous GNOME, KDE et Windows | non | S | H | `palette.ts` |
| Navigateur par défaut | partiel | Marche ; Windows ouvre ses réglages. Pas de commande | non | S | H | `default_browser.cc`, `registration.py` |
| Raccourci global | absent | RegisterHotKey sous Windows, portail GlobalShortcuts sous Linux | oui | M | H | `GlobalHotkey.swift` |
| Imprimer | fait | Aperçu de Chrome, imprimantes du système |  |  |  | moteur |
| Choix de l'écran à partager | partiel | Portail sous Wayland. À essayer sur un vrai bureau : un écran, une fenêtre, un onglet, et le refus | oui | S | C | moteur |
| Correcteur d'orthographe | fait | Réglable par profil ; neuf langues sont fournies avec la version Linux, les autres viennent de Google ; Windows a son propre correcteur |  |  |  | `page_edits.py`, `cra_desktop/BUILD.gn`, `search_engines.cc` |
| Clavier chinois, japonais, coréen | partiel | Par Chromium dans les pages ; jamais essayé dans la barre de commande | non | S | H | `BarField.svelte` |
| Écrans à 125 %, 150 %, 200 % | partiel | L'interface suit ; les bords et images n'ont pas été contrôlés à chaque échelle | non | S | H | `App.svelte` |
| Plusieurs écrans, échelles différentes | partiel | Places gardées sauf sous Wayland ; débranchement non essayé | oui | S | H | `cra_view.cc` |
| Pavé tactile | fait |  |  |  |  | `wheels.cc`, `swipe.ts` |
| Écran tactile | partiel | Appui long, onglet glissé et passage d'un espace à l'autre, essayés avec un doigt simulé ; la barre cachée ne sort pas au doigt, et rien n'a été essayé sur un vrai écran | non | S | L | `touch.ts`, `App.svelte`, `access_test` |
| Fenêtres côte à côte de Windows (Snap) | en cours | Le menu du bouton Agrandir ne sort pas ; suit les boutons de fenêtre | oui | S |  | `browser_frame_view_win.cc` |
| Lecteurs d'écran (Narrateur, Orca) | partiel | Chaque bouton essayé a un nom, les avis sont annoncés ; reste à écouter avec Narrateur et Orca | non | S | L | `App.svelte`, `BarField.svelte`, `access_test` |
| Mouvements réduits du système | fait | Seul ce qui dit une attente tourne encore |  |  |  | `app.css`, `motion.ts`, `access_test` |
| Trousseau (GNOME, KDE, Windows) | partiel | GNOME essayé ; KDE jamais | non | S | H | `Credentials.swift` |
| Installeur signé, paquets, magasins | partiel | L'installeur de Windows n'est pas signé : SmartScreen prévient | non | M | H | `cra.nsi`, `package-linux-distros.sh` |
| Textes de Chromium | partiel | Ses fenêtres disent encore « Chromium » | oui | S | H | `rebrand_strings.py` |

## Dans quel ordre

Trois temps, quatre lots à la fois. Dans un même temps, chaque lot a ses fichiers. Six fichiers servent à tous : `Shell.swift`, `host.ts`, `cra_view.cc`,
`DesktopSettings.swift`, `BUILD.gn` et `apply-desktop.py`. On n'y ajoute que ses propres lignes, dans un commit à part, vite fusionné ; le reste va dans un
fichier neuf. Le moteur est long à compiler : regrouper le C++ d'un temps en une ou deux compilations. Les lignes « en cours » passent d'abord.

### Premier temps : ce qu'une personne venue d'Arc cherche dans la première heure

#### Lot A : Pages et vie privée (3 lignes)

Restent les fenêtres de Chrome jamais essayées ici (FedCM, paiement, certificat client, appareils) et la clé de Safe Browsing.

- **Lignes** : Connexion HTTP, FedCM, paiement, certificat client ; USB, série, HID, Bluetooth ; Safe Browsing.
- **À suivre sur Mac** : `engine/chromium/cra/bridge.mm` (1700 à 1850), `PageCloseAsk.swift`, `BrowserManager+BlockedPopups.swift`, `ChromiumDialogs.swift`, `LinkPreview*`.
- **Fichiers touchés** : `cra_desktop/page_tells.cc`, `page_edits.py`, `Shell+Page.swift`, `PageOver.svelte` ; `apply-desktop.py`, `cra_view.cc`.
- **Essais** : `leave_test`, `pages_test`, `asks_test`, `taken_test` et `network_test` pour ce qui est fait ; `chrome_ui_test` pour les fenêtres de Chrome.

#### Lot B : Barre latérale à la main (1 ligne)

Fait, sauf les bulles d'aide hors de la barre.

- **Lignes** : Bulles d'aide d'Arc, avec le raccourci.
- **À suivre sur Mac** : `SidebarMenus.swift`, `SidebarWheel.swift`, `SpaceListView+Drop.swift`, `TabHoverCardController.swift`, `SidebarRowPicks`, `PickedTabsMenu`.
- **Fichiers touchés** : `Sidebar.svelte`, `TabRow.svelte`, `SplitRow.svelte`, `menus.ts`, `drop.ts`, `Shell+Menu.swift` ; nouveau `Shell+Picks.swift` ; `cra_view.cc` pour sortir un onglet.
- **Essais** : essais de l'interface pour chaque geste et menu ; `browser_test` (choix, glisser) ; `windows_test` (onglet sorti) ; `shell_test`.

#### Lot C : Son, lecteur et mémoire (7 lignes)

Le lecteur, Pause All Media, le sommeil des onglets et ses réglages, le point rouge des appels sont faits. Il reste :

- **Lignes** : Partager son écran ou un onglet ; Picture in Picture automatique et ses boutons ; Lecteur : titre, pochette, pause, suivant, volume ; Économie d'énergie ; Système : mémoire, énergie, sons ; Touches de lecture du clavier, panneau de lecture du système ; Choix de l'écran à partager.
- **À suivre sur Mac** : `NowPlayingIsland.swift`, `TabSharing`, `PowerSource.swift`.
- **Fichiers touchés** : `Player.svelte`, `Shell+Player.swift`, `cra_desktop/now_playing.cc`, `picture_controls.cc`.
- **Essais** : `player_test` et `sleep_test`, avec `tone.mp4` (`CRA_SLEEP_SPEED` fait passer les minutes plus vite) ; `picture_test`.

#### Lot D : Commandes, adresse et liens (17 lignes)

Le menu de Cra, les commandes manquantes, Air Traffic Control, la barre de chargement, l'édition de l'adresse sur place.

- **Lignes** : Rouvrir les fenêtres et onglets au démarrage ; Menu de l'application (Fichier, Édition, Présentation, Espaces, Onglets, Archive, Extensions, Fenêtre, Aide) ; Aide ▸ Essential Keyboard Shortcuts ; Fenêtre ▸ Stay On Top ; Recharger, appui long : vider le cache… ; 35 commandes du Mac ; Edit Theme, Rename Space, Delete Space, Mute Tab par la barre ; Paste and Go ; Copy URL as Quote ; Copy URL : ligne choisie dans la barre, ou plusieurs onglets ; Quick Actions (mots-clés à soi) ; New ChatGPT Message ; Air Traffic Control : tel site dans tel espace ; Modifier l'adresse sur place, avec suggestions ; Barre de chargement ; Liens : ouvrir devant, applications, sites, Air Traffic Control ; Barre d'adresse : édition sur place, suggestions, Reader.
- **Commandes** : `newChatGPTMessage`, `copyURLQuote`, `pasteAndGo`, `editTheme`, `renameSpace`, `deleteSpace`, `muteTab`, `resetSpaceTabs`, `stayOnTop`, `quickActions`, `setDefaultBrowser`, `essentialShortcuts`.
- **À suivre sur Mac** : `KeyBindings.swift`, `AppDelegate.buildMenus`, `AirTrafficControlView.swift`, `LinksPane.swift`, `QuickActionsView.swift`, `SidebarAddressEdit`.
- **Fichiers touchés** : `Shell+Perform.swift`, `Shell+Bar.swift`, `PaneBar.svelte`, `Panes.svelte` ; nouveaux `AppMenu.svelte`, `Shell+Routes.swift`, `Routes.svelte`.
- **Essais** : `shell_test` (chaque commande fait quelque chose), `search_test`, `settings_test` (une règle envoie un site dans son espace).

### Deuxième temps

#### Lot E : Captures, partage, fichiers (1 ligne)

Fait, sauf le partage demandé par une page sous Linux ; l'éditeur des captures attend le dessin des Easels (lot K).

- **Lignes** : Partager depuis une page (navigator.share).
- **À suivre sur Mac** : `CaptureOverlay.swift`, `CaptureEditor.swift`, `PageCapture.swift`, `DownloadFlight.swift`, `DownloadRenameCard.swift`.
- **Fichiers touchés** : nouveaux `Capture.svelte`, `Shell+Capture.swift`, `Shell+Share.swift`, `cra_desktop/capture.cc` ; `Downloads.svelte`, `downloads.cc`.
- **Essais** : nouveau `capture_test` (taille et contenu de l'image) ; `chrome_ui_test` (téléchargement).

#### Lot F : Extensions (11 lignes)

Page des réglages, panneaux latéraux, Manifest V2, accès aux sites, raccourcis, partage entre profils.

- **Lignes** : Extension (barre et centre de contrôle) ; Commandes d'extensions dans la barre ; Clic sur une extension, sa fenêtre ; Page Extensions des réglages ; Raccourcis des extensions ; Panneaux latéraux d'extension ; Anciennes extensions (Manifest V2, uBlock Origin) ; Partager une extension entre profils ; Accès aux sites ; Programmes liés (1Password, etc.) ; Extensions voient les bons onglets et la bonne fenêtre.
- **À suivre sur Mac** : `ExtensionsPane.swift`, `ExtensionSidePanel.swift`, `ExtensionPopupWindow.swift`, `ExtensionActionMenu`, patchs `extension-*`.
- **Fichiers touchés** : `extensions.cc`, `DesktopExtensions.swift`, `SiteControls.svelte`, `apply-desktop.py` ; nouveaux `Extensions.svelte`, `side_panel.cc`.
- **Essais** : `extensions_test` avec une extension V2 et une à panneau ; `webstore_test`.

#### Lot G : Apparence et mise en page (21 lignes)

Taille et couleurs des onglets, barre à droite, sites sombres, transparence, marges, barres qui se cachent, plein écran.

- **Lignes** : Plein écran de la fenêtre ; Favoris aux couleurs du site ; Onglets non chargés estompés ; Barre latérale à droite ; Barre flottante quand elle est cachée ; Taille des onglets, texte, barre étroite ; Couleur du site sur la ligne choisie ; Cacher la barre jusqu'à ce qu'on en ait besoin ; Split : saisir un séparateur ; Split : image d'un onglet glissé, animation d'ouverture ; Peek : fermer en balayant ; Peek : barre qui se cache ; Little Window : profil du site ; Little Window : animation, balayage, barre qui se cache ; Éditeur de thème, grain, clair et sombre ; Fenêtre translucide ; Panneau du site : More dans un Peek ; Blocage : Standard, Strict, listes, cookies, « My filters » ; Apparence : translucide, taille, couleurs, coins, marge ; Sites sombres, et sites gardés clairs ; Onglets : ⌃Tab entre espaces, onglets non chargés.
- **Commandes** : `toggleDarkWebsites`, `toggleDarkWebsiteForSite`.
- **À suivre sur Mac** : `DesignPages.swift`, `SidebarSide`, `ToolbarAutoHide`, `DarkWebsitesSetting.swift`, `FloatingSidebar.swift`.
- **Fichiers touchés** : `App.svelte`, `app.css`, `palette.ts`, `cra_layout.cc`, `Shell+Floating.swift`, `Little.svelte`, `Peek.svelte` ; nouveau `DesktopLookSettings.swift`.
- **Essais** : `floating_test`, `little_test`, `peek_test`, `settings_test` ; images comparées à celles du Mac.

#### Lot H : Installation et système (20 lignes)

Mises à jour, notifications, raccourci global, liste de la barre des tâches, essais sur de vrais postes.

- **Lignes** : Premier lancement : animation, import, favoris, thème ; Import d'Arc, Dia, Chrome, Edge, Firefox ; Un raccourci sur les autres claviers (AZERTY…) ; Raccourci Little Window depuis une autre application ; Films protégés (Widevine) ; Synchro par un dossier ; Mises à jour et canal ; Mises à jour automatiques (Sparkle) ; Notifications du système ; Liste de la barre des tâches (menu du Dock) ; Avancée et pastille sur l'icône ; Clair ou sombre du système ; Navigateur par défaut ; Raccourci global ; Clavier chinois, japonais, coréen ; Écrans à 125 %, 150 %, 200 % ; Plusieurs écrans, échelles différentes ; Trousseau (GNOME, KDE, Windows) ; Installeur signé, paquets, magasins ; Textes de Chromium.
- **Commandes** : `rebuildArcProfiles`.
- **À suivre sur Mac** : `SoftwareUpdater.swift`, `UpdateBanner.swift`, `GlobalHotkey.swift`, `SystemNotificationCenter.swift`, `SystemPages.swift`.
- **Fichiers touchés** : `desktop/linux`, `desktop/windows`, `scripts/package-*` ; nouveaux `cra_desktop/global_keys.cc`, `taskbar.cc`.
- **Essais** : `installer_test`, `package_test`, nouveau `update_test` (fausse version servie en local) ; une liste à cocher sur Windows 11, GNOME et KDE.

### Troisième temps

#### Lot I : Aperçus et services (5 lignes)

Favoris qui montrent agenda, courrier et pull requests, dossiers au survol, prochaine réunion.

- **Lignes** : Pastille de messages non lus sur un favori ; Aperçu d'un dossier au survol ; Dossiers dynamiques (GitHub, Jira, RSS…) ; Aperçus (dossiers, agenda, mail, Notion, GitHub) ; Prochaine réunion, Join Meeting.
- **Commandes** : `joinNextMeeting`.
- **À suivre sur Mac** : `FavoritePreviewCard.swift`, `FolderPreview.swift`, `LiveCalendarClient.swift`, `OutlookClient.swift`.
- **Fichiers touchés** : nouveaux `Preview.svelte`, `Shell+Previews.swift` ; `fetch.cc`, `Shell+LiveFolders.swift`.
- **Essais** : tests CraCore des aperçus, déjà écrits ; nouveau `previews_test` sur de fausses pages ; `livefolders_test`.

#### Lot J : Lire et développer (11 lignes)

Reader, traduction, Notify Me, sites en applications, conteneurs, mode développeur.

- **Lignes** : Onglet : Cast…, Notify Me… ; Outils de développement ; Mode développeur par site, sa barre, ses captures ; Cast ; Conteneurs (cookies séparés par onglet) ; Panneau du site : Developer Mode, Dark Website ; Traduction, langue ; Lecteur de texte (Reader) ; Traduire une page ; Être prévenu quand une page change ; Installer un site comme application.
- **Commandes** : `installApp`, `notifyMe`, `readerMode`, `toggleDeveloperMode`.
- **À suivre sur Mac** : `ReaderOverlayView.swift`, `BrowserManager+Translation.swift`, `PageWatchService.swift`, `InstallPageAsApp.swift`, `DeveloperExtensionsPopover.swift`.
- **Fichiers touchés** : nouveaux `Reader.svelte`, `Shell+Reader.swift`, `Shell+Watch.swift`, `Developer.svelte`, `cra_desktop/web_apps.cc`.
- **Essais** : un essai par fonction, sur des pages servies en local.

#### Lot K : Easels (3 lignes)

La toile, ses fichiers, sa page dans la Bibliothèque.

- **Lignes** : Capturer une partie de la page (son éditeur) ; Bouton + ; Bibliothèque : archives, espaces, Boosts, médias ; Easels ; Easels : dessiner, coller, page vivante.
- **À suivre sur Mac** : `UI/Easel`, `docs/desktop-easels-plan.md`.
- **Fichiers touchés** : nouveaux `Easel.svelte`, `Shell+Easels.swift`, `DesktopEasels.swift` ; `Library.svelte`.
- **Essais** : tests CraCore de l'éditeur ; nouveau `easel_test`.

#### Lot L : Agents et finitions (9 lignes)

MCP, carte de membre, icône au choix, accessibilité, écran tactile, performances.

- **Lignes** : Lueur qui monte au lancement ; Choisir l'icône de Cra ; Page d'accueil : recherche, sites, fonds, astuces ; Share Cra, carte de membre ; Pages d'avance pour ouvrir plus vite ; Fenêtre des réglages ; Mesure des performances ; Agents : MCP, contrôle des pages, marques ; Écran tactile ; Lecteurs d'écran (Narrateur, Orca) ; Mouvements réduits du système ; En-têtes modifiés, avec leur bandeau.
- **Commandes** : `connectAgent`.
- **À suivre sur Mac** : `Services/MCP*.swift`, `AgentsPane.swift`, `MemberCardView.swift`, `AppIconPicker.swift`.
- **Fichiers touchés** : nouveaux `Shell+Agents.swift`, `Agents.svelte`, `cra_desktop/agents.cc` ; `Home.svelte`, `motion.ts`.
- **Essais** : tests CraCore de MCP, déjà écrits ; nouveau `agents_test` ; un essai avec Orca et Narrateur.

## Annexe A : les commandes

Celles de `KeyBindings.swift`. Une commande absente n'est ni proposée ni prise au clavier : la touche va à la page.

- **fait** (133) : `newTab`, `newWindow`, `newBlankWindow`, `newIncognitoWindow`, `newLittleWindow`, `reopenClosedTab`, `editURL`, `newFolder`, `newSpace`, `newProfile`, `newBoost`, `closeWindow`, `closeTab`, `savePageAs`, `share`, `capturePage`, `captureFullPage`, `capturePortrait`, `print`, `copyURL`, `copyURLMarkdown`, `find`, `findNext`, `findPrevious`, `useSelectionForFind`, `jumpToSelection`, `toggleSidebar`, `toggleToolbar`, `appearanceAutomatic`, `appearanceLight`, `appearanceDark`, `collapsePinned`, `stop`, `exit`, `reload`, `hardReload`, `clearCache`, `clearCookies`, `clearSiteData`, `openPasswords`, `resetZoom`, `zoomIn`, `zoomOut`, `viewSource`, `devTools`, `inspectElement`, `jsConsole`, `cast`, `taskManager`, `pictureInPicture`, `addSplitView`, `addRightSplit`, `addBottomSplit`, `closeSplitPane`, `separateFromSplit`, `expandSplitPane`, `flipSplitOrientation`, `nextSplitPane`, `previousSplitPane`, `focusPaneLeft`, `focusPaneRight`, `focusPaneUp`, `focusPaneDown`, `nextSpace`, `previousSpace`, `changeProfile`, `manageSpaces`, `pinTab`, `nextTab`, `previousTab`, `revealTab`, `recentTab`, `recentTabBackward`, `recentTabAllSpaces`, `recentTabAllSpacesBackward`, `clearToday`, `favoriteTab`, `renameTab`, `duplicateTab`, `openTabInLittleWindow`, `newTabInGroup`, `resetTab`, `unloadTab`, `collapseAllFolders`, `expandAllFolders`, `manageExtensions`, `openExtensions`, `goBack`, `goForward`, `viewArchive`, `showArchive`, `clearArchive`, `openLibrary`, `viewDownloads`, `viewBoosts`, `viewMedia`, `promoteLittleWindow`, `littleWindowOpenInMenu`, `closeLittleWindows`, `settings`, `importData`, `clearBrowsingData`, `languageSettings`, `releaseNotes`, `replacePinWithCurrent`, `newDocument`, `checkForUpdates`, `newGroupWithTab`, `pauseAllMedia`, `newChatGPTMessage`, `copyURLQuote`, `pasteAndGo`, `editTheme`, `renameSpace`, `deleteSpace`, `muteTab`, `resetSpaceTabs`, `stayOnTop`, `quickActions`, `setDefaultBrowser`, `essentialShortcuts`, `installApp`, `notifyMe`, `readerMode`, `toggleDeveloperMode`, `toggleDarkWebsites`, `toggleDarkWebsiteForSite`, `joinNextMeeting`, `newEasel`, `viewEasels`, `shareCra`, `revealData`, `copyAppInfo`.
- **absent** (2) : `connectAgent`, `rebuildArcProfiles`.
- **sans objet** (1) : `allowAppleEventsJavaScript`.

Les suites numérotées (`splitPane1`…, `item1` à `item9`, `space1`…, `moveTabToSpace1`…) et celles des dossiers dynamiques sont faites.

## Annexe B : les réglages enregistrés

Les champs d'`AppSettings`. Le fichier garde ceux qui n'ont pas d'effet ici, pour la synchro avec un Mac. « Interne » : une
marque de migration ou un ancien champ, sans ligne dans les réglages.

- **fait** (136) : `tabColors`, `tabHoverCard`, `swipeBetweenSpaces`, `searchEngine`, `customSearchEngines`, `newTabsAtTop`, `newFoldersAtTop`, `newTabButtonAtTop`, `showToolbar`, `toolbarShowsFullURL`, `memberName`, `peekClosesOnBack`, `hasSeenImportPrompt`, `introPlayed`, `peekLinksToOtherSites`, `peekInEveryTab`, `peekExpandInSourceTab`, `peekOnShiftClick`, `littleWindowOnOptionCommandClick`, `splitMorePanes`, `splitGrid`, `splitStacks`, `splitMiddleClickAddsPane`, `groupCommandClickedLinks`, `optionShiftClickOpensTabInGroup`, `linksStayInPinnedFolders`, `folderCards`, `recentTabsInCurrentSpace`, `backgroundTabsBelowCurrent`, `autoPictureInPicture`, `autoPictureInPictureOnSpaceSwitch`, `autoPictureInPictureSites`, `adAwayEnabled`, `anudeepEnabled`, `customBlocklists`, `disabledCustomBlocklists`, `strictListsVersion`, `personalBlockFilters`, `pausedFilterHosts`, `personalFiltersEnabled`, `warnBeforeQuitting`, `autoArchiveToast`, `httpsOnly`, `websiteAppearance`, `mediaLibraryEnabled`, `mediaFolders`, `mediaHidden`, `littleWindowArchiveAfter`, `restoreWindows`, `startOnNewTab`, `newTabOpens`, `newTabPageAddress`, `homeHiddenSites`, `homePage`, `blockCookieBanners`, `boostsEnabled`, `searchSuggestions`, `commandBarCurrentSpaceOnly`, `commandBarRecentRows`, `commandBarRows`, `followSidebarOrderOnClose`, `sidebarCloseDirection`, `reuseExistingTabs`, `reopenClosedTabCurrentSpaceOnly`, `reopenClosedTabKeepsSelection`, `resetPinnedTabsOnLaunch`, `loadPinnedTabsOnLaunch`, `renamedPinnedTabsShowPage`, `showLoadedTabsInClosedFolders`, `showSpaceHeader`, `showSpaceHeaderOnSingleSpace`, `sharedFavorites`, `floatingSidebarOutline`, `favoritesPerRow`, `stretchLastFavoritesRow`, `revealHiddenSidebarAtOnce`, `libraryClickBesideCloses`, `newDocumentApps`, `profileAutoArchive`, `tabSleepTimerEnabled`, `tabSleepAfter`, `tabSleepOnMemoryPressure`, `keepActiveSites`, `nowPlayingTint`, `sidebarPlayer`, `editAddressInPlace`, `suggestionsUnderToolbarAddress`, `linkRoutes`, `showReaderButton`, `readerFont`, `readerTextSize`, `readerWidth`, `readerTheme`, `appLinks`, `notifyMe`, `developerHosts`, `disabledDefaultDeveloperHosts`, `ignoreCacheHosts`, `tabContainersEnabled`, `autoHideToolbar`, `revealToolbarAtOnce`, `autoHideLittleWindowToolbar`, `autoHidePeekToolbar`, `siteIconsOnFolders`, `tabSwitcherRingsAcrossSpaces`, `folderPreviews`, `favoriteBadgeOffHosts`, `shareThemeWithWebsites`, `favoritePreviews`, `recentPagesPreviews`, `outlookMailPreviews`, `outlookCalendarPreviews`, `notionCalendarPreviews`, `pullRequestPreviews`, `favoriteLogoOutline`, `liveCalendar`, `calendarHoverPreview`, `calendarTimeToNextMeeting`, `calendarMeetingLink`, `fadeUnloadedPinnedTabs`, `fadeUnloadedTodayTabs`, `fadeUnloadedFavorites`, `commandBarSiteColor`, `edgeToEdgeContent`, `edgeToEdgeRoundedCorners`, `pageMargin`, `darkenWebsites`, `lightWebsites`, `selectedTabGlow`, `sidebarFollowsPage`, `sidebarDensity`, `tabTextSize`, `cornerRoundness`, `narrowSidebar`, `tabSize`, `sidebarSide`.
- **partiel** (2) : `moreFolderIcons`, `downloadLocations`.
- **absent** (21) : `sidePanelHeaderAbove`, `extensionPopupsAttachedToIcon`, `defaultLinkDestination`, `littleWindowShortcutEverywhere`, `openLinksInForeground`, `recentGroupColors`, `switchTabsFromBehind`, `powerSavingMode`, `powerSavingOnBatteryOnly`, `powerSavingLowBatteryOnly`, `translateWithGoogle`, `fingerprintingProtection`, `soundEffects`, `pageTopWindowDrag`, `adaptiveDarkSites`, `translucentSidebar`, `nowPlayingStyle`, `perfRecording`, `perfHidesSiteNames`, `chatGPTInCommandBar`, `askedToStar`.
- **interne** (10) : `autoArchiveDays`, `newTabButtonDefaultMigrated`, `showStatusBar`, `toolbarDefaultMigrated`, `littleWindowOnOptionCommandClickDefaultMigrated`, `splitStacksDefaultMigrated`, `backgroundTabsBelowCurrentDefaultMigrated`, `warnBeforeQuittingDefaultMigrated`, `autoArchiveEnabled`, `commandBarScopeMigrated`.
- **sans objet** (25) : `chromeEngine`, `fullscreenVideosOwnSpace`, `hapticFeedbackOnReorder`, `hapticFeedbackOnSpaceSwipe`, `keepInMenuBar`, `allowAppleEventsJavaScript`, `liquidGlassCommandBar`, `liquidGlassSidebarControls`, `glassStyle`, `sidebarGlassActiveOnly`, `sidebarGlassMonochromeTint`, `sidebarGlassOpacity`, `tidyTabs`, `tidyTabTitles`, `tidyDownloads`, `tidyGroupNames`, `groupAutoColor`, `groupEmoji`, `fiveSecondPreviews`, `askOnPage`, `instantLinks`, `sendAnonymousData`, `shareUsageStats`, `crashReports`, `askedToShare`.

## Annexe C : les patchs du moteur

Sous Windows et Linux, `mac_patches.py` applique tels quels ceux de `engine/chromium/patches` qui conviennent ; `apply-desktop.py` et les
crochets de `cra_desktop` en refont d'autres.

- **repris tel quel** (41) par `mac_patches.py` : `settings-cra-owns`, `blink-xr-camera-update-uaf`, `0003-disable-autofill-download-manager`, `disable-dial-repeating-discovery`, `disable-domain-reliability`, `disable-fetching-field-trials`, `disable-fonts-googleapis-references`, `disable-intranet-redirect-detector`, `disable-mei-preload`, `disable-network-time-tracker`, `disable-profile-avatar-downloading`, `disable-untraceable-urls`, `disable-webrtc-log-uploader`, `safe_browsing-disable-incident-reporting`, `safe_browsing-disable-reporting-of-safebrowsing-over`, `safe-browsing-update-interval`, `safe-browsing-launch-update`, `blocked-popups`, `cra-history-no-expiry`, `cra-returning-page-loads-fresh`, `cra-paint-holding`, `settings-no-on-startup`, `settings-like-arc`, `cra-service-worker-bfcache-evict`, `cra-dialog-dismissal-detached-contents`, `cra-accessibility-selection-no-node`, `cra-feature-observer-after-performance-manager`, `renderer-startup-reused-process`, `tab-group-sync-closed-window`, `fingerprinting-protection`, `cra-prefs`, `cra-pip-session-gone`, `page-live-connections`, `extension-managed-by-cra`, `extension-shared-remove-hint`, `extension-shared-storage`, `extensions-manifest-v2`, `webstore-installer-own-install`, `cra-adaptive-dark-mode`, `cra-dark-site-own-theme`, `cra-dark-websites-background-threshold`.
- **refait** (22) : `cra-downloads`, `cra-download-tabs`, `cra-download-started-animation`, `cra-keys`, `cra-boost-tint`, `cra-content-blocking`, `cra-extension-install-prompt`, `extension-popup-no-popout-wait`, `extension-install-ui-null-tab`, `cra-permissions`, `cra-session-cookies`, `cra-close-without-asking`, `cra-page-menu`, `cra-links`, `cra-page-window-bounds`, `cra-exclusive-access-notice`, `cra-link-handlers`, `cra-native-page-dialogs`, `cra-password-save-prompt`, `extension-side-panels`, `cra-web-app-folder`, `cra-fullscreen-status`.
- **à reprendre, lot C** (1) : `auto-pip-tab-hidden`.
- **à reprendre, lot F** (12) : `cra-extension-dialogs-parent`, `cra-extension-page-chooser`, `cra-extension-popup-window`, `cra-hidden-pages-tabs-query`, `cra-shown-pages-tabs-discard`, `cra-tabs-shown-index`, `extension-profiles`, `extension-reload-location`, `extensions-action-updates`, `extension-store-copies-install-type`, `extension-tab-activate`, `extension-window-focus`.
- **à reprendre, lot A** (3) : `cra-fedcm-dialog`, `cra-find-bar-hosted-page`, `cra-page-dialogs`.
- **à reprendre, lot J** (4) : `cra-cast-dialog`, `cra-devtools`, `speech-on-device`, `translate-ui`.
- **à trier** (6), corrections de pannes ou de fenêtres cachées propres à la façon dont le Mac montre les pages : `cra-browser-element-checks`, `cra-file-picker-window`, `cra-hosted-pages`, `cra-page-host-tab-strip`, `cra-permission-tabs`, `page-activate`.
- **sans objet** (30) : `cra-fedcm-dialog`, `cra-find-bar-hosted-page`, `cra-page-dialogs` (ici les pages sont dans la fenêtre de Chrome), `cra-adopted-page-draws`, `cra-alerts-helper-launch`, `cra-allocator-zone-fallback`, `cra-file-stream-unguard-on-delete`, `cra-helper-framework-gone`, `cra-notifications-modern-client`, `cra-page-compositor`, `cra-secure-input-field-blur`, `cra-test-pasteboard`, `cra-webauthn-icloud-keychain-window`, `keychain-service-name`, `secure-input-active-app`, `webauthn-keychain-access-group`, `context-menu-embedded-view`, `cra-download-dock-badge`, `0021-disable-rlz`, `cra-about-no-update-check`, `cra-locale`, `cra-relaunch`, `cra-input-unreadable-events`, `cra-hidden-filter-helper`, `cra-page-enable-detached-host`, `cra-dialog-closed-frame-gone`, `cra-page-hang`, `cra-demand-content-filter`, `cra-private-content-filter`, `cra-payments-window`.

## Annexe D : les scénarios du Mac

Les 1572 scénarios de `Tests/Scenarios` pilotent l'application du Mac et ne tournent pas ici. Par premier mot de leur nom, la partie qui en parle (le
nombre de scénarios entre parenthèses) :

| Partie | Familles |
|---|---|
| 1. Fenêtre, démarrage et menus | window (22), app (19), new (17), fullscreen (16), arc (10), incognito (10), reopen (10), quit (5), blank (4), dialog (3), engine (3), hidden (3), onboarding (3), first (2), helper (2), native (2), overlay (2), overlays (2), perf (2), session (2), warn (2), yab (2), about (1), alerts (1), allocator (1), appearance (1), appkit (1), bookmarks (1), bundle (1), cef (1), child (1), code (1), coming (1), component (1), corner (1), cra (1), crest (1), dock (1), handoff (1), help (1), host (1), idle (1), kana (1), launch (1), macos27 (1), menu (1), offscreen (1), one (1), phi (1), rapid (1), recorder (1), restore (1), restored (1), safari (1), services (1), start (1), stays (1), zen (1) |
| 2. Barre latérale | sidebar (96), tab (75), floating (45), favorite (25), folder (20), clear (10), pinned (9), favorites (8), live (8), auto (6), background (6), tidy (6), close (5), fade (4), tooltip (4), plus (3), middle (2), mouse (2), picked (2), pin (2), rename (2), renamed (2), reset (2), reuse (2), same (2), selected (2), tabs (2), title (2), today (2), closed (1), collapsed (1), compact (1), delete (1), duplicate (1), edge (1), expand (1), expanded (1), fifty (1), hover (1), icon (1), load (1), long (1), more (1), narrow (1), reveal (1), slept (1), stretch (1), tear (1), tip (1), unload (1) |
| 4. Barre de commande et raccourcis | command (76), link (27), copy (4), custom (4), external (3), open (3), option (3), chatgpt (2), shortcut (2), add (1), deleted (1), forward (1), idn (1), kagi (1), paste (1), quick (1), search (1), startpage (1), switch (1), switcher (1) |
| 5. Adresse, navigation et page | page (63), toolbar (22), find (15), site (15), home (13), developer (11), devtools (11), back (5), loading (5), swipe (5), history (4), dev (3), refresh (3), secure (3), view (3), website (2), canvas (1), cookie (1), failed (1), reload (1), serialized (1), spare (1) |
| 6. Ce que les pages demandent au navigateur | blocked (5), permission (4), drop (3), popup (3), save (2), upload (2), widevine (2), accept (1), accessibility (1), autofill (1), debugger (1), fedcm (1), otp (1), password (1), protected (1), webrtc (1) |
| 7. Split View, Peek et Little Window | little (65), peek (47), split (29), empty (5), cross (1), next (1) |
| 8. Espaces, profils, thèmes et synchro | space (41), theme (31), spaces (7), container (5), profile (3), sync (2), colourless (1), containers (1), grain (1), solid (1), translucent (1) |
| 9. Bibliothèque et téléchargements | library (37), download (20), downloads (10), member (3), share (2) |
| 10. Extensions | extension (78), extensions (4), manifest (1), side (1), unpacked (1), userscript (1) |
| 11. Centre de contrôle, Boosts et vie privée | boost (9), filter (7), zap (4), fingerprinting (2), https (2), block (1), boosts (1), bundled (1), cookiebot (1), safe (1), sw (1) |
| 12. Vidéo, son et mémoire | pip (41), player (25), meet (7), silent (2), freezing (1), keep (1), music (1), muted (1), pause (1), sleep (1), speaker (1), video (1), youtube (1) |
| 13. Réglages | settings (19), chromium (7), export (1) |
| 14. Captures, Easels, lecture, agents et IA | agent (16), webkit (16), web (12), easel (8), dark (7), translate (7), mcp (6), ask (5), capture (3), applescript (2), local (2), meeting (2), instant (1), localhost (1), portrait (1), reader (1), recent (1), recording (1) |
| 15. À la place d'une chose du Mac (Windows et Linux) | sharing (4), update (4), power (3), screenshot (3), global (2), task (2), toast (2), updated (2), updater (2), install (1), notifications (1), spellcheck (1), system (1), two (1) |

## Annexe E : ce que les pages demandent

Les 42 lignes « feature » de `Tests/web-features.tsv`. « Partiel » : la fenêtre est celle de Chrome, ou l'essai reste à faire.

- **fait** (17) : `notification permission`, `location permission`, `camera and microphone permission`, `MIDI permission`, `window management permission`, `permission waits for its tab`, `select menu`, `date picker`, `print preview`, `HTML-only page export`, `security key dialog`, `extension popup from the extension`, `extension options from its popup`, `file drop`, `page canvas before the first frame`, `recording dot`, `call controls`.
- **partiel** (23) : `page notification after Allow`, `HTTP sign-in`, `password save`, `USB chooser`, `HID chooser`, `serial chooser`, `Bluetooth chooser`, `screen share picker`, `tab share prompt`, `payment sheet`, `passkey from an extension`, `client certificate`, `share picker`, `Cast dialog`, `FedCM sign-in`, `external app link`, `downloads`, `translate`, `infobars`, `extension dialogs`, `extension popup the extension sets`, `full screen and pointer notices`, `Leave site? on close`.
- **absent** (1) : `shared tab marks`.
- **sans objet** (1) : `passkey with Touch ID`.
