# Episode 05 — Retention-Driven Script & Cover Proposal

**Topic:** Choosing a Database (`SQL` vs `NoSQL`) — Standalone, beginner-friendly, continuing the food delivery app example.
**Target Duration:** ~30–35 seconds (~80–85 words at ~145 WPM).
**Spoken Series Intro:** Removed (no "Welcome to Part 5...").
**Standalone:** Understandable without watching Episodes 01–04.

---

## 1. Proposed Script — English (Recommended for current VoxCPM2 `p259` profile)

| Beat | Time | Spoken Narration | Visual Action |
|---|---|---|---|
| **Hook + Immediate Value** | `0–5s` | "How does a food delivery app get a double-order bug? By picking the wrong database. For orders and payments, use S-Q-L." | Phone shows duplicate order error (`2x Masala Bowl` charged twice), snaps to clean **SQL Orders Table** (`order_id`, `user_id`, `amount`, `status`). |
| **Core Explanation** | `5–14s` | "In S-Q-L, every row follows strict rules and linked tables, so no payment gets lost or duplicated." | Rows lock cleanly with foreign-key link (`Users` ↔ `Orders` ↔ `Payments`) and `ACID` checkmark. |
| **Mid-Video Re-Hook** | `14–19s` | "But if every restaurant has a different menu layout, S-Q-L breaks." | Rigid SQL table cracks/rejects varied restaurant items (pizza toppings vs. thali combos vs. drinks). |
| **Curiosity Resolution** | `19–28s` | "That's where NoSQL comes in. It stores flexible JSON documents, so menus scale easily. Real apps use both: S-Q-L for orders, NoSQL for menus." | Morphs to **NoSQL JSON Document** (`{ item, toppings[], spicy_level }`), then splits cleanly: **SQL -> Orders** + **NoSQL -> Menus**. |
| **Short CTA** | `28–33s` | "Save this for your next system design interview, and follow for the next breakdown." | Clean `SQL vs NoSQL` cheat-sheet lockup + `Save` & `@ritrrix` badge. |

---

## 2. Equivalent Script — Hinglish (For Reference / Voice Test)

| Beat | Time | Spoken Narration |
|---|---|---|
| **Hook + Immediate Value** | `0–5s` | "Food delivery app mein double-order bug kaise hota hai? Galat database choose karne se. Orders aur payments ke liye S-Q-L use karo." |
| **Core Explanation** | `5–14s` | "S-Q-L mein har row strict rules aur linked tables follow karti hai, toh koi payment miss ya duplicate nahi hota." |
| **Mid-Video Re-Hook** | `14–19s` | "Par agar har restaurant ka menu structure alag ho, toh S-Q-L toot jayega." |
| **Curiosity Resolution** | `19–28s` | "Yahin NoSQL aata hai. Yeh flexible JSON documents store karta hai, toh menus easily scale hote hain. Real apps dono use karte hain: S-Q-L for orders, NoSQL for menus." |
| **Short CTA** | `28–33s` | "Interview prep ke liye save karo, aur next breakdown ke liye follow karo." |

---

## 3. Curiosity-Driven Cover Concept

- **Headline:** `Wrong Database = Double Order Bug?` (or `SQL vs NoSQL in Real Apps`)
- **Prominent Illustration:** Split Engineering Whiteboard visual — left side shows a cracked red-tinted SQL table rejecting a messy restaurant menu; right side shows `SQL (Orders)` + `NoSQL (Menus)` working together cleanly on warm `#F4F1E8` paper.
