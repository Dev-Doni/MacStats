<p align="center">
  <img src="docs/banner.png" alt="MacStats: Notchi, die Notch mit Gesicht, und seine Freunde" width="100%">
</p>

<p align="center">
  <a href="https://github.com/Dev-Doni/MacStats/releases"><img src="https://img.shields.io/badge/Version-1.1%20alpha-9b7df2" alt="Version 1.1 alpha"></a>
  <img src="https://img.shields.io/badge/macOS-26%2B-57a8f7" alt="macOS 26 oder neuer">
  <img src="https://img.shields.io/badge/Swift-nativ-ff9e45" alt="Nativ in Swift">
  <a href="LICENSE"><img src="https://img.shields.io/badge/Lizenz-MIT-4fbf75" alt="MIT-Lizenz"></a>
</p>

<p align="center"><a href="README.en.md">English version</a></p>

# Hallo, ich bin Notchi! 👋

Die Notch von deinem MacBook hängt den ganzen Tag nur rum. **MacStats** gibt ihr endlich was zu tun: Es macht sie links und rechts breiter und zeigt dort live, wie es deinem Mac geht. Dabei helfen kleine Figuren, die schlafen, wenn nichts los ist, und schwitzen, wenn dein Mac schuftet.

<p align="center"><img src="docs/film.gif" alt="Notchi meldet sich beim Laden und bei Hitze, klappt die Details auf und schaut dem Mauszeiger nach" width="640"></p>

## Was Notchi alles kann

- **Neun Werte live:** CPU, GPU, RAM, Speicherdruck, Temperatur, Lüfter, Netzwerk, Festplatte und Batterie.
- **Alles an seinem Platz:** Du ziehst jeden Wert nach links, nach rechts oder blendest ihn aus.
- **Vier Darstellungen:** Zahl, Ring, Balken oder Verlauf, für jeden Wert einzeln.
- **Meldet sich von selbst:** Steckst du das Netzteil ein, zeigt die Notch kurz den Ladestand. Sie sagt auch Bescheid, wenn die Batterie schwach, der Speicher knapp, die Festplatte fast voll oder der Mac zu heiß wird.
- **Details auf Klick:** Ein Klick auf die Notch klappt Karten mit Verlauf auf. Dazu siehst du, welche Apps gerade am meisten Prozessor und Speicher brauchen.
- **Neugierig:** Die Figuren schauen deinem Mauszeiger nach.
- **Sparsam:** Beim Testen auf einem M2 Max brauchte MacStats im Leerlauf rund 0,5 % CPU. Ist die Notch nicht zu sehen, misst es gar nicht.

<p align="center"><img src="docs/notch-offen.png" alt="Aufgeklappte Ansicht mit Details" width="760"></p>

## Die Bande

Alle Figuren sind selbst gezeichnet und direkt im Code zu Hause. Zu jedem Wert gibt es drei passende, dazu kommen Tierchen, schlichte Apple-Symbole, Emojis und deine eigenen Bilder.

<p align="center"><img src="docs/icons.png" alt="Alle Figuren von MacStats" width="700"></p>

Mit Tierchen sieht das dann so aus:

<p align="center"><img src="docs/notch-tierchen.png" alt="Notch mit Katze, Fuchs, Hase und Frosch" width="760"></p>

## Installieren

1. Lade `MacStats-1.1-alpha.zip` von der [Release-Seite](https://github.com/Dev-Doni/MacStats/releases) und entpacke es.
2. Zieh `MacStats.app` in den Ordner „Programme“ und öffne die App.
3. macOS blockiert sie beim ersten Mal, weil sie nicht von Apple beglaubigt ist. Geh dann in den Systemeinstellungen auf **Datenschutz & Sicherheit** und klick auf **Dennoch öffnen**.

Wenn du dem fertigen Download nicht vertrauen magst, bau die App einfach selbst (siehe unten).

**Du brauchst:** ein MacBook mit Notch, einen Apple-Chip und macOS 26 oder neuer.

## Selbst bauen

Mit installiertem Xcode:

```bash
git clone https://github.com/Dev-Doni/MacStats.git
cd MacStats
zsh bauen.sh
```

Die fertige App liegt danach in `Fertig/MacStats.app`. Mit `zsh bauen.sh <Ordner>` landet sie woanders. Du kannst auch `MacStats.xcodeproj` in Xcode öffnen.

<details>
<summary>Wo finde ich was im Code?</summary>

| Ordner | Inhalt |
| --- | --- |
| `MacStats/Messwerte` | Liest die Werte aus dem System |
| `MacStats/Notch` | Form, Anzeige und Fenster der Notch |
| `MacStats/Icons` | Alle gezeichneten Figuren |
| `MacStats/Einstellungen` | Das Einstellungsfenster |
| `MacStats/Bridge` | Temperatur und Lüfter (C) |
| `Entwuerfe` | Icon-Ideen, die noch nicht in der App sind |

Der Debug-Build hat eigene Einstellungen und kommt deiner richtigen App nicht in die Quere. Er kann außerdem:

- `MacStats --bilder <Ordner>` zeichnet alle Vorschaubilder und den kleinen Film.
- `MacStats --selbsttest` prüft Einstellungen, Messwerte und Meldungen.
- `MacStats --klicktest` prüft das Auf- und Zuklappen.

</details>

## Gut zu wissen

- Das ist eine **Alpha**. Getestet ist sie bisher nur auf einem MacBook Pro mit M2 Max und macOS 27.3.
- Die Oberfläche gibt es bisher nur auf Deutsch.
- Die breitere Notch verdeckt ein Stück Menüleiste. Mit „Menüleiste freigeben“ in den Einstellungen zieht sie sich ein, sobald du mit der Maus hinfährst.
- Temperatur und Lüfter kommen aus nicht öffentlichen Apple-Schnittstellen und können nach einem macOS-Update ausfallen.
- Bei den größten Verbrauchern stehen Systemdienste und Programme anderer Benutzer gesammelt unter „macOS“.
- MacStats sendet keine Daten ins Internet.

## Mitmachen

Fehler gefunden oder eine Idee für eine neue Figur? Mach gern ein [Issue](https://github.com/Dev-Doni/MacStats/issues) auf. Notchi freut sich über Gesellschaft.

## Lizenz

[MIT](LICENSE). MacStats ist ein unabhängiges Projekt und gehört nicht zu Apple.
