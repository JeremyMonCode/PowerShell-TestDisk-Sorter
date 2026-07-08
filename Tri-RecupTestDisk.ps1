<#
.SYNOPSIS
    Script de tri automatisé après une récupération de données (ex: TestDisk).
.DESCRIPTION
    Scanne un dossier source (recup_dir), identifie les fichiers par extension
    et les deplace dans des dossiers categorises. Gere les collisions de noms,
    journalise les échecs et affiche une progression + un résumé final.
#>

# --- CONFIGURATION ---
# IMPORTANT : $source doit être le dossier de récupération (ex: recup_dir.1),
# JAMAIS la racine d'un disque (C:\, D:\...) : le script est récursif et
# scannerait tout le système (fichiers verrouillés, système, etc.)
$source      = "C:\Chemin\De\Vos\Fichiers_Recuperes"   # <-- à adapter
$destination = "D:\Dossier_De_Tri"           # <-- idéalement un AUTRE disque

# --- VÉRIFICATIONS DE SÉCURITÉ ---
if (-not (Test-Path $source)) {
    Write-Error "Le dossier source n'existe pas : $source"
    exit 1
}

$sourceFull = (Resolve-Path $source).Path.TrimEnd('\')
$destFull   = (Resolve-Path -Path $destination -ErrorAction SilentlyContinue)

if ($sourceFull.Length -le 3) {
    Write-Error "Le dossier source semble être une racine de disque ($sourceFull). Pointe vers le sous-dossier de récupération exact, pas vers C:\ ou D:\ entier."
    exit 1
}

if (-not $destFull) {
    New-Item -ItemType Directory -Force -Path $destination | Out-Null
    $destFull = (Resolve-Path $destination).Path.TrimEnd('\')
} else {
    $destFull = $destFull.Path.TrimEnd('\')
}

if ($destFull -like "$sourceFull*") {
    Write-Error "Le dossier de destination ne peut pas être à l'intérieur du dossier source."
    exit 1
}

# --- CRÉATION DES DOSSIERS DE DESTINATION ---
$categories = @{
    "Images"    = @(".jpg", ".jpeg", ".png", ".gif", ".bmp", ".tiff", ".heic")
    "Videos"    = @(".mp4", ".mov", ".avi", ".mkv", ".wmv", ".flv")
    "Documents" = @(".pdf", ".doc", ".docx", ".xls", ".xlsx", ".ppt", ".pptx", ".txt", ".rtf")
    "Audio"     = @(".mp3", ".wav", ".m4a", ".flac", ".ogg")
}

foreach ($folder in $categories.Keys) {
    $targetPath = Join-Path $destFull $folder
    if (-not (Test-Path $targetPath)) {
        New-Item -ItemType Directory -Force -Path $targetPath | Out-Null
    }
}

$autresPath = Join-Path $destFull "Autres"
if (-not (Test-Path $autresPath)) {
    New-Item -ItemType Directory -Force -Path $autresPath | Out-Null
}

# --- FONCTION : deplace un fichier en evitant d'écraser un doublon ---
function Move-FichierSansEcraser {
    param(
        [string]$CheminSource,
        [string]$DossierCible
    )
    $nomFichier = Split-Path $CheminSource -Leaf
    $cible = Join-Path $DossierCible $nomFichier

    if (Test-Path $cible) {
        $base = [System.IO.Path]::GetFileNameWithoutExtension($nomFichier)
        $ext  = [System.IO.Path]::GetExtension($nomFichier)
        $i = 1
        do {
            $cible = Join-Path $DossierCible "$base`_$i$ext"
            $i++
        } while (Test-Path $cible)
    }

    Move-Item -LiteralPath $CheminSource -Destination $cible -ErrorAction Stop
}

# --- PROCESSUS DE TRI ---
Write-Host "Analyse de $sourceFull..." -ForegroundColor Cyan
$fichiers = Get-ChildItem -LiteralPath $sourceFull -Recurse -File -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -notlike "$destFull*" }

$total = $fichiers.Count
Write-Host "$total fichiers trouves. Debut du tri vers $destFull..." -ForegroundColor Cyan

$compteur = 0
$erreurs  = @()
$statsParCategorie = @{}

foreach ($fichier in $fichiers) {
    $compteur++
    if ($compteur % 50 -eq 0 -or $compteur -eq $total) {
        Write-Progress -Activity "Tri des fichiers recuperes" `
            -Status "$compteur / $total" `
            -PercentComplete (($compteur / [math]::Max($total,1)) * 100)
    }

    $ext = $fichier.Extension.ToLower()
    $categorieTrouvee = $null

    foreach ($cat in $categories.GetEnumerator()) {
        if ($cat.Value -contains $ext) {
            $categorieTrouvee = $cat.Name
            break
        }
    }

    $dossierCible = if ($categorieTrouvee) { Join-Path $destFull $categorieTrouvee } else { $autresPath }
    $nomCategorie = if ($categorieTrouvee) { $categorieTrouvee } else { "Autres" }

    try {
        Move-FichierSansEcraser -CheminSource $fichier.FullName -DossierCible $dossierCible
        $statsParCategorie[$nomCategorie] = ($statsParCategorie[$nomCategorie] + 1)
    }
    catch {
        $erreurs += [PSCustomObject]@{
            Fichier = $fichier.FullName
            Erreur  = $_.Exception.Message
        }
    }
}

Write-Progress -Activity "Tri des fichiers recuperes" -Completed

# --- RÉSUMÉ ---
Write-Host "`n=== Resume du tri ===" -ForegroundColor Green
foreach ($cat in $statsParCategorie.Keys) {
    Write-Host ("{0,-12} : {1} fichier(s)" -f $cat, $statsParCategorie[$cat])
}
Write-Host ("Total deplace  : {0} / {1}" -f ($total - $erreurs.Count), $total)

if ($erreurs.Count -gt 0) {
    $logPath = Join-Path $destFull "erreurs_tri.csv"
    $erreurs | Export-Csv -Path $logPath -NoTypeInformation -Encoding UTF8
    Write-Host "$($erreurs.Count) fichier(s) n'ont pas pu être déplacés. Détails : $logPath" -ForegroundColor Yellow
} else {
    Write-Host "Aucune erreur rencontree." -ForegroundColor Green
}

Write-Host "Tri termine !" -ForegroundColor Green
