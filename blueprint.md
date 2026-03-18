
# Blueprint: Family Shopping List App

## Overview

This document outlines the architecture, features, and design of the Family Shopping List application. The app is a Flutter-based mobile application that helps families manage their grocery shopping lists in real-time using Firebase as a backend.

## Current Features & Design

### Core Functionality
- **Real-time Database:** Uses Firebase Realtime Database to sync shopping list data across multiple devices instantly.
- **Two-Tab Interface:**
    - **Shopping List Tab:** Shows items that are currently on the shopping list, grouped by category. Users can mark items as "done" (collected) or "missing".
    - **Catalog Tab:** Displays all available items, grouped by category. Users can add or remove items from the shopping list from this view.
- **Add & Edit Items:** A floating action button and item-specific buttons allow users to add new products or edit existing ones (name, quantity, unit, category) via a dialog.

### Technical Stack
- **Frontend:** Flutter
- **Backend:** Firebase Realtime Database
- **Fonts:** `google_fonts` (Assistant)

### Design
- **Theme:** Material Design 3 with a Teal color scheme.
- **Layout:** Right-to-left (RTL) for Hebrew language support.
- **Typography:** Uses the "Assistant" font for a clean, readable interface.
- **Components:** Uses standard Material components like `TabBar`, `ListView`, `Card`, `ExpansionTile`, and `AlertDialog`.

---

## Current Task: Implement "Delete Item" Functionality

### Plan

1.  **Add Delete Icon:** A `delete` icon button will be added to the `ListTile` for each item in the **Catalog** view, next to the `edit` icon.
2.  **Create Confirmation Dialog:** When the delete icon is tapped, an `AlertDialog` will be shown to the user, asking for confirmation before proceeding with the deletion.
3.  **Implement Database Deletion:** If the user confirms the action, the `_dbRef.child(item.id).remove()` method will be called to permanently delete the item's data from Firebase.
