# PowerShell TestDisk Data Sorter

## 📝 Description
Lors d'une récupération de données avec des outils comme **TestDisk** ou **PhotoRec**, les fichiers sont souvent restaurés en vrac dans des dossiers nommés `recup_dir.1`, `recup_dir.2`, etc.

Ce projet automatise le scan et le tri de ces fichiers en les déplaçant proprement dans des dossiers catégorisés (`Images`, `Vidéos`, `Documents`, `Audio`, `Autres`) selon leur extension. Il inclut un lanceur Batch pour contourner les restrictions d'exécution PowerShell sans modifier la sécurité globale du système.

## 🚀 Fonctionnalités
- **Structure propre :** Utilise des tables de hachage pour une maintenance facile des extensions.
- **Sécurité anti-boucle :** Le script détecte et ignore le dossier de destination s'il se trouve dans le chemin source.
- **Optimisation de l'espace :** Utilise `Move-Item` au lieu de `Copy-Item` pour éviter de saturer le stockage.
- **Prêt à l'emploi (Double-clic) :** Le fichier `.bat` inclus gère automatiquement le déblocage du script (`Unblock-File`) et le contournement de la politique d'exécution (`Bypass`).

## 🛠️ Utilisation

1. Téléchargez les fichiers `Tri-RecupTestDisk.ps1` et `Lanceur-Tri.bat` et placez-les **dans le même dossier**.
2. Ouvrez le fichier `.ps1` pour configurer vos chemins :
   ```powershell
   $source = "C:\Chemin\De\Vos\Fichiers_Recuperes"
   $destination = "D:\Dossier_De_Tri"
