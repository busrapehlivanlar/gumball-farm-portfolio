# Gumball Farm

A top-down farming game built with Godot 4.7.2 and GDScript. Plant crops, decide whether to sell the harvest or feed livestock, and protect the eastern field with Fındık.

[![Gumball Farm gameplay — morning on the farm](media/farm.png)](https://raw.githubusercontent.com/busrapehlivanlar/gumball-farm-portfolio/main/media/gameplay.mp4)

**[Watch gameplay · 2 min 56 s](https://raw.githubusercontent.com/busrapehlivanlar/gumball-farm-portfolio/main/media/gameplay.mp4)** · [MP4 file on GitHub](media/gameplay.mp4) · Turkish interface

The demo uses scripted transitions to show several stages of farm life in under three minutes.

## Source code

This portfolio contains the scripts and shaders from revision 250a7be. It is a code sample. Running the game requires the original scenes, resources and licensed art, which are excluded here.

## Where to start

- [Dog](scripts/dog.gd) and [crow](scripts/crow.gd) use separate state machines. The dog can see past the player while fences and trees still block sight.
- [Perception](scripts/farm_animal.gd) combines range with a ray cast. [Grid navigation](scripts/farm_paths.gd) routes animals around obstacles.
- [Farm simulation](scripts/game.gd) tracks time, weather, orders and progression. [HUD](scripts/hud.gd) reacts to changes through signals.
- [Player](scripts/player.gd) handles movement and camera feedback. [Farm lighting](scripts/farm_air.gd) changes at dusk.

## Art credits for the full game

- [Farming 101](https://pixelechoes.itch.io/farming-101) by Pixel Echoes
- Assets from [Bloomseed](https://cocophany.itch.io/bloomseed) by Cocophany
- [Crow](https://meitdev.itch.io/crow) by meitdev
