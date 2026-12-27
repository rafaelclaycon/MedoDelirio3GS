<div align="center">
  <img width="114" height="114" src="MedoDelirio3GS/Icon@2x.png" alt="Medo e Delírio em Brasília handwritten over a yellow diamond on a green background.">
  <h1>Medo e Delírio 3GS</h1>
  <p>
    What if the <a href="https://github.com/rafaelclaycon/MedoDelirioBrasilia">Medo e Delírio app</a> had been made in <b>2011</b>, for <b>iOS 5</b>?
  </p>
  <p>
    <img src="https://img.shields.io/badge/iOS-5.0-4a7ebb?style=plastic&logo=apple&logoColor=white" alt="iOS 5.0">
    <img src="https://img.shields.io/badge/Xcode-4.2-1f6fd0?style=plastic&logo=xcode&logoColor=white" alt="Xcode 4.2">
    <img src="https://img.shields.io/badge/Mac_OS_X-10.6_Snow_Leopard-6b3fa0?style=plastic" alt="Mac OS X 10.6 Snow Leopard">
    <img src="https://img.shields.io/badge/Objective--C-with_ARC-e0701a?style=plastic" alt="Objective-C with ARC">
  </p>
</div>

<p align="center">
  <img width="820" src="docs/imac.png" alt="An aluminum 2009 iMac running Snow Leopard. Xcode 4.2 shows the Sound.h file next to an iPhone simulator with the app open on a list of sounds.">
</p>

[Medo e Delírio em Brasília](https://podcasts.apple.com/br/podcast/medo-e-del%C3%ADrio-em-bras%C3%ADlia/id1502134265) is a Brazilian political podcast known for its *vírgulas*, the sound bites it drops in between the narration. The [real app](https://apps.apple.com/br/app/medo-e-del%C3%ADrio/id1625199878) is written in SwiftUI for today's iPhones.

This one is an experiment: the same idea, rebuilt with only the tools and APIs a developer had in the days of glossy tab bars, linen and slide to unlock.

## What Works

- 📜 **All the vírgulas.** Around 1,450 of them, straight from the same server the modern app uses.
- 🔊 **Tap to play.** Tap again to stop. Each sound is downloaded once, then kept on the phone. Not every sound is on the server yet.
- 🔍 **Search as you type.** By title and author, in any order, ignoring accents. `nao` finds every `não`.

## Coding Like It's 2011

| Today | Here |
| --- | --- |
| SwiftUI | Storyboards and `UITableView` |
| Swift | Objective-C, with ARC as the hot new thing |
| `async`/`await` | Completion blocks |
| `Codable` | `NSJSONSerialization`, brand new in iOS 5 |
| `@[]` and `@{}` | `arrayWithObjects:`, because literals hadn't arrived yet |
| `LazyVGrid` | Build it yourself: `UICollectionView` only came in iOS 6 |
| HTTPS | Plain HTTP, because the server no longer speaks iOS 5's dialect of TLS |

## Running It

You'll need **Mac OS X 10.6 Snow Leopard** and **Xcode 4.2** with the iOS 5 SDK, on an Intel Mac of the era or in a virtual machine.

1. Get the code onto the old Mac. Snow Leopard's Git can't connect to GitHub anymore, so clone the repo on a modern Mac and copy the folder over.
2. Open `MedoDelirio3GS.xcodeproj`.
3. Pick the **iPhone 5.0 Simulator** and press **Run**.

This project started on a 2009 iMac. These days it's built on a virtual Snow Leopard Mac running on Apple silicon, thanks to [Virtual Intel Mac](https://github.com/nfzerox/VirtualIntelMacOnAppleSilicon).

## The Modern App

Want this on a phone from this decade? 📲 [Download Medo e Delírio on the App Store](https://apps.apple.com/br/app/medo-e-del%C3%ADrio/id1625199878) or check out [its source code](https://github.com/rafaelclaycon/MedoDelirioBrasilia).

<sub>The iMac above is an illustration. This is a fan project, not affiliated with Apple.</sub>
