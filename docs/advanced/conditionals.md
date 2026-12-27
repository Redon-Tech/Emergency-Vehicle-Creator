---
title: Conditional Activations
authors:
  - Metolix
---

# Conditional Activations

A **Conditional** activation selects a pattern when its conditions match. Add it from a function's **Activation** tab.

![Conditional activation editor](../assets/img/conditional-activation.png)

## Conditions

Each conditional activation can have one or more expressions. Add a condition to an expression, then choose its type and comparison.

Available condition types are:

- **Keybind:** Checks whether one of the selected keys is active.
- **Override:** Checks **Park**, **Brake**, **Reverse**, **Left Signal**, **Right Signal**, or **Headlights**.
- **Function:** Checks the selected pattern in another function. Choose the function and pattern.
- **Siren:** Checks whether the selected siren is active.
- **Clock Time:** Checks the game's lighting clock time.
- **AG-Event:** Checks an AG-Chassis or MG-Chassis event: **Stages**, **Traffic Advisor**, **Scene**, **Ally Left**, **Ally Right**, or **Rear Scene**.

Use **Is** or **Is Not** for Override and Siren conditions. **Function**, **Clock Time**, and **AG-Event** conditions also support **Greater Than** and **Less Than**. For a Keybind condition, use **Is** to check whether a selected key is active. Use **And** or **Or** to connect additional conditions in the same expression.

## Expressions and actions

Expressions run from top to bottom. The first expression whose conditions match runs its **then** action. Add an **else if** expression for another set of conditions. If none match, the **else** action runs.

Each action can **Set Pattern** to a pattern number or **Cycle** to the next pattern in the function.

## Set up a conditional activation

1. Open a function and select the **Activation** tab.
2. Click **Add Activation** and change its type to **Conditional**.
3. Add conditions to the **if** expression and choose the action to run when they match.
4. Add **else if** expressions as needed, then set the **else** action.

Remove a condition or expression with its delete control. Removing it also removes its settings.

!!! note
    AG-Event conditions are available for AG-Chassis and MG-Chassis vehicles. Other condition types are available for all supported vehicles.

## :material-check-circle: All Done!

Conditional activations can select patterns based on vehicle state, keybinds, sirens, or another function.

---

If you encounter any issues or have questions, feel free to [contact us on Discord](https://redon.tech/discord).
