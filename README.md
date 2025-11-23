# RTS 2.0

> **A Real-Time Strategy game exploring dynamic unit mutation mechanics.**  
> _Developed as a university thesis project using Godot 4.5._

## 📖 Overview

**RTS 2.0** is a strategic combat game that blends classic RTS elements—base building, resource management, and unit control—with a unique **Mutation System**. Instead of a traditional tech tree, players must manage a "Heat" gauge to inject biological mutations into their army in real-time.

The goal is simple: Expand your influence, capture Occupation Zones, and destroy the enemy before your own biological experiments spiral out of control.

## ✨ Key Features

- **🧬 Dynamic Mutation System**: Instantly alter your army's physiology. Grant **Muscle Growth** for damage, **Anesthesia** for defense, or **Blood Rush** for speed.
- **🔥 Heat Mechanics**: Every mutation generates "Heat". Push your units too far, and the system will overheat, locking you out of upgrades and inflicting penalties like "Boiling Blood" (DoT) or "Muscle Atrophy" (Damage reduction).
- **🚩 Occupation Zones**: Victory is achieved by controlling strategic points on the map. Aggressive expansion is rewarded.
- **🌫️ Fog of War**: A dynamic visibility system that forces scouting and tactical positioning.
- **📖 Narrative Elements**: Uncover the backstory through scattered notes and logs found during gameplay.

## 💻 Technical Highlights

- **Singleton Pattern**: Centralized `UpgradesManager` (Autoload) handles complex state management for mutations, global cooldowns, and heat penalties, ensuring data consistency across the entire game state.
- **Signal-Driven Architecture**: Decoupled UI and game logic using Godot's signal system. The UI reacts passively to state changes (e.g., `heat_changed`, `penalty_applied`), keeping the codebase clean and maintainable.
- **Scalable Unit System**: A component-based approach allows for easy addition of new unit types and mutations without refactoring core logic.

## 🎮 How to Play

### Controls

- **Left Click**: Select units / Interact with UI.
- **Right Click**: Move / Attack.
- **UI Panels**: Use the bottom panel to switch between **Building Construction** and **Mutation Injection**.

### The Mutation Loop

1.  **Gather Biomass**: Your primary resource for both units and mutations.
2.  **Inject Mutations**: Select a buff from the Mutation Container.
3.  **Watch the Heat**: Keep an eye on the Heat Bar. If it fills up, you enter a **Lockout** state and suffer temporary debuffs.

## 🛠️ Technologies

- **Engine**: [Godot 4.5](https://godotengine.org/) (Compatibility Renderer)
- **Language**: GDScript
- **Architecture**: Component-based design with signal-driven communication for UI and game state.

## 🚀 Installation & Setup

1.  **Clone the repository:**
    ```bash
    git clone https://github.com/Absy00/rts-2.0.git
    ```
2.  **Import into Godot:**
    - Open Godot Engine 4.5+.
    - Click **Import** and select the `project.godot` file from the cloned folder.
3.  **Run the Game:**
    - Press **F5** to play the main scene.
    - _Note: The game starts with a narrative intro scene (`first_note.tscn`)._

---
